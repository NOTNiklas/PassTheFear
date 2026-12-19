# forge – FP-11f/g report (2026-12-19)

## Built
- **FP-11f, the Underforge** (`underforge`, level 18): seven walled chambers.
  - Heat-vent rows fire in turns (16 vents).
  - Four forge valves (VALVE style) open two forge locks: the Ember Gate and the Crucible Gate.
  - The glass cache (S4).
  - The stair down to the Crucible Deep.
- **FP-11f, the Crucible Deep** (`crucible_deep`, level 19): a round casting pit with lava pools.
  - **Anvilheart, the Forge Tyrant**, has 2 phases. Phase 2 adds heat-vent pools and two Cinder Constructs.
  - It drops the **Heart Ingot** and opens a portal home to Emberrest.
- **FP-11g, the Sun Temple** (`sun_temple`, level 20): the approach between the sun pillars, then the **Sun
  Gate** (SUN door), then the sanctum with lava gutters and a sun wheel.
  - **The Sunswallower** has 3 phases. They follow the plan's table: volley; vent pools and constructs; then the
    nova and the red-wind sandstorm edge.
- Shared helper: `tools/layout/forge_dungeon.gd`.
- Data:
  - enemies, bosses and phases for `anvilheart` and `sunswallower`;
  - the quest item `heart_ingot`;
  - registry targets, with the note "placeholder, own Meshy model pending".
- Loading art for all three areas.
- Tests:
  - `tests/integration/test_underforge.gd` (6 tests);
  - `tests/integration/test_sun_temple.gd` (4 tests).

## Results
- Full suite: 432 passed, 0 failed.
- Smoke: `SMOKE RESULT: 0 failures`.
- Perf: `PERF RESULT: 0 budget warnings`.

| Area | Nodes | Enemies | AI ms |
|---|---|---|---|
| underforge | 2 948 | 39 | 0.50 |
| crucible_deep | 1 037 | 6 | 0.07 |
| sun_temple | 1 631 | 12 | 0.32 |

## Ids
- **Areas and spawns:**
  - `underforge`: `default`, `from_dunes`, `from_crucible`.
  - `crucible_deep`: `default`, `from_underforge`.
  - `sun_temple`: `default`, `from_graveyard`.
- **Flags:**
  - valves: `underforge_valve_smelter`, `underforge_valve_quench`, `underforge_valve_bellows`,
    `underforge_valve_foundry`;
  - locks: `underforge_lock_ember`, `underforge_lock_crucible` (Q18 "open both forge locks");
  - S4 cache: `underforge_cache`;
  - bosses: `anvilheart_defeated`, `sunswallower_defeated`.
- **Gate:** the Sun Gate needs the flag `brass_vask_defeated` and the item `heart_ingot`.
- **Item:** `heart_ingot`.
- **Boss events:** `boss_defeated("anvilheart")`, `boss_defeated("sunswallower")`.

## Outside my areas
- `tools/layout/areas/glass_dunes.gd`: the south-stair sign is now a portal to `underforge`/`from_dunes`.
- `tools/layout/areas/brass_graveyard.gd`: the temple-road sign is now a portal to `sun_temple`/`from_graveyard`.
- Both scenes are recomposed; the only other scene changes are unique_id churn.
- `tests/integration/test_ember_areas.gd`: the portal expectations now include the two new portals.
- `scripts/core/scene_router.gd`: three new areas, each with hub `emberrest`.
- `scripts/fx/music_director.gd`: the three new areas use the `forge` bed.
- `assets/asset_registry.json`: two new targets.

## Known issues
- **Anvilheart's model differs from the plan.** The plan named the Slag Overseer, but that rig already stands in
  for Corallith and the Cinder Construct, so Anvilheart plays Gnarlmaw's HQ rig instead.
- **Placeholder models.** The Sunswallower plays the Thorn Mother's HQ rig, tinted gold. Both bosses still need
  their own Meshy models; no Meshy calls were made.
- **Forge-lock gate model.** The forge locks use the IRON gate with temple columns beside the jambs, not a
  dedicated forge-lock model.
- **Ambience.** There is no "temple" ambience bed yet.
- **Return portals.** Both boss return portals go to `emberrest`/`default`, because Emberrest has no
  `from_temple` spawn.
