# PROJECT AUDIT – Day 1

Date: 2026-12-10 · Scope: the complete repository at commit `fcae659` (branch `claude/bold-knuth-ehkjew`)
Audited against: *ASHEN COVENANT – Master GDD / Technical Design / Production Roadmap v1.0*

This audit changes no gameplay code. The only additions made during Day 1 are documentation and a
measurement script (`tests/perf_driver.gd`, selected via `PERF=1` in `tests/smoke_boot.gd`).

---

## 1. Summary

The repository already contains a **working, tested 3D action-RPG prototype** ("DARK ASCENSION", built
in session 1) with a complete small gameplay loop: main menu → class selection → hub → outdoor area →
boss arena, with loot, inventory, passives, supports, quests and save/load.

It is therefore a *brownfield* start for ASHEN COVENANT: most Master-Plan day blocks 3–13 and 17–19 have
a partial implementation that must be **verified, aligned and extended** rather than written from scratch.
The largest gaps against the Master Plan are:

| Gap | Master Plan reference |
|---|---|
| No elemental reaction engine | Part VI §22–23, Day 7 |
| Status effects are hard-coded in `Combatant`/`DamageService`, not data resources | §21, Day 6 |
| Skill modifiers are stat-only "supports"; no Morph/Element/Trigger/Echo/Sacrifice families | §19–20, Day 8 |
| Class roster differs (6 existing vs. 7 specified; only partial overlap) | Part IV, Day 10 |
| Attributes: no Vitality, no Will | §24 |
| No class mechanics (Combat Focus, Shadow Resonance, …) | Part IV |
| No crafting manager / workshops; 3 currency shards only | Part X, Day 14 |
| All 3D assets are procedural Blender placeholders; Meshy pipeline not yet used | §45, Day 15 |
| No logging framework, no ID convention document, flat test folder | Day 2 |
| Performance budgets undefined; draw calls up to ~3000; no pooling/LOD | §51, Day 20 |
| Rarities: 4 of 6 (Epic, Legendary/Mythic missing); no Artifact slot | §32–33 |

---

## 2. Environment and toolchain

| Item | Found | Notes |
|---|---|---|
| Godot | **4.7.1.stable.official** (`.tools/godot`, linux x86_64) | Downloaded by `tools/setup_tools.sh`; not committed (`.tools/` ignored) |
| Renderer | **GL Compatibility** (`project.godot`) | Chosen in session 1 for Godot Web Editor / web export |
| GDScript | 2.0, static typing used throughout | Godot 4.7 treats "type inferred from Variant" as **error** |
| Blender | **5.3.1** as Python module `bpy` in venv `.tools/bvenv` | Headless; generates all current GLBs |
| Python | 3.13 | data generator `tools/gen_data.py` |
| Meshy MCP | **Available** (premium plan, 3 100 credits, unlimited downloads, texture models meshy-7 / meshy-6-lite / meshy-n1, geometry resolutions standard/2k/4k) | Verified with `get_balance` / `get_account` (read-only). Not yet used for any asset. |
| Rendering verification | Xvfb + Mesa llvmpipe (software GL) | Screenshots work; FPS under software GL is not representative |
| Input automation | No xdotool; synthetic events via `Input.parse_input_event` | `tests/input_driver.gd` |
| CPU | 4 cores (container) | |

Meshy price list relevant for planning (credits): text_to_image 9 · geometry meshy-t2/t2.5 5,
meshy-7/7.1 20 · texture (2k) 10 · check_rigging 1 · rig_model 5 · animate_model 3 per action ·
remesh 5. A rigged, textured, 8-clip game character costs roughly **55 credits**; a static prop 15–30.

---

## 3. Repository structure (as found)

```
project.godot            Godot config (name still "Dark Ascension")
assets/                  32 GLBs: characters (6), enemies (4), environment (22); textures/, weapons/ empty
blender/                 procedural asset generators (2 397 lines Python): lib/, characters/, enemies/, environment/
data/                    132 .tres: affixes 33, classes 6, enemies 6, items 47, passive_tree 1, quests 2,
                         skills 29, supports 8; loot_tables/ empty
scenes/                  4 .tscn: ui/main_menu, world/{hub,forest,throne}; actors/, combat/, tests/ empty
scripts/                 52 .gd (≈ 6 400 lines): abilities, ai, combat, core, inventory, items, player,
                         progression, quests, save, ui, world
tests/                   unit tests (4 suites) + drivers (smoke, input, balance, perf)
tools/                   setup_tools.sh, build_assets.sh, run_tests.sh, gen_data.py
docs/PLAN.md             session-1 plan (superseded by documentation/production/MASTER_TASK_LIST.md)
documentation/           NEW (Day 1): architecture, production, conventions, gameplay, asset_pipeline
```

Empty placeholder folders: `assets/textures`, `assets/weapons`, `data/loot_tables`, `scenes/actors`,
`scenes/combat`, `scenes/tests`, `blender/source`.

The Master Plan's suggested tree (§52) differs (`scripts/skills`, `systems/`, `documentation/`, …).
Per §52 the existing working structure has priority; the mapping is documented in
`documentation/architecture/TECHNICAL_ARCHITECTURE.md` §3.

