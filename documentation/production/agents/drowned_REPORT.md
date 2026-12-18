# Drowned agent report – FP-10a/b Region III "The Sunken Crown"

Branch `worktree-agent-aff583a9a1668153e`, rebased onto `claude/bold-knuth-ehkjew` 5d443a1 (v0.100014, FP-09h
part 1) before any work, so it builds on Region II's final state (pool_interval, edge_kind). One commit.

## What was done
1. **Region production plan** `documentation/gameplay/REGION_SUNKEN_CROWN.md` (modelled on REGION_BLOODWOOD.md):
   story (the Tidecrown Dominion, Vael Ithra, the fragment's bargain), area flow (hub Saltmere Landing + the
   Drowned Causeway, the Coral Quarter, the Tide Archive, the Pearl Vaults, the Crown Sanctum; ids
   `saltmere`, `causeway`, `coral_quarter`, `tide_archive`, `pearl_vaults`, `crown_sanctum`), per-area design,
   regional mechanics (currents, rune locks, hidden vaults, the Turning Tide event), enemies table with
   resistances, mini-boss Corallith (2 phases) and the Drowned Emperor (3 phases on the existing patterns
   cleave/slam/rifts/leap/volley + pool_interval + edge_kind), two new mechanics (water hazards – built;
   `pool_kind` whirlpool pools – proposed), quests Q10–Q14 + side quest S3, NPC Tide-Reader Oriel, three
   uniques, kit list, Meshy budget, build order FP-10a…h, perf budget, acceptance.
   FP-10 and FP-10a–h rows added to `MASTER_TASK_LIST.md`.
2. **Currents (implemented):** `Hazard.kind` "current" (carries the player and ordinary enemies along the
   node's −Z at `flow` m/s) and "whirlpool" (pulls to the centre; negative flow throws out). No damage; Wet
   while carried (reactions: electrified ground, steam burst); `move_and_collide` so walls stop bodies;
   bosses stand fast; `off_flag` stills the water (sluice). `AreaBase.hazard(..., flow)` (NAN = default),
   `LayoutHazard.kind` + `flow` with an arrow preview. Boss `edge_kind = "current"`: the maelstrom, 18
   tangential current pieces round the arena (`Boss.build_edge()` extracted from `_burning_edge`, behaviour
   for "" and "blight" unchanged). Brine Bloat death burst = whirlpool.
3. **FP-10a enemies:** `data/enemies/` drowned_courtier, tidecaller, reef_stalker (new Meshy models, rigged,
   6/6/7 clips, played at model_scale 1.95/1.9/2.0), crownguard (Ashbound Knight model, tint), brine_bloat
   (Sporebloat model, tint, whirlpool death burst), pearl_archivist (Cultist model, tint, support).
   Resistances: cold resist, lightning −20/−30. Models `assets/enemies/meshy/ENM_{DrownedCourtier,Tidecaller,
   ReefStalker}_HQ.glb`, references in `_source/ref_{courtier,tidecaller,reefstalker}.png`; registry entries
   added, crownguard/brine_bloat added as targets of the knight/sporebloat entries.
4. **FP-10b kit:** `blender/environment/build_sunken_kit.py`, 23 pieces (`ENV_Sunk_*`), 13 new library
   materials (AM_Sunk*, Coral*, Kelp, Barnacle, Verdigris, Shell, Pearl, RuneTide), imported, baked
   (`assets/environment/flat/`), colliders in `KitCatalog`, `RegionComposition.SUNKEN` + `TIDE` light preset,
   `kit_gallery.gd LIGHT=sunken`, contact sheet `documentation/asset_pipeline/img/sunken_kit.jpg`,
   KIT_REFERENCE.md §2b.

## Tests
- New: `tests/integration/test_sunken_systems.gd` (7), `test_sunken_enemies.gd` (3), `test_sunken_kit.gd` (2).
- `test_ashmark_kit.gd` now includes `ENV_Sunk_*` in its generic kit checks.
- Full suite: **364 passed, 0 failed**. Smoke: **SMOKE RESULT: 0 failures**.

## Meshy credits
- Spent **117** (balance 1,678 → 1,561): 3 × text_to_image nano-banana-2 (6), 3 × image_to_3d t2.5 + n1
  (15), 3 × rig (5), 13 animations (3). Registry `credits_spent` +117.
- The boss models (Corallith, the Drowned Emperor) were planned with the remaining budget, but the Meshy
  server answered every `text_to_image` call after the enemies with "unknown tool" (HTTP 400), several times
  over ~30 minutes. Nothing was spent on them; they move to FP-10f/g.

## Known issues
- Corallith and the Drowned Emperor have no data or models yet (plan only, FP-10f/g).
- The Meshy enemy models are ~0.95 m as generated and are scaled ×1.9–2.0 via `model_scale`; the enemy life
  bar height also scales with `model_scale`, so it floats higher over these three than over Bloodwood
  enemies (same as Gnarlmaw/Thorn Mother). A life-bar offset from the visual's real height would fix it.
- The Reef Stalker's `Charge` clip is Meshy action 86 ("Basic Jump", as the Blood Ravager's), 5.9 s long; the
  leap plays only its first part.
- The kit is procedural and reads well under the Sunken light but has no ground materials yet (FP-10c).
- The full suite prints "22 ObjectDB instances leaked / 3 resources in use" at exit; the new tests alone do
  not leak (checked), so it predates this work.

## Files touched outside the new region files
- `scripts/world/hazard.gd`, `scripts/world/area_base.gd` (hazard `flow` parameter), `scripts/world/layout/layout_hazard.gd`
- `scripts/ai/boss.gd` (`build_edge()` extracted, current edge), `scripts/ai/boss_phase_data.gd` (doc line),
  `scripts/ai/enemy.gd` (death-burst flash colour for water)
- `scripts/world/kit_catalog.gd`, `tools/layout/region_composition.gd`, `tools/preview/kit_gallery.gd`
- `assets/asset_registry.json` (3 entries; 2 extra targets)
- `tests/integration/test_ashmark_kit.gd` (Sunk_ prefix)
- docs: MASTER_TASK_LIST.md, KIT_REFERENCE.md, REGION_SYSTEMS.md, BOSSES_AND_ELITES.md
- No Region II area files, no project.godot, no version bump.
- A local `.tools` symlink to the main checkout's tools was created in the worktree (not committed).
