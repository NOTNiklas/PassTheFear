# Riftquest agent report: FP-13h, Region VI quests, uniques, region driver and save round trip

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` before any work and merged with it again at the
end. No version bump, nothing pushed, no Meshy calls, and `.tools` and `.godot` were not added.

## What was built
- **Quests** (`data/quests/`) at Region V × 1.15 XP, on the as-built flags (none renamed). The plan's "gold" is paid
  in shards.
  - The main chain: `q25_where_the_sky_broke` (Maren → Sabeth), `q26_the_unmooring`, `q27_chain_the_isles`,
    `q28_the_upside_down_stair` (teaches `smith_starcast`), `q29_the_architect` (gives the Architect's Plumb).
  - Q27 and Q28 both follow Q26 and Q29 needs both, as in Regions IV and V.
  - The side quest `s6_broken_links` (Corwen): the three hidden ledges' chests.
- **S6 flags.** The ledges' chests had no flags, so `RiftArea.link_chest(flag, at)` was added. Opening the chest sets
  `shattered_approach_link`, `drifting_isles_link` or `inverted_spire_link`. It is called from the three area
  scripts' `populate()`, and no layout was recomposed.
- **NPCs:**
  - Maren: only the Q25 lines.
  - Sabeth: the Q25 hand-in, Q26–Q29, and greetings after Vharos and the Architect.
  - Corwen: the S6 lines and a greeting after the Architect.
- **Recipe:** `data/crafting/smith_starcast.tres` (+18 item levels, Rare/Epic).
- **Uniques**, with effects in `scripts/items/legendary_effects.gd` and icons from `render_item_icons.py` (new
  builders in `blender/icons/item_models.py`):
  - `unique_architects_plumb` (`architects_plumb`, Q29): gravity wells cannot pull you; once every 8 s a hit you take
    opens a small void well (chaos, enemies only) at the attacker's feet. Hooks: `Hazard.carry_all` →
    `LegendaryEffects.well_fast`.
  - `unique_meridian` (`meridian`, the Architect, 20 %): your projectiles curve towards the nearest enemy within 8 m.
    Hook: `Projectile` → `LegendaryEffects.meridian_bend`.
  - `unique_bound_orbit` (`orbit_shards`, Vharos, 20 %): three shards circle you and strike enemies they touch.
- **Tests:** `tests/integration/test_rift_quests.gd` (12 tests).
- **Driver:** `tests/integration/region6_driver.gd` (`REGION=6`, level 25, slot 11), wired in `tests/smoke_boot.gd`.
  - It plays Lampwick → Meridian Watch → the Shattered Approach → the Drifting Isles → the Inverted Spire → the
    Bound Orbit → the Void Heart, with every hand-in and S6's three ledges.
  - Every boss has a respawn route, and boss time is logged per boss. Falls are counted, not failed.
  - At the end it saves, loads and diffs a `SaveSnapshot` (empty). It then checks 12 flags, 6 quests, 6 waypoints,
    both quest items, the Plumb and the recipe.

## Driver work (no game rule changed)
- The Isles' routes follow the centre lines between isle centres: rims are colliders except where a crossing lands.
- Chests pick up only the loot near them. Picking up every item in an island area walked the bot into rims for
  minutes.
- A stuck walk goes back to the route's previous point, then to the nearest isle centre. At `LOOP_SPEED=4` the bot,
  which sets its position each frame, can be pushed through a rim collider onto the void.
- The Spire's ledge passage is crossed on a safe beat (`_cross`). A fall on the far side counts as made.
- The Void Heart's bridge well is crossed without stopping to fight. Before this, the bot fought at the crushing core,
  and its shots bent into the well.

## Results (assisted, LOOP_SPEED=4, level 25 →)

| Class | Result | Deaths | Assists | Vharos | Architect | End level | Falls |
|---|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 26 | 49.5 s | 71.3 s | 28 | 18 |
| warrior | 0 failures | 0 | 14 | 88.7 s | 106.0 s | 28 | 43 |
| runeknight | 0 failures | 0 | 14 | 68.6 s | 18.9 s | 28 | 27 |
| arcanist, ranger, monk | failed (over 3 deaths) | 4+ | – | – | – | – | – |

On earlier driver versions the arcanist (3 deaths) and the ranger (0 deaths) also passed. Every class that finished
went from level 25 to 28, so the quest XP was not cut.

- Full suite: `compiled 338 scripts, 0 broken`, `RESULT: 520 passed, 0 failed` (exit 0; ObjectDB-leak warnings at exit, as before).
- Smoke: `SMOKE RESULT: 0 failures`.

## Known issues
- The Meshy models (Vharos, the Void Architect, three placeholder enemies) are pending. FP-13 is marked COMPLETED
  with that part PENDING.
- The arcanist, ranger and monk exceed three deaths on the assisted loop. Their deaths come from fights and
  from standing in a well's crushing core (see REGION_THE_RIFT §15).
- A run past MAX_DEATHS spins: `loop_driver._clear` returns at once and its callers loop. This is pre-existing;
  `region6_driver._fight_to` guards against it.
- Falls in the Architect's Unmaking are the main source of the `falls` count (by design: the floor drops out).
- Shots of any projectile kit bend into a well when the target stands beyond it. This is the FP-13a rule: a ranged
  player in a well's pull shoots into its eye.
