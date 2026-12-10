extends Node
## Loads every data resource under res://data once and indexes it by stable id.

var classes: Dictionary = {}
var skills: Dictionary = {}
var supports: Dictionary = {}
var items: Dictionary = {}
var affixes: Dictionary = {}
var enemies: Dictionary = {}
var quests: Dictionary = {}
var passive_tree: PassiveTreeData


func _ready() -> void:
	_load_dir("res://data/classes", classes, "class_id")
	_load_dir("res://data/skills", skills, "skill_id")
	_load_dir("res://data/supports", supports, "support_id")
	_load_dir("res://data/items", items, "base_id")
	_load_dir("res://data/affixes", affixes, "affix_id")
	_load_dir("res://data/enemies", enemies, "enemy_id")
	_load_dir("res://data/quests", quests, "quest_id")
	passive_tree = load("res://data/passive_tree/passive_tree.tres") as PassiveTreeData


func _load_dir(path: String, target: Dictionary, id_field: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		push_error("DB: missing data folder %s" % path)
		return
	for file in dir.get_files():
		# exported builds list remapped files as *.tres.remap
		var f := file.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var res: Resource = load(path + "/" + f)
		if res == null:
			push_error("DB: failed to load %s/%s" % [path, f])
			continue
		target[res.get(id_field)] = res


func skill(id: String) -> SkillDefinition:
	return skills.get(id) as SkillDefinition


func item(id: String) -> ItemBase:
	return items.get(id) as ItemBase


func enemy(id: String) -> EnemyDefinition:
	return enemies.get(id) as EnemyDefinition


func class_def(id: String) -> ClassDefinition:
	return classes.get(id) as ClassDefinition


func class_order() -> Array:
	return ["warrior", "ranger", "sorcerer", "witch", "monk", "mercenary"]
