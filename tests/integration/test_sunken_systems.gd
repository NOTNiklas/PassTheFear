extends RefCounted
## FP-10: the Sunken Crown's water (REGION_SUNKEN_CROWN.md §3.1).
## - Hazard kind "current" carries the player and ordinary enemies downstream (the node's −Z) at `flow`
##   m/s, soaks them (Wet), stops at walls, leaves bosses where they stand and stills when its sluice
##   flag is set;
## - kind "whirlpool" drags bodies to its centre (a Brine Bloat's death burst leaves one);
## - LayoutHazard passes the water kinds and their flow through;
## - the boss edge kind "current" turns the arena edge into a ring of current (the maelstrom).

const SLOT := 96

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
	GameState.new_character("warden", "Sunken")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	GameState.set_flag("sc_sluice", false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 12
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
	var e := Enemy.create(DB.enemy(id), 12)
	a.actors.add_child(e)
	e.global_position = a.to_global(at)
	e.set_physics_process(false)
	return e


## Runs the hazard's physics `steps` times at 0.1 s.
func _run(h: Hazard, steps: int) -> void:
	for i in steps:
		h._physics_process(0.1)


func test_current_carries_player_and_enemies_downstream() -> void:
	await _begin()
	var a := _stub()
	# a 20 × 6 m channel turned 90°: forward (−Z) becomes −X
	var h := a.hazard(Vector3.ZERO, Vector2(6, 20), false, "sc_sluice", PI / 2.0, "current", 4.0)
	runner.check(h.kind == "current" and is_equal_approx(h.flow, 4.0), "current built with its flow")
	var p := _player(a, Vector3(4, 0.05, 0))
	var e := _enemy(a, "drowned_courtier", Vector3(2, 0.05, 1.5))
	var outside := _enemy(a, "drowned_courtier", Vector3(0, 0.05, 8))
	await _frames(2)
	var v := h.flow_at(p.global_position)
	runner.check(v.x < -3.9 and absf(v.z) < 0.01, "flow points downstream along −X (%s)" % v)
	var p0 := p.global_position
	var e0 := e.global_position
	var o0 := outside.global_position
	_run(h, 5)
	runner.check(p.global_position.x < p0.x - 1.8, "player carried %.2f m" % (p0.x - p.global_position.x))
	runner.check(absf(p.global_position.z - p0.z) < 0.05, "no sideways drift")
	runner.check(e.global_position.x < e0.x - 1.8, "enemy carried %.2f m" % (e0.x - e.global_position.x))
	runner.check(outside.global_position.distance_to(o0) < 0.01, "an enemy outside the water stays")
	runner.check(p.combatant.has_status("wet") and e.combatant.has_status("wet"), "the water soaks (Wet)")
	runner.check(not p.combatant.has_status("burn") and is_equal_approx(p.combatant.life, p.combatant.max_life()),
		"water does no damage")
	await _cleanup()


func test_walls_stop_the_current_and_bosses_stand_fast() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(10, 10), false, "", 0.0, "current", 5.0)  # forward −Z
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(10, 3, 0.5)
	cs.shape = bs
	wall.add_child(cs)
	a.add_child(wall)
	wall.position = Vector3(0, 1.5, -3.0)
	var p := _player(a, Vector3(0, 0.05, 0))
	var boss := _enemy(a, "drowned_courtier", Vector3(3, 0.05, 2))
	boss.combatant.is_boss = true
	await _frames(2)
	var b0 := boss.global_position
	_run(h, 20)  # 10 m worth of flow
	runner.check(p.global_position.z > -2.8, "the wall stops the player (z %.2f)" % p.global_position.z)
	runner.check(p.global_position.z < -1.5, "but the current pushed up to it (z %.2f)" % p.global_position.z)
	runner.check(boss.global_position.distance_to(b0) < 0.01, "a boss is not carried")
	await _cleanup()


func test_sluice_stills_the_current() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(8, 8), true, "sc_sluice", 0.0, "current")
	runner.check(is_equal_approx(h.flow, Hazard.DEFAULT_FLOW["current"]), "default flow %.1f m/s" % h.flow)
	var p := _player(a, Vector3(0, 0.05, 1))
	await _frames(2)
	GameState.set_flag("sc_sluice", true)
	runner.check(not h.active, "the sluice stills the water")
	var p0 := p.global_position
	_run(h, 5)
	runner.check(p.global_position.distance_to(p0) < 0.01, "still water carries nothing")
	runner.check(h.flow_at(p.global_position) == Vector3.ZERO, "no flow")
	# built with the flag already set: still from the start
	var h2 := a.hazard(Vector3(10, 0, 0), Vector2(4, 4), true, "sc_sluice", 0.0, "current")
	runner.check(not h2.active, "built still when the sluice is closed")
	await _cleanup()


