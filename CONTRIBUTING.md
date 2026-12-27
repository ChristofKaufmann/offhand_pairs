# Contributing to Offhand Pairs

This file describes the mod in detail: its behaviour, how it works, the API for other mods and the tests. Players find an overview in [README.md](README.md). Background on why the code is the way it is, learned by trying things out, is in [AGENTS.md](AGENTS.md).

Bug reports and pull requests are welcome. Please add user-facing changes to [CHANGELOG.md](CHANGELOG.md) under `Unreleased`.

## Behaviour in detail

- The second offhand slot is shown above the game's offhand slot in the inventory, and to its left on the inventory page of the creative inventory. The game's slot (lower or right) holds the item for odd hotbar slots, the new one (upper or left) the item for even slots. Each item stays in its slot, whichever is in use.
- A frame surrounds the two slots. The double arrow between them swaps the two items: the item for odd hotbar slots becomes the one for even slots and the other way round.
- Select hotbar slots as usual, with the number keys or the mouse wheel. When the selection changes between an odd and an even slot, the offhand item changes with it.
- If only one of the two slots holds an item, that item stays in use whichever hotbar slot is selected. For example, with torches but no shield yet, you keep the torches while switching between pickaxe and sword. Once the other slot gets an item, the pairs apply again.
- The second slot accepts the same items as the game's offhand slot. In Mineclonia these are items made for the offhand, such as shields, torches, totems, bows, crossbows, tridents, fishing rods, shears and flint and steel; in VoxeLibre any item.
- Shift-click moves the item from the second slot to the main inventory, where the game does this for its own slot.
- Both offhand items are dropped on death, unless the game keeps the inventory.
- The switch happens on the server, at its next step after the selection changes: about 0.1 seconds in singleplayer, plus the ping on a server.
- Switching to the other pair while blocking with a shield ends the block, unless the other item is a shield too.
- What the offhand item does is up to the game. In VoxeLibre, for example, torches in the offhand give light but cannot be placed from it.

## How it works

Everything in the game (shields, light, the offhand HUD slot, using the offhand item) uses the item in the game's offhand inventory list. The mod keeps the item in use there and the other one in an extra list, `offhand2`, and swaps the two when the selection changes between an odd and an even slot (or when only the other slot holds an item). The inventory shows the two lists the other way round while the second item is in use, so that each item stays in its place.

[Sharp Inventory](https://content.luanti.org/packages/Legacy_Tall_grass/sharp_inventory/), an optional dependency, puts three buttons above the game's offhand slot, where the second slot goes. The mod moves Help and Player settings to the row below the craft grid and leaves out the Gear button there, because the Gear tab at the top opens the same page. If Sharp Map is installed too, its button takes one place in that row; Help then stays in the column and shares the top with Advancements, both smaller. If the buttons are not found at the expected places, nothing is moved.

The mod needs the `mcl_inventory` and `mcl_formspec` mods of Mineclonia and VoxeLibre (game ID `mineclone2`).

## API

- `offhand_pairs.get_stack(player, pair)` returns the offhand item of pair 1 (odd hotbar slots) or 2 (even slots).
- `offhand_pairs.get_active(player)` returns the pair whose item is in the game's offhand slot.

## Translations

The files `locale/offhand_pairs.<language>.tr` translate the mod's description (`mod.conf`) and the tooltip of the swap button. Luanti 5.9 and later shows the translated description in the content list of the main menu, and ContentDB on the package page.

The left side of each line must match the English text exactly. When `description` in `mod.conf` changes, change it in every file as well. Keep translated descriptions within 200 characters; ContentDB cuts off the rest.

Corrections and further languages are very welcome: the translations other than German have not been checked by native speakers.

## Tests

`tests/run.sh <gameid> [display]` runs the scenarios in a real Luanti client in a virtual X display (needs `luanti`, `Xvfb`, `xdotool` and ImageMagick), e.g. `tests/run.sh mineclonia` or `tests/run.sh mineclone2`. With `CREATIVE=true`, it runs them in creative mode and checks the creative inventory page. It prints a result per scenario and the place of the log and the screenshots.

`tests/screenshots.sh [display]` takes the screenshots for the README in Mineclonia and draws the colored lines with `tests/draw_lines.py` (also needs `rsvg-convert` and `python3`).
