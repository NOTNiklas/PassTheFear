extends RefCounted
## FP-11c/d/e: the first Ember Waste areas and their pieces.
## - FP-11c: the forge-valve switch style (the wheel spins, the pressure glass goes cold, it stills the storms and
##   seals the vents that share its flag), the SUN gate (its brass portcullis sinks when flag and item are both
##   met) and the forge-furnace shrine;
## - FP-11d: Saltmere's salt road (shut until drowned_emperor_defeated), Emberrest (hub IV: services, the furnace
##   shrine, Forge-Speaker Idris, Mirelle, Old Tamsin), the Region IV routing, ambience and loading screen;
## - FP-11e: the Glass Dunes (sandstorm lanes, the vent fissure, the Red Wind with its turning storm lanes and the
##   wind-forge valve that banks it, the glass-sealed cache) and the Brass Graveyard (three wind valves still the
##   street storms and the yard storm and open the foreman's gate; Foreman Vask drops the Sun Gear; the cache).

const SLOT := 98  # never the player's save slots
const FLAGS := ["ew_valve", "ew_sun", "drowned_emperor_defeated", "glass_dunes_red_wind", "glass_dunes_wind_banked",
	"glass_dunes_cache", "brass_valve_north", "brass_valve_south", "brass_valve_east", "brass_storm_stilled",
	"brass_vask_defeated", "brass_graveyard_cache"]
