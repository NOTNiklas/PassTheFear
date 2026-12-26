extends RefCounted
## FP-14f/g: the Heart's depths (REGION_HEART_BENEATH.md §4.4–4.6, §14).
## - routing (levels 33–35, hub Hearthdeep, the hollow and heartbeat beds, loading art) and every marker pointing at
##   existing content; the Ribwall Descent's skull and the Unmade Shallows' east road are portals now;
## - the Marrow Vaults: halls, veins across the stairs and in the floors (aimed along the roads), folds in the junction
##   and the ledge passage, the hidden ledge's chest, about fifty monsters, the way on to the Cradle of Ash;
## - Hesk the Ribkeeper: data, two phases per §4.5, the placeholder model; phase 2's heart-vein pools and three marrow
##   crawlers; the defeat sets `hesk_defeated`, leaves the Marrow Seal and opens the portal to Hearthdeep;
## - the Heart Chamber: the approach and the Heart Gate that needs the Ember Caul AND the Marrow Seal;
## - Kaerunis, Firstborn of the Ash: data, four phases per §4.6, the largest placeholder of all bosses; phase 2's
##   hounds and vein pools, phase 3's Heartwall (18 veins that throw inward), inversion pools and crawlers, phase 4's
##   Unbeing (18 crumbling tiles) that replaces the Heartwall; the defeat sets `kaerunis_defeated`, opens the portal home
##   and fires the epilogue hook.

