extends RefCounted
## FP-13a: the Rift's mechanics (REGION_THE_RIFT.md §3).
## - Hazard kind "gravity_well" pulls the player and ordinary enemies towards its eye (harder near it, bosses
##   stand fast), crushes the player in its core (chaos), bends projectiles flying through it towards the eye
##   and mends when its anchor flag is set; LayoutHazard passes it on;
## - Hazard kind "crumble" is solid, telegraphs, falls open into the void and reforms on its beat; the player on
##   the open void falls (FALL_DAMAGE of their life) and comes back up beyond the rim (towards `return_point`
##   when set); enemies are never moved; `Hazard.void_at` reports the open void; a rift anchor (`off_flag`)
##   holds it solid; LayoutHazard passes period, phase and open time;
## - the boss: pool kinds "gravity_well" and "crumble", edge kind "crumble" (the Unmaking, in turns).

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
	GameState.new_character("warden", "Rift")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	GameState.set_flag("rift_anchor", false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 27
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
	box.size = Vector3(120, 1, 120)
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
	var e := Enemy.create(DB.enemy(id), 27)
	a.actors.add_child(e)
	e.global_position = a.to_global(at)
	e.set_physics_process(false)
	return e


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func test_gravity_well_pulls_bodies_not_bosses() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(10, 10), true, "rift_anchor", 0.0, "gravity_well")
	runner.check(h.kind == "gravity_well" and h.active and is_equal_approx(h.flow, Hazard.DEFAULT_FLOW["gravity_well"]),
		"a gravity well with its default pull")
	runner.check(h.get_node_or_null("Swirl") != null, "with its swirl")
	h.set_physics_process(false)
	var p := _player(a, Vector3(4, 0.05, 0))
	var e := _enemy(a, "voidspawn", Vector3(0, 0.05, -3))
	var out := _enemy(a, "voidspawn", Vector3(9, 0.05, 0))
	var boss := _enemy(a, "shard_sentinel", Vector3(-3, 0.05, 0))
	boss.combatant.is_boss = true
	await _frames(1)
	# the pull grows towards the eye
	var rim := h.flow_at(a.to_global(Vector3(4.9, 0, 0))).length()
	var near := h.flow_at(a.to_global(Vector3(1.0, 0, 0))).length()
	runner.check(near > rim * 2.0, "harder near the eye (%.2f vs %.2f m/s)" % [near, rim])
	runner.check(h.flow_at(a.to_global(Vector3(2, 0, 0))).x < 0.0, "towards the eye")
	runner.check(h.flow_at(a.to_global(Vector3(7, 0, 0))) == Vector3.ZERO, "nothing outside")
	var p0 := p.global_position
	var e0 := e.global_position
	var o0 := out.global_position
	var b0 := boss.global_position
	for i in 10:
		h.carry_all(0.1)
	runner.check(_flat(p.global_position).length() < _flat(p0).length() - 0.4, "the player is drawn in (%.2f → %.2f m)"
		% [_flat(p0).length(), _flat(p.global_position).length()])
	runner.check(_flat(e.global_position).length() < _flat(e0).length() - 0.4, "an enemy is drawn in")
	runner.check(out.global_position.distance_to(o0) < 0.01, "outside: nothing moves")
	runner.check(boss.global_position.distance_to(b0) < 0.01, "a boss stands fast")
	# the crushing core
	var life0 := p.combatant.life
	runner.check(not h.crush(p), "the rim does not crush")
	p.global_position = a.to_global(Vector3(0.8, 0.05, 0))
	runner.check(h.crush(p) and p.combatant.life < life0, "the core crushes (%.1f → %.1f)" % [life0, p.combatant.life])
	runner.check(not out.combatant.has_status("wet"), "no soaking")
	# the anchor mends it
	GameState.set_flag("rift_anchor", true)
	runner.check(not h.active and h.flow_at(a.to_global(Vector3(2, 0, 0))) == Vector3.ZERO, "an anchor mends torn space")
	await _cleanup()


