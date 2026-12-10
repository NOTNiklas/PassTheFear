extends Node
## The current character (source of truth for progression, skills, inventory).
## UI only reads from here and calls these methods; it never owns gameplay state.

const MAX_LEVEL := 40
const BAR_SIZE := 5
const MAX_SUPPORTS := 2
## XP to go from level L to L+1:  XP_A * L^XP_EXP + XP_B * L  (see docs/Balancing.md)
const XP_A := 70.0
const XP_EXP := 1.65
const XP_B := 30.0

var class_id: String = ""
var char_name: String = "Wanderer"
var level: int = 1
var xp: float = 0.0
var passive_points: int = 0
var allocated: Array = []
var skill_bar: Array = []
var supports: Array = []
var inventory := Inventory.new()
var stash := Inventory.new()  # hub storage, never equipped from
var unlocked_areas: Array = ["hub"]
var current_area: String = "hub"
var spawn_point: String = "default"
var save_slot: int = 0
var playtime: float = 0.0
var stats := Stats.new()
var rng := RandomNumberGenerator.new()
var active := false


func _ready() -> void:
	rng.randomize()
	inventory.changed.connect(_on_inventory_changed)


func _process(delta: float) -> void:
	if active:
		playtime += delta


func class_def() -> ClassDefinition:
	return DB.class_def(class_id)


func new_character(cid: String, cname: String) -> void:
	class_id = cid
	char_name = cname
	level = 1
	xp = 0.0
	passive_points = 0
	var cdef := class_def()
	allocated = [cdef.passive_start]
	skill_bar = Array(cdef.starting_skills).slice(0, BAR_SIZE)
	supports = []
	for i in BAR_SIZE:
		supports.append([])
	inventory = Inventory.new()
	inventory.changed.connect(_on_inventory_changed)
	inventory.character_level = 1
	for id in cdef.starting_items:
		var it := ItemInstance.create(id, 1)
		if it.is_equippable() and not inventory.equipment.has(it.base().slot):
			inventory.equip(it)
		else:
			inventory.add(it)
	inventory.add(ItemInstance.create("support_greater_impact", 1))
	stash = Inventory.new()
	unlocked_areas = ["hub"]
	current_area = "hub"
	spawn_point = "default"
	playtime = 0.0
	active = true
	QuestManager.reset()
	rebuild_stats()


# ------------------------------------------------------------------ xp / level
func xp_needed(lv: int = -1) -> float:
	if lv < 0:
		lv = level
	return floor(XP_A * pow(lv, XP_EXP) + XP_B * lv)


func add_xp(amount: float) -> void:
	if level >= MAX_LEVEL or amount <= 0.0:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		passive_points += 1
		inventory.character_level = level
		rebuild_stats()
		EventBus.level_up.emit(level)
	EventBus.xp_changed.emit(xp, xp_needed(), level)


# ------------------------------------------------------------------ stats
func rebuild_stats() -> void:
	var cdef := class_def()
	if cdef == null:
		return
	var lv := level - 1
	stats.set_source("class", {
		"life": cdef.base_life + cdef.life_per_level * lv,
		"mana": cdef.base_mana + cdef.mana_per_level * lv,
		"armor": cdef.base_armor + 3.0 * lv,
		"evasion": cdef.base_evasion + 3.0 * lv,
		"life_regen": 0.6 + 0.1 * lv,
		"mana_regen": 1.8 + 0.15 * lv,
		"str": float(cdef.base_strength),
		"dex": float(cdef.base_dexterity),
		"int": float(cdef.base_intelligence),
		"crit_multi": 0.0,
	})
	var passive := {}
	var more := {}
	for id in allocated:
		var n := DB.passive_tree.get_node_data(id)
		for k in n.get("stats", {}):
			if id.begins_with("ks_centre_glass") or n.get("name", "") == "Glass Resolve":
				more[k] = float(n["stats"][k])
				continue
			passive[k] = passive.get(k, 0.0) + float(n["stats"][k])
	stats.set_source("passives", passive)
	if more.is_empty():
		stats.remove_source("keystone_more")
	else:
		stats.set_more("keystone_more", {"damage": more.get("damage", 0.0), "life": more.get("life_inc", 0.0)})
	for slot in Inventory.SLOTS:
		if inventory.equipment.has(slot):
			stats.set_source("equip:" + slot, inventory.equipment[slot].stats())
		else:
			stats.remove_source("equip:" + slot)
	# attributes (read after the other sources so gear/passive attributes count)
	stats.set_source("attributes", {})
	var s := stats.get_stat("str")
	var d := stats.get_stat("dex")
	var i := stats.get_stat("int")
	stats.set_source("attributes", {
		"life": floor(s / 2.0), "damage_melee": floor(s / 5.0),
		"evasion_inc": floor(d / 5.0) * 2.0, "damage_projectile": floor(d / 5.0),
		"mana": floor(i / 2.0), "damage_spell": floor(i / 5.0),
	})
	EventBus.player_stats_changed.emit()