const SLOT := 97
const FLAGS := ["hesk_defeated", "kaerunis_defeated"]
const ITEMS := ["ember_caul", "marrow_seal"]
const AREAS := ["marrow_vaults", "cradle_of_ash", "heart_chamber"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class VaultsStub extends "res://scripts/world/marrow_vaults.gd":
	func _ready() -> void:
		pass


class CradleStub extends "res://scripts/world/cradle_of_ash.gd":
	func _ready() -> void:
		pass


class ChamberStub extends "res://scripts/world/heart_chamber.gd":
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


func _placeholder(id: String, glb: String, others: Array) -> void:
	var d := DB.enemy(id)
	var path := AssetRegistry.resolve("enemy:" + id, d.model_path)
	runner.check(path.ends_with(glb), "%s: placeholder %s (%s)" % [id, glb, path])
	for other in others:
		var o := DB.enemy(other)
		runner.check(AssetRegistry.resolve("enemy:" + other, o.model_path) != path or not d.model_tint.is_equal_approx(o.model_tint)
			or not is_equal_approx(d.model_scale, o.model_scale), "%s does not look like %s" % [id, other])


func test_routing_and_markers() -> void:
	var levels := {"marrow_vaults": 33, "cradle_of_ash": 34, "heart_chamber": 35}
	var beds := {"marrow_vaults": "hollow", "cradle_of_ash": "hollow", "heart_chamber": "heartbeat"}
	for area_id in AREAS:
		runner.check(SceneRouter.AREAS.has(area_id) and SceneRouter.area_level(area_id) == levels[area_id],
			"%s, level %d" % [area_id, levels[area_id]])
		runner.check(SceneRouter.hub_of(area_id) == "hearthdeep" and Music.AMBIENCE.get(area_id, "") == beds[area_id],
			"%s respawns at Hearthdeep, sounds the %s bed" % [area_id, beds[area_id]])
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
		var lay := _layout_of(area_id)
		var bad: Array = []
		var lights := 0
		var veins := 0
		var folds := 0
		for m in lay.markers():
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutHazard and m.kind == "heart_vein":
				veins += 1
			elif m is LayoutHazard and m.kind == "inversion":
				folds += 1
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
		runner.check(veins <= 12 and folds <= 8, "%s: within the vein and inversion budgets (%d, %d)" % [area_id, veins, folds])
		lay.free()
	# the Descent's skull and the Shallows' east road lead on now
	for pair in [["ribwall_descent", "marrow_vaults", "from_descent", "from_vaults"],
			["unmade_shallows", "heart_chamber", "from_shallows", "from_heart_chamber"]]:
		var lay := _layout_of(pair[0])
		var way: LayoutPoint = null
		var back := false
		var signs := 0
		for m in lay.markers():
			if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == pair[1]:
				way = m
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN and m.spawn_name == pair[3]:
				back = true
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN:
				signs += 1
		runner.check(way != null and way.target_spawn == pair[2] and back, "%s leads on to %s and back (%s)" % [pair[0], pair[1], pair[3]])
		runner.check(signs == 1, "%s: the placeholder sign is gone, the Hearthbound marker stays (%d)" % [pair[0], signs])
		lay.free()
	var seal := DB.quest_item("marrow_seal")
	runner.check(seal != null and seal.display_name == "The Marrow Seal", "the Marrow Seal")


func test_marrow_vaults() -> void:
	await _begin("Vaults")
	var a := VaultsStub.new()
	var res := _build(a, "marrow_vaults")
	for sp in ["default", "from_descent", "from_cradle", "waypoint"]:
		runner.check(a.spawns.has(sp), "marrow_vaults spawn point " + sp)
	var p := _portals(a)
	runner.check(p.has(["ribwall_descent", "from_vaults"]) and p.has(["cradle_of_ash", "from_vaults"]) and p.size() == 2,
		"the skull stair up to the Descent, the marrow stair down to the Cradle %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var chests := _interactables(a, "chest")
	var want := a.to_global(a.screen(a.LEDGE_CHEST))
	runner.check(chests.size() == 1 and (chests[0] as Node3D).global_position.distance_to(want) < 1.0,
		"the hidden ledge's chest (S7) at LEDGE_CHEST")
	var n := _count_enemies(res)
	runner.check(n >= 40 and n <= 60, "about fifty monsters (%d)" % n)
	var kinds := {}
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			kinds[e.def.enemy_id] = true
	for id in ["rib_warden", "ash_clot", "inverted_cantor"]:
		runner.check(kinds.has(id), "the vaults' keepers include %s" % id)
	var veins := _kind(res, "heart_vein")
	var folds := _kind(res, "inversion")
	runner.check(veins.size() >= 8, "veins in the floors and across the stairs (%d)" % veins.size())
	runner.check(folds.size() >= 3, "inversions in the junction and the ledge passage (%d)" % folds.size())
	runner.check(veins.all(func(h: Hazard) -> bool: return h.return_point != Vector3.INF),
		"every vein throws the player along a road, never into a wall")
	runner.check(res["bosses"].is_empty(), "no boss in the Vaults themselves")
	await _cleanup()


func test_hesk_data_and_phases() -> void:
	var d := DB.enemy("hesk")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "Hesk the Ribkeeper", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("vharos").base_life, "stronger than Vharos")
	runner.check(d.resistances.get("fire", 0.0) >= 45.0 and d.resistances.get("cold", 0.0) < 0.0,
		"of the god's ash-blood: resists fire, cold stops it")
	_placeholder("hesk", "ENM_Gnarlmaw_HQ.glb", ["gnarlmaw", "anvilheart"])
	var bd := DB.boss("hesk")
	runner.check(bd != null and bd.guaranteed_rare >= 1, "boss data: a guaranteed rare")
	var ph := DB.phases_of("hesk")
	runner.check(ph.size() == 2, "two phases")
	if ph.size() != 2:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	runner.check(Array(p1.patterns) == ["cleave", "slam", "leap"], "phase 1: cleave, slam, leap")
	runner.check(is_equal_approx(p2.life_threshold, 0.5) and p2.pool_kind == "heart_vein" and p2.pool_interval > 0.0,
		"phase 2 at half life: heart-vein pools under the player")
	runner.check(p2.summon_enemy_id == "marrow_crawler" and p2.summon_count == 3, "phase 2: three marrow crawlers")
	runner.check(Array(p2.patterns).has("volley") and p2.volley_count == 7, "phase 2: a volley of 7 bone shards")


func test_cradle_and_hesk() -> void:
	await _begin("Cradle")
	var a := CradleStub.new()
	var res := _build(a, "cradle_of_ash")
	for sp in ["default", "from_vaults", "waypoint"]:
		runner.check(a.spawns.has(sp), "cradle_of_ash spawn point " + sp)
	runner.check(_portals(a) == [["marrow_vaults", "from_cradle"]], "the marrow stair back up %s" % str(_portals(a)))
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "hesk", "Hesk waits")
	if bosses.size() != 1:
		await _cleanup()
		return
	var b := bosses[0] as Boss
	runner.check(b.combatant.level == 35, "level 34 + 1 (%d)" % b.combatant.level)
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1, "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.55, "physical", null)
	runner.check(b.phase == 2, "phase 2 below half life")
	var pool := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(pool != null and pool.kind == "heart_vein", "a heart vein opens under the player")
	var spawn: Array = b._summon(b.current_phase(), a)
	runner.check(spawn.size() == 3 and spawn.all(func(e): return e.def.enemy_id == "marrow_crawler"),
		"three marrow crawlers come up out of the cracks")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 3.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("hesk"), "boss_defeated hesk")
	runner.check(GameState.has_flag("hesk_defeated"), "the defeat sets hesk_defeated")
	var items := _interactables(a, "quest_item")
	runner.check(items.size() == 1 and items[0].item_id == "marrow_seal", "he leaves the Marrow Seal")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(a).has(["hearthdeep", "default"]), "the portal home to Hearthdeep opens")
	await _cleanup()


