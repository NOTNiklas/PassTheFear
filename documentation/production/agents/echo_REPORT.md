# Echo agent report – FP-12a/b Region V "The City of Echoes": plan, echoes, stilled time, enemies, kit

Branch `worktree-agent-a9b9276e92a526691`, reset to `claude/bold-knuth-ehkjew` 3790037 before any work.
One commit; no version bump; nothing pushed.

Not done (later tasks, or off limits):
- No Meshy calls.
- No areas, quests, NPCs or boss data were made (those are FP-12c–h).
- The Region IV quest, NPC and area files and LegendaryEffects were not touched.

## What was done
1. **Plan:** `documentation/gameplay/REGION_CITY_OF_ECHOES.md`, structured like the Ember Waste plan.
   - Story: Ostravel, the Recorders' city, and the Great Archive; the fifth fragment is *memory*.
   - Six areas:
     - `lampwick` (hub, level 21);
     - `hollow_boulevards`, `stopped_quarter`, `mirror_galleries`, `hall_of_reflections`;
     - `great_archive` (level 25).
   - The way in is the Emberrest north road after `sunswallower_defeated`.
   - Two new mechanics: echoes and stilled time.
   - Six enemies; named rare Bellwarden Ossory; mini-boss Selvane, the Mirrored Duke.
   - Main boss **the Nameless Archivist** (`nameless_archivist`), with a three-phase table.
   - Also: Q20–Q24 and S5, NPCs Maren and Pell, three uniques, the asset plan, FP-12a–h, the perf budget,
     acceptance, and the as-built section (§12).
   - `MASTER_TASK_LIST.md`: FP-12 is IN PROGRESS with the plan link; rows FP-12a–h added, with a and b
     COMPLETED.
2. **FP-12a systems**
   - **Echoes:**
     - `EnemyDefinition.death_echo` is the chance that a dying enemy rises as an echo on the spot.
     - `Enemy.become_echo(time)`: 30 % life, 40 % less damage, translucent violet via the new
       `CharacterVisual.set_ghost` (cached alpha copies), fades after 5 s, no rewards.
     - No echo from a boss, a minion, an echo, or a lightning killing blow.
   - **Stilled time:** `Hazard` kind `time_slow`.
     - Applies the new status `timeslow` (slow 0.4, "Time-Slowed", own 128 px icon) to the player and to
       ordinary enemies; bosses are unaffected.
     - Projectiles slow to 35 % inside (`Hazard.time_scale_at`, used by `Projectile`).
     - Looks: violet glow, still motes, a turning dial of ticks. `off_flag` stills it.
     - `LayoutHazard` exposes the kind.
   - **Boss:** `edge_kind "time_slow"` (the still margin, 18 pieces), `pool_kind "time_slow"`, and
     `BossPhaseData.summon_echo_time` (summons rise as echoes). `Boss._summon` returns what it spawned.
3. **FP-12a enemies** (`data/enemies/`): `hollow_citizen` (60 % echo), `archive_warden`, `memory_weaver`
   (Time-Slowing bolts), `clockwork_hound`, `mirror_shade` (always echoes), `echo_scribe` (heals and wards).
   - All resist chaos and are weak to lightning.
   - They reuse rigged models with `model_tint`/`model_scale`.
   - Registry targets were added to five entries. Mirror shade, archive warden and memory weaver carry the
     note "placeholder, own Meshy model pending".
4. **FP-12b kit:** `blender/environment/build_echo_kit.py`.
   - 21 `Echo_` pieces (270–4,964 triangles) and 12 library materials.
   - KitCatalog colliders, walk-throughs and occluders.
   - Flat bake; the other regions' bakes are unchanged.
   - Ground textures `citycobble`, `marble`, `dust`; GroundKit ids `echo_cobble`, `echo_marble`, `echo_dust`,
     `echo_flagstone`.
   - Light preset `RegionComposition.ECHOES`, plus the colours `MEMORY` and `LAMPLIGHT`; `kit_gallery
     LIGHT=echoes`.
   - Contact sheet `documentation/asset_pipeline/img/echo_kit.jpg`, reviewed in two rounds (see plan §12).
     Fixed after the first round: too blue overall, black mirrors, the lectern's missing stem, and a fallen
     statue that read as blobs.
5. **Docs:** KIT_REFERENCE §2d, the REGION_SYSTEMS hazard row, the BOSSES_AND_ELITES `BossPhaseData` row,
   and the ENEMY_AI "Echoes" section.

## Tests
- New tests: `test_echo_systems.gd` (5), `test_echo_enemies.gd` (4), `test_echo_kit.gd` (3).
- `test_ashmark_kit.gd` now lists `ENV_Echo_` with the 5k budget.
- Full suite: **RESULT: 444 passed, 0 failed**. Smoke: **SMOKE RESULT: 0 failures**.
- No GDScript warnings. The only engine warnings are the expected unknown-ground test warning and the
  ObjectDB leak at exit.

## Files outside this block's own
- Scripts:
  - `scripts/ai/enemy.gd`, `scripts/ai/enemy_definition.gd`;
  - `scripts/ai/boss.gd`, `scripts/ai/boss_phase_data.gd`;
  - `scripts/player/character_visual.gd`, `scripts/combat/projectile.gd`;
  - `scripts/world/hazard.gd`, `scripts/world/layout/layout_hazard.gd`;
  - `scripts/world/ground_kit.gd`, `scripts/world/kit_catalog.gd`.
- Tools: `tools/layout/region_composition.gd`, `tools/preview/kit_gallery.gd`.
- Asset sources and data: `blender/environment/build_ground.py`, `assets/asset_registry.json`.
- Tests: `tests/integration/test_ashmark_kit.gd`.
- The shared docs above.

## Known issues / open
- The three "pending" enemies (warden, weaver, shade), Selvane and the Archivist need their own Meshy models
  (FP-12f/g); the reuses are tinted placeholders. The echo scribe plays the Cultist fallback.
- Echoes and stilled time were tested but not yet seen inside an authored area; check the ghost look and the
  dial by eye in FP-12e.
- Transparent echo meshes do not batch, so keep echo-bearing packs at most 6 strong (plan §10).
- The clock movement's wheels read a little busy behind their frame.
- The standing statue's hood is plain from the game camera.
