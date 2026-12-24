extends RefCounted
## FP-12g: the Great Archive and the Nameless Archivist (REGION_CITY_OF_ECHOES.md §4.6).
## - routing (level 25, hub Lampwick Gate, the "stacks" ambience, loading art) and every marker pointing at existing
##   content; the Stopped Quarter's archive road (spawn `from_archive`) and the way back (`from_quarter`);
## - the approach (waypoint, shrine, shelves, two packs) and the Archive Gate (FP-12c ARCHIVE) that needs the Hour
##   Key AND the Silvered Eye;
## - the Nameless Archivist: data and three phases per the §4.6 table, the placeholder model (the Tidecaller's,
##   scaled, tinted and half-translucent);
## - phase 2's warden echoes and stilled pools, phase 3's shade echoes and the still margin (an 18-piece ring of
##   stilled time); the defeat sets `nameless_archivist_defeated` and opens the portal home to Lampwick Gate.

const SLOT := 97
const FLAGS := ["stopped_quarter_ossory_defeated", "selvane_defeated", "nameless_archivist_defeated"]
const ITEMS := ["hour_key", "silvered_eye"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class ArchiveStub extends "res://scripts/world/great_archive.gd":
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Archive")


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


func _stub() -> ArchiveStub:
	var a := ArchiveStub.new()
	a.area_id = "great_archive"
	a.area_level = SceneRouter.area_level("great_archive")
	runner.add_child(a)
	_stubs.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var lay := _layout_of("great_archive")
	a.add_child(lay)
	a.layout = lay
	return a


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


func test_routing_and_markers() -> void:
	runner.check(SceneRouter.AREAS.has("great_archive") and SceneRouter.area_level("great_archive") == 25, "great_archive, level 25")
	runner.check(SceneRouter.hub_of("great_archive") == "lampwick" and Music.AMBIENCE.get("great_archive", "") == "stacks",
		"respawns at Lampwick Gate, the stacks ambience bed")
	runner.check(ResourceLoader.exists("res://assets/ui/loading/great_archive.jpg") and LoadingScreen.art_for("great_archive") != null,
		"loading art")
	var lay := _layout_of("great_archive")
	var bad: Array = []
	var shelves := 0
	var lights := 0
	var boss: LayoutBoss = null
	for m in lay.markers():
		if m is LayoutLight:
			lights += 1
		if m is LayoutProp:
			if not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			if m.env_name == "Echo_Archive_Shelf":
				shelves += 1
		elif m is LayoutGround and not GroundKit.has(m.ground):
			bad.append("ground " + m.ground)
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
			bad.append("portal→" + m.target_area)
		elif m is LayoutEncounter:
			for id in m.enemies:
				if DB.enemy(id) == null:
					bad.append(id)
		elif m is LayoutBoss:
			boss = m
			if DB.enemy(m.enemy_id) == null or DB.boss(m.enemy_id) == null:
				bad.append("boss " + m.enemy_id)
	runner.check(bad.is_empty(), "every marker points at existing content %s" % str(bad))
	runner.check(shelves >= 20, "ring after ring of archive shelves (%d)" % shelves)
	runner.check(lights <= 12, "at most twelve dynamic lights (%d)" % lights)
	runner.check(boss != null and boss.enemy_id == "nameless_archivist" and boss.defeat_flag == "nameless_archivist_defeated"
		and boss.return_target == "lampwick", "the Archivist: defeat flag and the way home to Lampwick Gate")
	lay.free()
	# the Stopped Quarter's archive road leads on to the archive
	var sq := _layout_of("stopped_quarter")
	var road: LayoutPoint = null
	var back := false
	var signs := 0
	for m in sq.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "great_archive":
			road = m
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN and m.spawn_name == "from_archive":
			back = true
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN and String(m.text).contains("shaped like an hour"):
			signs += 1
	runner.check(road != null and road.target_spawn == "from_quarter", "the Quarter's archive road leads to the Great Archive")
	runner.check(back and signs == 0, "the Quarter has the spawn from_archive; the road's placeholder sign is gone")
	sq.free()


func test_approach_and_the_archive_gate() -> void:
	await _begin()
	var a := _stub()
	var res := _build(a)
	for sp in ["default", "from_quarter", "waypoint"]:
		runner.check(a.spawns.has(sp), "great_archive spawn point " + sp)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["stopped_quarter", "from_archive"]], "the archive road back down %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "nameless_archivist", "the Archivist waits")
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).combatant.level == 26, "level 25 + 1")
	var packs := 0
	for id in res["encounters"]:
		packs += (res["encounters"][id] as Array).size()
	runner.check(packs >= 8 and packs <= 16, "two approach packs (%d monsters)" % packs)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one Archive Gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate._archive_leaves.size() == 2 and gate._veil != null, "the Archive Gate is the bronze lattice on Echo_Arch")
		runner.check(gate.required_items() == PackedStringArray(["hour_key", "silvered_eye"]),
			"the gate asks for the Hour Key and the Silvered Eye %s" % gate.required_items())
		runner.check(not gate.is_open and not gate.conditions_met(), "shut with neither")
		GameState.give_quest_item("hour_key")
		await _frames(2)
		runner.check(not gate.is_open and not a.gate_ready(), "the Hour Key alone is not enough")
		GameState.take_quest_item("hour_key")
		GameState.give_quest_item("silvered_eye")
		await _frames(2)
		runner.check(not gate.is_open, "the Silvered Eye alone is not enough")
		GameState.give_quest_item("hour_key")
		await _frames(2)
		runner.check(gate.conditions_met() and gate.is_open and a.gate_ready(), "the Hour Key and the Silvered Eye together open the gate")
	await _cleanup()


