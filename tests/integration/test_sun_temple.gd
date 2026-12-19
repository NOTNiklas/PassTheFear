extends RefCounted
## FP-11g: the Sun Temple and the Sunswallower (REGION_EMBER_WASTE.md §4.6).
## - routing (level 20, hub Emberrest, ambience, loading art) and every marker pointing at existing content;
## - the way in: the Brass Graveyard's temple road (spawn `from_graveyard`), the way back (`from_temple`);
## - the approach (waypoint, shrine, the sun pillars, two packs) and the Sun Gate (FP-11c SUN) that needs the
##   Sun Gear's flag (`brass_vask_defeated`) AND the Heart Ingot;
## - the Sunswallower: data and three phases per the §4.6 table, the placeholder model (the Thorn Mother's,
##   scaled and tinted gold);
## - phase 2's heat-vent pools, phase 3's red wind (an 18-piece inward sandstorm ring); the defeat sets
##   `sunswallower_defeated` and opens the portal home to Emberrest.

const SLOT := 96
const FLAGS := ["brass_vask_defeated", "anvilheart_defeated", "sunswallower_defeated"]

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
	GameState.new_character("warden", "Temple")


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
	return a


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind and not c.is_queued_for_deletion():
			out.append(c)
	return out


func test_routing_and_markers() -> void:
	runner.check(SceneRouter.AREAS.has("sun_temple") and SceneRouter.area_level("sun_temple") == 20, "sun_temple, level 20")
	runner.check(SceneRouter.hub_of("sun_temple") == "emberrest" and Music.AMBIENCE.get("sun_temple", "") != "",
		"respawns at Emberrest, has an ambience bed")
	runner.check(ResourceLoader.exists("res://assets/ui/loading/sun_temple.jpg") and LoadingScreen.art_for("sun_temple") != null,
		"loading art")
	var lay := _layout_of("sun_temple")
	var bad: Array = []
	var pillars := 0
	var lights := 0
	var boss: LayoutBoss = null
	for m in lay.markers():
		if m is LayoutLight:
			lights += 1
		if m is LayoutProp:
			if not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			if m.env_name == "Waste_Sun_Pillar":
				pillars += 1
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
	runner.check(pillars >= 6, "the sun pillars line the way (%d)" % pillars)
	runner.check(lights <= 12, "at most twelve dynamic lights (%d)" % lights)
	runner.check(boss != null and boss.enemy_id == "sunswallower" and boss.defeat_flag == "sunswallower_defeated"
		and boss.return_target == "emberrest", "the Sunswallower: defeat flag and the way home to Emberrest")
	lay.free()
	# the Brass Graveyard's temple road leads up to the temple
	var bg := _layout_of("brass_graveyard")
	var road: LayoutPoint = null
	var back := false
	var signs := 0
	for m in bg.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "sun_temple":
			road = m
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN and m.spawn_name == "from_temple":
			back = true
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN and String(m.text).contains("buried in a dune"):
			signs += 1
	runner.check(road != null and road.target_spawn == "from_graveyard", "the graveyard's temple road leads to the Sun Temple")
	runner.check(back and signs == 0, "the graveyard has the spawn from_temple; the buried-road sign is gone")
	bg.free()


func test_approach_and_the_sun_gate() -> void:
	await _begin()
	var a := _stub("sun_temple")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_graveyard", "waypoint"]:
		runner.check(a.spawns.has(sp), "sun_temple spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["brass_graveyard", "from_temple"]], "the temple road back down %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1, "waypoint and shrine")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "sunswallower", "the Sunswallower waits")
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).combatant.level == 21, "level 20 + 1")
	var packs := 0
	for id in res["encounters"]:
		packs += (res["encounters"][id] as Array).size()
	runner.check(packs >= 8 and packs <= 16, "two approach packs (%d monsters)" % packs)
	var lava := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "burn":
			lava += 1
	runner.check(lava >= 4, "lava gutters along the sanctum walls (%d)" % lava)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one Sun Gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate._grille != null, "the Sun Gate is the brass portcullis of the sun gate arch")
		runner.check(gate.flags == ["brass_vask_defeated"] and gate.required_items() == PackedStringArray(["heart_ingot"]),
			"the gate asks for the Sun Gear's flag and the Heart Ingot %s %s" % [gate.flags, gate.required_items()])
		runner.check(not gate.is_open and not gate.conditions_met(), "shut with neither")
		GameState.give_quest_item("heart_ingot")
		await _frames(2)
		runner.check(not gate.is_open and not gate.conditions_met(), "the Ingot alone is not enough")
		var temple: GDScript = load("res://scripts/world/sun_temple.gd")
		runner.check(not temple.call("gate_ready"), "gate_ready waits for the Sun Gear")
		GameState.set_flag("brass_vask_defeated")
		await _frames(2)
		runner.check(gate.conditions_met() and gate.is_open and temple.call("gate_ready"),
			"the Sun Gear and the Heart Ingot together open the gate")
	await _cleanup()


