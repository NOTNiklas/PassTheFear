extends RefCounted
## VS-01s region systems:
## - world flags, waypoints and the quest bag, with a save round trip;
## - the quest flow with giver and turn-in NPCs and the objective types talk, interact, event, item;
## - every new layout marker on a stub area (ground, gate, waypoint, switch, quest item, sign,
##   locked portal, NPC, pack encounter, event with waves, hazard);
## - gates opening on their flags with the navigation link, switches, events, hazards, the dialogue
##   and waypoint panels, and the batcher leaving animated models alone.

const SLOT := 96
const TEMP_QUESTS := ["q_vs_test_a", "q_vs_test_b"]

var runner
var _nodes: Array = []
var _prev_slot := 0


## An AreaBase without its full _ready: only what the layout passes need.
class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT  # switches, waypoints and events save the game
	GameState.new_character("warden", "Region")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for id in TEMP_QUESTS:
		DB.quests.erase(id)
	QuestManager.reset()
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub(area_id: String = "crucible") -> StubArea:
	var a := StubArea.new()
	a.area_id = area_id
	a.area_level = 3
	runner.add_child(a)
	_nodes.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	return a


func _quest(id: String, giver: String, turn_in: String, objectives: Array, prereq: Array = []) -> QuestDefinition:
	var q := QuestDefinition.new()
	q.quest_id = id
	q.display_name = "Test " + id
	q.description = "A test quest."
	q.giver = giver
	q.turn_in = turn_in
	q.objectives = objectives
	q.prerequisites = PackedStringArray(prereq)
	q.reward_xp = 50.0
	DB.quests[id] = q
	return q


func _marker(parent: Node, m: LayoutNode, pos: Vector3, rot_y: float = 0.0) -> LayoutNode:
	parent.add_child(m)
	m.position = pos
	m.rotation.y = rot_y
	return m


# ----------------------------------------------------------------- data
func test_region_data_is_complete() -> void:
	for id in ["captain_marr", "hesk", "tamsin", "caddoc"]:
		var d := DB.npc(id)
		runner.check(d != null and d.display_name != "" and d.greeting != "", "npc %s defined" % id)
		if d != null:
			runner.check(DB.class_def(d.look_class) != null, "npc %s wears an existing class model" % id)
	var sigil := DB.quest_item("keep_sigil")
	runner.check(sigil != null and sigil.display_name == "Keep Sigil", "the Keep Sigil is a quest item")
	if sigil != null:
		runner.check(ResourceLoader.exists(LayoutNode.ENV % sigil.model), "quest item model exists")
	for m in StaticBatcher.ANIMATED:
		runner.check(ResourceLoader.exists("res://assets/environment/%s.glb" % m), "interactive model " + m)
	for g in GroundKit.MATERIALS:
		var mat := GroundKit.material(g)
		runner.check(mat.shader != null and mat.get_shader_parameter("albedo_tex") != null
			and mat.get_shader_parameter("normal_tex") != null and mat.get_shader_parameter("macro_tex") != null,
			"ground material " + g)
		if GroundKit.MATERIALS[g].has("emission"):
			runner.check(mat.get_shader_parameter("emission_tex") != null, "ground %s glows" % g)
	runner.check(GroundKit.material("no_such_ground") == GroundKit.material("no_such_ground"), "unknown ground is cached")
	for s in ["bell", "lever", "gate", "waypoint", "beacon"]:
		runner.check(Sfx.has_sound(s), "sound " + s)


