# PERFORMANCE BUDGETS

Target (§51): 60 FPS on a PC baseline (frame budget 16.6 ms). Checked by `PERF=1` (prints
`BUDGET … PASS|WARN`); warnings become failures at the Day 20 spike review.

| Metric | Budget | Day 1 worst | Status | Related risk |
|---|---|---|---|---|
| Process time per frame | ≤ 6 ms | 5.2 ms (throne) | PASS | – |
| Physics time per frame | ≤ 8 ms | 10.8–14.1 ms (forest, 37 enemies) | **WARN** | R-03 |
| Draw calls (rendered) | ≤ 2 000 | 3 004 (throne, software GL); **VS-01b: 448 throne, 418 forest, 347 crucible, 326 hub** (static batching) | PASS | R-04 |
| Scene nodes | ≤ 5 000 | 4 185 (throne); VS-01b: 758 throne, 1 402 forest | PASS | R-04 |
| Active enemies per area | ≤ 60 | 37 | PASS | R-03 |
| Enemy AI per physics frame (`enemy_ai_ms`, measured inside `Enemy._physics_process`) | ≤ 2 ms | Day 11: 2.9 ms before / 1.7 ms after resting-body sleep (forest, 37); Day 12: 1.25 ms forest / 0.35 ms throne with elites | PASS | R-03 |
| Active projectiles | ≤ 150 | not measured | – | R-05 |
| Active particles (GPU/CPU) | ≤ 4 000 / 1 000 | Day 16 stress (8 cues/frame, 3 s): Low 98, Medium 358, High 986 CPU particles (capped per tier: 250/500/1 000) | PASS | R-05 |
| Live pooled VFX nodes | ≤ 128 | Day 16 stress: peak 32 / 64 / 128 (cap per tier), ~80 % of nodes reused | PASS | R-05 |
| Dynamic lights visible | ≤ 8 | not measured (fire_light per brazier) | – | ADR-0005 |
| Character GLB | ≤ 25 k tris, ≤ 8 materials, textures ≤ 2 k | 21 k / 11 materials / 256 px (procedural); Warden HQ 15.8 k / 1 / 2048 | procedural materials WARN, HQ PASS | R-07 |
| Enemy GLB | ≤ 15 k tris (boss ≤ 40 k) | 17 k (Hollow King); Skeleton HQ 9.4 k / 1 / 1024 | PASS | |
| Weapon GLB | ≤ 5 k tris, ≤ 3 materials, textures ≤ 1 k | Ashblade HQ 3.1 k / 1 / 1024 | PASS | |
| Environment piece | ≤ 5 k tris, LOD for > 1 k | 3.8 k; import LODs on the pieces, VS-01b baked merged meshes carry 1–6 LODs | PASS | R-04 |
| Ashmark kit piece (VS-01k) | prop/module ≤ 3 k, building/cliff/landmark ≤ 20 k tris; library materials only | 43 pieces, 125 k tris in total; max 15.5 k (House_Long, 10 materials); 65/65 baked with 2–4 LODs | PASS (`test_ashmark_kit`) | R-04 |
| Save/load time | ≤ 200 ms | < 50 ms | PASS | |

Measurement notes: headless numbers are CPU-only; draw calls only exist in rendered runs (Xvfb,
software GL here – GPU numbers are unverified, R-15).

## Note on headless physics time (Day 11)
`Performance.TIME_PHYSICS_PROCESS` in headless runs on this machine swings between 7 and 55 ms for the
same scene and code. The direct `enemy_ai_ms` probe (`Enemy.profiling`) is stable to ±0.1 ms and is
the AI budget of record; the engine physics monitor is reported but judged on rendered runs (Day 20).

## Generated vs procedural assets (Day 15)
Same rendered `PERF=1` run (Xvfb, software GL; the perf driver plays the warrior, so the comparison
covers the HQ skeletons; the Warden HQ has 1 material instead of the procedural warrior's 10, which
can only lower its draw calls):

