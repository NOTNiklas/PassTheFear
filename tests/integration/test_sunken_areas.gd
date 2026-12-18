extends RefCounted
## FP-10c/d/e: the first Sunken Crown areas and their pieces.
## - FP-10c: the sluice-wheel and rune-obelisk switch styles, the VAULT door (its disc rolls aside), the
##   region's ground materials and the brazier shrine;
## - FP-10d: Thornwatch's coast road (shut until thornheart_defeated), Saltmere Landing (hub III: services,
##   shrine, Tide-Reader Oriel, Old Tamsin), the Region III routing, ambience and loading screen;
## - FP-10e: the Drowned Causeway (currents, tide pools, the Turning Tide with its culvert whirlpools and the
##   sluice that seals them, the vault alcove) and the Coral Quarter (three sluices still the canals and the
##   moat and open the reading hall; Archivist Thessane drops the Tide Sigil; the vault alcove).

const SLOT := 98  # never the player's save slots
const FLAGS := ["sc_sluice", "sc_rune", "thornheart_defeated", "causeway_turning_tide", "causeway_culverts_sealed",
	"causeway_vault", "coral_sluice_west", "coral_sluice_north", "coral_sluice_east", "coral_vault",
	"coral_thessane_defeated"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class CausewayStub extends "res://scripts/world/causeway.gd":
	func _ready() -> void:
		pass


class CoralStub extends "res://scripts/world/coral_quarter.gd":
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


# ----------------------------------------------------------------- FP-10c
func test_sluice_wheel_stills_a_current() -> void:
	await _begin("Sluice")
	var a := _stub("causeway", false)
	runner.check(LayoutPoint.STYLES.has("sluice") and LayoutPoint.STYLES[LayoutPoint.SwitchStyle.SLUICE] == "sluice",
		"LayoutPoint style SLUICE")
	var h := a.hazard(Vector3(0, 0, -6), Vector2(4, 10), false, "sc_sluice", 0.0, "current", 5.0)
	var sw := a.switch("sluice", "sc_sluice", Vector3.ZERO)
	runner.check(sw.prompt_text == "Turn the sluice wheel", "sluice prompt")
	var wheel := sw.find_child("Wheel", true, false) as Node3D
	runner.check(wheel != null and wheel.get_child_count() >= 15, "wheel, teeth and spokes gathered on the axle (%d)" %
		(wheel.get_child_count() if wheel != null else 0))
	var rune := sw.find_child("SSluiceRune*", true, false) as MeshInstance3D
	runner.check(rune != null and not Interactable.glyph_lit(rune), "the sluice rune starts dark")
	runner.check(h.active, "the current runs")
	sw.interact(null)
	runner.check(GameState.has_flag("sc_sluice") and not h.active, "turning the wheel stills the current")
	runner.check(rune != null and Interactable.glyph_lit(rune) and sw.get_node_or_null("SluiceLight") != null,
		"its rune lights")
	await runner.get_tree().create_timer(2.0).timeout
	runner.check(wheel != null and is_equal_approx(wheel.rotation.z, -TAU * 2.0), "the wheel turned twice")
	var b := _stub("causeway", false)
	var sw2 := b.switch("sluice", "sc_sluice", Vector3.ZERO)
	var w2 := sw2.find_child("Wheel", true, false) as Node3D
	runner.check(not sw2.is_in_group("interactable") and w2 != null and is_equal_approx(w2.rotation.z, -TAU * 2.0),
		"rebuilt turned")
	await _cleanup()


func test_rune_obelisk_and_vault_door() -> void:
	await _begin("Vault")
	var a := _stub("causeway", false)
	runner.check(LayoutDoor.MODELS[LayoutDoor.Model.VAULT] == "Sunk_Vault_Door", "LayoutDoor model VAULT")
	var flags: Array[String] = ["sc_rune"]
	var door := a.door("Sunk_Vault_Door", Vector3(0, 0, -8), 0.0, flags, "", "Sealed by a rune lock.")
	runner.check(not door.is_open and door.block != null and door._disc != null, "vault door shut, with its disc")
	runner.check(door._disc.get_child_count() >= 15 and door._petals.is_empty(), "the disc holds the door's pieces (%d)" %
		door._disc.get_child_count())
	var ob := a.switch("rune", "sc_rune", Vector3(5, 0, 0))
	runner.check(ob.prompt_text == "Wake the rune obelisk", "rune obelisk prompt")
	var glyphs := ob._glyphs("SObRune")
	runner.check(glyphs.size() == 6 and glyphs.all(func(g: MeshInstance3D) -> bool: return not Interactable.glyph_lit(g)),
		"six dark glyphs")
	ob.interact(null)
	runner.check(GameState.has_flag("sc_rune") and door.is_open and door.link.enabled, "waking the obelisk opens the vault door")
	await runner.get_tree().create_timer(2.6).timeout
	runner.check(glyphs.all(func(g: MeshInstance3D) -> bool: return Interactable.glyph_lit(g)), "every glyph lit")
	runner.check(ob.get_node_or_null("RuneLight") != null, "a cold light round the obelisk")
	runner.check(is_equal_approx(door._disc.position.x, Door.VAULT_CENTRE.x + Door.VAULT_ROLL), "the disc rolled aside")
	runner.check(door._disc.rotation.z < -1.5, "and turned as it rolled (%.2f)" % door._disc.rotation.z)
	var b := _stub("causeway", false)
	var d2 := b.door("Sunk_Vault_Door", Vector3.ZERO, 0.0, flags)
	runner.check(d2.is_open and d2.block == null and is_equal_approx(d2._disc.position.x, Door.VAULT_CENTRE.x + Door.VAULT_ROLL),
		"built open")
	await _cleanup()


func test_grounds_and_brazier_shrine() -> void:
	for g in ["wet_flagstone", "tidal_sand", "kelp_mat", "shallows", "cliff_turf", "salt_lane"]:
		runner.check(GroundKit.has(g) and ResourceLoader.exists(GroundKit.texture_path(g, "C"))
			and ResourceLoader.exists(GroundKit.texture_path(g, "N")), "ground %s and its textures" % g)
	runner.check(float(GroundKit.MATERIALS["shallows"]["roughness"]) < 0.2, "shallow water is glossy")
	var a := _stub("saltmere", false)
	var s := a.shrine(Vector3.ZERO, "Sunk_Brazier")
	var l := s.get_node("ShrineLight") as OmniLight3D
	runner.check(l.light_color.g > 0.9 and l.light_color.r < 0.4, "the brazier shrine burns turquoise")
	await _cleanup()


# ----------------------------------------------------------------- FP-10d
func test_markers_reference_existing_content() -> void:
	for area_id in ["saltmere", "causeway", "coral_quarter"]:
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
	for id in ["saltmere", "causeway", "coral_quarter"]:
		runner.check(SceneRouter.hub_of(id) == "saltmere", "%s belongs to Saltmere" % id)
		runner.check(Music.AMBIENCE.get(id) == "tide", "%s has the tide ambience" % id)
	runner.check(SceneRouter.is_hub("saltmere") and not SceneRouter.is_hub("causeway"), "Saltmere is the region's hub")
	runner.check(SceneRouter.area_level("saltmere") == 11 and SceneRouter.area_level("coral_quarter") == 12, "levels 11–12")
	runner.check(LoadingScreen.REGIONS.get("saltmere", "").contains("Sunken Crown"), "the loading screen names Region III")


func test_coast_road_opens_after_the_mother() -> void:
	GameState.new_character("warden", "CoastRoad")
	var a := _stub("thornwatch")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_saltmere"), "thornwatch spawn from_saltmere")
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var road: Interactable = null
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append(p.target_area)
		if p.target_area == "saltmere":
			road = p
	runner.check(targets.has("hub") and targets.has("glade"), "the old gates are still there %s" % str(targets))
	runner.check(road != null, "a coast road portal to Saltmere Landing")
	if road != null:
		runner.check(road.target_spawn == "from_thornwatch", "it lands at Saltmere's south gate")
		runner.check(not road.requirement_met() and road.locked_text.contains("Mother"), "choked with thorns while the Mother lives")
		GameState.set_flag("thornheart_defeated", true)
		runner.check(road.requirement_met(), "open once she has fallen")
	runner.check((res.get("doors", []) as Array).size() == 3, "three palisade gates")
	await _cleanup()


func test_saltmere_is_hub_three() -> void:
	GameState.new_character("warden", "Saltmere")
	var a := _stub("saltmere")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_thornwatch", "from_causeway", "waypoint"]:
		runner.check(a.spawns.has(sp), "saltmere spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["thornwatch", "from_saltmere"]) and targets.has(["causeway", "from_saltmere"]),
		"the coast road and the cliff stair %s" % str(targets))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "saltmere has a " + k)
	var shrine: Interactable = _interactables(a, "shrine")[0]
	var brazier := false
	for m in shrine.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Sunk_Brazier.glb"):
			brazier = true
	runner.check(brazier, "the shrine is the lighthouse's cold brazier")
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("oriel") and npcs.has("tamsin"), "Tide-Reader Oriel and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty(), "no monsters in the village")
	var oriel := DB.npc("oriel")
	runner.check(oriel != null and oriel.display_name == "Tide-Reader Oriel" and oriel.topics.size() >= 3, "Oriel's topics")
	if oriel != null:
		for t in oriel.topics:
			runner.check(oriel.dialogue.has(str(t["node"])), "Oriel topic %s has its node" % t["node"])
	await _cleanup()


