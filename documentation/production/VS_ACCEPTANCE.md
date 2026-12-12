# Vertical Slice Acceptance (Region Ashmark)

Master Plan §75 (scope) and §76 (acceptance). The vertical slice covers Region Ashmark with five areas:
Ashfall Camp (hub), the Cinder Fields (outdoor area), the Smoldering Mines (dungeon), the Broken
Ramparts (elite area) and the Ashen Keep (main boss, the Ash King). It has three classes (Warden,
Arcanist, Shadowblade), the Q1–Q4 story chain and the S1 side quest.

**Verdict: ACCEPTED, with conditions.** Every criterion that can be checked in this
environment passes. Two criteria need a human or hardware the container does not have:
- the subjective half of "consistent audiovisual quality" (§3);
- GPU frame times (T-01).

They are listed as conditions in §4. No P0 or P1 defect is open in the running game.

All numbers come from a Linux container without a GPU: Godot 4.7.1, headless unless stated, rendered
runs under Xvfb with software GL.

## 1. Acceptance criteria (§76)

| Criterion | Evidence | Status |
|---|---|---|
| The gameplay loop works | region driver plays all five areas end to end for each class: fight, loot, equip, level, allocate passives, travel, quest turn-ins, save → load (§2); arena loop driver for all three classes | PASS |
| All three classes are playable | region runs warden / arcanist / shadowblade, 0 failures each; class tests `test_warden`, `test_arcanist`, `test_shadowblade` | PASS |
| Skill interactions work | `test_skill_engine`, `test_skill_modifiers`, `test_reactions`, `test_status_effects`; 465–667 casts per class in the region runs | PASS |
| The passive tree works | `test_attributes_passives`, `test_progression`; 3 passives allocated per region run, +2 points from the Q3 and Q4 rewards | PASS |
| Loot and crafting work | `test_loot`, `test_itemization`, `test_crafting`, `test_loot_services`; 35–39 items picked and 7–11 upgrades equipped per region run; the arena loop crafts at the smithy for every class | PASS |
| The boss fight works | the Ash King (3 phases, leap, nova, burning edge, summons, arena seal) killed by every class: 127 s / 130 s / 169 s; `test_bosses_elites`, `test_boss_regression` | PASS |
| The dungeon is fully playable | the Smoldering Mines in every region run: both levers, the gate, hazards, the Slag Overseer, the Keep Sigil | PASS |
| Quests can be completed | Q1–Q4 accepted and handed in through the NPC dialogue in every region run; S1 with both decisions in `test_quests_dialogue` | PASS |
| Saves are stable | `test_save_load`, `test_save_regression`; each region run saves and reloads and compares flags and quest states; old saves with the retired Hollow King quest load without notes | PASS |
| Performance has been measured | §2 perf table: 0 headless budget warnings in the five Ashmark areas; rendered draw calls 382–737 against a 2 000 budget | PASS (GPU frame times: condition T-01) |
| No critical defects are open | TECH_DEBT.md: no open P0; the only open P1 bug (B-05) is fixed; B-04 and B-06 are fixed too | PASS |
| Audiovisual quality is consistent | one art direction across UI (VS-05), kits (VS-01k) and areas; own ambience bed per area; review shots of every area (§3) | PASS (technical) / human review: condition |

## 2. Test results

| Run | Result |
|---|---|
| Unit, integration and regression suite (`tools/run_tests.sh`) | 248 passed, 0 failed |
| Smoke (`res://tests/smoke.tscn`) | SMOKE RESULT: 0 failures |
| Input driver, keyboard and gamepad playthrough (`INPUT_TEST=1`) | INPUT RESULT: 0 failures |
| Arena loop, three classes (`LOOP=1`) | LOOP RESULT: 0 failures |
| Region loop, full quest chain (`REGION=1`, seed 11) | 0 failures for each class |

Region runs:

| Class | Kills | Deaths | Level | Items picked | Equipped | Route | Ash King |
|---|---|---|---|---|---|---|---|
| Warden | 169 | 0 | 11 | 39 | 11 | 1362 s | 127 s |
| Arcanist | 177 | 1 | 10 | 35 | 7 | 951 s | 130 s |
| Shadowblade | 176 | 0 | 11 | 36 | 9 | 1123 s | 169 s |

Performance (`PERF=1`). Headless figures are CPU time per frame. Rendered figures come from software GL,
so its frame times are not meaningful and only the draw calls count.

| Area | Nodes | Enemies | Physics ms (headless) | Draw calls (rendered) |
|---|---|---|---|---|
| Ashfall Camp | 1 216 | 0 | 0.46 (rendered run) | 737 |
| Cinder Fields | 3 426 | 48 | 1.54 | 382 |
| Smoldering Mines | 2 030 | 24 | 1.99 | 498 |
| Broken Ramparts | 1 702 | 31 | 2.88 | 475 |
| Ashen Keep | 958 | 11 | 1.16 | 455 |

Headless budget warnings: 0. The rendered run reports process-time warnings in every area (about 600 ms per frame).
That is the CPU rasteriser, not the game: the same frame is 1.7–2.9 ms headless.

## 3. Audiovisual consistency
- **Look:** every area uses the Ashmark look (warm ember light, ash fog) and the shared material library.
  Kit pieces come from the Blender kits (VS-01k). Bosses carry an orange accent. Walls fade out between the camera and the
  player.
- **UI:** one art direction (VS-05): own frames, icons and font; device-aware prompts (VS-04).
- **Audio:** music states explore → combat → boss. Each area has its own procedural ambience bed:
  - camp: embers;
  - fields: ash wind and crows;
  - mines: rumble, magma, drips and picks;
  - ramparts: gusts and banners;
  - keep: drone, braziers and a toll.

  `test_feedback` checks every bed for loudness, clipping and looping.
- **Review shots:** `documentation/gameplay/img/` (keep, ramparts, mines, fields, camp) and the UI gallery.
- **Open:** all audio is synthesised (C-03). Recorded or composed audio and a human listening pass are
  production work.

## 4. Conditions and follow-ups
| # | Item | Owner | When |
|---|---|---|---|
| V-1 | Human play-test of all three classes: feel, difficulty, early survivability (C-04, L-01) | owner | before Full Production starts |
| V-2 | GPU frame times on real hardware (T-01) | owner | before Full Production starts |
| V-3 | Recorded / composed audio (C-03) | production | Full Production |
| V-4 | Shadowblade tuning and full masteries (VS-02 note) | production | Full Production step 1 |
| V-5 | Key rebinding (C-05) | production | Full Production |

## 5. What changed at acceptance
- The spike's dev portals (forest, crucible, throne) are gone from Ashfall Camp; those areas remain as
  test areas only.
- The Hollow King side quest is retired (`QuestManager.RETIRED`). Old saves drop it silently.
- B-05: "Save & quit" / "Save & exit" stay in the game with a "Could not save" dialog when saving fails.
- B-04: the skills panel and the inventory, character sheet or quest log close each other.
- B-06: the item chosen at the smithy is outlined in the inventory.
- Own ambience beds for the four new areas.
- Test drivers:
  - the loop bot kites only with a ranged main skill;
  - the region bot steps around obstacles, follows the field roads into Hollowbrook and walks into the bell square;
  - the region bot reads the live keep after a death.
