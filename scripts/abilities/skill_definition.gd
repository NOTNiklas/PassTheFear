class_name SkillDefinition
extends Resource
## Data for one active skill. Behaviour code lives in SkillExecutor; this is pure data.

@export var skill_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Tags drive support compatibility, passives, equipment and damage scaling. Must be from
## KNOWN_TAGS (checked by tests/unit/test_data_integrity.gd).
@export var tags: PackedStringArray = []
## melee_arc | projectile | nova | ground_target | chain | dash | summon | buff | leap_slam
@export var behavior: String = "melee_arc"
@export var damage_type: String = "physical"
@export var base_damage_min: float = 0.0
@export var base_damage_max: float = 0.0
## Fraction of the equipped weapon's physical damage added (attacks only).
@export var weapon_damage_mult: float = 0.0
@export var mana_cost: float = 0.0
@export var cooldown: float = 0.0
## Time from activation until the effect happens (scaled by attack/cast speed).
@export var cast_time: float = 0.5
## Optional presentation of the travel before a ground effect: "" | sky_fall | sky_fall_many | lob
@export var delivery: String = ""
## Skill level = character level + "+skill level" stats, clamped to 1..max_level.
@export var max_level: int = 30
## Base damage grows by this fraction per skill level above 1 (0.12 = +12 % per level).
@export var level_damage_growth: float = 0.12
## Mana cost grows by this fraction per skill level above 1.
@export var mana_cost_growth: float = 0.0
## Increased damage (%) per attribute point, e.g. {"str": 0.2} = +0.2 % per Strength.
@export var scaling_attributes: Dictionary = {}
## Number of modifier (support) sockets of this skill.
@export var modifier_slots: int = 2
## Action phases as fractions of the use time: STARTUP until `impact_fraction`, then ACTIVE for
## `active_fraction` (hitbox window for melee arcs), then RECOVERY.
@export var impact_fraction: float = 0.55
@export var active_fraction: float = 0.2
@export var skill_range: float = 2.5
@export var area_radius: float = 0.0
@export var arc_degrees: float = 120.0
@export var projectile_count: int = 1
@export var projectile_speed: float = 18.0
## Projectiles turn toward the nearest enemy ahead at this rate (radians/second, 0 = straight).
@export var projectile_homing: float = 0.0
@export var pierce: int = 0
@export var chain_count: int = 0
@export var status_effect: String = ""
@export var status_chance: float = 0.0
## Duration of the skill's own status in seconds (0 = the status default / built-in formula).
@export var status_duration: float = 0.0
## Second status of the skill itself, rolled independently (an Element modifier's extra status wins).
@export var extra_status: String = ""
@export var extra_status_chance: float = 0.0
@export var duration: float = 0.0
@export var base_crit: float = 5.0
@export var animation: String = "Attack"
@export var vfx_color: Color = Color(1, 1, 1)
@export var unlock_level: int = 1
@export var icon_glyph: String = "?"
## Skill icon override; empty = res://assets/ui/icons/skills/<skill_id>.png (IconLibrary).
@export var icon: Texture2D
@export var summon_enemy_id: String = ""
## FP-03: most of this summon that may stand at once (+ the caster's "minion_add" stat); 0 = no cap.
## duration <= 0 on a summon skill: the minion stays until destroyed.
## FP-04: for a "trap" skill, the most traps of it that may wait at once (+ the caster's "trap_add" stat).
@export var summon_cap: int = 3
## FP-04: a projectile with impact_radius > 0 bursts where it strikes, hitting every other enemy within
## this many metres of its target (Explosive Arrow).
@export var impact_radius: float = 0.0
@export var buff_stats: Dictionary = {}
## Ground target shape: "circle" (area_radius around the point) or "line" (a rift of line_length metres
## from the caster toward the point, area_radius half width).
@export var ground_shape: String = "circle"
@export var line_length: float = 0.0
## Bespoke visual on top of the behaviour's shape (SkillVfx.STYLES).
@export var vfx_style: String = ""


## Class resource (e.g. Combat Focus) consumed on use, at most this much (0 = none).
@export var class_resource_spend: float = 0.0
## Activation mods added at a full spend, scaled by the fraction paid: {"damage_more": 100.0, ...}.
## "buff_scale" multiplies buff_stats by (1 + value).
@export var spend_bonus: Dictionary = {}
## FP-06: life paid on every use, in percent of maximum life (Blood Rite). It is paid like a sacrifice
## support's life cost and adds to it.
@export var life_cost_pct: float = 0.0

const KNOWN_TAGS := ["attack", "spell", "melee", "projectile", "area", "chain", "movement", "minion",
	"duration", "physical", "fire", "cold", "lightning", "chaos", "poison", "blood", "shadow", "summon",
	"channeling", "dot", "ground", "trap", "mark", "aura", "curse", "warcry", "buff", "soul", "bone", "rune"]


func level_damage_mult(skill_level: int) -> float:
	return 1.0 + level_damage_growth * float(maxi(skill_level, 1) - 1)


func mana_cost_at(skill_level: int) -> float:
	return mana_cost * (1.0 + mana_cost_growth * float(maxi(skill_level, 1) - 1))


## Increased damage (%) granted by attributes in `stats` according to scaling_attributes.
func attribute_bonus(stats: Stats) -> float:
	var inc := 0.0
	for attr in scaling_attributes:
		inc += stats.get_stat(str(attr)) * float(scaling_attributes[attr])
	return inc


func has_tag(tag: String) -> bool:
	return tags.has(tag)


func is_attack() -> bool:
	return tags.has("attack")