| Area | Metric | Procedural (`PROCEDURAL_ASSETS=1`) | Generated | Change |
|---|---|---|---|---|
| forest (37 enemies) | draw calls | 922 | 842 | −80 |
| forest | objects drawn | 1 772 | 1 690 | −82 |
| forest | enemy AI ms | 1.06 | 1.07 | ±0 |
| throne | draw calls | 3 000 | 2 972 | −28 |
| hub | draw calls | 746 | 746 | ±0 |

Process time is dominated by software rasterisation (347–666 ms here, the known WARN) and differs by
< 5 % between the runs. The HQ skeleton is a single skinned mesh with one material (the procedural
one has several parts/materials), so more detail costs no draw calls.

## VFX quality tiers (Day 16)
`FX_QUALITY=0|1|2` (Low/Medium/High, default High) with `PERF=1` adds a `fx_<tier>` stress block in the
forest: 8 feedback cues per frame for 3 s around the player, cooldowns bypassed (far beyond real combat).

| Tier | Live cap | Particle cap | Particle amount | Peak live | Peak particles | Process ms (headless) |
|---|---|---|---|---|---|---|
| Low | 32 | 250 | × 0.35 | 32 | 98 | 3.7–5.3 |
| Medium | 64 | 500 | × 0.65 | 64 | 358 | 4.0 |
| High | 128 | 1 000 | × 1.0 | 128 | 986 | 5.0–6.0 |

Excess effects are dropped (counted in `Vfx.dropped`), never queued. In the real smoke combat run
(7 classes, 9 s each) the pool created 48 nodes and reused 549, peak 37 live, nothing dropped;
the sound voice limit refused 22 duplicate plays.

## Spike close measurement (Day 20)
`PERF=1` headless, warrior, 4 s per area after a 2 s settle (`tests/performance/perf_driver.gd`).
Day 20 also fixed the driver: since Day 16 `_vfx_stress` quit the process, so the throne row was
never measured after Day 16. Today every area runs, and the Ember Crucible (Day 19) is included.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| hub | 0 | 0.00 | 1.67 | 0.84 | 1 075 | 11 ms | PASS |
| forest | 37 | 1.18 | 2.90 | 3.47 | 2 354 | 11 ms | PASS |
| throne | 11 | 0.39 | 1.76 | 2.57 | 4 342 | 9 ms | PASS (nodes at 87 %) |
| crucible | 13 | 0.33 | 2.38 | 1.68 | 3 432 | 10 ms | PASS |
| VFX stress, High | – | – | 3.96 | – | 128 live / 986 particles | – | PASS |

### Region II areas (FP-09e, 2026-12-14)
`PERF=1 PERF_AREAS=thornwatch,glade,fields` headless, same driver. Median of three runs; the first run
of a session is slower (cold load: 8.1 ms process in the Glade once) and physics swings ±2 ms.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| thornwatch | 0 | 0.00 | 1.63 | 1.74 | 942 | 10 ms | PASS |
| glade | 49 | 0.96 | 4.91 | 4.61 | 3 019 | 12–14 ms | PASS |
| fields (reference) | 48 | 0.76 | 3.49 | 3.09 | 3 427 | 11–13 ms | PASS |
| rotmire (FP-09f) | 45 | 0.44 | 2.93 | 3.43 | 3 105 | 14 ms | PASS |
| hollow_root (FP-09f) | 24 + 11 in the ambush | 0.56 | 3.25 | 6.35 | 1 992 | 13 ms | PASS |
| thornheart (FP-09g) | 12 + the Mother | 0.18 | 2.52 | 1.96 | 1 534 | 10 ms | PASS |

