extends RefCounted
## Hollow King behaviour locked before the Day 12 data-driven BossController: engagement, phase
## thresholds and signals, phase-3 speed, pattern choice by distance, defeat signal.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Boss")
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
	p.set_physics_process(false)
	p.set_process(false)
	p.combatant.stats.set_source("test", {"life": 100000.0})
	p.combatant.reset_full()
	return p


func _boss(pos: Vector3) -> Enemy:
	var b: Enemy = BossHollowKing.new()
	b.def = DB.enemy("hollow_king")
	b.area_level = 5
	_root.add_child(b)
	b.global_position = pos
	return b


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_engage_phases_and_defeat() -> void:
	var p := _arena()
	var engaged := []
	var phases := []
	var defeated := []
	var c1 := func(n, _c): engaged.append(n)
	var c2 := func(ph): phases.append(ph)
	var c3 := func(id): defeated.append(id)
	EventBus.boss_engaged.connect(c1)
	EventBus.boss_phase_changed.connect(c2)
	EventBus.boss_defeated.connect(c3)
	var b := _boss(Vector3(0, 0, 10))
	await _frames(3)
	runner.check(engaged.size() == 1 and b.get("engaged") == true, "boss engages a player within 15 m")
	runner.check(b.target == p, "boss targets the player")
	var c := b.combatant
	c.apply_damage(c.max_life() * 0.36, "physical", null)  # 64 %
	runner.check(phases == [2], "phase 2 below 66 %% (%s)" % str(phases))
	runner.expect_near(b.call("_speed_mult"), 1.0, 0.001)
	c.apply_damage(c.max_life() * 0.32, "physical", null)  # 32 %
	runner.check(phases == [2, 3], "phase 3 below 33 %% (%s)" % str(phases))
	runner.expect_near(b.call("_speed_mult"), 0.72, 0.001)
	c.heal(c.max_life())
	runner.check(b.get("phase") == 3, "phases never go back")
	c.apply_damage(c.max_life() * 2.0, "physical", null)
	runner.check(defeated == ["hollow_king"], "boss_defeated emitted with the id")
	EventBus.boss_engaged.disconnect(c1)
	EventBus.boss_phase_changed.disconnect(c2)
	EventBus.boss_defeated.disconnect(c3)
	await _cleanup()


func test_pattern_choice_by_distance() -> void:
	var p := _arena()
	var b := _boss(Vector3(0, 0, 12))
	await _frames(3)
	b.set_physics_process(false)
	var pat0: int = b.get("_pattern")
	b.call("_begin_attack")  # far (12 m > reach + 1.5): rifts, pattern counter unchanged
	runner.check(b.get("_pattern") == pat0, "far target → rifts without advancing the melee pattern")
	runner.check(b.state == "windup", "attack enters windup")
	b.global_position = Vector3(0, 0, 3)
	b.call("_begin_attack")
	runner.check(b.get("_pattern") == pat0 + 1, "near target → melee pattern advances")
	await _cleanup()


func test_engage_range_respected() -> void:
	var p := _arena()
	var b := _boss(Vector3(0, 0, 20))
	await _frames(3)
	runner.check(b.get("engaged") == false, "boss ignores a player 20 m away")
	runner.check(b.velocity.length() < 0.01, "unengaged boss stands still")
	await _cleanup()
