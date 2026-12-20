# Lamps agent report – FP-12c/d/e Region V: styles, Lampwick Gate, the Hollow Boulevards, the Stopped Quarter

Worktree branch reset to `claude/bold-knuth-ehkjew` (e7ab60b, FP-12a/b) before any work. One commit. No version
bump, nothing pushed, no Meshy calls. No quests (`data/quests`), Region IV quest lines or Region IV area files
were touched, except the minimal Emberrest north road.

## What was built
- **FP-12c styles**
  - Switch styles `clock` (`Echo_Clock_Gears`: three gear wheels and a pendulum run on), `mirror` (`Echo_Mirror`:
    the leaning glass swings upright and throws a beam) and `lamp` (`Echo_Street_Lamp`: dark glass, lit warm).
  - Door model `ARCHIVE` (`Echo_Arch`): bronze leaves slide into the piers, a violet veil of stilled air fades,
    the arch's clock hands spin, the medallion lights.
  - Echo fountain shrine light (warm lamp in the Recorder's hand). `Hazard.player_only` for Ossory's aura.
- **FP-12d Lampwick Gate** (hub, level 21): fountain shrine, smithy, Old Tamsin's wagon (trader), stash,
  waypoint, Lamplighter Maren, Pell the bookbinder; the lamplit north gate to the Boulevards; the south road to
  Emberrest. Emberrest's north road (composed last, gated by `sunswallower_defeated`). Routing, loading-screen
  region line, loading art, ambience `city` and `clocks`.
- **FP-12e the Hollow Boulevards** (21): avenues, ring road, dry river and bridge; 3 stilled crossroads (west
  one lit away); the Last Parade event (3 stilled fields on the plaza, 9 waves, parade lamp → reward chest);
  mirror-opened alcove (S5); 53 monsters.
- **FP-12e the Stopped Quarter** (22): three tower courts with clock hands; all three restart the quarter and
  open the bell court's archive gate; **Bellwarden Ossory** (rare Archive Warden, +1 modifier, +70 % life,
  player-only stilled-time aura) drops the Hour Key; clockwork-opened hidden workshop (S5); 57 monsters.
- Shared helper `tools/layout/echo_city.gd` (blocks of townhouse fronts, lamps, stilled fields).
- **Tests:** `tests/integration/test_echo_areas.gd`, 8 tests.

## Results
- Full suite: **RESULT: 452 passed, 0 failed**; no GDScript warnings.
- Smoke: **SMOKE RESULT: 0 failures**.
- Perf: **0 budget warnings** (rows in PERFORMANCE_BUDGETS.md).

| Area | Enemies | Enemy AI ms | Process ms | Physics ms | Nodes | Worst frame |
|---|---|---|---|---|---|---|
| lampwick | 0 | 0.00 | 0.99 | 0.63 | 1 019 | 8 ms |
| hollow_boulevards | 53 | 0.83 | 2.90 | 3.59 | 3 505 | 12 ms |
| stopped_quarter | 57 | 0.75 | 3.43 | 2.53 | 3 382 | 10 ms |

## Ids for the quests and the next areas (FP-12f–h)
- **Flags:** `sunswallower_defeated` (north road gate); `hollow_boulevards_last_parade` (event won),
  `hollow_boulevards_parade_lamp`, `hollow_boulevards_west_lamp`, `hollow_boulevards_alcove`;
  `stopped_quarter_hand_west`, `stopped_quarter_hand_south`, `stopped_quarter_hand_east`,
  `stopped_quarter_time_restarted`, `stopped_quarter_ossory_defeated`, `stopped_quarter_alcove`.
- **Event:** `hollow_boulevards_last_parade`. **Encounter:** `bellwarden_ossory`. **Item:** `hour_key`.
- **NPCs:** `maren`, `pell` (topics only; quest lines are FP-12h). Maren's greetings read
  `hollow_boulevards_parade_lamp` and `stopped_quarter_ossory_defeated`.
- **Spawns:**
  - emberrest: `from_lampwick`;
  - lampwick: `default`, `from_emberrest`, `from_boulevards`, `waypoint`;
  - hollow_boulevards: `default`, `from_lampwick`, `from_quarter`, `from_galleries` (Mirror Galleries stair,
    a SIGN placeholder at screen (0, 58.5)), `waypoint`;
  - stopped_quarter: `default`, `from_boulevards`, `from_archive` (Great Archive road, a SIGN placeholder at
    screen (0, 53)).
- FP-12f/g replace those two signs with portals (`mirror_galleries`/`from_boulevards`,
  `great_archive`/`from_quarter` or as they choose) and add the router entries.

## Files touched outside my own
`scripts/world/area_base.gd`, `interactable.gd`, `door.gd`, `hazard.gd`, `layout/layout_point.gd`,
`layout/layout_door.gd`; `scripts/core/scene_router.gd`; `scripts/boot/loading_screen.gd`;
`scripts/fx/music_director.gd`; `tools/layout/areas/emberrest.gd` + `scenes/world/emberrest.tscn` (only
additions: the original unique ids were kept after the `--fresh` recompose, so the scene diff adds 40 lines and
removes none — redo that step if Emberrest is ever recomposed); docs (REGION_CITY_OF_ECHOES §7/§13,
MASTER_TASK_LIST, PERFORMANCE_BUDGETS).

## Known issues
- Street shadows between the tall fronts are deep; the lamps carry the streets, but away from them the
  Boulevards' ring road reads dark from the game camera.
- The Quarter's 57 monsters sit close to the 60 cap (echoes can add a few for 5 s).
- Ossory's aura also slows the player's projectiles that pass through it (stilled time does that everywhere).
- No waypoint in the Stopped Quarter (the plan names none; the Boulevards' plaza is one exit away).