func test_heart_chamber_and_the_heart_gate() -> void:
	await _begin("Chamber")
	var a := ChamberStub.new()
	var res := _build(a, "heart_chamber")
	for sp in ["default", "from_shallows", "waypoint"]:
		runner.check(a.spawns.has(sp), "heart_chamber spawn point " + sp)
	runner.check(_portals(a) == [["unmade_shallows", "from_heart_chamber"]], "the road back up %s" % str(_portals(a)))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var n := _count_enemies(res)
	runner.check(n >= 8 and n <= 16, "two approach packs (%d monsters)" % n)
	runner.check(res["bosses"].size() == 1 and (res["bosses"][0] as Enemy).def.enemy_id == "kaerunis"
		and (res["bosses"][0] as Enemy).combatant.level == 36, "Kaerunis waits, level 35 + 1")
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one Heart Gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate._membrane != null and not gate.heart_parted(), "the Heart Gate: its membrane hangs shut")
		runner.check(gate.required_items() == PackedStringArray(["ember_caul", "marrow_seal"]),
			"the gate asks for the Ember Caul and the Marrow Seal %s" % gate.required_items())
		runner.check(not gate.is_open and not gate.conditions_met(), "shut with neither")
		GameState.give_quest_item("ember_caul")
		await _frames(2)
		runner.check(not gate.is_open and not a.gate_ready(), "the Ember Caul alone is not enough")
		GameState.take_quest_item("ember_caul")
		GameState.give_quest_item("marrow_seal")
		await _frames(2)
		runner.check(not gate.is_open, "the Marrow Seal alone is not enough")
		GameState.give_quest_item("ember_caul")
		await _frames(2)
		runner.check(gate.conditions_met() and gate.is_open and a.gate_ready(), "the Ember Caul and the Marrow Seal together open the gate")
		await runner.get_tree().create_timer(2.5).timeout
		runner.check(gate.heart_parted(), "and its membrane draws up into the arch")
	await _cleanup()