---

## 4. Project configuration (`project.godot`)

- Main scene `res://scenes/ui/main_menu.tscn`; viewport 1600×900, stretch `canvas_items`/`expand`.
- 8 autoloads: `EventBus, DB, GameState, StatusService, SaveManager, QuestManager, SceneRouter, Sfx`.
- Physics layers named: 1 world, 2 player, 3 enemy, 4 projectile, 5 item, 6 interactable, 7 ground; 60 Hz.
- MSAA 3D 2×. Default clear colour dark.
- Input map: movement (WASD, arrows, left stick), dodge, attack, skill_1..4, interact, potion_life/mana,
  inventory, character, passives, skills_menu, quest_log, show_loot, pause, debug_overlay.
  **Gamepad (corrected Day 3):** movement, attack, skills, dodge, interact, flasks and three panels were
  already mapped; right-stick aim was added on Day 3; pause, skills menu and quest log remain unmapped (Day 17).
- `config/name` is still "Dark Ascension" → rename planned (ADR-0002).

---

## 5. Scenes

Only four scene files exist; everything else is **built in code** (actors, UI, areas):

| Scene | Root script | Content |
|---|---|---|
| `scenes/ui/main_menu.tscn` | `main_menu.gd` | title, continue/new, class select with SubViewport 3D preview |
| `scenes/world/hub.tscn` | `hub.gd` (AreaBase) | Ashfall Camp: shrine, portals, tents, braziers |
| `scenes/world/forest.tscn` | `forest.gd` | Cursed Forest: 8 packs (≈37 enemies), 2 chests, shrine trigger, portals |
| `scenes/world/throne.tscn` | `throne.gd` | Hollow Throne: corridor packs, arena, boss |

Assessment: code-built scenes are reproducible and diff-friendly, but are not editable in the Godot editor
(level design in the editor/web editor will need either `.tscn` level files or a data-driven layout).

---

## 6. Script inventory and system status

Status legend: ✅ exists & tested · 🟡 exists, partial vs. Master Plan · ❌ missing

| Master Plan system (§48) | Existing implementation | Status | Gap |
|---|---|---|---|
| Player Controller | `player/player.gd` (372 l), `iso_camera_rig.gd`, `character_visual.gd` | 🟡 | gamepad aim/skills, explicit action phases & cancel rules, animation state machine |
| Character Attributes | `combat/stats.gd` (sources, inc/more), attributes in `GameState.rebuild_stats` | 🟡 | Vitality & Will missing; attribute allocation by player |
| Combat Manager | `combat/damage_service.gd` (static pipeline), `combatant.gd` | 🟡 | hit/hurtbox abstraction is geometric queries; action phases |
| Skill Manager | `abilities/ability_runner.gd`, `skill_executor.gd`, `skill_definition.gd` | 🟡 | skill level, scaling attributes, modifier slots by family |
| Effect Manager | `combat/vfx.gd` (static helpers) | 🟡 | no pooling, no quality tiers |
| Status Manager | `combat/status_service.gd` (10 Hz tick) + ailments in `Combatant`/`DamageService` | 🟡 | not data-driven; no marks; stacking rules implicit |
| Reaction Manager | – | ❌ | entire system (Day 7) |
| Passive Tree Manager | `progression/passive_tree_data.gd`, `GameState.allocate/refund`, `ui/passive_tree_ui.gd` | 🟡 | 7-class layout, mastery nodes, attribute nodes |
| Inventory Manager | `inventory/inventory.gd` (grid 12×5, 10 slots, atomic) | ✅/🟡 | Artifact slot |
| Loot Manager | `items/loot_generator.gd` (seeded) | ✅/🟡 | loot tables per region/enemy; 6 rarities |
| Itemization Manager | `items/item_instance.gd`, `affix_definition.gd`, `item_base.gd` | 🟡 | legendary effects as data, epic/mythic |
| Crafting Manager | currency in `LootGenerator.apply_currency`, `inventory/trade.gd` (new, logic only) | 🟡/❌ | crafting data, materials, workshops UI |
| Enemy AI Manager | `ai/enemy.gd` (494 l, state machine, nav, telegraphs) | 🟡 | support/summoner/tank/assassin archetypes, AI update budget |
| Boss Encounter Manager | `ai/boss_hollow_king.gd` (3 phases) | 🟡 | BossPhaseData, generic boss controller |
| Quest Manager | `quests/quest_manager.gd` + 2 quests | ✅/🟡 | quest types, choices, NPC dialogue |
| World Manager | `core/scene_router.gd`, `world/area_base.gd` | 🟡 | RegionData/DungeonData, world progress |
| Save Manager | `save/save_manager.gd` (JSON, schema v1, tmp+rename, migrate hook) | ✅ | world progress, migration for renamed classes |
| UI Manager | `ui/game_ui.gd` + HUD/panels | 🟡 | UI scaling, gamepad navigation, settings menu |
| Audio Manager | `core/sfx.gd` (synthesized, pooled players) | 🟡 | buses, music, settings |
| VFX Manager | `combat/vfx.gd` | 🟡 | see Effect Manager |

