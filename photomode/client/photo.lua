--[[
    ============================================================
      PHOTO MODE
    ============================================================
      Free camera, photo settings and a clean screen for the shot.

      File     : client/photo.lua
      Author   : Grylix
      Site     : https://grylix.dev
      GitHub   : https://github.com/Gryliix
      Version  : 1.0 (14/12/2026)
      For      : HappinessMP
    ============================================================

      From your other client scripts:
        Events.Call("photomode:setLocked", { "my_mode", true })  -- locks photo mode
        Events.Call("photomode:setLocked", { "my_mode", false }) -- unlocks it
        Events.Call("photomode:setLanguage", { "fr" })           -- changes the language
        Events.Subscribe("photomode:visibilityChanged", function(open) end)
]]

local cfg = PhotoConfig
local language = cfg.Language
local webui = nil
local pageReady = false
local locks = {}

local cam = nil
local active = false
local clean = false
local selected = 1
local pos = { x = 0.0, y = 0.0, z = 0.0 }
local origin = { x = 0.0, y = 0.0, z = 0.0 }
local rot = { pitch = 0.0, yaw = 0.0 }
local values = {}
local saved = {}
local frozenCar = nil
local previousKeys = {}
local lastFrame = 0

local CAM_TYPE = 14
local DEFAULT_FOV = 45

local KEY_ENTER, KEY_BACKSPACE, KEY_SHIFT, KEY_SPACE = 13, 8, 16, 32
local KEY_H, KEY_X, KEY_R = 72, 88, 82

-- Both layouts at once (ZQSD and WASD), so nothing has to be set up.
local FORWARD_KEYS = { 90, 87 }
local BACK_KEYS = { 83 }
local LEFT_KEYS = { 81, 65 }
local RIGHT_KEYS = { 68 }

local WEATHER_COUNT = 8

-- Branding is intentionally assembled from fragments before being sent to the UI.
-- This is a tamper-resistance measure, not cryptographic protection.
local BRAND_PARTS = { "gry", "lix", ".", "dev" }
local function brandText()
    return table.concat(BRAND_PARTS)
end

local function localPed()
    return Game.GetPlayerChar(Game.GetPlayerId())
end

local function held(key)
    local ok, down = pcall(Game.GetAsciiPressed, key)
    return ok and down == true
end

local function anyHeld(keys)
    for _, key in ipairs(keys) do
        if held(key) then return true end
    end
    return false
end

-- True only on the frame the key goes down.
local function tapped(key)
    local down = held(key)
    local was = previousKeys[key]
    previousKeys[key] = down
    return down and not was
end

-- The arrow keys have no ASCII code (GetAsciiPressed never sees them), they need
-- their own natives. The boolean argument is some kind of repeat flag, false here:
-- the repeat is already handled by tapped()'s own edge detection below.
local function navTapped(nativeFn, label)
    local ok, down = pcall(nativeFn, false)
    down = ok and down == true
    local was = previousKeys[label]
    previousKeys[label] = down
    return down and not was
end

local function clamp(v, min, max)
    return math.max(min, math.min(max, v))
end

local function isDead()
    local ok, deadFor = pcall(Game.HowLongHasNetworkPlayerBeenDeadFor, Game.GetPlayerId())
    return ok and type(deadFor) == "number" and deadFor > 0
end

local function chatOpen()
    local ok, typing = pcall(Chat.IsInputActive)
    return ok and typing == true
end

local function inCar()
    local ok, result = pcall(Game.IsCharInAnyCar, localPed())
    return ok and result == true
end

local function canOpen()
    if not pageReady or next(locks) ~= nil or chatOpen() then return false end
    local ok, alive = pcall(Game.DoesCharExist, localPed())
    if not (ok and alive) or isDead() or Game.IsPauseMenuActive() then return false end
    if not cfg.AllowInVehicle and inCar() then return false end
    local okF, focus = pcall(WebUI.GetFocus)
    if okF and focus and focus ~= -1 then return false end
    return true
end

local function rows()
    local list = { "zoom", "roll" }
    if cfg.AllowTimeAndWeather then
        table.insert(list, "hour")
        table.insert(list, "weather")
    end
    table.insert(list, "bars")
    table.insert(list, "vignette")
    table.insert(list, "grid")
    return list
end

local function pushState()
    if not pageReady then return end
    local names = {}
    for _, name in ipairs(rows()) do
        table.insert(names, '"' .. name .. '"')
    end
    local json = string.format(
        '{"rows":[%s],"selected":%d,"zoom":%d,"roll":%d,"hour":%d,"weather":%d,"bars":%s,"vignette":%s,"grid":%s,"clean":%s,"language":"%s","accent":"%s","keyLabel":"%s","brand":"%s"}',
        table.concat(names, ","), selected - 1, values.zoom, values.roll, values.hour, values.weather,
        tostring(values.bars), tostring(values.vignette), tostring(values.grid), tostring(clean),
        language, cfg.AccentColor, cfg.KeyLabel, brandText())
    WebUI.CallEvent(webui, "photomode:state", { json })
