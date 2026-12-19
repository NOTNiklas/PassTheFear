extends RefCounted
## FP-12a: the City of Echoes' mechanics (REGION_CITY_OF_ECHOES.md §3).
## - echoes: an enemy with `death_echo` rises at once as a translucent copy with Enemy.ECHO_LIFE of its life
##   and ECHO_DAMAGE % less damage, turns on its killer, gives no xp or loot, never echoes again and fades
##   after ECHO_TIME s; a lightning killing blow leaves no echo; enemies without the trait never echo;
## - Hazard kind "time_slow" Time-Slows the player and ordinary enemies inside (not bosses), does no damage,
##   slows projectiles flying through it and dissolves when its clock flag is set; LayoutHazard passes it on;
## - the boss: edge kind "time_slow" (the still margin), pool kind "time_slow", and summons as echoes
##   (`summon_echo_time`).

const SLOT := 97

var runner
var _nodes: Array = []
var _prev_slot := 0
var _kills: Array = []


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Echo")
	_kills.clear()
	if not EventBus.enemy_killed.is_connected(_on_killed):
		EventBus.enemy_killed.connect(_on_killed)


func _on_killed(id: String, _pos: Vector3, xp: float, _boss: bool) -> void:
	_kills.append([id, xp])


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	if EventBus.enemy_killed.is_connected(_on_killed):
		EventBus.enemy_killed.disconnect(_on_killed)
	GameState.set_flag("echo_clock", false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 22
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
	var e := Enemy.create(DB.enemy(id), 22)
	a.actors.add_child(e)
	e.global_position = a.to_global(at)
	e.set_physics_process(false)
	return e


func _kill(e: Enemy, type: String, by: Combatant) -> void:
	e.combatant.apply_damage(e.combatant.life + 10.0, type, by)


func _echoes(a: StubArea) -> Array:
	return a.actors.get_children().filter(func(n): return n is Enemy and (n as Enemy).is_echo)


func test_a_dying_enemy_rises_as_an_echo() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a, Vector3(0, 0.05, 0))
	var e := _enemy(a, "mirror_shade", Vector3(2, 0.05, 0))
	await _frames(1)
	runner.check(DB.enemy("mirror_shade").death_echo >= 1.0, "a mirror shade always echoes")
	var full := e.combatant.max_life()
	_kill(e, "physical", p.combatant)
	var echo := e.echo
	runner.check(echo != null and is_instance_valid(echo) and echo.is_echo, "an echo rose from the body")
	if echo == null:
		await _cleanup()
		return
	runner.check(_echoes(a).size() == 1, "exactly one echo")
	runner.check(echo.global_position.distance_to(e.global_position) < 0.2, "where it fell")
	runner.check(is_equal_approx(echo.combatant.max_life(), full * Enemy.ECHO_LIFE), "%.0f%% of its life (%.1f of %.1f)"
		% [Enemy.ECHO_LIFE * 100.0, echo.combatant.max_life(), full])
	runner.check(is_equal_approx(echo.combatant.life, echo.combatant.max_life()), "at full echo life")
	runner.check(is_equal_approx(echo.combatant.stats.get_stat("damage"), -Enemy.ECHO_DAMAGE), "%.0f%% less damage" % Enemy.ECHO_DAMAGE)
	runner.check(echo.target == p and echo.state == "chase" and echo._cooldown == 0.0, "it turns on its killer at once")
	runner.check(echo.visual.ghost, "it is translucent")
	var mats := 0
	for m in echo.visual._meshes:
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as BaseMaterial3D
			if mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a < 0.6:
				mats += 1
	runner.check(mats > 0, "its surfaces are see-through (%d)" % mats)
	runner.check(_kills.size() == 1 and _kills[0][0] == "mirror_shade", "the kill counted once (%s)" % str(_kills))
	# the echo falls: no xp, no second echo
	_kill(echo, "physical", p.combatant)
	runner.check(echo.state == "dead" and echo.echo == null, "an echo never echoes")
	runner.check(_kills.size() == 1, "an echo gives no experience")
	await _frames(2)
	runner.check(_echoes(a).filter(func(x): return x.state != "dead").is_empty(), "no echo of the echo")
	await _cleanup()


