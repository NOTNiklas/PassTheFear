class_name SupportDefinition
extends Resource
## A support modifier that changes a linked skill when the tag rules match.

@export var support_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## The skill must have at least one of these tags (empty = any skill).
@export var required_tags: PackedStringArray = []
## The skill must have none of these tags.
@export var excluded_tags: PackedStringArray = []
## Known keys: damage_more, area_inc, projectile_add, pierce_add, chain_add, fork,
## lingering_ground, cast_speed_inc, mana_mult, cooldown_mult, status_chance_add, range_inc
@export var modifiers: Dictionary = {}
## Lower order applies first (documented ordering for stacking).
@export var order: int = 0


func is_compatible(skill: SkillDefinition) -> bool:
	if skill == null:
		return false
	for t in excluded_tags:
		if skill.tags.has(t):
			return false
	if required_tags.is_empty():
		return true
	for t in required_tags:
		if skill.tags.has(t):
			return true
	return false
