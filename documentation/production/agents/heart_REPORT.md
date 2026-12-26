# Heart agent report – FP-14a/b Region VII "The Heart Beneath the World": plan, heart veins, inversions, enemies, kit

Worktree branch, reset to `claude/bold-knuth-ehkjew` before any work and merged with it again at the end.
One commit; no version bump; nothing pushed.

Not done (later tasks, or off limits):
- No Meshy calls.
- No areas, quests, NPCs or boss data were made (those are FP-14c–h). The Meridian Watch portal ("The Root
  Stair") is planned for FP-14d; the Region VI area files were not touched.
- `data/quests`, `data/npcs` and LegendaryEffects were not touched.

## What was done
1. **Plan:** `documentation/gameplay/REGION_HEART_BENEATH.md`, structured like the Rift plan (§1–12).
   - Story: the fragments were pieces of the heart of **Kaerunis, Firstborn of the Ash**, a god asleep under
     the world; the Ashfall was its first beat in an age; everything "planted" in Regions II–VI was its
     dreaming calling the pieces home. The Hearthbound kept its sleep; Keeper Yselde is the last of them.
   - Six areas: `hearthdeep` (hub, level 31); `ribwall_descent`, `unmade_shallows`, `marrow_vaults`,
     `cradle_of_ash`; `heart_chamber` (level 35). The way in is a Meridian Watch portal after
     `void_architect_defeated`.
   - Two new mechanics: heart veins and inversions. Enemies are never thrown and never folded.
   - Six enemies; named rare Ysolt the Twice-Born (→ Ember Caul); mini-boss Hesk the Ribkeeper (→ Marrow
     Seal); Heart Gate on both items.
   - Final boss **Kaerunis** (`kaerunis`), four phases: P1 melee/volley; P2 heart-vein pools + vein hounds;
     P3 the Heartwall edge, inversion pools, crawlers, nova; P4 the Unbeing (the Rift's crumble edge reused),
     faster vein pools, speed 0.7. Defeat sets `kaerunis_defeated`.
   - Also: Q30–Q34 and S7 (plan only), NPCs Yselde and Brannoch, three uniques, the asset plan (~370–400
     credits pending), FP-14a–h, the perf budget, acceptance, as-built §12.
   - `MASTER_TASK_LIST.md`: FP-14 IN PROGRESS with the plan link; rows FP-14a–h added, a and b COMPLETED.
2. **FP-14a systems** (`scripts/world/hazard.gd`):
   - **Heart vein** (kind `heart_vein`): mends everyone inside (player and enemies, 2 % max life per tick)
     between beats; swells for 0.8 s (mending stops); the beat deals 2.2 × `dps` fire to the player inside and
     throws them 3 m (`move_and_collide`, walls stop it) out from the centre or toward `return_point`.
   - **Inversion** (kind `inversion`): gathers for 1 s, then folds: the player inside goes to the mirror point
     through the centre (a ray stops them 0.6 m short of a wall), every projectile inside is mirrored and
     turned back. No damage.
   - `Projectile` joins the group "projectile" (used once per fold).
   - `LayoutHazard`: both kinds, previews. `Enemy._death_hazard`: vein first beat soon after a death.
   - **Boss:** `pool_kind "heart_vein"` / `"inversion"`; `edge_kind "heart_vein"` (the Heartwall: 18 veins on
     3 staggered 4.5 s beats, thrown inward).
3. **FP-14a enemies** (`data/enemies/`): `marrow_crawler`, `vein_hound` (ravager), `ashen_augur` (fire bolts),
   `rib_warden` (knight), `ash_clot` (bursts into a heart vein), `inverted_cantor` (mends 22 %, wards).
   - All resist fire (≥ 45 %) and chaos (≥ 30 %), weak to cold (≤ −20 %); a step above the Rift's stats.
   - Tinted reuses; registry targets and the note "placeholder, own Meshy model pending
     (REGION_HEART_BENEATH 8.2)" on Thornling, Blood Ravager, Tidecaller, Ashbound Knight, Sporebloat and
     Drowned Courtier HQ.
4. **FP-14b kit:** `blender/environment/build_heart_kit.py`.
   - 20 `Heart_` pieces (434–4,916 triangles) and 10 library materials (3 emissive).
   - KitCatalog colliders, walk-throughs (vein root, ash mound, inversion) and occluders.
   - Flat bake; the other regions' bakes are unchanged (only `ENV_Heart_*` flat meshes added).
   - Ground textures `ashvein` (with emission) and `fossilbed`; GroundKit ids `heart_ashvein`,
     `heart_fossil`, `heart_flagstone`.
   - Light preset `RegionComposition.HEARTDEEP` (named so because `HEART` is an enum value in
     `tools/layout/areas/void_heart.gd`, which extends `RegionComposition`), colours `HEARTGLOW`, `FOLDLIGHT`;
     `kit_gallery LIGHT=heart`.
   - Contact sheet `documentation/asset_pipeline/img/heart_kit.jpg`, reviewed in three rounds (plan §12).
5. **Docs:** KIT_REFERENCE §2f, the REGION_SYSTEMS hazard row, the BOSSES_AND_ELITES `BossPhaseData` row.

## Tests
- New tests: `test_heart_systems.gd` (5), `test_heart_enemies.gd` (4), `test_heart_kit.gd` (3).
- `test_ashmark_kit.gd` lists `ENV_Heart_` with the 5k budget.
- Full suite and smoke: see the final hand-off (run after this report was written).

## Files outside this block's own
- Scripts: `scripts/ai/enemy.gd`, `scripts/ai/boss.gd`, `scripts/ai/boss_phase_data.gd` (docs),
  `scripts/combat/projectile.gd`, `scripts/world/hazard.gd`, `scripts/world/layout/layout_hazard.gd`,
  `scripts/world/ground_kit.gd`, `scripts/world/kit_catalog.gd`.
- Tools: `tools/layout/region_composition.gd`, `tools/preview/kit_gallery.gd`.
- Asset sources and data: `blender/environment/build_ground.py`, `assets/asset_registry.json`.
- Tests: `tests/integration/test_ashmark_kit.gd`.
- The shared docs above.

## Known issues / open
- All six enemies, Hesk and Kaerunis need their own Meshy models; the reuses are tinted placeholders.
- Veins and inversions were tested but not yet seen inside an authored area; check the vein lines, the beat
  throw and the fold by eye in FP-14e.
- Veins heal enemies too (by design); tune `VEIN_MEND` once packs stand on them in real areas.
- The bone material reads warm-grey under the ember light; the ground textures repeat from high cameras.