func test_sunswallower_data_and_phases() -> void:
	var d := DB.enemy("sunswallower")
	runner.check(d != null and d.archetype == "boss" and d.display_name == "The Sunswallower", "enemy definition")
	if d == null:
		return
	runner.check(d.base_life > DB.enemy("drowned_emperor").base_life, "stronger than the Drowned Emperor")
	runner.check(d.model_tint.r > 0.9 and d.model_tint.g > 0.75 and d.model_tint.b < 0.7, "tinted gold")
	var path := AssetRegistry.resolve("enemy:sunswallower", d.model_path)
	runner.check(path.ends_with("ENM_ThornMother_HQ.glb"), "placeholder: the Thorn Mother's rigged HQ model (%s)" % path)
	runner.check(d.model_scale * 0.95 > 4.0, "towers over four metres")
	runner.check(d.resistances.get("fire", 0.0) >= 60.0 and d.resistances.get("cold", 0.0) < 0.0, "resists fire, takes more cold")
	var bd := DB.boss("sunswallower")
	runner.check(bd != null and bd.guaranteed_rare >= 1 and bd.accent_color.r > 0.9 and bd.accent_color.g > 0.8,
		"boss data: a guaranteed rare, gold-white accent")
	var ph := DB.phases_of("sunswallower")
	runner.check(ph.size() == 3, "three phases")
	if ph.size() != 3:
		return
	var p1: BossPhaseData = ph[0]
	var p2: BossPhaseData = ph[1]
	var p3: BossPhaseData = ph[2]
	runner.check(Array(p1.patterns) == ["cleave", "cleave", "slam"] and p1.ranged_pattern == "volley"
		and p1.volley_count == 7 and is_equal_approx(p1.volley_spread, 60.0), "phase 1: cleave, cleave, slam; 7 sun bolts at range")
	runner.check(is_equal_approx(p2.life_threshold, 0.66) and Array(p2.patterns) == ["cleave", "slam", "volley", "rifts"]
		and p2.rift_count == 4 and p2.ranged_pattern == "leap", "phase 2 at 66 %: rifts (4), leap at range")
	runner.check(p2.summon_enemy_id == "cinder_construct" and p2.summon_count == 2 and is_equal_approx(p2.summon_radius, 5.0),
		"phase 2 summons two Cinder Constructs at 5 m")
	runner.check(p2.pool_kind == "heat_vent" and is_equal_approx(p2.pool_interval, 7.0), "phase 2: heat vents every 7 s")
	runner.check(is_equal_approx(p3.life_threshold, 0.33) and p3.volley_count == 11 and is_equal_approx(p3.volley_spread, 100.0)
		and p3.rift_count == 6 and is_equal_approx(p3.speed_mult, 0.75), "phase 3 at 33 %: 11 bolts in 100°, rifts (6), faster")
	runner.check(is_equal_approx(p3.nova_interval, 10.0) and is_equal_approx(p3.nova_radius, 7.0), "phase 3: the sun flares (nova 10 s, r 7)")
	runner.check(p3.edge_kind == "sandstorm" and is_equal_approx(p3.edge_radius, 12.0), "phase 3: the red wind (sandstorm edge at 12 m)")


func test_vent_pools_red_wind_and_defeat() -> void:
	await _begin()
	var a := _stub("sun_temple")
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1, "the Sunswallower is built")
	if bosses.size() != 1:
		await _cleanup()
		return
	var b := bosses[0] as Boss
	b.set_physics_process(false)
	b.arena_center = b.global_position
	await _frames(2)
	runner.check(b.phase == 1 and b.current_phase().ranged_pattern == "volley", "phase 1 at full life")
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	runner.check(b.phase == 2 and b.current_phase().pool_kind == "heat_vent", "phase 2 below 66 %: heat vents")
	var v := b.spawn_pool(a, b.global_position + Vector3(5, 0, 0), b.current_phase())
	runner.check(v != null and v.kind == "heat_vent", "a vent opens under the player")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 33 %")
	var ph := b.current_phase()
	b._clear_edge()
	b.build_edge(a, ph)
	var storms := 0
	var inward := 0
	for d in b._edge_decals:
		if d is Hazard and (d as Hazard).kind == "sandstorm":
			storms += 1
			var h := d as Hazard
			var push := -h.global_transform.basis.z
			var to_c := b.arena_center - h.global_position
			if Vector2(push.x, push.z).dot(Vector2(to_c.x, to_c.z)) > 0.0:
				inward += 1
	runner.check(storms == 18, "the red wind: 18 pieces of sandstorm round the sanctum (%d)" % storms)
	runner.check(inward == storms, "every piece blows inward, towards the boss (%d / %d)" % [inward, storms])
	runner.check(not b.in_burning_edge(b.arena_center + Vector3(4, 0, 0)), "the middle of the sanctum is safe")
	runner.check(b.in_burning_edge(b.arena_center + Vector3(ph.edge_radius + 1.0, 0, 0)), "the edge punishes")
	var defeated := []
	var on_defeat := func(id: String): defeated.append(id)
	EventBus.boss_defeated.connect(on_defeat)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	EventBus.boss_defeated.disconnect(on_defeat)
	runner.check(defeated.has("sunswallower"), "boss_defeated sunswallower (Q19)")
	runner.check(GameState.has_flag("sunswallower_defeated"), "the defeat sets sunswallower_defeated")
	runner.check(b._edge_decals.is_empty(), "the red wind dies with the Sunswallower")
	await runner.get_tree().create_timer(3.3).timeout
	var home := false
	for x in _interactables(a, "portal"):
		home = home or (x.target_area == "emberrest" and x.prompt_text.contains("Emberrest"))
	runner.check(home, "the portal home to Emberrest opens")
	await _cleanup()
