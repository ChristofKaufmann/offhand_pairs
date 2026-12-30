# Offhand Pairs

[![ContentDB](https://content.luanti.org/packages/ChristofKaufmann/offhand_pairs/shields/title/)](https://content.luanti.org/packages/ChristofKaufmann/offhand_pairs/) [![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE) [![Luanti 5.4+](https://img.shields.io/badge/Luanti-5.4%2B-informational)](https://www.luanti.org/) [![Games: Mineclonia, VoxeLibre](https://img.shields.io/badge/games-Mineclonia%20%7C%20VoxeLibre-green)](https://content.luanti.org/packages/?type=game)

A Luanti mod for Mineclonia and VoxeLibre that adds a second offhand slot. Odd hotbar slots (1, 3, 5, 7, 9) go with the first offhand item, even slots (2, 4, 6, 8) with the second one, so the offhand item changes with the hotbar slot you select. For example, put a pickaxe in slot 1 and torches in the first offhand slot, a sword in slot 2 and a shield in the second offhand slot: selecting the pickaxe gives you the torches, selecting the sword the shield.

<img src="screenshots/inventory-mineclonia.webp" width="560" alt="Inventory with two offhand slots: teal lines lead from hotbar slots 1 and 3 (pickaxe, carrots) to the first offhand slot with torches, orange lines from slots 2 and 4 (sword, bow) to the second one with a shield">

| Slot 1 selected: pickaxe and torches | Slot 2 selected: sword and shield |
| --- | --- |
| ![Player with pickaxe and torch, a teal line leads from hotbar slot 1 to the offhand slot](screenshots/slot1-mineclonia.webp) | ![Player with sword and shield, an orange line leads from hotbar slot 2 to the offhand slot](screenshots/slot2-mineclonia.webp) |

## Overview

- The second offhand slot is shown next to the game's offhand slot in the inventory, also in creative mode. Each item stays in its slot, whichever is in use.
- Select hotbar slots as usual, with the number keys or the mouse wheel; the offhand item changes with them.
- The double arrow between the two slots swaps their items.
- If only one of the two slots holds an item, that item stays in use whichever hotbar slot is selected.
- The second slot accepts the same items as the game's offhand slot, and what an offhand item does is up to the game.
- Both offhand items are dropped on death, unless the game keeps the inventory.

## Compatibility

Works with Mineclonia and VoxeLibre, in survival and creative mode. Tested with Mineclonia and VoxeLibre 0.92.4 on Luanti 5.18.

## Goes well with

- [Sharp Inventory](https://content.luanti.org/packages/Legacy_Tall_grass/sharp_inventory/) (Mineclonia): sorts your inventory and chests. Offhand Pairs moves some of its buttons to make room for the second slot; the Gear page is opened with the tab at the top.
- [Light Works](https://content.luanti.org/packages/Legacy_Tall_grass/light_works/) (Mineclonia): a torch in the offhand lights up your surroundings, so you can mine with light and switch to sword and shield for a fight. VoxeLibre has this light built in.
- [Deluxe Lighting](https://content.luanti.org/packages/HenryZellie/deluxe_lighting/) (Mineclonia): alternative torch light mod.

## Installation

In the main menu of Luanti, open *Content → Browse online content*, search for "Offhand Pairs" and install it. Then enable the mod for your world.

Alternatively, copy or clone this folder into the `mods` folder of your Luanti user directory.

## Removing the mod

Take the item out of the second slot first. Without the mod, the slot is not shown and the item stays hidden in it; it is back when the mod is added again.

## More

- [CHANGELOG.md](CHANGELOG.md): changes between versions.
- [CONTRIBUTING.md](CONTRIBUTING.md): the behaviour in detail, how the mod works, the API for other mods and tests.

## License

MIT, see [LICENSE](LICENSE).
