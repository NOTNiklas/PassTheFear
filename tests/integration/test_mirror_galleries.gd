extends RefCounted
## FP-12f: the Mirror Galleries and the Hall of Reflections (REGION_CITY_OF_ECHOES §4.4, §4.5) and Selvane.
## - layouts: every marker points at existing content; routing (levels 23/24, hub Lampwick Gate), ambience,
##   loading art; the budgets (≤ 12 stilled fields, ≤ 12 lights);
## - the portal chain Hollow Boulevards → Mirror Galleries → Hall of Reflections and back (the Boulevards' stair
##   sign is gone);
## - the Galleries: four mirrors (MIRROR style) opening the two mirror locks (one is not enough), the lock flags,
##   each mirror letting its stilled time run on, the hidden mirror and the reliquary (S5);
## - Selvane: enemy, boss and phase data per §4.5 (mirror shade echoes, stilled pools), the reused HQ model;
## - the Hall: Selvane's defeat sets `selvane_defeated`, drops the Silvered Eye and opens the portal home to
##   Lampwick Gate.

const SLOT := 96  # never the player's save slots
const FLAGS := ["mirror_galleries_mirror_west", "mirror_galleries_mirror_east", "mirror_galleries_mirror_scriptorium",
	"mirror_galleries_mirror_north", "mirror_galleries_lock_portrait", "mirror_galleries_lock_glass",
	"mirror_galleries_alcove", "selvane_defeated"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class GalleriesStub extends "res://scripts/world/mirror_galleries.gd":
	func _ready() -> void:
		pass


class HallStub extends "res://scripts/world/hall_of_reflections.gd":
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
	if GameState.has_quest_item("silvered_eye"):
		GameState.take_quest_item("silvered_eye")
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
	for id in ["mirror_galleries", "hall_of_reflections"]:
		runner.check(SceneRouter.AREAS.has(id) and SceneRouter.hub_of(id) == "lampwick", "%s respawns at Lampwick Gate" % id)
		runner.check(Music.AMBIENCE.get(id, "") == "mirrors", "%s has the mirrors ambience bed" % id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % id) and LoadingScreen.art_for(id) != null,
			"%s loading art" % id)
	runner.check(SceneRouter.area_level("mirror_galleries") == 23 and SceneRouter.area_level("hall_of_reflections") == 24,
		"levels 23 and 24")
	for id in ["mirror_galleries", "hall_of_reflections"]:
		var lay := _layout_of(id)
		var bad: Array = []
		var lights := 0
		var stilled := 0
		var mirrors := 0
		for m in lay.markers():
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp:
				if not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
					bad.append(m.env_name)
				if m.env_name == "Echo_Mirror":
					mirrors += 1
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutHazard and m.kind == "time_slow":
				stilled += 1
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutEncounter:
				for e in m.enemies:
					if DB.enemy(e) == null:
						bad.append(e)
			elif m is LayoutBoss:
				if DB.enemy(m.enemy_id) == null or DB.boss(m.enemy_id) == null:
					bad.append("boss " + m.enemy_id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [id, str(bad)])
		runner.check(lights <= 12, "%s: at most twelve dynamic lights (%d)" % [id, lights])
		runner.check(stilled <= 12, "%s: at most twelve stilled fields (%d)" % [id, stilled])
		runner.check(mirrors >= 6, "%s: mirrors on the walls (%d)" % [id, mirrors])
		lay.free()


func test_portal_chain() -> void:
	var hb := _layout_of("hollow_boulevards")
	var down := false
	var signs := 0
	for m in hb.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "mirror_galleries":
			down = m.target_spawn == "from_boulevards"
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN and String(m.text).contains("you have already gone down"):
			signs += 1
	runner.check(down, "the Boulevards' stair leads down into the Mirror Galleries")
	runner.check(signs == 0, "the stair's placeholder sign is gone")
	hb.free()
	await _begin("Chain")
	var g := GalleriesStub.new()
	_setup(g, "mirror_galleries")
	_build(g)
	for sp in ["default", "from_boulevards", "from_hall", "waypoint"]:
		runner.check(g.spawns.has(sp), "mirror galleries spawn point " + sp)
	var up := _portals(g)
	runner.check(up.has(["hollow_boulevards", "from_galleries"]) and up.has(["hall_of_reflections", "from_galleries"]),
		"the Galleries: up to the Boulevards, down to the Hall %s" % str(up))
	var h := HallStub.new()
	_setup(h, "hall_of_reflections")
	_build(h)
	for sp in ["default", "from_galleries", "waypoint"]:
		runner.check(h.spawns.has(sp), "hall spawn point " + sp)
	runner.check(_portals(h) == [["mirror_galleries", "from_hall"]], "the Hall: back up the glass stair %s" % str(_portals(h)))
	await _cleanup()


