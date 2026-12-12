# TECHNICAL ARCHITECTURE – ASHEN COVENANT

Status: Day 1 baseline (2026-12-10). Living document: update it whenever an ADR is accepted.

## 1. Principles (from Master Plan Part XIV, applied to this codebase)

1. **Data-driven.** Gameplay definitions are Godot `Resource`s (`.tres`); mutable runtime state lives in
   separate objects (`Combatant`, `ItemInstance`, `GameState`, …). Definitions are never mutated at runtime.
2. **Small composable components.** Actors are a `CharacterBody3D` plus child components
   (`Combatant`, `AbilityRunner`, `CharacterVisual`). New behaviour goes into new components or services,
   not into the actor script.
3. **Central pipelines, no duplication.** One damage pipeline (`DamageService`), one status tick
   (`StatusService`), one skill executor (`SkillExecutor`), one loot roller (`LootGenerator`).
4. **Events for cross-system communication.** Systems publish on the `EventBus` autoload; UI only listens.
   Gameplay-internal combat events get a dedicated, recursion-safe `CombatEvents` dispatcher (Day 6/7).
5. **Deterministic where testable.** Loot and damage rolls accept an injected `RandomNumberGenerator`.
6. **Everything headless-testable.** Every system must be exercisable from `tests/` without rendering.
7. **Existing structure has priority** (§52). The proposed `systems/` layout is mapped, not moved (§3).

## 2. Runtime layers

```
┌───────────────────────────── Presentation ─────────────────────────────┐
│ UI (scripts/ui: GameUI, HUD, panels)   VFX (Vfx, Telegraph)   SFX (Sfx)│
│ CharacterVisual (GLB + AnimationPlayer)   IsoCameraRig   DamageNumbers │
└──────────────▲──────────────────────────────────▲──────────────────────┘
               │ EventBus signals                 │ direct calls (spawn VFX)
┌──────────────┴───────────── Gameplay ───────────┴──────────────────────┐
│ Player / Enemy / BossX (actors)  ─ components: Combatant, AbilityRunner │
│ SkillExecutor ─ Projectile ─ DamageService ─ HitData ─ StatusService    │
│ StatusEffectData/StatusController · CombatEvents · ReactionManager      │
│ LootGenerator · Inventory · Trade · [new] Crafting                      │
│ AreaBase (Hub/Forest/Throne) · Interactable · WorldItem                 │
└──────────────▲─────────────────────────────────────────────────────────┘
               │ reads definitions / writes run state
┌──────────────┴───────────── Data & State ──────────────────────────────┐
│ DB (loads data/**/*.tres)   GameState (character, stats, inventory,    │
│ stash, skills, passives, quests)   SaveManager (JSON, versioned)       │
│ QuestManager   SceneRouter                                             │
└────────────────────────────────────────────────────────────────────────┘
```

Autoload order (`project.godot`) is significant: `EventBus → CombatEvents → DB → GameState → StatusService →
ReactionManager → LegendaryEffects → SaveManager → QuestManager → SceneRouter → Sfx → Feedback → Music → Settings → Tooltips`. `GameState` uses `DB` in `_ready`; nothing earlier
may depend on later autoloads.

## 3. Mapping: Master Plan core systems → code