func test_echoes_fade_and_lightning_scatters() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a, Vector3(0, 0.05, 0))
	# lightning: no echo
	var e := _enemy(a, "mirror_shade", Vector3(3, 0.05, 0))
	await _frames(1)
	e.combatant.apply_damage(5.0, "lightning", p.combatant)
	_kill(e, "lightning", p.combatant)
	runner.check(e.state == "dead" and e.echo == null, "a lightning killing blow scatters the memory")
	# an enemy without the trait never echoes
	var w := _enemy(a, "archive_warden", Vector3(-3, 0.05, 0))
	await _frames(1)
	_kill(w, "physical", p.combatant)
	runner.check(w.state == "dead" and w.echo == null, "an archive warden leaves no echo")
	# the echo fades after its time, giving nothing
	var s := _enemy(a, "mirror_shade", Vector3(0, 0.05, 4))
	await _frames(1)
	_kill(s, "cold", p.combatant)
	var echo := s.echo
	runner.check(echo != null and is_equal_approx(echo.echo_t, Enemy.ECHO_TIME), "an echo for %.0f s" % Enemy.ECHO_TIME)
	if echo != null:
		var kills := _kills.size()
		echo.set_physics_process(false)
		var steps := 0
		while echo.state != "dead" and steps < 80:
			echo._physics_step(0.1)
			steps += 1
		runner.check(echo.state == "dead" and steps >= 48 and steps <= 52, "it fades after its time (%d × 0.1 s)" % steps)
		runner.check(_kills.size() == kills, "a faded echo gives nothing")
		await _frames(70)
		runner.check(not is_instance_valid(echo), "and is gone")
	# the chance is a chance: hollow citizens echo often, not always
	var risen := 0
	for i in 20:
		var c := _enemy(a, "hollow_citizen", Vector3(-6 + i * 0.6, 0.05, -6))
		await _frames(1)
		_kill(c, "physical", p.combatant)
		if c.echo != null:
			risen += 1
	runner.check(risen > 4 and risen < 20, "hollow citizens echo %d / 20 times (chance %.1f)" % [risen, DB.enemy("hollow_citizen").death_echo])
	await _cleanup()


func test_stilled_time_slows_bodies_not_bosses() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(8, 8), true, "echo_clock", 0.0, "time_slow")
	runner.check(h.kind == "time_slow" and h.active, "stilled time built")
	runner.check(h.get_node_or_null("Dial") != null, "with its turning dial")
	var p := _player(a, Vector3(1, 0.05, 0))
	var e := _enemy(a, "clockwork_hound", Vector3(-1, 0.05, 1))
	var out := _enemy(a, "clockwork_hound", Vector3(12, 0.05, 0))
	var boss := _enemy(a, "archive_warden", Vector3(0, 0.05, -2))
	boss.combatant.is_boss = true
	await _frames(1)
	var life0 := p.combatant.life
	h._t = 0.0  # the next tick now (the physics frame above already ticked once)
	var n := h.still_all(0.1)
	runner.check(n == 2, "two bodies slowed (%d)" % n)
	runner.check(p.combatant.has_status("timeslow") and e.combatant.has_status("timeslow"), "player and enemy are Time-Slowed")
	runner.check(not out.combatant.has_status("timeslow"), "outside: time runs")
	runner.check(not boss.combatant.has_status("timeslow"), "a boss is not slowed")
	runner.check(is_equal_approx(p.combatant.slow_factor(), 1.0 - Hazard.TIMESLOW), "moves at %.0f%%" % (p.combatant.slow_factor() * 100.0))
	runner.check(is_equal_approx(p.combatant.life, life0), "stilled time does no damage")
	# projectiles crawl inside
	runner.check(is_equal_approx(Hazard.time_scale_at(a.to_global(Vector3(2, 1, 0))), Hazard.PROJECTILE_TIME)
		and is_equal_approx(Hazard.time_scale_at(a.to_global(Vector3(9, 1, 0))), 1.0), "time scale inside / outside")
	var slow := Projectile.spawn(a, a.to_global(Vector3(-2, 1.2, 0)), Vector3.RIGHT, 10.0, 30.0, "enemy", Color.WHITE, Callable())
	var fast := Projectile.spawn(a, a.to_global(Vector3(-2, 1.2, 10)), Vector3.RIGHT, 10.0, 30.0, "enemy", Color.WHITE, Callable())
	slow.set_physics_process(false)
	fast.set_physics_process(false)
	var s0 := slow.global_position
	var f0 := fast.global_position
	for i in 5:
		slow._physics_process(0.1)
		fast._physics_process(0.1)
	var ds := slow.global_position.distance_to(s0)
	var df := fast.global_position.distance_to(f0)
	runner.check(is_equal_approx(df, 5.0) and is_equal_approx(ds, 5.0 * Hazard.PROJECTILE_TIME),
		"a bolt in stilled time crawls (%.2f m vs %.2f m)" % [ds, df])
	slow.queue_free()
	fast.queue_free()
	# the clock restarts
	GameState.set_flag("echo_clock", true)
	runner.check(not h.active and is_equal_approx(Hazard.time_scale_at(a.to_global(Vector3(2, 1, 0))), 1.0), "a restarted clock lets time run on")
	p.combatant.status.clear()
	h._physics_process(1.0)
	runner.check(not p.combatant.has_status("timeslow"), "and slows no more")
	await _cleanup()
	runner.check(Hazard._time_fields.all(func(x): return is_instance_valid(x) and x.is_inside_tree()), "freed fields unregister")


