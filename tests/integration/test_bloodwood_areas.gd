extends RefCounted
## FP-09e: the first Bloodwood areas and the way in.
## - Ashfall Camp's east road: a portal to Thornwatch that stays shut until ash_king_defeated;
## - Thornwatch (hub II): two gates, the services, the shrine, Grovekeeper Seren and Old Tamsin;
## - the Bleeding Glade: about fifty Bloodwood monsters in packs, the Bloodbloom event (three waves round
##   the pod, then a pod you can burn), the sap pools (blight hazards), the logging camp and warden chests;
## - routing: both areas are Region II (death sends the player to Thornwatch, not Ashfall Camp), and
##   Thornwatch is a safe hub for the music.

var runner
var _stubs: Array = []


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
	for f in ["ash_king_defeated", "glade_bloodbloom", "glade_bloodbloom_burned"]:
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
	for area_id in ["thornwatch", "glade"]:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		for m in lay.markers():
			n += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutNPC and DB.npc(m.npc_id) == null:
				bad.append("npc " + m.npc_id)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
		runner.check(n > 100, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		lay.free()


func test_east_road_opens_after_the_ash_king() -> void:
	GameState.new_character("warden", "EastRoad")
	var a := _stub("hub")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_thornwatch"), "camp spawn from_thornwatch")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var road: Interactable = null
	for p in _interactables(a, "portal"):
		if p.target_area == "thornwatch":
			road = p
	runner.check(road != null, "the camp has an east-road portal to Thornwatch")
	if road != null:
		runner.check(road.target_spawn == "from_camp", "it lands at Thornwatch's camp gate")
		runner.check(not road.requirement_met(), "shut while the Ash King lives")
		runner.check(road.locked_text.contains("Ash King"), "says why")
		GameState.set_flag("ash_king_defeated", true)
		runner.check(road.requirement_met(), "open once the Ash King has fallen")
	await _cleanup()


func test_thornwatch_is_hub_two() -> void:
	GameState.new_character("warden", "Thornwatch")
	var a := _stub("thornwatch")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_camp", "from_glade", "waypoint"]:
		runner.check(a.spawns.has(sp), "thornwatch spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["hub", "from_thornwatch"]) and targets.has(["glade", "from_thornwatch"]),
		"gates to the camp and the Glade %s" % str(targets))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "thornwatch has a " + k)
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("seren") and npcs.has("tamsin"), "Grovekeeper Seren and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty(), "no monsters in the outpost")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 3, "three palisade gates, the coast road's among them (FP-10d) (%d)" % doors.size())
	runner.check(SceneRouter.is_hub("thornwatch") and SceneRouter.hub_of("glade") == "thornwatch"
		and SceneRouter.hub_of("fields") == "hub", "Region II wakes the dead at Thornwatch")
	runner.check(Music.AMBIENCE.get("thornwatch") == "canopy" and Music.AMBIENCE.get("glade") == "canopy",
		"the canopy ambience")
	await _cleanup()


func test_glade_packs_bloodbloom_and_sap() -> void:
	GameState.new_character("warden", "Glade")
	var a := _stub("glade")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_thornwatch", "from_rotmire", "from_hollow_root", "waypoint"]:
		runner.check(a.spawns.has(sp), "glade spawn point " + sp)
	a.layout.apply_build(a)
	var holders := 0
	for c in a.props.get_children():
		if not (c is StaticBody3D) and c.get_child_count() > 0 and c.get_child(0).scene_file_path != "":
			holders += 1
	runner.check(holders >= 250, "glade props built (%d)" % holders)
	var res := a.layout.apply_populate(a)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append(x.target_area)
	p.sort()
	runner.check(p == ["hollow_root", "rotmire", "thornwatch"], "ways to Thornwatch, the Rotmire, the Hollow Root %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1, "the Bloodbloom waypoint")
	runner.check(_interactables(a, "chest").size() >= 2, "logging camp and warden chests")
	runner.check(_interactables(a, "sign").size() >= 2, "lore signs")
	var enemies := 0
	var kinds := {}
	for id in res["encounters"]:
		if String(id).begins_with("bloom_wave"):
			continue
		for e in res["encounters"][id]:
			enemies += 1
			kinds[(e as Enemy).def.enemy_id] = true
	runner.check(enemies >= 45 and enemies <= 55, "about fifty monsters in packs (%d)" % enemies)
	for id in ["thornling", "briar_spitter", "blood_ravager", "rootbound_druid"]:
		runner.check(kinds.has(id), "the Glade has %s" % id)
	var ev: AreaEvent = res["events"].get("glade_bloodbloom")
	runner.check(ev != null and ev.start_flag == "", "the Bloodbloom starts when the player comes close")
	if ev != null:
		runner.check(ev.waves.size() == 6, "three waves from two roots each (%d)" % ev.waves.size())
	var burn: Interactable = null
	for s in _interactables(a, "switch"):
		if s.flag == "glade_bloodbloom_burned":
			burn = s
	runner.check(burn != null, "the pod can be burned")
	if burn != null:
		runner.check(not burn.requirement_met(), "not while its guardians live")
		GameState.set_flag("glade_bloodbloom", true)
		runner.check(burn.requirement_met(), "once the event is won")
	var blight := 0
	for h in res["hazards"]:
		if (h as Hazard).kind == "blight":
			blight += 1
	runner.check(blight == 3, "three sap pools of blight (%d)" % blight)
	await _cleanup()
