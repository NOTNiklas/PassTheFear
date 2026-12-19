# Ember agent report – FP-11a/b Region IV "The Ember Waste": plan, hazards, enemies, kit

Branch `worktree-agent-a32d629eac3c0f5ef`, reset to `claude/bold-knuth-ehkjew` e3f7a46 (v0.100016) before any
work. One commit. No version bump, nothing pushed. No Meshy calls; no areas, quests, NPCs or boss data made
(those are FP-11c–h). Region III files untouched apart from the shared systems listed below.

## What was done
1. **Plan:** `documentation/gameplay/REGION_EMBER_WASTE.md`, structured like the Sunken Crown plan:
   - story continuing from the Drowned Emperor (the Brasswright Concord, the fourth fragment's *will to
     make*, the "planted" thread);
   - six areas `emberrest` (hub, 16), `glass_dunes`, `brass_graveyard`, `underforge`, `crucible_deep`,
     `sun_temple` (20); way in from Saltmere after `drowned_emperor_defeated`;
   - two new mechanics (sandstorm, heat vents with forge fire);
   - six enemies, mini-boss `anvilheart`, main boss **the Sunswallower, the Sun-Devourer** (`sunswallower`)
     with a phase table;
   - Q15–Q19, S4, NPCs Idris and Mirelle, three uniques, asset plan, FP-11a–h, perf budget, acceptance,
     and an as-built section (§12).
   - `MASTER_TASK_LIST.md`: FP-11 IN PROGRESS with the plan link; rows FP-11a–h, a and b COMPLETED.
2. **FP-11a systems**
   - `Hazard` kind **sandstorm**: pushes along −Z at `flow` (default 2 m/s) through the currents' path
     (`PUSH_KINDS`), walls stop, bosses stand fast, `off_flag` stills it; applies the new status
     **Sand-Blinded** (`sandblind`, `magnitude_kind "miss_chance"` 0.3, 1.5 s, own icon).
     `StatusController.miss_chance()`; `DamageService.apply_hit` makes the source's *attacks* miss
     ("Missed") before the evasion roll. Spells are unaffected.
   - `Hazard` kind **heat_vent**: `period` (4 s) and `phase`; a 1.2 s glowing ring telegraph, then an
     eruption of `dps × 2.5` fire (resist-reduced) plus burn on the player only. `vent_step()`,
     `eruptions`, `vent_hits` for tests; `off_flag` closes it.
   - `LayoutHazard`: both kinds in the enum, `period`/`phase` exports, preview colours and arrow.
   - `Boss`: `edge_kind "sandstorm"` (18 inward-blowing pieces, 2.4 m/s), `pool_kind "heat_vent"`
     (3 s beat). `Enemy`: orange death flash for burn death hazards.
3. **FP-11a enemies** (`data/enemies/`): `cinder_construct`, `brass_sentinel`, `dune_stalker`,
   `sun_acolyte`, `cinder_husk` (bursts into burn), `forgewright` (heals and wards). They reuse rigged models
   with `model_tint`/`model_scale` and use the existing brains. Fire constructs resist fire and take more
   cold. Registry targets were added to five entries; cinder_construct, brass_sentinel and sun_acolyte carry
   "placeholder, own Meshy model pending".
4. **FP-11b kit:** `blender/environment/build_ember_kit.py`, 23 `Waste_` pieces (460–3,376 triangles), 13
   library materials, KitCatalog colliders, walk-throughs and occluders, flat bake (other regions' bakes
   unchanged).
   - Ground textures `dunesand`, `basalt`, `lavacrust` (+ emission) and the GroundKit ids `dune_sand`,
     `waste_ash`, `basalt`, `lava_crust`, `sun_flagstone`.
   - Light preset `RegionComposition.WASTE` + `FORGEFIRE`; `kit_gallery LIGHT=ember`.
   - Contact sheet `documentation/asset_pipeline/img/ember_kit.jpg`, reviewed over several rounds (see plan
     §12).
5. **Docs:** KIT_REFERENCE §2c, the REGION_SYSTEMS hazard row, the BOSSES_AND_ELITES `BossPhaseData` row.

## Tests
- New: `test_ember_systems.gd` (6), `test_ember_enemies.gd` (4), `test_ember_kit.gd` (3).
- `test_ashmark_kit.gd` lists `ENV_Waste_` (5k budget); `test_data_integrity.gd` knows `miss_chance`.
- Full suite: **RESULT: 414 passed, 0 failed**. Smoke: **SMOKE RESULT: 0 failures**. No GDScript warnings;
  the only engine warnings are the pre-existing Sunken sluice/vault-door owner warnings.

## Files outside this block's own
`scripts/world/hazard.gd`, `scripts/world/layout/layout_hazard.gd`, `scripts/ai/boss.gd`,
`scripts/ai/boss_phase_data.gd`, `scripts/ai/enemy.gd`, `scripts/combat/damage_service.gd`,
`scripts/status/status_controller.gd`, `scripts/status/status_effect_data.gd` (comment),
`scripts/world/ground_kit.gd`, `scripts/world/kit_catalog.gd`, `tools/layout/region_composition.gd`,
`tools/preview/kit_gallery.gd`, `blender/environment/build_ground.py`, `assets/asset_registry.json`,
`tests/integration/test_ashmark_kit.gd`, `tests/unit/test_data_integrity.gd`, and the shared docs above.

## Known issues / open
- The three "pending" enemies and both bosses need their own Meshy models (FP-11f/g); the reuses are tinted
  placeholders.
- Sandstorm and heat-vent VFX were tested but not yet rendered inside an authored area; check them by eye in
  FP-11e.
- The lava pool's cooled floes read a little busy from straight above.
- The whole set is warm; areas should mix cool basalt and ash ground for contrast.
- The constants are named `WASTE`/`FORGEFIRE`, not `EMBER`/`FORGE`, because area scripts already use those
  names.