Largest scripts (refactor candidates per "no monoliths" rule): `ai/enemy.gd` 494, `world/area_base.gd` 382,
`player/player.gd` 372, `abilities/skill_executor.gd` 323.

## 7. Data

| Data | Count | Resource class | Master Plan name |
|---|---|---|---|
| Skills | 29 | `SkillDefinition` | SkillData |
| Supports (modifiers) | 8 | `SupportDefinition` | SkillModifierData |
| Classes | 6 | `ClassDefinition` | CharacterClassData |
| Enemies | 6 | `EnemyDefinition` | EnemyData |
| Item bases | 47 | `ItemBase` | ItemData |
| Affixes | 33 | `AffixDefinition` | AffixData |
| Passive tree | 1 (≈110 nodes) | `PassiveTreeData` (nodes as dictionaries) | PassiveNodeData |
| Quests | 2 | `QuestDefinition` | QuestData |
| – | – | – | StatusEffectData, ReactionData, BossPhaseData, DungeonData, RegionData (missing) |

All `.tres` are generated by `tools/gen_data.py` (bootstrap); re-running it only changes edited records.

## 8. Assets

| Group | Files | Triangles | Rig | Clips | Textures | Size |
|---|---|---|---|---|---|---|
| Characters (6 classes) | CHR_*.glb | 15 300 – 21 100 | 22 bones | 8 (Idle, Run, Dodge, Attack, Attack2, Cast, Hit, Death) | 12–18 × 256 px | 2.2–3.1 MB |
| Enemies + boss | ENM_*/BOS_*.glb | 7 600 – 17 100 | 22 bones | 8 | 6–10 × 256 px | 1.3–1.9 MB |
| Environment kit | 22 ENV_*.glb | 32 – 3 800 | – | – | 2–6 × 256 px | 0.2–0.75 MB |

All are procedural (Blender scripts). Quality: readable silhouettes, low texture resolution (256 px),
simple materials → **placeholder quality relative to the Master Plan's AAA-oriented target**. No asset
metadata registry exists (§46). No LODs, no collision meshes in GLBs (colliders are primitive shapes in code).

## 9. Tests

| Test | Type | Result today |
|---|---|---|
| `tools/run_tests.sh` → `tests/run_tests.tscn` | compiles all 61 scripts + 22 unit tests (damage, inventory incl. trade/stash, loot, progression/save) | **22 passed, 0 failed** |
| `tests/smoke.tscn` (default) | runtime smoke: menu, 6 classes fight in forest, UI panels, hub, boss phases, save | **0 failures** |
| `INPUT_TEST=1` | synthetic keyboard/mouse: menu → class → move/dodge/skills/flask/panels/pause/shrine save | **22/22** (last run) |
| `BALANCE=1` | balance probe per class | informational |
| `PERF=1` (new) | performance probe per area | see §10 |

Gaps: no folder split (unit/integration/regression/performance), no reaction/status data tests, no CI.

## 10. Performance baseline (measured Day 1)

Headless (CPU only, no rendering), 4-core container:

| Area | FPS | worst frame | process | physics | nodes | enemies |
|---|---|---|---|---|---|---|
| hub | 145 | 22 ms | 6.5 ms | 6.2 ms | 964 | 0 |
| forest | 144 | 27 ms | 6.9 ms | **14.1 ms** | 1 969 | 37 |
| throne | 145 | 19 ms | 5.9 ms | 7.7 ms | **4 188** | 11 |

Rendered (Xvfb, software GL – *not representative of a GPU*): draw calls hub 692, forest 916,
**throne 3 004**; objects in frame up to 3 794.

Findings: physics time scales badly with enemy count (per-enemy `get_nodes_in_group` separation, O(n²));
the throne's draw-call count comes from hundreds of individually instanced tile/wall/prop meshes
(no MultiMesh/merging); no object pooling for projectiles, VFX or damage numbers.

## 11. Existing vs. missing components (checklist)

Existing and reusable: project config & input map · autoload services · data-resource pattern + generator ·
stat system with sources/increased/more · central damage pipeline (armour, resistances, evasion, crit,
block, ailments, stagger) · status tick service · skill runner with 9 behaviours · supports · telegraph
system · projectiles (pierce/fork/chain) · enemy state machine with navmesh · 3-phase boss · seeded loot
with affix tiers · grid inventory with atomic equip · stash/trade logic · passive tree with connectivity
check · quests · versioned save · HUD and all core panels · main menu with 3D preview · synthesized SFX ·
procedural asset pipeline · 4 test drivers.

Missing: reaction engine · data-driven statuses (incl. marks, water/wet) · modifier families · Vitality/Will ·
class mechanics · 3 new classes (+ renames) · masteries · crafting & workshops · rarities Epic/Legendary/
Mythic · Artifact slot · legendary effect scripting · dungeons (story/random/elite) · regions II–VII ·
NPCs & dialogue · endgame (Fragment Web) · Meshy assets & asset registry · LODs/pooling/perf budgets ·
logging · settings menu · gamepad UI · ADR process.
