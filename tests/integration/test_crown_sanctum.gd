extends RefCounted
## FP-10g: the Crown Sanctum and the Drowned Emperor (REGION_SUNKEN_CROWN.md §4.6).
## - routing (level 15, hub Saltmere, ambience, loading art) and every marker pointing at existing content;
## - the way in: Saltmere's drowned stair, locked until Corallith falls;
## - the approach (waypoint, shrine, the mage-kings, two packs) and the Crown Gate (VAULT) that needs the
##   Tide Sigil's flag AND the Pearl Seal;
## - the Emperor: data and three phases per the §4.6 table, the placeholder model (the Ash King's, scaled and
##   tinted turquoise);
## - BossPhaseData.pool_kind "whirlpool": the timed pools become whirlpools (pull 2.6 m/s, 8 s) that drag the
##   player in; "" stays blight;
## - phase 3's maelstrom; the defeat sets drowned_emperor_defeated and opens the portal home.

const SLOT := 95
const FLAGS := ["coral_thessane_defeated", "corallith_defeated", "drowned_emperor_defeated"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Sanctum")


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for f in FLAGS:
		GameState.set_flag(f, false)
	if DB.quest_items.has("pearl_seal"):
		GameState.take_quest_item("pearl_seal")
	GameState.save_slot = _prev_slot
	await _frames(2)


func _layout_of(area_id: String) -> AreaLayout:
	var scene: Node = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	scene.remove_child(lay)
	scene.free()
	return lay


func _stub(area_id: String, with_layout: bool = true) -> StubArea:
	var a := StubArea.new()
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
	else:
		var floor := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(80, 1, 80)
		cs.shape = box
		cs.position.y = -0.5
		floor.add_child(cs)
		a.add_child(floor)
	return a


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind and not c.is_queued_for_deletion():
			out.append(c)
	return out


func test_routing_and_markers() -> void:
	runner.check(SceneRouter.AREAS.has("crown_sanctum") and SceneRouter.area_level("crown_sanctum") == 15,
		"crown_sanctum, level 15")
	runner.check(SceneRouter.hub_of("crown_sanctum") == "saltmere" and Music.AMBIENCE.get("crown_sanctum", "") == "sanctum",
		"respawns at Saltmere, plays the sanctum bed")
	runner.check(ResourceLoader.exists("res://assets/ui/loading/crown_sanctum.jpg"), "loading art")
	var lay := _layout_of("crown_sanctum")
	var bad: Array = []
	var kings := 0
	var boss: LayoutBoss = null
	for m in lay.markers():
		if m is LayoutProp:
			if not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			if m.env_name == "Sunk_Statue_King":
				kings += 1
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
			bad.append("portal→" + m.target_area)
		elif m is LayoutEncounter:
			for id in m.enemies:
				if DB.enemy(id) == null:
					bad.append(id)
		elif m is LayoutBoss:
			boss = m
			if DB.enemy(m.enemy_id) == null:
				bad.append("boss " + m.enemy_id)
	runner.check(bad.is_empty(), "every marker points at existing content %s" % str(bad))
	runner.check(kings >= 6, "the statues of the mage-kings line the way (%d)" % kings)
	runner.check(boss != null and boss.enemy_id == "drowned_emperor" and boss.defeat_flag == "drowned_emperor_defeated"
		and boss.return_target == "saltmere", "the Emperor: defeat flag and the way home to Saltmere")
	lay.free()
	# Saltmere's drowned stair leads down to the Sanctum, sealed until Corallith falls
	var sm := _layout_of("saltmere")
	var stair: LayoutPoint = null
	var back := false
	for m in sm.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "crown_sanctum":
			stair = m
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN and m.spawn_name == "from_sanctum":
			back = true
	runner.check(stair != null and stair.target_spawn == "from_saltmere" and stair.requires_flag == "corallith_defeated"
		and stair.locked_text != "", "Saltmere's drowned stair, locked until Corallith falls")
	runner.check(back, "Saltmere has the spawn from_sanctum")
	sm.free()


func test_saltmere_stair_opens_after_corallith() -> void:
	await _begin()
	var a := _stub("saltmere")
	a.layout.apply_spawns(a)
	runner.check(a.spawns.has("from_sanctum"), "spawn from_sanctum")
	a.layout.apply_build(a)
	a.layout.apply_populate(a)
	var stair: Interactable = null
	for x in _interactables(a, "portal"):
		if x.target_area == "crown_sanctum":
			stair = x
	runner.check(stair != null and stair.required_flag == "corallith_defeated", "the stair portal is built locked")
	await _cleanup()


func test_approach_gate_and_emperor() -> void:
	await _begin()
	var a := _stub("crown_sanctum")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_saltmere", "waypoint"]:
		runner.check(a.spawns.has(sp), "crown_sanctum spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["saltmere", "from_sanctum"]], "the drowned stair back up %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "drowned_emperor", "the Drowned Emperor waits")
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).combatant.level == 16, "level 15 + 1")
	var packs := 0
	for id in res["encounters"]:
		packs += (res["encounters"][id] as Array).size()
	runner.check(packs >= 8 and packs <= 16, "two approach packs (%d monsters)" % packs)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one Crown Gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate._disc != null, "the Crown Gate is a vault door")
		runner.check(gate.flags == ["coral_thessane_defeated"] and gate.required_items() == PackedStringArray(["pearl_seal"]),
			"the gate asks for the Tide Sigil's flag and the Pearl Seal %s %s" % [gate.flags, gate.required_items()])
		runner.check(not gate.is_open and not gate.conditions_met(), "shut with neither")
		GameState.set_flag("coral_thessane_defeated")
		await _frames(2)
		runner.check(not gate.is_open and not gate.conditions_met(), "the Sigil alone is not enough")
		var sanctum: GDScript = load("res://scripts/world/crown_sanctum.gd")
		runner.check(not sanctum.call("gate_ready"), "gate_ready waits for the Seal")
		if DB.quest_items.has("pearl_seal"):
			GameState.give_quest_item("pearl_seal")
			await _frames(2)
			runner.check(gate.conditions_met() and sanctum.call("gate_ready"), "the Sigil and the Seal together open the gate")
	await _cleanup()


