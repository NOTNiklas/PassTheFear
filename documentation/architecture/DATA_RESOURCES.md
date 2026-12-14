# DATA RESOURCES

Catalogue of all gameplay definition resources. Existing classes keep the `*Definition` name
(ADR-0001); new ones use `*Data`. Field tables for existing resources are generated from the
scripts (`@export` lines) on Day 2; keep them in sync when fields change.

Definitions are immutable at runtime. Mutable state lives in: `Combatant` (life, mana; statuses in its `StatusController`),
`ItemInstance` (rolled affixes, quantity), `GameState` (character run), `QuestManager` (progress).

## Existing resources

### SkillDefinition (≙ SkillData)
Script `scripts/abilities/skill_definition.gd` · data `data/skills/` (29 files)

| Field | Type | Default |
|---|---|---|
| `skill_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `tags` | PackedStringArray | `[]` |
| `behavior` | String | `"melee_arc"` |
| `damage_type` | String | `"physical"` |
| `base_damage_min` | float | `0.0` |
| `base_damage_max` | float | `0.0` |
| `weapon_damage_mult` | float | `0.0` |
| `mana_cost` | float | `0.0` |
| `cooldown` | float | `0.0` |
| `cast_time` | float | `0.5` |
| `skill_range` | float | `2.5` |
| `area_radius` | float | `0.0` |
| `arc_degrees` | float | `120.0` |
| `projectile_count` | int | `1` |
| `projectile_speed` | float | `18.0` |
| `pierce` | int | `0` |
| `chain_count` | int | `0` |
| `status_effect` | String | `""` |
| `status_chance` | float | `0.0` |
| `duration` | float | `0.0` |
| `base_crit` | float | `5.0` |
| `animation` | String | `"Attack"` |
| `vfx_color` | Color | `Color(1, 1, 1)` |
| `unlock_level` | int | `1` |
| `icon_glyph` | String | `"?"` |
| `icon` (VS-05) | Texture2D, optional override; empty = `res://assets/ui/icons/skills/<id>.png` via `IconLibrary`, glyph if neither exists | `null` |
| `summon_enemy_id` | String | `""` |
| `buff_stats` | Dictionary | `{}` |
| `class_resource_spend` | float | `0.0` |
| `spend_bonus` | Dictionary | `{}` |

### SupportDefinition (≙ SkillModifierData)
Script `scripts/abilities/support_definition.gd` · data `data/supports/` (17 files) · families and rules in
`documentation/gameplay/SKILL_MODIFIERS.md`

| Field | Type | Default |
|---|---|---|
| `support_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `family` | String (`amplify`/`morph`/`element`/`trigger`/`echo`/`sacrifice`) | `"amplify"` |
| `required_tags` | PackedStringArray | `[]` |
| `excluded_tags` | PackedStringArray | `[]` |
| `allowed_behaviors` | PackedStringArray | `[]` |
| `modifiers` | Dictionary | `{}` |
| `order` | int | `0` |
| `icon` (VS-05) | Texture2D, optional override; empty = `res://assets/ui/icons/supports/<id>.png` via `IconLibrary`, glyph if neither exists | `null` |
| `behavior_override` | String (morph) | `""` |
| `morph_radius` | float (morph → nova) | `0.0` |
| `morph_speed` | float (morph → projectile) | `0.0` |
| `morph_range` | float (morph → projectile) | `0.0` |
| `damage_type_override` | String (element) | `""` |
| `convert_fraction` | float (element) | `0.0` |
| `adds_status` | String (element) | `""` |
| `adds_status_chance` | float (element) | `0.0` |
| `trigger_event` | String (trigger) | `""` |
| `trigger_cooldown` | float (trigger) | `1.0` |
| `echo_count` | int (echo) | `0` |
| `echo_delay` | float (echo) | `0.3` |
| `echo_mult` | float (echo) | `1.0` |
| `sacrifice_life_pct` | float (sacrifice) | `0.0` |

### ClassDefinition (≙ CharacterClassData)
Script `scripts/progression/class_definition.gd` · data `data/classes/` (7 files)

