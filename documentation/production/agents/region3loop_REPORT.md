# Region3loop agent report – FP-10h the Region III loop driver and save round trip

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` (e3f7a46) before any work. No version
bump, nothing pushed, no Meshy calls, `.tools` and `.godot` not added.

## What was built
- `tests/integration/region3_driver.gd` (extends `region2_driver.gd`): plays Region III end to end for each
  class through the real NPCs, portals, switches, doors, events and bosses. Defaults: `REGION_LEVEL` 13,
  `REGION_SLOT` 8. The full route is in REGION_SUNKEN_CROWN.md §6.2.
  - Start state: Q1–Q9 done, the Region I/II flags set, the earlier waypoints known. The kit is the best of
    40 item-level-12 rares, plus 4 life and 4 mana flasks.
  - Q10–Q14 and S3 (all three vaults with their chests). Every boss and named fight has a respawn route.
    Boss time is logged per boss.
  - Checks: the region played through to the Emperor's hand-in, the Tidebound Diadem and S3's rare Gold
    Ring received. Then save, load and a `SaveSnapshot` diff with no repair notes. After the load it checks
    all 13 Region III world flags, the 6 quests, the 6 waypoints and both quest items.
- `tests/smoke_boot.gd`: `REGION=3` selects the new driver.

## Game bug fixed
- `scripts/world/door.gd` (`_collect_disc`) and `scripts/world/interactable.gd` (the sluice wheel pivot)
  moved model meshes under a new pivot without clearing their `owner`. Every VAULT door and sluice wheel
  printed about 20 engine warnings of the form "Adding '…' as child to 'Disc' will make owner … inconsistent"
  on area load: 254 per region run. They now clear the owner first, and the warnings are gone.
- No blocked paths, unreachable switches, wrong flags, missing rewards or softlocks were found. All
  routes, doors, events and hand-ins worked as authored.

## Results (assisted, LOOP_SPEED=4)
| Class | Result | Deaths | Assists | Corallith | Emperor | Level 13 → |
|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 17 | 15.9 s | 11.7 s | 19 |
| arcanist | 0 failures | 1 | 2 | 17.4 s | 102.9 s | 19 |
| ranger | 0 failures | 0 | 51 | 16.4 s | 15.4 s | 19 |

- The arcanist's death came in the Coral Quarter's west, at level 15.
- Full suite: `RESULT: 401 passed, 0 failed`. Smoke: `SMOKE RESULT: 0 failures`.

## Known issues / balance
- **XP overshoot.** Region III quests pay 30 200 xp, about 5 levels from 13; Region II paid about 15 000.
  Every class ends at level 19, against the planned 11–15, and the bosses fall in seconds. This was left as a
  balance decision (halve the quest xp, or start the loop lower).
- The ranger relies on assists (51 refills).
- Only warden, arcanist and ranger were run. The acceptance item "for every class" stays open, as do the
  perf pass of every area and the visual check.