end

local function applyCamera()
    pcall(Game.SetCamPos, cam, pos.x, pos.y, pos.z)
    pcall(Game.SetCamRot, cam, rot.pitch, values.roll + 0.0, rot.yaw)
    -- Zoom 45 = normal view, a smaller field of view zooms in.
    pcall(Game.SetCamFov, cam, values.zoom + 0.0)
end

-- Time and weather are only touched once the player changes them.
local function applyWorld(name)
    if name == "hour" then
        saved.timeChanged = true
        pcall(Game.ForceTimeOfDay, values.hour, 0)
    elseif name == "weather" then
        saved.weatherChanged = true
        pcall(Game.ForceWeatherNow, values.weather)
    end
end

local function restoreWorld()
    if saved.timeChanged then
        pcall(Game.ReleaseTimeOfDay)
        pcall(Game.SetTimeOfDay, saved.hour, saved.minute)
    end
    if saved.weatherChanged then
        pcall(Game.ForceWeatherNow, saved.weather)
        pcall(Game.ReleaseWeather)
    end
end

local function change(direction)
    local name = rows()[selected]
    if name == "zoom" then
        values.zoom = clamp(values.zoom - direction * 3, 9, 90)
    elseif name == "roll" then
        values.roll = clamp(values.roll + direction * 3, -45, 45)
    elseif name == "hour" then
        values.hour = (values.hour + direction) % 24
    elseif name == "weather" then
        values.weather = (values.weather + direction) % WEATHER_COUNT
    else
        values[name] = not values[name]
    end
    applyWorld(name)
    pushState()
end

local function setPlayerControl(on)
    pcall(Game.SetPlayerControl, Game.ConvertIntToPlayerindex(Game.GetPlayerId()), on)
end

local function freezePlayer(on)
    if on then
        if inCar() then
            local ok, car = pcall(Game.GetCarCharIsUsing, localPed())
            if ok and car then
                frozenCar = car
                pcall(Game.FreezeCarPosition, car, true)
            end
        else
            pcall(Game.FreezeCharPosition, localPed(), true)
        end
    else
        if frozenCar then
            pcall(Game.FreezeCarPosition, frozenCar, false)
            frozenCar = nil
        end
        pcall(Game.FreezeCharPosition, localPed(), false)
    end
    setPlayerControl(not on)
end

-- Hides the chat and the weapon wheel of the same author, if they are installed.
local function announce(open)
    Events.Call("chatbox:setLocked", { "photomode", open })
    Events.Call("weaponwheel:setLocked", { "photomode", open })
    Events.Call("photomode:visibilityChanged", { open })
end

local function createCam()
    pcall(Game.ActivateScriptedCams, true, true)
    local results = { pcall(Game.CreateCam, CAM_TYPE) }
    for i = 2, #results do
        local candidate = results[i]
        if type(candidate) == "number" then
            local ok, exists = pcall(Game.DoesCamExist, candidate)
            if ok and exists then return candidate end
        end
    end
    pcall(Game.ActivateScriptedCams, false, false)
    return nil
end

-- The photo camera starts exactly where the game camera is.
local function readGameCam()
    local ok, x, y, z = pcall(Game.GetCharCoordinates, localPed())
    if not ok then return false end
    origin.x, origin.y, origin.z = x, y, z
    pos.x, pos.y, pos.z = x, y, z + 1.0
    rot.pitch = 0.0
    local okH, heading = pcall(Game.GetCharHeading, localPed())
    rot.yaw = okH and heading or 0.0

    local okCam, gameCam = pcall(Game.GetGameCam)
    if okCam and gameCam then
        local okP, cx, cy, cz = pcall(Game.GetCamPos, gameCam)
        if okP and cx then pos.x, pos.y, pos.z = cx, cy, cz end
        local okR, rx, _, rz = pcall(Game.GetCamRot, gameCam)
        if okR and rx and rz then rot.pitch, rot.yaw = rx, rz end
    end
    return true
end

local function openMode()
    if not readGameCam() then return end

    local okT, hour, minute = pcall(Game.GetTimeOfDay)
    local okW, weather = pcall(Game.GetCurrentWeather)
    saved = {
        hour = okT and hour or 12,
        minute = okT and minute or 0,
        weather = okW and weather or 1,
        timeChanged = false,
        weatherChanged = false,
    }
    values = {
        zoom = DEFAULT_FOV, roll = 0,
        hour = saved.hour, weather = saved.weather % WEATHER_COUNT,
        bars = false, vignette = false, grid = false,
    }

    cam = createCam()
    if not cam then
        Console.Log("[photomode] could not create the camera")
        return
    end

    active, clean, selected = true, false, 1
    previousKeys = {}
    lastFrame = 0
    applyCamera()
    pcall(Game.SetCamActive, cam, true)
    pcall(Game.SetCamPropagate, cam, true)
    freezePlayer(true)
    announce(true)
    pushState()
    WebUI.CallEvent(webui, "photomode:show", { true })
end