| Field | Type | Default |
|---|---|---|
| `class_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `role` | String | `""` |
| `model_path` | String | `""` |
| `color` | Color | `Color(1, 1, 1)` |
| `base_strength` | int | `10` |
| `base_dexterity` | int | `10` |
| `base_intelligence` | int | `10` |
| `base_vitality` | int | `10` |
| `base_willpower` | int | `10` |
| `base_life` | float | `60.0` |
| `base_mana` | float | `40.0` |
| `life_per_level` | float | `8.0` |
| `mana_per_level` | float | `4.0` |
| `base_armor` | float | `0.0` |
| `base_evasion` | float | `0.0` |
| `starting_skills` | PackedStringArray | `[]` |
| `starting_items` | PackedStringArray | `[]` |
| `passive_start` | String | `""` |
| `class_mechanic` | String (`""`/`combat_focus`) | `""` |
| `roster` | String (`core`/`legacy`) | `"legacy"` |
| `move_speed` | float | `5.0` |

### EnemyDefinition (≙ EnemyData)
Script `scripts/ai/enemy_definition.gd` · data `data/enemies/` (6 files)

| Field | Type | Default |
|---|---|---|
| `enemy_id` | String | `""` |
| `display_name` | String | `""` |
| `model_path` | String | `""` |
| `model_scale` | float | `1.0` |
| `archetype` | String | `"melee"` |
| `base_life` | float | `40.0` |
| `life_per_level` | float | `12.0` |
| `base_damage` | float | `6.0` |
| `damage_per_level` | float | `1.6` |
| `damage_type` | String | `"physical"` |
| `move_speed` | float | `3.5` |
| `attack_range` | float | `1.8` |
| `aggro_range` | float | `14.0` |
| `attack_windup` | float | `0.55` |
| `attack_recover` | float | `0.6` |
| `attack_cooldown` | float | `1.2` |
| `attack_shape` | String | `"cone"` |
| `attack_radius` | float | `2.2` |
| `projectile_speed` | float | `12.0` |
| `projectile_color` | Color | `Color(1, 0.4, 0.1)` |
| `xp` | float | `10.0` |
| `armor` | float | `20.0` |
| `resistances` | Dictionary | `{}` |
| `status_effect` | String | `""` |
| `status_chance` | float | `0.0` |
| `body_radius` | float | `0.45` |
| `stagger_threshold` | float | `0.15` |
| `loot_chance` | float | `0.35` |

### ItemBase (≙ ItemData)
Script `scripts/items/item_base.gd` · data `data/items/` (47 files)

| Field | Type | Default |
|---|---|---|
| `base_id` | String | `""` |
| `display_name` | String | `""` |
| `item_class` | String | `""` |
| `slot` | String | `""` |
| `footprint` | Vector2i | `Vector2i(1, 1)` |
| `required_level` | int | `1` |
| `drop_level` | int | `1` |
| `tags` | PackedStringArray | `[]` |
| `phys_min` | float | `0.0` |
| `phys_max` | float | `0.0` |
| `attack_speed` | float | `1.0` |
| `crit_chance` | float | `5.0` |
| `weapon_range` | float | `2.4` |
| `base_stats` | Dictionary | `{}` |
| `stack_size` | int | `1` |
| `icon_color` | Color | `Color(0.7, 0.7, 0.7)` |
| `icon_glyph` | String | `"?"` |
| `icon` (VS-05) | Texture2D, optional override; empty = `res://assets/ui/icons/items/<id>.png` via `IconLibrary`, glyph if neither exists | `null` |
| `flavor` | String | `""` |
| `legendary_effects` (Day 13) | PackedStringArray (ids in `LegendaryEffects.EFFECTS`) | `[]` |

Day 13: `slot` may be `artifact` (11th slot, `item_class` `artifact`, tag `artifact`). Bases tagged
`unique` are Legendary (Mythic when rolled as such). Rarity enum and rules: `documentation/gameplay/ITEMS_AND_LOOT.md`.

### AffixDefinition (≙ AffixData)
Script `scripts/items/affix_definition.gd` · data `data/affixes/` (33 files)

| Field | Type | Default |
|---|---|---|
| `affix_id` | String | `""` |
| `kind` | String | `"prefix"` |
| `stat` | String | `""` |
| `text` | String | `"+{v}"` |
| `tiers` | Array | `[]` |
| `allowed_tags` | PackedStringArray | `[]` |
| `group` | String | `""` |
| `is_float` | bool | `false` |
| `min_rarity` (Day 13) | int (1 Magic … 3 Epic) | `1` |

### PassiveTreeData (nodes ≙ PassiveNodeData)
Script `scripts/progression/passive_tree_data.gd` · data `data/passive_tree/` (1 files)