# ----------------------------------------------------------------- FP-10e
func test_causeway_currents_and_turning_tide() -> void:
	await _begin("Causeway")
	var a := CausewayStub.new()
	_setup(a, "causeway")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_saltmere", "from_coral", "waypoint"]:
		runner.check(a.spawns.has(sp), "causeway spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var targets: Array = []
	for p in _interactables(a, "portal"):
		targets.append([p.target_area, p.target_spawn])
	runner.check(targets.has(["saltmere", "from_causeway"]) and targets.has(["coral_quarter", "from_causeway"]),
		"up the cliff stair and into the Coral Quarter %s" % str(targets))
	runner.check(_interactables(a, "waypoint").size() == 1, "the waypoint")
	var currents := 0
	var whirls := 0
	var slow := false
	for h: Hazard in res["hazards"]:
		if h.kind == "current":
			currents += 1
			slow = slow or is_equal_approx(h.flow, 1.5)
		elif h.kind == "whirlpool":
			whirls += 1
	runner.check(currents >= 3 and slow, "currents, the tidal flats among them at 1.5 m/s (%d)" % currents)
	runner.check(whirls == 2, "two tide pools (%d)" % whirls)
	runner.check(currents + whirls + 3 <= 12, "at most twelve water hazards with the event's culverts")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty drowned (%d)" % n)
	var ev: AreaEvent = res["events"].get("causeway_turning_tide")
	runner.check(ev != null and ev.waves.size() == 9 and not ev.reward_chest, "the Turning Tide: three waves at three culverts")
	var seal: Interactable = null
	var vault_rune: Interactable = null
	for s in _interactables(a, "switch"):
		if s.flag == "causeway_culverts_sealed":
			seal = s
		elif s.flag == "causeway_vault":
			vault_rune = s
	runner.check(seal != null and seal.style == "sluice", "the sluice wheel that seals the culverts")
	if ev != null and seal != null:
		runner.check(not seal.requirement_met(), "it will not turn before the tide is beaten")
		ev.wave_started.emit(0)
		runner.check(a.whirlpools.size() == 3 and a.whirlpools.all(func(h: Hazard) -> bool: return h.active and h.kind == "whirlpool"),
			"the culverts open as whirlpools when the first wave rises")
		ev.finish()
		runner.check(GameState.has_flag("causeway_turning_tide") and seal.requirement_met(), "the waves beaten, the wheel turns")
		var chests := _interactables(a, "chest").size()
		seal.interact(null)
		runner.check(GameState.has_flag("causeway_culverts_sealed"), "sealing sets causeway_culverts_sealed")
		runner.check(a.whirlpools.all(func(h: Hazard) -> bool: return not h.active), "the whirlpools still")
		runner.check(_interactables(a, "chest").size() == chests + 1, "and the plaza's reward chest appears")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1 and (doors[0] as Door)._disc != null, "the vault alcove's VAULT door")
	runner.check(vault_rune != null and vault_rune.style == "rune", "its rune obelisk")
	if doors.size() == 1 and vault_rune != null:
		vault_rune.interact(null)
		await _frames(1)
		runner.check((doors[0] as Door).is_open, "the obelisk opens the vault")
	await _cleanup()


