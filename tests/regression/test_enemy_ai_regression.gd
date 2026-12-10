extends RefCounted
## Enemy AI behaviour locked before the Day 11 component split (R-10): aggro + chase, telegraphed
## melee hit, ranged kiting, stagger recovery, crowd separation.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "AI")
	_root = Node3D.new()
	runner.add_child(_root)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	_root.add_child(floor)
	var p := Player.new()
	_root.add_child(p)
	p.global_position = Vector3.ZERO
	p.set_physics_process(false)
	p.set_process(false)
	# deterministic: enemy attacks cannot be evaded or blocked in these tests
	p.combatant.stats.set_source("test", {"evasion": -100000.0, "block": -1000.0})
	return p


func _enemy(id: String, pos: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 1)
	_root.add_child(e)
	e.global_position = pos
	return e


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_melee_aggro_chase_and_telegraphed_hit() -> void:
	var p := _arena()
	var e := _enemy("skeleton", Vector3(0, 0, 8))
	await _frames(2)
	var d0 := _flat(e.global_position, p.global_position)
	var life0 := p.combatant.life
	var saw_windup := false
	for i in 150:
		await _frames(1)
		if e.state == "windup":
			saw_windup = true
		if p.combatant.life < life0:
			break
	runner.check(e.target == p, "skeleton aggroed the player")
	runner.check(_flat(e.global_position, p.global_position) < d0 - 3.0, "skeleton closed the distance")
	runner.check(saw_windup, "attack had a windup (telegraph) state")
	runner.check(p.combatant.life < life0, "telegraphed attack hit the standing player")
	await _cleanup()


func test_ranged_kites_when_too_close() -> void:
	var p := _arena()
	var e := _enemy("skeleton_archer", Vector3(0, 0, 3))  # < 0.45 × 11 m
	e._cooldown = 99.0  # no shooting: observe movement only
	await _frames(2)
	e._aggro(p)
	var d0 := _flat(e.global_position, p.global_position)
	await _frames(30)
	runner.check(_flat(e.global_position, p.global_position) > d0 + 0.5, "archer backs away from a close target")
	await _cleanup()


func test_ranged_shoots_projectile_from_range() -> void:
	var p := _arena()
	var e := _enemy("skeleton_archer", Vector3(0, 0, 8))
	await _frames(2)
	var life0 := p.combatant.life
	for i in 240:
		await _frames(1)
		if p.combatant.life < life0:
			break
	runner.check(p.combatant.life < life0, "archer hit the player from range")
	runner.check(_flat(e.global_position, p.global_position) > 4.0, "archer stayed at range")
	await _cleanup()


func test_stagger_then_resume_chase() -> void:
	var p := _arena()
	var e := _enemy("skeleton", Vector3(0, 0, 6))
	await _frames(2)
	e._aggro(p)
	e.combatant.apply_status("stun", -1.0, 0.3)
	await _frames(1)
	runner.check(e.state == "stagger", "stun staggers")
	await _frames(40)
	runner.check(e.state in ["chase", "windup", "recover"], "back to fighting after the stun (%s)" % e.state)
	await _cleanup()


func test_pack_separates() -> void:
	var p := _arena()
	var pack: Array = []
	for i in 5:
		pack.append(_enemy("skeleton", Vector3(0.05 * i, 0, 10)))
	await _frames(60)
	var min_d := 99.0
	for i in pack.size():
		for j in range(i + 1, pack.size()):
			min_d = minf(min_d, _flat(pack[i].global_position, pack[j].global_position))
	runner.check(min_d > 0.3, "stacked pack spread out (closest pair %.2f m)" % min_d)
	await _cleanup()
