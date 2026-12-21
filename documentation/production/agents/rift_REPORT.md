# Rift agent report – FP-13a/b Region VI "The Rift": plan, gravity wells, crumbling ground, enemies, kit

Worktree branch of `agent-a3b2d2af06962d312`, reset to `claude/bold-knuth-ehkjew` before any work.
One commit; no version bump; nothing pushed.

Not done (later tasks, or off limits):
- No Meshy calls.
- No areas, quests, NPCs or boss data were made (those are FP-13c–h). The Lampwick Gate portal to Meridian
  Watch is planned for FP-13d; the Region IV–V area files were not touched.
- `data/quests`, `data/npcs` and LegendaryEffects were not touched.

## What was done
1. **Plan:** `documentation/gameplay/REGION_THE_RIFT.md`, structured like the City of Echoes plan.
   - Story: the Recorders' master surveyor at the Meridian Stair; the sixth fragment is *space*; they became
     the Void Architect, building a frame they were told to build (thread for FP-15).
   - Six areas: `meridian_watch` (hub, level 26); `shattered_approach`, `drifting_isles`, `inverted_spire`,
     `bound_orbit`; `void_heart` (level 30). The way in is a Lampwick Gate portal after
     `nameless_archivist_defeated`.
   - Two new mechanics: gravity wells and crumbling ground. Enemies are never pulled and never fall.
   - Six enemies; named rare Kessra the Unmoored; mini-boss Vharos, the Bound Orbit.
   - Main boss **the Void Architect** (`void_architect`), with a three-phase table (P2 gravity-well pools and
     stalker summons, P3 the Unmaking edge and crumbling pools).
   - Also: Q25–Q29 and S6, NPCs Wayfinder Sabeth and Corwen, three uniques, the asset plan, FP-13a–h, the
     perf budget, acceptance, and the as-built section (§12).
   - `MASTER_TASK_LIST.md`: FP-13 is IN PROGRESS with the plan link; rows FP-13a–h added, with a and b
     COMPLETED.
2. **FP-13a systems** (`scripts/world/hazard.gd`):
   - **Gravity well** (kind `gravity_well`): pulls the player toward the eye (0.5× at the rim to 1.5× at the
     centre), the inner 30 % crushes for chaos `dps`, projectiles bend toward it (`Hazard.bend`, called by
     `Projectile`). Enemies and bosses are not pulled. Swirl rings and a dark eye; `off_flag` collapses it.
   - **Crumbling ground** (kind `crumble`): solid → warn (1.4 s cracks, shudder, telegraph sound) → open
     (`open_time`) on `period`/`phase`. A player on open ground falls: back to the rim (toward `return_point`
     if set), 12 % of max life as physical damage, "You fall through the void." Enemies never fall.
   - Static `_wells`/`_crumbles` registries (no group scans); `Hazard.void_at(pos)` for later AI use.
   - `LayoutHazard`: both kinds, `open_time`, editor previews.
   - **Boss:** `pool_kind "gravity_well"` and `"crumble"`; `edge_kind "crumble"` (the Unmaking: 18 tiles on
     3 staggered beats, falls land inward toward the arena centre).
3. **FP-13a enemies** (`data/enemies/`): `voidspawn`, `rift_stalker` (ravager), `void_seer` (poison bolts),
   `shard_sentinel` (knight), `collapsar` (leaves a gravity well on death), `rift_weaver` (heals and wards).
   - All resist chaos (≥ 35 %) and are weak to fire (≤ −25 %).
   - They reuse rigged models with `model_tint`/`model_scale`. Registry targets were added to five entries
     (Thornling, Reef Stalker, Tidecaller, Ashbound Knight, Sporebloat HQ); voidspawn, void seer and shard
     sentinel carry the note "placeholder, own Meshy model pending (REGION_THE_RIFT 8.2)".
4. **FP-13b kit:** `blender/environment/build_rift_kit.py`.
   - 21 `Rift_` pieces (390–4,960 triangles) and 11 library materials (4 emissive).
   - KitCatalog colliders, walk-throughs and occluders.
   - Flat bake; the other regions' bakes are unchanged.
   - Ground textures `voidrock`, `riftcrystal`, `starfield` (each with an emission map); GroundKit ids
     `rift_rock`, `rift_crystal`, `rift_abyss`, `rift_flagstone`.
   - Light preset `RegionComposition.RIFT`, plus the colours `VOIDLIGHT` and `RIFTBLUE`; `kit_gallery
     LIGHT=rift`.
   - Contact sheet `documentation/asset_pipeline/img/rift_kit.jpg`, reviewed in three rounds (see plan §12).
5. **Docs:** KIT_REFERENCE §2e, the REGION_SYSTEMS hazard row, the BOSSES_AND_ELITES `BossPhaseData` row.

## Tests
- New tests: `test_rift_systems.gd` (5), `test_rift_enemies.gd` (4), `test_rift_kit.gd` (3).
- `test_ashmark_kit.gd` now lists `ENV_Rift_` with the 5k budget.
- Full suite and smoke: see the final hand-off (run after this report was written).

## Files outside this block's own
- Scripts:
  - `scripts/ai/enemy.gd` (well flash colour), `scripts/ai/boss.gd`, `scripts/ai/boss_phase_data.gd` (docs);
  - `scripts/combat/projectile.gd`;
  - `scripts/world/hazard.gd`, `scripts/world/layout/layout_hazard.gd`;
  - `scripts/world/ground_kit.gd`, `scripts/world/kit_catalog.gd`.
- Tools: `tools/layout/region_composition.gd`, `tools/preview/kit_gallery.gd`.
- Asset sources and data: `blender/environment/build_ground.py`, `assets/asset_registry.json`.
- Tests: `tests/integration/test_ashmark_kit.gd`.
- The shared docs above.

## Known issues / open
- Voidspawn, the void seer, the shard sentinel, Vharos and the Architect need their own Meshy models
  (FP-13f/g); the reuses are tinted placeholders. The rift weaver plays the Cultist fallback.
- Wells and crumbling ground were tested but not yet seen inside an authored area; check the swirl, the
  cracks and the fall by eye in FP-13e.
- `rift_abyss` is still vivid up close; use it for the void beyond the islands, not under play.
- Enemies ignore open crumbling ground (they float over it). That is by design (AI-safe), but it reads oddly
  if a pack stands on a gap; `Hazard.void_at` is there if later work wants to steer them off.
