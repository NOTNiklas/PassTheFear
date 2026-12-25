extends RefCounted
## FP-13f/g: the Rift's depths (REGION_THE_RIFT.md §4.4–4.6, §14).
## - routing (levels 28–30, hub Meridian Watch, the void bed, loading art) and every marker pointing at existing
##   content; the Shattered Approach's stair and the Drifting Isles' hanging ring are portals now;
## - the Inverted Spire: rooms, crumbling floors that drop the player back towards the room's middle, wells in the
##   stairwells, the hidden ledge's chest, about fifty monsters never on a slab, the way on to the Bound Orbit;
## - Vharos, the Bound Orbit: data, two phases per §4.5, the placeholder model; phase 2's gravity-well pools and
##   three voidspawn; the defeat sets `vharos_defeated`, leaves the Star-Chart and opens the portal to Meridian Watch;
## - the Void Heart: the approach and the Rift Gate that needs the Lodestone AND the Star-Chart;
## - the Void Architect: data, three phases per §4.6, the placeholder model; phase 2's rift stalkers and wells,
##   phase 3's voidspawn, crumbling pools and the Unmaking (18 crumbling tiles that fall back towards the centre); the
##   defeat sets `void_architect_defeated` and opens the portal home.

const SLOT := 96
const FLAGS := ["vharos_defeated", "void_architect_defeated"]
const ITEMS := ["lodestone", "star_chart"]
const AREAS := ["inverted_spire", "bound_orbit", "void_heart"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class SpireStub extends "res://scripts/world/inverted_spire.gd":
	func _ready() -> void:
		pass


class OrbitStub extends "res://scripts/world/bound_orbit.gd":
	func _ready() -> void:
		pass


class HeartStub extends "res://scripts/world/void_heart.gd":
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
	for item in ITEMS:
		if GameState.has_quest_item(item):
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


func _build(a: AreaBase, area_id: String) -> Dictionary:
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
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	return res


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _portals(a: AreaBase) -> Array:
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	return p


func _kind(res: Dictionary, kind: String) -> Array:
	return (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.kind == kind)


func _count_enemies(res: Dictionary) -> int:
	var n := 0
	for id in res["encounters"]:
		n += (res["encounters"][id] as Array).size()
	return n


func _off_slabs(res: Dictionary) -> bool:
	var slabs := _kind(res, "crumble")
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			for h: Hazard in slabs:
				var d := h.to_local(e.global_position)
				if absf(d.x) <= h.size.x * 0.5 and absf(d.z) <= h.size.y * 0.5:
					return false
	return true


func _placeholder(id: String, glb: String, others: Array) -> void:
	var d := DB.enemy(id)
	var path := AssetRegistry.resolve("enemy:" + id, d.model_path)
	runner.check(path.ends_with(glb), "%s: placeholder %s (%s)" % [id, glb, path])
	for other in others:
		var o := DB.enemy(other)
		runner.check(AssetRegistry.resolve("enemy:" + other, o.model_path) != path or not d.model_tint.is_equal_approx(o.model_tint)
			or not is_equal_approx(d.model_scale, o.model_scale), "%s does not look like %s" % [id, other])


func test_routing_and_markers() -> void:
	var levels := {"inverted_spire": 28, "bound_orbit": 29, "void_heart": 30}
	for area_id in AREAS:
		runner.check(SceneRouter.AREAS.has(area_id) and SceneRouter.area_level(area_id) == levels[area_id],
			"%s, level %d" % [area_id, levels[area_id]])
		runner.check(SceneRouter.hub_of(area_id) == "meridian_watch" and Music.AMBIENCE.get(area_id, "") == "void",
			"%s respawns at Meridian Watch, hums with the void bed" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
		var lay := _layout_of(area_id)
		var bad: Array = []
		var lights := 0
		var wells := 0
		var slabs := 0
		for m in lay.markers():
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutHazard and m.kind == "gravity_well":
				wells += 1
			elif m is LayoutHazard and m.kind == "crumble":
				slabs += 1
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
			elif m is LayoutBoss:
				if DB.enemy(m.enemy_id) == null or DB.boss(m.enemy_id) == null:
					bad.append("boss " + m.enemy_id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lights <= 12, "%s: at most twelve dynamic lights (%d)" % [area_id, lights])
		runner.check(wells <= 10 and slabs <= 24, "%s: within the well and slab budgets (%d, %d)" % [area_id, wells, slabs])
		lay.free()
	# the Approach's stair and the Isles' hanging ring lead on now
	for pair in [["shattered_approach", "inverted_spire", "from_approach", "from_spire"],
			["drifting_isles", "void_heart", "from_isles", "from_void_heart"]]:
		var lay := _layout_of(pair[0])
		var way: LayoutPoint = null
		var back := false
		for m in lay.markers():
			if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == pair[1]:
				way = m
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN and m.spawn_name == pair[3]:
				back = true
		runner.check(way != null and way.target_spawn == pair[2] and back, "%s leads on to %s and back (%s)" % [pair[0], pair[1], pair[3]])
		lay.free()
	var chart := DB.quest_item("star_chart")
	runner.check(chart != null and chart.display_name == "The Star-Chart", "the Star-Chart")


func test_inverted_spire() -> void:
	await _begin("Spire")
	var a := SpireStub.new()
	var res := _build(a, "inverted_spire")
	for sp in ["default", "from_approach", "from_orbit", "waypoint"]:
		runner.check(a.spawns.has(sp), "inverted_spire spawn point " + sp)
	var p := _portals(a)
	runner.check(p.has(["shattered_approach", "from_spire"]) and p.has(["bound_orbit", "from_spire"]) and p.size() == 2,
		"the stair up to the Approach, the orrery stair down to the Bound Orbit %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	runner.check(_interactables(a, "chest").size() == 1, "the hidden ledge's chest (S6)")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	runner.check(_off_slabs(res), "no monster stands on a crumbling slab")
	var kinds := {}
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			kinds[e.def.enemy_id] = true
	for id in ["shard_sentinel", "void_seer", "rift_weaver"]:
		runner.check(kinds.has(id), "the Spire's keepers include %s" % id)
	var slabs := _kind(res, "crumble")
	runner.check(slabs.size() >= 12, "crumbling floors (%d slabs)" % slabs.size())
	var centres: Array = []
	for q in a.room_centres():
		centres.append(a.to_global(a.screen(q)))
	runner.check(slabs.all(func(h: Hazard) -> bool: return centres.any(func(c: Vector3) -> bool: return h.return_point.distance_to(c) < 0.1)),
		"every slab drops the player back towards its room's middle")
	runner.check(_kind(res, "gravity_well").size() >= 4, "wells hang in the stairwells (%d)" % _kind(res, "gravity_well").size())
	runner.check(res["bosses"].is_empty(), "no boss in the Spire itself")
	await _cleanup()


func test_vharos_data_and_phases() -> void:
	var d := DB.enemy("vharos")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "Vharos, the Bound Orbit", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("selvane").base_life, "stronger than Selvane")
	runner.check(d.resistances.get("chaos", 0.0) >= 40.0 and d.resistances.get("fire", 0.0) < 0.0, "of the deep: resists chaos, fire burns")
	_placeholder("vharos", "BOS_SlagOverseer_HQ.glb", ["slag_overseer", "corallith", "cinder_construct"])
	var bd := DB.boss("vharos")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.b > 0.9, "boss data: a guaranteed rare, cold blue accent")
	var ph := DB.phases_of("vharos")
	runner.check(ph.size() == 2, "two phases")
	if ph.size() != 2:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	runner.check(Array(p1.patterns) == ["cleave", "slam", "leap"], "phase 1: cleave, slam, leap")
	runner.check(p2.pool_kind == "gravity_well" and p2.pool_interval > 0.0, "phase 2: gravity wells under the player")
	runner.check(p2.summon_enemy_id == "voidspawn" and p2.summon_count == 3 and is_equal_approx(p2.summon_echo_time, 0.0),
		"phase 2: three voidspawn")
	runner.check(Array(p2.patterns).has("volley") and p2.volley_count == 7, "phase 2: a volley of 7 shards")


func test_bound_orbit_and_vharos() -> void:
	await _begin("Orbit")
	var a := OrbitStub.new()
	var res := _build(a, "bound_orbit")
	for sp in ["default", "from_spire", "waypoint"]:
		runner.check(a.spawns.has(sp), "bound_orbit spawn point " + sp)
	runner.check(_portals(a) == [["inverted_spire", "from_orbit"]], "the orrery stair back up %s" % str(_portals(a)))
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "vharos", "Vharos waits")
	if bosses.size() != 1:
		await _cleanup()
		return
	var b := bosses[0] as Boss
	runner.check(b.combatant.level == 30, "level 29 + 1 (%d)" % b.combatant.level)
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1, "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.55, "physical", null)
	runner.check(b.phase == 2, "phase 2 below half life")
	var pool := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(pool != null and pool.kind == "gravity_well", "a gravity well opens under the player")
	var spawn: Array = b._summon(b.current_phase(), a)
	runner.check(spawn.size() == 3 and spawn.all(func(e): return e.def.enemy_id == "voidspawn" and not e.is_echo),
		"three voidspawn tumble out of the rings")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("vharos"), "boss_defeated vharos")
	runner.check(GameState.has_flag("vharos_defeated"), "the defeat sets vharos_defeated")
	var items := _interactables(a, "quest_item")
	runner.check(items.size() == 1 and items[0].item_id == "star_chart", "he leaves the Star-Chart")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(a).has(["meridian_watch", "default"]), "the portal home to Meridian Watch opens")
	await _cleanup()