func test_kaerunis_data_and_phases() -> void:
	var d := DB.enemy("kaerunis")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "Kaerunis, Firstborn of the Ash", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("void_architect").base_life and d.base_life > DB.enemy("hesk").base_life,
		"stronger than the Void Architect and Hesk")
	runner.check(d.damage_type == "fire" and d.resistances.get("fire", 0.0) >= 60.0 and d.resistances.get("cold", 0.0) < 0.0,
		"the god of the ash: fire, resists fire, cold is the answer")
	runner.check(d.model_tint.r > 1.0 and d.model_tint.r > d.model_tint.g * 2.5 and d.model_tint.r > d.model_tint.b * 2.5,
		"tinted deep ember-red")
	_placeholder("kaerunis", "ENM_ThornMother_HQ.glb", ["thorn_mother", "sunswallower"])
	# the most imposing of all bosses: the largest model scale and the tallest on screen
	var heights := {}
	var tallest := ""
	var tallest_h := 0.0
	var largest := true
	for id in DB.enemies:
		var e: EnemyDefinition = DB.enemies[id]
		if e.archetype != "boss":
			continue
		if id != "kaerunis" and e.model_scale >= d.model_scale:
			largest = false
		var path := AssetRegistry.resolve("enemy:" + id, e.model_path)
		if not heights.has(path):
			heights[path] = float(AssetCheck.inspect(path).get("height", 0.0))
		var h: float = heights[path] * e.model_scale
		if h > tallest_h:
			tallest_h = h
			tallest = id
	runner.check(largest, "Kaerunis has the largest model scale of all bosses (%.2f)" % d.model_scale)
	runner.check(tallest == "kaerunis", "and stands the tallest of all bosses (%s, %.1f m)" % [tallest, tallest_h])
	var bd := DB.boss("kaerunis")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.r > 0.9 and bd.accent_color.g < 0.4,
		"boss data: a guaranteed rare, ember-red accent")
	var ph := DB.phases_of("kaerunis")
	runner.check(ph.size() == 4, "four phases")
	if ph.size() != 4:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	var p3: BossPhaseData = ph[2]
	var p4: BossPhaseData = ph[3]
	runner.check(Array(p1.patterns) == ["cleave", "cleave", "slam"] and p1.ranged_pattern == "volley"
		and p1.volley_count == 7 and is_equal_approx(p1.volley_spread, 60.0), "phase 1: cleave, cleave, slam; a 7-ember volley at range")
	runner.check(is_equal_approx(p2.life_threshold, 0.75) and Array(p2.patterns) == ["cleave", "slam", "volley", "rifts"]
		and p2.rift_count == 4 and p2.ranged_pattern == "leap", "phase 2 at 75 %: rifts (4), leap at range")
	runner.check(p2.summon_enemy_id == "vein_hound" and p2.summon_count == 2 and is_equal_approx(p2.summon_radius, 6.0),
		"phase 2: two vein hounds at 6 m")
	runner.check(p2.pool_kind == "heart_vein" and is_equal_approx(p2.pool_interval, 7.0), "phase 2: heart-vein pools every 7 s")
	runner.check(is_equal_approx(p3.life_threshold, 0.5) and p3.volley_count == 9 and is_equal_approx(p3.volley_spread, 80.0)
		and p3.rift_count == 5, "phase 3 at 50 %: 9 embers in 80°, rifts (5)")
	runner.check(p3.edge_kind == "heart_vein" and is_equal_approx(p3.edge_radius, 12.0) and p3.pool_kind == "inversion",
		"phase 3: the Heartwall at 12 m, inversion pools")
	runner.check(p3.summon_enemy_id == "marrow_crawler" and p3.summon_count == 3, "phase 3: three marrow crawlers")
	runner.check(is_equal_approx(p3.nova_interval, 10.0) and is_equal_approx(p3.nova_radius, 7.0), "phase 3: the heart beats (nova 10 s, r 7)")
	runner.check(is_equal_approx(p4.life_threshold, 0.25) and p4.volley_count == 13 and is_equal_approx(p4.volley_spread, 120.0)
		and p4.rift_count == 7 and is_equal_approx(p4.speed_mult, 0.7), "phase 4 below 25 %: 13 embers in 120°, rifts (7), faster")
	runner.check(p4.edge_kind == "crumble" and is_equal_approx(p4.edge_radius, 12.0), "phase 4: the Unbeing reuses the crumbling edge")
	runner.check(p4.pool_kind == "heart_vein" and is_equal_approx(p4.pool_interval, 4.5) and is_equal_approx(p4.nova_interval, 7.0),
		"phase 4: faster vein pools (4.5 s), faster nova (7 s)")


