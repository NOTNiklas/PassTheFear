# voidwalk: FP-13c/d/e report (2026-12-25)

## Built
- **FP-13c**
  - The anchor switch style (`LayoutPoint.SwitchStyle.ANCHOR`, on `Rift_Anchor`): its chains sag, then draw taut, and its stones turn from dark to blue.
  - The Rift Gate (`LayoutDoor.Model.RIFT`, on `Rift_Portal`): its ward fades and its swirl spins once it opens on flag(s) plus an item.
  - The beacon shrine light for any `Rift_*` shrine look.
- **FP-13d**
  - Meridian Watch: hub VI, level 26. It has the shrine, waypoint, stash, Corwen's smithy, Tamsin's trader and Wayfinder Sabeth.
  - Lampwick Gate's road east, gated by `nameless_archivist_defeated`. The `lampwick.tscn` diff only adds nodes.
  - Routing, the loading line, the loading art and the "void" ambience bed.
- **FP-13e**
  - The Shattered Approach: the Unmooring event, its anchor and reward chest, wells, slabs, the S6 ledge, exits.
  - The Drifting Isles: three anchors, causeways, wells, Kessra the Unmoored and the Lodestone, the S6 ledge.
  - Shared helpers: `RiftArea` (runtime fall return) and `tools/layout/rift_isles.gd` (islands, rims, bridges, causeways, wells).

## Checks
- Full suite: `RESULT: 491 passed, 0 failed`. The new file `tests/integration/test_rift_areas.gd` has 6 tests.
- Smoke: `SMOKE RESULT: 0 failures`.
- Perf: `PERF RESULT: 0 budget warnings` (rows in PERFORMANCE_BUDGETS.md).
- Renders reviewed: top and game shots for all three areas, plus the loading art.

## Ids for quests and the next areas
- Flags:
  - `shattered_approach_unmooring` (event won)
  - `shattered_approach_anchor`
  - `drifting_isles_anchor_east`, `drifting_isles_anchor_north`, `drifting_isles_anchor_west`
  - `drifting_isles_anchored`
  - `drifting_isles_kessra_defeated`
- Event: `shattered_approach_unmooring`.
- Encounter: `kessra`.
- Quest item: `lodestone`.
- NPCs: `sabeth`, `corwen`. They have no quest lines yet.
- Spawns:
  - meridian_watch: `default`, `from_lampwick`, `from_approach`, `from_first_isle`
  - shattered_approach: `default`, `from_watch`, `from_isles`, `from_spire`
  - drifting_isles: `default`, `from_approach`, `from_void_heart`
  - lampwick: `from_meridian`
- Placeholders (SIGN, screen coordinates):
  - The Inverted Spire stair at (0, 51) on the Approach.
  - The Void Heart ring at (-3, 45.2) on the Isles.

## Files touched outside my own
- `scripts/world/layout/layout_point.gd` and `layout_door.gd`: the enum values.
- `scripts/world/area_base.gd`: the RIFT colours, the shrine light and the anchor switch.
- `scripts/world/interactable.gd`: the anchor.
- `scripts/world/door.gd`: the Rift Gate.
- `scripts/core/scene_router.gd`, `scripts/boot/loading_screen.gd`, `scripts/fx/music_director.gd`.
- `scripts/world/ground_kit.gd`: `rift_abyss` toned down (tint 0.55/0.68, emission 0.75); at full strength it drowned the islands in the renders.
- `tools/layout/areas/lampwick.gd` and `scenes/world/lampwick.tscn`: additions only.

## Known issues
- A crumbling slab looks like a flat dark square until it falls. This is the FP-13a hazard visual.
- Kessra's landing well relies on the ravager's `charging` mode ending. If her charge is interrupted, a well still opens where she stops.
- The reward chest of the Unmooring appears when the anchor flag turns on, not when the area is rebuilt. That is fine, because the anchor is used once.
