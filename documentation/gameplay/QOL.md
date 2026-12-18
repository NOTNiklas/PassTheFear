# Quality of life (QA-05)

## Audit (before QA-05)
| Feature | State before | QA-05 |
|---|---|---|
| Ground item labels + show-labels key | existed: Label3D per item, Alt held shows all | bigger labels (pixel size 0.006 → 0.0072), hover highlight, click to pick up, "Always show item labels" setting |
| Loot filter | none | Settings → Gameplay → Loot filter: show all / hide normal gear / hide normal and magic gear |
| Auto-pickup gold | there is no gold; shards (currency) and materials exist | shards and materials picked up when walked over (setting, default on) |
| Compare tooltips | existed for inventory and stash (`ItemCompare`) | now also on ground items under the mouse |
| Inventory / stash sort | none | "Sort" buttons (`Inventory.sort`) |
| Minimap markers | radar: enemies, portals, shrines, chests, loot | + waypoints, people, stash / trader / smithy, named exits |
| Area map | none | full-screen overlay (Tab / L3) |
| Key rebinding | none | Settings → Controls, persisted |
| Damage numbers toggle | none | Settings → Gameplay |
| Screen shake setting | existed (slider) | unchanged |
| Confirm dialogs | respec already armed by a double press (FP-07) | `ConfirmDialog` for selling and salvaging rare+ items |
| Resurrect at checkpoint | death screen only returned to camp | "Resurrect at checkpoint" outside hubs |

## Ground items (`scripts/world/world_item.gd`, `GameUI._update_loot_hover`)
- The label under the mouse (`WorldItem.label_at`, projected label rectangle) grows by 20 %, turns a
  lighter shade with a gold outline, and shows the item tooltip beside it, compared with the worn item
  (`Inventory.compare_target`), ending in "Click to pick up".
- Left click on a label picks the item up when the player is within 7 m (`PICKUP_REACH`), else "Too far
  away". The click is consumed in `GameUI._input`, so it never swings the weapon. Clicks over an open
  panel (any GUI control under the mouse) are ignored.
- Loot filter tiers hide the label and the beam of normal (tier 1) or normal and magic (tier 2) equipment.
  Flasks, shards, materials and rare or better items always show. Holding the label key or "Always show
  item labels" overrides the filter.
- Auto-pickup: currency and material items within 1.4 m go into the bags (checked every 0.15 s; nothing
  happens when there is no room, so no message spam).

## Sorting (`Inventory.sort`)
Gear first by slot (weapon, offhand, helmet, body, gloves, boots, belt, amulet, ring, artifact), best
rarity first, then flasks, support gems, shards and materials, column by column. If the grouped order
cannot fit, a size-first order is tried; if neither fits the grid is restored. No item is ever lost or
duplicated (test). Buttons: inventory (under the grid, right) and stash (top right).

## Maps
`Radar.marker(node)` describes every point of interest once (shape, colour, name) for both maps:
waypoint (blue diamond), exit / portal (blue ring, named after its target area), person (gold dot, NPC
name), stash / trader / smithy (bronze square), shrine, chest, loot.
`AreaMap` (Tab / L3, `scripts/ui/area_map.gd`): a translucent overlay centred on the player in the radar's
orientation; it fits its scale to the farthest point of interest (28–90 m), pins far markers to the rim,
names them (labels nudged apart), draws the path walked this visit and a legend. It takes no input;
play continues. Hidden while paused or dead.

## Key rebinding
See UI_AND_MENUS.md §4. Keyboard and mouse only; gamepad buttons are fixed. Binding a key that another
action uses swaps the two primary keys; secondary keys (arrow keys on movement) stay. The Help page's
Controls entry and every prompt follow the current bindings.

## Confirm dialogs (`scripts/ui/confirm_dialog.gd`)
`ConfirmDialog.ask(tree, title, text, confirm_label, action)`; GameUI owns the dialog (modal: dim
background, Cancel focused, Esc / B cancels). Used for selling a rare+ item to the trader (right click)
and salvaging a rare+ item at the smithy. Without a dialog in the tree (tests, tools) the action runs.

## Death
Outside a hub the death screen offers "Resurrect at checkpoint" (`AreaBase.respawn_at_checkpoint`: the
area is entered again at its waypoint when attuned, otherwise where the player came in; areas reset on
entry) and "Return to <hub>" (the region's hub name).

## Tests
`tests/integration/test_qol.gd`: settings and bindings persist (swap, secondary key kept, mouse buttons,
reset), the settings tabs and key capture, sort keeps every item without overlap, loot filter tiers and
auto-pickup, label rectangles and hover, damage-number toggle, confirm dialogs (cancel, confirm, rare vs
normal salvage), map markers, area map toggle, death screen buttons.
