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
## World progress (Day 18): first-kill and kill counts per boss, areas visited, run counters.
## Areas are instances that reset on entry (chests, packs, shrines), so only lasting progress lives here.
var world: Dictionary = {}
var stats := Stats.new()
var rng := RandomNumberGenerator.new()
var active := false


func _ready() -> void:
	rng.randomize()
	inventory.changed.connect(_on_inventory_changed)
	world = new_world()
	EventBus.boss_defeated.connect(func(id: String): record("bosses_defeated", id))
	EventBus.enemy_killed.connect(func(_id, _p, _xp, _b): record("counters", "kills"))
	EventBus.player_died.connect(func(): record("counters", "deaths"))
	EventBus.area_entered.connect(func(id: String):
		if active and not (world["areas_visited"] as Array).has(id):
			(world["areas_visited"] as Array).append(id))


static func new_world() -> Dictionary:
	return {"bosses_defeated": {}, "areas_visited": ["hub"], "counters": {"kills": 0, "deaths": 0},
		"flags": {}, "waypoints": ["hub"], "quest_items": []}


## VS-01s: lasting world flags (a lever pulled, a gate opened, an event cleared, a beacon lit).
## Areas reset on entry, so anything that must stay done is a flag. Emits EventBus.world_flag_changed.
func set_flag(id: String, on: bool = true) -> void:
	if id == "":
		return
	var f: Dictionary = world.get("flags", {})
	world["flags"] = f
	if bool(f.get(id, false)) == on:
		return
	if on:
		f[id] = true
	else:
		f.erase(id)
	EventBus.world_flag_changed.emit(id, on)


func has_flag(id: String) -> bool:
	return id == "" or bool((world.get("flags", {}) as Dictionary).get(id, false))


## Waypoints: one per area (its id). Returns true when it was new.
func discover_waypoint(area_id: String) -> bool:
	var w: Array = world.get("waypoints", ["hub"])
	world["waypoints"] = w
	if w.has(area_id) or not SceneRouter.AREAS.has(area_id):
		return false
	w.append(area_id)
	EventBus.waypoint_discovered.emit(area_id)
	return true


func has_waypoint(area_id: String) -> bool:
	return (world.get("waypoints", ["hub"]) as Array).has(area_id)


## Quest bag: quest items cannot be dropped, sold or stashed; quests and doors check them.
func give_quest_item(id: String) -> bool:
	if DB.quest_item(id) == null:
		return false
	var q: Array = world.get("quest_items", [])
	world["quest_items"] = q
	if q.has(id):
		return false
	q.append(id)
	EventBus.quest_item_changed.emit(id, true)
	return true


func has_quest_item(id: String) -> bool:
	return (world.get("quest_items", []) as Array).has(id)


func take_quest_item(id: String) -> bool:
	var q: Array = world.get("quest_items", [])
	if not q.has(id):
		return false
	q.erase(id)
	EventBus.quest_item_changed.emit(id, false)
	return true


## Adds one to world[group][key] (boss kills, run counters).
func record(group: String, key: String) -> void:
	if not active:
		return
	var g: Dictionary = world.get(group, {})
	g[key] = int(g.get(key, 0)) + 1
	world[group] = g


func boss_kills(boss_id: String) -> int:
	return int((world.get("bosses_defeated", {}) as Dictionary).get(boss_id, 0))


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
	world = new_world()
	world["tutorial"] = Tutorial.new_state()  # QA-04: a new character starts the guided steps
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
		for sid in skills_learned_at(level):
			var sk := DB.skill(sid)
			EventBus.message.emit("New skill: %s. Put it on a key in the skills panel." % sk.display_name,
				Color(0.85, 0.7, 1.0))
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
		"vit": float(cdef.base_vitality),
		"will": float(cdef.base_willpower),
		"crit_multi": 0.0,
	})
	var passive := {}
	var more := {}
	for id in allocated:
		var n := DB.passive_tree.node(id)
		if n == null:
			continue
		for k in n.stats:
			passive[k] = passive.get(k, 0.0) + float(n.stats[k])
		for k in n.more_stats:
			more[k] = more.get(k, 0.0) + float(n.more_stats[k])
	stats.set_source("passives", passive)
	if more.is_empty():
		stats.remove_source("keystone_more")
	else:
		stats.set_more("keystone_more", more)
	for slot in Inventory.SLOTS:
		if inventory.equipment.has(slot):
			stats.set_source("equip:" + slot, inventory.equipment[slot].stats())
		else:
			stats.remove_source("equip:" + slot)
	# attributes (read after the other sources so gear/passive attributes count)
	stats.set_source("attributes", {})
	var attrs := {}
	for a in AttributeRules.ATTRIBUTES:
		attrs[a] = stats.get_stat(a)
	stats.set_source("attributes", AttributeRules.derived(attrs))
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


## FP-07 (§28 respec): refunds every allocated node at once. Returns the points given back.
func respec_all() -> int:
	var start := class_def().passive_start
	var n := 0
	for id in allocated:
		if id != start:
			n += 1
	if n == 0:
		return 0
	allocated = [start]
	passive_points += n
	rebuild_stats()
	return n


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
	var out := Array(class_def().starting_skills)
	for sid in class_def().learnable_skills:
		var sk := DB.skill(sid)
		if sk != null and sk.unlock_level <= level:
			out.append(sid)
	return out


