# SYSTEM DEPENDENCIES – Day 1

## 1. External tools

| Dependency | Version | Where | Used for | Install |
|---|---|---|---|---|
| Godot Engine | 4.7.1.stable.official | `.tools/godot` | engine, headless tests, rendering | `tools/setup_tools.sh` |
| Godot export templates | – | not installed | web/desktop export | planned (Day 20 / web build) |
| Blender (as `bpy` module) | 5.3.1 | `.tools/bvenv` | procedural placeholder assets, GLB post-processing | `tools/setup_tools.sh` |
| Python | 3.13 | system + venv | `tools/gen_data.py`, `blender/*.py` | system |
| Meshy MCP (premium) | MCP server `Meshy_MCP` | session connector | production 3D assets (text/image → 3D, texture, remesh, rig, animate) | already connected; balance 3 100 credits on Day 1 |
| Xvfb + Mesa llvmpipe | system | container | rendered screenshots in CI-like runs | system |
| git | system | – | version control, branch `claude/bold-knuth-ehkjew` | – |

Nothing in `res://` depends on a Godot add-on or a C#/.NET runtime. No GDExtension.

### Meshy MCP – verified capabilities (Day 1, read-only checks)

Verified tools: `get_balance`, `get_account` (called). Listed and documented but not yet called (they
cost credits): `text_to_image`, `image_to_image`, `text_to_3d_preview`, `text_to_3d_refine`,
`image_to_3d`, `multi_image_to_3d`, `texture_model`, `remesh_model`, `resize_model`, `check_rigging`,
`rig_model`, `animate_model`, `list_animations`, `text_to_motion`, `get_task`, `list_tasks`,
`download_model`, `create_upload`, `image_to_relief`.

Credit prices (from `get_balance`): geometry meshy-7.1/7/6/latest 20 · meshy-t2/t2.5/6-lite 5 ·
texture 10 (meshy-7 8k: 15) · text_to_image 9 · image_to_3d 30 · preview 20 · refine 10 ·
check_rigging 1 · rig 5 · animate 3/clip · remesh 5 · resize 1 · text_to_motion 3 (swift) / 10 (prime).
Downloads: unlimited on this plan.

## 2. Autoloads

| Autoload | Depends on (at runtime) | Provides |
|---|---|---|
| `EventBus` | – | 20 global signals (§4) |
| `DB` | data folders | typed lookup of all definitions by id |
| `GameState` | DB, EventBus, QuestManager | the character run: class, level, xp, stats, inventory, stash, skills, supports, passives, currencies |
| `StatusService` | Combatant | fixed 10 Hz tick for regen/ailments |
| `SaveManager` | DB, GameState, QuestManager, EventBus | JSON save (schema v3, SAVE_SYSTEM.md), `user://saves`; autosave on `level_up`/`boss_defeated`, emits `game_saved` |
| `QuestManager` | DB, GameState, EventBus, Sfx, Inventory | quest state and objectives |
| `SceneRouter` | GameState, SaveManager, EventBus | area transitions, area level |
| `Sfx` | – | synthesized sound effects, pooled players, voice limits |
| `Feedback` | CombatEvents, DB, Sfx, Vfx | audiovisual cues for gameplay events (Day 16) |
| `Music` | CombatEvents, EventBus | ambience and music states (Day 16) |
| `Settings` | Vfx, AudioServer buses (Sfx/Music create them) | applies options (Day 17) |
| `Tooltips` | UIKit | shared tooltip panel (Day 17) |
| `TooltipText` | GameState, DB, DamageService, AttributeRules, Stats | tooltip BBCode; reads only (Day 17) |
| `GameUI` | HUD, panels, Settings, Tooltips, UILayout, GamepadCursor | panel routing, layout, gamepad UI (Day 17) |

Note: `GameState ↔ QuestManager` reference each other at runtime (not at load time). This is safe
because neither touches the other in `_init`; keep it that way (documented as a constraint).

## 3. Script dependency map (who uses whom)