func weapon_profile() -> Dictionary:
	var w: ItemInstance = inventory.equipment.get("weapon")
	var as_inc := stats.get_stat("attack_speed")
	if w == null:
		return {"phys_min": 2.0, "phys_max": 5.0, "attack_speed": 1.3 * (1.0 + as_inc / 100.0), "crit": 5.0,
			"range": 2.2, "class": "unarmed"}
	var b := w.base()
	var phys_inc := 0.0
	for a in w.affixes:
		if a["stat"] == "damage_physical":
			phys_inc += float(a["v"])
	return {"phys_min": b.phys_min * (1.0 + phys_inc / 200.0), "phys_max": b.phys_max * (1.0 + phys_inc / 200.0),
		"attack_speed": b.attack_speed * (1.0 + as_inc / 100.0), "crit": b.crit_chance,
		"range": b.weapon_range, "class": b.item_class}


func _on_inventory_changed() -> void:
	rebuild_stats()
	EventBus.inventory_changed.emit()


# ------------------------------------------------------------------ passives
func can_allocate(id: String) -> bool:
	return passive_points > 0 and DB.passive_tree.can_allocate(id, allocated)


func allocate_passive(id: String) -> bool:
	if not can_allocate(id):
		return false
	allocated.append(id)
	passive_points -= 1
	rebuild_stats()
	return true


func refund_passive(id: String) -> bool:
	if not DB.passive_tree.can_refund(id, allocated, class_def().passive_start):
		return false
	allocated.erase(id)
	passive_points += 1
	rebuild_stats()
	return true


# ------------------------------------------------------------------ skills & supports
func skill_in_slot(slot: int) -> SkillDefinition:
	if slot < 0 or slot >= skill_bar.size():
		return null
	return DB.skill(skill_bar[slot])


## Skill level = character level + "+level" bonuses (all skills, or per tag:
## "skill_level_<tag>"), clamped to 1..max_level.
func skill_level(skill: SkillDefinition) -> int:
	if skill == null:
		return 1
	var lv := level + int(stats.get_stat("skill_level_all"))
	for t in skill.tags:
		lv += int(stats.get_stat("skill_level_" + t))
	return clampi(lv, 1, skill.max_level)


## Support sockets available on a bar slot (skill's modifier_slots, capped by MAX_SUPPORTS).
func modifier_capacity(slot: int) -> int:
	var sk := skill_in_slot(slot)
	return mini(MAX_SUPPORTS, sk.modifier_slots) if sk != null else 0


## Everything an activation needs besides the skill: support modifiers + skill level.
func activation_mods(slot: int) -> Dictionary:
	var mods := support_mods(slot)
	mods["skill_level"] = skill_level(skill_in_slot(slot))
	return mods