func test_void_heart_and_the_rift_gate() -> void:
	await _begin("Heart")
	var a := HeartStub.new()
	var res := _build(a, "void_heart")
	for sp in ["default", "from_isles", "waypoint"]:
		runner.check(a.spawns.has(sp), "void_heart spawn point " + sp)
	runner.check(_portals(a) == [["drifting_isles", "from_void_heart"]], "the hanging ring back %s" % str(_portals(a)))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var n := _count_enemies(res)
	runner.check(n >= 8 and n <= 16, "two approach packs (%d monsters)" % n)
	runner.check(res["bosses"].size() == 1 and (res["bosses"][0] as Enemy).def.enemy_id == "void_architect"
		and (res["bosses"][0] as Enemy).combatant.level == 31, "the Void Architect waits, level 30 + 1")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one Rift Gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate._ward != null and not gate.rift_spinning(), "the Rift Gate: a dark ward over a still swirl")
		runner.check(gate.required_items() == PackedStringArray(["lodestone", "star_chart"]),
			"the gate asks for the Lodestone and the Star-Chart %s" % gate.required_items())
		runner.check(not gate.is_open and not gate.conditions_met(), "shut with neither")
		GameState.give_quest_item("lodestone")
		await _frames(2)
		runner.check(not gate.is_open and not a.gate_ready(), "the Lodestone alone is not enough")
		GameState.take_quest_item("lodestone")
		GameState.give_quest_item("star_chart")
		await _frames(2)
		runner.check(not gate.is_open, "the Star-Chart alone is not enough")
		GameState.give_quest_item("lodestone")
		await _frames(2)
		runner.check(gate.conditions_met() and gate.is_open and a.gate_ready(), "the Lodestone and the Star-Chart together open the gate")
		await runner.get_tree().create_timer(2.5).timeout
		runner.check(gate.rift_spinning(), "and its swirl turns")
	await _cleanup()