# ----------------------------------------------------------------- world state
func test_world_flags_waypoints_and_quest_bag_round_trip() -> void:
	await _begin()
	var seen: Array = []
	var cb := func(f: String, on: bool): seen.append([f, on])
	EventBus.world_flag_changed.connect(cb)
	runner.check(not GameState.has_flag("vs_lever"), "flag starts clear")
	GameState.set_flag("vs_lever")
	GameState.set_flag("vs_lever")  # no second signal
	runner.check(GameState.has_flag("vs_lever") and seen == [["vs_lever", true]], "flag set once %s" % str(seen))
	GameState.set_flag("vs_temp")
	GameState.set_flag("vs_temp", false)
	runner.check(not GameState.has_flag("vs_temp") and seen.size() == 3, "flag cleared")
	runner.check(GameState.has_flag(""), "empty flag = no requirement")
	EventBus.world_flag_changed.disconnect(cb)
	runner.check(GameState.has_waypoint("hub"), "the camp waypoint is known from the start")
	runner.check(GameState.discover_waypoint("forest") and not GameState.discover_waypoint("forest"), "waypoint discovered once")
	runner.check(not GameState.discover_waypoint("no_such_area"), "unknown area is not a waypoint")
	runner.check(GameState.give_quest_item("keep_sigil") and GameState.has_quest_item("keep_sigil"), "sigil in the bag")
	runner.check(not GameState.give_quest_item("keep_sigil"), "no duplicate quest items")
	runner.check(not GameState.give_quest_item("no_such_item"), "unknown quest item refused")
	var d := GameState.to_dict()
	var json: Dictionary = JSON.parse_string(JSON.stringify(d))
	json["world"]["waypoints"].append("atlantis")
	json["world"]["quest_items"].append("lost_relic")
	json["world"]["flags"]["vs_false"] = false
	GameState.new_character("warden", "Other")
	runner.check(not GameState.has_flag("vs_lever") and not GameState.has_quest_item("keep_sigil"), "new character has a clean world")
	var notes := GameState.load_dict(json)
	runner.check(GameState.has_flag("vs_lever") and not GameState.has_flag("vs_false"), "flags restored (true ones only)")
	runner.check(GameState.has_waypoint("forest") and GameState.has_waypoint("hub") and not GameState.has_waypoint("atlantis"),
		"waypoints restored, unknown dropped")
	runner.check(GameState.has_quest_item("keep_sigil") and not GameState.has_quest_item("lost_relic"), "quest bag restored")
	runner.check(str(notes).contains("atlantis") and str(notes).contains("lost_relic"), "unknown ids noted %s" % str(notes))
	runner.check(GameState.take_quest_item("keep_sigil") and not GameState.has_quest_item("keep_sigil"), "quest item taken")
	# a pre-VS-01s save (no flags / waypoints / bag) still loads
	var old := json.duplicate(true)
	(old["world"] as Dictionary).erase("flags")
	(old["world"] as Dictionary).erase("waypoints")
	(old["world"] as Dictionary).erase("quest_items")
	GameState.load_dict(old)
	runner.check(GameState.has_waypoint("hub") and (GameState.world["flags"] as Dictionary).is_empty(), "old save gets an empty region state")
	await _cleanup()


# ----------------------------------------------------------------- quests
func test_quest_flow_with_giver_turn_in_and_new_objectives() -> void:
	await _begin()
	_quest("q_vs_test_a", "captain_marr", "captain_marr", [
		{"id": "lever", "text": "Pull the lever", "type": "interact", "target": "vs_lever_a", "count": 1},
		{"id": "event", "text": "Hold the square", "type": "event", "target": "vs_event", "count": 1},
		{"id": "sigil", "text": "Recover the sigil", "type": "item", "target": "keep_sigil", "count": 1},
		{"id": "talk", "text": "Speak to Hesk", "type": "talk", "target": "hesk", "count": 1},
		{"id": "kill", "text": "Slay the dead", "type": "kill", "target": "any", "count": 2}])
	_quest("q_vs_test_b", "", "", [
		{"id": "reach", "text": "Reach the gate", "type": "reach", "target": "vs_gate", "count": 1}], ["q_vs_test_a"])
	QuestManager.reset()
	runner.check(QuestManager.status("q_vs_test_a") == "available", "a quest with a giver waits to be offered")
	runner.check(QuestManager.status("q_vs_test_b") == "locked", "its follow-up is locked")
	var topics := QuestManager.npc_topics("captain_marr")
	runner.check(topics.has({"quest": "q_vs_test_a", "role": "offer"}), "the giver offers it %s" % str(topics))
	GameState.set_flag("vs_lever_a")  # pulled before the quest was taken
	QuestManager.notify_talk("hesk")  # does not count while not active
	runner.check(QuestManager.accept("q_vs_test_a") and QuestManager.status("q_vs_test_a") == "active", "accepted")
	runner.check(not QuestManager.accept("q_vs_test_a"), "cannot accept twice")
	var prog: Dictionary = QuestManager.states["q_vs_test_a"]["progress"]
	runner.check(int(prog.get("lever", 0)) == 1, "lever pulled earlier counts on accept")
	runner.check(int(prog.get("talk", 0)) == 0, "talking before the quest did not count")
	GameState.set_flag("vs_event")
	runner.check(int(prog.get("event", 0)) == 1, "event flag counts")
	GameState.give_quest_item("keep_sigil")
	runner.check(int(prog.get("sigil", 0)) == 1, "quest item counts")
	QuestManager.notify_talk("hesk")
	runner.check(int(prog.get("talk", 0)) == 1, "talk counts")
	for i in 2:
		EventBus.enemy_killed.emit("skeleton", Vector3.ZERO, 1.0, false)
	runner.check(QuestManager.status("q_vs_test_a") == "ready", "all objectives done: ready to hand in")
	runner.check(str(QuestManager.objective_text("q_vs_test_a")).contains("Return to Captain Ysolde Marr"), "log says where to return")
	runner.check(QuestManager.tracked_quests().has("q_vs_test_a") and not QuestManager.active_quests().has("q_vs_test_a"),
		"ready quests are tracked but take no progress")
	runner.check(QuestManager.npc_topics("captain_marr").has({"quest": "q_vs_test_a", "role": "turn_in"}), "turn-in topic")
	# a save between "ready" and the turn-in keeps the state
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	runner.check(QuestManager.status("q_vs_test_a") == "ready", "ready survives a save round trip")
	var xp_before := GameState.xp + GameState.level * 100000.0
	runner.check(QuestManager.turn_in("q_vs_test_a") and QuestManager.is_done("q_vs_test_a"), "handed in")
	runner.check(GameState.xp + GameState.level * 100000.0 > xp_before, "reward paid on turn-in")
	runner.check(QuestManager.status("q_vs_test_b") == "active", "follow-up without a giver starts by itself")
	QuestManager.notify_reach("vs_gate")
	runner.check(QuestManager.is_done("q_vs_test_b"), "a quest without turn-in NPC completes at once")
	runner.check(QuestManager.npc_topics("captain_marr").has({"quest": "q_vs_test_a", "role": "done"}), "done topic")
	await _cleanup()