func test_layout_time_slow_and_weaver_bolts() -> void:
	await _begin()
	var a := _stub()
	var lh := LayoutHazard.new()
	lh.kind = "time_slow"
	lh.circle = false
	lh.size = Vector2(6, 10)
	lh.off_flag = "echo_clock"
	a.add_child(lh)
	var h := lh.apply(a)
	runner.check(h.kind == "time_slow" and not h.circle and h.off_flag == "echo_clock", "layout stilled time with its clock flag")
	lh.queue_free()
	# the memory weaver's bolts Time-Slow
	var w := DB.enemy("memory_weaver")
	runner.check(w.status_effect == "timeslow" and w.status_chance > 0.0, "memory weaver bolts Time-Slow")
	var st := DB.status("timeslow")
	runner.check(st != null and st.magnitude_kind == "slow" and is_equal_approx(st.default_magnitude, Hazard.TIMESLOW),
		"status timeslow: a %.0f%% slow" % (Hazard.TIMESLOW * 100.0))
	runner.check(ResourceLoader.exists("res://assets/ui/icons/statuses/timeslow.png"), "Time-Slowed has its icon")
	await _cleanup()


func test_boss_still_margin_pools_and_echo_summons() -> void:
	await _begin()
	var a := _stub()
	var ph := BossPhaseData.new()
	ph.edge_radius = 12.0
	ph.edge_kind = "time_slow"
	ph.pool_kind = "time_slow"
	ph.pool_radius = 2.6
	ph.pool_time = 10.0
	ph.summon_enemy_id = "mirror_shade"
	ph.summon_count = 3
	ph.summon_radius = 4.0
	ph.summon_echo_time = 10.0
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 25
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.arena_center = a.to_global(Vector3.ZERO)
	b.build_edge(a, ph)
	var ring: Array = b._edge_decals.filter(func(d): return d is Hazard and (d as Hazard).kind == "time_slow")
	runner.check(ring.size() == 18, "18 pieces of stilled time ring the arena (%d)" % ring.size())
	var at_edge := 0
	for d in ring:
		var r: float = ((d as Hazard).global_position - b.arena_center).length()
		if r > ph.edge_radius:
			at_edge += 1
	runner.check(at_edge == 18, "all beyond the edge radius")
	b._clear_edge()
	var pool := b.spawn_pool(a, a.to_global(Vector3(3, 0, 3)), ph)
	runner.check(pool != null and pool.kind == "time_slow" and is_equal_approx(pool.lifetime, 10.0), "a stilled pool for pool_time")
	var summons: Array = b._summon(ph, a)
	runner.check(summons.size() == 3, "three summons")
	runner.check(summons.all(func(s): return s.is_echo and is_equal_approx(s.echo_t, 10.0)), "they arrive as echoes for summon_echo_time")
	var real := BossPhaseData.new()
	real.summon_enemy_id = "archive_warden"
	real.summon_count = 1
	var bodies: Array = b._summon(real, a)
	runner.check(bodies.size() == 1 and not bodies[0].is_echo, "without summon_echo_time, summons are real")
	await _cleanup()