func test_void_architect_data_and_phases() -> void:
	var d := DB.enemy("void_architect")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "The Void Architect", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("nameless_archivist").base_life, "stronger than the Nameless Archivist")
	runner.check(d.model_tint.r > d.model_tint.g and d.model_tint.b > d.model_tint.g, "tinted magenta")
	_placeholder("void_architect", "BOS_AshKing_HQ.glb", ["ash_king", "drowned_emperor", "vharos"])
	var bd := DB.boss("void_architect")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.r > 0.8 and bd.accent_color.b > 0.8,
		"boss data: a guaranteed rare, magenta accent")
	var ph := DB.phases_of("void_architect")
	runner.check(ph.size() == 3, "three phases")
	if ph.size() != 3:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	var p3: BossPhaseData = ph[2]
	runner.check(Array(p1.patterns) == ["cleave", "cleave", "slam"] and p1.ranged_pattern == "volley"
		and p1.volley_count == 7 and is_equal_approx(p1.volley_spread, 60.0), "phase 1: cleave, cleave, slam; a 7-shard volley at range")
	runner.check(is_equal_approx(p2.life_threshold, 0.66) and Array(p2.patterns) == ["cleave", "slam", "volley", "rifts"]
		and p2.rift_count == 4 and p2.ranged_pattern == "leap", "phase 2 at 66 %: rifts (4), leap at range")
	runner.check(p2.summon_enemy_id == "rift_stalker" and p2.summon_count == 2 and is_equal_approx(p2.summon_radius, 6.0),
		"phase 2: two rift stalkers at 6 m")
	runner.check(p2.pool_kind == "gravity_well" and is_equal_approx(p2.pool_interval, 7.0), "phase 2: gravity wells every 7 s")
	runner.check(is_equal_approx(p3.life_threshold, 0.33) and p3.volley_count == 11 and is_equal_approx(p3.volley_spread, 100.0)
		and p3.rift_count == 6 and is_equal_approx(p3.speed_mult, 0.75), "phase 3 at 33 %: 11 shards in 100°, rifts (6), faster")
	runner.check(is_equal_approx(p3.nova_interval, 10.0) and is_equal_approx(p3.nova_radius, 7.0), "phase 3: the frame tightens (nova 10 s, r 7)")
	runner.check(p3.summon_enemy_id == "voidspawn" and p3.summon_count == 3, "phase 3: three voidspawn")
	runner.check(p3.edge_kind == "crumble" and is_equal_approx(p3.edge_radius, 12.0) and p3.pool_kind == "crumble",
		"phase 3: the Unmaking at 12 m, the floor drops out under the player")


