# Echoquest agent report: FP-12h, Region V quests, uniques, region driver and save round trip

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` before any work. A merge with it at the end
was already up to date. No version bump, nothing pushed, no Meshy calls, and `.tools` and `.godot` were not added.

## What was built
- **Quests** (`data/quests/`) at Region IV × 1.15 XP, on the as-built flags (none renamed). The plan's "gold" is
  paid in shards.
  - The main chain: `q20_remembering_city` (Idris → Maren), `q21_last_parade`, `q22_stopped_hours`,
    `q23_through_the_glass` (teaches `smith_mirrorcast`), `q24_the_nameless` (gives the Unwritten Name).
  - Q22 and Q23 both follow Q21 and Q24 needs both, as in Region IV (a small change from the plan's table).
  - The side quest `s5_what_was_forgotten` (Pell, the three hidden rooms' flags).
- **NPCs:**
  - Idris: only the Q20 hand-off.
  - Maren: lines for Q20–Q24 and greetings after Selvane and the Archivist.
  - Pell: the S5 lines and a greeting after the Archivist.
- **Recipe:** `data/crafting/smith_mirrorcast.tres` (+15 item levels, Rare/Epic).
- **Uniques**, with effects in `scripts/items/legendary_effects.gd` and icons from `render_item_icons.py` (new
  builders in `blender/icons/item_models.py`):
  - `unique_unwritten_name` (`unwritten_name`, Q24): no Time-Slowed; once every 6 s a kill raises the slain as
    an allied echo for 4 s;
  - `unique_last_page` (`last_page`, the Archivist, 20 %): every fourth spell hit repeats at 50 % as cold;
  - `unique_dukes_reflection` (`dukes_reflection`, Selvane, 20 %): a block sends the blow back as physical
    damage and Taunts enemies within 4 m for 2 s.
- **Tests:** `tests/integration/test_echo_quests.gd` (10 tests).
- **Driver:** `tests/integration/region5_driver.gd` (`REGION=5`, level 21, slot 10), wired in `tests/smoke_boot.gd`.
  - It plays Emberrest → Lampwick → the Boulevards → the Stopped Quarter → the Mirror Galleries → the Hall of
    Reflections → the Great Archive, with every hand-in and S5's three hidden rooms.
  - Every boss has a respawn route, and boss time is logged per boss.
  - At the end it saves, loads and diffs a `SaveSnapshot` (empty). It then checks 18 flags, 6 quests,
    5 waypoints, both quest items, the Unwritten Name and the recipe.

## Bugs fixed
- **Driver, `region5_driver.gd`:** the bot's walk to loot left elsewhere in the Mirror Galleries pressed it into
  walls for about 400 game seconds after the reliquary. The hidden rooms now pick up only what their chests drop.

## Results (assisted, LOOP_SPEED=4, level 21 → 25)

| Class | Result | Deaths | Assists | Ossory | Selvane | Archivist |
|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 1 | 25.3 s | 38.9 s | 23.9 s |
| arcanist ¹ | 0 failures | 1 | 14 | 18.7 s | 23.7 s | 18.0 s |
| ranger ¹ | 0 failures | 0 | 21 | 50.3 s | 21.2 s | 29.4 s |

¹ Before the loot fix.

- Full suite: `compiled 328 scripts, 0 broken`, `RESULT: 501 passed, 0 failed`.
- Smoke: `SMOKE RESULT: 0 failures`.

## Known issues
- The Meshy models (Selvane, the Archivist, three placeholder enemies) are pending. FP-12 is marked COMPLETED
  with that part PENDING.
- Only the warden, arcanist and ranger were looped.
- The arcanist (14) and the ranger (21) lean on assists.
