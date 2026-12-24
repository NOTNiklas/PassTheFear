extends RefCounted
## FP-11f: the Underforge and the Crucible Deep (REGION_EMBER_WASTE §4.4, §4.5) and Anvilheart.
## - layouts: every marker points at existing content; routing (levels 18/19, hub Emberrest), ambience, loading
##   art; the budgets (≤ 16 heat vents, ≤ 12 push hazards, ≤ 12 lights);
## - the portal chain Glass Dunes → Underforge → Crucible Deep and back;
## - the Underforge: the vent rows firing in turns, four forge valves (VALVE style) opening the two forge locks
##   (one valve is not enough), the lock flags, each valve sealing its vents, the glass cache (S4);
## - Anvilheart: enemy, boss and phase data per §4.5, the reused HQ model with its tint, the heat-vent pools;
## - the Crucible Deep: the pit, Anvilheart; its defeat sets `anvilheart_defeated`, drops the Heart Ingot and
##   opens the portal home to Emberrest.

const SLOT := 97  # never the player's save slots
const FLAGS := ["underforge_valve_smelter", "underforge_valve_quench", "underforge_valve_bellows",
	"underforge_valve_foundry", "underforge_lock_ember", "underforge_lock_crucible", "underforge_cache",
	"anvilheart_defeated"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class UnderforgeStub extends "res://scripts/world/underforge.gd":
	func _ready() -> void:
		pass


class CrucibleStub extends "res://scripts/world/crucible_deep.gd":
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
	if GameState.has_quest_item("heart_ingot"):
		GameState.take_quest_item("heart_ingot")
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


func _setup(a: AreaBase, area_id: String) -> void:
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


func _build(a: AreaBase) -> Dictionary:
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
	var out: Array = []
	for p in _interactables(a, "portal"):
		out.append([p.target_area, p.target_spawn])
	return out


func _count_enemies(res: Dictionary) -> int:
	var n := 0
	for id in res["encounters"]:
		n += (res["encounters"][id] as Array).size()
	return n


# ----------------------------------------------------------------- layouts and routing
func test_markers_routing_and_budgets() -> void:
	for area_id in ["underforge", "crucible_deep"]:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		var lights := 0
		var vents := 0
		var push := 0
		for m in lay.markers():
			n += 1
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutHazard:
				if m.kind == "heat_vent":
					vents += 1
				elif m.kind in Hazard.PUSH_KINDS:
					push += 1
			elif m is LayoutBoss:
				if DB.enemy(m.enemy_id) == null or DB.boss(m.enemy_id) == null:
					bad.append("boss " + m.enemy_id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
				if not SceneRouter.AREAS.has(m.return_target):
					bad.append("return→" + m.return_target)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
		runner.check(n > 80, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		runner.check(lights <= 12, "%s: at most twelve dynamic lights (%d)" % [area_id, lights])
		runner.check(vents <= 16 and push <= 12, "%s: vent and push budgets (%d vents, %d push)" % [area_id, vents, push])
		lay.free()
		runner.check(SceneRouter.hub_of(area_id) == "emberrest", "%s belongs to Emberrest" % area_id)
		runner.check(Music.AMBIENCE.get(area_id, "") == "forge", "%s plays the forge bed" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
	runner.check(SceneRouter.area_level("underforge") == 18 and SceneRouter.area_level("crucible_deep") == 19, "levels 18 and 19")


## Regression (FP-11h): the glass cache once left its whole west side unwalled; only the 7 m corridor mouth
## closed it, so a player could step out of the room into the rock either side of the door.
func test_glass_cache_west_wall_is_closed() -> void:
	var lay := _layout_of("underforge")
	var u = load("res://tools/layout/areas/underforge.gd")
	var cen: Vector2 = u.CACHE[0]
	var west: float = cen.x - u.CACHE[1].x * 0.5
	var north := false
	var south := false
	for m in lay.markers():
		if m is LayoutProp and m.env_name == "Waste_Temple_Wall":
			var p: Vector3 = (m as Node3D).position
			var sx := (p.x - p.z) / 1.41421356
			var sy := (-p.x - p.z) / 1.41421356
			if absf(sx - west) < 1.0:
				north = north or (sy > cen.y + 2.0 and sy < cen.y + 7.0)
				south = south or (sy < cen.y - 2.0 and sy > cen.y - 7.0)
	lay.free()
	runner.check(north and south, "the glass cache is walled either side of its corridor mouth")


func test_portal_chain() -> void:
	var gd := _layout_of("glass_dunes")
	var down := false
	var signs := 0
	for m in gd.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "underforge":
			down = m.target_spawn == "from_dunes"
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN and String(m.text).contains("Hot slag has flowed"):
			signs += 1
	runner.check(down, "the Glass Dunes' basalt stair leads down into the Underforge")
	runner.check(signs == 0, "the slag-choked stair sign is gone")
	gd.free()
	await _begin("Chain")
	var u := UnderforgeStub.new()
	_setup(u, "underforge")
	_build(u)
	for sp in ["default", "from_dunes", "from_crucible", "waypoint"]:
		runner.check(u.spawns.has(sp), "underforge spawn point " + sp)
	var up := _portals(u)
	runner.check(up.has(["glass_dunes", "from_underforge"]) and up.has(["crucible_deep", "from_underforge"]),
		"the Underforge: up to the dunes, down to the Crucible Deep %s" % str(up))
	var cd := CrucibleStub.new()
	_setup(cd, "crucible_deep")
	_build(cd)
	for sp in ["default", "from_underforge", "waypoint"]:
		runner.check(cd.spawns.has(sp), "crucible deep spawn point " + sp)
	runner.check(_portals(cd) == [["underforge", "from_crucible"]], "the Crucible Deep: back up the furnace stair %s" % str(_portals(cd)))
	await _cleanup()


# ----------------------------------------------------------------- the Underforge
func test_vents_valves_and_forge_locks() -> void:
	await _begin("Forge")
	var u := UnderforgeStub.new()
	_setup(u, "underforge")
	var res := _build(u)
	runner.check(_interactables(u, "waypoint").size() == 1, "the landing's waypoint")
	var vents: Array[Hazard] = []
	var lava := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "heat_vent":
			vents.append(h)
		elif h.kind == "burn":
			lava += 1
	runner.check(vents.size() >= 12 and vents.size() <= 16, "rows of heat vents (%d)" % vents.size())
	runner.check(lava >= 4, "lava channels and pools burn (%d)" % lava)
	var phases := {}
	for h in vents:
		phases[snappedf(h.phase, 0.01)] = true
	runner.check(phases.size() >= 4, "the vents take turns (%d different beats)" % phases.size())
	var n := _count_enemies(res)
	runner.check(n >= 30 and n <= 60, "packs in the forge halls (%d)" % n)
	var ids := {}
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			ids[e.def.enemy_id] = true
	runner.check(ids.has("cinder_construct") and ids.has("cinder_husk") and ids.has("forgewright"),
		"cinder constructs, husks and forgewrights %s" % str(ids.keys()))
	var valves := {}
	for s in _interactables(u, "switch"):
		valves[s.flag] = s
		runner.check(s.style == "valve", "%s is a forge valve" % s.flag)
	for f in u.VALVES:
		runner.check(valves.has(f), "valve " + f)
	runner.check(valves.has(u.CACHE_FLAG), "the glass cache's cooling valve")
	var ember: Door = null
	var crucible: Door = null
	var cache: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags) == [u.VALVES[0], u.VALVES[1]]:
			ember = d
		elif Array(d.flags) == [u.VALVES[2], u.VALVES[3]]:
			crucible = d
		elif Array(d.flags) == [u.CACHE_FLAG]:
			cache = d
	runner.check(ember != null and not ember.is_open, "the Ember Gate is shut")
	runner.check(crucible != null and not crucible.is_open, "the Crucible Gate is shut")
	runner.check(cache != null and not cache.is_open, "the glass cache is sealed")
	runner.check(ember != null and crucible != null and ember.global_position.distance_to(crucible.global_position) > 20.0,
		"two forge locks, one behind the other")
	if ember == null or crucible == null or valves.size() < 5:
		await _cleanup()
		return
	# the smelter valve seals the vents that share its flag
	var smelter_vents := vents.filter(func(h: Hazard) -> bool: return h.off_flag == u.VALVES[0])
	runner.check(smelter_vents.size() == 3 and smelter_vents.all(func(h: Hazard) -> bool: return h.active),
		"three live vents guard the smelter valve")
	(valves[u.VALVES[0]] as Interactable).interact(null)
	await _frames(2)
	runner.check(GameState.has_flag(u.VALVES[0]) and not ember.is_open, "one valve is not enough")
	runner.check(smelter_vents.all(func(h: Hazard) -> bool: return not h.active), "the smelter's vents die")
	runner.check(not GameState.has_flag("underforge_lock_ember") and u.open_locks() == 0, "no lock open yet")
	(valves[u.VALVES[1]] as Interactable).interact(null)
	await _frames(2)
	runner.check(ember.is_open and ember.link.enabled, "both valves open the Ember Gate")
	runner.check(GameState.has_flag("underforge_lock_ember") and u.open_locks() == 1, "underforge_lock_ember set")
	runner.check(not crucible.is_open, "the Crucible Gate still holds")
	(valves[u.VALVES[2]] as Interactable).interact(null)
	(valves[u.VALVES[3]] as Interactable).interact(null)
	await _frames(2)
	runner.check(crucible.is_open and GameState.has_flag("underforge_lock_crucible") and u.open_locks() == 2,
		"the bellows and foundry valves open the Crucible Gate: both forge locks open")
	var row := vents.filter(func(h: Hazard) -> bool: return h.off_flag == "")
	runner.check(row.size() >= 8 and row.all(func(h: Hazard) -> bool: return h.active), "the vent hall's rows keep firing")
	(valves[u.CACHE_FLAG] as Interactable).interact(null)
	await _frames(2)
	runner.check(cache.is_open, "the cooling valve opens the glass cache")
	runner.check(_interactables(u, "chest").size() >= 2, "the cache's chests")
	await _cleanup()


## The lock flags are restored on entry when the valves were closed in an earlier visit.
func test_lock_flags_on_entry() -> void:
	await _begin("Return")
	for f in ["underforge_valve_smelter", "underforge_valve_quench"]:
		GameState.set_flag(f)
	var u := UnderforgeStub.new()
	_setup(u, "underforge")
	_build(u)
	runner.check(GameState.has_flag("underforge_lock_ember") and not GameState.has_flag("underforge_lock_crucible"),
		"entering with both Ember valves closed sets underforge_lock_ember")
	await _cleanup()


# ----------------------------------------------------------------- Anvilheart
func test_anvilheart_data_and_phases() -> void:
	var d := DB.enemy("anvilheart")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "Anvilheart, the Forge Tyrant", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("corallith").base_life, "tougher than Region III's mini-boss")
	runner.check(d.damage_type == "fire" and d.resistances.get("fire", 0.0) >= 50.0 and d.resistances.get("cold", 0.0) < 0.0,
		"fire damage; resists fire, takes more cold")
	var path := AssetRegistry.resolve("enemy:anvilheart", d.model_path)
	runner.check(path.ends_with("ENM_Gnarlmaw_HQ.glb"), "reuses a rigged HQ model no other boss stands in for (%s)" % path)
	runner.check(not path.ends_with("BOS_SlagOverseer_HQ.glb") and not path.ends_with("BOS_AshKing_HQ.glb"),
		"not Corallith's or the Emperor's placeholder")
	runner.check(d.model_scale * 0.89 > 3.0 and d.model_tint != Color(1, 1, 1), "over three metres, a white-hot tint")
	var b := DB.boss("anvilheart")
	runner.check(b != null and b.guaranteed_rare >= 1 and b.immune_statuses.has("taunted"), "boss data: a guaranteed rare, no taunt")
	var ph := DB.phases_of("anvilheart")
	runner.check(ph.size() == 2, "two phases (%d)" % ph.size())
	if ph.size() != 2:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	runner.check(Array(p1.patterns) == ["cleave", "slam", "leap"] and p1.pool_interval == 0.0 and p1.summon_count == 0,
		"phase 1: cleave, slam, leap")
	runner.check(is_equal_approx(p2.life_threshold, 0.5) and p2.pool_kind == "heat_vent" and p2.pool_interval > 0.0,
		"phase 2 below half: heat vents under the player")
	runner.check(p2.summon_enemy_id == "cinder_construct" and p2.summon_count == 2, "phase 2 summons two Cinder Constructs")
	var ingot := DB.quest_item("heart_ingot")
	runner.check(ingot != null and ingot.display_name == "The Heart Ingot", "the Heart Ingot quest item")


# ----------------------------------------------------------------- the Crucible Deep
func test_crucible_anvilheart_and_the_heart_ingot() -> void:
	await _begin("Crucible")
	var cd := CrucibleStub.new()
	_setup(cd, "crucible_deep")
	var res := _build(cd)
	runner.check(_interactables(cd, "waypoint").size() == 1 and _interactables(cd, "shrine").size() == 1, "waypoint and shrine")
	var pools := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "burn":
			pools += 1
	runner.check(pools >= 4, "lava on the pit's rim (%d)" % pools)
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "anvilheart", "Anvilheart waits in the pit")
	if bosses.size() != 1:
		await _cleanup()
		return
	var boss := bosses[0] as Boss
	runner.check(boss.area_level == 20, "Anvilheart fights at level 19 + 1 (%d)" % boss.area_level)
	boss.set_physics_process(false)
	boss.arena_center = boss.global_position
	await _frames(2)
	runner.check(boss.phase == 1, "phase 1 at full life")
	var p := Player.new()
	cd.actors.add_child(p)
	cd.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = boss.global_position + Vector3(4, 0.05, 0)
	boss.combatant.apply_damage(boss.combatant.max_life() * 0.55, "physical", null)
	await _frames(2)
	runner.check(boss.phase == 2, "phase 2 below half")
	var vent := boss.spawn_pool(cd, p.global_position, boss.current_phase())
	runner.check(vent != null and vent.kind == "heat_vent" and is_equal_approx(vent.period, Boss.VENT_PERIOD),
		"its pools are heat vents on a 3 s beat")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	boss.combatant.apply_damage(boss.combatant.max_life() * 2.0, "physical", null)
	await _frames(3)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("anvilheart"), "boss_defeated anvilheart (Q18)")
	runner.check(GameState.has_flag("anvilheart_defeated"), "the defeat sets anvilheart_defeated")
	var items := _interactables(cd, "quest_item")
	runner.check(items.size() == 1 and items[0].item_id == "heart_ingot", "it leaves the Heart Ingot")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(cd).has(["emberrest", "default"]), "the portal home to Emberrest opens %s" % str(_portals(cd)))
	await _cleanup()
