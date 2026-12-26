extends RefCounted
## FP-14a: the Heart Beneath the World's mechanics (REGION_HEART_BENEATH.md §3).
## - Hazard kind "heart_vein" beats on its period after a swell (the telegraph): the player on it takes fire
##   damage and is thrown off (out from the vein, or towards `return_point`); between beats the player and
##   ordinary enemies on it mend, bosses do not; a vein clamp (`off_flag`) stills it; LayoutHazard passes its beat;
## - Hazard kind "inversion" folds on its period after a telegraph: the player inside comes out at the mirror point
##   through the centre (a wall stops them short), projectiles inside are mirrored and fly back; enemies are never
##   moved; `off_flag` sets it right; LayoutHazard passes its beat;
## - the boss: pool kinds "heart_vein" and "inversion", edge kind "heart_vein" (the Heartwall, in turns, inward).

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
	GameState.new_character("warden", "Heart")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	GameState.set_flag("vein_clamp", false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 32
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


func _wall(a: StubArea, at: Vector3, size: Vector3) -> void:
	var w := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	w.add_child(cs)
	a.add_child(w)
	w.position = at


func _player(a: StubArea, at: Vector3) -> Player:
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = a.to_global(at)
	p.combatant.stats.set_source("test", {"life": 5000.0})  # a level-1 body would not live through a level-32 beat
	p.combatant.reset_full()
	return p


func _enemy(a: StubArea, id: String, at: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 32)
	a.actors.add_child(e)
	e.global_position = a.to_global(at)
	e.set_physics_process(false)
	return e


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func test_heart_vein_beats_throws_and_mends() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(6, 6), true, "vein_clamp", 0.0, "heart_vein")
	h.set_physics_process(false)
	h.period = 3.0
	h._beat_t = 3.0
	runner.check(h.kind == "heart_vein" and h.active and h.get_node_or_null("Veins") != null, "a heart vein with its veins")
	var p := _player(a, Vector3(1.0, 0.05, 0.5))
	var e := _enemy(a, "marrow_crawler", Vector3(-1.0, 0.05, 0))
	var boss := _enemy(a, "rib_warden", Vector3(0, 0.05, -1.5))
	boss.combatant.is_boss = true
	await _frames(1)
	# between beats it mends: the player and an ordinary enemy, not a boss
	p.combatant.apply_damage(p.combatant.max_life() * 0.5, "physical", null)
	e.combatant.apply_damage(e.combatant.max_life() * 0.5, "physical", null)
	boss.combatant.apply_damage(boss.combatant.max_life() * 0.5, "physical", null)
	var pl := p.combatant.life
	var el := e.combatant.life
	var bl := boss.combatant.life
	runner.check(h.mend_all() == 2, "two bodies mend")
	runner.check(p.combatant.life > pl and e.combatant.life > el and is_equal_approx(boss.combatant.life, bl),
		"the player and the crawler heal, the boss does not (%.1f → %.1f)" % [pl, p.combatant.life])
	runner.check(absf(p.combatant.life - pl - p.combatant.max_life() * Hazard.VEIN_MEND) < 1.0,
		"%.0f%% of life a tick" % (Hazard.VEIN_MEND * 100.0))
	# the beat: telegraphed, then a hit and a throw
	var t := 0.0
	var warned_at := -1.0
	var e0 := e.global_position
	var life0 := p.combatant.life
	var mended0 := h.mended
	var d0 := _flat(a.to_local(p.global_position)).length()
	while h.beats == 0 and t < 10.0:
		h.vein_step(0.1)
		t += 0.1
		if warned_at < 0.0 and h.vein_warning():
			warned_at = t
			life0 = p.combatant.life  # the swell: no more mending until the beat
	runner.check(warned_at > 0.0 and absf(t - warned_at - Hazard.VEIN_WARN) < 0.15,
		"it swells %.1f s before it beats (%.1f)" % [Hazard.VEIN_WARN, t - warned_at])
	runner.check(h.mended > mended0, "and mended while it rested")
	runner.check(h.beat_hits == 1 and p.combatant.life < life0, "the beat burns the player (%.1f → %.1f)" % [life0, p.combatant.life])
	var d1 := _flat(a.to_local(p.global_position)).length()
	runner.check(d1 > d0 + Hazard.VEIN_THROW * 0.8, "and throws them off the vein (%.2f → %.2f m)" % [d0, d1])
	runner.check(_flat(a.to_local(p.global_position)).normalized().dot(Vector3(1.0, 0, 0.5).normalized()) > 0.98,
		"straight out from the centre")
	runner.check(e.global_position.distance_to(e0) < 0.01, "an enemy is never thrown")
	# off the vein: no hit
	runner.check(not h.beat(), "a beat misses a player off the vein")
	# a wall stops the throw
	_wall(a, Vector3(2.2, 1, 0), Vector3(0.4, 2, 6))
	await _frames(1)
	p.global_position = a.to_global(Vector3(1.0, 0.05, 0))
	var hit := h.beat()
	var wx := a.to_local(p.global_position).x
	runner.check(hit and wx > 1.2 and wx < 2.0, "a wall stops the throw (x %.2f, hit %s)" % [wx, hit])
	# the clamp stills it
	GameState.set_flag("vein_clamp", true)
	runner.check(not h.active and not h.get_node("Veins").visible, "a vein clamp stills the vein")
	var beats := h.beats
	h._physics_process(5.0)
	runner.check(h.beats == beats, "a still vein no longer beats")
	await _cleanup()


