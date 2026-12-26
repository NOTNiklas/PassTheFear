# hearthdeep: FP-14c/d/e report (2026-12-26)

## Built
- **FP-14c**
  - The clamp switch style (`LayoutPoint.SwitchStyle.CLAMP`, on `Heart_Vein_Clamp`, prompt "Clamp the vein"). When clamped, the screw wheel turns two turns down, the jaws close, the vein crest goes dark and the light turns gilt.
  - The Heart Gate (`LayoutDoor.Model.HEART`, on `Heart_Gate`). On flag(s) plus items, the membrane draws up into the arch and the seam lights gilt.
  - The vigil-altar shrine light for any `Heart_*` shrine look.
- **FP-14d**
  - Hearthdeep: hub VII, level 31. It has the altar shrine, waypoint, stash, Brannoch's smithy, Tamsin's trader and Keeper Yselde.
  - Meridian Watch's Root Stair, gated by `void_architect_defeated`. The `meridian_watch.tscn` diff only adds nodes (47 lines).
  - Routing, the loading line, the loading art and the "hollow" ambience bed.
  - NPCs `yselde` and `brannoch`, with greetings and topics but no quest lines. The quest item `ember_caul`.
- **FP-14e**
  - The Ribwall Descent: the rib hall, the First Beat (4 veins and 2 inversions on wave 1), its clamp and reward chest, road veins, the S7 ledge, exits.
  - The Unmade Shallows: three clamps that still the central circle, inversion rings, veins, Ysolt the Twice-Born (each mend opens a fold under the player) and the Ember Caul, the S7 ledge.
  - Shared helpers: `HeartArea` (runtime vein aim, runtime hazards) and `tools/layout/heart_hollow.gd` (cavern walls, niches, rib passages, veins, inversions, clamps).

## Checks
- Full suite: `RESULT: 538 passed, 0 failed`; `compiled 350 scripts, 0 broken`. The new file `tests/integration/test_heart_areas.gd` has 6 tests.
- Smoke: `SMOKE RESULT: 0 failures`.
- Perf: `PERF RESULT: 0 budget warnings`. Enemies: 0, 48 and 51. The rows are in PERFORMANCE_BUDGETS.md.
- Renders reviewed: top and game shots for all three areas and the Root Stair, the veins and folds up close, and the loading art.

## Ids for quests and the next areas
- Flags:
  - `ribwall_descent_first_beat` (event won)
  - `ribwall_descent_clamped`
  - `unmade_shallows_clamp_north`, `unmade_shallows_clamp_east`, `unmade_shallows_clamp_west`
  - `unmade_shallows_stilled`
  - `unmade_shallows_ysolt_defeated`
- Event: `ribwall_descent_first_beat`.
- Encounter: `ysolt`.
- Quest item: `ember_caul`.
- NPCs: `yselde`, `brannoch`. They have no quest lines yet.
- Spawns:
  - hearthdeep: `default`, `from_meridian`, `from_descent`
  - ribwall_descent: `default`, `from_hearthdeep`, `from_shallows`, `from_vaults`
  - unmade_shallows: `default`, `from_descent`, `from_heart_chamber`
  - meridian_watch: `from_hearthdeep`
- Placeholders (SIGN, screen coordinates):
  - The Marrow Vaults skull at (4, 55.5) on the Descent (spawn `from_vaults` (0, 53)).
  - The Heart Chamber road at (55.5, -2) on the Shallows (spawn `from_heart_chamber` (52.5, 0)).
- Hidden-ledge chests (S7): the Descent at (-50, 31), the Shallows at (44, 45).

## Files touched outside my own
- `scripts/world/layout/layout_point.gd` and `layout_door.gd`: the enum values.
- `scripts/world/area_base.gd`: the HEART colours, the shrine light and the clamp switch.
- `scripts/world/interactable.gd`: the clamp rig and animation.
- `scripts/world/door.gd`: the Heart Gate.
- `scripts/core/scene_router.gd`, `scripts/boot/loading_screen.gd`, `scripts/fx/music_director.gd`.
- `tools/layout/areas/meridian_watch.gd` and `scenes/world/meridian_watch.tscn`: additions only.

## Known issues
- No `marrow_seal` quest item exists yet (FP-14f). The Heart Gate test uses `lodestone` as the second item.
- From high cameras, the fossil ground outside the Hearthdeep walls looks walkable. The walls block it.
- The back wall of the Hearthdeep south niche fades when it stands in front of the camera at the portal.
- The Descent's road veins have no off flag: they stay live for good, by design.
