# SYSTEM RESPONSIBILITIES

Each global system has one job. "Must not" lists keep the boundaries clear as systems grow.

## Autoloads (load order)
| # | Autoload | Responsible for | Must not |
|---|---|---|---|
| 1 | `EventBus` | declaring global signals UI and systems listen to | hold state or logic |
| 2 | `DB` | loading `data/**` once, id lookup, logging unknown ids, id aliasing (ADR-0002, from Day 10) | mutate definitions; load assets |
| 3 | `GameState` | the active character: class, level/xp, attributes/stats rebuild, inventory, stash, skill bar, supports, passives, currencies, world progress (Day 18); (de)serialising and repairing them on load | touch scene nodes; play sounds; decide combat outcomes |
| 4 | `StatusService` | fixed-rate tick of registered combatants (regen, DoTs, status timers) | contain status rules (they live in `StatusEffectData`; runtime state in `StatusController`) |
| 5 | `SaveManager` | file IO, schema versioning, migration, validation, legacy import, safe writes with `.bak` fallback, autosave points (level up, boss kill) | know gameplay rules beyond `to_dict`/`load_dict` |
| 6 | `QuestManager` | quest state, objective progress from events, rewards | spawn enemies or change scenes |
| 7 | `SceneRouter` | area changes, spawn points, area level, autosave on transition | build area content |
| 8 | `Sfx` | procedural sound synthesis, pooled playback, per-sound voice limits | gameplay decisions |
| 9 | `Feedback` (Day 16) | turning gameplay events into data-driven audiovisual cues (impact, crit, status, kill, dodge, loot, boss), cue cooldowns; frees the Vfx pool on exit | change gameplay state; decide outcomes |
| 10 | `Music` (Day 16) | ambience bed per area, music state explore/combat/boss with cross-fades, procedural loops | anything outside audio |
| 11 | `Settings` (Day 17) | player options: load/save `user://settings.cfg`, clamp, apply (UI scale, FX tier, bus volumes, shake) | gameplay state; UI building |
| 12 | `Tooltips` (Day 17) | the single tooltip panel: placement, clamping, hover and focus attachment | writing tooltip text (that is `TooltipText`) |
| 13 | `LegendaryEffects` (Day 13) | active legendary item effects of the player's equipment, hooked into CombatEvents | roll items; change item data |

## Non-autoload services and components
| System | Type | Responsible for |
|---|---|---|
| `DamageService` | static service | the single hit pipeline: roll hit, mitigation, ailments, leech, stagger |
| `Combatant` | actor component | life/mana pools, status facade (`apply_status`, `has_status`, …) over its `StatusController`, death; forwards hits to DamageService |
| `StatusController` | RefCounted per Combatant | status instances, stacking, timers, DoT per damage type, slow/damage-taken/disable queries; emits status events |
| `ReactionManager` | autoload | matches ReactionData on `hit`/`status_applied`, cooldowns, chain limit, burst/zone effects |
| `CombatEvents` | autoload | ordered, prioritised gameplay events with a recursion depth guard (reactions, modifiers, triggers) |
| `AbilityRunner` | actor component | cooldowns, costs, use time, impact timing, buffs |
| `SkillExecutor` | static service | behaviour implementations (melee arc, projectile, nova, …) |
| `LootGenerator` | static service | seeded item generation, affix rolls, currency application |
| `Inventory` | data object | grid + equipment, atomic operations |
| `Trade` | static service | vendor prices, sell/buy, stash transfer (atomic) |
| `Log` | static helper | logging, history, counters |
| `CraftingService` *(Day 14)* | static service | validated item modifications |

## Dependency rule
Lower layers never call upward: Data & State ← Gameplay ← Presentation (see TECHNICAL_ARCHITECTURE §2).
Gameplay → UI communication only through `EventBus`. Known exceptions kept on purpose:
- `GameState ↔ QuestManager` (runtime-only references; neither uses the other during `_init`).
- Camera shake: `Boss`, `SkillExecutor`, `AreaBase` and `Feedback` find the camera through the
  `camera_rig` group (presentation call from gameplay, no-op when absent). Day 20 review: acceptable, a
  `camera_shake` bus signal would remove it (TECH_DEBT.md).
