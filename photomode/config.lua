--[[
    ============================================================
      PHOTO MODE
    ============================================================
      File     : config.lua, every setting is here.
      Author   : Grylix
      Site     : https://grylix.dev
      GitHub   : https://github.com/Gryliix
      Version  : 1.0 (14/12/2026)
      For      : HappinessMP
    ============================================================
]]

PhotoConfig = {
    Key = 80,                 -- key that opens and closes photo mode (80 = P)
    KeyLabel = "P",           -- key name shown on screen
    Language = "en",          -- "en" or "fr"
    AccentColor = "#a78bfa",  -- menu colour

    MaxDistance = 30.0,       -- how far the camera can go from the player (metres)
    MoveSpeed = 6.0,          -- metres per second
    FastSpeed = 18.0,         -- metres per second while SHIFT is held
    MouseSensitivity = 0.15,  -- degrees per mouse step
    InvertMouseX = false,
    InvertMouseY = false,

    AllowInVehicle = true,    -- photo mode works in a vehicle (the car is frozen)
    AllowTimeAndWeather = true, -- the player can change the hour and the weather, only on their screen
}
