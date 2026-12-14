extends RefCounted
## VS-01a: authored area layouts. The hub and the crucible are built from layout markers; these tests
## read the markers (assets and targets exist) and run the three layout passes on a stub area to check
## what gets built: props with colliders, floors, spawn points, portals (with unlock rule), encounters,
## the boss and its arena seal.

var runner
var _stubs: Array = []


## An AreaBase without its full _ready (no player, UI or navigation bake): only what the layout needs.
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


func _portals(a: AreaBase) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == "portal":
			out.append(c.target_area)
	return out


func test_markers_reference_existing_content() -> void:
	for area_id in ["hub", "crucible", "fields", "mines", "ramparts", "keep"]:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		for m in lay.markers():
			n += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutFloor and not ResourceLoader.exists(LayoutNode.ENV % m.tile):
				bad.append(m.tile)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
			elif m is LayoutBoss and DB.boss(m.enemy_id) == null:
				bad.append(m.enemy_id)
		runner.check(n > 20, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		lay.free()


func test_hub_layout_builds_camp_with_one_way_out() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("hub")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_forest", "from_throne", "from_crucible", "from_fields", "waypoint"]:
		runner.check(a.spawns.has(sp), "hub spawn point " + sp)
	a.layout.apply_build(a)
	var holders := 0
	var bodies := 0
	for c in a.props.get_children():
		if c is StaticBody3D:
			bodies += 1
		elif c.get_child_count() > 0 and c.get_child(0).scene_file_path != "":
			holders += 1
	runner.check(holders >= 60, "hub props built (%d)" % holders)
	runner.check(bodies == 5, "ground + 4 bounds (%d)" % bodies)
	runner.check(is_equal_approx(a.sun.light_energy, a.layout.sun_energy), "look applied to the sun")
	a.layout_result = a.layout.apply_populate(a)
	var p := _portals(a)
	# VS acceptance: the spike's dev portals are gone; the camp's only way out is the gate to the fields
	runner.check(p.has("fields") and not p.has("forest") and not p.has("crucible") and not p.has("throne"),
		"hub portals: the fields gate only %s" % str(p))
	var kinds: Array = []
	for c in a.props.get_children():
		if c is Interactable:
			kinds.append(c.kind)
	for k in ["shrine", "stash", "trader", "smithy", "waypoint", "npc"]:
		runner.check(kinds.has(k), "hub has a " + k)
	# VS-01c: Ashfall Camp – four NPCs, the altar shrine, the barred gate, kit buildings
	var npcs: Array = []
	var shrine_look := false
	for c in a.props.get_children():
		if c is Interactable and c.kind == "npc":
			npcs.append(c.npc_id)
		if c is Interactable and c.kind == "shrine":
			for m in c.get_children():
				if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Village_Shrine_Altar.glb"):
					shrine_look = true
	for id in ["captain_marr", "hesk", "tamsin", "caddoc"]:
		runner.check(npcs.has(id), "camp NPC " + id)
	runner.check(shrine_look, "the shrine is the chapel altar (LayoutPoint.model)")
	var doors: Array = a.layout_result.get("doors", [])
	runner.check(doors.size() == 1 and (doors[0] as Door).is_open, "the camp gate is an open door")
	runner.check(_portals(a).has("fields"), "the gate road leads to the Cinder Fields")
	var names: Array = []
	for c in a.props.get_children():
		names.append(String(c.name))
	for piece in ["Village_Chapel_Ruin", "Village_Smithy", "Village_Tent_Command", "Village_Wagon_Trader",
			"Village_Palisade_Gate", "Village_Palisade"]:
		runner.check(names.any(func(n: String) -> bool: return n.begins_with(piece)), "camp builds " + piece)
	GameState.unlocked_areas.append("throne")
	var b := _stub("hub")
	b.layout.apply_build(b)
	b.layout.apply_populate(b)
	runner.check(not _portals(b).has("throne"), "an old save with the throne unlocked gets no throne portal either")
	await _cleanup()


func test_crucible_layout_spawns_encounters_boss_and_seal() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("crucible")
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var enc: Dictionary = res["encounters"]
	runner.check(enc.get("lane_a", []).size() == 4 and enc.get("lane_b", []).size() == 5, "lane packs 4 + 5")
	runner.check(enc.get("elite_guard", []).size() == 2, "two elite guards")
	var elite: Array = enc.get("elite", [])
	runner.check(elite.size() == 1 and elite[0].rarity == Enemy.Rarity.RARE, "one rare elite")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and bosses[0] is Boss, "the Abbot spawns on the boss controller")
	if bosses.size() == 1:
		runner.check(bosses[0].area_level == a.area_level + 1, "boss level = area level + 1")
		runner.check(a._seal_boss == bosses[0] and is_equal_approx(a._seal_at.z, -8.4), "arena seal bound to the boss")
	var kinds: Array = []
	for c in a.props.get_children():
		if c is Interactable:
			kinds.append(c.kind)
	runner.check(kinds.has("chest") and kinds.has("smithy") and kinds.has("shrine") and kinds.has("portal"), "camp and chest points %s" % str(kinds))
	await _cleanup()


