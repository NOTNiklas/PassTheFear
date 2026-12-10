# DEVELOPMENT LOG – ASHEN COVENANT

Every working step is recorded here, newest day at the bottom. Earlier prototype history
("Dark Ascension", sessions 1–2) is summarized in `docs/PLAN.md` § Session log.

---

## Day 1 – Project analysis and technical planning (2026-12-10)

### Work steps
1. Read the full Master Plan (`ASHEN_COVENANT_MASTER_PLAN.md`, 3 922 lines).
2. Committed in-flight prototype work first so the audit starts from a clean tree
   (`fcae659`: stash + trade logic with atomic transactions and tests).
3. Checked toolchain: Godot 4.7.1, Blender 5.3.1 (bpy), Python 3.13; Meshy MCP reachable
   (premium plan, 3 100 credits, unlimited downloads) – only read-only calls used.
4. Inventoried folders, scenes (4), scripts (52, ≈ 6 400 lines), data (132 `.tres`), assets (32 GLBs:
   triangle counts, materials, bones, clips, texture sizes), tests and `project.godot`.
5. Built the script dependency map and the EventBus contract table.
6. Wrote `tests/perf_driver.gd` (selected via `PERF=1`) and measured a baseline (see audit §10).
7. Wrote PROJECT_AUDIT, TECHNICAL_ARCHITECTURE, SYSTEM_DEPENDENCIES, RISK_REGISTER, ADR-0001…0005,
   MASTER_TASK_LIST and the Day 2 plan.

### Decisions
ADR-0001 adopt existing codebase · ADR-0002 rename + class mapping (provisional, owner review) ·
ADR-0003 Meshy primary / Blender fallback · ADR-0004 English · ADR-0005 Compatibility renderer.

### DEVELOPMENT REPORT
- **Date:** 2026-12-10
- **Day block:** Day 1 – Project analysis and technical planning
- **Implemented systems:** none (analysis day); measurement tool `tests/perf_driver.gd`
- **New files:** `documentation/production/{PROJECT_AUDIT,RISK_REGISTER,MASTER_TASK_LIST,DEVELOPMENT_LOG,DAY_02_PLAN}.md`,
  `documentation/architecture/{TECHNICAL_ARCHITECTURE,SYSTEM_DEPENDENCIES}.md`,
  `documentation/architecture/decisions/{README,ADR-0001…0005}.md`, `tests/perf_driver.gd`
- **Changed files:** `tests/smoke_boot.gd` (PERF switch), `docs/PLAN.md` (pointer to new docs)
- **Successful tests:** unit 22/22 + 61 scripts compiled; smoke 0 failures; perf probe ran for 3 areas
- **Failed tests:** none
- **Fixed bugs:** none today (stash/trade test fixture fixed before the audit commit)
- **Open problems:** see RISK_REGISTER (top: R-01 scope, R-08 hard-coded statuses, R-03 physics scaling)
- **Technical risks:** 20 registered, 4 with score ≥ 16
- **Architecture changes:** none in code; target architecture documented
- **Performance:** headless 145 FPS in all areas; physics 14.1 ms in forest (37 enemies); 3 004 draw calls in throne (software GL)
- **Next day block:** Day 2 – Project foundation (`DAY_02_PLAN.md`)
- **Acceptance status:** ACCEPTED – project fully analysed, concrete plan exists, no changes to working systems

---

## Day 2 – Project foundation (2026-12-10)

### Work steps
1. Moved tests into `tests/unit`, `tests/integration`, `tests/regression`, `tests/performance`
   (with their `.uid` files); updated driver paths in `tests/smoke_boot.gd`. Runner discovery is recursive,
   so no runner change was needed.
2. Added `Log` (`scripts/core/log.gd`): levels, channels, 200-line history, counters, `ASHEN_LOG=debug`.
   Adopted in `DB` (missing folders, load failures, duplicate ids, unknown non-empty ids – logged once)
   and `SaveManager` (write/rename/corrupt errors, successful saves).
