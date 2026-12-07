# MinimapButtonButton Search Bar

![The search box above the MinimapButtonButton panel.](https://raw.githubusercontent.com/ceramicwhite/MinimapButtonSearch/main/docs/screenshots/search-box.png) ![Typing "atlas": one button stays bright, the rest are faded and grey.](https://raw.githubusercontent.com/ceramicwhite/MinimapButtonSearch/main/docs/screenshots/filtering.png)

Adds a search box above the [MinimapButtonButton](https://www.curseforge.com/wow/addons/minimapbuttonbutton) panel. Click it and type: the buttons that do not match are greyed out (faded, icon in grey) and the ones that do stay bright, so the one you want shows without hovering over them one by one. They keep their tooltips and still work when clicked.

- A button is found by its frame name, by the label its addon gives it, and by the addon's title when the addon's folder name goes with the button's name (a button named for `DBM-Core` is found by "deadly boss").
- Capitals, spaces and punctuation do not matter. Every word typed has to match, in any order.
- Escape clears the box. Enter keeps the search and gives the keyboard back to the game. Closing the panel clears it.
- The box sits above the panel, or under it when there is no room above or the main button is there.
- The box is not selected when the panel opens, so the keys you press then still go to the game.

## Install

Requires MinimapButtonButton (the game will not load this addon without it). Put the `MinimapButtonSearch` folder in `Interface/AddOns`. `scripts/package.sh` builds the zip.

## Limits

- It does not change MinimapButtonButton. It finds the panel as the one child of the frame `MinimapButtonButtonButton`; if that ever changes, it says so in chat and does nothing.
- Under ElvUI or Tukui the box keeps the plain tooltip look rather than their skin.
- With MinimapButtonButton's "auto close" on, the panel can close as the mouse moves from its main button to the box (the box is above the panel); reach it through the panel's buttons, or leave auto close off.
- The tests (`lua tests/run.lua`) run against a stand-in for the game's frames, so they cannot catch a way the client behaves differently.

## License

MIT. See `LICENSE`.