const AREAS := ["emberrest", "glass_dunes", "brass_graveyard"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class DunesStub extends "res://scripts/world/glass_dunes.gd":
	func _ready() -> void:
		pass


class GraveyardStub extends "res://scripts/world/brass_graveyard.gd":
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
	GameState.take_quest_item("sun_gear")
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


func _count_enemies(res: Dictionary) -> int:
	var n := 0
	for id in res["encounters"]:
		n += (res["encounters"][id] as Array).size()
	return n


# ----------------------------------------------------------------- FP-11c
func test_forge_valve_stills_storm_and_vent() -> void:
	await _begin("Valve")
	var a := _stub("glass_dunes", false)
	runner.check(LayoutPoint.STYLES[LayoutPoint.SwitchStyle.VALVE] == "valve", "LayoutPoint style VALVE")
	var storm := a.hazard(Vector3(0, 0, -6), Vector2(4, 10), false, "ew_valve", 0.0, "sandstorm")
	var vent := a.hazard(Vector3(6, 0, 0), Vector2(2.5, 2.5), true, "ew_valve", 0.0, "heat_vent")
	var sw := a.switch("valve", "ew_valve", Vector3.ZERO)
	runner.check(sw.prompt_text == "Close the forge valve", "valve prompt")
	var model := sw.get_node_or_null("Model") as Node3D
	runner.check(model != null and model.scene_file_path.ends_with("ENV_Waste_Valve.glb"), "the valve wears Waste_Valve")
	var wheel := sw.find_child("Wheel", true, false) as Node3D
	runner.check(wheel != null and wheel.get_child_count() >= 6, "wheel rim, spokes, hub and spindle gathered (%d)" %
		(wheel.get_child_count() if wheel != null else 0))
	runner.check(sw.valve_hot(), "an open valve's pressure glass glows")
	runner.check(storm.active and vent.active, "the storm blows and the vent breathes")
	sw.interact(null)
	runner.check(GameState.has_flag("ew_valve") and not storm.active and not vent.active,
		"closing the valve stills the storm and seals the vent")
	runner.check(not sw.valve_hot() and not sw.is_in_group("interactable"), "the glass goes cold, the valve is spent")
	await runner.get_tree().create_timer(1.8).timeout
	runner.check(wheel != null and is_equal_approx(wheel.rotation.y, Interactable.VALVE_TURN), "the wheel spun three turns")
	var b := _stub("glass_dunes", false)
	var sw2 := b.switch("valve", "ew_valve", Vector3.ZERO)
	var w2 := sw2.find_child("Wheel", true, false) as Node3D
	runner.check(not sw2.valve_hot() and w2 != null and is_equal_approx(w2.rotation.y, Interactable.VALVE_TURN), "rebuilt closed")
	await _cleanup()


func test_sun_gate_needs_flag_and_item() -> void:
	await _begin("SunGate")
	var a := _stub("glass_dunes", false)
	runner.check(LayoutDoor.MODELS[LayoutDoor.Model.SUN] == "Waste_Gate_Arch", "LayoutDoor model SUN")
	var flags: Array[String] = ["ew_sun"]
	var door := a.door("Waste_Gate_Arch", Vector3(0, 0, -8), 0.0, flags, "sun_gear", "The Sun Gate is shut.")
	runner.check(not door.is_open and door.block != null and door._grille != null, "the sun gate shut, its portcullis down")
	runner.check(door._grille.get_child_count() >= Door.SUN_BARS + 4 and door._petals.is_empty(), "bars, bands and sun disc (%d)" %
		door._grille.get_child_count())
	runner.check(door.get_node_or_null("SunLight") != null and (door.get_node("SunLight") as OmniLight3D).light_energy < 0.5,
		"the lintel's sun is dim")
	GameState.set_flag("ew_sun", true)
	await _frames(1)
	runner.check(not door.is_open, "the flag alone does not open it")
	GameState.give_quest_item("sun_gear")
	await _frames(1)
	runner.check(door.is_open and door.link.enabled and door.block == null, "flag and item open the sun gate")
	await runner.get_tree().create_timer(2.5).timeout
	runner.check(is_equal_approx(door._grille.position.y, -Door.SUN_SINK) and not door._grille.visible,
		"the portcullis sank into the sand")
	runner.check((door.get_node("SunLight") as OmniLight3D).light_energy > 2.0, "and the sun-wheel flares")
	var b := _stub("glass_dunes", false)
	var d2 := b.door("Waste_Gate_Arch", Vector3.ZERO, 0.0, flags, "sun_gear")
	runner.check(d2.is_open and d2.block == null and not d2._grille.visible, "built open")
	await _cleanup()


func test_grounds_and_furnace_shrine() -> void:
	for g in ["dune_sand", "waste_ash", "basalt", "lava_crust", "sun_flagstone"]:
		runner.check(GroundKit.has(g), "ground " + g)
	var a := _stub("emberrest", false)
	var s := a.shrine(Vector3.ZERO, "Waste_Forge_Furnace")
	var l := s.get_node("ShrineLight") as OmniLight3D
	runner.check(l.light_color.r > 0.9 and l.light_color.b < 0.3 and l.position.z > 1.0, "the furnace glows forge-orange at its mouth")
	var furnace := false
	for m in s.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Waste_Forge_Furnace.glb"):
			furnace = true
	runner.check(furnace, "the shrine is the forge furnace")
	await _cleanup()


# ----------------------------------------------------------------- FP-11d
func test_markers_reference_existing_content() -> void:
	for area_id in AREAS:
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
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
		runner.check(n > 100, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		lay.free()
	for id in AREAS:
		runner.check(SceneRouter.hub_of(id) == "emberrest", "%s belongs to Emberrest" % id)
	runner.check(Music.AMBIENCE.get("emberrest") == "dunes" and Music.AMBIENCE.get("glass_dunes") == "dunes"
		and Music.AMBIENCE.get("brass_graveyard") == "forge", "the dunes and forge ambience beds")
	runner.check(SceneRouter.is_hub("emberrest") and not SceneRouter.is_hub("glass_dunes"), "Emberrest is the region's hub")
	runner.check(SceneRouter.area_level("emberrest") == 16 and SceneRouter.area_level("brass_graveyard") == 17, "levels 16–17")
	runner.check(LoadingScreen.REGIONS.get("emberrest", "").contains("Ember Waste"), "the loading screen names Region IV")


func test_salt_road_opens_after_the_emperor() -> void:
	GameState.new_character("warden", "SaltRoad")
	var a := _stub("saltmere")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_emberrest"), "saltmere spawn from_emberrest")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var road: Interactable = null
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append(p.target_area)
		if p.target_area == "emberrest":
			road = p
	runner.check(targets.has("thornwatch") and targets.has("causeway") and targets.has("crown_sanctum"),
		"Saltmere's other ways are still there %s" % str(targets))
	runner.check(road != null, "a salt road portal to Emberrest")
	if road != null:
		runner.check(road.target_spawn == "from_saltmere", "it lands on Emberrest's salt road")
		runner.check(not road.requirement_met() and road.locked_text.contains("red haze"), "lost in the red haze while the Emperor reigns")
		GameState.set_flag("drowned_emperor_defeated", true)
		runner.check(road.requirement_met(), "open once he has fallen")
	await _cleanup()


func test_emberrest_is_hub_four() -> void:
	GameState.new_character("warden", "Emberrest")
	var a := _stub("emberrest")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_saltmere", "from_dunes", "waypoint"]:
		runner.check(a.spawns.has(sp), "emberrest spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["saltmere", "from_emberrest"]) and targets.has(["glass_dunes", "from_emberrest"]),
		"the salt road and the dune gate %s" % str(targets))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "emberrest has a " + k)
	var shrine: Interactable = _interactables(a, "shrine")[0]
	var furnace := false
	for m in shrine.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Waste_Forge_Furnace.glb"):
			furnace = true
	runner.check(furnace, "the shrine is the caravanserai's forge furnace")
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("idris") and npcs.has("mirelle") and npcs.has("tamsin"), "Idris, Mirelle and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty(), "no monsters in the caravanserai")
	for id in ["idris", "mirelle"]:
		var d := DB.npc(id)
		runner.check(d != null and d.topics.size() >= 2 and d.greeting != "", "%s has a greeting and topics" % id)
		if d != null:
			for t in d.topics:
				runner.check(d.dialogue.has(str(t["node"])), "%s topic %s has its node" % [id, t["node"]])
	runner.check(DB.npc("idris").display_name == "Forge-Speaker Idris", "Forge-Speaker Idris")
	await _cleanup()


# ----------------------------------------------------------------- FP-11e
func test_glass_dunes_storms_and_red_wind() -> void:
	await _begin("Dunes")
	var a := DunesStub.new()
	_setup(a, "glass_dunes")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_emberrest", "from_graveyard", "from_underforge", "waypoint"]:
		runner.check(a.spawns.has(sp), "glass dunes spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["emberrest", "from_dunes"]) and targets.has(["brass_graveyard", "from_dunes"])
		and targets.has(["underforge", "from_dunes"]),
		"back to Emberrest, on to the Brass Graveyard and down into the Underforge %s" % str(targets))
	runner.check(_interactables(a, "waypoint").size() == 1, "the waypoint at the wyrm's skull")
	var storms := 0
	var vents := 0
	var gust := false
	for h: Hazard in res["hazards"]:
		if h.kind == "sandstorm":
			storms += 1
			gust = gust or h.flow >= 3.0
		elif h.kind == "heat_vent":
			vents += 1
	runner.check(storms >= 3 and gust, "sandstorm lanes in the valleys, a gust lane among them (%d)" % storms)
	runner.check(storms + 3 <= 12, "at most twelve push hazards with the Red Wind's lanes")
	runner.check(vents == 4 and vents <= 16, "the vent fissure: four heat vents (%d)" % vents)
	var phases := {}
	for h: Hazard in res["hazards"]:
		if h.kind == "heat_vent":
			phases[snappedf(h.phase, 0.01)] = true
	runner.check(phases.size() == 4, "the vents fire in turns")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	var ev: AreaEvent = res["events"].get("glass_dunes_red_wind")
	runner.check(ev != null and ev.waves.size() == 9 and not ev.reward_chest, "the Red Wind: three waves from three points")
	var forge: Interactable = null
	var cache_valve: Interactable = null
	for s in _interactables(a, "switch"):
		if s.flag == "glass_dunes_wind_banked":
			forge = s
		elif s.flag == "glass_dunes_cache":
			cache_valve = s
	runner.check(forge != null and forge.style == "valve", "the wind-forge valve")
	if ev != null and forge != null:
		runner.check(not forge.requirement_met(), "it will not close before the red wind is survived")
		ev.wave_started.emit(0)
		runner.check(a.lanes.size() == 3 and a.lanes.all(func(h: Hazard) -> bool: return h.active and h.kind == "sandstorm"),
			"three storm lanes rise round the bowl when the first wave comes")
		var yaw0 := a.red_wind.rotation.y
		await _frames(10)
		runner.check(a.red_wind.rotation.y > yaw0, "and turn round it")
		ev.finish()
		runner.check(GameState.has_flag("glass_dunes_red_wind") and forge.requirement_met(), "the waves beaten, the valve turns")
		var chests := _interactables(a, "chest").size()
		forge.interact(null)
		runner.check(GameState.has_flag("glass_dunes_wind_banked"), "banking sets glass_dunes_wind_banked")
		runner.check(a.lanes.all(func(h: Hazard) -> bool: return not h.active), "the red wind lies down")
		runner.check(_interactables(a, "chest").size() == chests + 1, "and the bowl's reward chest appears")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1 and Array((doors[0] as Door).flags) == ["glass_dunes_cache"], "the glass-sealed cache")
	runner.check(cache_valve != null and cache_valve.style == "valve", "its cooling valve")
	if doors.size() == 1 and cache_valve != null:
		cache_valve.interact(null)
		await _frames(1)
		runner.check((doors[0] as Door).is_open, "the valve cracks the glass seal")
	await _cleanup()