## VS-01d: the Cinder Fields – exits, Hollowbrook (waypoint, bell, event with three waves), ten packs.
func test_fields_layout_builds_road_village_and_bell_event() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("fields")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_camp", "from_forest", "from_mines", "from_ramparts", "waypoint"]:
		runner.check(a.spawns.has(sp), "fields spawn point " + sp)
	a.layout.apply_build(a)
	var holders := 0
	for c in a.props.get_children():
		if not (c is StaticBody3D) and c.get_child_count() > 0 and c.get_child(0).scene_file_path != "":
			holders += 1
	runner.check(holders >= 250, "fields props built (%d)" % holders)
	var res := a.layout.apply_populate(a)
	var p := _portals(a)
	runner.check(p.has("hub") and p.has("forest") and p.has("mines") and p.has("ramparts"),
		"exits to the camp, the forest, the mines and the ramparts %s" % str(p))
	var kinds: Array = []
	var bell := false
	for c in a.props.get_children():
		if c is Interactable:
			kinds.append(c.kind)
			if c.kind == "switch" and c.style == "bell" and c.flag == "fields_bell_rung":
				bell = true
	runner.check(kinds.has("waypoint"), "Hollowbrook waypoint")
	runner.check(kinds.count("chest") >= 2, "farmstead chests (%d)" % kinds.count("chest"))
	runner.check(bell, "the warning bell sets fields_bell_rung")
	var ev: AreaEvent = res["events"].get("warning_bell")
	runner.check(ev != null and ev.start_flag == "fields_bell_rung", "the Warning Bell event waits for the bell")
	if ev != null:
		runner.check(ev.waves.size() == 6, "three waves from two pyres each (%d)" % ev.waves.size())
	var enemies := 0
	for id in res["encounters"]:
		if not String(id).begins_with("bell_wave"):
			enemies += (res["encounters"][id] as Array).size()
	runner.check(enemies >= 45 and enemies <= 55, "about fifty monsters in packs (%d)" % enemies)
	runner.check(res["hazards"].size() >= 1, "the burning barn is a hazard")
	await _cleanup()


## VS-01e: the Smoldering Mines – walls, the two levers and the iron gate, the ambush, the pit, the boss.
func test_mines_layout_builds_dungeon_levers_gate_and_boss() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("mines")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_fields", "waypoint"]:
		runner.check(a.spawns.has(sp), "mines spawn point " + sp)
	a.layout.apply_build(a)
	var walls := 0
	for c in a.props.get_children():
		if c.get_child_count() > 0 and c.get_child(0).scene_file_path.ends_with("ENV_Mine_Wall.glb"):
			walls += 1
	runner.check(walls >= 80, "the chambers are walled (%d Mine_Wall)" % walls)
	var res := a.layout.apply_populate(a)
	runner.check(_portals(a).has("fields"), "the way back to the fields")
	var levers: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == "switch" and c.style == "lever":
			levers.append(c.flag)
	runner.check(levers.has("mines_lever_a") and levers.has("mines_lever_b"), "two levers %s" % str(levers))
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1 and not (doors[0] as Door).is_open, "the flooded gate starts shut")
	if doors.size() == 1:
		GameState.set_flag("mines_lever_a")
		runner.check(not (doors[0] as Door).conditions_met(), "one lever is not enough")
		GameState.set_flag("mines_lever_b")
		runner.check((doors[0] as Door).conditions_met(), "both levers open the gate")
	var ev: AreaEvent = res["events"].get("shaft_ambush")
	runner.check(ev != null and ev.start_flag == "" and ev.waves.size() == 2, "the shaft ambush wakes on entry (2 waves)")
	runner.check(res["hazards"].size() >= 3, "burning ground in the ember pit (%d)" % res["hazards"].size())
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and bosses[0] is Boss and bosses[0].def.enemy_id == "slag_overseer",
		"the Slag Overseer waits in the forge")
	if bosses.size() == 1:
		runner.check(bosses[0].phases.size() == 2, "two phases")
		runner.check(bosses[0].area_level == a.area_level + 1, "boss level = area level + 1")
	var enemies := 0
	for id in res["encounters"]:
		enemies += (res["encounters"][id] as Array).size()
	runner.check(enemies >= 18 and enemies <= 30, "packs in the chambers (%d)" % enemies)
	await _cleanup()