func test_dialogue_and_waypoint_panels() -> void:
	await _begin()
	_quest("q_vs_test_a", "caddoc", "caddoc", [
		{"id": "talk", "text": "Speak to Tamsin", "type": "talk", "target": "tamsin", "count": 1}])
	QuestManager.reset()
	var dlg := DialoguePanel.new()
	runner.add_child(dlg)
	_nodes.append(dlg)
	dlg.open("caddoc")
	runner.check(dlg.visible and dlg._name.text == "Brother Caddoc", "dialogue opens with the NPC name")
	var labels := dlg.show_home()
	runner.check(labels.has("[!] Test q_vs_test_a"), "offer topic shown %s" % str(labels))
	dlg.show_offer("q_vs_test_a")
	dlg.accept("q_vs_test_a")
	runner.check(QuestManager.status("q_vs_test_a") == "active", "accepted through the dialogue")
	QuestManager.notify_talk("tamsin")
	labels = dlg.show_home()
	runner.check(labels.has("[?] Test q_vs_test_a"), "turn-in topic shown %s" % str(labels))
	dlg.complete("q_vs_test_a")
	runner.check(QuestManager.is_done("q_vs_test_a"), "completed through the dialogue")
	dlg.close()
	runner.check(not dlg.visible, "dialogue closes")
	GameState.discover_waypoint("throne")
	GameState.discover_waypoint("forest")
	var dest := WaypointPanel.destinations()
	runner.check(dest == ["hub", "forest", "throne"], "waypoints listed in area order %s" % str(dest))
	var wp := WaypointPanel.new()
	runner.add_child(wp)
	_nodes.append(wp)
	wp.open()
	await _frames(1)
	runner.check(wp._list.get_child_count() == 3, "one travel button per discovered waypoint")
	wp.close()
	await _cleanup()