func test_emperor_data_and_phases() -> void:
	var d := DB.enemy("drowned_emperor")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "The Drowned Emperor", "enemy definition")
	if d == null:
		return
	runner.check(d.model_scale > 1.1 and d.model_tint.g > 0.8 and d.model_tint.b > 0.8 and d.model_tint.r < 0.7,
		"played larger, tinted turquoise")
	runner.check(AssetRegistry.resolve("enemy:drowned_emperor", d.model_path).ends_with("BOS_AshKing_HQ.glb"),
		"placeholder: the Ash King's rigged HQ model")
	runner.check(d.resistances.get("cold", 0.0) >= 50.0 and d.resistances.get("lightning", 0.0) < 0.0,
		"the drowned resist cold and conduct lightning")
	var bd := DB.boss("drowned_emperor")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.g > 0.8 and bd.accent_color.r < 0.5,
		"boss data: a guaranteed rare, turquoise accent")
	var ph := DB.phases_of("drowned_emperor")
	runner.check(ph.size() == 3, "three phases")
	if ph.size() != 3:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	var p3: BossPhaseData = ph[2]
	runner.check(Array(p1.patterns) == ["cleave", "cleave", "slam"] and p1.ranged_pattern == "volley"
		and p1.volley_count == 7 and is_equal_approx(p1.volley_spread, 60.0), "phase 1: cleave, cleave, slam; 7 tide bolts at range")
	runner.check(is_equal_approx(p2.life_threshold, 0.66) and Array(p2.patterns) == ["cleave", "slam", "volley", "rifts"]
		and p2.rift_count == 4 and p2.ranged_pattern == "leap", "phase 2 at 66 %: rifts (4), leap at range")
	runner.check(p2.summon_enemy_id == "drowned_courtier" and p2.summon_count == 2 and is_equal_approx(p2.summon_radius, 5.0),
		"phase 2 summons two Drowned Courtiers at 5 m")
	runner.check(p2.pool_kind == "whirlpool" and is_equal_approx(p2.pool_interval, 8.0) and is_equal_approx(p2.pool_time, 8.0),
		"phase 2: whirlpools every 8 s, lasting 8 s")
	runner.check(is_equal_approx(p3.life_threshold, 0.33) and p3.volley_count == 11 and is_equal_approx(p3.volley_spread, 100.0)
		and p3.rift_count == 6 and is_equal_approx(p3.speed_mult, 0.75), "phase 3 at 33 %: 11 bolts in 100°, rifts (6), faster")
	runner.check(is_equal_approx(p3.nova_interval, 11.0) and is_equal_approx(p3.nova_radius, 7.0), "phase 3: the tide breaks (nova 11 s, r 7)")
	runner.check(p3.edge_kind == "current" and is_equal_approx(p3.edge_radius, 12.0) and is_equal_approx(p3.edge_damage, 0.15),
		"phase 3: the maelstrom (edge current at 12 m, x0.15)")
	runner.check(DB.boss("thorn_mother") != null and DB.phases_of("thorn_mother")[1].pool_kind == "",
		"the Mother's pools stay blight")