## FP-01: the class' learnable skills that become available at exactly `lv`.
func skills_learned_at(lv: int) -> Array:
	var out: Array = []
	var cdef := class_def()
	if cdef == null:
		return out
	for sid in cdef.learnable_skills:
		var sk := DB.skill(sid)
		if sk != null and sk.unlock_level == lv:
			out.append(sid)
	return out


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
		"unlocked_areas": unlocked_areas, "area": current_area, "spawn": spawn_point, "playtime": playtime,
		"world": world}


## Restores the character from a save dictionary. Ids the game no longer knows are dropped
## (passive points refunded, skill slots refilled from the class) and reported in the returned
## list so SaveManager can log them; it never crashes on bad data. Expects a known class_id
## (SaveManager.validate checks that first).
func load_dict(d: Dictionary) -> Array:
	var notes: Array = []
	class_id = str(d.get("class_id", "warrior"))
	char_name = str(d.get("name", "Wanderer")).left(20)
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	xp = clampf(float(d.get("xp", 0.0)), 0.0, xp_needed(level))
	passive_points = maxi(0, int(d.get("passive_points", 0)))
	var cdef := class_def()
	allocated = [cdef.passive_start]
	for id in d.get("allocated", []):
		if str(id) == cdef.passive_start:
			continue
		if DB.passive_tree.node(str(id)) != null:
			allocated.append(str(id))
		else:
			passive_points += 1
			notes.append("unknown passive %s refunded" % id)
	skill_bar = []
	var starting := Array(cdef.starting_skills)
	var saved_bar: Array = d.get("skill_bar", starting)
	for i in BAR_SIZE:
		var sid := str(saved_bar[i]) if i < saved_bar.size() else ""
		if DB.skill(sid) == null:
			if sid != "":
				notes.append("unknown skill %s replaced" % sid)
			sid = starting[i] if i < starting.size() else ""
		skill_bar.append(sid)
	supports = []
	var saved_sup: Array = d.get("supports", [])
	for i in BAR_SIZE:
		var list: Array = []
		for sid in (saved_sup[i] if i < saved_sup.size() and saved_sup[i] is Array else []):
			if DB.supports.has(str(sid)):
				list.append(str(sid))
			else:
				notes.append("unknown support %s removed" % sid)
		supports.append(list)
	inventory = Inventory.new()
	inventory.changed.connect(_on_inventory_changed)
	inventory.character_level = level
	notes.append_array(inventory.load_dict(d.get("inventory", {})))
	stash = Inventory.new()
	notes.append_array(stash.load_dict(d.get("stash", {})))
	for it in inventory.overflow + stash.overflow:
		if not stash.add(it):
			notes.append("no room for %s anywhere, dropped" % it.base_id)
	inventory.overflow.clear()
	stash.overflow.clear()
	unlocked_areas = []
	for a in d.get("unlocked_areas", ["hub"]):
		if SceneRouter.AREAS.has(str(a)):
			unlocked_areas.append(str(a))
		else:
			notes.append("unknown area %s removed" % a)
	if not unlocked_areas.has("hub"):
		unlocked_areas.insert(0, "hub")
	current_area = str(d.get("area", "hub"))
	if not unlocked_areas.has(current_area):
		current_area = "hub"
	spawn_point = str(d.get("spawn", "default"))
	playtime = maxf(0.0, float(d.get("playtime", 0.0)))
	world = new_world()
	var w: Dictionary = d.get("world", {})
	for group in ["bosses_defeated", "counters"]:
		if w.get(group) is Dictionary:
			for k in w[group]:
				(world[group] as Dictionary)[str(k)] = maxi(0, int(w[group][k]))  # JSON numbers come back as floats
	if w.get("areas_visited") is Array:
		world["areas_visited"] = []
		for a in w["areas_visited"]:
			(world["areas_visited"] as Array).append(str(a))
	# VS-01s: flags (only true ones), waypoints (known areas, hub always), quest items (known ids)
	if w.get("flags") is Dictionary:
		for k in w["flags"]:
			if bool(w["flags"][k]):
				(world["flags"] as Dictionary)[str(k)] = true
	if w.get("waypoints") is Array:
		for a in w["waypoints"]:
			var id := str(a)
			if not SceneRouter.AREAS.has(id):
				notes.append("unknown waypoint %s dropped" % id)
			elif not (world["waypoints"] as Array).has(id):
				(world["waypoints"] as Array).append(id)
	if w.get("quest_items") is Array:
		for a in w["quest_items"]:
			var id := str(a)
			if not DB.quest_items.has(id):
				notes.append("unknown quest item %s dropped" % id)
			elif not (world["quest_items"] as Array).has(id):
				(world["quest_items"] as Array).append(id)
	# QA-04: tutorial progress; a save from before the tutorial counts as skipped unless it is a fresh start
	var fresh := level <= 1 and (world["areas_visited"] as Array).size() <= 1
	world["tutorial"] = Tutorial.sanitize(w.get("tutorial"), not fresh)
	active = true
	rebuild_stats()
	return notes