func test_heart_vein_return_point_and_layout() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3(10, 0, 0), Vector2(4, 4), true, "", 0.0, "heart_vein")
	h.set_physics_process(false)
	h.return_point = a.to_global(Vector3(0, 0, 0))
	var p := _player(a, Vector3(11, 0.05, 0.5))
	await _frames(1)
	runner.check(h.beat(), "the player on the vein is hit")
	var l := a.to_local(p.global_position)
	runner.check(l.x < 11.0 - Hazard.VEIN_THROW * 0.8 and absf(l.z - 0.5) < 0.05,
		"thrown towards the return point (%s)" % str(l))
	var lh := LayoutHazard.new()
	lh.kind = "heart_vein"
	lh.size = Vector2(5, 5)
	lh.period = 2.5
	lh.phase = 1.0
	a.add_child(lh)
	var v := lh.apply(a)
	runner.check(v.kind == "heart_vein" and is_equal_approx(v.period, 2.5) and is_equal_approx(v._beat_t, 1.5),
		"a layout heart vein with its beat and offset")
	lh.queue_free()
	await _cleanup()


func test_inversion_folds_the_player_through_its_centre() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3(0, 0, 0), Vector2(10, 10), true, "vein_clamp", 0.0, "inversion")
	h.set_physics_process(false)
	h.period = 4.0
	h._fold_t = 4.0
	runner.check(h.kind == "inversion" and h.get_node_or_null("Mirror") != null, "an inversion with its rim and slivers")
	var p := _player(a, Vector3(3.0, 0.05, 1.0))
	var e := _enemy(a, "inverted_cantor", Vector3(-2.0, 0.05, -1.0))
	await _frames(1)
	var e0 := e.global_position
	var t := 0.0
	var warned_at := -1.0
	while h.folds == 0 and t < 10.0:
		h.fold_step(0.1)
		t += 0.1
		if warned_at < 0.0 and h.fold_warning():
			warned_at = t
	runner.check(warned_at > 0.0 and absf(t - warned_at - Hazard.FOLD_WARN) < 0.15,
		"telegraphed %.1f s before it folds (%.1f)" % [Hazard.FOLD_WARN, t - warned_at])
	var l := a.to_local(p.global_position)
	runner.check(h.player_folds == 1 and absf(l.x + 3.0) < 0.05 and absf(l.z + 1.0) < 0.05,
		"the player comes out at the mirror point (%s)" % str(l))
	runner.check(e.global_position.distance_to(e0) < 0.01, "an enemy is never folded")
	# again: back where they were
	runner.check(h.fold() and a.to_local(p.global_position).distance_to(Vector3(3.0, 0.05, 1.0)) < 0.05, "a second fold turns them back")
	# a wall stops the fold short
	_wall(a, Vector3(-2.5, 1, 0), Vector3(0.4, 2, 6))
	await _frames(1)
	p.global_position = a.to_global(Vector3(4.0, 0.05, 0))
	h.fold()
	var x := a.to_local(p.global_position).x
	runner.check(x > -2.5 + 0.1 and x < 0.0, "a wall on the way stops the fold short (x %.2f)" % x)
	# outside: nothing
	p.global_position = a.to_global(Vector3(20, 0.05, 0))
	runner.check(not h.fold() and a.to_local(p.global_position).x > 19.9, "outside it, nothing turns")
	# set right
	GameState.set_flag("vein_clamp", true)
	runner.check(not h.active, "a clamp sets reality right")
	var folds := h.folds
	h._physics_process(5.0)
	runner.check(h.folds == folds, "and it no longer folds")
	await _cleanup()


