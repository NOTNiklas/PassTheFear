# TESTING

| Category | Folder | How it runs | Pass criterion |
|---|---|---|---|
| Compile check | all `res://**/*.gd` | `tools/run_tests.sh` (first step) | `compiled N scripts, 0 broken` |
| Unit | `tests/unit/test_*.gd` | `tools/run_tests.sh` | `RESULT: n passed, 0 failed` |
| Regression | `tests/regression/test_*.gd` | `tools/run_tests.sh` | same |
| Integration (smoke) | `tests/integration/smoke_driver.gd` | `.tools/godot --headless --path . res://tests/smoke.tscn` | `SMOKE RESULT: 0 failures` |
| Integration (input) | `tests/integration/input_driver.gd` | `INPUT_TEST=1` + rendered run under Xvfb | `INPUT RESULT: 0 failures` |
| Balance probe | `tests/integration/balance_driver.gd` | `BALANCE=1` + smoke command | informational `BAL` lines |
| Full gameplay loop | `tests/integration/loop_driver.gd` | `LOOP=1` + smoke command (`LOOP_CLASSES`, `LOOP_SPEED`, `LOOP_UNASSISTED`) | `LOOP RESULT: 0 failures` (assisted); unassisted = balance info (VERTICAL_ARENA.md) |
| Performance | `tests/performance/perf_driver.gd` | `PERF=1` + smoke command; options `PERF_AREAS=hub,throne` (only these areas, no VFX stress or memory cycles), `PERF_ONLY=mem` (only memory cycles), `PERF_SHOTS=dir` (one still per area), `STATIC_BATCH=0`, `STATIC_BATCH_CELL=<m>` | `BUDGET … PASS`; rendered runs add draw calls and primitives |

Rules:
- The runner discovers `test_*.gd` recursively under `tests/`; each `test_*` method gets `runner`
  with `check(cond, msg)` and `near(a, b, eps)`.
- Tests must restore global state they change (GameState is reset by `new_character`; `Log.echo`,
  save slots ≥ 90 are reserved for tests and deleted afterwards).
- Every fixed bug gets a regression test; every new system gets unit tests before it is wired into gameplay.
- Never disable or skip a failing test to get green (§2); fix it or document it as BLOCKED.
- End of every day block: unit + regression, smoke, and the drivers relevant to the day.

## Float assertions (Day 13)
`runner.near(a, b, eps)` is a pure comparison for use inside `runner.check(...)`. To assert a float
on its own, use `runner.expect_near(a, b, eps, msg)`. A bare `runner.near(...)` statement asserts
nothing (R-24).