func test_archivist_data_and_phases() -> void:
	var d := DB.enemy("nameless_archivist")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "The Nameless Archivist", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("sunswallower").base_life, "stronger than the Sunswallower")
	runner.check(d.model_tint.b > 0.95 and d.model_tint.r < 0.9, "tinted pale violet")
	var path := AssetRegistry.resolve("enemy:nameless_archivist", d.model_path)
	runner.check(path.ends_with("ENM_Tidecaller_HQ.glb"), "placeholder: the Tidecaller's rigged HQ model (%s)" % path)
	for other in ["anvilheart", "sunswallower", "drowned_emperor", "corallith", "selvane"]:
		var o := DB.enemy(other)
		runner.check(AssetRegistry.resolve("enemy:" + other, o.model_path) != path, "not %s's placeholder" % other)
	runner.check(d.resistances.get("chaos", 0.0) >= 40.0 and d.resistances.get("lightning", 0.0) < 0.0,
		"resists chaos, lightning scatters it")
	var bd := DB.boss("nameless_archivist")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.b > 0.9 and bd.accent_color.r < 0.9,
		"boss data: a guaranteed rare, pale-violet accent")
	var ph := DB.phases_of("nameless_archivist")
	runner.check(ph.size() == 3, "three phases")
	if ph.size() != 3:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	var p3: BossPhaseData = ph[2]
	runner.check(Array(p1.patterns) == ["cleave", "cleave", "slam"] and p1.ranged_pattern == "volley"
		and p1.volley_count == 7 and is_equal_approx(p1.volley_spread, 60.0), "phase 1: cleave, cleave, slam; 7 torn pages at range")
	runner.check(is_equal_approx(p2.life_threshold, 0.66) and Array(p2.patterns) == ["cleave", "slam", "volley", "rifts"]
		and p2.rift_count == 4 and p2.ranged_pattern == "leap", "phase 2 at 66 %: rifts (4), leap at range")
	runner.check(p2.summon_enemy_id == "archive_warden" and p2.summon_count == 2 and is_equal_approx(p2.summon_radius, 5.0)
		and is_equal_approx(p2.summon_echo_time, 14.0), "phase 2 calls up two Archive Warden echoes at 5 m for 14 s")
	runner.check(p2.pool_kind == "time_slow" and is_equal_approx(p2.pool_interval, 7.0), "phase 2: stilled time every 7 s")
	runner.check(is_equal_approx(p3.life_threshold, 0.33) and p3.volley_count == 11 and is_equal_approx(p3.volley_spread, 100.0)
		and p3.rift_count == 6 and is_equal_approx(p3.speed_mult, 0.75), "phase 3 at 33 %: 11 pages in 100°, rifts (6), faster")
	runner.check(is_equal_approx(p3.nova_interval, 10.0) and is_equal_approx(p3.nova_radius, 7.0), "phase 3: the Archive forgets (nova 10 s, r 7)")
	runner.check(p3.summon_enemy_id == "mirror_shade" and p3.summon_count == 3 and p3.summon_echo_time > 0.0,
		"phase 3 calls up three Mirror Shade echoes")
	runner.check(p3.edge_kind == "time_slow" and is_equal_approx(p3.edge_radius, 12.0), "phase 3: the still margin at 12 m")


func test_echoes_pools_still_margin_and_defeat() -> void:
	await _begin()
	var a := _stub()
	var res := _build(a)
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1, "the Archivist is built")
	if bosses.size() != 1:
		await _cleanup()
		return
	var b := bosses[0] as Boss
	runner.check(b.visual != null and b.visual.ghost, "the Archivist is half there: translucent ink")
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1 and b.current_phase().ranged_pattern == "volley", "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	runner.check(b.phase == 2 and b.current_phase().pool_kind == "time_slow", "phase 2 below 66 %: stilled pools")
	var pool := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(pool != null and pool.kind == "time_slow", "stilled time settles under the player")
	var wardens: Array = b._summon(b.current_phase(), a)
	runner.check(wardens.size() == 2 and wardens.all(func(e): return e.is_echo and e.def.enemy_id == "archive_warden"),
		"two Archive Warden echoes rise")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 33 %")
	var ph := b.current_phase()
	var shades: Array = b._summon(ph, a)
	runner.check(shades.size() == 3 and shades.all(func(e): return e.is_echo and e.def.enemy_id == "mirror_shade"),
		"three Mirror Shade echoes rise")
	b._clear_edge()
	b.build_edge(a, ph)
	var still := 0
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "time_slow":
			still += 1
	runner.check(still == 18, "the still margin: 18 pieces of stilled time round the floor (%d)" % still)
	runner.check(not b.in_burning_edge(b.arena_center + Vector3(4, 0, 0)), "the middle of the floor is safe")
	runner.check(b.in_burning_edge(b.arena_center + Vector3(ph.edge_radius + 1.0, 0, 0)), "the margin bites")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("nameless_archivist"), "boss_defeated nameless_archivist (Q24)")
	runner.check(GameState.has_flag("nameless_archivist_defeated"), "the defeat sets nameless_archivist_defeated")
	runner.check(b._edge_decals.is_empty(), "the still margin goes with the Archivist")
	await runner.get_tree().create_timer(3.3).timeout
	var home := false
	for x in _interactables(a, "portal"):
		home = home or (x.target_area == "lampwick" and x.prompt_text.contains("Lampwick"))
	runner.check(home, "the portal home to Lampwick Gate opens")
	await _cleanup()
