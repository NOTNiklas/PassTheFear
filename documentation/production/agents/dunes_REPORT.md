# Dunes agent report – FP-11c/d/e Region IV: styles, Emberrest, the Glass Dunes, the Brass Graveyard

Branch `worktree-agent-ae95f30f6b53c0953`, reset to `worktree-agent-a32d629eac3c0f5ef` (492d36a, FP-11a/b)
before any work. One commit. No version bump, nothing pushed, no Meshy calls. No quests, bosses (Anvilheart,
the Sunswallower) or Region III data were touched.

## What was built
- **FP-11c styles**
  - Switch style `valve` (`Waste_Valve`): a hot pressure light and a three-turn wheel that cools the glass when closed.
  - Door model `SUN` (`Waste_Gate_Arch`): a brass grille that sinks into the floor while a sun disc lights up.
  - Furnace shrine light for `Waste_` shrine looks.
  - Sandstorm and vent motes now use a soft sprite (`Hazard.puff()`).
- **FP-11d Emberrest** (hub, level 16):
  - Furnace shrine with Idris, smithy, Tamsin's wagon (trader), Mirelle's stall, stash and waypoint.
  - The sun gate to the dunes, and the salt road to Saltmere.
  - In Saltmere, a portal gated by `drowned_emperor_defeated`. It was added last in `saltmere.gd` and recomposed; the diff only adds.
  - Ambience `amb_dunes`, a loading-screen region line, and loading art.
- **FP-11e The Glass Dunes** (16):
  - Rib-bowl event "The Red Wind": 9 waves under three rotating storm lanes, then a valve banks the wind-forge and a chest appears.
  - 4 sandstorms, a vent fissure (4 vents), an iron-door cache with a cooling valve, 9 packs plus a cache guard, and the waypoint at the skull.
- **FP-11e The Brass Graveyard** (17):
  - Three valves (N, S, E) each still a street storm. All three open the foreman's yard gate and still the yard storm.
  - Named elite **Foreman Vask**: a brass sentinel, rare, +1 modifier, +60 % life, with a fire aura. He drops the `sun_gear`.
  - A machine yard with 6 vents (closed by the south valve) and a lava channel, a cache, 6 packs, and a furnace shrine.
- **Tests:** `tests/integration/test_ember_areas.gd`, 8 tests.

## Results
- Full suite: **RESULT: 422 passed, 0 failed**. No warnings from the new files; the remaining owner warnings come from the Region III sluice and vault code, which predates this work.
- Smoke: **SMOKE RESULT: 0 failures**.
- Perf: **0 budget warnings**. The rows are in PERFORMANCE_BUDGETS.md.

| Area | Enemies | Enemy AI ms | Process ms | Physics ms | Nodes | Worst frame |
|---|---|---|---|---|---|---|
| emberrest | 0 | 0.00 | 0.98 | 0.83 | 1 138 | 8 ms |
| glass_dunes | 46 | 0.37 | 1.53 | 1.78 | 2 720 | 9 ms |
| brass_graveyard | 49 | 0.61 | 3.18 | 3.17 | 2 842 | 12 ms |

## Ids for the quests (FP-11f–h)
- **Flags**
  - Gate: `drowned_emperor_defeated`.
  - Dunes: `glass_dunes_red_wind` (event won), `glass_dunes_wind_banked` (valve), `glass_dunes_cache`.
  - Graveyard: `brass_valve_north`, `brass_valve_south`, `brass_valve_east`, `brass_storm_stilled` (all three closed), `brass_vask_defeated`, `brass_graveyard_cache`.
- **Event:** `glass_dunes_red_wind`.
- **Encounter:** `foreman_vask` (`unique_name` "Foreman Vask").
- **Quest item:** `sun_gear` ("The Sun Gear").
- **NPCs:** `idris` (Forge-Speaker), `mirelle` (Glassblower), `tamsin` (trader).
- **Spawns**
  - emberrest: `default`, `from_dunes`, `from_saltmere`, `waypoint`.
  - saltmere: `from_emberrest`.
  - glass_dunes: `default`, `from_emberrest`, `from_graveyard`, `from_underforge`, `waypoint`.
  - brass_graveyard: `default`, `from_dunes`, `from_temple`, `waypoint`.
- **Exits to wire later:** the dunes' south stair (towards the Underforge) and the graveyard's temple road are sign placeholders. Replace them with portals once those areas exist.

## Files touched outside my areas
- **Shared code:** `scripts/world/layout/layout_point.gd`, `scripts/world/layout/layout_door.gd`, `scripts/world/area_base.gd`, `scripts/world/interactable.gd`, `scripts/world/door.gd`, `scripts/world/hazard.gd` (FP-11a motes), `scripts/core/scene_router.gd`, `scripts/boot/loading_screen.gd`, `scripts/fx/music_director.gd`.
- **Saltmere:** `tools/layout/areas/saltmere.gd`, `scenes/world/saltmere.tscn`.
- **Docs:** REGION_EMBER_WASTE.md (§7, §9, new §13), MASTER_TASK_LIST.md, PERFORMANCE_BUDGETS.md.

## Known issues
- From the top-down review camera the palette stays warm-dominant; the game camera reads fine.
- Each hazard carries its own OmniLight. The graveyard reaches about 15 lights with Vask's aura; the budget is 12 push hazards and 16 vents, but the light count is closer to the cap than in Region III.
- The test runner sometimes prints "ObjectDB instances leaked at exit". The FP-11a/b tests do the same.
- Underforge and temple exits are placeholders, as noted above.