# ----------------------------------------------------------------- layout markers on a stub area
func _region_layout() -> AreaLayout:
	var lay := AreaLayout.new()
	lay.name = "Layout"
	lay.ground_size = Vector2(80, 80)
	lay.bounds = Rect2(-38, -38, 76, 76)
	var g := LayoutGround.new()
	g.ground = "ash"
	g.size = Vector2(60, 60)
	_marker(lay, g, Vector3.ZERO)
	var road := LayoutGround.new()
	road.ground = "road"
	road.size = Vector2(6, 60)
	road.layer = 1
	_marker(lay, road, Vector3.ZERO)
	var gate := LayoutDoor.new()
	gate.model = LayoutDoor.Model.IRON
	gate.flags = ["vs_gate_lever"]
	gate.locked_text = "Iron bars block the way."
	_marker(lay, gate, Vector3(0, 0, -20))
	var wp := LayoutPoint.new()
	wp.kind = LayoutPoint.Kind.WAYPOINT
	_marker(lay, wp, Vector3(10, 0, 10))
	var lever := LayoutPoint.new()
	lever.kind = LayoutPoint.Kind.SWITCH
	lever.style = LayoutPoint.SwitchStyle.LEVER
	lever.flag = "vs_gate_lever"
	_marker(lay, lever, Vector3(-8, 0, 0))
	var bell := LayoutPoint.new()
	bell.kind = LayoutPoint.Kind.SWITCH
	bell.style = LayoutPoint.SwitchStyle.BELL
	bell.flag = "vs_bell"
	_marker(lay, bell, Vector3(8, 0, 0))
	var beacon := LayoutPoint.new()
	beacon.kind = LayoutPoint.Kind.SWITCH
	beacon.style = LayoutPoint.SwitchStyle.BEACON
	beacon.flag = "vs_beacon"
	_marker(lay, beacon, Vector3(14, 0, -6))
	var item := LayoutPoint.new()
	item.kind = LayoutPoint.Kind.QUEST_ITEM
	item.item_id = "keep_sigil"
	_marker(lay, item, Vector3(-12, 0, 8))
	var sign := LayoutPoint.new()
	sign.kind = LayoutPoint.Kind.SIGN
	sign.text = "Here lies the old road."
	_marker(lay, sign, Vector3(4, 0, 12))
	var portal := LayoutPoint.new()
	portal.kind = LayoutPoint.Kind.PORTAL
	portal.target_area = "throne"
	portal.requires_flag = "vs_beacon"
	portal.requires_item = "keep_sigil"
	_marker(lay, portal, Vector3(0, 0, -30))
	var npc := LayoutNPC.new()
	npc.npc_id = "captain_marr"
	_marker(lay, npc, Vector3(-4, 0, 14), PI)
	var pack := LayoutEncounter.new()
	pack.encounter_id = "elite_pack"
	pack.mode = LayoutEncounter.Mode.PACK
	pack.enemies = ["skeleton", "ghoul"]
	pack.count = 5
	pack.min_magic = 2
	pack.rare_chance = 0.0
	_marker(lay, pack, Vector3(20, 0, 20))
	var ev := LayoutEvent.new()
	ev.event_id = "vs_square"
	ev.start_flag = "vs_bell"
	ev.wave_delay = 0.0
	ev.done_text = "The square holds."
	_marker(lay, ev, Vector3(0, 0, 10))
	for i in 2:
		var w := LayoutEncounter.new()
		w.encounter_id = "wave_%d" % i
		w.enemies = ["skeleton"]
		w.count = 2 + i
		_marker(ev, w, Vector3(0, 0, 3))
	var hz := LayoutHazard.new()
	hz.size = Vector2(5, 5)
	hz.off_flag = "vs_flooded"
	_marker(lay, hz, Vector3(-20, 0, -10))
	return lay


func test_region_markers_build_on_a_stub_area() -> void:
	await _begin()
	var a := _stub()
	var lay := _region_layout()
	a.add_child(lay)
	a.layout = lay
	runner.check(lay.markers().size() == 14, "event waves are not general markers (%d)" % lay.markers().size())
	lay.apply_spawns(a)
	runner.check(a.spawns.has("waypoint") and a.spawns["waypoint"].distance_to(Vector3(10, 0, 13)) < 0.01,
		"waypoint spawn 3 m in front %s" % str(a.spawns.get("waypoint")))
	lay.apply_build(a)
	var patches := a.props.get_children().filter(func(c): return c is MeshInstance3D and c.name.begins_with("Ground_"))
	runner.check(patches.size() == 2 and patches[1].position.y > patches[0].position.y, "two ground patches, road above ash")
	var doors: Array = a.layout_result.get("doors", [])
	runner.check(doors.size() == 1 and doors[0] is Door, "gate built in the build pass")
	var door: Door = doors[0]
	runner.check(not door.is_open and door.block != null and not door.link.enabled and door.notice != null,
		"gate shut: blocking body, link off, examine prompt")
	runner.check(door._leaves.size() == 2, "gate has two leaves")
	var res := lay.apply_populate(a)
	var kinds: Array = []
	for p in res["points"]:
		kinds.append(p.kind + ("/" + p.style if p.kind == "switch" else ""))
	for k in ["waypoint", "switch/lever", "switch/bell", "switch/beacon", "quest_item", "sign", "portal"]:
		runner.check(kinds.has(k), "built " + k)
	runner.check(res["npcs"].size() == 1 and res["npcs"][0].get_node_or_null("Visual") != null, "NPC with a character model")
	runner.check(res["hazards"].size() == 1 and res["events"].has("vs_square"), "hazard and event built")
	var ev: AreaEvent = res["events"]["vs_square"]
	runner.check(ev.waves.size() == 2 and ev.state == "idle" and ev.spawned == 0, "event waits, waves not spawned")
	var pack: Array = res["encounters"].get("elite_pack", [])
	var magic := pack.filter(func(e): return e.rarity == Enemy.Rarity.MAGIC).size()
	runner.check(pack.size() == 5 and magic >= 2, "elite pack: 5 enemies, >= 2 magic (%d)" % magic)
	runner.check(res["doors"].size() == 1, "doors handed on to the result")
	# the batcher leaves interactive models alone
	StaticBatcher.batch(a)
	var lever := _find(res["points"], "switch", "lever")
	runner.check(lever != null and lever.find_child("Handle", true, false) != null, "batcher keeps the lever handle")
	runner.check(door.find_child("DoorL", true, false) != null, "batcher keeps the gate leaves")
	await _cleanup()


