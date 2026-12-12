extends Node
## Loads every data resource under res://data once and indexes it by stable id.

var classes: Dictionary = {}
var skills: Dictionary = {}
var supports: Dictionary = {}
var items: Dictionary = {}
var affixes: Dictionary = {}
var enemies: Dictionary = {}
var quests: Dictionary = {}
var status_effects: Dictionary = {}
var reactions: Dictionary = {}
var bosses: Dictionary = {}
var boss_phases: Dictionary = {}
var elite_modifiers: Dictionary = {}
var recipes: Dictionary = {}
var quest_items: Dictionary = {}
var npcs: Dictionary = {}
var passive_tree: PassiveTreeData
var _reported: Dictionary = {}  # "kind:id" of unknown ids already logged


func _ready() -> void:
	_load_dir("res://data/classes", classes, "class_id")
	_load_dir("res://data/skills", skills, "skill_id")
	_load_dir("res://data/supports", supports, "support_id")
	_load_dir("res://data/items", items, "base_id")
	_load_dir("res://data/affixes", affixes, "affix_id")
	_load_dir("res://data/enemies", enemies, "enemy_id")
	_load_dir("res://data/quests", quests, "quest_id")
	_load_dir("res://data/status_effects", status_effects, "status_id")
	_load_dir("res://data/reactions", reactions, "reaction_id")
	_load_dir("res://data/bosses", bosses, "boss_id")
	_load_dir("res://data/boss_phases", boss_phases, "phase_id")
	_load_dir("res://data/elite_modifiers", elite_modifiers, "modifier_id")
	_load_dir("res://data/crafting", recipes, "recipe_id")
	_load_dir("res://data/quest_items", quest_items, "item_id")
	_load_dir("res://data/npcs", npcs, "npc_id")
	passive_tree = load("res://data/passive_tree/passive_tree.tres") as PassiveTreeData
	Log.info("data", "loaded %d classes, %d skills, %d supports, %d items, %d affixes, %d enemies, %d recipes" % [
		classes.size(), skills.size(), supports.size(), items.size(), affixes.size(), enemies.size(), recipes.size()])


func _load_dir(path: String, target: Dictionary, id_field: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		Log.error("data", "missing data folder %s" % path)
		return
	for file in dir.get_files():
		# exported builds list remapped files as *.tres.remap
		var f := file.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var res: Resource = load(path + "/" + f)
		if res == null:
			Log.error("data", "failed to load %s/%s" % [path, f])
			continue
		var id := str(res.get(id_field))
		if target.has(id):
			Log.error("data", "duplicate %s '%s' in %s" % [id_field, id, path])
		target[id] = res


## Lookup helpers return null for unknown ids. A non-empty unknown id is a data error and is
## logged once per id (an empty id means "none" and is silent).
func skill(id: String) -> SkillDefinition:
	return _lookup(skills, "skill", id) as SkillDefinition


func item(id: String) -> ItemBase:
	return _lookup(items, "item", id) as ItemBase


func enemy(id: String) -> EnemyDefinition:
	return _lookup(enemies, "enemy", id) as EnemyDefinition


func status(id: String) -> StatusEffectData:
	return _lookup(status_effects, "status", id) as StatusEffectData


func reaction(id: String) -> ReactionData:
	return _lookup(reactions, "reaction", id) as ReactionData


func boss(id: String) -> BossData:
	return bosses.get(id) as BossData  # optional: most enemies are not bosses


## Phases of a boss sorted by phase_index.
func phases_of(boss_id: String) -> Array:
	var out: Array = []
	for pid in boss_phases:
		var ph: BossPhaseData = boss_phases[pid]
		if ph.boss_id == boss_id:
			out.append(ph)
	out.sort_custom(func(a, b): return a.phase_index < b.phase_index)
	return out


func class_def(id: String) -> ClassDefinition:
	return _lookup(classes, "class", id) as ClassDefinition


func _lookup(table: Dictionary, kind: String, id: String) -> Resource:
	var res: Resource = table.get(id)
	if res == null and id != "" and not _reported.has(kind + ":" + id):
		_reported[kind + ":" + id] = true
		Log.error("data", "unknown %s id '%s'" % [kind, id])
	return res


## Classes in select-screen order: the new roster first, then legacy classes (ADR-0002).
func class_order() -> Array:
	return ["warden", "arcanist", "shadowblade", "summoner", "ranger", "runeknight", "bloodbinder", "warrior", "sorcerer", "witch", "monk", "mercenary"]


func elite_modifier(id: String) -> EliteModifierData:
	return _lookup(elite_modifiers, "elite modifier", id) as EliteModifierData


func quest_item(id: String) -> QuestItemDefinition:
	return _lookup(quest_items, "quest item", id) as QuestItemDefinition


func npc(id: String) -> NpcDefinition:
	return _lookup(npcs, "npc", id) as NpcDefinition


func recipe(id: String) -> CraftingRecipeData:
	return _lookup(recipes, "recipe", id) as CraftingRecipeData