### Region III areas (FP-10d/e, 2026-12-18)
`PERF=1 PERF_AREAS=saltmere,causeway,coral_quarter,thornwatch` headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| saltmere (hub) | 0 | 0.00 | 2.42 | 1.66 | 1 024 | 10 ms | PASS |
| causeway | 47 | 0.88 | 4.41 | 5.00 | 2 704 | 15 ms | PASS |
| coral_quarter | 50 | 1.08 | 4.05 | 4.75 | 3 022 | 14 ms | PASS |
| thornwatch (with the coast road) | 0 | 0.00 | 3.14 | 1.55 | 1 185 | 10 ms | PASS |
| tide_archive (FP-10f) | 22 + 11 in the ambush | 0.38 | 2.42 | 2.50 | 2 182 | 9 ms | PASS |
| pearl_vaults (FP-10f) | 14 + Corallith (+ 2 summons) | 0.19 | 1.47 | 1.33 | 1 867 | 8 ms | PASS |

FP-10f rows: `PERF=1 PERF_AREAS=tide_archive,pearl_vaults` headless, same driver, single run. The archive
has 5 water hazards and 6 dynamic lights, the vaults 10 lights (gold braziers and treasure glints).

### Region IV areas (FP-11d/e, 2026-12-19)
`PERF=1 PERF_AREAS=emberrest,glass_dunes,brass_graveyard` headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| emberrest (hub) | 0 | 0.00 | 0.98 | 0.83 | 1 138 | 8 ms | PASS |
| glass_dunes | 46 | 0.37 | 1.53 | 1.78 | 2 720 | 9 ms | PASS |
| brass_graveyard | 49 incl. Foreman Vask | 0.61 | 3.18 | 3.17 | 2 842 | 12 ms | PASS |

`PERF RESULT: 0 budget warnings`. The Dunes have 8 hazards at the start (4 sandstorms, 4 heat vents) and 3
more during the Red Wind; the Graveyard has 11 (4 sandstorms, 6 vents, 1 lava channel), plus Vask's fire
aura. Each hazard carries one OmniLight, so these areas sit closer to the light cap than Region III.
The Red Wind's 9 waves are not counted in the start-of-area figures, and they stay under the 60-enemy cap.

### Region V dungeon and boss areas (FP-12f/g, 2026-12-20)
`PERF=1 PERF_AREAS=mirror_galleries,hall_of_reflections,great_archive` headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| mirror_galleries (FP-12f) | 43 | 0.55 | 2.56 | 2.13 | 3 431 | 9 ms | PASS |
| hall_of_reflections (FP-12f) | 5 + Selvane | 0.08 | 1.23 | 1.02 | 1 023 | 9 ms | PASS |
| great_archive (FP-12g) | 11 + the Nameless Archivist | 0.23 | 1.70 | 1.65 | 1 799 | 9 ms | PASS |

`PERF RESULT: 0 budget warnings`. The Galleries have 10 stilled fields (each with its OmniLight) and 12 layout
lights; the static batcher flattens 180 occluding fronts. The Hall has 8 lights; Selvane's phase 2 adds 3 Mirror
Shade echoes and stilled pools (each lives 8 s on a 6 s beat, so at most two at once). The Archive has 9 lights
(119 fronts flattened); the fight adds 2 Archive Warden echoes and stilled pools in phase 2, then 3 Mirror Shade
echoes and the still margin's 18 stilled-time pieces in phase 3 – above the 12-per-area guideline at the peak,
which §10 of REGION_CITY_OF_ECHOES.md allows for the boss arena. Draw calls were not measured (headless).

### Region V hub and first areas (FP-12d/e, 2026-12-20)
`PERF=1 PERF_AREAS=lampwick,hollow_boulevards,stopped_quarter` headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| lampwick (hub) | 0 | 0.00 | 0.99 | 0.63 | 1 019 | 8 ms | PASS |
| hollow_boulevards | 53 | 0.83 | 2.90 | 3.59 | 3 505 | 12 ms | PASS |
| stopped_quarter | 57 incl. Bellwarden Ossory | 0.75 | 3.43 | 2.53 | 3 382 | 10 ms | PASS |

