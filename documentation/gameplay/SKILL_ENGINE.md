# SKILL ENGINE (Day 5)

Every active skill is a `SkillDefinition` resource (≙ Master Plan *SkillData*) executed by one of nine
reusable behaviours in `SkillExecutor`. No skill has its own script; a new skill is a new `.tres`
(or a resource built in code, see `test_new_skills_from_data_only`).

## SkillData fields (§17 mapping)
| §17 requirement | Field(s) |
|---|---|
| Unique id, name, description, icon | `skill_id`, `display_name`, `description`, `icon_glyph` (art icons Day 17) |
| Skill tags | `tags` (vocabulary `SkillDefinition.KNOWN_TAGS`, validated) |
| Base damage, damage type | `base_damage_min/max`, `weapon_damage_mult`, `damage_type` |
| Resource cost | `mana_cost`, `mana_cost_growth` (per level) |
| Cooldown, cast time, attack speed | `cooldown`, `cast_time` (scaled by attack speed for attacks, cast speed for spells) |
| Range, area | `skill_range`, `area_radius`, `arc_degrees` |
| Projectile definition | `projectile_count`, `projectile_speed`, `pierce`, `chain_count` |
| Hit behaviour | `behavior` (melee_arc, projectile, nova, ground_target, chain, dash, leap_slam, summon, buff), `delivery` (sky_fall, sky_fall_many, lob), `impact_fraction`, `active_fraction` |
| Status effects | `status_effect`, `status_chance`, `duration` (data-driven statuses on Day 6) |
| Scaling attributes | `scaling_attributes` {attr: % increased per point} |
| Skill level | `max_level`, `level_damage_growth` |
| Modifier slots | `modifier_slots` (capped by `GameState.MAX_SUPPORTS`) |

## Skill level
`GameState.skill_level(skill)` = character level + `skill_level_all` + Σ `skill_level_<tag>` for the
skill's tags, clamped to 1 … `max_level`. Equipment and passives raise skill levels through those stats
(none roll yet – affixes arrive with Day 13). Effects: base damage × (1 + growth × (level − 1)),
mana cost × (1 + cost growth × (level − 1)). The level is passed to the hit through
`GameState.activation_mods(slot)["skill_level"]`. Shown in the skills panel ("Lv n").

Design note: skill levels are derived (no separate skill XP) so swapping skills is never punished and
saves need no new data; "+level" stats are the build lever.

## Activation flow
`AbilityRunner.activate(slot, aim)` → cooldown check → mana payment (`cost_of`) → cooldown start
(`cooldown × support mult / (1 + cooldown_recovery %)`) → use time → action phases → effect at impact via
`SkillExecutor.execute(skill, mods, caster, point, active_time)`.

## Tests
`tests/unit/test_skill_engine.gd` (levels, bonuses, clamp, level/attribute scaling, costs, sockets,
cooldown, cast speed, mana block), `tests/integration/test_combat.gd::test_new_skills_from_data_only`
(three new skills from data only – melee, projectile, nova – each damage an enemy),
data integrity checks for tags, delivery, phases, slots.
