# DAY 2 PLAN – Project foundation (based on the Day 1 audit)

Goal (§55): a clean, extensible Godot base structure; the project starts without errors and the
technical foundation is documented. Constraint: no behaviour change to working gameplay systems.

## Starting point (facts from Day 1)
- Folder layout exists and works (`scripts/<domain>`, `data/<kind>`, `assets/<group>`); ADR-0001 keeps it.
- Tests: flat `tests/` with 4 unit suites + 4 drivers; the runner already discovers `test_*.gd` recursively.
- No logging helper; errors use ad-hoc `push_error`/`print`.
- Ids are lowercase snake_case in practice but undocumented and unvalidated.
- Project title still "Dark Ascension"; save file in `user://`.

## Tasks, order and acceptance

| # | Task | Output | Acceptance |
|---|---|---|---|
| 1 | Folder ownership review; create `documentation/README.md` index; point `docs/PLAN.md` and README at it | docs | every folder has an owner and purpose in `conventions/PROJECT_STRUCTURE.md` |
| 2 | Autoload contracts: responsibilities, allowed dependencies, what each must not do | `architecture/SYSTEM_RESPONSIBILITIES.md` | covers all 8 autoloads + planned managers |
| 3 | Data resource catalogue: every existing `*Definition` field + planned `*Data` schemas (Status, Reaction, Modifier, BossPhase, Region, Dungeon) | `architecture/DATA_RESOURCES.md` | matches the code (generated field list) |
| 4 | Id conventions (`snake_case`, prefixes for assets `CHR_/ENM_/BOS_/ENV_/WPN_/VFX_`, unique per kind) + automated validator | `conventions/NAMING.md`, `tests/unit/test_data_integrity.gd` | test verifies: id == file name, unique ids, all cross-references (class → skills/items, item → affix groups, quest → enemy/area/item) resolve |
| 5 | Error-handling policy | `conventions/ERROR_HANDLING.md` | rules for data errors, runtime errors, save errors, asserts in tests |
| 6 | `Log` helper (levels, channels, ring buffer of last 200 lines for the debug overlay, counts of warnings/errors) | `scripts/core/log.gd`, `tests/unit/test_log.gd` | unit tests pass; adopted in DB (unknown id) and SaveManager (load/save errors) only – no wide refactor |
| 7 | Test structure: move suites to `tests/unit/`, drivers to `tests/integration/`, `tests/performance/`, add `tests/regression/` with a save round-trip regression | moved files (+ `.uid`) | `tools/run_tests.sh` still green, smoke still 0 failures |
| 8 | Rename to Ashen Covenant (project name, window title, menu title, README); `SaveManager` keeps reading the old save | `project.godot`, `main_menu.gd`, README | menu shows new title; old save loads (regression test) |
| 9 | Performance budgets | `architecture/PERFORMANCE_BUDGETS.md`; `PERF=1` prints PASS/WARN against the budgets | budgets numeric, linked to R-03/R-04 |
| 10 | Glossary DE↔EN (classes, skills, statuses, reactions, rarities, materials, regions) | `gameplay/GLOSSARY.md` | covers all names in Master Plan Parts III–X |
| 11 | End of day: run unit tests, smoke, input test; update DEVELOPMENT_LOG, MASTER_TASK_LIST, RISK_REGISTER; commit + push | – | all green |

## Out of scope for Day 2
Combat or controller changes (Day 3/4), new data kinds as `.tres` (created on their own days),
renaming class ids (alias table comes with Day 10 / Warden).

## Risks for the day
- Moving test files breaks `uid://` references → move `.uid` files together and re-import before running.
- Renaming `config/name` changes `user://` path → handled by explicit save-path migration and test.
