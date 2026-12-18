# Tides agent report – FP-10g The Crown Sanctum + the Drowned Emperor, FP-10h quests and uniques

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` (7b2a3ec) before any work, then merged
with `claude/bold-knuth-ehkjew` after FP-10f (vaults) landed (a `scene_router.gd` and `MASTER_TASK_LIST.md`
conflict, both resolved). No version bump, nothing pushed, no Meshy calls, `.tools` not added.

Not touched: the Tide Archive, the Pearl Vaults, their router entries, Corallith's data.

## What was built
1. **The Drowned Emperor** (FP-10g).
   - Data: `data/enemies/drowned_emperor.tres`, `data/bosses/drowned_emperor.tres`, and
     `data/boss_phases/drowned_emperor_p1..p3.tres`, following the REGION_SUNKEN_CROWN §4.6 table:
     - volley 7 / 11 bolts;
     - rifts 4 / 6;
     - two Drowned Courtiers in phase 2;
     - nova in phase 3;
     - a maelstrom edge (`edge_kind` "current") in phase 3.
   - `BossPhaseData.pool_kind` is new. With "whirlpool", `Boss.spawn_pool` leaves a whirlpool `Hazard`
     (pull `Boss.WHIRLPOOL_PULL` 2.6 m/s, lasting `pool_time` 8 s) with a turquoise telegraph. Blight pools
     are unchanged.
   - Model (placeholder): the Ash King's HQ rig through the registry target `enemy:drowned_emperor`, with
     `target_notes` "placeholder, own Meshy model pending". It plays at ×1.3 with a turquoise tint.
2. **The Crown Sanctum** (`crown_sanctum`, level 15, hub `saltmere`, music "sanctum").
   - Files: `tools/layout/areas/crown_sanctum.gd`, `scripts/world/crown_sanctum.gd` (`gate_ready()`) and
     `scenes/world/crown_sanctum.tscn`.
   - Entry arch and waypoint, then the Way of the Mage-Kings: statues, a sign, 2 packs and a pearl shrine.
   - The **Crown Gate** is a VAULT door needing the flag `coral_thessane_defeated` and the item
     `pearl_seal`.
   - A ring-walled throne hall with warm braziers.
   - `LayoutBoss` `drowned_emperor`: seal at the gate, `defeat_flag` `drowned_emperor_defeated`, return
     portal to `saltmere` / `from_sanctum`.
   - **Saltmere's drowned stair** (`tools/layout/areas/saltmere.gd`, `_sanctum_stair()`): a portal to
     `crown_sanctum` / `from_saltmere`, locked until `corallith_defeated`.
   - Loading art: `assets/ui/loading/crown_sanctum.jpg`, with warm accent lights.
3. **Quests** (FP-10h):
   - `q10_coast_road` (Seren → Oriel);
   - `q11_turning_tide`, `q12_sluice_and_sigil`, `q13_pearl_vaults` and `q14_drowned_emperor` (Oriel);
   - `s3_what_the_sea_kept` (Tamsin, side quest).

   NPC lines and greetings were added to `oriel`, `seren` and `tamsin`. Rewards:
   - XP;
   - flasks and shards;
   - passive points (Q12, Q14);
   - recipe `smith_pearlforge` (new, locked; Q13);
   - `unique_tidebound_diadem` (Q14);
   - for S3: shards in place of gold (the game has no gold), the `tidal_infusion` gem, and a **rare** Gold
     Ring through the new `QuestDefinition.reward_rare_items`.
4. **Uniques**, wired in `LegendaryEffects` like thorn_bloom and root_splitter, with icons rendered from new
   bespoke models in `blender/icons/item_models.py`.

   | Item | Effect | Source |
   |---|---|---|
   | `unique_tidebound_diadem` | `tidebound`: a kill while Wet grants `tide_surge` (no mana cost for 2 s); water cannot carry the wearer | Q14 |
   | `unique_undertow` | `undertow`: a hit on a Wet enemy chains 60 % of its damage as lightning to another Wet enemy within 6 m | Drowned Emperor, 20 % |
   | `unique_vaultwarden_bulwark` | `coral_ward`: a block gives +300 armour for 3 s | Corallith, 20 % |

   The boss drops use the new `ItemBase.boss_drop` and `boss_drop_chance` fields, rolled by
   `LootGenerator.boss_uniques` in `Enemy`'s boss loot. The statuses `tide_surge` and `coral_ward` are new.

## Results
- Full suite after the merge with FP-10f: **401 passed, 0 failed**; 272 scripts compiled, 0 broken. The new
  tests are `tests/integration/test_crown_sanctum.gd` and `tests/integration/test_sunken_quests.gd`; the
  Pearl Seal and Tide Archive asserts now run for real.
- Smoke: **0 failures**.
- Perf for `crown_sanctum` (headless, before the merge, unchanged by it):
  - 0.32 ms AI, 2.29 ms process, 3.99 ms physics;
  - 1 672 nodes, 12 enemies;
  - 482 draw calls (rendered);
  - 0 budget warnings.

  A row was added to `documentation/architecture/PERFORMANCE_BUDGETS.md`.

## Files outside this block's own files
`tools/layout/areas/saltmere.gd` and `scenes/world/saltmere.tscn` (recomposed),
`scripts/ai/boss.gd`, `scripts/ai/boss_phase_data.gd`, `scripts/ai/enemy.gd`, `scripts/world/hazard.gd`,
`scripts/combat/damage_service.gd`, `scripts/abilities/ability_runner.gd`, `scripts/quests/quest_manager.gd`,
`scripts/quests/quest_definition.gd`, `scripts/items/item_base.gd`, `scripts/items/loot_generator.gd`,
`scripts/items/legendary_effects.gd`, `scripts/core/scene_router.gd`, `assets/asset_registry.json`,
`data/npcs/{oriel,seren,tamsin}.tres`, `blender/icons/{icon_materials,item_models}.py`,
`tests/unit/test_data_integrity.gd`, `documentation/gameplay/REGION_SUNKEN_CROWN.md`,
`documentation/production/MASTER_TASK_LIST.md`, `documentation/architecture/PERFORMANCE_BUDGETS.md`.

## Known issues / open
- The Emperor's model is a placeholder: it reuses the Ash King's model, including the greatsword. Its own
  Meshy model (§8.2) is still to do.
- Saltmere's drowned-stair arch partly overlaps the cliff border. This reads as a "sealed stair" and was
  left as is.
- In phase 3, whirlpool pools, the maelstrom ring and the rift hazards can add up to about 20 water hazards
  at once. Perf stayed within budget in the headless run, but it was not tested on low-end hardware.
- FP-10h is still open: the region driver (`region2_driver.gd`-style end-to-end run) and a save round trip
  of the whole region.