# ----------------------------------------------------------------- the Mirror Galleries
func test_mirrors_stilled_time_and_mirror_locks() -> void:
	await _begin("Mirrors")
	var g := GalleriesStub.new()
	_setup(g, "mirror_galleries")
	var res := _build(g)
	runner.check(_interactables(g, "waypoint").size() == 1, "the stair foot's waypoint")
	var fields: Array = (res["hazards"] as Array).filter(func(h: Hazard) -> bool: return h.kind == "time_slow")
	runner.check(fields.size() >= 8 and fields.size() <= 12, "stilled time in the galleries (%d)" % fields.size())
	var n := _count_enemies(res)
	runner.check(n >= 30 and n <= 60, "packs in the galleries (%d)" % n)
	var ids := {}
	for id in res["encounters"]:
		for e: Enemy in res["encounters"][id]:
			ids[e.def.enemy_id] = true
	runner.check(ids.has("mirror_shade") and ids.has("memory_weaver") and ids.has("echo_scribe"),
		"mirror shades, memory weavers and echo scribes %s" % str(ids.keys()))
	var mirrors := {}
	for s in _interactables(g, "switch"):
		mirrors[s.flag] = s
		runner.check(s.style == "mirror", "%s is a mirror" % s.flag)
	for f in g.MIRRORS:
		runner.check(mirrors.has(f), "mirror " + f)
	runner.check(mirrors.has(g.ALCOVE_FLAG), "the hidden mirror (S5)")
	var portrait: Door = null
	var glass: Door = null
	var reliquary: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags) == [g.MIRRORS[0], g.MIRRORS[1]]:
			portrait = d
		elif Array(d.flags) == [g.MIRRORS[2], g.MIRRORS[3]]:
			glass = d
		elif Array(d.flags) == [g.ALCOVE_FLAG]:
			reliquary = d
	runner.check(portrait != null and not portrait.is_open and portrait._archive_leaves.size() == 2,
		"the Portrait Door is a shut bronze lattice")
	runner.check(glass != null and not glass.is_open, "the Glass Door is shut")
	runner.check(reliquary != null and not reliquary.is_open, "the reliquary is shut")
	runner.check(portrait != null and glass != null and portrait.global_position.distance_to(glass.global_position) > 20.0,
		"two mirror locks, one behind the other")
	if portrait == null or glass == null or reliquary == null or mirrors.size() < 5:
		await _cleanup()
		return
	var west_fields := fields.filter(func(h: Hazard) -> bool: return h.off_flag == g.MIRRORS[0])
	runner.check(west_fields.size() == 2 and west_fields.all(func(h: Hazard) -> bool: return h.active),
		"stilled time guards the west mirror")
	(mirrors[g.MIRRORS[0]] as Interactable).interact(null)
	await _frames(2)
	runner.check(GameState.has_flag(g.MIRRORS[0]) and not portrait.is_open, "one mirror is not enough")
	runner.check(west_fields.all(func(h: Hazard) -> bool: return not h.active), "the west gallery's time runs on")
	runner.check(not GameState.has_flag("mirror_galleries_lock_portrait") and g.open_locks() == 0, "no lock open yet")
	(mirrors[g.MIRRORS[1]] as Interactable).interact(null)
	await _frames(2)
	runner.check(portrait.is_open and portrait.link.enabled, "both mirrors open the Portrait Door")
	runner.check(GameState.has_flag("mirror_galleries_lock_portrait") and g.open_locks() == 1, "mirror_galleries_lock_portrait set")
	runner.check(not glass.is_open, "the Glass Door still holds")
	(mirrors[g.MIRRORS[2]] as Interactable).interact(null)
	(mirrors[g.MIRRORS[3]] as Interactable).interact(null)
	await _frames(2)
	runner.check(glass.is_open and GameState.has_flag("mirror_galleries_lock_glass") and g.open_locks() == 2,
		"the scriptorium's and the reflecting gallery's mirrors open the Glass Door: both locks open")
	var forever := fields.filter(func(h: Hazard) -> bool: return h.off_flag == "")
	runner.check(forever.size() >= 2 and forever.all(func(h: Hazard) -> bool: return h.active), "the portrait hall's stilled time stays")
	(mirrors[g.ALCOVE_FLAG] as Interactable).interact(null)
	await _frames(2)
	runner.check(reliquary.is_open, "the hidden mirror opens the reliquary")
	runner.check(_interactables(g, "chest").size() >= 2, "the reliquary's chests")
	await _cleanup()


