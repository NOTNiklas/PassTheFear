# RISK REGISTER

Scale: Probability (P) and Impact (I) 1–5; Score = P × I. Status: OPEN / MITIGATING / CLOSED.
Review at the end of every day block.

| ID | Risk | Category | P | I | Score | Mitigation | Owner day | Status |
|---|---|---|---|---|---|---|---|---|
| R-01 | Scope: Master Plan targets 7 classes, 21 masteries, 7 regions, endgame – far beyond one developer-agent's throughput | Production | 5 | 5 | 25 | Strict day blocks; Technical Spike → Vertical Slice gates; no later feature while a dependency is missing | all | OPEN |
| R-02 | Existing class roster (Warrior, Ranger, Sorcerer, Witch, Monk, Mercenary) differs from the specified 7 classes | Design | 5 | 3 | 15 | ADR-0002: map 4 classes, keep Monk/Mercenary as legacy until Vertical Slice, add 3 new classes later; save migration | 2, 10 | MITIGATING |
| R-03 | Physics time grows superlinearly with enemy count (O(n²) separation, `get_nodes_in_group` per enemy per frame): forest 14 ms with 37 enemies | Performance | 4 | 4 | 16 | Day 11: separation staggered (every 3rd frame) and skipped for resting idle bodies, which also skip move_and_slide; `enemy_ai_ms` probe 2.9 → 1.7 ms (budget 2 ms). Spatial hash still open for > 60 enemies | 11, 20 | MITIGATED |
| R-04 | Draw calls up to ~3 000 in the throne (individually instanced tiles/walls/props), no LOD | Performance | 4 | 3 | 12 | MultiMesh/merged static geometry, `visibility_range` LODs, budget checks in `PERF=1` | 16, 20 | OPEN |
| R-05 | No object pooling (projectiles, VFX, damage numbers, telegraphs) → GC/alloc spikes in big fights | Performance | 3 | 3 | 9 | Generic `NodePool` | 16 | OPEN |
| R-06 | Meshy credit budget (3 100) insufficient for all assets if used carelessly (~55 cr per rigged character) | Assets/Cost | 3 | 4 | 12 | Credit ledger in `asset_registry.json`; cheap drafts (meshy-6-lite / t2) first; only approved concepts refined; procedural fallback | 15 | OPEN |
| R-07 | Meshy-generated rigs/clip names do not match `CharacterVisual`'s 8 clip contract; topology/scale unpredictable | Assets | 4 | 3 | 12 | Asset standard + `check_assets` validator; clip-name remap table; Blender retarget only when needed | 15 | OPEN |
| R-08 | Status effects hard-coded in `Combatant`/`DamageService` → reactions (Day 7) would multiply special cases | Architecture | 5 | 4 | 20 | Day 6: `StatusEffectData` + `StatusController`; 6 regression tests written first stayed green through the refactor | 6 | CLOSED |
| R-09 | Infinite / exponential reaction chains (reaction → status → reaction) | Architecture | 4 | 4 | 16 | Day 7: CombatEvents depth guard, max_chain_depth, per-target cooldown, one reaction per event; cyclic-definition test passes | 7 | CLOSED |
| R-10 | Monolithic scripts (`enemy.gd` 494, `area_base.gd` 382, `player.gd` 372) conflict with the "no monoliths" rule and slow change | Maintainability | 4 | 3 | 12 | Day 3 player components; Day 11 enemy split into EnemyBrain (+Ranged/Support), EnemyMotor, EnemyLifeBar (enemy.gd 563 → 444 incl. docs); `area_base.gd` remains (VS world) | 3, 11 | MITIGATED |
| R-11 | Hit detection is geometric queries in executor code, not hitbox/hurtbox components; hard to give actions windows and cancel rules | Architecture | 1 | 3 | 3 | Day 4: Hurtbox/HitQuery/Hitbox + action phases implemented and tested | 4 | CLOSED |
| R-12 | Godot 4.7 strict typing errors (Variant inference) break compilation of whole scripts; one broken script hides others | Tech | 2 | 3 | 6 | `tools/run_tests.sh` compiles every script first; smoke_boot quits on compile failure; NAMING.md typing rule | 2 | MITIGATING |
| R-13 | Save schema changes (renamed classes, new slots, attributes) corrupt or reject old saves | Data | 3 | 3 | 9 | Schema version + `migrate()` chain; Day 2: round-trip, corrupt-file and legacy-folder regression tests | 2, 18 | MITIGATING |
| R-14 | Gamepad support required "from the start" but only movement is mapped; UI is mouse-only | UX | 4 | 3 | 12 | Day 3 input layer with aim-stick + auto-target; Day 17 focus navigation | 3, 17 | OPEN |
| R-15 | Rendering verification only under software GL (llvmpipe); real GPU performance unknown | Test | 3 | 3 | 9 | Record headless CPU metrics as the regression baseline; flag GPU numbers as unverified | 20 | OPEN |
| R-16 | Godot Web Editor / web export: Compatibility renderer works, but threads/SharedArrayBuffer and file size (GLBs ≈ 60 MB total) may be problematic | Platform | 3 | 3 | 9 | Keep Compatibility renderer, texture compression, export test in Day 20 | 20 | OPEN |
| R-17 | Code-built scenes are not editable in the (web) editor → designers cannot tweak levels | Workflow | 3 | 2 | 6 | `.tscn` wrappers for actors; data-driven level layouts for VS | 3, VS | OPEN |
| R-18 | IP risk: the original request mentioned a "PoE2 clone" | Legal | 2 | 5 | 10 | Original names, art and UI only (see ADR-0002); no copied texts, icons or tree layouts | all | MITIGATING |
| R-19 | Session/usage limits interrupt work mid-change | Process | 4 | 2 | 8 | Small commits per task; MASTER_TASK_LIST + DEVELOPMENT_LOG updated per day; scheduled continuation task | all | MITIGATING |
| R-20 | Language: Master Plan is German, earlier decision was English for UI/code/docs | Process | 2 | 2 | 4 | ADR-0004: code/UI/docs English, German design names kept as reference glossary | 1 | CLOSED |
| R-21 | Engine reports "2 resources still in use at exit" after the unit test run (leak at shutdown, likely static caches) | Tech | 3 | 1 | 3 | Investigate with `--verbose` on Day 20 (memory review); harmless at runtime | 20 | OPEN |