func support_mods(slot: int) -> Dictionary:
	## Combined modifiers of the supports linked to a bar slot (ordered by `order`).
	var mods := {}
	if slot < 0 or slot >= supports.size():
		return mods
	var skill := skill_in_slot(slot)
	var list: Array = []
	for sid in supports[slot]:
		var sp: SupportDefinition = DB.supports.get(sid)
		if sp != null and sp.is_compatible(skill):
			list.append(sp)
	list.sort_custom(func(a, b): return a.order < b.order)
	for sp in list:
		for k in sp.modifiers:
			var v = sp.modifiers[k]
			if v is bool:
				mods[k] = v
			elif k.ends_with("_mult"):
				mods[k] = float(mods.get(k, 1.0)) * float(v)
			else:
				mods[k] = mods.get(k, 0.0) + v
		var fm: Dictionary = sp.family_mods()
		for k in fm:
			mods[k] = fm[k]
	return mods


## "" if support `sid` may be socketed into bar slot `slot`, else the reason (UI shows it).
func socket_problem(slot: int, sid: String) -> String:
	var sp: SupportDefinition = DB.supports.get(sid)
	var skill := skill_in_slot(slot)
	if sp == null:
		return "unknown modifier"
	var why := sp.incompatibility(skill)
	if why != "":
		return why
	if supports[slot].has(sid):
		return "already socketed"
	if supports[slot].size() >= modifier_capacity(slot):
		return "no free modifier slot"
	if sp.family != "amplify":
		for other in supports[slot]:
			var o: SupportDefinition = DB.supports.get(other)
			if o != null and o.family == sp.family:
				return "only one %s modifier per skill" % sp.family
	return ""


func socket_support(slot: int, item: ItemInstance) -> bool:
	if item == null or not item.base_id.begins_with("support_"):
		return false
	var sid := item.base_id.trim_prefix("support_")
	if socket_problem(slot, sid) != "":
		return false
	if not inventory.remove(item):
		return false
	supports[slot].append(sid)
	EventBus.skills_changed.emit()
	return true


func unsocket_support(slot: int, sid: String) -> bool:
	if not supports[slot].has(sid):
		return false
	var it := ItemInstance.create("support_" + sid, 1)
	if not inventory.add(it):
		return false
	supports[slot].erase(sid)
	EventBus.skills_changed.emit()
	return true


func class_skills() -> Array:
	return Array(class_def().starting_skills)


func swap_bar(slot: int, skill_id: String) -> void:
	var idx := skill_bar.find(skill_id)
	if idx >= 0:
		skill_bar[idx] = skill_bar[slot]
		var tmp = supports[idx]
		supports[idx] = supports[slot]
		supports[slot] = tmp
	skill_bar[slot] = skill_id
	EventBus.skills_changed.emit()


# ------------------------------------------------------------------ save data
func to_dict() -> Dictionary:
	return {"class_id": class_id, "name": char_name, "level": level, "xp": xp, "passive_points": passive_points,
		"allocated": allocated, "skill_bar": skill_bar, "supports": supports, "inventory": inventory.to_dict(), "stash": stash.to_dict(),
		"unlocked_areas": unlocked_areas, "area": current_area, "playtime": playtime}


func load_dict(d: Dictionary) -> void:
	class_id = str(d.get("class_id", "warrior"))
	char_name = str(d.get("name", "Wanderer"))
	level = int(d.get("level", 1))
	xp = float(d.get("xp", 0.0))
	passive_points = int(d.get("passive_points", 0))
	allocated = d.get("allocated", [class_def().passive_start])
	skill_bar = d.get("skill_bar", Array(class_def().starting_skills))
	supports = d.get("supports", [])
	while supports.size() < BAR_SIZE:
		supports.append([])
	inventory = Inventory.new()
	inventory.changed.connect(_on_inventory_changed)
	inventory.character_level = level
	inventory.load_dict(d.get("inventory", {}))
	stash = Inventory.new()
	stash.load_dict(d.get("stash", {}))
	unlocked_areas = d.get("unlocked_areas", ["hub"])
	current_area = str(d.get("area", "hub"))
	playtime = float(d.get("playtime", 0.0))
	spawn_point = "default"
	active = true
	rebuild_stats()
