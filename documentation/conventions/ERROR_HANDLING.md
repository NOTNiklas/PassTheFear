# ERROR HANDLING AND LOGGING

## Logging
Use `Log` (`scripts/core/log.gd`), not `print`/`push_error`, in gameplay code:
`Log.debug|info|warn|error(channel, message)`.
Channels: `data, save, combat, skill, status, reaction, ai, loot, craft, ui, asset, world, perf`.
- DEBUG is off by default; enable with env `ASHEN_LOG=debug`.
- WARN/ERROR go to the engine (`push_warning`/`push_error`) and are counted (`Log.count`).
- The last 200 lines are kept in `Log.history` for the debug overlay.
- Tests that provoke errors set `Log.echo = false` and restore it afterwards.
- Test drivers keep using `print` for machine-readable result lines (`SMOKE RESULT`, `PERF`, `BAL`).

## Rules
| Situation | Behaviour |
|---|---|
| Unknown data id (non-empty) | lookup returns `null`, `Log.error("data", …)` once per id; caller must handle `null` |
| Empty id | means "none"; silent |
| Duplicate id while loading | `Log.error`; the later file wins; the integrity test fails |
| Invalid player action (no mana, on cooldown, illegal slot) | return `false`, UI feedback via `EventBus.message`; no log above DEBUG |
| Programming error (impossible state) | `assert()` in debug builds + `Log.error`; never silently continue with corrupt state |
| Save write failure | keep the previous file (tmp + rename), `last_error`, `Log.error`, UI message |
| Corrupt/unknown save | return empty, `Log.error`, menu shows no Continue |
| Asset missing | fall back to a placeholder mesh, `Log.error("asset", …)` |
| Inventory/trade operations | atomic: snapshot → change → restore on failure |

Never hide errors: no disabled tests, no swallowed errors without a log line, no `if x == null: return`
without a reason in a comment or a log call.