`PERF RESULT: 0 budget warnings`. Lampwick has 10 layout lights. The Boulevards have 6 lights and 3 stilled
fields at the start; the Last Parade adds 3 more fields and 9 waves that are not counted in the start-of-area
figures. The Quarter has 9 lights, 7 stilled fields and Ossory's aura (8 at most, cap 12); each field carries
one OmniLight. The townhouse fronts are most of the nodes: the static batcher flattens 170 (Boulevards) and 102
(Quarter) occluding fronts. The Quarter's 57 sits close to the 60-enemy cap; echoes from its few
echo-bearers (citizens, shades) can briefly add a handful more, as §10 of REGION_CITY_OF_ECHOES.md allows.

### Region IV dungeon and boss areas (FP-11f/g, 2026-12-19)
`PERF=1 PERF_AREAS=underforge,crucible_deep,sun_temple` headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| underforge (FP-11f) | 39 | 0.50 | 2.60 | 2.56 | 2 948 | 10 ms | PASS |
| crucible_deep (FP-11f) | 5 + Anvilheart | 0.07 | 1.03 | 1.23 | 1 037 | 10 ms | PASS |
| sun_temple (FP-11g) | 11 + the Sunswallower | 0.32 | 2.94 | 2.57 | 1 631 | 10 ms | PASS |

`PERF RESULT: 0 budget warnings`. The Underforge has 16 heat vents (the cap) and 5 burn hazards, each with its
OmniLight, plus 11 layout lights. The Crucible Deep has 6 burn hazards and 6 lights. Anvilheart's phase 2 adds
one vent every 6 s (each lives 9 s, so at most two at once) and 2 constructs. The Sun Temple has 6 lava gutters
and 6 lights. Its fight adds at most two vent pools in phase 2 and the red wind's 18 sandstorm pieces in phase 3:
18 push hazards at the peak, above the 12-per-area guideline, which §10 allows for the boss arena.

### The Crown Sanctum (FP-10g, 2026-12-18)
`PERF=1 PERF_AREAS=crown_sanctum` headless, same driver, single run. Draw calls from a rendered run (Xvfb,
OpenGL, software rasteriser: its frame times are not meaningful).

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Draw calls (≤ 2 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|---|
| crown_sanctum | 11 + the Emperor | 0.32 | 2.29 | 3.99 | 1 672 | 482 | 13 ms | PASS |

The fight adds at most 2 Drowned Courtiers (phase 2), one whirlpool pool every 8 s (each lives 8 s, so at most
two at once) and the 18 maelstrom pieces of phase 3: 20 water hazards at the peak, above the 12-per-area
guideline (§10 of REGION_SUNKEN_CROWN.md allows the maelstrom in a boss arena with few enemies). Nine dynamic
lights (cap 12).

The Turning Tide's three waves (3 × 3 culvert spawns) and the Coral Quarter's Thessane encounter are not
counted in the start-of-area figures; both stay under the 60-enemy cap with every pack alive.

The Glade's lights stay within the 12-per-area cap (5 fungus lights, the bloom, the wardens, the camp
fire). Headless only: after a Glade run, Godot's dummy renderer prints seven
`material_get_instance_shader_parameters: Parameter "material" is null` errors at exit. A rendered
(OpenGL) run of the same area prints none; they are a dummy-server artefact and do not affect play.

Headless physics time was inside budget in this run (3.47 ms forest), but the Day 11 note still
applies: the monitor swings on this machine and `enemy_ai_ms` stays the figure of record.
Draw calls are not measured headless; the last rendered figures are Day 15 (forest 842, throne
2 972 → throne stays WARN against 2 000, R-04).

### Memory over area cycles
`_memory_cycles()` runs 4 full cycles hub → forest → throne → crucible → hub and reads the engine
monitors in the hub after each. Cycle 0 warms caches (models, materials, VFX pool); the budget
compares cycles 1 → 3.