## The lock flags are restored on entry when the mirrors were turned in an earlier visit.
func test_lock_flags_on_entry() -> void:
	await _begin("Return")
	for f in ["mirror_galleries_mirror_scriptorium", "mirror_galleries_mirror_north"]:
		GameState.set_flag(f)
	var g := GalleriesStub.new()
	_setup(g, "mirror_galleries")
	_build(g)
	runner.check(GameState.has_flag("mirror_galleries_lock_glass") and not GameState.has_flag("mirror_galleries_lock_portrait"),
		"entering with both Glass Door mirrors turned sets mirror_galleries_lock_glass")
	await _cleanup()


# ----------------------------------------------------------------- Selvane
func test_selvane_data_and_phases() -> void:
	var d := DB.enemy("selvane")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "Selvane, the Mirrored Duke", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("anvilheart").base_life, "tougher than Region IV's mini-boss")
	runner.check(d.resistances.get("chaos", 0.0) >= 30.0 and d.resistances.get("lightning", 0.0) < 0.0,
		"resists chaos, lightning scatters it")
	var path := AssetRegistry.resolve("enemy:selvane", d.model_path)
	runner.check(path.ends_with("ENM_AshboundKnight_HQ.glb"), "placeholder: the Ashbound Knight's rigged HQ model (%s)" % path)
	runner.check(d.model_scale >= 1.5 and d.model_tint.b > 0.95 and d.model_tint != Color(1, 1, 1), "big, silver-tinted")
	var b := DB.boss("selvane")
	runner.check(b != null and b.guaranteed_rare >= 1 and b.immune_statuses.has("taunted"), "boss data: a guaranteed rare, no taunt")
	var ph := DB.phases_of("selvane")
	runner.check(ph.size() == 2, "two phases (%d)" % ph.size())
	if ph.size() != 2:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	runner.check(Array(p1.patterns) == ["cleave", "slam", "leap"] and p1.pool_interval == 0.0 and p1.summon_count == 0,
		"phase 1: cleave, slam, leap")
	runner.check(is_equal_approx(p2.life_threshold, 0.5) and p2.summon_enemy_id == "mirror_shade" and p2.summon_count == 3
		and is_equal_approx(p2.summon_echo_time, 10.0), "phase 2 below half: three Mirror Shade echoes for 10 s")
	runner.check(p2.pool_kind == "time_slow" and p2.pool_interval > 0.0, "phase 2: stilled time under the player")
	var eye := DB.quest_item("silvered_eye")
	runner.check(eye != null and eye.display_name == "The Silvered Eye", "the Silvered Eye quest item")


# ----------------------------------------------------------------- the Hall of Reflections
func test_hall_selvane_and_the_silvered_eye() -> void:
	await _begin("Hall")
	var h := HallStub.new()
	_setup(h, "hall_of_reflections")
	var res := _build(h)
	runner.check(_interactables(h, "waypoint").size() == 1 and _interactables(h, "shrine").size() == 1, "waypoint and shrine")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "selvane", "Selvane waits in the hall")
	if bosses.size() != 1:
		await _cleanup()
		return
	var boss := bosses[0] as Boss
	runner.check(boss.area_level == 25, "Selvane fights at level 24 + 1 (%d)" % boss.area_level)
	runner.check(boss.visual != null and boss.visual.ghost, "Selvane shimmers like a reflection")
	boss.set_physics_process(false)
	boss.arena_center = boss.global_position
	await _frames(2)
	runner.check(boss.phase == 1, "phase 1 at full life")
	boss.combatant.apply_damage(boss.combatant.max_life() * 0.55, "physical", null)
	await _frames(2)
	runner.check(boss.phase == 2, "phase 2 below half")
	var ph := boss.current_phase()
	var pool := boss.spawn_pool(h, boss.global_position + Vector3(4, 0, 0), ph)
	runner.check(pool != null and pool.kind == "time_slow", "its pools are stilled time")
	var copies: Array = boss._summon(ph, h)
	runner.check(copies.size() == 3 and copies.all(func(e): return e.is_echo and e.def.enemy_id == "mirror_shade"),
		"Selvane splits into three Mirror Shade echoes")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	boss.combatant.apply_damage(boss.combatant.max_life() * 2.0, "physical", null)
	await _frames(3)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("selvane"), "boss_defeated selvane (Q23)")
	runner.check(GameState.has_flag("selvane_defeated"), "the defeat sets selvane_defeated")
	var items := _interactables(h, "quest_item")
	runner.check(items.size() == 1 and items[0].item_id == "silvered_eye", "it leaves the Silvered Eye")
	await runner.get_tree().create_timer(3.3).timeout
	runner.check(_portals(h).has(["lampwick", "default"]), "the portal home to Lampwick Gate opens %s" % str(_portals(h)))
	await _cleanup()