## pool_kind: the Emperor's pools are whirlpools that drag the player to their eye; the Mother's stay blight.
func test_pool_kind_whirlpool() -> void:
	await _begin()
	var a := _stub("crown_sanctum", false)
	var b := Boss.new()
	b.def = DB.enemy("drowned_emperor")
	b.area_level = 15
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.global_position = a.to_global(Vector3(-15, 0, 0))
	var ph: BossPhaseData = DB.phases_of("drowned_emperor")[1]
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = a.to_global(Vector3(2.0, 0.05, 0))
	await _frames(2)
	var h := b.spawn_pool(a, a.to_global(Vector3.ZERO), ph)
	runner.check(h != null and h.kind == "whirlpool", "a whirlpool pool")
	if h == null:
		await _cleanup()
		return
	runner.check(is_equal_approx(h.flow, Boss.WHIRLPOOL_PULL) and is_equal_approx(Boss.WHIRLPOOL_PULL, 2.6), "pull 2.6 m/s")
	runner.check(is_equal_approx(h.lifetime, 8.0), "lasts 8 s")
	runner.check(is_equal_approx(h.size.x, ph.pool_radius * 2.0), "pool radius from the phase")
	runner.check(b.pools.has(h), "the boss keeps track of its pools")
	var d0 := Vector2(p.global_position.x, p.global_position.z).length()
	for i in 5:
		h._physics_process(0.1)
	var d1 := Vector2(p.global_position.x, p.global_position.z).length()
	runner.check(d1 < d0 - 1.0, "the whirlpool drags the player in (%.2f → %.2f)" % [d0, d1])
	runner.check(p.combatant.has_status("wet"), "and soaks")
	runner.check(b.global_position.distance_to(a.to_global(Vector3(-15, 0, 0))) < 0.01, "the Emperor stands fast")
	for i in 90:
		h._physics_process(0.1)
	runner.check(not h.active, "the whirlpool stills after its time")
	# the Mother's pools stay blight mire
	var m := Boss.new()
	m.def = DB.enemy("thorn_mother")
	m.area_level = 10
	a.actors.add_child(m)
	m.set_physics_process(false)
	var bl := m.spawn_pool(a, a.to_global(Vector3(10, 0, 10)), DB.phases_of("thorn_mother")[1])
	runner.check(bl != null and bl.kind == "blight", "pool_kind \"\" stays blight")
	await _cleanup()


func test_maelstrom_and_defeat_flow() -> void:
	await _begin()
	var a := _stub("crown_sanctum")
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1, "the Emperor is built")
	if bosses.size() != 1:
		await _cleanup()
		return
	var b := bosses[0] as Boss
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1 and b.current_phase().ranged_pattern == "volley", "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	runner.check(b.phase == 2 and b.current_phase().pool_kind == "whirlpool", "phase 2 below 66 %: whirlpools")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 33 %")
	var ph := b.current_phase()
	b._clear_edge()
	b.build_edge(a, ph)
	var currents := 0
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "current":
			currents += 1
	runner.check(currents == 18, "the maelstrom: 18 pieces of current round the hall (%d)" % currents)
	runner.check(not b.in_burning_edge(b.arena_center + Vector3(4, 0, 0)), "the middle of the hall is safe")
	runner.check(b.in_burning_edge(b.arena_center + Vector3(ph.edge_radius + 1.0, 0, 0)), "the edge punishes")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("drowned_emperor"), "boss_defeated drowned_emperor (Q14)")
	runner.check(GameState.has_flag("drowned_emperor_defeated"), "the defeat sets drowned_emperor_defeated")
	runner.check(b._edge_decals.is_empty(), "the maelstrom dies with the Emperor")
	await runner.get_tree().create_timer(3.3).timeout
	var home := false
	for x in _interactables(a, "portal"):
		home = home or (x.target_area == "saltmere" and x.target_spawn == "from_sanctum" and x.prompt_text.contains("Saltmere Landing"))
	runner.check(home, "the portal home to Saltmere opens")
	await _cleanup()