func test_void_architect_fight() -> void:
	await _begin("Architect")
	var a := HeartStub.new()
	var res := _build(a, "void_heart")
	var bosses: Array = res["bosses"]
	if bosses.size() != 1:
		runner.check(false, "the Void Architect is built")
		await _cleanup()
		return
	var b := bosses[0] as Boss
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1 and b.current_phase().ranged_pattern == "volley", "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	runner.check(b.phase == 2, "phase 2 below 66 %")
	var well := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(well != null and well.kind == "gravity_well", "a gravity well under the player")
	var stalkers: Array = b._summon(b.current_phase(), a)
	runner.check(stalkers.size() == 2 and stalkers.all(func(e): return e.def.enemy_id == "rift_stalker"), "two rift stalkers")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 33 %")
	var ph := b.current_phase()
	var spawn: Array = b._summon(ph, a)
	runner.check(spawn.size() == 3 and spawn.all(func(e): return e.def.enemy_id == "voidspawn"), "three voidspawn")
	var drop := b.spawn_pool(a, b.global_position + Vector3(4, 0, 0), ph)
	runner.check(drop != null and drop.kind == "crumble" and drop.return_point.distance_to(b.arena_center) < 0.1,
		"the floor drops out under the player, a fall comes back towards the centre")
	b._clear_edge()
	b.build_edge(a, ph)
	var tiles := 0
	var inward := true
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "crumble":
			tiles += 1
			inward = inward and (d as Hazard).return_point.distance_to(b.arena_center) < 0.1
	runner.check(tiles == 18 and inward, "the Unmaking: 18 crumbling tiles round the rim, each falling back inward (%d)" % tiles)
	# the Unmaking stays on the platform: every tile inside the heart's rim
	var heart := a.to_global(a.screen(a.ISLES[2]))
	runner.check(b._edge_decals.all(func(d) -> bool: return (d as Node3D).global_position.distance_to(heart) < a.RADII[2] - 2.0),
		"the Unmaking's tiles all lie on the platform")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("void_architect"), "boss_defeated void_architect (Q29)")
	runner.check(GameState.has_flag("void_architect_defeated"), "the defeat sets void_architect_defeated")
	runner.check(b._edge_decals.is_empty(), "the Unmaking ends with the Architect")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(a).has(["meridian_watch", "default"]), "the portal home to Meridian Watch opens")
	await _cleanup()