func _find(points: Array, kind: String, style: String = "") -> Interactable:
	for p in points:
		if is_instance_valid(p) and p is Interactable and p.kind == kind and (style == "" or p.style == style):
			return p
	return null


func test_switches_gates_portals_and_quest_items() -> void:
	await _begin()
	var a := _stub()
	var lay := _region_layout()
	a.add_child(lay)
	lay.apply_spawns(a)
	lay.apply_build(a)
	var res := lay.apply_populate(a)
	var door: Door = res["doors"][0]
	var portal := _find(res["points"], "portal")
	runner.check(not portal.requirement_met(), "portal locked (needs beacon + sigil)")
	var glow := portal.get_node("Glow") as MeshInstance3D
	var locked_col: Color = (glow.material_override as StandardMaterial3D).albedo_color
	runner.check(locked_col.r > locked_col.b, "locked portal glows red")
	var msgs: Array = []
	var cb := func(t: String, _c: Color): msgs.append(t)
	EventBus.message.connect(cb)
	var area_before := GameState.current_area
	portal.interact(null)
	runner.check(GameState.current_area == area_before and not SceneRouter.busy, "locked portal does not travel")
	door.notice.interact(null)
	runner.check(msgs.has("Iron bars block the way."), "examining the gate explains it %s" % str(msgs))
	var lever := _find(res["points"], "switch", "lever")
	lever.interact(null)
	runner.check(GameState.has_flag("vs_gate_lever"), "lever sets its flag")
	runner.check(not lever.is_in_group("interactable"), "a pulled lever offers no prompt")
	runner.check(door.is_open and door.link.enabled, "gate opens on the flag, link on")
	await _frames(2)
	runner.check(door.block == null and door.notice == null, "blocking body and prompt removed")
	await runner.get_tree().create_timer(1.6).timeout
	var leaf := door.find_child("DoorL", true, false) as Node3D
	runner.check(absf(leaf.rotation.y - Door.OPEN_ANGLE) < 0.05, "left leaf swung open (%.2f)" % leaf.rotation.y)
	var beacon := _find(res["points"], "switch", "beacon")
	beacon.interact(null)
	runner.check(beacon.find_child("Fire", true, false).visible and beacon.get_node_or_null("BeaconLight") != null, "beacon lit")
	runner.check(not portal.requirement_met(), "portal still needs the sigil")
	var item := _find(res["points"], "quest_item")
	item.interact(null)
	runner.check(GameState.has_quest_item("keep_sigil"), "sigil picked up")
	await _frames(1)
	runner.check(not is_instance_valid(item), "picked quest item removed from the world")
	runner.check(portal.requirement_met(), "portal open with beacon + sigil")
	locked_col = (glow.material_override as StandardMaterial3D).albedo_color
	runner.check(locked_col.b > locked_col.r, "unlocked portal glows blue again")
	var sign := _find(res["points"], "sign")
	sign.interact(null)
	runner.check(msgs.has("Here lies the old road."), "sign shows its text")
	EventBus.message.disconnect(cb)
	# rebuilding the area with the flags set: lever pulled, beacon lit, gate open, item gone
	var b := _stub()
	var lay2 := _region_layout()
	b.add_child(lay2)
	lay2.apply_spawns(b)
	lay2.apply_build(b)
	var res2 := lay2.apply_populate(b)
	var door2: Door = res2["doors"][0]
	runner.check(door2.is_open and door2.block == null and door2.notice == null, "gate built open (nothing blocks the bake)")
	var lever2 := _find(res2["points"], "switch", "lever")
	runner.check(lever2 != null and not lever2.is_in_group("interactable")
		and absf((lever2.find_child("Handle", true, false) as Node3D).rotation.x - 0.6) < 0.01, "lever built pulled")
	runner.check(_find(res2["points"], "quest_item") == null, "held quest item is not placed again")
	await _cleanup()