| Cycle | Static memory | Objects | Resources | Nodes | VFX pooled | Stray orphan nodes |
|---|---|---|---|---|---|---|
| 0 | 75.4 MB | 4 035 | 542 | 1 076 | 38 | 0 |
| 1 | 75.5 MB | 4 035 | 542 | 1 076 | 38 | 0 |
| 2 | 75.5 MB | 4 035 | 542 | 1 076 | 38 | 0 |
| 3 | 75.6 MB | 4 035 | 542 | 1 076 | 38 | 0 |

Budget: objects grow ≤ 200 and static memory ≤ 8 MB from cycle 1 to 3, and no stray orphan nodes.
Result: +0 objects, +0.1 MB, 0 strays → **PASS**. The first run reported 36 orphan nodes;
`Node.print_orphan_nodes()` showed they were all `MeshInstance3D` / `CPUParticles3D` held on
purpose by the VFX pool (detached, up to `Vfx.POOL_KEEP` per kind). The driver now subtracts
`Vfx.pooled()` and prints the list only when real strays remain. Video memory reads 0 headless.

### Web build (Day 20)
The web export (single-threaded, WebGL 2 through ANGLE/SwiftShader in headless Chromium) loads,
reaches the title screen, class select and the camp, and saves to IndexedDB. Frame time was not
measured: software WebGL in a container says nothing about a player's GPU (R-15). Download size:
about 80 MB (pck ≈ 44 MB, wasm 39.5 MB), see TECH_DEBT and R-16.

## Static batching (VS-01b)
**Why:** the environment kit models are built from many pieces, and every piece was its own draw call:
- a wall segment has 35 mesh nodes;
- a floor tile 16;
- a brazier 6;
- a pine 6.

A throne room of about 50 wall segments and 70 floor tiles therefore cost about 3,000 draw calls (R-04).

**What `StaticBatcher` does** (`scripts/world/static_batcher.gd`, run by `AreaBase` after the build and
the navigation bake, before populate, so interactables are never touched):
1. **Flatten:** each environment model becomes one mesh with one surface per material. The merged meshes are
   baked offline by `tools/batching/bake_flat_meshes.gd` into `assets/environment/flat/ENV_*.res`:
   - 22 models, 508 KB;
   - LODs are generated with meshoptimizer, which exported templates may not include, so the bake runs offline;
   - materials are embedded copies, textures stay the shared PNGs.

   A model without a bake is flattened at runtime, without LODs, and logs a warning.
2. **Instance:** non-occluding props and floor tiles of the same model in the same 32 m cell become one
   `MultiMeshInstance3D`. The holders keep their colliders, so physics and navigation do not change.
3. **Occluders** (walls, pillars, trees, tents: the camera fades them when they hide the player) keep a
   node of their own, now drawn as one merged mesh. Fading still works (test).

`STATIC_BATCH=0` turns it off; `STATIC_BATCH_CELL=<m>` changes the cell size, for measurements.

### Rendered result (Xvfb, software GL, warrior at the default spawn, 1600×900)
| Area | Draw calls before → after | Triangles before → after | Nodes before → after | Batch time at load |
|---|---|---|---|---|
| hub | 754 → **326** (−57 %) | 236 679 → **107 551** (−55 %) | 1 165 → 599 | 1.6–3.7 ms |
| forest (37 enemies) | 842 → **418** (−50 %) | 515 749 → **398 431** (−23 %) | 2 332 → 1 402 | 3.5 ms |
| throne | 2 988 → **448** (−85 %) | 523 163 → **373 235** (−29 %) | 4 346 → 758 | 4.8 ms |
| crucible | 1 901 → **347** (−82 %) | 411 149 → **309 255** (−25 %) | 3 542 → 931 | 2.6 ms |

The throne, the old worst case, is now at 22 % of the 2 000 draw-call budget.