local function closeMode()
    if not active then return end
    active, clean = false, false
    WebUI.CallEvent(webui, "photomode:show", { false })
    pcall(Game.SetCamActive, cam, false)
    pcall(Game.SetCamPropagate, cam, false)
    pcall(Game.DestroyCam, cam)
    pcall(Game.ActivateScriptedCams, false, false)
    cam = nil
    restoreWorld()
    freezePlayer(false)
    pcall(Game.SetCamBehindPed, localPed())
    announce(false)
end

-- Frame time in seconds, so the camera moves at the same speed at any FPS.
local function frameTime()
    local ok, now = pcall(Game.GetGameTimer)
    if not ok or type(now) ~= "number" then return 0.016 end
    local delta = lastFrame == 0 and 16 or now - lastFrame
    lastFrame = now
    return clamp(delta, 0, 100) / 1000
end

local function moveCamera()
    local dt = frameTime()

    local okM, mx, my = pcall(Game.GetMouseInput)
    if okM and mx and my then
        local sx = cfg.InvertMouseX and 1 or -1
        local sy = cfg.InvertMouseY and 1 or -1
        rot.yaw = (rot.yaw + mx * cfg.MouseSensitivity * sx) % 360
        rot.pitch = clamp(rot.pitch + my * cfg.MouseSensitivity * sy, -85.0, 85.0)
    end

    local forward, side, up = 0, 0, 0
    if anyHeld(FORWARD_KEYS) then forward = 1 elseif anyHeld(BACK_KEYS) then forward = -1 end
    if anyHeld(RIGHT_KEYS) then side = 1 elseif anyHeld(LEFT_KEYS) then side = -1 end
    if held(KEY_SPACE) then up = 1 elseif held(KEY_X) then up = -1 end

    local step = (held(KEY_SHIFT) and cfg.FastSpeed or cfg.MoveSpeed) * dt
    local yaw, pitch = math.rad(rot.yaw), math.rad(rot.pitch)
    local x = pos.x + (-math.sin(yaw) * math.cos(pitch) * forward + math.cos(yaw) * side) * step
    local y = pos.y + (math.cos(yaw) * math.cos(pitch) * forward + math.sin(yaw) * side) * step
    local z = pos.z + (math.sin(pitch) * forward + up) * step

    local dx, dy, dz = x - origin.x, y - origin.y, z - origin.z
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    if distance > cfg.MaxDistance then
        local ratio = cfg.MaxDistance / distance
        x, y, z = origin.x + dx * ratio, origin.y + dy * ratio, origin.z + dz * ratio
    end

    pos.x, pos.y, pos.z = x, y, z
end

local function setClean(on)
    clean = on
    pushState()
end

local function handleKeys()
    -- Read every key each frame so a key held on one screen does not fire on the next.
    local enter, back, hide = tapped(KEY_ENTER), tapped(KEY_BACKSPACE), tapped(KEY_H)
    local up = navTapped(Game.IsGameKeyboardNavUpPressed, "navUp")
    local down = navTapped(Game.IsGameKeyboardNavDownPressed, "navDown")
    local left = navTapped(Game.IsGameKeyboardNavLeftPressed, "navLeft")
    local right = navTapped(Game.IsGameKeyboardNavRightPressed, "navRight")
    local reset = tapped(KEY_R)

    if clean then
        if enter or back or hide then setClean(false) end
        return
    end

    if back then
        closeMode()
        return
    end
    if enter or hide then
        setClean(true)
        return
    end

    local count = #rows()
    if up then
        selected = (selected - 2) % count + 1
        pushState()
    elseif down then
        selected = selected % count + 1
        pushState()
    end
    if left then change(-1) elseif right then change(1) end

    if reset then
        values.zoom, values.roll = DEFAULT_FOV, 0
        pushState()
    end
end

Events.Subscribe("photomode:ready", function()
    pageReady = true
end, true)

Events.Subscribe("photomode:setLocked", function(name, locked)
    locks[tostring(name)] = locked and true or nil
end)

Events.Subscribe("photomode:setLanguage", function(lang)
    if lang == "en" or lang == "fr" then
        language = lang
        if active then pushState() end
    end
end)

Events.Subscribe("scriptInit", function()
    webui = WebUI.Create("resource://" .. Resource.GetCurrentName() .. "/UI/photo.html", 1920, 1080, true)

    Thread.Create(function()
        local keyWasDown = false
        while true do
            local down = held(cfg.Key)
            local toggled = down and not keyWasDown
            keyWasDown = down

            if not active then
                if toggled and canOpen() then openMode() end
            elseif toggled or next(locks) ~= nil or isDead() or Game.IsPauseMenuActive() then
                closeMode()
            else
                pcall(Game.HideHudAndRadarThisFrame)
                handleKeys()
                if active then
                    if not clean then moveCamera() else lastFrame = 0 end
                    applyCamera()
                end
            end
            Thread.Pause(0)
        end
    end)
end)

Events.Subscribe("resourceStop", function(resourceName)
    if resourceName == Resource.GetCurrentName() then closeMode() end
end)