func test_event_waves_complete_and_reward() -> void:
	await _begin()
	var a := _stub()
	var lay := _region_layout()
	a.add_child(lay)
	lay.apply_spawns(a)
	lay.apply_build(a)
	var res := lay.apply_populate(a)
	var ev: AreaEvent = res["events"]["vs_square"]
	ev._physics_process(0.3)
	runner.check(ev.state == "idle", "event does not start before the bell (no player either)")
	var bell := _find(res["points"], "switch", "bell")
	bell.interact(null)
	runner.check(GameState.has_flag("vs_bell"), "bell rung")
	ev.start()  # the player would walk in; the stub area has none
	var waves_seen: Array = []
	ev.wave_started.connect(func(i: int): waves_seen.append(i))
	var chests_before := a.props.get_children().filter(func(c): return c is Interactable and c.kind == "chest").size()
	for step in 40:
		ev._physics_process(0.3)
		for e in ev.alive:
			if is_instance_valid(e) and not e.combatant.dead:
				e.combatant.apply_damage(1.0e9, "physical", null)
		await _frames(1)
		if ev.state == "done":
			break
	runner.check(waves_seen == [0, 1], "two waves in order %s" % str(waves_seen))
	runner.check(ev.spawned == 5, "2 + 3 enemies spawned (%d)" % ev.spawned)
	runner.check(ev.state == "done" and GameState.has_flag("vs_square"), "event done, flag set")
	var chests := a.props.get_children().filter(func(c): return c is Interactable and c.kind == "chest").size()
	runner.check(chests == chests_before + 1, "reward chest dropped")
	var again := AreaEvent.new()
	again.flag = "vs_square"
	a.add_child(again)
	runner.check(again.state == "done", "a won event stays won")
	await _cleanup()


func test_hazard_burns_the_player_until_put_out() -> void:
	await _begin()
	var a := _stub()
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	a.add_child(floor)
	var h := a.hazard(Vector3(5, 0, 0), Vector2(4, 4), true, "vs_flooded")
	runner.check(h.covers(a.to_global(Vector3(6.5, 0, 0))) and not h.covers(a.to_global(Vector3(7.5, 0, 0))), "round hazard covers its disc")
	runner.check(is_equal_approx(h.dps, Hazard.dps_for_level(3)), "dps scales with the area level")
	var r := a.hazard(Vector3(-5, 0, 0), Vector2(6, 2), false)
	runner.check(r.covers(a.to_global(Vector3(-2.2, 0, 0.8))) and not r.covers(a.to_global(Vector3(-5, 0, 1.2))), "rectangle covers its box")
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.global_position = a.to_global(Vector3(5, 0.02, 0))
	await _frames(3)
	h._t = 0.0
	h._physics_process(0.1)
	runner.check(p.combatant.has_status("burn"), "player standing in the embers burns")
	p.combatant.remove_status("burn")
	GameState.set_flag("vs_flooded")
	runner.check(not h.active, "flag puts the fire out")
	h._t = 0.0
	h._physics_process(0.1)
	runner.check(not p.combatant.has_status("burn"), "put-out hazard no longer burns")
	await _cleanup()


func test_waypoint_discovery_on_approach() -> void:
	await _begin()
	var a := _stub("forest")
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	a.add_child(floor)
	var wp := a.waypoint(Vector3.ZERO)
	runner.check(not GameState.has_waypoint("forest"), "forest waypoint unknown")
	runner.check(not (wp.find_child("Runes", true, false) as Node3D).visible, "runes dark until discovered")
	var p := Player.new()
	p.position = Vector3(20, 0.02, 0)  # spawn far away (the trigger would fire at the origin)
	a.actors.add_child(p)
	a.player = p
	await _frames(3)
	runner.check(not GameState.has_waypoint("forest"), "not discovered from afar")
	p.global_position = a.to_global(Vector3(4, 0.02, 0))
	await _frames(4)
	runner.check(GameState.has_waypoint("forest"), "discovered on approach")
	runner.check((wp.find_child("Runes", true, false) as Node3D).visible and wp.get_node_or_null("WaypointLight") != null,
		"runes and light on")
	await _cleanup()