## VS-01f: the Broken Ramparts – fortress walls, magic in every pack, three named Knight-Captains whose
## deaths unlock the beacon, and the inner gate that needs the beacon's fire and the Keep Sigil.
func test_ramparts_layout_builds_courts_captains_beacon_and_inner_gate() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("ramparts")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_fields", "waypoint", "from_keep"]:
		runner.check(a.spawns.has(sp), "ramparts spawn point " + sp)
	a.layout.apply_build(a)
	var walls := 0
	for c in a.props.get_children():
		if c.get_child_count() > 0 and c.get_child(0).scene_file_path.contains("ENV_Fort_"):
			walls += 1
	runner.check(walls >= 40, "fortress walls, towers and gatehouses (%d)" % walls)
	var res := a.layout.apply_populate(a)
	runner.check(_portals(a).has("fields"), "the way back to the fields")
	var encs: Dictionary = res["encounters"]
	for id in encs:
		if str(id).begins_with("captain_") and not str(id).ends_with("_guard"):
			continue
		var magic := 0
		for e: Enemy in encs[id]:
			if e.rarity >= Enemy.Rarity.MAGIC:
				magic += 1
		runner.check(magic >= 1, "pack %s has a magic monster" % id)
	var captains: Array = []
	for i in 3:
		var grp: Array = encs.get("captain_%d" % (i + 1), [])
		runner.check(grp.size() == 1, "captain %d placed" % (i + 1))
		if grp.size() == 1:
			var cap: Enemy = grp[0]
			captains.append(cap)
			runner.check(cap.def.enemy_id == "ashbound_knight" and cap.rarity == Enemy.Rarity.RARE,
				"captain %d is a rare Ashbound Knight" % (i + 1))
			runner.check(cap.elite_mods.size() == 3, "captain %d has an extra modifier (%d)" % [i + 1, cap.elite_mods.size()])
			runner.check(cap.unique_name != "" and cap.elite_name() == cap.unique_name, "captain %d named %s" % [i + 1, cap.unique_name])
	var beacon: Interactable = null
	for c in a.props.get_children():
		if c is Interactable and c.kind == "switch" and c.style == "beacon":
			beacon = c
	runner.check(beacon != null and beacon.flag == "ramparts_beacon_lit", "the beacon")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1 and not (doors[0] as Door).is_open, "the inner gate starts shut")
	if beacon != null and captains.size() == 3:
		runner.check(not beacon.requirement_met(), "the beacon is sealed while the captains live")
		for i in 2:
			captains[i].combatant.apply_damage(captains[i].combatant.life + 1.0, "physical", null)
		await runner.get_tree().process_frame
		runner.check(GameState.has_flag("ramparts_captain_1") and not beacon.requirement_met(),
			"two captains are not enough")
		captains[2].combatant.apply_damage(captains[2].combatant.life + 1.0, "physical", null)
		await runner.get_tree().process_frame
		runner.check(beacon.requirement_met(), "all three captains unlock the beacon")
	if doors.size() == 1:
		GameState.set_flag("ramparts_beacon_lit")
		runner.check(not (doors[0] as Door).conditions_met(), "the beacon alone does not open the gate")
		GameState.give_quest_item("keep_sigil")
		runner.check((doors[0] as Door).conditions_met(), "beacon + Keep Sigil open the inner gate")
	await _cleanup()


## VS-01f: the camera fade uses alpha copies of the occluder's materials (Compatibility renderer).
func test_occluder_fade_material_is_cached_alpha_copy() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.4, 0.3)
	var f := IsoCameraRig.faded_material(m, 0.25) as StandardMaterial3D
	runner.check(f != null and f != m, "a copy")
	runner.check(f.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and is_equal_approx(f.albedo_color.a, 0.25), "alpha blended")
	runner.check(IsoCameraRig.faded_material(m, 0.25) == f, "cached")
	runner.check(is_equal_approx(m.albedo_color.a, 1.0), "the original is untouched")


## VS-01g: the Ashen Keep – gate court, approach hall, the Ash King's throne hall with his statues.
func test_keep_layout_builds_halls_statues_and_ash_king() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("keep")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_ramparts", "waypoint"]:
		runner.check(a.spawns.has(sp), "keep spawn point " + sp)
	a.layout.apply_build(a)
	var statues := 0
	for c in a.props.get_children():
		if c.get_child_count() > 0 and c.get_child(0).scene_file_path.ends_with("PROP_AshKingStatue_HQ.glb"):
			statues += 1
	runner.check(statues == 2, "two statues of the King (registry hero prop, %d)" % statues)
	var res := a.layout.apply_populate(a)
	runner.check(_portals(a).has("ramparts"), "the way back to the ramparts")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and bosses[0] is Boss and bosses[0].def.enemy_id == "ash_king", "the Ash King")
	if bosses.size() == 1:
		runner.check(bosses[0].phases.size() == 3, "three phases")
		runner.check(bosses[0].area_level == a.area_level + 1, "boss level = area level + 1")
	var enemies := 0
	for id in res["encounters"]:
		enemies += (res["encounters"][id] as Array).size()
	runner.check(enemies >= 8 and enemies <= 14, "the King's guard in the hall (%d)" % enemies)
	await _cleanup()


## VS-01g: the ramparts' inner gate leads on to the keep.
func test_ramparts_inner_gate_leads_to_keep() -> void:
	GameState.new_character("warden", "Layout")
	var a := _stub("ramparts")
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	runner.check(_portals(a).has("keep"), "a portal to the keep behind the inner gate")
	await _cleanup()
