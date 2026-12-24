extends RefCounted
## FP-12c/d/e: the first City of Echoes areas and their pieces.
## - FP-12c: the clock, mirror and street-lamp switch styles (each lets stilled time run on), the ARCHIVE gate
##   (bronze leaves slide back, its veil of stilled air fades when flag and item are both met) and the Echo
##   fountain shrine;
## - FP-12d: Emberrest's north road (shut until sunswallower_defeated), Lampwick Gate (hub V: services, the
##   fountain shrine, Lamplighter Maren, Pell, Old Tamsin), the Region V routing, ambience and loading screen;
## - FP-12e: the Hollow Boulevards (stilled crossroads, the Last Parade and its lamp, the west lamp, the mirror
##   alcove) and the Stopped Quarter (three clock hands restart the quarter and open the bell court; Bellwarden
##   Ossory and his slowing aura; the Hour Key; the hidden workshop).

const SLOT := 98  # never the player's save slots
const FLAGS := ["ec_clock", "ec_mirror", "ec_lamp", "ec_archive", "sunswallower_defeated",
	"hollow_boulevards_last_parade", "hollow_boulevards_parade_lamp", "hollow_boulevards_west_lamp",
	"hollow_boulevards_alcove", "stopped_quarter_hand_west", "stopped_quarter_hand_south", "stopped_quarter_hand_east",
	"stopped_quarter_time_restarted", "stopped_quarter_ossory_defeated", "stopped_quarter_alcove"]
