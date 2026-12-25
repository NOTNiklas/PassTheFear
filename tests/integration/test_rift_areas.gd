extends RefCounted
## FP-13c/d/e: the Rift's hub, its first two areas and their pieces.
## - FP-13c: the rift-anchor switch style (sagging chains draw taut, dark stones light blue), the Rift Gate door
##   (a ward over a still swirl that clears and spins once open) and the beacon shrine;
## - FP-13d: Lampwick Gate's road east (shut until nameless_archivist_defeated), Meridian Watch (hub VI: services,
##   the beacon shrine, Wayfinder Sabeth, Corwen, Old Tamsin), the Region VI routing, ambience and loading screen;
## - FP-13e: the Shattered Approach (the Unmooring and its anchor, the hidden ledge, the exits) and the Drifting
##   Isles (three anchors steady the causeways and collapse the wells; Kessra the Unmoored and the Lodestone).

const SLOT := 98  # never the player's save slots
const FLAGS := ["rift_test_anchor", "rift_test_gate", "nameless_archivist_defeated", "shattered_approach_unmooring",
	"shattered_approach_anchor", "drifting_isles_anchor_east", "drifting_isles_anchor_north",
	"drifting_isles_anchor_west", "drifting_isles_anchored", "drifting_isles_kessra_defeated"]
