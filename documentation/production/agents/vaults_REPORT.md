# Vaults agent report – FP-10f The Tide Archive and the Pearl Vaults + Corallith

Branch: this worktree's branch, reset to `claude/bold-knuth-ehkjew` (7b2a3ec, the drowned merge) before
any work. One commit, no version bump, nothing pushed. No Meshy calls.

Not touched: `data/quests`, `data/npcs`, `data/items`, the Drowned Emperor and the Crown Sanctum.

## What was built
1. **Tide Archive (`tide_archive`, level 13, hub `saltmere`)**, `tools/layout/areas/tide_archive.gd`,
   `scripts/world/tide_archive.gd`, `scenes/world/tide_archive.tscn`.
   - **Portico:** stair portal back to `causeway` / `from_archive`, a waypoint, a lintel hint sign and a
     pack.
   - **Stacks:** rune obelisk A (`archive_obelisk_a`), two packs.
   - **Reading Pool:** three whirlpools between floor islands. The ambush event `archive_reading_pool`
     has 2 waves (brine bloats, reef stalkers, courtiers) and a reward chest.
   - **Scriptorium:** two aisle currents, a chest, braziers, a pack, and rune obelisk B
     (`archive_obelisk_b`).
   - **Sealed Stair:** a VAULT door needing both obelisks, with a guard pack. Beyond it are the portal to
     `pearl_vaults` / `from_archive` and the spawn `from_vaults`.
   - **Rune vault (S3):** a VAULT door in the Pool's west wall. Its flag is `archive_vault`, set by a hidden
     obelisk in a niche off the Scriptorium. Inside are a treasure heap and two chests.
   - A "Rune locks woken n / 2" counter message.
2. **Pearl Vaults (`pearl_vaults`, level 14, hub `saltmere`)**, `tools/layout/areas/pearl_vaults.gd`,
   `scripts/world/pearl_vaults.gd`, `scenes/world/pearl_vaults.tscn`.
   - **Landing:** portal back to `tide_archive` / `from_vaults`, a waypoint and a sign.
   - **Three vault halls:** treasure heaps, gold braziers and glints.
     - Two Crownguard packs (`crownguard_west`, `crownguard_east`), each in a side hall with a bonus chest.
     - The centre hall has a small pack.
   - **Warden's Hall:** `LayoutBoss` `corallith` (+1 level). Its seal sits at the gate.
     - `defeat_flag` `corallith_defeated`; it drops `pearl_seal`.
     - The return portal to `saltmere` / `default` opens in the reward room.
   - **Reward room:** the great VAULT door opens on `corallith_defeated`. Inside is a reward chest
     (area script) with a guaranteed rare.
3. **Corallith**
   - Data files:
     - `data/enemies/corallith.tres`
     - `data/bosses/corallith.tres` (1 guaranteed rare, taunt immune, coral accent)
     - `data/boss_phases/corallith_p1.tres` and `corallith_p2.tres`, per the §4.5 table:
       - p1: cleave and slam with cracks, 3 rifts at range.
       - p2 (< 50 %): leap at range, summons 2 crownguards, nova every 10 s (r 6), `speed_mult` 0.85.
   - `data/quest_items/pearl_seal.tres`, modelled on the tide sigil.
   - **Model:** a reuse placeholder; its own Meshy model is pending.
     - It uses the rigged Slag Overseer HQ: `enemy:corallith` was added to `bos_slag_overseer_hq` in
       `assets/asset_registry.json`, with a note.
     - `model_scale` 1.2 (about 3.1 m) and a coral `model_tint`. The overseer's sledgehammer comes with it.
4. **Shared helper:** `tools/layout/sunken_dungeon.gd` provides Sunk_Wall rooms and corridors, braziers and
   treasure heaps.
5. **Loading art:** `assets/ui/loading/tide_archive.jpg` shows the Reading Pool. `pearl_vaults.jpg` shows
   the west vault hall with gold heaps and brazier light, against a warmer look.

## Ids (exact)
- Areas: `tide_archive`, `pearl_vaults`.
- Flags: `archive_obelisk_a`, `archive_obelisk_b`, `archive_vault`, `corallith_defeated`; also the event
  flag `archive_reading_pool`.
- Quest item: `pearl_seal`.
- Spawns:
  - Causeway: `from_archive`.
  - Archive: `default`, `from_causeway`, `from_vaults`, `waypoint`.
  - Vaults: `default`, `from_archive`, `waypoint`.

## Checks
- `tools/run_tests.sh`: **RESULT: 383 passed, 0 failed** (full suite). The new
  `tests/integration/test_tide_archive.gd` adds 5 tests:
  - markers, routing and loading art;
  - the portal chain;
  - the obelisks opening the Sealed Stair, plus the rune vault;
  - Corallith data and phases;
  - the vaults:
    - Corallith's defeat sets the flag;
    - the Pearl Seal drops;
    - the vault door opens;
    - the portal home appears;
    - the reward chest has its guaranteed rare.
- Smoke: **SMOKE RESULT: 0 failures**.
- Perf (`PERF=1 PERF_AREAS=tide_archive,pearl_vaults`, headless, single run), all budget lines PASS:
  - `tide_archive`: 22 enemies, AI 0.38 ms, process 2.42 ms, physics 2.50 ms, 2 182 nodes.
  - `pearl_vaults`: 15 enemies, AI 0.19 ms, process 1.47 ms, physics 1.33 ms, 1 867 nodes.

  The rows are in `documentation/architecture/PERFORMANCE_BUDGETS.md`; that is where the file lives, not
  under `production/`.

## Files touched outside the two areas
- `tools/layout/areas/causeway.gd` + `scenes/world/causeway.tscn`: the portico sign became a portal. It is
  the only marker change; the recompose also churned the `unique_id` values.
- `scripts/world/interactable.gd`: new `guaranteed_rare` chest field (rare-or-better extra drops).
- `scripts/core/scene_router.gd`: the two area entries. Music entries already existed.
- `assets/asset_registry.json`: the `enemy:corallith` target and a note.
- Docs:
  - `REGION_SUNKEN_CROWN.md`: §4.4–4.5 as built, plus the §5, §8.2 and §9 notes.
  - `REGION_SYSTEMS.md`: a Chest row.
  - `MASTER_TASK_LIST.md`: FP-10f COMPLETED.
  - `PERFORMANCE_BUDGETS.md`: the perf rows.

## Known issues
- Corallith is a placeholder: the Slag Overseer's body and sledgehammer, tinted coral. Its own Meshy model
  is pending (§8.2, about 44 credits).
- The archive's "stair down" to the vaults is shown as an arch over a dark pool; the kit has no
  descending stair.
- The archive is still mostly sea-cold. The warm accents are in the scriptorium's brazier and the gold
  gleam at the Sealed Stair; the vaults carry the gold.
- Headless only: the known `Parameter "material" is null` errors still appear when tinted enemies are
  freed. These are the dummy renderer's, and the tests pass.
- The region driver (FP-10h) does not yet walk through these areas.