| Master Plan system | Owner in code (existing → planned) | Files |
|---|---|---|
| Player Controller | `Player` + `PlayerInput` + `PlayerMotor` + `AnimStateMachine` (Day 3), `IsoCameraRig`, `CharacterVisual` | `scripts/player/` |
| Character Attributes | `Stats` + `GameState.rebuild_stats()` → `AttributeSet` with Str/Dex/Int/Vit/Will (Day 9) | `scripts/combat/stats.gd`, `scripts/core/game_state.gd` |
| Combat Manager | `DamageService` (static) + `Combatant` + `HitData`; `Hurtbox`/`HitQuery`/`Hitbox` (Day 4); action phases in `AbilityRunner` | `scripts/combat/` |
| Skill Manager | `AbilityRunner` (per actor) + `SkillExecutor` (behaviours) + `SkillDefinition` | `scripts/abilities/` |
| Effect Manager / VFX Manager | `Vfx` static helpers, `Telegraph` → `VfxPool` + quality tiers (Day 16) | `scripts/combat/vfx.gd` |
| Status Manager | `StatusService` (10 Hz tick) + `StatusEffectData` + `StatusController` per combatant (Day 6, done) | `scripts/combat/status_service.gd`, `scripts/status/` |
| Reaction Manager | **new** `ReactionManager` + `ReactionData` (Day 7) | `scripts/reactions/` |
| Passive Tree Manager | `PassiveTreeData` + `GameState.allocate/refund` → `PassiveNodeData` resources (Day 9) | `scripts/progression/` |
| Inventory Manager | `Inventory` (grid + equipment, atomic) | `scripts/inventory/` |
| Loot Manager / Itemization | `LootGenerator`, `ItemInstance`, `ItemBase`, `AffixDefinition` | `scripts/items/` |
| Crafting Manager | currency logic in `LootGenerator.apply_currency`, `Trade` → `CraftingService` + `CraftingRecipeData` (Day 14) | `scripts/crafting/` |
| Enemy AI Manager | `Enemy` (state machine) → behaviour components per archetype + `AIBudget` (Day 11) | `scripts/ai/` |
| Boss Encounter Manager | generic `Boss` controller + `BossData`/`BossPhaseData` (Day 12; second boss data-only on Day 19), arena seal in `AreaBase` | `scripts/ai/`, `scripts/world/area_base.gd` |
| Quest Manager | `QuestManager` autoload | `scripts/quests/` |
| World Manager | `SceneRouter` + `AreaBase` (areas: hub, forest, throne, crucible) → `RegionData`/`DungeonData` (Vertical Slice) | `scripts/core/`, `scripts/world/` |
| Save Manager | `SaveManager` autoload (schema v3, migration chain, `.bak` fallback, validated load – SAVE_SYSTEM.md) | `scripts/save/` |
| UI Manager | `GameUI` (CanvasLayer, owns panels, gamepad cursor, relayout) + `Tooltips` layer + `UILayout` + `Settings`/`SettingsPanel` (Day 17) | `scripts/ui/`, `scripts/core/settings.gd` |
| Audio Manager | `Sfx` autoload (procedural, pooled, voice limits) + `Music` (ambience, explore/combat/boss music) on the SFX/Music/Ambience buses; one ambience bed per Ashmark area (camp embers, fields ash wind and crows, mines rumble, magma, drips and picks, ramparts gusts and banners, keep drone, braziers and toll) | `scripts/core/sfx.gd`, `scripts/fx/music_director.gd` |
| VFX Manager | `Vfx` static helpers with node pool, live/particle caps and quality tiers + `Feedback` cue layer (`data/feedback`) | `scripts/combat/vfx.gd`, `scripts/fx/feedback.gd` |

Directory mapping for §52's proposal: `scripts/abilities` ≙ `systems/skill_engine`, `scripts/combat`
≙ `systems/combat`, `scripts/items`+`inventory` ≙ `systems/itemization`; new systems get their own
folder under `scripts/` (`status/`, `reactions/`, `crafting/`; `Log` lives in `scripts/core/log.gd`). `data/<kind>/` stays as is;
new kinds: `data/status_effects/`, `data/reactions/`, `data/modifiers/`, `data/bosses/`, `data/regions/`.

## 4. Data resources

| Master Plan name | Class today | Day | Notes |
|---|---|---|---|
| SkillData | `SkillDefinition` | 5 | add `level`, `scaling_attributes`, `modifier_slots`, `cast_time` vs `use_time`, `area`, `projectile` sub-resource |
| SkillModifierData | `SupportDefinition` | 8 | add `family` (morph/element/trigger/echo/sacrifice), `requires_tags`, `excludes_tags`, behaviour overrides |
| PassiveNodeData | dictionary inside `PassiveTreeData` | 9 | keep the tree resource, give nodes a typed schema |
| CharacterClassData | `ClassDefinition` | 10 | add class mechanic id, Vitality/Will, masteries |
| StatusEffectData | – | 6 | id, tags, max stacks, stack rule, duration, tick, stat mods, dot type, visuals |
| ReactionData | – | 7 | id, required states, trigger, priority, effect, cooldown, chain limit |
| ItemData / AffixData | `ItemBase` / `AffixDefinition` | 13 | rarities 6, artifact slot, legendary effect hooks |
| EnemyData | `EnemyDefinition` | 11 | archetype, behaviour id, status interactions |
| BossPhaseData | – (hard-coded) | 12 | thresholds, attack patterns, summons |
| QuestData | `QuestDefinition` | VS | |
| DungeonData / RegionData | – | VS | |