func test_inversion_turns_projectiles_back_and_layout() -> void:
	await _begin()
	var a := _stub()
	var h := a.hazard(Vector3.ZERO, Vector2(8, 8), true, "", 0.0, "inversion")
	h.set_physics_process(false)
	await _frames(1)
	var inside := Projectile.spawn(a, a.to_global(Vector3(-2, 1.2, 1)), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	var away := Projectile.spawn(a, a.to_global(Vector3(-2, 1.2, 20)), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	inside.set_physics_process(false)
	away.set_physics_process(false)
	await _frames(1)
	runner.check(inside.is_in_group("projectile"), "projectiles are in the projectile group")
	h.fold()
	var li := a.to_local(inside.global_position)
	runner.check(absf(li.x - 2.0) < 0.05 and absf(li.z + 1.0) < 0.05 and inside.direction.is_equal_approx(Vector3.LEFT),
		"a bolt inside is mirrored and flies back (%s, %s)" % [str(li), str(inside.direction)])
	runner.check(away.direction.is_equal_approx(Vector3.RIGHT) and absf(a.to_local(away.global_position).z - 20.0) < 0.01,
		"a bolt outside flies on")
	inside.queue_free()
	away.queue_free()
	var lh := LayoutHazard.new()
	lh.kind = "inversion"
	lh.circle = false
	lh.size = Vector2(6, 4)
	lh.period = 5.0
	lh.phase = 2.0
	a.add_child(lh)
	var v := lh.apply(a)
	runner.check(v.kind == "inversion" and not v.circle and is_equal_approx(v.period, 5.0) and is_equal_approx(v._fold_t, 3.0),
		"a layout inversion with its beat and offset")
	lh.queue_free()
	await _cleanup()


func test_boss_heartwall_and_heart_pools() -> void:
	await _begin()
	var a := _stub()
	var ph := BossPhaseData.new()
	ph.edge_radius = 12.0
	ph.edge_kind = "heart_vein"
	ph.pool_kind = "heart_vein"
	ph.pool_radius = 2.4
	ph.pool_time = 8.0
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 35
	a.actors.add_child(b)
	b.set_physics_process(false)
	b.arena_center = a.to_global(Vector3.ZERO)
	b.build_edge(a, ph)
	var ring: Array = b._edge_decals.filter(func(d): return d is Hazard and (d as Hazard).kind == "heart_vein")
	runner.check(ring.size() == 18, "18 veins ring the arena (%d)" % ring.size())
	var beats := {}
	for d in ring:
		var hz := d as Hazard
		beats[snappedf(hz._beat_t, 0.01)] = true
		runner.check(hz.return_point == b.arena_center and is_equal_approx(hz.period, Boss.HEARTWALL_PERIOD),
			"each throws inward on the Heartwall's beat")
	runner.check(beats.size() == Boss.EDGE_TURNS, "the wall beats in %d turns (%d)" % [Boss.EDGE_TURNS, beats.size()])
	var piece := ring[0] as Hazard
	var p := _player(a, Vector3.ZERO)
	p.global_position = piece.global_position + Vector3(0, 0.05, 0)
	await _frames(1)
	var r0 := _flat(p.global_position - b.arena_center).length()
	piece.beat()
	var r := _flat(p.global_position - b.arena_center).length()
	runner.check(r < r0 - Hazard.VEIN_THROW * 0.8, "a beat at the edge throws the player inward (r %.1f → %.1f)" % [r0, r])
	b._clear_edge()
	var vein := b.spawn_pool(a, a.to_global(Vector3(3, 0, 3)), ph)
	runner.check(vein != null and vein.kind == "heart_vein" and is_equal_approx(vein.period, Boss.VEIN_PERIOD)
		and is_equal_approx(vein._beat_t, Hazard.VEIN_WARN) and is_equal_approx(vein.lifetime, 8.0),
		"a heart-vein pool swells at once and lasts pool_time")
	vein.vein_step(0.05)
	runner.check(vein.vein_warning(), "and telegraphs its beat")
	ph.pool_kind = "inversion"
	var fold := b.spawn_pool(a, a.to_global(Vector3(-3, 0, 3)), ph)
	runner.check(fold != null and fold.kind == "inversion" and is_equal_approx(fold.period, Boss.FOLD_PERIOD)
		and is_equal_approx(fold._fold_t, Hazard.FOLD_WARN), "an inversion pool gathers to fold at once")
	fold.fold_step(0.05)
	runner.check(fold.fold_warning(), "and telegraphs its fold")
	await _cleanup()
