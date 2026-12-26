extends RefCounted
## FP-14c/d/e: the hub of Region VII, its first two areas and their pieces.
## - FP-14c: the vein-clamp switch style (a raised screw wheel turns down, gaping jaws bite, the vein's glow goes dark;
##   the veins and inversions that share its flag go out), the Heart Gate door (a membrane over a dark seam that draws
##   up into the arch once the Ember Caul and the Marrow Seal are held) and the vigil-altar shrine;
## - FP-14d: Meridian Watch's Root Stair (shut until void_architect_defeated), Hearthdeep (hub VII: services, the altar
##   shrine, Keeper Yselde, Brannoch, Old Tamsin), the Region VII routing, ambience and loading screen;
## - FP-14e: the Ribwall Descent (the First Beat and its clamp, the hidden ledge, the exits) and the Unmade Shallows
##   (three clamps still the central circle; Ysolt the Twice-Born, her folds and the Ember Caul).

const SLOT := 98  # never the player's save slots
const FLAGS := ["heart_test_clamp", "heart_test_gate", "void_architect_defeated", "ribwall_descent_first_beat",
	"ribwall_descent_clamped", "unmade_shallows_clamp_north", "unmade_shallows_clamp_east",
	"unmade_shallows_clamp_west", "unmade_shallows_stilled", "unmade_shallows_ysolt_defeated"]
