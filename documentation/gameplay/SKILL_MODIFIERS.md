# SKILL MODIFIERS

Status: Day 8 (2026-12-10). Modifiers are support gems (`SupportDefinition`, ≙ SkillModifierData)
socketed into a skill's modifier slots (`SkillDefinition.modifier_slots`, default 2). Gems drop as
`support_<id>` items (LootGenerator, ~4 % of drops) and are socketed in the Skills panel (K).

## Families

| Family | Effect | Activation keys (merged by `GameState.support_mods`) | Applied in |
|---|---|---|---|
| amplify | numbers only (`modifiers`) | damage_more, area_inc, projectile_add, mana_mult, … | everywhere (existing) |
| morph | delivers the skill through another behaviour | `behavior`, `morph_radius`, `morph_speed`, `morph_range` | `SkillExecutor.execute` |
| element | converts damage, adds a second status | `convert_to`, `convert_fraction`, `extra_status`, `extra_status_chance` | `DamageService.roll_skill_hit` / `_apply_ailments` |
| trigger | also casts the skill on a combat event | `trigger_event`, `trigger_cooldown` | `AbilityRunner._on_combat_event` |
| echo | repeats the skill | `echo_count`, `echo_delay`, `echo_mult` (→ `hit_mult`) | `SkillExecutor._schedule_echoes` |
| sacrifice | pays life per use | `sacrifice_life_pct` | `AbilityRunner.activate` |

## Compatibility rules

1. Tags: `excluded_tags` (none may match), `required_tags` (one must match, empty = any).
2. Behaviour: `allowed_behaviors` (empty = any). Morphs list their source behaviours; hit-based families
   exclude dash/summon/buff.
3. At most **one** modifier per family except amplify.
4. Free slot, not already socketed.
`GameState.socket_problem(slot, id)` returns the first failing rule as text; the Skills panel shows
refused gems greyed out with that reason, `socket_support` refuses them.

## Runtime details

- **Morph:** nova radius from `morph_radius`; projectile speed/range from `morph_speed`/`morph_range`;
  count = max(1, projectile_count) + projectile_add. Everything else (damage, statuses, tags) stays.
- **Element:** conversion moves `convert_fraction` of every other damage type into the new type before
  "more" multipliers; the extra status rolls independently of the skill's own status (one extra RNG draw
  only when present, so old RNG sequences are unchanged).
- **Echo:** echoes never echo, use `hit_mult = echo_mult`, show a small ring, and are dropped if the caster
  died or left the tree. Timers respect pause.
- **Trigger:** only events whose `source` is the player's combatant; per-slot cooldown; the cast is
  deferred out of the damage pipeline, free, no animation lock. Triggered skills can cause further events
  (bounded by the cooldown and the CombatEvents depth guard).
- **Sacrifice:** refused if it would leave less than 1 life; emits `resource_consumed {resource: life}`.

## Modifier list

| id | Family | Fits | Effect |
|---|---|---|---|
| greater_impact | amplify | any | +30 % more damage, ×1.3 mana |
| forking_path | amplify | projectile | fork, −10 % |
| lingering_flame | amplify | fire area | burning ground |
| quick_channel | amplify | any | +25 % use speed, ×1.2 mana |
| widened_reach | amplify | area melee | +40 % area, +20 % range |
| volley | amplify | projectile | +2 projectiles, −15 % |
| chain_reaction | amplify | chain/projectile | +2 chains, +1 pierce |
| festering | amplify | not movement/minion | +30 % status chance, +25 % DoT |
| nova_conversion | morph | projectile, chain | becomes a 4 m nova, −20 % |
| focused_bolt | morph | nova | becomes a 22 m/s bolt (16 m), +10 % |
| tidal_infusion | element | hit skills | 100 % Wet, −10 % (enables Electrified Ground / Steam Burst) |
| cinder_infusion | element | hit skills | 50 % → fire, 25 % burn |
| storm_infusion | element | hit skills | 50 % → lightning, 20 % shock |
| twin_echo | echo | hit skills | repeats once after 0.35 s at 60 %, ×1.4 mana |
| opportunist | trigger | nova/projectile/chain/ground | on critical hit, cd 1.5 s, −25 % |
| reapers_call | trigger | nova/ground | on kill, cd 2 s |
| blood_tithe | sacrifice | hit skills | 6 % max life per use, +40 % more |

## Tests

`tests/integration/test_skill_modifiers.gd` (5): socket rules and reasons; element conversion;
Ember Lance plain vs. Nova Conversion vs. Blood Tithe; Glacial Burst plain vs. Focused Bolt vs. Twin Echo;
Opportunist trigger + cooldown and the Tidal Infusion → Storm Arc → Electrified Ground combo.
`test_data_integrity.gd::test_skill_modifier_definitions` validates every family's fields.