Class names keep the existing `*Definition` naming for existing resources (renaming would churn 132
`.tres` files). The Master Plan names are used as **aliases in documentation**; new resources use the
`*Data` suffix as specified. Decision recorded in ADR-0001.

## 5. Combat event pipeline (target, Days 4–8)

```
Input/AI → AbilityRunner.use(skill)
  → Action phases: STARTUP → ACTIVE (hit window) → RECOVERY   (cancel rules per phase)
  → SkillExecutor behaviour spawns hit volumes / projectiles / ground zones
  → Hitbox overlaps Hurtbox → DamageService.roll_*_hit → HitData
  → CombatEvents.emit(ON_HIT, ctx)            ← phase 1: pre-mitigation hooks (modifiers, passives)
  → DamageService.apply_hit (evade/block/armour/res)
  → StatusController.apply(status from HitData)  → CombatEvents ON_STATUS_APPLIED
  → ReactionManager.evaluate(target, ctx)     ← reads states, priority-sorted, depth-limited
  → CombatEvents ON_ELEMENTAL_REACTION / ON_ENEMY_KILLED
```

Recursion safety: every dispatched event carries a `depth` and a `chain_id`; `CombatEvents` refuses
dispatch above `MAX_DEPTH` (4) and a reaction cannot trigger itself within the same chain. Each reaction
also has a per-target cooldown.

## 6. Scene and actor composition

Actors are built in code for now (`Player.new()`, `Enemy.setup(def)`), which keeps tests simple. From
Day 3 the player gets a `scenes/actors/player.tscn` wrapper so the Godot (web) editor can inspect it;
the code path stays the source of truth until the wrapper is proven.

## 7. Asset pipeline

- **Primary (target):** Meshy MCP → GLB → `assets/<group>/<ID>.glb` + metadata row in
  `assets/asset_registry.json` (§46), checked by `tools/check_assets.py` (planned) for polycount,
  materials, scale and rig.
- **Fallback/placeholder (current):** Blender bpy generators in `blender/` (`tools/build_assets.sh`).
- Godot imports GLBs directly; animations live in the GLB (8 standard clips). `CharacterVisual` maps
  clip names, so a Meshy-rigged model must expose or be retargeted to the same clip set (ADR-0003).

## 8. Error handling and logging (target, Day 2)

- `Log` static helper (`scripts/core/log.gd`) with levels DEBUG/INFO/WARN/ERROR and channels
  (`combat`, `skill`, `status`, `reaction`, `loot`, `save`, `ai`, `asset`). WARN/ERROR go through
  `push_warning`/`push_error` so the test runner can count them; DEBUG is off in release builds.
- Data errors (unknown id) return `null` and log an ERROR – never crash, never silently default.
- Save errors keep the previous file (tmp + rename) and report via `EventBus.message`.

## 9. Performance architecture (budgets defined Day 2, enforced from Day 20)

PC baseline 60 FPS. Initial budgets: ≤ 60 active enemies, ≤ 150 projectiles, ≤ 2 000 draw calls,
physics ≤ 8 ms, process ≤ 6 ms on the reference machine. Mechanisms: object pools for projectiles,
VFX and damage numbers; enemy separation via spatial hash; AI tick budget (staggered updates beyond
30 m); MultiMesh for floor tiles and repeated props; LOD via `visibility_range`.

## 10. Evolution path

Day 2 foundation (logging, ids, test layout, docs) → Days 3–9 refactor the existing systems in place,
each with tests before/after → Days 10–12 first ASHEN COVENANT class and encounters → Days 13–18
itemization, crafting, assets, AV, UI, save → Days 19–20 vertical arena and the technical spike review.