| Field | Type | Default |
|---|---|---|
| `nodes` | Array | `[]` |

Node dictionary keys: `id, name, type (start/small/notable/keystone), pos, stats, more_stats (keystones),
links, class_id (start), desc`. Typed access: `PassiveTreeData.node(id)` → `PassiveNodeData`
(`scripts/progression/passive_node_data.gd`; kind `attribute` = small node granting only attributes).

### QuestDefinition (≙ QuestData)
Script `scripts/quests/quest_definition.gd` · data `data/quests/` (2 files)

| Field | Type | Default |
|---|---|---|
| `quest_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `prerequisites` | PackedStringArray | `[]` |
| `giver` | String (npc id) | `""` = starts by itself (VS-01s) |
| `turn_in` | String (npc id) | `""` = completes by itself (VS-01s) |
| `objectives` | Array | `[]` |
| `reward_xp` | float | `0.0` |
| `reward_items` | PackedStringArray | `[]` |
| `reward_passive_points` | int | `0` |

Objective `{id, text, type, target, count}`. Types:
- `kill` (enemy id or `any`), `kill_boss`, `reach` (reach-trigger id), `collect`;
- VS-01s: `talk` (npc id), `interact` (world flag a switch sets), `event` (world flag an event sets), `item` (quest item id held).

### NpcDefinition (new, VS-01s)
Script `scripts/quests/npc_definition.gd` · data `data/npcs/` (4 files: captain_marr, hesk, tamsin, caddoc)

| Field | Type | Meaning |
|---|---|---|
| `npc_id`, `display_name`, `title` | String | id, name plate, line under the name |
| `greeting` | String | first page of the dialogue |
| `look_class` | String | class id whose character model the NPC wears until VS-03 brings NPC models |
| `plate_color` | Color | name plate and dialogue title colour |
| `quest_lines` | Dictionary | `{quest_id: {offer, accepted, active, turn_in, done}}`; missing lines fall back to the quest text |

### QuestItemDefinition (new, VS-01s)
Script `scripts/quests/quest_item_definition.gd` · data `data/quest_items/` (1 file: keep_sigil)

| Field | Type | Meaning |
|---|---|---|
| `item_id`, `display_name`, `description` | String | shown in the quest log's quest bag |
| `color` | Color | glow and light where it lies, quest-log colour |
| `model` | String | ENV model shown in the world (default `Sigil`) |

PassiveTreeData node dictionary: `id, name, type (small|notable|keystone|start), pos: Vector2,
stats: {stat: value}, links: [id], desc, class_id (start nodes)`. Typed `PassiveNodeData` follows on Day 9.

### StatusEffectData (new, Day 6)
Script `scripts/status/status_effect_data.gd` · data `data/status_effects/` (12 files, generated by
`tools/gen_data.py`) · rules in `documentation/gameplay/STATUS_EFFECTS.md`

| Field | Type | Default |
|---|---|---|
| `status_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `tags` | PackedStringArray | `[]` |
| `stack_rule` | String (`strongest`/`independent`/`stacks`) | `"strongest"` |
| `max_stacks` | int | `1` |
| `default_duration` | float | `2.0` |
| `default_magnitude` | float | `0.0` |
| `magnitude_kind` | String (`none`/`dps`/`slow`/`damage_taken`) | `"none"` |
| `dot_type` | String (damage type or `""`) | `""` |
| `damage_taken_types` | PackedStringArray | `[]` |
| `disables_actions` | bool | `false` |
| `boss_duration_mult` | float | `1.0` |
| `is_debuff` | bool | `true` |
| `color` | Color | `Color(1, 1, 1)` |
| `icon_glyph` | String | `"?"` |
| `icon` (VS-05) | Texture2D, optional override; empty = `res://assets/ui/icons/statuses/<id>.png` via `IconLibrary`, glyph if neither exists | `null` |

### ReactionData (new, Day 7)
Script `scripts/reactions/reaction_data.gd` · data `data/reactions/` (5 files, generated) · rules in
`documentation/gameplay/REACTIONS.md`