**How the design was checked:**
- **Without LODs at first:** the first version flattened at runtime and lost the import LODs, so the
  triangle count *rose* (hub 237 k → 442 k, throne 523 k → 733 k). The Compatibility renderer does use
  mesh LODs. Baking the merged meshes with new LODs fixed this; the counts are now below the unbatched figures.
- **Cell size:** 16 m against 32 m. 32 m was better on both draw calls (hub 326 vs 355, crucible 347 vs 369)
  and triangles (hub 108 k vs 120 k, throne 373 k vs 404 k), so 32 m is the default. Re-check it for the
  large Ashmark outdoor area (VS-01d), where finer culling may pay off.
- **CPU (headless):** forest process time over 3 runs each: 2.05–3.89 ms unbatched against 2.58–3.14 ms
  batched (means 2.78 / 2.79), so no CPU cost. Batching costs 1.6–4.8 ms once per area load.
- **Frame rate under software GL** does not change (hub ~3 fps, throne ~1.4 fps): that renderer is bound
  by pixel shading, not by draw calls. The draw-call saving shows on real GPUs and in WebGL (R-15).
- **Look:** stills of every area with `STATIC_BATCH=0/1` from the same spawn (`PERF_SHOTS=dir`):
  - hub: mean pixel difference 0.05, 0 % of pixels off by more than 40;
  - crucible: 0.87 / 0.8 %;
  - forest: 0.21 / 0.2 %;
  - throne: 3.1 / 3.1 %.

  In every area the differing pixels are moving enemies, telegraphs and hit flashes. Walls, floors, props, lights and shadows are identical.
- **Memory (headless):** static memory 75.5 → 85.9 MB, the cached merged meshes. Flat over 4 area cycles
  (+1 object, +0.1 MB, 0 stray nodes). Object count fell from 4 035 to 3 683.
- **Web build:** WebGL 2 shows the batched camp unchanged.

### Rules for content
- After adding or changing an environment GLB, run the bake again:
  `.tools/godot --headless --path . -s res://tools/batching/bake_flat_meshes.gd`
  `test_static_batcher` fails on a missing or outdated bake (vertex count, surfaces, LODs, shared textures).
- A prop that must stay its own node (animated, lit, interactive) belongs in an `Interactable` or gets a
  light or other non-mesh child; `flatten` skips models with anything but static meshes.
- Per-instance changes (tint, hiding one rock) are not possible on batched props. Make such a prop an occluder, or give it its own node.
- Kit pieces (VS-01k) share one material library (`assets/environment/materials/`). Pieces of different
  kinds that use the same material still draw as separate batches (one MultiMesh per piece), but they share
  the material and texture state, and their textures are loaded once (12 MB for the library instead of
  ~60 MB embedded). Draw calls per batch = materials of the piece (KIT_REFERENCE.md §2, column Mats).

### Region VI hub and first areas (FP-13d/e, 2026-12-25)
`PERF=1 PERF_AREAS=meridian_watch,shattered_approach,drifting_isles`, headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| meridian_watch (hub) | 0 | 0.00 | 0.84 | 0.64 | 1 043 | 8 ms | PASS |
| shattered_approach | 50 | 0.46 | 2.85 | 2.45 | 2 853 | 10 ms | PASS |
| drifting_isles | 52 incl. Kessra | 0.50 | 2.85 | 3.13 | 2 985 | 11 ms | PASS |

`PERF RESULT: 0 budget warnings`.
- Layout lights: the Watch 7, the Approach 6, the Isles 3. Each well and crumbling slab adds its own OmniLight.
- The Approach starts with 5 wells and 7 slabs; the Unmooring adds 2 wells and 8 rim slabs while it runs.
- The Isles have 6 wells and 18 slabs (cap 10 / 24), and Kessra's short-lived landing wells come on top.
- The island rims are many small debris colliders and props: the static batcher instances 199 (Approach) and 170 (Isles) models into 88 and 68 multimeshes.
- Draw calls were not measured (headless).