```
abilities/ability_runner   → EventBus GameState SkillDefinition SkillExecutor Combatant
abilities/skill_executor   → Sfx SkillDefinition Combatant DamageService Projectile Vfx
ai/enemy                   → EventBus GameState Sfx EnemyDefinition Combatant DamageService HitData
                             Projectile Stats Telegraph Vfx LootGenerator CharacterVisual
ai/boss_hollow_king        → Enemy EventBus Sfx Combatant Telegraph Vfx
combat/combatant           → EventBus StatusService DamageService HitData Stats
combat/damage_service      → SkillDefinition EnemyDefinition Combatant HitData Stats
combat/projectile          → Vfx            combat/telegraph → Vfx
core/game_state            → EventBus DB QuestManager SkillDefinition SupportDefinition Stats Inventory
                             ItemInstance ClassDefinition
core/scene_router          → EventBus GameState SaveManager
inventory/inventory        → ItemInstance   inventory/trade → Inventory ItemInstance
items/item_instance        → DB AffixDefinition ItemBase
items/loot_generator       → DB AffixDefinition ItemBase ItemInstance
player/player              → EventBus GameState Sfx AbilityRunner SkillDefinition Combatant HitData Vfx
                             CharacterVisual IsoCameraRig
quests/quest_manager       → EventBus DB GameState Sfx Inventory ItemInstance QuestDefinition
save/save_manager          → DB GameState QuestManager
world/area_base            → EventBus DB GameState SceneRouter BossHollowKing Enemy Vfx ItemInstance
                             IsoCameraRig Player WorldItem Interactable DamageNumbers
world/interactable         → EventBus GameState SaveManager QuestManager SceneRouter Sfx Vfx LootGenerator
world/world_item           → EventBus GameState Sfx Vfx Inventory ItemInstance
ui/*                       → EventBus DB GameState (+ UIKit, Inventory, QuestManager, SaveManager, SceneRouter)
leaf scripts (no deps)     : stats, vfx, sfx, character_visual, iso_camera_rig, orb, all *Definition resources
```

Coupling hot spots: `enemy.gd` (13 deps), `area_base.gd` (13), `player.gd` (10), `game_ui.gd` (10).
`Combatant ↔ DamageService` is a deliberate two-way link (combatant forwards `take_hit` to the pipeline).

## 4. Event contracts (`EventBus`)

| Signal | Emitted by | Consumed by |
|---|---|---|
| `player_spawned(player)` | AreaBase | HUD, camera, GameUI |
| `player_died` | Player | GameUI (death screen) |
| `enemy_killed(id, pos, xp, is_boss)` | Enemy | GameState (xp), QuestManager, Sfx |
| `damage_number(pos, amount, crit, type, to_player)` | Combatant | DamageNumbers |
| `hit_feedback(pos, type)` | DamageService/Combatant | Vfx, camera shake |
| `item_picked(item)` | WorldItem | HUD message, QuestManager |
| `inventory_changed`, `equipment_changed` | Inventory/GameState | InventoryPanel, CharacterPanel |
| `player_stats_changed` | GameState | HUD, CharacterPanel |
| `xp_changed`, `level_up` | GameState | HUD |
| `boss_engaged`, `boss_phase_changed`, `boss_defeated` | BossHollowKing | HUD boss bar, QuestManager |
| `quest_updated(id)` | QuestManager | HUD tracker, quest log |
| `message(text, color)` | many | HUD message feed |
| `area_entered(id)` | AreaBase | QuestManager, HUD |
| `interact_prompt(text)` | Interactable/WorldItem | HUD |
| `skills_changed` | GameState | HUD skill bar, SkillsPanel |
| `ui_panel_toggled(panel, open)` | GameUI | Player (input blocking) |

Master Plan §50 combat events (`OnSkillActivated`, `OnHit`, `OnCriticalHit`, `OnStatusApplied`,
`OnStatusExpired`, `OnEnemyKilled`, `OnAreaEntered/Exited`, `OnElementalReaction`,
`OnResourceConsumed`) do not exist yet as a gameplay event layer. They will be added as a separate,
recursion-guarded `CombatEvents` dispatcher (Day 6/7) and mirrored to `EventBus` only where UI needs them.

## 5. Data dependencies

`data/classes/*.tres` → start skills (`data/skills`), start items (`data/items`), passive start node.
`data/items/*.tres` → affix groups (`data/affixes`). `data/enemies/*.tres` → skill-like attacks are
inline fields. `data/quests/*.tres` → enemy ids, area ids, item ids. All ids are validated by
`tests/run_tests.gd` (compile + load) and by the smoke test at runtime; a dedicated id-reference
validator is planned for Day 2.

## 6. Build and test entry points

| Command | Purpose |
|---|---|
| `tools/setup_tools.sh` | download Godot, create Blender venv |
| `tools/build_assets.sh` | regenerate all procedural GLBs |
| `.tools/bvenv/bin/python tools/gen_data.py` | regenerate `.tres` data |
| `tools/run_tests.sh` | compile check + unit tests (headless) |
| `.tools/godot --headless --path . res://tests/smoke.tscn` | runtime smoke test |
| `INPUT_TEST=1` / `BALANCE=1` / `PERF=1` / `LOOP=1` + same command | input, balance, performance, full-loop drivers |