func test_brass_graveyard_valves_and_vask() -> void:
	await _begin("Graveyard")
	var a := GraveyardStub.new()
	_setup(a, "brass_graveyard")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_dunes", "from_temple", "waypoint"]:
		runner.check(a.spawns.has(sp), "brass graveyard spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["glass_dunes", "from_graveyard"], ["sun_temple", "from_graveyard"]],
		"the way back to the Glass Dunes and the temple road %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var valves: Array = []
	for s in _interactables(a, "switch"):
		if String(s.flag).begins_with("brass_valve_"):
			valves.append(s)
			runner.check(s.style == "valve", "%s is a forge valve" % s.flag)
	runner.check(valves.size() == 3, "three wind valves (%d)" % valves.size())
	var per_flag := {}
	var vents := 0
	var push := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "sandstorm":
			push += 1
			per_flag[h.off_flag] = int(per_flag.get(h.off_flag, 0)) + 1
		elif h.kind == "heat_vent":
			vents += 1
			runner.check(h.off_flag == "brass_valve_south", "the machine yard's vents close with the south valve")
	for f in ["brass_valve_north", "brass_valve_south", "brass_valve_east", "brass_storm_stilled"]:
		runner.check(per_flag.get(f, 0) == 1, "%s stills its storm" % f)
	runner.check(push <= 12 and vents >= 4 and vents <= 16, "within the hazard budget (%d storms, %d vents)" % [push, vents])
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	var vask_list: Array = res["encounters"].get("foreman_vask", [])
	runner.check(vask_list.size() == 1 and (vask_list[0] as Enemy).rarity == 2 and (vask_list[0] as Enemy).def.enemy_id == "brass_sentinel",
		"Foreman Vask is a named rare Brass Sentinel")
	if vask_list.size() == 1:
		var v := vask_list[0] as Enemy
		runner.check(v.elite_name() == "Foreman Vask", "his name")
		runner.check(a.aura != null and a.aura.kind == "burn" and a.aura.get_parent() == v, "his fire aura walks with him")
		runner.check(v.combatant.stats.more("life") > 1.5 and is_equal_approx(v.combatant.life, v.combatant.max_life()),
			"his extra life, at full")
	var gate: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags).size() == 3:
			gate = d
	runner.check(gate != null, "the foreman's gate waits on three valves")
	if gate != null and valves.size() == 3:
		(valves[0] as Interactable).interact(null)
		(valves[1] as Interactable).interact(null)
		await _frames(1)
		runner.check(not gate.is_open and not GameState.has_flag("brass_storm_stilled"), "two valves are not enough")
		(valves[2] as Interactable).interact(null)
		await _frames(2)
		runner.check(gate.is_open and GameState.has_flag("brass_storm_stilled"), "the third opens the yard and stills its storm")
		var running := 0
		for h: Hazard in res["hazards"]:
			if h.active and (h.kind == "sandstorm" or h.kind == "heat_vent"):
				running += 1
		runner.check(running == 0, "every storm and vent in the graveyard is still")
	if vask_list.size() == 1:
		var v := vask_list[0] as Enemy
		v.defeated.emit(v)
		await _frames(1)
		runner.check(GameState.has_flag("brass_vask_defeated"), "his defeat is remembered")
		var items := _interactables(a, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "sun_gear", "he leaves the Sun Gear")
		runner.check(not a.aura.active, "his fire aura dies with him")
	var cache := false
	for d: Door in res.get("doors", []):
		cache = cache or Array(d.flags) == ["brass_graveyard_cache"]
	runner.check(cache, "the graveyard's glass-sealed cache")
	await _cleanup()
