# Technical Spike Close (Day 20)

Master Plan §73. Goal: confirm technical feasibility. Acceptance criterion: *the technical spike is
stable, documented and fit to be the base of the vertical slice.*

**Verdict: GO for the vertical slice.** There are no open P0 defects in the running game. The one P0
item is architectural (A-02: areas are built in code). It is the first task of VS-01, not a blocker
to starting. Conditions are listed in §9.

All numbers below come from this machine: a Linux container with no GPU, Godot 4.7.1, headless
unless stated otherwise.

## 1. What the spike proves

| Area | Proven by | Status |
|---|---|---|
| Character controller, camera, input (keyboard, mouse, gamepad) | test_player_controller, input driver 22/22, gamepad focus tests (Day 17) | proven |
| Combat foundation: damage types, resistances, armour, crits, hit reactions | test_damage, test_combat, smoke run with 7 classes | proven |
| Skill engine and modifiers (supports, tags, links) | test_skill_engine, test_skill_modifiers, loop driver casts with all classes | proven |
| Status effects and reactions | test_status_effects, test_reactions, test_status_regression | proven |
| Enemy AI (5 archetypes), elites, bosses with phases and arena seal | test_enemy_archetypes, test_bosses_elites, test_boss_regression, loop driver (2 bosses: Hollow King, Cinder Abbot) | proven |
| Items, loot, inventory, equipment compare | test_itemization, test_loot, test_inventory, test_loot_services | proven |
| Crafting (smithy: awaken, reforge, etc.) | test_crafting, loop driver crafts once per class | proven |
| Attributes, passives, progression | test_attributes_passives, test_progression, loop driver allocates points | proven |
| UI, menus, tooltips, settings | test_ui_menus, tooltip-range test (R-30), input driver | proven |
| Save/load: schema v3, migration, `.bak`, repair | test_save_load, test_save_regression, loop driver save → load → snapshot diff | proven |
| VFX and audio with quality tiers and pooling | test_feedback, perf driver VFX stress | proven |
| Asset pipeline (Blender scripts, Meshy GLBs, registry) | test_asset_check, test_asset_registry | proven |
| A full gameplay loop for every class | loop driver (assisted) 7/7 | proven |
| Web export | export plus a Chromium run to the camp and a save (§6) | proven, with a workaround |

## 2. Test results (Day 20)

| Run | Command | Result |
|---|---|---|
| Unit, integration and regression suite, 5 runs in a row | `tools/run_tests.sh` ×5 | 168/168 every run (49–51 s); no flaky test; "slot >= slot_max" (R-32) not seen |
| Suite after the final Day 20 changes | `tools/run_tests.sh` | 168 passed, 0 failed |
| Smoke: 7 classes, combat, loot, save | `.tools/godot --headless --path . res://tests/smoke.tscn` | SMOKE RESULT: 0 failures |
| Input driver, headless | `INPUT_TEST=1 …` | 22/22, INPUT RESULT: 0 failures; the player's slot 0 is backed up and restored |
| Input driver, rendered (Xvfb, software GL) | `INPUT_TEST=1 … --rendering-driver opengl3` | did not finish within 20 min (killed, no result line): TECH_DEBT B-01 |
| Full loop, assisted, 7 classes | `LOOP=1 …` | LOOP RESULT: 0 failures, 75–143 s per class (VERTICAL_ARENA.md §5) |
| Full loop, unassisted | `LOOP=1 LOOP_UNASSISTED=1 …` | 2/7 classes win (Warden, Mercenary): balance finding R-33, not a code defect |
| Performance and memory | `PERF=1 …` | PERF RESULT: 0 budget warnings (§3, §4) |
| Web build | export plus Playwright/Chromium | title → class select → camp → save (§6) |

Drivers now use their own save slots (smoke/perf/balance: 95, loop: 9, tests: 96). The input
driver must use slot 0, because the shrine saves the live game; it backs up the player's save and
restores it at the end. Before Day 20, smoke autosaves could write the player's slots 0 and 1.

### Regression coverage per system
`tests/regression/` holds 17 tests that pin down the behaviour of the systems most likely to break when other code changes:

| System | Regression tests | Notes |
|---|---|---|
| Boss controller | test_boss_regression (3) | engage → phases → defeat, pattern choice by distance, engage range |
| Enemy AI | test_enemy_ai_regression (5) | melee aggro/chase/telegraphed hit, ranged kiting and shooting, stagger then resume, pack separation |
| Save | test_save_regression (3) | round trip, corrupt save rejected without a crash, legacy saves imported once |
| Status effects | test_status_regression (6) | burn strongest rule and fire resistance, poison stacks capped, bleed ignores resistances, chill/shock/freeze/stun, reset and death clear statuses |

Every other system is covered by its unit or integration file (§1). The Day 2 regression suite still
runs unchanged inside `run_tests.sh`.

## 3. Performance
Full table: PERFORMANCE_BUDGETS.md, "Spike close measurement (Day 20)". Summary:

| Area | Enemy AI ms (≤ 2) | Process ms (≤ 6) | Physics ms (≤ 8) | Nodes (≤ 5 000) |
|---|---|---|---|---|
| forest, 37 enemies | 1.18 | 2.90 | 3.47 | 2 354 |
| throne | 0.39 | 1.76 | 2.57 | 4 342 |
| crucible | 0.33 | 2.38 | 1.68 | 3 432 |

