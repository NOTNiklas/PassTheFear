extends RefCounted
## FP-11a: the Ember Waste's hazards (REGION_EMBER_WASTE.md §3).
## - Hazard kind "sandstorm" pushes the player and ordinary enemies along the node's −Z at `flow` m/s, does
##   no damage, Sand-Blinds everyone inside (status sandblind: attacks miss), stops at walls, leaves bosses
##   standing and dies down when its valve flag is set;
## - kind "heat_vent" smoulders, telegraphs (its ring glows) for Hazard.WARN s, then erupts: fire damage and
##   burn on the player standing on it, nothing on a player beside it or on enemies; vents take turns by
##   `phase`; a closed valve seals a vent;
## - Sand-Blinded attackers miss (DamageService, magnitude kind "miss_chance");
## - LayoutHazard passes both kinds (flow, period, phase) through;
## - the boss edge kind "sandstorm" is a ring of sandstorm driving inwards; pool kind "heat_vent" leaves vents.

const SLOT := 97

var runner
var _nodes: Array = []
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
	GameState.new_character("warden", "Ember")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	GameState.set_flag("ew_valve", false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 17
	runner.add_child(a)
	_nodes.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	a.add_child(floor)
	return a


func _player(a: StubArea, at: Vector3) -> Player:
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = a.to_global(at)
	return p


func _enemy(a: StubArea, id: String, at: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 17)
	a.actors.add_child(e)
	e.global_position = a.to_global(at)
	e.set_physics_process(false)
	return e


func _run(h: Hazard, steps: int, dt: float = 0.1) -> void:
	for i in steps:
		h._physics_process(dt)


func test_sandstorm_pushes_and_blinds() -> void:
	await _begin()
	var a := _stub()
	# a 20 × 8 m storm front turned 90°: forward (−Z) becomes −X
	var h := a.hazard(Vector3.ZERO, Vector2(8, 20), false, "ew_valve", PI / 2.0, "sandstorm")
	runner.check(h.kind == "sandstorm" and is_equal_approx(h.flow, Hazard.DEFAULT_FLOW["sandstorm"]),
		"sandstorm built with its default push %.1f m/s" % h.flow)
	var p := _player(a, Vector3(4, 0.05, 0))
	var e := _enemy(a, "dune_stalker", Vector3(2, 0.05, 2))
	var outside := _enemy(a, "dune_stalker", Vector3(0, 0.05, 9))
	await _frames(2)
	var v := h.flow_at(p.global_position)
	runner.check(v.x < -1.9 and absf(v.z) < 0.01, "the wind blows along −X (%s)" % v)
	var p0 := p.global_position
	var e0 := e.global_position
	var o0 := outside.global_position
	_run(h, 5)
	runner.check(p.global_position.x < p0.x - 0.9, "player pushed %.2f m" % (p0.x - p.global_position.x))
	runner.check(e.global_position.x < e0.x - 0.9, "enemy pushed %.2f m" % (e0.x - e.global_position.x))
	runner.check(outside.global_position.distance_to(o0) < 0.01, "an enemy outside the storm stays")
	runner.check(p.combatant.has_status("sandblind") and e.combatant.has_status("sandblind"),
		"everyone inside is Sand-Blinded")
	runner.check(not outside.combatant.has_status("sandblind"), "outside: clear eyes")
	runner.check(is_equal_approx(p.combatant.status.miss_chance(), Hazard.SANDBLIND), "miss chance %.2f" % p.combatant.status.miss_chance())
	runner.check(is_equal_approx(p.combatant.life, p.combatant.max_life()), "sand does no damage")
	# the valve stills the storm
	GameState.set_flag("ew_valve", true)
	runner.check(not h.active and h.flow_at(p.global_position) == Vector3.ZERO, "the valve stills the storm")
	await _cleanup()


func test_sandstorm_walls_and_bosses() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(10, 10), false, "", 0.0, "sandstorm", 4.0)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(10, 3, 0.5)
	cs.shape = bs
	wall.add_child(cs)
	a.add_child(wall)
	wall.position = Vector3(0, 1.5, -3.0)
	var p := _player(a, Vector3(0, 0.05, 0))
	var boss := _enemy(a, "cinder_construct", Vector3(3, 0.05, 2))
	boss.combatant.is_boss = true
	await _frames(2)
	var b0 := boss.global_position
	_run(h, 20)
	runner.check(p.global_position.z > -2.8 and p.global_position.z < -1.5, "the wall stops the push (z %.2f)" % p.global_position.z)
	runner.check(boss.global_position.distance_to(b0) < 0.01, "a boss stands fast in the storm")
	await _cleanup()