| Field | Type | Default |
|---|---|---|
| `reaction_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `trigger` | String (`hit`/`status_applied`) | `"hit"` |
| `trigger_statuses` | PackedStringArray | `[]` |
| `trigger_damage_types` | PackedStringArray | `[]` |
| `required_statuses` | PackedStringArray | `[]` |
| `priority` | int | `0` |
| `consumes` | PackedStringArray | `[]` |
| `effect` | String (`burst`/`zone`) | `"burst"` |
| `damage_type` | String | `"physical"` |
| `damage_mult` | float | `0.0` |
| `flat_damage` | float | `0.0` |
| `radius` | float | `0.0` |
| `apply_status` | String | `""` |
| `apply_magnitude_mult` | float | `0.0` |
| `apply_duration` | float | `-1.0` |
| `zone_duration` | float | `0.0` |
| `zone_tick` | float | `0.5` |
| `cooldown` | float | `1.0` |
| `max_chain_depth` | int | `3` |
| `color` | Color | `Color(1, 1, 1)` |

### BossData / BossPhaseData / EliteModifierData (new, Day 12)
Scripts `scripts/ai/{boss_data,boss_phase_data,elite_modifier_data}.gd` · data `data/bosses/` (1),
`data/boss_phases/` (3), `data/elite_modifiers/` (5), all generated by `tools/gen_data.py` · rules in
`documentation/gameplay/BOSSES_AND_ELITES.md`. The `BossData` id equals the boss's `EnemyDefinition.enemy_id`.

| BossData field | Type | Default |
|---|---|---|
| `boss_id` | String | `""` |
| `engage_range` | float | `15.0` |
| `immune_statuses` | PackedStringArray | `[]` |
| `loot_rolls` | int | `6` |
| `loot_rarity_bonus` | float | `300.0` |
| `guaranteed_items` | PackedStringArray | `[]` |
| `defeat_message` | String | `""` |

| BossPhaseData field | Type | Default |
|---|---|---|
| `phase_id` | String | `""` |
| `boss_id` | String | `""` |
| `phase_index` | int | `1` |
| `life_threshold` | float | `1.0` |
| `patterns` | PackedStringArray (`cleave`/`slam`/`rifts`) | `["cleave", "slam"]` |
| `ranged_pattern` | String | `"rifts"` |
| `speed_mult` | float | `1.0` |
| `gap_close_chance` | float | `0.0` |
| `gap_close_range` | float | `16.0` |
| `rift_count` | int | `3` |
| `cracks_on_slam` | bool | `false` |
| `followup_slam` | bool | `false` |
| `summon_enemy_id` | String | `""` |
| `summon_count` | int | `0` |
| `summon_radius` | float | `4.0` |
| `message` | String | `""` |

| EliteModifierData field | Type | Default |
|---|---|---|
| `modifier_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `stats` | Dictionary {stat: value} | `{}` |
| `windup_mult` | float | `1.0` |
| `hit_status` | String | `""` |
| `hit_status_chance` | float | `0.0` |
| `death_explosion_radius` | float | `0.0` |
| `death_explosion_delay` | float | `0.8` |
| `death_explosion_mult` | float | `1.0` |
| `death_explosion_type` | String | `"fire"` |
| `color` | Color | `Color(1, 1, 1)` |

### CraftingRecipeData (new, Day 14)
Script `scripts/crafting/crafting_recipe_data.gd` · data `data/crafting/` (9 smithy recipes, generated by
`tools/gen_data.py`) · rules in `documentation/gameplay/CRAFTING.md`

| Field | Type | Default |
|---|---|---|
| `recipe_id` | String | `""` |
| `display_name` | String | `""` |
| `description` | String | `""` |
| `workshop` | String (`smithy`/`rune_master`/`soul_binder`/`alchemist`/`artifact_researcher`) | `"smithy"` |
| `inputs` | Dictionary {material id: qty} | `{}` |
| `operation` | String (`CraftingRecipeData.OPERATIONS`) | `"add_affix"` |
| `valid_tags` | PackedStringArray | `[]` |
| `min_rarity` / `max_rarity` | int | `0` / `3` |
| `min_item_level` | int | `1` |
| `level_step` | int | `3` |
| `sort_order` | int | `0` |

### Asset registry (new, Day 15)
`assets/asset_registry.json` – JSON, not a Resource, because it is written by the asset pipeline
(Blender/Meshy tooling) as well as read by the game. Loaded once by `AssetRegistry` (static cache,
`reload()` for tests).