Not proven:
- GPU frame time (R-15, TECH_DEBT T-01), and draw calls on real hardware;
- under software GL the throne draws about 3 000 calls against a budget of 2 000 (R-04, A-06).

VS-01 should build regions with MultiMesh and merged static geometry from the start.

Also fixed: since Day 16 the perf driver quit after the forest VFX stress, so the throne row was
missing for four days. It runs again, and the Crucible is now included.

## 4. Memory
- **Area cycles:**
  - 4 full cycles hub → forest → throne → crucible → hub;
  - from cycle 1 to 3: +0 objects, +0.1 MB static memory, 0 stray orphan nodes;
  - static memory stays at about 75.5 MB headless.
- **Detached VFX nodes:**
  - The VFX pool keeps 38 detached nodes on purpose.
  - The first run counted them as orphans; `Node.print_orphan_nodes()` identified them, and the driver now subtracts `Vfx.pooled()`.
- **Exit warnings:**
  - "ObjectDB instances leaked" and "resources still in use" at test-runner exit are shutdown-only;
  - they come from static caches freed after the engine's check;
  - nothing grows during play (R-21 → MITIGATED, TECH_DEBT B-03 P3).
- **Save files:** 1.5–1.7 KB for an early character, one JSON write and read-back each (well inside the 200 ms budget).

## 5. Architecture review
I compared the code with TECHNICAL_ARCHITECTURE, SYSTEM_RESPONSIBILITIES and SYSTEM_DEPENDENCIES.

| Finding | Action |
|---|---|
| The architecture doc still described Save Manager v2, had no Boss controller, the wrong status-file paths and the old log location | fixed in TECHNICAL_ARCHITECTURE.md |
| LegendaryEffects autoload missing from the responsibilities table; CombatEvents and ReactionManager listed twice | fixed in SYSTEM_RESPONSIBILITIES.md (row 13, duplicates removed) |
| Gameplay code calls the camera rig through the `camera_rig` group (Boss, SkillExecutor, AreaBase, Feedback), outside the dependency rule | documented as an exception; replace with an EventBus signal (TECH_DEBT A-01, P3) |
| Areas are built in code; designers cannot edit levels in the editor | TECH_DEBT A-02, **P0 for VS-01** |
| Encounter layout lives in each area script | data model started with `Crucible.ENCOUNTERS`; generalise in VS-01 (A-07) |

The 15 autoloads, their load order and the data-driven resources (`DB`) match the docs after these fixes.

## 6. Web export (L-07)
- **Setup:**
  - export templates for 4.7.1 installed from the official release archive;
  - preset "Web" in `export_presets.cfg`: single-threaded, so no SharedArrayBuffer or cross-origin isolation is needed;
  - `tests/*` and `tools/*` excluded.
- **Export command:**
  `.tools/godot --headless --path . --export-release "Web" build/web/index.html` (output ignored by git; `build/.gdignore` keeps Godot from importing it).
- **Size:** about 80 MB (pck ≈ 44 MB, wasm 39.5 MB): TECH_DEBT T-04.
- **Run in Chromium** (WebGL 2 via ANGLE/SwiftShader): the build loads, data loads (7 classes, 33 skills, 17 supports, 67 items, 37 affixes, 8 enemies, 9 recipes), and it reaches the title, class select and camp. The skill bar and flasks are correct and the game saves slot 0 to IndexedDB.
- **Engine bug found (R-34, TECH_DEBT B-07):** converting text resources to binary on export empties every `PackedStringArray` in our data. The first web build therefore started with an empty skill bar and no flasks.
  - Reproduced natively by running the exported pack with `--main-pack` and printing the arrays.
  - Fixed with `[editor] export/convert_text_resources_to_binary=false`.
  - **Every release build must re-run that pck probe.**
- **Font coverage (TECH_DEBT B-08):** the browser has no system font fallback, so ♥ ♦ ✔ ◆ ✕ and box-drawing lines drew as empty boxes. They are replaced with ASCII and em dashes, and checked in a web screenshot.
- **Not measured:** web frame time on real hardware (software WebGL here), and loading time over a network.

## 7. Technical debt and bug priorities
See TECH_DEBT.md:
- bugs B-01…B-08;
- architecture A-01…A-08;
- content C-01…C-08;
- tests T-01…T-04.

There are no P0 bugs. P1:
- B-05 (Save & quit ignores a failed save);
- B-07 (keep the export workaround);
- A-06 (static batching/LOD);
- C-01…C-04 (class roster, art fidelity, audio, early survivability);
- T-01 (GPU).

## 8. Risks at spike close
OPEN risks with score ≥ 9 that carry into the vertical slice:
- R-15 (GPU unverified);
- R-33 (early survivability);
- R-04 (draw calls);
- the art/audio fidelity risks R-27/R-28.

Closed or mitigated today:
- R-16 (web export);
- R-21 (shutdown leaks);
- R-34 (the new export bug, worked around).

## 9. Go/no-go for the vertical slice
**GO**, under these conditions:
1. VS-01 starts with editable region scenes (A-02) and batched static geometry (A-06), not with more code-built areas.
2. Keep `convert_text_resources_to_binary=false` and probe every exported pack (R-34).
3. The vertical slice acceptance (Master Plan §76) needs a human playtest for balance (R-33) and a run on real GPU hardware (R-15). Both need the project owner, and the bots and software GL cannot replace them.
4. Fix B-05 and the rendered input-driver hang (B-01) early in the slice, so the drivers stay trusted.
