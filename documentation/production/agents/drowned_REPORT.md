# Drowned agent report – FP-10c/d/e Region III "The Sunken Crown": switches, hub, first two areas

Branch `worktree-agent-a444e2a832c43e42e`, reset to `claude/bold-knuth-ehkjew` 1f56a54 (v0.100015) before any
work. One commit. No version bump, nothing pushed. No bosses or quests made; `data/quests`, `data/bosses`,
`data/boss_phases` and `scripts/ai/boss*.gd` untouched.

## What was done
1. **FP-10c systems**
   - `LayoutPoint.SwitchStyle` SLUICE (`Sunk_Sluice`) and RUNE (`Sunk_Obelisk`).
     - The sluice wheel is rigged at build time (`Interactable.rig_sluice`: wheel, teeth, spokes and axle
       under a `Wheel` pivot) and turns twice, lighting its rune and a turquoise light.
     - The obelisk wakes its glyphs one by one, bottom to top, with a light pillar.
     - Both get prompts and default lines, and are built in their used state when the flag is already set.
   - `LayoutDoor.Model` VAULT (`Sunk_Vault_Door`): the stone disc and its fittings roll 3.5 m sideways into
     the wall, turning as they roll (`Door._set_leaves`, 2.2 s).
   - Ground ids `wet_flagstone`, `tidal_sand`, `kelp_mat`, `shallows` (new textures wetstone, tidesand,
     kelpmat and shallows from `build_ground.py`; imported with mipmaps, normal_map=2), plus `cliff_turf`
     and `salt_lane` (tints of existing textures).
   - A shrine whose look begins with `Sunk_` gets a breathing turquoise flame light (the Saltmere brazier).
2. **FP-10d Saltmere Landing (`saltmere`, hub III, level 11)**
   - Points of interest:
     - lighthouse shrine (Sunk_Brazier) with Tide-Reader Oriel
     - net-shed smithy
     - harbour with Old Tamsin
     - fish-market stash
     - central waypoint
     - cliff-stair arch portal to the Causeway
     - coast road portal to Thornwatch
   - Thornwatch: a third palisade gate (`_coast_road()` clears the palisade and towers along the road), a
     portal to Saltmere locked until `thornheart_defeated`, and the spawn `from_saltmere`.
   - `data/npcs/oriel.tres`: greetings change on `causeway_turning_tide` and `coral_thessane_defeated`; four
     lore topics; `quest_lines` is empty.
3. **FP-10e areas**
   - **Drowned Causeway (`causeway`, level 11)**
     - Currents: the tidal flats (1.5 m/s), the race (3 m/s), a canal, and two tide-pool whirlpools.
     - The Turning Tide at the Plaza of Tides (`causeway_turning_tide`): 3 waves, each from 3 culverts.
       The culverts open into whirlpools when the event starts.
     - A sluice ("Seal the culverts") sets `causeway_culverts_sealed`, which stills the culverts and leaves a
       chest.
     - Colossus lore sign; a VAULT alcove behind a rune obelisk (`causeway_vault`).
     - Portal to the Coral Quarter.
     - North-east portico: a sign placeholder plus the spawn `from_archive` (FP-10f).
     - 9 packs.
   - **Coral Quarter (`coral_quarter`, level 12)**
     - Three canals (5 m/s), each with a sluice and a guard pack: `coral_sluice_west/north/east`.
     - Each sluice also stills one side of the moat round the reading hall.
     - The hall's IRON gate needs all three flags; a "Sluices closed n / 3" message tracks progress.
     - **Archivist Thessane**: FIXED rare tidecaller with +1 modifier and a guard. Sets
       `coral_thessane_defeated` and drops `tide_sigil` (`data/quest_items/tide_sigil.tres`).
     - Waypoint and pearl-altar shrine at the entry; a VAULT alcove (`coral_vault`); 6 packs.
   - SceneRouter: saltmere 11, causeway 11, coral_quarter 12, all with hub `saltmere`. The loading screen
     shows region III's name.
   - MusicDirector: new synthesized ambience loops `tide` (the three areas), `archive`, `vault` and
     `sanctum` (mapped already for FP-10f/h).
   - Loading art: `assets/ui/loading/{saltmere,causeway,coral_quarter}.jpg`.
4. **Tests:** `tests/integration/test_sunken_areas.gd`, 8 tests:
   - sluice stills a current
   - rune obelisk plus vault door
   - grounds and brazier shrine
   - markers reference existing content
   - coast road opens after the Mother
   - Saltmere is hub III
   - Causeway currents and Turning Tide
   - Coral sluices and Thessane

   `test_bloodwood_areas.gd`: the Thornwatch gate count goes from 2 to 3.
5. **Docs:**
   - `REGION_SUNKEN_CROWN.md` §4.1–4.3 "as built"
   - `REGION_SYSTEMS.md`: switch styles, VAULT door, ground ids
   - `PERFORMANCE_BUDGETS.md`: Region III rows
   - `MASTER_TASK_LIST.md`: FP-10c/d/e COMPLETED

## Quest hooks for the tides block (FP-10g)
- Q10: enter `saltmere`, talk to `oriel`.
- Q11: event flag `causeway_turning_tide`, interact flag `causeway_culverts_sealed`.
- Q12: interact flags `coral_sluice_west`, `coral_sluice_north`, `coral_sluice_east`; flag
  `coral_thessane_defeated`; item `tide_sigil`.
- S3: vault flags `causeway_vault`, `coral_vault`.
- Tide Archive entrance: Causeway spawn `from_archive` at the portico. FP-10f replaces the sign there with
  a portal.

## Checks
- `tools/run_tests.sh`: the full suite ran 377 passed and 8 failed. All 8 failures were the new ground
  textures' mipmap import setting. After fixing that, only the affected tests were re-run
  (`TEST_FILTER=ashmark_kit,launch_flow,sunken`): 28 passed, 0 failed. The full suite was not run again.
- Smoke run: `SMOKE RESULT: 0 failures`. `INPUT_TEST=1` run: `INPUT RESULT: 0 failures`.
- Perf: every BUDGET line PASS. Single run, all four areas in one `PERF=1 PERF_AREAS=…` command:

  | Area | Enemies | Enemy AI | Process | Physics | Nodes |
  |---|---|---|---|---|---|
  | saltmere | 0 | 0.00 ms | 2.42 ms | 1.66 ms | 1 024 |
  | causeway | 47 | 0.88 ms | 4.41 ms | 5.00 ms | 2 704 |
  | coral_quarter | 50 | 1.08 ms | 4.05 ms | 4.75 ms | 3 022 |
  | thornwatch | 0 | 0.00 ms | 3.14 ms | 1.55 ms | 1 185 |

## Known issues
- Headless only: `Parameter "material" is null` errors when the Coral Quarter's tinted enemy models (FP-10a
  reuses: crownguard and others) are freed. This is the dummy-renderer artefact already noted for the
  Glade. Tests pass.
- The Tide Archive exit is a sign placeholder until FP-10f.
- The areas read somewhat monotone blue-grey; a colour pass could come with FP-10h.

## Files outside the region's own files
`scripts/world/{area_base,interactable,door,ground_kit}.gd`, `scripts/world/layout/{layout_point,layout_door}.gd`,
`scripts/core/scene_router.gd`, `scripts/boot/loading_screen.gd`, `scripts/fx/music_director.gd`,
`blender/environment/build_ground.py`, `tools/layout/areas/thornwatch.gd` + `scenes/world/thornwatch.tscn`,
`tests/integration/test_bloodwood_areas.gd`.