| Field | Type | Meaning |
|---|---|---|
| `id`, `name` | String | unique id (`chr_warden_hq`), display name |
| `kind` | String | `character` / `enemy` / `boss` / `weapon` / `environment` (AssetCheck standard) |
| `region`, `quality_tier` | String | where it is used; `draft` → `production_candidate` → `final` |
| `status` | String | only `approved` entries are used |
| `source` | String | `meshy` (procedural assets are not registered) |
| `path` | String | `res://` GLB |
| `targets` | Array[String] | gameplay keys replaced: `class:<id>`, `enemy:<id>` |
| `fallback` | String | procedural GLB used when the entry is unusable |
| `textures`, `poly_budget`, `lod`, `rigging`, `animation`, `import_status` | String/int | §46 metadata |
| `pipeline`, `prompt`, `clips` | String/Dict | how it was made, clip → library action |
| `meshy_task_ids`, `credits_spent` | Dict/int | traceability and budget (ADR-0003) |
| `validated` | Dict | AssetCheck numbers at registration |
| `attachments` | Array[Dict] | `path`, `bone`, `position`, `rotation_degrees`, `scale` (BoneAttachment3D) |

### FeedbackCue (new, Day 16)
`scripts/fx/feedback_cue.gd`, data in `data/feedback/*.tres` (generated by `tools/gen_data.py`, 24 cues).

| Field | Type | Meaning |
|---|---|---|
| `cue_id` | String | `impact_<damage type>`, `hit_taken`, `crit`, `status_<status id>` / `status_generic`, `kill`, `kill_elite`, `boss_defeated`, `reaction`, `dodge`, `level_up`, `loot_<rarity>`, `loot_material` |
| `vfx` | String | `none`, `flash`, `ring`, `sparks`, `burst`, `pillar`, `streak`, `shockwave` |
| `color`, `use_source_color` | Color, bool | colour, or the status colour passed by Feedback |
| `size`, `lifetime`, `amount`, `height` | float/int | shape radius/length, seconds, particles (scaled by quality), offset above the position |
| `sound`, `volume_db`, `pitch_variance` | String, float | an `Sfx` sound id and its mix |
| `max_voices`, `cooldown` | int, float | voice limit for the sound, minimum seconds between plays |
| `min_quality` | int | lowest quality tier showing the VFX (sound always plays) |
| `shake` | float | camera shake when within 14 m of the player |

### Player settings (new, Day 17)
`user://settings.cfg` (ConfigFile, section `settings`), owned by the `Settings` autoload; never part of
the save game. Keys, defaults and ranges: `ui_scale` 1.0 (0.8–1.25), `fx_quality` 2 (0–2),
`vol_master` 1.0, `vol_music` 0.7, `vol_sfx` 1.0, `vol_ambience` 0.8 (0–1, linear), `screen_shake`
1.0 (0–1). Unknown keys are ignored, values are clamped on load (UI_AND_MENUS.md §4).

### Save file (schema v3, Day 18)
`user://saves/slot_<n>.json` (+ `.bak` = previous save), owned by `SaveManager`; full description,
recovery and migration chain in `documentation/gameplay/SAVE_SYSTEM.md`.

| Key | Type | Content |
|---|---|---|
| `schema_version`, `saved_at` | int, String | 3; local time |
| `character.class_id`, `name`, `level`, `xp`, `passive_points`, `playtime` | String/int/float | validated against `DB` and the XP table on load |
| `character.allocated` | Array[String] | passive node ids (unknown → refunded) |
| `character.skill_bar`, `supports` | Array[String], Array[Array[String]] | 5 slots; unknown skills → class default, unknown supports dropped |
| `character.inventory`, `stash` | `{grid: [{item, x, y}], equipment: {slot: item}}` | item = `{uid, base, ilvl, rarity, affixes, name, qty}` |
| `character.unlocked_areas`, `area`, `spawn` | Array[String], String, String | `spawn` new in v3 |
| `character.world` | `{bosses_defeated: {id: n}, areas_visited: [], counters: {kills, deaths}, flags: {id: true}, waypoints: [area id], quest_items: [id]}` | new in v3; flags, waypoints, quest_items added in VS-01s (no schema change) |
| `quests.<id>` | `{status, progress: {key: n}}` | status locked/available/active/ready/done; unknown quests/states dropped |

## Planned resources (schemas fixed when their day starts)

| Resource | Day | Folder | Core fields |
|---|---|---|---|
| `RegionData` / `DungeonData` | VS | `data/regions/`, `data/dungeons/` | `region_id, areas, level_range, enemy_pool, boss_id, music` |
| `AssetRecord` (JSON row) | 15 | `assets/asset_registry.json` | §46 metadata + `credits_spent`, `meshy_task_ids` |
