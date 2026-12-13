class_name SupportDefinition
extends Resource
## A skill modifier (≙ Master Plan SkillModifierData) socketed into a skill's modifier slots.
## Families (documentation/gameplay/SKILL_MODIFIERS.md):
##   amplify   – numeric changes only (`modifiers`)
##   morph     – changes how the skill is delivered (behaviour override)
##   element   – converts damage and/or adds a status
##   trigger   – also casts the skill automatically on a combat event
##   echo      – repeats the skill after a delay
##   sacrifice – pays life on use for more power
## A skill can hold at most one modifier of each family except amplify.

const FAMILIES := ["amplify", "morph", "element", "trigger", "echo", "sacrifice"]
const TRIGGER_EVENTS := ["critical_hit", "enemy_killed", "elemental_reaction", "hit_blocked", "low_life"]
## FP-08: events whose ctx "target" is the player (a block, falling to low life); the trigger aims at the source.
const DEFENSIVE_EVENTS := ["hit_blocked", "low_life"]

@export var support_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var family: String = "amplify"
## The skill must have at least one of these tags (empty = any skill).
@export var required_tags: PackedStringArray = []
## The skill must have none of these tags.
@export var excluded_tags: PackedStringArray = []
## The skill's behaviour must be one of these (empty = any).
@export var allowed_behaviors: PackedStringArray = []
## FP-08 signature variant: only these skills may hold it (empty = any skill that fits the other rules).
@export var required_skills: PackedStringArray = []
## Known keys: damage_more, area_inc, projectile_add, pierce_add, chain_add, fork,
## lingering_ground, cast_speed_inc, mana_mult, cooldown_mult, status_chance_add, range_inc, hit_mult;
## FP-08: duration_inc, ground_linger, ground_travel, ground_explode, dash_burst, summon_cap_add,
## minion_more, trap_count_add, buff_scale
@export var modifiers: Dictionary = {}
## Lower order applies first (documented ordering for stacking).
@export var order: int = 0
## Support icon override; empty = res://assets/ui/icons/supports/<support_id>.png (IconLibrary).
@export var icon: Texture2D

@export_group("Morph")
@export var behavior_override: String = ""
@export var morph_radius: float = 0.0
@export var morph_speed: float = 0.0
@export var morph_range: float = 0.0

@export_group("Element")
@export var damage_type_override: String = ""
@export var convert_fraction: float = 0.0
@export var adds_status: String = ""
@export var adds_status_chance: float = 0.0

@export_group("Trigger")
@export var trigger_event: String = ""
@export var trigger_cooldown: float = 1.0

@export_group("Echo")
@export var echo_count: int = 0
@export var echo_delay: float = 0.3
@export var echo_mult: float = 1.0

@export_group("Sacrifice")
@export var sacrifice_life_pct: float = 0.0


func is_compatible(skill: SkillDefinition) -> bool:
	return incompatibility(skill) == ""


## "" when the modifier fits the skill on its own (tags + behaviour), else a player-facing reason.
func incompatibility(skill: SkillDefinition) -> String:
	if skill == null:
		return "no skill"
	if not required_skills.is_empty() and not required_skills.has(skill.skill_id):
		var names: Array = []
		for sid in required_skills:
			var sd := DB.skill(sid)
			names.append(sd.display_name if sd != null else sid)
		return "only for %s" % ", ".join(names)
	for t in excluded_tags:
		if skill.tags.has(t):
			return "not for %s skills" % t
	if not allowed_behaviors.is_empty() and not allowed_behaviors.has(skill.behavior):
		return "needs a %s skill" % " / ".join(Array(allowed_behaviors)).replace("_", " ")
	if required_tags.is_empty():
		return ""
	for t in required_tags:
		if skill.tags.has(t):
			return ""
	return "needs tag: %s" % ", ".join(Array(required_tags))


## Activation keys contributed by the family fields (merged into GameState.support_mods).
func family_mods() -> Dictionary:
	match family:
		"morph":
			return {"behavior": behavior_override, "morph_radius": morph_radius, "morph_speed": morph_speed,
				"morph_range": morph_range}
		"element":
			return {"convert_to": damage_type_override, "convert_fraction": convert_fraction,
				"extra_status": adds_status, "extra_status_chance": adds_status_chance}
		"trigger":
			return {"trigger_event": trigger_event, "trigger_cooldown": trigger_cooldown}
		"echo":
			return {"echo_count": echo_count, "echo_delay": echo_delay, "echo_mult": echo_mult}
		"sacrifice":
			return {"sacrifice_life_pct": sacrifice_life_pct}
	return {}