const AREAS := ["meridian_watch", "shattered_approach", "drifting_isles"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class ApproachStub extends "res://scripts/world/shattered_approach.gd":
	func _ready() -> void:
		pass


class IslesStub extends "res://scripts/world/drifting_isles.gd":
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
	GameState.take_quest_item("lodestone")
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


## True if no monster of the area stands on a crumbling slab.
func _packs_off_crumbles(res: Dictionary) -> bool:
	var slabs := _kind(res, "crumble")
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			for h: Hazard in slabs:
				var d := h.to_local(e.global_position)
				if absf(d.x) <= h.size.x * 0.5 and absf(d.z) <= h.size.y * 0.5:
					return false
	return true


## The chain link of an anchor that hangs lowest (the middle of a slack chain).
func _deepest_link(anchor: Interactable) -> Node3D:
	var best: Node3D = null
	for n in anchor.find_children("RAnChain*", "MeshInstance3D", true, false):
		if best == null or (n as Node3D).position.y < best.position.y:
			best = n
	return best


# ----------------------------------------------------------------- FP-13c
func test_anchor_switch_rift_gate_and_beacon() -> void:
	await _begin("RiftPieces")
	var a := _stub("meridian_watch", false)
	runner.check(LayoutPoint.STYLES[LayoutPoint.SwitchStyle.ANCHOR] == "anchor", "LayoutPoint style anchor")
	var well := a.hazard(Vector3(0, 0, -6), Vector2(5, 5), true, "rift_test_anchor", 0.0, "gravity_well")
	var anchor := a.switch("anchor", "rift_test_anchor", Vector3.ZERO)
	runner.check(anchor.prompt_text == "Drive the anchor", "anchor prompt")
	var model := anchor.get_node_or_null("Model") as Node3D
	runner.check(model != null and model.scene_file_path.ends_with("ENV_Rift_Anchor.glb"), "the switch is a Rift_Anchor")
	var link := _deepest_link(anchor)
	runner.check(link != null and link.position.y < -0.1, "its chains hang slack")
	runner.check(not anchor.anchor_driven() and well.active, "an undriven anchor, an open well")
	anchor.interact(null)
	runner.check(GameState.has_flag("rift_test_anchor") and anchor.anchor_driven() and not well.active,
		"driven, it lights blue and the well collapses")
	await runner.get_tree().create_timer(1.2).timeout
	runner.check(link != null and absf(link.position.y) < 0.02, "its chains drawn taut")
	var b := _stub("meridian_watch", false)
	var again := b.switch("anchor", "rift_test_anchor", Vector3.ZERO)
	var l2 := _deepest_link(again)
	runner.check(again.anchor_driven() and l2 != null and absf(l2.position.y) < 0.02, "rebuilt driven")
	# the Rift Gate
	runner.check(LayoutDoor.MODELS[LayoutDoor.Model.RIFT] == "Rift_Portal", "LayoutDoor model RIFT")
	var flags: Array[String] = ["rift_test_gate"]
	var door := a.door("Rift_Portal", Vector3(0, 0, -10), 0.0, flags, "lodestone", "The ring will not take you.")
	runner.check(not door.is_open and door._ward != null and door._ward.visible, "shut, its ward is dark")
	runner.check(door._swirl != null and not door.rift_spinning(), "and its swirl hangs still")
	GameState.set_flag("rift_test_gate", true)
	await _frames(1)
	runner.check(not door.is_open, "the flag alone does not open it")
	GameState.give_quest_item("lodestone")
	await _frames(1)
	runner.check(door.is_open and door.link.enabled and door.block == null, "flag and Lodestone open the Rift Gate")
	await runner.get_tree().create_timer(2.5).timeout
	runner.check(door.rift_spinning() and not door._ward.visible, "the ward is gone and the swirl turns")
	var d2 := b.door("Rift_Portal", Vector3.ZERO, 0.0, flags, "lodestone")
	runner.check(d2.is_open and d2.block == null and d2.rift_spinning(), "built open and turning")
	# the beacon shrine
	var s := a.shrine(Vector3(6, 0, 0), "Rift_Beacon")
	var sl := s.get_node("ShrineLight") as OmniLight3D
	runner.check(sl.light_color == AreaBase.RIFT_BLUE and sl.position.y > 3.0, "the beacon burns rift blue")
	await _cleanup()


# ----------------------------------------------------------------- FP-13d
func test_markers_routing_and_budgets() -> void:
	for area_id in AREAS:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		var lights := 0
		var wells := 0
		var crumbles := 0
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
			elif m is LayoutHazard and m.kind == "gravity_well":
				wells += 1
			elif m is LayoutHazard and m.kind == "crumble":
				crumbles += 1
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
		runner.check(wells <= 10 and crumbles <= 24, "%s: within the well and slab budgets (%d, %d)" % [area_id, wells, crumbles])
		lay.free()
		runner.check(SceneRouter.hub_of(area_id) == "meridian_watch", "%s belongs to Meridian Watch" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
		runner.check(Music.AMBIENCE.get(area_id) == "void", "%s hums with the void bed" % area_id)
	runner.check(SceneRouter.is_hub("meridian_watch") and not SceneRouter.is_hub("drifting_isles"), "Meridian Watch is the region's hub")
	runner.check(SceneRouter.area_level("meridian_watch") == 26 and SceneRouter.area_level("shattered_approach") == 26
		and SceneRouter.area_level("drifting_isles") == 27, "levels 26–27")
	runner.check(LoadingScreen.REGIONS.get("meridian_watch", "").contains("The Rift"), "the loading screen names Region VI")
	runner.check(DB.quest_item("lodestone") != null and DB.quest_item("lodestone").display_name == "The Lodestone", "the Lodestone")


func test_lampwick_road_east_opens_after_the_archivist() -> void:
	GameState.new_character("warden", "RoadEast")
	var a := _stub("lampwick")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_meridian") and a.spawns.has("from_emberrest"), "lampwick spawn from_meridian")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var road: Interactable = null
	for p in _interactables(a, "portal"):
		if p.target_area == "meridian_watch":
			road = p
	var p := _portals(a)
	runner.check(p.has(["emberrest", "from_lampwick"]) and p.has(["hollow_boulevards", "from_lampwick"]),
		"Lampwick's other ways are still there %s" % str(p))
	runner.check(road != null, "a road east to Meridian Watch")
	if road != null:
		runner.check(road.target_spawn == "from_lampwick", "it lands on the Watch's lamplit road")
		runner.check(not road.requirement_met() and road.locked_text.contains("Archivist"), "folded shut while the Archivist writes")
		GameState.set_flag("nameless_archivist_defeated", true)
		runner.check(road.requirement_met(), "open once the Archivist has fallen")
	await _cleanup()


func test_meridian_watch_is_hub_six() -> void:
	GameState.new_character("warden", "Meridian")
	var a := _stub("meridian_watch")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_lampwick", "from_approach", "from_first_isle", "waypoint"]:
		runner.check(a.spawns.has(sp), "meridian watch spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p := _portals(a)
	runner.check(p.has(["lampwick", "from_meridian"]) and p.has(["shattered_approach", "from_watch"]),
		"the road back to Lampwick Gate and the bridge on to the Approach %s" % str(p))
	for k in ["shrine", "stash", "trader", "smithy", "waypoint"]:
		runner.check(_interactables(a, k).size() == 1, "meridian watch has a " + k)
	var shrine: Interactable = _interactables(a, "shrine")[0]
	var beacon := false
	for m in shrine.get_children():
		if m is Node3D and (m as Node3D).scene_file_path.ends_with("ENV_Rift_Beacon.glb"):
			beacon = true
	runner.check(beacon, "the shrine is the Wayfinders' beacon")
	var npcs: Array = []
	for n in _interactables(a, "npc"):
		npcs.append(n.npc_id)
	runner.check(npcs.has("sabeth") and npcs.has("corwen") and npcs.has("tamsin"), "Sabeth, Corwen and Old Tamsin %s" % str(npcs))
	runner.check(res["encounters"].is_empty(), "no monsters at the Watch")
	for id in ["sabeth", "corwen"]:
		var d := DB.npc(id)
		runner.check(d != null and d.topics.size() >= 2 and d.greeting != "", "%s has a greeting and topics" % id)
		if d != null:
			for t in d.topics:
				runner.check(d.dialogue.has(str(t["node"])), "%s topic %s has its node" % [id, t["node"]])
	runner.check(DB.npc("sabeth").display_name == "Wayfinder Sabeth", "Wayfinder Sabeth")
	await _cleanup()


# ----------------------------------------------------------------- FP-13e
func test_shattered_approach_unmooring_and_anchor() -> void:
	await _begin("Approach")
	var a := ApproachStub.new()
	_setup(a, "shattered_approach")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_watch", "from_isles", "from_spire", "waypoint"]:
		runner.check(a.spawns.has(sp), "shattered approach spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p := _portals(a)
	runner.check(p.has(["meridian_watch", "from_approach"]) and p.has(["drifting_isles", "from_approach"])
		and p.has(["inverted_spire", "from_approach"]) and p.size() == 3,
		"back to Meridian Watch, on to the Drifting Isles and down the Inverted Spire's stair (FP-13f) %s" % str(p))
	runner.check(_interactables(a, "chest").size() >= 1, "the hidden ledge's chest")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	runner.check(_packs_off_crumbles(res), "no monster stands on a crumbling slab")
	var slabs := _kind(res, "crumble")
	runner.check(slabs.size() >= 5 and slabs.all(func(h: Hazard) -> bool: return h.return_point != Vector3.INF),
		"crumbling slabs, each falling back towards an island (%d)" % slabs.size())
	runner.check(_kind(res, "gravity_well").size() >= 3, "gravity wells among the packs and on a bridge")
	var ev := a.event
	runner.check(ev != null and ev.waves.size() == 9 and not ev.reward_chest, "the Unmooring: three waves over three bridges")
	var anchor := _switch(a, a.ANCHOR)
	runner.check(anchor != null and anchor.style == "anchor" and anchor.required_flag == a.EVENT, "its anchor waits on the event")
	if ev != null and anchor != null:
		runner.check(not anchor.requirement_met(), "the anchor will not bite while the island heaves")
		ev.wave_started.emit(0)
		await _frames(1)
		var wells := a.unmoored.filter(func(h: Hazard) -> bool: return h.kind == "gravity_well")
		var edge := a.unmoored.filter(func(h: Hazard) -> bool: return h.kind == "crumble")
		runner.check(wells.size() == 2 and edge.size() == a.EDGE_TILES, "it tears loose: two wells and a crumbling rim")
		runner.check(edge.all(func(h: Hazard) -> bool: return h.return_point.distance_to(a.to_global(a.screen(a.CENTRAL))) < 0.1),
			"a fall from the rim lands back towards the island's heart")
		ev.wave_started.emit(1)
		runner.check(a.unmoored.size() == 2 + a.EDGE_TILES, "only once")
		ev.finish()
		await _frames(1)
		runner.check(GameState.has_flag(a.EVENT) and anchor.requirement_met(), "won, the anchor can be driven")
		var chests := _interactables(a, "chest").size()
		anchor.interact(null)
		await _frames(1)
		runner.check(GameState.has_flag(a.ANCHOR) and a.unmoored.all(func(h: Hazard) -> bool: return not h.active),
			"driven, the wells fold and the rim steadies")
		runner.check(_interactables(a, "chest").size() == chests + 1, "and the reward chest appears")
	await _cleanup()


func test_drifting_isles_anchors_and_kessra() -> void:
	await _begin("Isles")
	var a := IslesStub.new()
	_setup(a, "drifting_isles")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_approach", "from_void_heart", "waypoint"]:
		runner.check(a.spawns.has(sp), "drifting isles spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	var p := _portals(a)
	runner.check(p.has(["shattered_approach", "from_isles"]) and p.has(["void_heart", "from_isles"]) and p.size() == 2,
		"back to the Shattered Approach, through the hanging ring to the Void Heart (FP-13g) %s" % str(p))
	runner.check(_interactables(a, "sign").size() >= 1, "the Wayfinders' marker")
	runner.check(_interactables(a, "chest").size() >= 1, "the hidden ledge's chest")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	runner.check(_packs_off_crumbles(res), "no monster stands on a crumbling slab")
	var anchors: Array = []
	for f in a.ANCHORS:
		var s := _switch(a, f)
		if s != null and s.style == "anchor":
			anchors.append(s)
	runner.check(anchors.size() == 3, "three rift anchors (%d)" % anchors.size())
	var per_flag := {}
	for h: Hazard in res["hazards"]:
		var key := "%s/%s" % [h.kind, h.off_flag]
		per_flag[key] = int(per_flag.get(key, 0)) + 1
	for f in a.ANCHORS:
		runner.check(per_flag.get("gravity_well/" + f, 0) == 1 and per_flag.get("crumble/" + f, 0) >= 5,
			"%s holds its isle's well and steadies a causeway" % f)
	runner.check(per_flag.get("gravity_well/" + a.ANCHORED, 0) == 3, "three wells round the central isle")
	var slabs := _kind(res, "crumble")
	runner.check(slabs.all(func(h: Hazard) -> bool: return h.return_point != Vector3.INF), "every slab falls back towards an isle")
	var list: Array = res["encounters"].get(a.KESSRA, [])
	runner.check(list.size() == 1 and (list[0] as Enemy).rarity == 2 and (list[0] as Enemy).def.enemy_id == "rift_stalker",
		"Kessra is a named rare Rift Stalker")
	if anchors.size() == 3:
		(anchors[0] as Interactable).interact(null)
		(anchors[1] as Interactable).interact(null)
		await _frames(1)
		runner.check(not GameState.has_flag(a.ANCHORED), "two anchors are not enough")
		(anchors[2] as Interactable).interact(null)
		await _frames(1)
		runner.check(GameState.has_flag(a.ANCHORED), "the third stills the ring")
		var open := (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.active and h.off_flag != "")
		runner.check(open.is_empty(), "every well an anchor holds collapses, every causeway steadies")
	if list.size() == 1:
		var k := list[0] as Enemy
		runner.check(k.elite_name() == "Kessra the Unmoored", "her name")
		runner.check(k.combatant.stats.more("life") > 1.7 and is_equal_approx(k.combatant.life, k.combatant.max_life()),
			"her extra life, at full")
		var h := a.leap_landed()
		runner.check(h != null and h.kind == "gravity_well" and h.lifetime > 0.0 and a.leap_wells == 1,
			"where her leap lands, a short-lived well opens")
		k.defeated.emit(k)
		await _frames(1)
		runner.check(GameState.has_flag(a.KESSRA_DEFEATED), "her defeat is remembered")
		var items := _interactables(a, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "lodestone", "she leaves the Lodestone")
	await _cleanup()
