# Save System

Owner: `SaveManager` (autoload, `scripts/save/save_manager.gd`). Data owners: `GameState`
(character and world), `Inventory` (grids and equipment), `QuestManager` (quest states).
Day block: 18 (Master Plan §71). Acceptance: a character is saved, loaded and restored exactly.

## 1. What is saved

| Part | Owner | Key in the file | Notes |
| --- | --- | --- | --- |
| Class, name, level, XP | GameState | `character.class_id/name/level/xp` | level clamped to the XP table, XP to the level's range |
| Passive points and allocated nodes | GameState | `passive_points`, `allocated` | unknown nodes are refunded as points |
| Skill bar (5 slots) and support gems | GameState | `skill_bar`, `supports` | unknown skills fall back to the class's starting skill for that slot; unknown supports are removed |
| Inventory grid and equipment | Inventory | `inventory.grid`, `inventory.equipment` | items keep uid, base, item level, rarity, affixes, name, quantity |
| Stash | Inventory | `stash` | same format as the inventory |
| Currencies (shards, orbs) | Inventory | stackable items in the grids | there is no separate gold counter |
| Unlocked areas, current area, spawn point | GameState | `unlocked_areas`, `area`, `spawn` | `spawn` is new in v3 (before: always `default`) |
| World progress | GameState | `world` | new in v3, see below |
| Play time | GameState | `playtime` | seconds |
| Quests | QuestManager | `quests.<id>.status/progress` | status is one of locked, available, active, ready, done (available and ready since VS-01s); unknown quests and states are dropped; quests that are now available unlock again after the load, and active quests re-read world flags and the quest bag |

`world` (v3):

```json
"world": {
  "bosses_defeated": {"hollow_king": 1},
  "areas_visited": ["hub", "forest"],
  "counters": {"kills": 124, "deaths": 2},
  "flags": {"mines_lever_a": true, "fields_bell_event": true},
  "waypoints": ["hub", "fields"],
  "quest_items": ["keep_sigil"]
}
```

`flags`, `waypoints` and `quest_items` were added in VS-01s without a schema change: they are new
groups inside `world`, and a save without them loads with empty ones (the camp waypoint is always
known). On load:
- only `true` flags are kept;
- waypoints of unknown areas are dropped with a note;
- unknown quest items are dropped with a note.

QA-04 adds `world.tutorial = {"done": [step ids], "seen": [hint ids], "skipped": bool}`, again without a
schema change (`Tutorial.sanitize` drops unknown ids). A save without it is an old character: it counts
as skipped unless it is level 1 and has only seen the camp. See [TUTORIAL.md](TUTORIAL.md).

Details of the region state: `documentation/gameplay/REGION_SYSTEMS.md`.

`GameState.record(group, key)` increments any counter. The bus events `boss_defeated`, `enemy_killed`,
`player_died` and `area_entered` feed it. `GameState.boss_kills(id)` is the read side for later content
(for example, a boss that only appears once). Lasting region progress (levers, gates, events, waypoints, quest items) lives in the VS-01s groups
below; chests and shrines reset with their area on purpose.

**Not saved, on purpose:**
- The state inside an area (enemies, ground loot, cooldowns). Entering an area builds it fresh.
- Status effects and buffs. Life and mana are full after a load.
- Player settings. They live in `user://settings.cfg` (`Settings` autoload, see UI_AND_MENUS.md).

## 2. File format and location

- **Location:** `user://saves/slot_<n>.json`, pretty-printed JSON with tabs.
- **Header:** `schema_version` (currently **3**) and `saved_at` (local time).
- **Backup:** `slot_<n>.json.bak` is the previous save.
- **Temp file:** `slot_<n>.json.tmp` exists only during a write.
- **Old installs:** saves in the old project folder ("Dark Ascension") are copied once into `user://saves`, and existing files are never overwritten.

## 3. Writing (never lose the last good save)

`SaveManager.save_game(slot)`:
1. Serialise `build_save()` to text.
2. Write it to `.tmp`. If that fails, stop; the main file was not touched.
3. Read `.tmp` back and compare it byte for byte. If it differs, delete `.tmp` and stop.
4. Rename the current main file to `.bak`, replacing an older `.bak`.
5. Rename `.tmp` to the main file. If that fails, copy `.bak` back to the main file.
6. On success, emit `EventBus.game_saved(slot)`. The HUD shows "✔ Game saved" (1.2 s, then a 0.6 s fade).

Every failure sets `SaveManager.last_error`, logs an error and returns `false`. The manual save in the
pause menu shows the error as a red message.

## 4. Reading (repair, never crash)