func test_kaerunis_fight() -> void:
	await _begin("Kaerunis")
	var a := ChamberStub.new()
	var res := _build(a, "heart_chamber")
	var bosses: Array = res["bosses"]
	if bosses.size() != 1:
		runner.check(false, "Kaerunis is built")
		await _cleanup()
		return
	var ended := []
	a.campaign_ended.connect(func(): ended.append(true))
	var b := bosses[0] as Boss
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1 and b.current_phase().ranged_pattern == "volley", "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 2, "phase 2 below 75 %")
	var vein := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(vein != null and vein.kind == "heart_vein", "a heart vein under the player")
	var hounds: Array = b._summon(b.current_phase(), a)
	runner.check(hounds.size() == 2 and hounds.all(func(e): return e.def.enemy_id == "vein_hound"), "two vein hounds")
	b.combatant.apply_damage(b.combatant.max_life() * 0.25, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 50 %")
	var p3 := b.current_phase()
	runner.check(b.edge_generation == 1 and b._edge_decals.size() == 18, "the Heartwall rises with phase 3 (%d)" % b._edge_decals.size())
	var crawlers: Array = b._summon(p3, a)
	runner.check(crawlers.size() == 3 and crawlers.all(func(e): return e.def.enemy_id == "marrow_crawler"), "three marrow crawlers")
	var fold := b.spawn_pool(a, b.global_position + Vector3(4, 0, 0), p3)
	runner.check(fold != null and fold.kind == "inversion", "the world turns inside out under the player")
	b._clear_edge()
	b.build_edge(a, p3)
	var walls := 0
	var inward := true
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "heart_vein":
			walls += 1
			inward = inward and (d as Hazard).return_point.distance_to(b.arena_center) < 0.1
	runner.check(walls == 18 and inward, "the Heartwall: 18 veins round the rim, each throwing the player inward (%d)" % walls)
	var centre := a.to_global(a.screen(a.CHAMBER))
	runner.check(b._edge_decals.all(func(d) -> bool: return (d as Node3D).global_position.distance_to(centre) < a.CHAMBER_R - 2.0),
		"the Heartwall lies inside the chamber")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 4, "phase 4 below 25 %")
	runner.check(b.edge_generation == 2 and b._edge_decals.size() == 18,
		"the Unbeing replaces the Heartwall: one edge at a time (%d pieces)" % b._edge_decals.size())
	b._clear_edge()
	b.build_edge(a, b.current_phase())
	var tiles := 0
	var back := true
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "crumble":
			tiles += 1
			back = back and (d as Hazard).return_point.distance_to(b.arena_center) < 0.1
	runner.check(tiles == 18 and back, "the Unbeing: 18 crumbling tiles, a fall comes back towards the centre (%d)" % tiles)
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 3.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("kaerunis"), "boss_defeated kaerunis (Q34)")
	runner.check(GameState.has_flag("kaerunis_defeated"), "the defeat sets kaerunis_defeated")
	runner.check(b._edge_decals.is_empty(), "the Unbeing ends with Kaerunis")
	runner.check(ended.size() == 1, "the epilogue hook: campaign_ended fires once")
	runner.check(a.EPILOGUE_AREA == "" and a.epilogue == null, "no epilogue portal until FP-15/16 set one")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(a).has(["hearthdeep", "default"]), "the portal home to Hearthdeep opens")
	var ep := a.open_epilogue("hearthdeep", "default")
	runner.check(ep != null and a.open_epilogue("hearthdeep") == ep and _portals(a).count(["hearthdeep", "default"]) == 2,
		"open_epilogue() raises one portal for FP-15/16")
	await _cleanup()
