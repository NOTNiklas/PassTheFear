# PERFORMANCE BUDGETS

Target (§51): 60 FPS on a PC baseline (frame budget 16.6 ms). Checked by `PERF=1` (prints
`BUDGET … PASS|WARN`); warnings become failures at the Day 20 spike review.

| Metric | Budget | Day 1 worst | Status | Related risk |
|---|---|---|---|---|
| Process time per frame | ≤ 6 ms | 5.2 ms (throne) | PASS | – |
| Physics time per frame | ≤ 8 ms | 10.8–14.1 ms (forest, 37 enemies) | **WARN** | R-03 |
| Draw calls (rendered) | ≤ 2 000 | 3 004 (throne, software GL) | **WARN** | R-04 |
| Scene nodes | ≤ 5 000 | 4 185 (throne) | PASS (close) | R-04 |
| Active enemies per area | ≤ 60 | 37 | PASS | R-03 |
| Enemy AI per physics frame (`enemy_ai_ms`, measured inside `Enemy._physics_process`) | ≤ 2 ms | Day 11: 2.9 ms before / 1.7 ms after resting-body sleep (forest, 37); Day 12: 1.25 ms forest / 0.35 ms throne with elites | PASS | R-03 |
| Active projectiles | ≤ 150 | not measured | – | R-05 |
| Active particles (GPU/CPU) | ≤ 4 000 / 1 000 | not measured | – | R-05 |
| Dynamic lights visible | ≤ 8 | not measured (fire_light per brazier) | – | ADR-0005 |
| Character GLB | ≤ 25 k tris, ≤ 8 materials, textures ≤ 2 k | 21 k / 11 materials / 256 px | materials WARN | R-07 |
| Enemy GLB | ≤ 15 k tris (boss ≤ 40 k) | 17 k (Hollow King) | PASS | |
| Environment piece | ≤ 5 k tris, LOD for > 1 k | 3.8 k, no LODs | LOD WARN | R-04 |
| Save/load time | ≤ 200 ms | < 50 ms | PASS | |

Measurement notes: headless numbers are CPU-only; draw calls only exist in rendered runs (Xvfb,
software GL here – GPU numbers are unverified, R-15).

## Note on headless physics time (Day 11)
`Performance.TIME_PHYSICS_PROCESS` in headless runs on this machine swings between 7 and 55 ms for the
same scene and code. The direct `enemy_ai_ms` probe (`Enemy.profiling`) is stable to ±0.1 ms and is
the AI budget of record; the engine physics monitor is reported but judged on rendered runs (Day 20).
