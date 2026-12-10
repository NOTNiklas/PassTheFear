class_name SkillDefinition
extends Resource
## Data for one active skill. Behaviour code lives in SkillExecutor; this is pure data.

@export var skill_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Tags drive support compatibility and damage scaling:
## attack, spell, melee, projectile, area, chain, movement, minion, duration,
## physical, fire, cold, lightning, chaos.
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
## Action phases as fractions of the use time: STARTUP until `impact_fraction`, then ACTIVE for
## `active_fraction` (hitbox window for melee arcs), then RECOVERY.
@export var impact_fraction: float = 0.55
@export var active_fraction: float = 0.2
@export var skill_range: float = 2.5
@export var area_radius: float = 0.0
@export var arc_degrees: float = 120.0
@export var projectile_count: int = 1
@export var projectile_speed: float = 18.0
@export var pierce: int = 0
@export var chain_count: int = 0
@export var status_effect: String = ""
@export var status_chance: float = 0.0
@export var duration: float = 0.0
@export var base_crit: float = 5.0
@export var animation: String = "Attack"
@export var vfx_color: Color = Color(1, 1, 1)
@export var unlock_level: int = 1
@export var icon_glyph: String = "?"
@export var summon_enemy_id: String = ""
@export var buff_stats: Dictionary = {}


func has_tag(tag: String) -> bool:
	return tags.has(tag)


func is_attack() -> bool:
	return tags.has("attack")
