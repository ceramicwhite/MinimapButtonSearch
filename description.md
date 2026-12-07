# MinimapButtonSearch

**Find a minimap button without hovering over each one.** Adds a search box above the [MinimapButtonButton](https://www.curseforge.com/wow/addons/minimapbuttonbutton) panel. Click it and type: the buttons that do not match fade and turn grey, and the ones that do stay bright.

Needs **MinimapButtonButton**. Works on every client MinimapButtonButton does, **WoW Forever** included.

## How it works

- **Type to find.** A button is found by its name, by the label its addon gives it, and by the addon's title: typing "deadly boss" finds the Deadly Boss Mods button.
- **Capitals, spaces and punctuation do not matter.** Every word you type has to match, in any order.
- **Greyed buttons still work.** They keep their tooltips and respond to clicks. They are only faded so the match stands out.
- **Escape clears the search.** Enter keeps it and gives the keyboard back to the game. Closing the panel clears it.
- **The box is not selected when the panel opens**, so the keys you press then still go to the game: click it to type.
- **It stays out of the way.** The box sits above the panel, or under it when there is no room above or the main button is there.

## Good to know

- It does not change MinimapButtonButton, so updating that addon will not undo it. If MinimapButtonButton ever changes so that the panel cannot be found, MinimapButtonSearch says so in chat and does nothing.
- Under ElvUI or Tukui the box keeps the plain tooltip look rather than their skin.
- With MinimapButtonButton's "auto close" on, the panel can close as the mouse goes from its main button up to the box. Reach the box through the panel's buttons, or leave auto close off.
- Checked only against a stand-in for the game's interface, not yet in the game itself.

Source and issues: https://github.com/ceramicwhite/MinimapButtonSearch (MIT license).