func test_coral_quarter_sluices_and_thessane() -> void:
	await _begin("Coral")
	var a := CoralStub.new()
	_setup(a, "coral_quarter")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_causeway", "waypoint"]:
		runner.check(a.spawns.has(sp), "coral quarter spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["causeway", "from_coral"]], "the way back to the Causeway %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var sluices: Array = []
	for s in _interactables(a, "switch"):
		if String(s.flag).begins_with("coral_sluice_"):
			sluices.append(s)
			runner.check(s.style == "sluice", "%s is a sluice wheel" % s.flag)
	runner.check(sluices.size() == 3, "three sluice wheels (%d)" % sluices.size())
	var per_flag := {}
	for h: Hazard in res["hazards"]:
		if h.kind == "current":
			per_flag[h.off_flag] = int(per_flag.get(h.off_flag, 0)) + 1
	for f in ["coral_sluice_west", "coral_sluice_north", "coral_sluice_east"]:
		runner.check(per_flag.get(f, 0) == 2, "%s stills its canal and one side of the moat" % f)
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty drowned (%d)" % n)
	var thessane: Array = res["encounters"].get("archivist_thessane", [])
	runner.check(thessane.size() == 1 and (thessane[0] as Enemy).rarity == 2, "Archivist Thessane is a named rare")
	var gate: Door = null
	for d: Door in res.get("doors", []):
		if d._disc == null:
			gate = d
	runner.check(gate != null and gate.flags.size() == 3, "the reading hall's water-gate waits on three sluices")
	if gate != null and sluices.size() == 3:
		(sluices[0] as Interactable).interact(null)
		(sluices[1] as Interactable).interact(null)
		await _frames(1)
		runner.check(not gate.is_open, "two sluices are not enough")
		(sluices[2] as Interactable).interact(null)
		await _frames(2)
		runner.check(gate.is_open, "the third opens the reading hall")
		var running := 0
		for h: Hazard in res["hazards"]:
			if h.kind == "current" and h.active:
				running += 1
		runner.check(running == 0, "every canal and the whole moat are still")
	if thessane.size() == 1:
		var t := thessane[0] as Enemy
		t.defeated.emit(t)
		await _frames(1)
		runner.check(GameState.has_flag("coral_thessane_defeated"), "her defeat is remembered")
		var items := _interactables(a, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "tide_sigil", "she leaves the Tide Sigil")
	var vault := false
	for d: Door in res.get("doors", []):
		vault = vault or (d._disc != null and Array(d.flags) == ["coral_vault"])
	runner.check(vault, "the quarter's vault alcove")
	await _cleanup()