func test_sandblind_attackers_miss() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a, Vector3(0, 0.05, 0))
	var e := _enemy(a, "brass_sentinel", Vector3(1.5, 0.05, 0))
	await _frames(1)
	p.combatant.stats.set_source("test", {"evasion": -100000.0, "block": -1000.0, "life": 100000.0})
	p.combatant.reset_full()
	var hits := func(n: int) -> int:
		var landed := 0
		for i in n:
			var hit := DamageService.roll_enemy_hit(e.combatant, e.def, 0.01, e.combatant.rng)
			hit.status_chance = 0.0
			if DamageService.apply_hit(hit, p.combatant) > 0.0:
				landed += 1
		return landed
	var clear: int = hits.call(200)
	e.combatant.apply_status("sandblind", 0.5, 30.0)
	var blind: int = hits.call(200)
	runner.check(clear == 200, "clear-eyed attacks all land (%d / 200)" % clear)
	runner.check(blind > 60 and blind < 140, "half the blinded attacks miss (%d / 200 land)" % blind)
	var spell := HitData.new()
	spell.source = e.combatant
	spell.is_spell = true
	spell.can_be_evaded = false
	spell.attacker_level = 17
	spell.damage = {"fire": 1.0}
	var spells := 0
	for i in 50:
		if DamageService.apply_hit(spell, p.combatant) > 0.0:
			spells += 1
	runner.check(spells == 50, "the blindness spoils attacks, not spells (%d / 50)" % spells)
	await _cleanup()


func test_heat_vent_telegraphs_then_erupts() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(3, 3), true, "ew_valve", 0.0, "heat_vent")
	var beside := a.hazard(Vector3(10, 0, 0), Vector2(3, 3), true, "", 0.0, "heat_vent")
	runner.check(h.kind == "heat_vent" and is_equal_approx(h.period, 4.0), "vent built, erupting every %.1f s" % h.period)
	var p := _player(a, Vector3(0, 0.05, 0.4))
	var e := _enemy(a, "cinder_husk", Vector3(10.3, 0.05, 0))
	p.combatant.stats.set_source("test", {"life": 5000.0})
	p.combatant.reset_full()
	await _frames(1)
	var life0 := p.combatant.life
	var elife0 := e.combatant.life
	_run(h, 27)  # 2.7 s: smouldering
	_run(beside, 27)
	runner.check(not h.vent_warning() and h.eruptions == 0, "it smoulders first")
	runner.check(is_equal_approx(p.combatant.life, life0), "a smouldering vent does no harm")
	_run(h, 4)  # 3.1 s: inside the 1.2 s warning
	_run(beside, 4)
	runner.check(h.vent_warning(), "the ring glows before the eruption (telegraph)")
	runner.check((h._ring.material_override as StandardMaterial3D).albedo_color.a > 0.1, "the ring is lit")
	_run(h, 10)  # 4.1 s
	_run(beside, 10)
	runner.check(h.eruptions == 1 and h.vent_hits == 1, "it erupted and hit the player on it")
	var lost := life0 - p.combatant.life
	var expect := h.dps * Hazard.ERUPT_MULT * DamageService.resist_mult(p.combatant.stats.get_stat("res_fire"))
	runner.check(lost > expect * 0.9 and lost < expect * 1.1, "fire damage %.1f (≈ %.1f)" % [lost, expect])
	runner.check(p.combatant.has_status("burn"), "and ignited them")
	runner.check(beside.eruptions == 1 and beside.vent_hits == 0, "a vent 10 m away erupted without a hit")
	runner.check(is_equal_approx(e.combatant.life, elife0), "enemies are made for the place")
	runner.check(not h.vent_warning(), "the beat starts again")
	# the valve seals it
	GameState.set_flag("ew_valve", true)
	runner.check(not h.active, "the valve seals the vent")
	_run(h, 60)
	runner.check(h.eruptions == 1, "a sealed vent never erupts")
	await _cleanup()


