# kaerunis: FP-14f/g report (2026-12-26)

Reset to `claude/bold-knuth-ehkjew` (22cbf6c) before any work; the branch had not moved at the end. One commit; no version
bump; nothing pushed. No Meshy calls. `data/quests`, NPC lines and uniques were not touched (FP-14h).

## Built
- **FP-14f**
  - The Marrow Vaults (`marrow_vaults`, level 33): five halls in a fossil spine. A vein across each of the three stairs, four
    veins in the Spine Hall, a fold in the ledge passage, three folds round the Junction's vein (10 veins, 4 inversions). The
    hidden ledge (S7) chest. 49 monsters in 11 packs, waypoint, shrine.
  - The Cradle of Ash (`cradle_of_ash`, level 34): the ringed hall with pods and the great skull. Hesk the Ribkeeper, in 2 phases:
    - phase 1: cleave, slam, leap;
    - phase 2: heart-vein pools, 3 marrow crawlers, a 7-shard volley.

    He drops the Marrow Seal (`marrow_seal`, a new quest item), sets `hesk_defeated` and opens a portal to Hearthdeep.
  - The Ribwall Descent's skull sign is now a portal to the Vaults.
- **FP-14g**
  - The Heart Chamber (`heart_chamber`, level 35): entry, approach (two packs, shrine, two road veins), the Heart Gate in the
    chamber's neck (`required_item = "ember_caul,marrow_seal"`), and the chamber walled with `Heart_Chamber_Wall` with the
    heart at its north rim.
  - Kaerunis, Firstborn of the Ash, 4 phases per §4.6:
    1. volley;
    2. vein hounds, vein pools and rifts;
    3. the Heartwall, inversion pools, crawlers and the nova;
    4. the Unbeing (the crumble edge), faster pools and nova.

    It sets `kaerunis_defeated` and opens a portal to Hearthdeep.
  - The epilogue hook in `scripts/world/heart_chamber.gd`: the signal `campaign_ended`, `open_epilogue()` and the constants
    `EPILOGUE_AREA`/`EPILOGUE_SPAWN`/`EPILOGUE_LABEL`/`EPILOGUE_POINT`. `EPILOGUE_AREA` is empty for now; FP-15/16 fill it in.
  - The Unmade Shallows' road sign is now a portal to the Heart Chamber.
- Engine fix in `scripts/ai/boss.gd` (`edge_generation`). A phase with its own edge now clears the previous one and stops its
  damage loop. Before the fix, phase 4 would have stacked the Unbeing on the Heartwall and doubled the edge damage.
- Shared pieces:
  - the new helper `tools/layout/marrow_halls.gd`;
  - `heart_hollow.gd`'s `cavern()` takes an optional per-edge wall piece.
- Routing, with hub `hearthdeep` for all three areas.
- Ambience: "hollow" for the Vaults and the Cradle, and the new "heartbeat" bed for the Chamber.
- Loading art for all three areas.
- Placeholders. Both registry `target_notes` say "placeholder, own Meshy model pending":
  - Hesk is the Gnarlmaw HQ at ×3.3 with a pale bone tint.
  - Kaerunis is the Mother of the Thornheart HQ at ×5.8 with a deep ember-red tint. That makes it about 5.5 m tall, the
    largest scale and the tallest of any boss.
- Docs:
  - REGION_HEART_BENEATH §14 is the as-built section, with all ids; §5, §7, §11 and §13 are updated.
  - MASTER_TASK_LIST: FP-14f and FP-14g are COMPLETED, with the Meshy parts PENDING.
  - PERFORMANCE_BUDGETS has a new section, "Region VII depths".

## Checks
- Full suite: `RESULT: 545 passed, 0 failed`; `compiled 358 scripts, 0 broken`.
- `tests/integration/test_heart_depths.gd` has 7 tests. `test_heart_areas.gd` now expects the two portals instead of the
  placeholder signs.
- Smoke: `SMOKE RESULT: 0 failures`.
- Perf (`PERF=1 PERF_AREAS=marrow_vaults,cradle_of_ash,heart_chamber`): `PERF RESULT: 0 budget warnings`.
  - Enemies: 49 / 6 / 13.
  - Worst frame: 10 / 8 / 8 ms.
- Renders reviewed: high overviews, game shots, the boss close-ups and the loading art. These were fixed:
  - stray vein-root dressing;
  - floor squares past the round walls;
  - Hesk too small and dark;
  - the Chamber loading still aimed into the niche.

## Ids for FP-14h
- Flags: `hesk_defeated`, `kaerunis_defeated`.
- `boss_defeated` events: `hesk`, `kaerunis`.
- Quest items: `marrow_seal` (new), `ember_caul`.
- Spawns:
  - marrow_vaults: `default`, `from_descent`, `from_cradle`
  - cradle_of_ash: `default`, `from_vaults`
  - heart_chamber: `default`, `from_shallows`
  - The existing ribwall_descent `from_vaults` and unmade_shallows `from_heart_chamber` are used as the return spawns.
- Waypoints in all three areas. The S7 Vaults chest is at `MarrowVaults.LEDGE_CHEST` (-33.5, 31.5).

## Files touched outside my own
- `tools/layout/areas/ribwall_descent.gd`, `tools/layout/areas/unmade_shallows.gd` and their scenes, recomposed `--fresh`.
  The diff is the sign-to-portal swap plus new unique ids.
- The header comments of both area scripts.
- `tools/layout/heart_hollow.gd`.
- `scripts/ai/boss.gd`, `scripts/core/scene_router.gd`, `scripts/fx/music_director.gd`, `assets/asset_registry.json`.
- `tests/integration/test_heart_areas.gd`.

## Known issues
- Own Meshy models are pending for Hesk, Kaerunis and the six region enemies.
- Hesk's tint brightens Gnarlmaw's crimson bark rather than making it bone-pale.
- Kaerunis reads as a flat, saturated red figure.
- The Spine Hall's fossil spines are thin from the game camera.
- Bosses respawn on re-entry, as everywhere else. After `kaerunis_defeated`, `campaign_ended` fires again on entry, but the
  portal home only opens after another kill. FP-15 may want the chamber empty after the end.
- Perf ran headless, so draw calls were not measured.
- The Q34 unique, the rare Hesk and Kaerunis drops, the quest lines and the region driver run are FP-14h.