const AREAS := ["lampwick", "hollow_boulevards", "stopped_quarter"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class BoulevardsStub extends "res://scripts/world/hollow_boulevards.gd":
	func _ready() -> void:
		pass


class QuarterStub extends "res://scripts/world/stopped_quarter.gd":
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin(name: String) -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", name)


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for f in FLAGS:
		GameState.set_flag(f, false)
	GameState.take_quest_item("hour_key")
	GameState.save_slot = _prev_slot
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	await _frames(2)


func _layout_of(area_id: String) -> AreaLayout:
	var scene: Node = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	scene.remove_child(lay)
	scene.free()
	return lay


func _setup(a: AreaBase, area_id: String, with_layout: bool = true) -> void:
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
	if with_layout:
		var lay := _layout_of(area_id)
		a.add_child(lay)
		a.layout = lay


func _stub(area_id: String, with_layout: bool = true) -> StubArea:
	var a := StubArea.new()
	_setup(a, area_id, with_layout)
	return a


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind:
			out.append(c)
	return out


func _switch(a: AreaBase, flag: String) -> Interactable:
	for s in _interactables(a, "switch"):
		if s.flag == flag:
			return s
	return null


func _count_enemies(res: Dictionary) -> int:
	var n := 0
	for id in res["encounters"]:
		n += (res["encounters"][id] as Array).size()
	return n


## True if some monster placed in the area can rise as an echo (FP-12a).
func _has_echoes(res: Dictionary) -> bool:
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			if e.def != null and e.def.death_echo > 0.0:
				return true
	return false


func _time_fields(res: Dictionary) -> Array:
	return (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.kind == "time_slow")


# ----------------------------------------------------------------- FP-12c
func test_clock_mirror_and_lamp_switches() -> void:
	await _begin("EchoSwitches")
	var a := _stub("hollow_boulevards", false)
	for s in [LayoutPoint.SwitchStyle.CLOCK, LayoutPoint.SwitchStyle.MIRROR, LayoutPoint.SwitchStyle.LAMP]:
		runner.check(LayoutPoint.STYLES[s] in ["clock", "mirror", "lamp"], "LayoutPoint style %s" % LayoutPoint.STYLES[s])
	# the clock: gear wheels and a pendulum that run on, and the stilled time it holds lets go
	var field := a.hazard(Vector3(0, 0, -6), Vector2(6, 6), true, "ec_clock", 0.0, "time_slow")
	var clock := a.switch("clock", "ec_clock", Vector3.ZERO)
	runner.check(clock.prompt_text == "Restart the clockwork", "clock prompt")
	var model := clock.get_node_or_null("Model") as Node3D
	runner.check(model != null and model.scene_file_path.ends_with("ENV_Echo_Clock_Gears.glb"), "the clock wears Echo_Clock_Gears")
	var wheels := 0
	for k in 3:
		var w := clock.find_child("Wheel%d" % k, true, false) as Node3D
		if w != null and w.get_child_count() > 0:
			wheels += 1
	var pend := clock.find_child("Pendulum", true, false) as Node3D
	runner.check(wheels == 3 and pend != null and pend.get_child_count() >= 2, "three gear wheels and the pendulum rigged")
	runner.check(not clock.clock_running() and field.active, "a stopped clock, a stilled field")
	var w0 := clock.find_child("Wheel0", true, false) as Node3D
	var r0 := w0.rotation.z if w0 != null else 0.0
	clock.interact(null)
	runner.check(GameState.has_flag("ec_clock") and clock.clock_running() and not field.active,
		"restarted, the clock runs and time in the field runs on")
	await runner.get_tree().create_timer(0.6).timeout
	runner.check(w0 != null and not is_equal_approx(w0.rotation.z, r0), "its wheels turn")
	var b := _stub("hollow_boulevards", false)
	runner.check(b.switch("clock", "ec_clock", Vector3.ZERO).clock_running(), "rebuilt running")
	# the mirror: leans to the floor until turned upright; then it throws a beam
	var mirror := a.switch("mirror", "ec_mirror", Vector3(4, 0, 0))
	runner.check(mirror.prompt_text == "Turn the mirror to the light", "mirror prompt")
	var glass := mirror.find_child("Glass", true, false) as Node3D
	runner.check(glass != null and is_equal_approx(glass.rotation.x, Interactable.MIRROR_TILT) and not mirror.mirror_lit(),
		"the unturned mirror stares at the floor")
	mirror.interact(null)
	runner.check(GameState.has_flag("ec_mirror") and mirror.mirror_lit(), "turned, it throws a beam")
	await runner.get_tree().create_timer(1.6).timeout
	runner.check(glass != null and absf(glass.rotation.x) < 0.02, "and stands upright")
	# the street lamp: dark glass until lit
	var lamp := a.switch("lamp", "ec_lamp", Vector3(-4, 0, 0))
	runner.check(lamp.prompt_text == "Light the street lamp" and not lamp.lamp_lit(), "a dark street lamp")
	lamp.interact(null)
	var l := lamp.get_node_or_null("LampLight") as OmniLight3D
	runner.check(GameState.has_flag("ec_lamp") and lamp.lamp_lit() and l != null and l.light_color.r > l.light_color.b,
		"lit, it burns warm")
	runner.check(b.switch("lamp", "ec_lamp", Vector3.ZERO).lamp_lit() and b.switch("mirror", "ec_mirror", Vector3.ZERO).mirror_lit(),
		"lamp and mirror rebuilt lit")
	await _cleanup()


func test_archive_gate_needs_flag_and_item() -> void:
	await _begin("ArchiveGate")
	var a := _stub("stopped_quarter", false)
	runner.check(LayoutDoor.MODELS[LayoutDoor.Model.ARCHIVE] == "Echo_Arch", "LayoutDoor model ARCHIVE")
	var flags: Array[String] = ["ec_archive"]
	var door := a.door("Echo_Arch", Vector3(0, 0, -8), 0.0, flags, "hour_key", "The archive gate is shut.")
	runner.check(not door.is_open and door.block != null and door._veil != null and door._veil.visible, "shut, its veil hangs")
	runner.check(door._archive_leaves.size() == 2 and door._clock_hands != null, "two bronze leaves and the clock's hands")
	var light := door.get_node_or_null("ArchiveLight") as OmniLight3D
	runner.check(light != null and light.light_energy < 0.5, "the medallion is dim")
	GameState.set_flag("ec_archive", true)
	await _frames(1)
	runner.check(not door.is_open, "the flag alone does not open it")
	GameState.give_quest_item("hour_key")
	await _frames(1)
	runner.check(door.is_open and door.link.enabled and door.block == null, "flag and item open the archive gate")
	await runner.get_tree().create_timer(2.5).timeout
	var slid := door._archive_leaves.all(func(n: Node3D) -> bool: return absf(n.position.x) > Door.ARCHIVE_LEAF.x * 0.5 + 1.5)
	runner.check(slid and not door._veil.visible, "the leaves slid into the piers and the veil is gone")
	runner.check(light != null and light.light_energy > 2.0, "and the medallion lights")
	var b := _stub("stopped_quarter", false)
	var d2 := b.door("Echo_Arch", Vector3.ZERO, 0.0, flags, "hour_key")
	runner.check(d2.is_open and d2.block == null and not d2._veil.visible, "built open")
	await _cleanup()


func test_grounds_and_fountain_shrine() -> void:
	for g in ["echo_cobble", "echo_marble", "echo_dust", "echo_flagstone"]:
		runner.check(GroundKit.has(g), "ground " + g)
	var a := _stub("lampwick", false)
	var s := a.shrine(Vector3.ZERO, "Echo_Fountain")
	var l := s.get_node("ShrineLight") as OmniLight3D
	runner.check(l.light_color == AreaBase.ECHO_LAMP_WARM and l.position.y > 3.0, "the fountain's Recorder holds up a warm lamp")
	var fountain := false
	for m in s.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Echo_Fountain.glb"):
			fountain = true
	runner.check(fountain, "the shrine is the dry fountain")
	await _cleanup()


# ----------------------------------------------------------------- FP-12d
func test_markers_routing_and_budgets() -> void:
	for area_id in AREAS:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		var lights := 0
		var stilled := 0
		for m in lay.markers():
			n += 1
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutNPC and DB.npc(m.npc_id) == null:
				bad.append("npc " + m.npc_id)
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutHazard and m.kind == "time_slow":
				stilled += 1
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
		runner.check(n > 100, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		runner.check(lights <= 12, "%s: at most twelve dynamic lights (%d)" % [area_id, lights])
		runner.check(stilled <= 12, "%s: at most twelve stilled fields (%d)" % [area_id, stilled])
		lay.free()
		runner.check(SceneRouter.hub_of(area_id) == "lampwick", "%s belongs to Lampwick Gate" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
	runner.check(SceneRouter.is_hub("lampwick") and not SceneRouter.is_hub("hollow_boulevards"), "Lampwick Gate is the region's hub")
	runner.check(SceneRouter.area_level("lampwick") == 21 and SceneRouter.area_level("hollow_boulevards") == 21
		and SceneRouter.area_level("stopped_quarter") == 22, "levels 21–22")
	runner.check(Music.AMBIENCE.get("lampwick") == "city" and Music.AMBIENCE.get("hollow_boulevards") == "city"
		and Music.AMBIENCE.get("stopped_quarter") == "clocks", "the city and clocks ambience beds")
	runner.check(LoadingScreen.REGIONS.get("lampwick", "").contains("City of Echoes"), "the loading screen names Region V")
	runner.check(DB.quest_item("hour_key") != null and DB.quest_item("hour_key").display_name == "The Hour Key", "the Hour Key")


func test_north_road_opens_after_the_sun_devourer() -> void:
	GameState.new_character("warden", "NorthRoad")
	var a := _stub("emberrest")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_lampwick"), "emberrest spawn from_lampwick")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var road: Interactable = null
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append(p.target_area)
		if p.target_area == "lampwick":
			road = p
	runner.check(targets.has("saltmere") and targets.has("glass_dunes"), "Emberrest's other ways are still there %s" % str(targets))
	runner.check(road != null, "a north road portal to Lampwick Gate")
	if road != null:
		runner.check(road.target_spawn == "from_emberrest", "it lands on Lampwick's south road")
		runner.check(not road.requirement_met() and road.locked_text.contains("grey haze"), "lost in grey haze while the Sun-Devourer burns")
		GameState.set_flag("sunswallower_defeated", true)
		runner.check(road.requirement_met(), "open once it has fallen")
	await _cleanup()


func test_lampwick_is_hub_five() -> void:
	GameState.new_character("warden", "Lampwick")
	var a := _stub("lampwick")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_emberrest", "from_boulevards", "waypoint"]:
		runner.check(a.spawns.has(sp), "lampwick spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["emberrest", "from_lampwick"]) and targets.has(["hollow_boulevards", "from_lampwick"]),
		"the north road home and the lamplit gate %s" % str(targets))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "lampwick has a " + k)
	var shrine: Interactable = _interactables(a, "shrine")[0]
	var fountain := false
	for m in shrine.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Echo_Fountain.glb"):
			fountain = true
	runner.check(fountain, "the shrine is the plaza's dry fountain")
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("maren") and npcs.has("pell") and npcs.has("tamsin"), "Maren, Pell and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty(), "no monsters at the gate")
	for id in ["maren", "pell"]:
		var d := DB.npc(id)
		runner.check(d != null and d.topics.size() >= 2 and d.greeting != "", "%s has a greeting and topics" % id)
		if d != null:
			for t in d.topics:
				runner.check(d.dialogue.has(str(t["node"])), "%s topic %s has its node" % [id, t["node"]])
	runner.check(DB.npc("maren").display_name == "Lamplighter Maren", "Lamplighter Maren")
	await _cleanup()


# ----------------------------------------------------------------- FP-12e
func test_hollow_boulevards_parade_lamps_and_alcove() -> void:
	await _begin("Boulevards")
	var a := BoulevardsStub.new()
	_setup(a, "hollow_boulevards")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_lampwick", "from_quarter", "from_galleries", "waypoint"]:
		runner.check(a.spawns.has(sp), "boulevards spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["lampwick", "from_boulevards"]) and targets.has(["stopped_quarter", "from_boulevards"]),
		"back to Lampwick Gate and on to the Stopped Quarter %s" % str(targets))
	runner.check(_interactables(a, "waypoint").size() == 1, "the plaza's waypoint")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	runner.check(_has_echoes(res), "echo citizens and shades that rise as echoes")
	var fields := _time_fields(res)
	runner.check(fields.size() == 3, "three stilled crossroads (%d)" % fields.size())
	var west: Hazard = null
	for h: Hazard in fields:
		if h.off_flag == "hollow_boulevards_west_lamp":
			west = h
	var west_lamp := _switch(a, "hollow_boulevards_west_lamp")
	runner.check(west != null and west.active and west_lamp != null and west_lamp.style == "lamp", "the west crossroads and its dark lamp")
	if west != null and west_lamp != null:
		west_lamp.interact(null)
		runner.check(not west.active, "lit, the west crossroads runs on")
	# the Last Parade
	var ev: AreaEvent = res["events"].get("hollow_boulevards_last_parade")
	var lamp := _switch(a, "hollow_boulevards_parade_lamp")
	runner.check(ev != null and ev.waves.size() == 9 and not ev.reward_chest, "the Last Parade: three waves down three avenues")
	runner.check(lamp != null and lamp.style == "lamp", "the parade lamp")
	if ev != null and lamp != null:
		runner.check(not lamp.requirement_met(), "it will not light while the parade marches")
		ev.wave_started.emit(0)
		runner.check(a.patches.size() == 3 and a.patches.all(func(h: Hazard) -> bool: return h.active and h.kind == "time_slow"),
			"three stilled fields settle on the plaza when the parade begins")
		runner.check(fields.size() + a.patches.size() <= 12, "within the stilled-time budget")
		ev.finish()
		runner.check(GameState.has_flag("hollow_boulevards_last_parade") and lamp.requirement_met(), "the parade broken, the lamp takes")
		var chests := _interactables(a, "chest").size()
		lamp.interact(null)
		runner.check(a.patches.all(func(h: Hazard) -> bool: return not h.active), "the plaza runs on")
		runner.check(_interactables(a, "chest").size() == chests + 1, "and the parade's reward chest appears")
	# the hidden alcove (S5)
	var mirror := _switch(a, "hollow_boulevards_alcove")
	var alcove: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags) == ["hollow_boulevards_alcove"]:
			alcove = d
	runner.check(mirror != null and mirror.style == "mirror" and alcove != null and not alcove.is_open, "the alcove gate and its mirror")
	if mirror != null and alcove != null:
		mirror.interact(null)
		await _frames(1)
		runner.check(alcove.is_open, "the turned mirror's beam opens the gate")
	await _cleanup()


func test_stopped_quarter_hands_and_ossory() -> void:
	await _begin("Quarter")
	var a := QuarterStub.new()
	_setup(a, "stopped_quarter")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_boulevards", "from_archive"]:
		runner.check(a.spawns.has(sp), "stopped quarter spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p.has(["hollow_boulevards", "from_quarter"]) and p.has(["great_archive", "from_quarter"]) and p.size() == 2,
		"back to the Hollow Boulevards, on to the Great Archive (FP-12g) %s" % str(p))
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	runner.check(_has_echoes(res), "monsters that rise as echoes")
	var hands: Array = []
	for f in a.HANDS:
		var s := _switch(a, f)
		if s != null and s.style == "clock":
			hands.append(s)
	runner.check(hands.size() == 3, "three clock hands (%d)" % hands.size())
	var fields := _time_fields(res)
	runner.check(fields.size() <= 12, "within the stilled-time budget (%d)" % fields.size())
	var per_flag := {}
	for h: Hazard in fields:
		per_flag[h.off_flag] = int(per_flag.get(h.off_flag, 0)) + 1
	for f in a.HANDS:
		runner.check(per_flag.get(f, 0) == 1, "%s holds its street's stilled time" % f)
	runner.check(per_flag.get("stopped_quarter_time_restarted", 0) >= 1, "stilled time round the bell court")
	var gate: Door = null
	var workshop: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags).size() == 3:
			gate = d
		elif Array(d.flags) == ["stopped_quarter_alcove"]:
			workshop = d
	runner.check(gate != null and gate._veil != null, "the bell court's archive gate waits on three hands")
	# Bellwarden Ossory
	var list: Array = res["encounters"].get("bellwarden_ossory", [])
	runner.check(list.size() == 1 and (list[0] as Enemy).rarity == 2 and (list[0] as Enemy).def.enemy_id == "archive_warden",
		"Bellwarden Ossory is a named rare Archive Warden")
	if list.size() == 1:
		var o := list[0] as Enemy
		runner.check(o.elite_name() == "Bellwarden Ossory", "his name")
		runner.check(a.aura != null and a.aura.kind == "time_slow" and a.aura.player_only and a.aura.get_parent() == o,
			"his aura of stilled time walks with him and slows only the player")
		runner.check(o.combatant.stats.more("life") > 1.6 and is_equal_approx(o.combatant.life, o.combatant.max_life()),
			"his extra life, at full")
	if gate != null and hands.size() == 3:
		(hands[0] as Interactable).interact(null)
		(hands[1] as Interactable).interact(null)
		await _frames(1)
		runner.check(not gate.is_open and not GameState.has_flag("stopped_quarter_time_restarted"), "two hands are not enough")
		runner.check((hands[0] as Interactable).clock_running(), "a restarted hand's clock runs")
		(hands[2] as Interactable).interact(null)
		await _frames(2)
		runner.check(gate.is_open and GameState.has_flag("stopped_quarter_time_restarted"), "the third restarts the quarter and opens the court")
		var still := fields.filter(func(h: Hazard) -> bool: return h.active and h.off_flag != "")
		runner.check(still.is_empty(), "every stilled field a hand or the bell holds runs on")
	if list.size() == 1:
		var o := list[0] as Enemy
		o.defeated.emit(o)
		await _frames(1)
		runner.check(GameState.has_flag("stopped_quarter_ossory_defeated"), "his defeat is remembered")
		var items := _interactables(a, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "hour_key", "he leaves the Hour Key")
		runner.check(not a.aura.active, "his aura dies with him")
	var clockwork := _switch(a, "stopped_quarter_alcove")
	runner.check(workshop != null and clockwork != null and clockwork.style == "clock", "the hidden workshop and its clockwork")
	if workshop != null and clockwork != null:
		clockwork.interact(null)
		await _frames(1)
		runner.check(workshop.is_open, "the clockwork draws the shutter's bolts")
	await _cleanup()