func test_vents_take_turns_by_phase() -> void:
	await _begin()
	var a := _stub()
	var vents: Array = []
	for i in 3:
		var lh := LayoutHazard.new()
		lh.kind = "heat_vent"
		lh.size = Vector2(2.5, 2.5)
		lh.period = 3.0
		lh.phase = float(i)
		a.add_child(lh)
		lh.position = Vector3(i * 4.0, 0, 0)
		vents.append(lh.apply(a))
		lh.queue_free()
	runner.check(vents.all(func(v): return v.kind == "heat_vent" and is_equal_approx(v.period, 3.0)), "layout vents with their beat")
	var first: Array = []
	for step in 31:
		for k in 3:
			var v: Hazard = vents[k]
			var before := v.eruptions
			v._physics_process(0.1)
			if before == 0 and v.eruptions == 1:
				first.append(k)
	runner.check(first.size() == 3 and first[0] != first[1] and first[1] != first[2], "each vent erupts in its turn %s" % str(first))
	# layout sandstorm with its push
	var ls := LayoutHazard.new()
	ls.kind = "sandstorm"
	ls.flow = 3.5
	ls.circle = false
	ls.size = Vector2(6, 14)
	a.add_child(ls)
	ls.rotation.y = PI
	var s := ls.apply(a)
	runner.check(s.kind == "sandstorm" and is_equal_approx(s.flow, 3.5), "layout sandstorm with its push")
	runner.check(s.flow_at(a.to_global(Vector3(0, 0, 1))).z > 3.4, "turned 180°: blows along +Z")
	ls.queue_free()
	await _cleanup()


func test_boss_sandstorm_edge_and_vent_pools() -> void:
	await _begin()
	var a := _stub()
	var ph := BossPhaseData.new()
	ph.edge_radius = 11.0
	ph.edge_kind = "sandstorm"
	ph.pool_kind = "heat_vent"
	ph.pool_radius = 2.4
	ph.pool_time = 9.0
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 20
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.arena_center = a.to_global(Vector3.ZERO)
	b.build_edge(a, ph)
	runner.check(b._edge_decals.size() == 18, "18 pieces of sandstorm ring the arena")
	var inward := 0
	for d in b._edge_decals:
		var h := d as Hazard
		if h == null or h.kind != "sandstorm":
			continue
		var r := h.global_position - b.arena_center
		r.y = 0.0
		var v := h.flow_at(h.global_position + Vector3(0, 0.05, 0))
		if v.normalized().dot(-r.normalized()) > 0.99 and is_equal_approx(v.length(), Boss.STORM_PUSH):
			inward += 1
	runner.check(inward == 18, "every piece drives inwards, towards the boss (%d)" % inward)
	b._clear_edge()
	var pool := b.spawn_pool(a, a.to_global(Vector3(3, 0, 3)), ph)
	runner.check(pool != null and pool.kind == "heat_vent" and is_equal_approx(pool.period, Boss.VENT_PERIOD)
		and is_equal_approx(pool.lifetime, 9.0), "a vent pool: heat vent on the boss's beat, for pool_time")
	runner.check(not pool.vent_warning(), "a fresh vent does not erupt at once")
	await _cleanup()
