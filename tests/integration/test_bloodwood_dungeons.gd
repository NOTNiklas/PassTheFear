extends RefCounted
## FP-09f: the Rotmire and the Hollow Root.
## - the Rotmire: three cleansing lanterns, each withering the blight mires that share its flag and thinning
##   the fog; together they open the thorn gate of the Mire Matron's island; she drops the Heartwood Ember;
## - the Hollow Root: two heart sacs open the Sphincter; the nursery ambush; Gnarlmaw in the Gorging Hall
##   drops the Thornheart Seed and opens a way back to Thornwatch;
## - routing: both are Region II (Thornwatch respawn) with their own ambience.

var runner
var _stubs: Array = []
const FLAGS := ["rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north", "rotmire_matron_defeated",
	"hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated"]


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for f in FLAGS:
		GameState.set_flag(f, false)
	await _frames(2)


func _layout_of(area_id: String) -> AreaLayout:
	var scene: Node = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	scene.remove_child(lay)
	scene.free()
	return lay


func _stub(area_id: String) -> StubArea:
	var a := StubArea.new()
	a.area_id = area_id
	a.area_level = SceneRouter.area_level(area_id)
	runner.add_child(a)
	_stubs.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var lay := _layout_of(area_id)
	a.add_child(lay)
	a.layout = lay
	return a


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind:
			out.append(c)
	return out


func test_markers_reference_existing_content() -> void:
	for area_id in ["rotmire", "hollow_root"]:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		for m in lay.markers():
			n += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
			elif m is LayoutBoss and (DB.enemy(m.enemy_id) == null or DB.quest_item(m.drop_quest_item) == null):
				bad.append("boss " + m.enemy_id)
		runner.check(n > 100, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		lay.free()
	for id in ["rotmire", "hollow_root"]:
		runner.check(SceneRouter.hub_of(id) == "thornwatch" and not SceneRouter.is_hub(id), "%s respawns at Thornwatch" % id)
		runner.check(Music.AMBIENCE.has(id), "%s has an ambience bed" % id)


func test_rotmire_lanterns_open_the_matron() -> void:
	GameState.new_character("warden", "Rotmire")
	var a := _stub("rotmire")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_glade", "waypoint"]:
		runner.check(a.spawns.has(sp), "rotmire spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["glade", "from_rotmire"]], "the way back to the Glade %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1,
		"waypoint and shrine")
	var lanterns := 0
	for s in _interactables(a, "switch"):
		if String(s.flag).begins_with("rotmire_lantern_"):
			lanterns += 1
	runner.check(lanterns == 3, "three cleansing lanterns (%d)" % lanterns)
	var tied := 0
	var free_mires := 0
	for h: Hazard in res["hazards"]:
		if h.kind != "blight":
			continue
		if FLAGS.slice(0, 3).has(h.off_flag):
			tied += 1
		else:
			free_mires += 1
	runner.check(tied == 9, "three mires per lantern (%d)" % tied)
	runner.check(free_mires >= 3, "deep-bog mires that never wither (%d)" % free_mires)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one thorn gate (%d)" % doors.size())
	var matron: Array = res["encounters"].get("mire_matron", [])
	runner.check(matron.size() == 1 and (matron[0] as Enemy).rarity == 2, "the Mire Matron is a named rare")
	var enemies := 0
	for id in res["encounters"]:
		enemies += (res["encounters"][id] as Array).size()
	runner.check(enemies >= 40 and enemies <= 60, "about fifty monsters (%d)" % enemies)
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(not gate.is_open, "the thorns hold while the lanterns are dark")
		GameState.set_flag("rotmire_lantern_west", true)
		GameState.set_flag("rotmire_lantern_east", true)
		await _frames(1)
		runner.check(not gate.is_open, "two lanterns are not enough")
		var west_off := true
		for h: Hazard in res["hazards"]:
			if h.off_flag == "rotmire_lantern_west" and h.active:
				west_off = false
		runner.check(west_off, "the west lantern withered its mires")
		GameState.set_flag("rotmire_lantern_north", true)
		await _frames(2)
		runner.check(gate.is_open, "the third lantern opens the thorn gate")
	# the Matron drops the Heartwood Ember where she falls
	if matron.size() == 1:
		var m := matron[0] as Enemy
		m.defeated.emit(m)
		await _frames(1)
		runner.check(GameState.has_flag("rotmire_matron_defeated"), "her defeat is remembered")
		runner.check(_interactables(a, "quest_item").size() == 1, "she leaves the Heartwood Ember")
	await _cleanup()


func test_rotmire_fog_thins_per_lantern() -> void:
	var r: AreaBase = load("res://scripts/world/rotmire.gd").new()
	r.set("_base_fog", 0.03)
	runner.check(is_equal_approx(r.call("fog_for", 0), 0.03) and is_equal_approx(r.call("fog_for", 3), 0.012),
		"fog: 0.03 dark → 0.012 with three lanterns")
	r.free()


func test_hollow_root_sacs_sphincter_and_gnarlmaw() -> void:
	GameState.new_character("warden", "HollowRoot")
	var a := _stub("hollow_root")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_glade", "waypoint"]:
		runner.check(a.spawns.has(sp), "hollow root spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var sacs := 0
	for s in _interactables(a, "switch"):
		if String(s.flag).begins_with("hollow_sac_"):
			sacs += 1
	runner.check(sacs == 2, "two heart sacs (%d)" % sacs)
	var ev: AreaEvent = res["events"].get("hollow_nursery")
	runner.check(ev != null and ev.waves.size() == 2, "the spore nursery ambush")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "gnarlmaw", "Gnarlmaw waits in the hall")
	var blight := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "blight":
			blight += 1
	runner.check(blight >= 4, "spore mire and sap pools (%d)" % blight)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "the Sphincter")
	if doors.size() == 1:
		var gate := doors[0] as Door
		GameState.set_flag("hollow_sac_a", true)
		await _frames(1)
		runner.check(not gate.is_open, "one sac is not enough")
		GameState.set_flag("hollow_sac_b", true)
		await _frames(2)
		runner.check(gate.is_open, "both sacs burst open the Sphincter")
	if bosses.size() == 1:
		var g := bosses[0] as Enemy
		g.defeated.emit(g)
		await _frames(1)
		runner.check(GameState.has_flag("gnarlmaw_defeated"), "Gnarlmaw's defeat is remembered")
		runner.check(_interactables(a, "quest_item").size() == 1, "it leaves the Thornheart Seed")
	await _cleanup()
