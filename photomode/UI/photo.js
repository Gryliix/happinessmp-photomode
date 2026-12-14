/*
    ============================================================
      PHOTO MODE
    ============================================================
      Draws the menu from the state sent by photo.lua.

      File     : UI/photo.js
      Author   : Grylix
      Site     : https://grylix.dev
      GitHub   : https://github.com/Gryliix
      Version  : 1.0 (14/12/2026)
      For      : HappinessMP
    ============================================================
*/

(function () {
    // Secondary branding source: assembled at runtime rather than stored as one token.
    var BRAND_PARTS = ["gry", "lix", ".", "dev"];
    var brandObserver = null;

    function ensureBrand(brandFromLua) {
        var panel = document.getElementsByClassName("panel")[0];
        if (!panel) return;

        var footer = document.getElementById("brand");
        if (!footer) {
            footer = document.createElement("div");
            footer.id = "brand";
            footer.className = "foot";
            footer.setAttribute("aria-label", BRAND_PARTS.join(""));
            panel.appendChild(footer);
        }

        var brand = (typeof brandFromLua === "string" && brandFromLua.length)
            ? brandFromLua
            : BRAND_PARTS.join("");
        footer.textContent = brand;
        footer.setAttribute("data-brand", brand);
        footer.setAttribute("aria-label", brand);

        // If the footer node is removed while the menu is open, restore it.
        if (!brandObserver && typeof MutationObserver !== "undefined") {
            brandObserver = new MutationObserver(function () {
                if (!document.getElementById("brand")) ensureBrand(brand);
            });
            brandObserver.observe(panel, { childList: true });
        }
    }

    var TEXTS = {
        en: {
            title: "Photo mode",
            rows: { zoom: "Zoom", roll: "Tilt", hour: "Time", weather: "Weather", bars: "Cinema bars", vignette: "Vignette", grid: "Grid" },
            weathers: ["Extra sunny", "Sunny", "Windy", "Cloudy", "Rain", "Drizzle", "Fog", "Storm"],
            on: "On", off: "Off",
            move: "Move", mouse: "Mouse", look: "Look", updown: "Up / down", fast: "Fast",
            settings: "Settings", shot: "Clean screen", reset: "Reset", quit: "Quit",
            space: "SPACE", shift: "SHIFT", enter: "ENTER", backspace: "BACKSPACE", arrows: "ARROWS"
        },
        fr: {
            title: "Mode photo",
            rows: { zoom: "Zoom", roll: "Inclinaison", hour: "Heure", weather: "Météo", bars: "Bandes cinéma", vignette: "Vignette", grid: "Grille" },
            weathers: ["Grand soleil", "Soleil", "Vent", "Nuageux", "Pluie", "Bruine", "Brouillard", "Orage"],
            on: "Oui", off: "Non",
            move: "Bouger", mouse: "Souris", look: "Regarder", updown: "Monter / descendre", fast: "Vite",
            settings: "Réglages", shot: "Écran propre", reset: "Réinitialiser", quit: "Quitter",
            space: "ESPACE", shift: "MAJ", enter: "ENTRÉE", backspace: "RETOUR", arrows: "FLÈCHES"
        }
    };

    function byId(id) {
        return document.getElementById(id);
    }

    function toggle(id, visible) {
        byId(id).classList.toggle("hidden", !visible);
    }

    function valueText(name, state, t) {
        if (name === "zoom") return "x" + (45 / state.zoom).toFixed(1);
        if (name === "roll") return state.roll + "°";
        if (name === "hour") return (state.hour < 10 ? "0" : "") + state.hour + ":00";
        if (name === "weather") return t.weathers[state.weather];
        return state[name] ? t.on : t.off;
    }

    function hint(keys, label) {
        return "<span>" + keys.map(function (k) { return "<i class='key'>" + k + "</i>"; }).join("") + label + "</span>";
    }

    function render(state) {
        var t = TEXTS[state.language] || TEXTS.en;
        document.documentElement.style.setProperty("--accent", state.accent);
        ensureBrand(state.brand);

        byId("title").textContent = t.title;
        byId("rows").innerHTML = state.rows.map(function (name, i) {
            return "<li" + (i === state.selected ? " class='selected'" : "") + "><span>" + t.rows[name] +
                "</span><span class='value'>" + valueText(name, state, t) + "</span></li>";
        }).join("");

        byId("help").innerHTML =
            hint(["ZQSD / WASD"], t.move) +
            hint([t.mouse], t.look) +
            hint([t.space, "X"], t.updown) +
            hint([t.shift], t.fast) +
            hint([t.arrows], t.settings) +
            hint(["R"], t.reset) +
            hint([t.enter], t.shot) +
            hint([t.backspace, state.keyLabel], t.quit);

        toggle("bars", state.bars);
        toggle("vignette", state.vignette);
        toggle("grid", state.grid);
        toggle("ui", !state.clean);
    }

    Events.Subscribe("photomode:state", function (json) {
        render(JSON.parse(json));
    });

    Events.Subscribe("photomode:show", function (visible) {
        toggle("photo", visible);
    });

    Events.Call("photomode:ready", []);
})();
