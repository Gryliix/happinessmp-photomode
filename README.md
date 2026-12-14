# HappinessMP Photo Mode

A photo mode for [HappinessMP](https://happinessmp.net).
Press P, fly the camera around your character, set up the shot, then hide the menu and take your screenshot.

![Photo mode](docs/photomode-v1.1.png)

*[Version française plus bas](#français)*

## Install

1. Copy the `photomode` folder into your server's `resources` folder.
2. Add `<resource>photomode</resource>` to `settings.xml`.
3. Restart the server.

## Controls

| Key | Action |
|---|---|
| P | open / close |
| Mouse | look around |
| ZQSD or WASD | move |
| Space / X | up / down |
| Shift | move faster |
| Arrows | pick and change a setting |
| R | reset zoom and tilt |
| Enter | clean screen (press again to get the menu back) |
| Backspace | quit |

Settings in the menu: zoom, tilt, time, weather, cinema bars, vignette, grid.
Time and weather only change on the player's screen and are put back when they quit.

The script does not take the screenshot itself. Use your usual tool (PrintScreen, Win+Shift+S, Steam).

## Settings

Everything is in `photomode/config.lua`: key, language (`en` or `fr`), colour, maximum camera distance, speeds, mouse sensitivity, photo mode in vehicles, time and weather.

## From your other scripts (client)

```lua
Events.Call("photomode:setLocked", { "my_mode", true })  -- lock photo mode
Events.Call("photomode:setLocked", { "my_mode", false }) -- unlock it
Events.Call("photomode:setLanguage", { "fr" })

-- Hide your own HUD while photo mode is open
Events.Subscribe("photomode:visibilityChanged", function(open) end)
```

The [chatbox](https://github.com/Gryliix/happinessmp-chatbox) and the [weapon wheel](https://github.com/Gryliix/happinessmp-weapon-wheel) are locked automatically while photo mode is open.

## License

Free to use and modify. The "grylix.dev" credit in the menu must stay, and the script may not be sold. See [LICENSE](LICENSE).

---

## Français

Un mode photo pour [HappinessMP](https://happinessmp.net).
Appuie sur P, fais voler la caméra autour de ton perso, règle ton plan, cache le menu et prends ta capture.

### Installation

1. Copie le dossier `photomode` dans le dossier `resources` de ton serveur.
2. Ajoute `<resource>photomode</resource>` dans `settings.xml`.
3. Redémarre le serveur.

### Touches

| Touche | Action |
|---|---|
| P | ouvrir / fermer |
| Souris | regarder autour |
| ZQSD ou WASD | bouger |
| Espace / X | monter / descendre |
| Maj | aller plus vite |
| Flèches | choisir et changer un réglage |
| R | remettre le zoom et l'inclinaison |
| Entrée | écran propre (rappuie pour revoir le menu) |
| Retour | quitter |

Réglages dans le menu : zoom, inclinaison, heure, météo, bandes cinéma, vignette, grille.
L'heure et la météo changent seulement sur l'écran du joueur et reviennent quand il quitte.

Le script ne prend pas la capture lui-même. Utilise ton outil habituel (Impr écran, Win+Maj+S, Steam).

### Réglages

Tout est dans `photomode/config.lua` : touche, langue (`en` ou `fr`), couleur, distance maximum de la caméra, vitesses, sensibilité de la souris, mode photo en véhicule, heure et météo.

### Licence

Gratuit à utiliser et à modifier. La mention « grylix.dev » dans le menu doit rester, et le script ne peut pas être vendu. Voir [LICENSE](LICENSE).