func test_gravity_well_bends_projectiles() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(10, 10), true, "rift_anchor", 0.0, "gravity_well")
	await _frames(1)
	runner.check(Hazard._wells.has(h), "the well registers")
	runner.check(Hazard.bend(a.to_global(Vector3(30, 1, 0)), Vector3.RIGHT, 10.0, 0.1) == Vector3.RIGHT, "no bend outside")
	var bent := Hazard.bend(a.to_global(Vector3(0, 1, 2)), Vector3.RIGHT, 10.0, 0.1)
	runner.check(bent.z < -0.01 and is_equal_approx(bent.length(), 1.0), "a bolt passing the eye turns towards it (%s)" % str(bent))
	var through := Projectile.spawn(a, a.to_global(Vector3(-6, 1.2, 2)), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	var straight := Projectile.spawn(a, a.to_global(Vector3(-6, 1.2, 30)), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	through.set_physics_process(false)
	straight.set_physics_process(false)
	for i in 10:
		through._physics_process(0.1)
		straight._physics_process(0.1)
	var dz := a.to_local(through.global_position).z - 2.0
	runner.check(dz < -0.3, "a bolt through the well curves in (%.2f m)" % dz)
	runner.check(is_equal_approx(a.to_local(straight.global_position).z, 30.0) and straight.direction.is_equal_approx(Vector3.RIGHT),
		"a bolt elsewhere flies straight")
	runner.check(through.direction.z < -0.05, "and keeps its new heading")
	through.queue_free()
	straight.queue_free()
	GameState.set_flag("rift_anchor", true)
	runner.check(Hazard.bend(a.to_global(Vector3(0, 1, 2)), Vector3.RIGHT, 10.0, 0.1) == Vector3.RIGHT, "a mended well bends nothing")
	# the layout passes the kind and its pull
	var lh := LayoutHazard.new()
	lh.kind = "gravity_well"
	lh.size = Vector2(6, 6)
	lh.flow = 2.8
	a.add_child(lh)
	var lw := lh.apply(a)
	runner.check(lw.kind == "gravity_well" and is_equal_approx(lw.flow, 2.8), "a layout gravity well with its pull")
	lh.queue_free()
	await _cleanup()
	runner.check(Hazard._wells.all(func(x): return is_instance_valid(x) and x.is_inside_tree()), "freed wells unregister")


func test_crumbling_ground_falls_and_reforms() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(4, 4), true, "", 0.0, "crumble")
	h.set_physics_process(false)
	h.period = 3.0
	h.open_time = 2.0
	h._crumble_t = 3.0
	runner.check(h.kind == "crumble" and h.crumble_state == "solid" and h.get_node_or_null("Slab") != null, "solid ground")
	var p := _player(a, Vector3(0.6, 0.05, 0.3))
	var e := _enemy(a, "rift_stalker", Vector3(-0.5, 0.05, 0))
	await _frames(1)
	var e0 := e.global_position
	var life0 := p.combatant.life
	var full := p.combatant.max_life()
	var at := a.to_global(Vector3(0.5, 0, 0))
	# the beat: solid → warn → open
	var t := 0.0
	var warned_at := -1.0
	while h.crumble_state != "open" and t < 10.0:
		h.crumble_step(0.1)
		t += 0.1
		if warned_at < 0.0 and h.crumble_warning():
			warned_at = t
	runner.check(warned_at > 0.0 and absf(t - warned_at - Hazard.CRUMBLE_WARN) < 0.15,
		"telegraphed %.1f s before it opens (%.1f)" % [Hazard.CRUMBLE_WARN, t - warned_at])
	runner.check(h.is_open() and Hazard.void_at(at), "open over the void")
	runner.check(not h.get_node("Slab").visible, "the slab is gone")
	# the player fell on the opening step
	var r := _flat(a.to_local(p.global_position)).length()
	runner.check(h.falls == 1 and absf(r - (2.0 + Hazard.RIM_MARGIN)) < 0.05, "the player fell and came up at the rim (r %.2f)" % r)
	runner.check(_flat(a.to_local(p.global_position)).normalized().dot(Vector3(0.6, 0, 0.3).normalized()) > 0.99,
		"on the side they fell from")
	runner.check(absf(life0 - p.combatant.life - full * Hazard.FALL_DAMAGE) < 1.0, "a fall costs %.0f%% life" % (Hazard.FALL_DAMAGE * 100.0))
	runner.check(e.global_position.distance_to(e0) < 0.01, "an enemy drifts over the void, unmoved")
	# walking onto the open void
	p.global_position = a.to_global(Vector3(0, 0.05, -1))
	h.crumble_step(0.1)
	runner.check(h.falls == 2 and a.to_local(p.global_position).z < -2.5, "stepping onto it is a fall too")
	# it reforms
	for i in 25:
		h.crumble_step(0.1)
	runner.check(h.crumble_state == "solid" and h.get_node("Slab").visible and not Hazard.void_at(at), "and reforms")
	p.global_position = a.to_global(Vector3(0.2, 0.05, 0))
	h.crumble_step(0.1)
	runner.check(h.falls == 2, "solid ground holds")
	await _cleanup()


func test_rim_return_layout_and_anchor() -> void:
	await _begin()
	var a := _stub()
	# a rectangle with a return point: the player comes back up on that side
	var h := a.hazard(Vector3(10, 0, 0), Vector2(6, 2), false, "rift_anchor", 0.0, "crumble")
	h.set_physics_process(false)
	h.return_point = a.to_global(Vector3(10, 0, -20))
	var p := _player(a, Vector3(11, 0.05, 0.6))
	h.crumble_state = "open"
	runner.check(h.fall_check(p), "the player falls")
	var l := a.to_local(p.global_position)
	runner.check(absf(l.z - (-1.0 - Hazard.RIM_MARGIN)) < 0.05 and absf(l.x - 11.0) < 0.05,
		"back up beyond the rim towards the return point (%s)" % str(l))
	h.crumble_state = "solid"
	# the anchor holds the ground
	GameState.set_flag("rift_anchor", true)
	runner.check(not h.active and h.crumble_state == "solid", "a rift anchor stabilises the ground")
	h._crumble_t = 0.0
	h._physics_process(0.5)
	runner.check(h.crumble_state == "solid" and not h.is_open(), "it no longer falls open")
	# the layout passes the beat
	var lh := LayoutHazard.new()
	lh.kind = "crumble"
	lh.circle = false
	lh.size = Vector2(4, 3)
	lh.period = 5.0
	lh.phase = 2.0
	lh.open_time = 2.5
	a.add_child(lh)
	var c := lh.apply(a)
	runner.check(c.kind == "crumble" and not c.circle and is_equal_approx(c.period, 5.0) and is_equal_approx(c.open_time, 2.5)
		and is_equal_approx(c._crumble_t, 3.0), "a layout crumbling tile with its beat and offset")
	lh.queue_free()
	await _cleanup()
	runner.check(Hazard._crumbles.all(func(x): return is_instance_valid(x) and x.is_inside_tree()), "freed tiles unregister")


func test_boss_unmaking_edge_and_rift_pools() -> void:
	await _begin()
	var a := _stub()
	var ph := BossPhaseData.new()
	ph.edge_radius = 12.0
	ph.edge_kind = "crumble"
	ph.pool_kind = "gravity_well"
	ph.pool_radius = 2.6
	ph.pool_time = 9.0
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 30
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.arena_center = a.to_global(Vector3.ZERO)
	b.build_edge(a, ph)
	var ring: Array = b._edge_decals.filter(func(d): return d is Hazard and (d as Hazard).kind == "crumble")
	runner.check(ring.size() == 18, "18 crumbling pieces ring the arena (%d)" % ring.size())
	var beats := {}
	for d in ring:
		var hz := d as Hazard
		beats[snappedf(hz._crumble_t, 0.01)] = true
		runner.check(hz.return_point == b.arena_center, "who falls at the edge comes back up inside")
	runner.check(beats.size() == Boss.EDGE_TURNS, "the rim falls in %d turns (%d)" % [Boss.EDGE_TURNS, beats.size()])
	var piece := ring[0] as Hazard
	var p := _player(a, Vector3.ZERO)
	p.global_position = piece.global_position + Vector3(0, 0.05, 0)
	piece.crumble_state = "open"
	piece.fall_check(p)
	var r := _flat(p.global_position - b.arena_center).length()
	runner.check(r < _flat(piece.global_position - b.arena_center).length() - 2.0, "a fall at the edge lands inward (r %.1f)" % r)
	b._clear_edge()
	var well := b.spawn_pool(a, a.to_global(Vector3(3, 0, 3)), ph)
	runner.check(well != null and well.kind == "gravity_well" and is_equal_approx(well.flow, Boss.WELL_PULL)
		and is_equal_approx(well.lifetime, 9.0), "a gravity-well pool for pool_time")
	ph.pool_kind = "crumble"
	var crack := b.spawn_pool(a, a.to_global(Vector3(-3, 0, 3)), ph)
	runner.check(crack != null and crack.kind == "crumble" and is_equal_approx(crack._crumble_t, Hazard.CRUMBLE_WARN)
		and crack.return_point == b.arena_center, "a crumbling pool cracks at once")
	crack.crumble_step(0.05)
	runner.check(crack.crumble_warning(), "and telegraphs its fall")
	await _cleanup()