const AREAS := ["hearthdeep", "ribwall_descent", "unmade_shallows"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class DescentStub extends "res://scripts/world/ribwall_descent.gd":
	func _ready() -> void:
		pass


class ShallowsStub extends "res://scripts/world/unmade_shallows.gd":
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
	for item in ["ember_caul", "lodestone"]:
		GameState.take_quest_item(item)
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


func _kind(res: Dictionary, kind: String) -> Array:
	return (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.kind == kind)


func _portals(a: AreaBase) -> Array:
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	return p


func _screw(clamp: Interactable) -> Node3D:
	var m := clamp.get_node_or_null("Model")
	return m.get_node_or_null("Screw") as Node3D if m != null else null


func _vein_glow_dark(clamp: Interactable) -> bool:
	var m := clamp.get_node_or_null("Model")
	if m == null:
		return false
	var glows := m.find_children("HVCVeinGlow*", "MeshInstance3D", true, false)
	return not glows.is_empty() and glows.all(func(g: Node) -> bool: return (g as MeshInstance3D).material_override != null)


# ----------------------------------------------------------------- FP-14c
func test_clamp_switch_heart_gate_and_altar() -> void:
	await _begin("HeartPieces")
	var a := _stub("hearthdeep", false)
	runner.check(LayoutPoint.STYLES[LayoutPoint.SwitchStyle.CLAMP] == "clamp", "LayoutPoint style clamp")
	var vein := a.hazard(Vector3(0, 0, -6), Vector2(5, 5), true, "heart_test_clamp", 0.0, "heart_vein")
	var fold := a.hazard(Vector3(6, 0, -6), Vector2(5, 5), true, "heart_test_clamp", 0.0, "inversion")
	var clamp := a.switch("clamp", "heart_test_clamp", Vector3.ZERO)
	runner.check(clamp.prompt_text == "Clamp the vein", "clamp prompt")
	var model := clamp.get_node_or_null("Model") as Node3D
	runner.check(model != null and model.scene_file_path.ends_with("ENV_Heart_Vein_Clamp.glb"), "the switch is a Heart_Vein_Clamp")
	var screw := _screw(clamp)
	runner.check(screw != null and screw.get_child_count() >= 6, "its screw, wheel and spokes turn on one pivot")
	runner.check(screw != null and screw.position.y > 0.2, "open, the screw stands proud")
	runner.check(not clamp.clamp_shut() and vein.active and fold.active and not _vein_glow_dark(clamp),
		"an open clamp, a live vein, an open fold")
	clamp.interact(null)
	runner.check(GameState.has_flag("heart_test_clamp") and clamp.clamp_shut() and not vein.active and not fold.active,
		"clamped, it lights gilt, the vein goes out and the fold closes")
	runner.check(_vein_glow_dark(clamp), "its vein's crest goes dark")
	await runner.get_tree().create_timer(1.8).timeout
	runner.check(screw != null and absf(screw.position.y) < 0.02 and absf(screw.rotation.y) > PI,
		"its wheel has turned down onto the ring")
	var b := _stub("hearthdeep", false)
	var again := b.switch("clamp", "heart_test_clamp", Vector3.ZERO)
	var s2 := _screw(again)
	runner.check(again.clamp_shut() and s2 != null and absf(s2.position.y) < 0.02, "rebuilt clamped")
	# the Heart Gate
	runner.check(LayoutDoor.MODELS[LayoutDoor.Model.HEART] == "Heart_Gate", "LayoutDoor model HEART")
	var flags: Array[String] = ["heart_test_gate"]
	# a generic gate on two held items (the Heart Chamber's own gate, on the Ember Caul and the Marrow Seal, is tested in
	# test_heart_depths.gd)
	var door := a.door("Heart_Gate", Vector3(0, 0, -10), 0.0, flags, "ember_caul,lodestone", "The membrane will not part.")
	runner.check(not door.is_open and door._membrane != null and door._membrane.visible and not door.heart_parted(),
		"shut, its membrane hangs over the passage")
	runner.check(not door._seam.is_empty() and door._heart_light.light_energy < 0.5, "its seam dark")
	GameState.set_flag("heart_test_gate", true)
	GameState.give_quest_item("ember_caul")
	await _frames(1)
	runner.check(not door.is_open, "the Ember Caul alone does not open it")
	GameState.give_quest_item("lodestone")
	await _frames(1)
	runner.check(door.is_open and door.link.enabled and door.block == null, "both items open the Heart Gate")
	await runner.get_tree().create_timer(2.5).timeout
	runner.check(door.heart_parted() and door._heart_light.light_energy > 2.0, "the membrane is gone and the arch glows")
	var d2 := b.door("Heart_Gate", Vector3.ZERO, 0.0, flags, "ember_caul,lodestone")
	runner.check(d2.is_open and d2.block == null and d2.heart_parted(), "built open")
	# the vigil altar
	var s := a.shrine(Vector3(6, 0, 0), "Heart_Altar")
	var sl := s.get_node("ShrineLight") as OmniLight3D
	runner.check(sl.light_color == AreaBase.HEART_GLOW and sl.position.y > 1.8, "the vigil altar's embers burn over its bowl")
	await _cleanup()


# ----------------------------------------------------------------- FP-14d
func test_markers_routing_and_budgets() -> void:
	for area_id in AREAS:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		var lights := 0
		var veins := 0
		var folds := 0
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
			elif m is LayoutHazard and m.kind == "heart_vein":
				veins += 1
			elif m is LayoutHazard and m.kind == "inversion":
				folds += 1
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
		runner.check(veins <= 12 and folds <= 8, "%s: within the vein and fold budgets (%d, %d)" % [area_id, veins, folds])
		lay.free()
		runner.check(SceneRouter.hub_of(area_id) == "hearthdeep", "%s belongs to Hearthdeep" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
		runner.check(Music.AMBIENCE.get(area_id) == "hollow", "%s hums with the hollow bed" % area_id)
	runner.check(SceneRouter.is_hub("hearthdeep") and not SceneRouter.is_hub("unmade_shallows"), "Hearthdeep is the region's hub")
	runner.check(SceneRouter.area_level("hearthdeep") == 31 and SceneRouter.area_level("ribwall_descent") == 31
		and SceneRouter.area_level("unmade_shallows") == 32, "levels 31–32")
	runner.check(LoadingScreen.REGIONS.get("hearthdeep", "").contains("Heart Beneath"), "the loading screen names Region VII")
	runner.check(DB.quest_item("ember_caul") != null and DB.quest_item("ember_caul").display_name == "The Ember Caul", "the Ember Caul")


func test_root_stair_opens_after_the_architect() -> void:
	GameState.new_character("warden", "RootStair")
	var a := _stub("meridian_watch")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_hearthdeep") and a.spawns.has("from_lampwick"), "meridian watch spawn from_hearthdeep")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var stair: Interactable = null
	for p in _interactables(a, "portal"):
		if p.target_area == "hearthdeep":
			stair = p
	var p := _portals(a)
	runner.check(p.has(["lampwick", "from_meridian"]) and p.has(["shattered_approach", "from_watch"]),
		"the Watch's other ways are still there %s" % str(p))
	runner.check(stair != null, "the Root Stair down to Hearthdeep")
	if stair != null:
		runner.check(stair.target_spawn == "from_meridian", "it lands at the stair's foot in Hearthdeep")
		runner.check(not stair.requirement_met() and stair.locked_text == "The stair down is still being built.",
			"still being built while the Architect stands")
		GameState.set_flag("void_architect_defeated", true)
		runner.check(stair.requirement_met(), "open once the Architect has fallen")
	await _cleanup()


func test_hearthdeep_is_hub_seven() -> void:
	GameState.new_character("warden", "Hearthdeep")
	var a := _stub("hearthdeep")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_meridian", "from_descent", "waypoint"]:
		runner.check(a.spawns.has(sp), "hearthdeep spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p := _portals(a)
	runner.check(p.has(["meridian_watch", "from_hearthdeep"]) and p.has(["ribwall_descent", "from_hearthdeep"]) and p.size() == 2,
		"the Root Stair up to Meridian Watch and the rib passage down to the Descent %s" % str(p))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "hearthdeep has a " + k)
	var shrine: Interactable = _interactables(a, "shrine")[0]
	var altar := false
	for m in shrine.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Heart_Altar.glb"):
			altar = true
	runner.check(altar, "the shrine is the Hearthbound's vigil altar")
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("yselde") and npcs.has("brannoch") and npcs.has("tamsin"), "Yselde, Brannoch and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty() and _kind(res, "heart_vein").is_empty(), "no monsters and no live veins at the vigil")
	for id in ["yselde", "brannoch"]:
		var d := DB.npc(id)
		runner.check(d != null and d.topics.size() >= 2 and d.greeting != "" and d.quest_lines.is_empty(),
			"%s has a greeting and topics, no quest lines yet" % id)
		if d != null:
			for t in d.topics:
				runner.check(d.dialogue.has(str(t["node"])), "%s topic %s has its node" % [id, t["node"]])
	runner.check(DB.npc("yselde").display_name == "Keeper Yselde", "Keeper Yselde")
	await _cleanup()


# ----------------------------------------------------------------- FP-14e
func test_ribwall_descent_first_beat_and_clamp() -> void:
	await _begin("Descent")
	var a := DescentStub.new()
	_setup(a, "ribwall_descent")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_hearthdeep", "from_shallows", "from_vaults", "waypoint"]:
		runner.check(a.spawns.has(sp), "ribwall descent spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p := _portals(a)
	runner.check(p.has(["hearthdeep", "from_descent"]) and p.has(["unmade_shallows", "from_descent"])
		and p.has(["marrow_vaults", "from_descent"]) and p.size() == 3,
		"back up to Hearthdeep, on to the Unmade Shallows and down the skull to the Marrow Vaults (FP-14f) %s" % str(p))
	runner.check(_interactables(a, "sign").size() >= 1, "the Hearthbound marker")
	runner.check(_interactables(a, "chest").size() >= 1, "the hidden ledge's chest")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	var veins := _kind(res, "heart_vein")
	runner.check(veins.size() >= 4, "the first live veins (%d)" % veins.size())
	runner.check(veins.filter(func(h: Hazard) -> bool: return h.return_point != Vector3.INF).size() >= 3,
		"the veins across the roads throw along the road")
	var ev := a.event
	runner.check(ev != null and ev.waves.size() == 9 and not ev.reward_chest, "the First Beat: three waves from three roads")
	var clamp := _switch(a, a.CLAMPED)
	runner.check(clamp != null and clamp.style == "clamp" and clamp.required_flag == a.EVENT, "its clamp waits on the event")
	if ev != null and clamp != null:
		runner.check(not clamp.requirement_met(), "the clamp will not turn while the hall beats")
		ev.wave_started.emit(0)
		await _frames(1)
		var bv := a.beating.filter(func(h: Hazard) -> bool: return h.kind == "heart_vein")
		var bf := a.beating.filter(func(h: Hazard) -> bool: return h.kind == "inversion")
		runner.check(bv.size() == 4 and bf.size() == 2, "the hall wakes: four veins and two folds")
		runner.check(bv.all(func(h: Hazard) -> bool: return h.return_point.distance_to(a.to_global(a.screen(a.HALL))) < 0.1),
			"a beat throws the player into the hall")
		ev.wave_started.emit(1)
		runner.check(a.beating.size() == 6, "only once")
		ev.finish()
		await _frames(1)
		runner.check(GameState.has_flag(a.EVENT) and clamp.requirement_met(), "won, the clamp can be screwed shut")
		var chests := _interactables(a, "chest").size()
		clamp.interact(null)
		await _frames(1)
		runner.check(GameState.has_flag(a.CLAMPED) and a.beating.all(func(h: Hazard) -> bool: return not h.active),
			"clamped, the veins go dark and the folds close")
		runner.check(_interactables(a, "chest").size() == chests + 1, "and the reward chest appears")
	await _cleanup()


func test_unmade_shallows_clamps_and_ysolt() -> void:
	await _begin("Shallows")
	var a := ShallowsStub.new()
	_setup(a, "unmade_shallows")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_descent", "from_heart_chamber", "waypoint"]:
		runner.check(a.spawns.has(sp), "unmade shallows spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p := _portals(a)
	runner.check(p.has(["ribwall_descent", "from_shallows"]) and p.has(["heart_chamber", "from_shallows"]) and p.size() == 2,
		"back to the Ribwall Descent and on down to the Heart Chamber (FP-14g) %s" % str(p))
	runner.check(_interactables(a, "sign").size() >= 1, "the Hearthbound marker")
	runner.check(_interactables(a, "chest").size() >= 1, "the hidden ledge's chest")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	var clamps: Array = []
	for f in a.CLAMPS:
		var s := _switch(a, f)
		if s != null and s.style == "clamp":
			clamps.append(s)
	runner.check(clamps.size() == 3, "three vein clamps (%d)" % clamps.size())
	var per_flag := {}
	for h: Hazard in res["hazards"]:
		var key := "%s/%s" % [h.kind, h.off_flag]
		per_flag[key] = int(per_flag.get(key, 0)) + 1
	for f in a.CLAMPS:
		runner.check(per_flag.get("heart_vein/" + f, 0) == 1, "%s puts out its own vein" % f)
	runner.check(per_flag.get("heart_vein/" + a.STILLED, 0) == 3 and per_flag.get("inversion/" + a.STILLED, 0) == 2,
		"three veins and two folds in the central circle")
	runner.check(_kind(res, "inversion").size() >= 5, "inversions in their rings about the flat")
	var list: Array = res["encounters"].get(a.YSOLT, [])
	runner.check(list.size() == 1 and (list[0] as Enemy).rarity == 2 and (list[0] as Enemy).def.enemy_id == "inverted_cantor",
		"Ysolt is a named rare Inverted Cantor")
	if clamps.size() == 3:
		(clamps[0] as Interactable).interact(null)
		(clamps[1] as Interactable).interact(null)
		await _frames(1)
		runner.check(not GameState.has_flag(a.STILLED), "two clamps are not enough")
		(clamps[2] as Interactable).interact(null)
		await _frames(1)
		runner.check(GameState.has_flag(a.STILLED), "the third stills the circle")
		var live := (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.active and h.off_flag != "")
		runner.check(live.is_empty(), "every vein a clamp holds goes out, the circle's folds close")
	if list.size() == 1:
		var y := list[0] as Enemy
		runner.check(y.elite_name() == "Ysolt the Twice-Born", "her name")
		runner.check(y.combatant.stats.more("life") > 1.6 and is_equal_approx(y.combatant.life, y.combatant.max_life()),
			"her extra life, at full")
		var pl := Player.new()
		a.actors.add_child(pl)
		a.player = pl
		pl.set_physics_process(false)
		pl.set_process(false)
		pl.global_position = a.to_global(Vector3(4, 0, 4))
		(y.brain as SupportBrain).heals_done += 1
		await _frames(2)
		var folds := a.props.get_children().filter(func(c: Node) -> bool: return c is Hazard and c.name.begins_with("YsoltFold"))
		runner.check(a.mend_folds == 1 and folds.size() == 1 and (folds[0] as Hazard).kind == "inversion"
			and (folds[0] as Hazard).lifetime > Hazard.FOLD_WARN, "when she mends, a fold opens under the player")
		pl.queue_free()
		a.player = null
		y.defeated.emit(y)
		await _frames(1)
		runner.check(GameState.has_flag(a.YSOLT_DEFEATED), "her defeat is remembered")
		var items := _interactables(a, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "ember_caul", "she leaves the Ember Caul")
	await _cleanup()