`read_save(slot)` → `read_file(path)` → `parse_save(text)`:
1. **JSON.** If the text is not a dictionary (corrupt or truncated), the result is "save file is corrupt".
2. **Version.** A save whose `schema_version` is higher than this game's is refused with
   "newer save version X (this game reads up to Y)". It is **not** replaced by the backup: it is
   probably from a newer game build, and it must not be overwritten.
3. **Migration.** `migrate()` upgrades the save step by step (see §5).
4. **Structure.** `validate()` requires a `character` object with a known class. The grids, `world` and
   `quests` must be objects, and the lists (`allocated`, `skill_bar`, `supports`, `unlocked_areas`) must be lists.
5. **Fallback.** If any of these fails for the main file, the `.bak` file is tried. When it works, the load succeeds with the
   note "main save unreadable (…); restored the previous save".

`load_game(slot)` then hands the data to the owners:
- `GameState.load_dict`, which in turn calls `Inventory.load_dict` for the inventory and the stash, and `QuestManager.load_dict`.
- Each owner checks every id against `DB`. It **drops or repairs** what it does not know and returns one
  note per repair. Examples: an unknown item base, a malformed grid entry, an item placed outside the grid or
  overlapping another, an equipped item in a wrong slot, an unknown skill, support, passive, area or quest.
- Items that no longer fit in the grid go to the stash. Rarity and stack size are clamped.
- JSON numbers come back as floats, so the owners turn counters and progress back into ints.

The notes are in `SaveManager.last_notes` and in the log. After **Continue**, the game shows
"Save repaired: N issue(s) fixed (see log)" once the area has loaded. A load never crashes on unknown
content; the worst case is a character with missing items or refunded points.

## 5. Versions and migration

| Version | Since | Change | Migration step |
| --- | --- | --- | --- |
| 0 | before Day 2 | no `schema_version`, no quests | adds `quests: {}` |
| 1 | Day 2 | versioned saves, quests | – |
| 2 | Day 13 | six rarities: the old UNIQUE (3) becomes LEGENDARY (4) | rarity 3 → 4 in inventory, stash and equipment |
| 3 | Day 18 | world progress, exact spawn point | `world` from `GameState.new_world()` with `areas_visited` = `unlocked_areas`; `spawn` = `default` |

Rules for a new version:
1. Bump `SCHEMA_VERSION`.
2. Add one `if v < N:` branch at the end of `migrate()` that only adds or converts data.
3. Store a fixture save of the old version in `tests/fixtures/saves/save_v<N-1>.json`.
4. Extend `test_migration_from_old_versions`.

Never delete an old branch: a save can skip any number of versions.

## 6. When the game saves

| Moment | Where | How |
| --- | --- | --- |
| Area change (and the first entry after character creation) | `SceneRouter.go_to_area` | direct |
| Level up | `SaveManager._ready` → `EventBus.level_up` | `request_autosave` |
| Boss defeated | `SaveManager._ready` → `EventBus.boss_defeated` | `request_autosave` |
| Renewal shrine in the hub | `interactable.gd` | direct |
| Pause menu: "Save game", "Save & quit to menu", "Save & exit game" | `game_ui.gd` | direct |
| New character | `main_menu.gd` | direct |

`request_autosave` coalesces requests from one frame into one deferred write. A boss kill that also
levels the player up therefore writes once. The test runner sets `autosave_enabled = false`, so unit
tests do not write files as a side effect.

**Continue** in the title screen loads slot 0 and enters the saved area at the saved spawn point.

## 7. Tests

| Test | File | What it proves |
| --- | --- | --- |
| `test_round_trip_every_class` | `tests/integration/test_save_load.gd` | For each class, a rich character (XP, passives, socketed support, swapped bar, rolled items, stash currency, kills, boss kill, area/spawn, play time) is saved and loaded. The snapshot of GameState, inventories, quests and world is equal, the load has no notes, and a second save is byte-identical. |
| `test_migration_from_old_versions` | same | v1 and v2 fixture files load with the expected rarity, quest and world data |
| `test_unknown_ids_are_dropped_safely` | same | unknown class (refused), item, skill, support, passive, area and quest ids, plus bad positions, are dropped or repaired with notes |
| `test_damaged_files_and_backup` | same | `.bak` is created; a truncated main file falls back to it; an unknown class and a newer version are refused; a blocked write keeps the previous save |
| `test_autosave_points` | same | a level up saves once; a boss kill and a level up in the same frame save once |
| `test_save_regression.gd` | `tests/regression/` | older Day 2 checks: round trip, corrupt file, legacy folder import |

## 8. Limits

- Only slot 0 has a menu entry. The code supports any slot number.
- The file is not signed or checksummed. Editing it by hand is possible, and the validation only stops crashes.
- On platforms where a rename is not atomic (web export), steps 4 and 5 can leave just the
  `.bak` file after a crash; the load then uses it automatically.