3. Added `tests/unit/test_data_integrity.gd`: id format, id = file name, uniqueness, and cross-references
   (class → skills/items/passive start/model, skill → behaviour/status/damage type/summon, support item ↔
   support, affix → at least one item tag, enemy → model/status/damage type, quest → prerequisites/rewards/
   kill targets, passive links). All data passed on the first run – no data fixes needed.
4. Renamed the project to **Ashen Covenant** (`project.godot`, main menu title, README). Because the
   `user://` folder follows the project name, `SaveManager` now imports saves from the old
   "Dark Ascension" folder once (never overwriting). Regression tests: save round trip, corrupt save,
   legacy import.
5. `PERF=1` now compares against budgets and prints `BUDGET … PASS|WARN` lines.
6. Documentation: `documentation/README.md` index; conventions (PROJECT_STRUCTURE, NAMING,
   ERROR_HANDLING, TESTING); architecture (SYSTEM_RESPONSIBILITIES, DATA_RESOURCES, PERFORMANCE_BUDGETS);
   gameplay/GLOSSARY (all Master Plan names DE ↔ EN).

### DEVELOPMENT REPORT
- **Date:** 2026-12-10
- **Day block:** Day 2 – Project foundation
- **Implemented systems:** logging (`Log`), data integrity validation, legacy save import, perf budgets
- **New files:** `scripts/core/log.gd`, `tests/unit/test_log.gd`, `tests/unit/test_data_integrity.gd`,
  `tests/regression/test_save_regression.gd`, `documentation/README.md`,
  `documentation/conventions/{PROJECT_STRUCTURE,NAMING,ERROR_HANDLING,TESTING}.md`,
  `documentation/architecture/{SYSTEM_RESPONSIBILITIES,DATA_RESOURCES,PERFORMANCE_BUDGETS}.md`,
  `documentation/gameplay/GLOSSARY.md`
- **Changed files:** `project.godot` (name, description), `scripts/core/db.gd`, `scripts/save/save_manager.gd`,
  `scripts/ui/main_menu.gd` (title), `tests/smoke_boot.gd`, `tests/performance/perf_driver.gd`, `README.md`,
  moved test files
- **Successful tests:** compile 66/66; unit + regression 33/33; smoke 0 failures; input (Xvfb) 0 failures;
  perf probe ran (1 budget WARN)
- **Failed tests:** none (one self-inflicted parse error in the new regression test fixed before commit)
- **Fixed bugs:** none in gameplay
- **Open problems:** physics budget exceeded in the forest (10.8 ms / 8 ms, R-03); shutdown resource
  leak message (R-21); draw calls (R-04, rendered only)
- **Technical risks:** R-12 and R-13 lowered; R-21 added
- **Architecture changes:** test folder structure; `Log` as the logging standard; DB logs unknown ids
- **Performance:** hub process 2.9 ms / physics 4.6 ms; forest 4.6 / 10.8 ms (WARN); throne 5.2 / 5.5 ms;
  throne 4 185 nodes
- **Next day block:** Day 3 – Character controller (plan below)
- **Acceptance status:** ACCEPTED – project starts without errors (smoke + input), foundation documented

### Day 3 plan (based on the current `player.gd`, 372 lines)
1. Regression tests first: movement speed, camera-relative direction, dodge distance + i-frame window,
   input buffering, hold-to-repeat (headless, using `Input.action_press` and physics frames).
2. Split `Player` into components without behaviour change: `PlayerInput` (keyboard/mouse/gamepad →
   intent), `PlayerMovement` (velocity, dodge), keep `Player` as the composition root.
3. Gamepad: right-stick aim with auto-target fallback (nearest enemy in a cone), skills on face/shoulder
   buttons, dodge on B/Circle, flasks on d-pad; `project.godot` input map additions.
4. Explicit animation state machine (`idle, run, dodge, attack, cast, hit, dead`) in `CharacterVisual`
   with priority and lock rules instead of direct `play()` calls.
5. Action phases groundwork (startup/active/recovery timing in `AbilityRunner`) only as data – full
   use on Day 4.
6. Camera: distance setting hook (used by the Day 17 settings menu).
