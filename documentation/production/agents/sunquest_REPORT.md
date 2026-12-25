# Sunquest agent report: FP-11h, Region IV quests, uniques, region driver and save round trip

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` before any work, then merged with it twice
(Region V, then Regions V/VI follow-ups). Both merges were clean. No version bump, nothing pushed, no Meshy
calls, and `.tools` and `.godot` were not added.

## What was built
- **Quests** (`data/quests/`) at Region III × 1.15 XP. The plan's "gold" is paid in shards.
  - The main chain: `q15_salt_road` (Oriel → Idris), `q16_red_wind`, `q17_gears_of_the_concord`,
    `q18_heart_ingot` (teaches `smith_sunforge`), `q19_sun_devourer` (gives the Crown of the Devoured Sun).
  - The side quest `s4_glass_remembers` (Mirelle, the three glass caches).
  - The flag ids are exactly those of §13/§14.
- **NPCs:**
  - Oriel: the Q15 hand-off.
  - Idris: lines for Q15–Q19, two greetings, and the topic "The planted fragment".
  - Mirelle: the S4 lines and a greeting after the boss.
  - Tamsin: unchanged (the plan gives her no quest).
- **Recipe:** `data/crafting/smith_sunforge.tres` (+12 item levels, Rare/Epic).
- **Uniques**, with effects in `scripts/items/legendary_effects.gd` and icons from `render_item_icons.py` (new
  builders in `blender/icons/item_models.py`):
  - `unique_crown_devoured_sun` (`devoured_sun`): a kill while Burning heals 3 %, and the wearer is immune to
    Sand-Blinded (via `StatusController.apply`);
  - `unique_dawnbreaker` (`dawnbreaker`, the Sunswallower, 20 %): every fifth attack hit erupts for 150 % fire
    within 2.5 m;
  - `unique_tyrant_anvil` (`tyrant_anvil`, Anvilheart, 20 %): a block heats the next attack, which deals
    20 + 4 × level added fire (via `DamageService.apply_hit`).
  - There is a new status, `anvil_heat`, with its icon.
- **Tests:** `tests/integration/test_ember_quests.gd` (10 tests), plus a cache-wall regression test in
  `test_underforge.gd`.
- **Driver:** `tests/integration/region4_driver.gd` (`REGION=4`, level 17, slot 9), wired in `tests/smoke_boot.gd`.
  - It plays Saltmere → Emberrest → the dunes → the graveyard → the Underforge → the Crucible Deep → the Sun
    Temple, with every hand-in.
  - Every boss has a respawn route, and boss time is logged per boss.
  - At the end it saves, loads and diffs a `SaveSnapshot` (empty). It then checks 18 flags, 6 quests,
    6 waypoints, both quest items, the Crown and the recipe.
  - `R4_TRACE=1` prints a trace for debugging stalls.

## Bugs fixed
- **Game, `tools/layout/areas/underforge.gd` and `scenes/world/underforge.tscn`:** the glass cache room skipped
  its whole west wall. Either side of the 7 m corridor mouth, about 2.5 m stood open into the rock outside the
  dungeon. The room is now walled with a door gap, and the scene was recomposed (two wall pieces added).
- **Driver, `tests/integration/loop_driver.gd`:** an enemy standing exactly on a ranged-kit bot made the back-off
  step return at once. `_clear` then spun forever inside one frame: the "hang after the bellows valve" that the
  arcanist, ranger and bloodbinder hit. The cause was confirmed with a local-debugger break. `_step_towards`
  now always yields a frame, and a zero offset gets a direction.
- **Driver, `region4_driver.gd`:** the Red Wind's time cap now restarts after a death.

## Results (assisted, LOOP_SPEED=4, level 17 → 21)

| Class | Result | Deaths | Assists | Vask | Anvilheart | Sunswallower |
|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 29 | 62.4 s | 29.8 s | 150.4 s |
| arcanist | 0 failures | 0 | 0 | 16.7 s | 23.4 s | 31.5 s |
| ranger | 0 failures | 0 | 53 | 50.7 s | 17.2 s | 21.5 s |
| summoner | 0 failures | 0 | 2 | 24.4 s | 17.8 s | 19.9 s |
| bloodbinder ¹ | 0 failures | 0 | 9 | 34.7 s | 48.0 s | 47.7 s |

¹ Before the last merge and the step fix, under `-d`.

- Full suite: `compiled 317 scripts, 0 broken`, `RESULT: 485 passed, 0 failed`.
- Smoke: `SMOKE RESULT: 0 failures`.

## Known issues
- The Meshy models (Anvilheart, the Sunswallower, three placeholder enemies) are pending. FP-11 is marked
  COMPLETED with that part PENDING.
- The warden (29) and the ranger (53) lean on assists. The warden needs about 2½ minutes for the Sunswallower.
- The bot's straight-line walk stops 3–4.7 m from a few valves (the bellows valve is behind the pipes). A probe
  shows that a player reaches each of them within the 2.6 m range.
- There is no "temple" ambience bed yet.
