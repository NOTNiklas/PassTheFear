# SKILL MODIFIERS

Status: Day 8 (2026-12-10), extended in FP-08 (2026-12-13): 53 modifiers, 19 of them signature variants. Modifiers are support gems (`SupportDefinition`, ≙ SkillModifierData)
socketed into a skill's modifier slots (`SkillDefinition.modifier_slots`, default 2). Gems drop as
`support_<id>` items (LootGenerator, ~4 % of drops) and are socketed in the Skills panel (K).

## Families

| Family | Effect | Activation keys (merged by `GameState.support_mods`) | Applied in |
|---|---|---|---|
| amplify | numbers only (`modifiers`) | damage_more, area_inc, projectile_add, mana_mult, … | everywhere (existing) |
| morph | delivers the skill through another behaviour | `behavior`, `morph_radius`, `morph_speed`, `morph_range` | `SkillExecutor.execute` |
| element | converts damage, adds a second status | `convert_to`, `convert_fraction`, `extra_status`, `extra_status_chance` | `DamageService.roll_skill_hit` / `_apply_ailments` |
| trigger | also casts the skill on a combat event | `trigger_event`, `trigger_cooldown` (events: critical_hit, kill, hit_blocked, low_life) | `AbilityRunner._on_combat_event` |
| echo | repeats the skill | `echo_count`, `echo_delay`, `echo_mult` (→ `hit_mult`) | `SkillExecutor._schedule_echoes` |
| sacrifice | pays life per use | `sacrifice_life_pct` | `AbilityRunner.activate` |

FP-08 adds behaviour keys read by `SkillExecutor` (all merged by `GameState.support_mods`):

| Key | Effect |
|---|---|
| `duration_inc` | % longer buffs, ground effects, curses, minions |
| `ground_linger` | ground effect lasts at least this many seconds (turns a passing wave into a cloud) |
| `ground_travel` | ground effect moves toward the aim at this speed (m/s) while it lasts |
| `ground_explode` | the ground effect erupts along its length when it ends, × this of its hit |
| `dash_burst` | the dash origin bursts after 0.3 s (2.5 m), × this of the dash hit |
| `summon_cap_add` | extra minions of the skill may stand at once |
| `minion_more` | % more minion damage (a "support" more-source on the minion's stats) |
| `trap_count_add` | extra traps placed on a 1.6 m ring |

## Signature variants

A modifier with `required_skills` fits only those skills (in addition to the tag/behaviour rules);
`socket_problem` answers "only for <skill names>". Every class has at least two; the Flame Rift has five
(volcanic, black flame, wandering, burning ground, sacrificial), so one skill can be played in five ways.

## Compatibility rules

1. Tags: `excluded_tags` (none may match), `required_tags` (one must match, empty = any).
2. Behaviour: `allowed_behaviors` (empty = any). Morphs list their source behaviours; hit-based families
   exclude dash/summon/buff.
3. At most **one** modifier per family except amplify.
4. Free slot, not already socketed.
5. `required_skills` (empty = any skill) — signature variants.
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
- **Defensive triggers:** `hit_blocked` and `low_life` (`Combatant` emits it when a hit crosses 35 % life)
  fire when the player is the *target*; the triggered skill aims at the attacker.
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

| sundering_wave | morph | melee strike | becomes a 9 m piercing wave, −25 % |
| grounded_slam | morph | leap slam | no leap, 3.5 m burst around you, +15 % |
| close_eruption | morph | ground / mark | erupts around you (3.5 m), +20 %, no lasting ground |
| frost_infusion | element | hit skills | 50 % → cold, 25 % chill |
| umbral_infusion | element | hit skills | 50 % → chaos, 25 % poison |
| riposte | trigger | hit skills | on blocking a hit, aimed at the attacker, cd 1 s |
| bloodlust | trigger | hit skills | where a kill fell, cd 1.5 s, −20 % |
| last_stand | trigger | buff | below 35 % life, cd 10 s |
| grave_call | trigger | summon | on kill, cd 3 s |
| lasting_resolve | amplify | buff/ground/curse/summon | +50 % duration, ×1.2 mana |
| fleet_step | amplify | movement | +30 % distance, +30 % recovery |
| grave_swarm | amplify | summon | +1 minion cap, −15 % |
| feral_bond | amplify | summon | minions +35 % more damage, ×1.3 mana |
| cluster_trap | amplify | trap | +2 traps on a ring, −30 % each |
| afterimage | echo | dash | origin bursts after 0.3 s, 2.5 m, 80 % |
| blood_oath | sacrifice | buff | 8 % life, 50 % stronger |
| blood_effigy | sacrifice | summon | 6 % life, minions +50 % |
| **Signature** | | | |
| volcanic_rift | amplify | Flame Rift | erupts along its length when it closes, 120 % |
| black_flame | element | Flame Rift | 40 % → chaos, poisons as well |
| wandering_rift | morph | Flame Rift | crawls toward the target at 3 m/s |
| burning_ground | amplify | Flame Rift | +80 % duration |
| sacrificial_flame | sacrifice | Flame Rift | 8 % life, +60 % |
| tectonic_leap | echo | Ground Breaker | second break after 0.6 s, 50 %, +20 % area |
| rallying_shout | amplify | Challenging Shout | +50 % area, −25 % cooldown |
| glacial_tomb | amplify | Frost Prison | +50 % duration, +30 % freeze chance |
| missile_storm | amplify | Arcane Missiles | +2 bolts, −10 % each |
| viper_spread | amplify | Venom Fan | +2 knives, +20 % poison |
| spreading_mark | amplify | Deadly Mark | +60 % area |
| marrow_burst | amplify | Bone Explosion | second, wider blast for 60 % |
| phalanx | amplify | Skeleton Warden | +1 warden, +30 % duration |
| storm_of_shafts | echo | Arrow Rain | falls twice more, 0.4 s apart, 50 % |
| cluster_charge | amplify | Explosive Arrow | +40 % burst, −10 % |
| widening_circle | amplify | Rune Circle | +50 % reach |
| runic_echo | echo | Rune Strike | strikes again after 0.3 s, 70 % |
| lingering_miasma | morph | Plague Wave | hangs as a 3 s poison cloud |
| crimson_tide | amplify | Blood Rite | +40 % area |

## Tests

`tests/integration/test_skill_modifiers.gd` (5): socket rules and reasons; element conversion;
Ember Lance plain vs. Nova Conversion vs. Blood Tithe; Glacial Burst plain vs. Focused Bolt vs. Twin Echo;
Opportunist trigger + cooldown and the Tidal Infusion → Storm Arc → Electrified Ground combo.
`test_data_integrity.gd::test_skill_modifier_definitions` validates every family's fields.
`tests/integration/test_skill_variants.gd` (6, FP-08): every player skill has at least three fitting modifiers,
hit skills one of every family, buffs/summons a trigger and a sacrifice, traps an element and a sacrifice;
at least 19 signature variants and 50 modifiers, with the "only for …" refusal; the five Flame Rift variants (eruption, chaos
conversion, travel, duration, life cost); melee/slam morphs; Close Eruption and the infusions; defensive
triggers (Riposte, Last Stand) and buff variants; dash/summon/trap variants. `test_data_integrity` checks
that every `required_skills` entry exists and fits the modifier's own rules.