func test_whirlpool_drags_to_its_centre() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(8, 8), true, "", 0.0, "whirlpool", 3.0)
	var p := _player(a, Vector3(3, 0.05, 0))
	var e := _enemy(a, "reef_stalker", Vector3(0, 0.05, -3))
	await _frames(2)
	var dp := p.global_position.length()
	var de := Vector2(e.global_position.x, e.global_position.z).length()
	_run(h, 5)
	runner.check(Vector2(p.global_position.x, p.global_position.z).length() < dp - 1.2, "player dragged in")
	runner.check(Vector2(e.global_position.x, e.global_position.z).length() < de - 1.2, "enemy dragged in")
	_run(h, 30)
	runner.check(Vector2(p.global_position.x, p.global_position.z).length() < 0.6, "settles in the eye")
	# a negative flow throws bodies out
	var out := a.hazard(Vector3(20, 0, 0), Vector2(8, 8), true, "", 0.0, "whirlpool", -3.0)
	var q := _player(a, Vector3(21, 0.05, 0))
	_run(out, 5)
	runner.check(q.global_position.x > 22.2, "negative flow throws out (x %.2f)" % q.global_position.x)
	await _cleanup()


func test_brine_bloat_bursts_into_a_whirlpool() -> void:
	await _begin()
	var a := _stub()
	var e := _enemy(a, "brine_bloat", Vector3(5, 0.05, 5))
	await _frames(1)
	var before := a.props.get_children().filter(func(n): return n is Hazard).size()
	e._death_hazard()
	var hz: Array = a.props.get_children().filter(func(n): return n is Hazard)
	runner.check(hz.size() == before + 1, "a hazard is left behind")
	if hz.size() > before:
		var h: Hazard = hz[-1]
		runner.check(h.kind == "whirlpool" and h.lifetime > 0.0 and h.lifetime <= 3.0, "a short-lived whirlpool")
		runner.check(is_equal_approx(h.flow, Hazard.DEFAULT_FLOW["whirlpool"]), "default pull")
	await _cleanup()


func test_layout_hazard_passes_water_through() -> void:
	await _begin()
	var a := _stub()
	var lh := LayoutHazard.new()
	lh.kind = "current"
	lh.flow = 5.5
	lh.circle = false
	lh.size = Vector2(4, 12)
	a.add_child(lh)
	lh.rotation.y = PI
	var h := lh.apply(a)
	runner.check(h.kind == "current" and is_equal_approx(h.flow, 5.5), "layout current with its flow")
	runner.check(h.flow_at(a.to_global(Vector3(0, 0, 1))).z > 5.4, "turned 180°: flows along +Z")
	var lb := LayoutHazard.new()
	lb.kind = "burn"
	lb.flow = 9.0
	a.add_child(lb)
	var hb := lb.apply(a)
	runner.check(hb.kind == "burn" and hb.flow_at(a.to_global(Vector3.ZERO)) == Vector3.ZERO, "burning ground has no flow")
	lh.queue_free()
	lb.queue_free()
	await _cleanup()


func test_maelstrom_edge_is_a_ring_of_current() -> void:
	await _begin()
	var a := _stub()
	var ph := BossPhaseData.new()
	ph.edge_radius = 10.0
	ph.edge_kind = "current"
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 12
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.arena_center = a.to_global(Vector3.ZERO)
	b.build_edge(a, ph)
	runner.check(b._edge_decals.size() == 18, "18 pieces of current ring the arena")
	var tangential := 0
	for d in b._edge_decals:
		var h := d as Hazard
		if h == null or h.kind != "current":
			continue
		var r := h.global_position - b.arena_center
		r.y = 0.0
		var v := h.flow_at(h.global_position + Vector3(0, 0.05, 0))
		if absf(v.normalized().dot(r.normalized())) < 0.05 and v.length() > 3.0 \
				and r.normalized().cross(v.normalized()).y < -0.95:
			tangential += 1
	runner.check(tangential == 18, "every piece flows along the ring, the same way round (%d)" % tangential)
	b._clear_edge()
	runner.check(b._edge_decals.is_empty(), "the maelstrom clears")
	await _cleanup()