### Region VI depths (FP-13f/g, 2026-12-25)
`PERF=1 PERF_AREAS=inverted_spire,bound_orbit,void_heart`, headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| inverted_spire | 47 | 0.47 | 2.90 | 2.53 | 2 671 | 10 ms | PASS |
| bound_orbit (mini-boss) | 6 incl. Vharos | 0.08 | 0.78 | 0.71 | 1 006 | 8 ms | PASS |
| void_heart (boss) | 13 incl. the Void Architect | 0.14 | 0.94 | 0.86 | 1 317 | 8 ms | PASS |

`PERF RESULT: 0 budget warnings`.
- Layout lights: the Spire 7, the Orbit 5, the Heart 6 (cap 12).
- The Spire has 4 wells and 14 crumbling slabs (cap 10 / 24); the Orbit and the Heart none in the layout.
- The fights add at runtime: Vharos 3 voidspawn and short-lived wells; the Architect 2 rift stalkers, 3 voidspawn, wells, crumbling pools and the Unmaking's 18 tiles in phase 3. That is at most about 20 enemies in the Heart.
- Draw calls were not measured (headless).


### Region VII hub and first areas (FP-14d/e, 2026-12-26)
`PERF=1 PERF_AREAS=hearthdeep,ribwall_descent,unmade_shallows`, headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| hearthdeep (hub) | 0 | 0.00 | 0.62 | 0.43 | 1 069 | 8 ms | PASS |
| ribwall_descent | 48 | 0.29 | 1.15 | 1.43 | 2 611 | 8 ms | PASS |
| unmade_shallows | 51 incl. Ysolt | 0.35 | 1.44 | 1.36 | 2 811 | 9 ms | PASS |

`PERF RESULT: 0 budget warnings`.
- Layout lights: Hearthdeep, the Descent and the Shallows each stay within the cap of 12 (checked by `test_heart_areas`).
- The Descent has 6 road veins at load; the First Beat adds 4 veins and 2 inversions in the rib hall (10 / 2 of the caps 12 / 8).
  The Shallows have 8 veins and 5 inversions in the layout; Ysolt's mends add short-lived folds under the player (2.4 s each).
- The static batcher instances 189 (Descent) and 178 (Shallows) models into 59 and 68 multimeshes.
- Draw calls were not measured (headless).

### Region VII depths (FP-14f/g, 2026-12-26)
`PERF=1 PERF_AREAS=marrow_vaults,cradle_of_ash,heart_chamber`, headless, same driver, single run.

| Area | Enemies | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) | Worst frame | Result |
|---|---|---|---|---|---|---|---|
| marrow_vaults | 49 | 0.33 | 2.81 | 1.93 | 2 643 | 10 ms | PASS |
| cradle_of_ash | 6 incl. Hesk | 0.06 | 0.66 | 0.55 | 1 026 | 8 ms | PASS |
| heart_chamber | 13 incl. Kaerunis | 0.10 | 0.71 | 0.66 | 1 393 | 8 ms | PASS |

`PERF RESULT: 0 budget warnings`.
- Layout lights: the Vaults 7, the Cradle 6, the Chamber 5 (cap 12, checked by `test_heart_depths`).
- Veins and inversions in the layout: the Vaults 10 / 4, the Cradle 0 / 0, the Chamber 2 / 0 (caps 12 / 8). In the fight, Kaerunis's
  Heartwall (18 veins, phase 3) and the Unbeing (18 crumbling tiles, phase 4) are never up together: a later phase's edge
  replaces the earlier one (`Boss.edge_generation`). Pools add at most a few short-lived veins or folds.
- The static batcher instances 166 (Vaults), 78 (Cradle) and 111 (Chamber) models into 30, 19 and 30 multimeshes.
- Draw calls were not measured (headless).
