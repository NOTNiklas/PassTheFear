extends RefCounted
## Regression tests for the player controller (movement, dodge, i-frames, input buffer).
## A real Player is spawned on a flat floor under the test runner; input is injected.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _press(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _spawn(class_id: String = "warrior") -> Player:
	GameState.new_character(class_id, "Ctl")
	_root = Node3D.new()
	runner.add_child(_root)
	var floor := StaticBody3D.new()
	floor.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	_root.add_child(floor)
	var p := Player.new()
	_root.add_child(p)
	p.global_position = Vector3(0, 0.02, 0)
	await _frames(4)
	return p


func _despawn() -> void:
	for a in ["move_right", "move_left", "move_forward", "move_back", "attack", "dodge"]:
		Input.action_release(a)
	_root.queue_free()
	await _frames(2)


func test_movement_speed_and_direction() -> void:
	var p := await _spawn()
	var start := p.global_position
	_press("move_right", true)
	await _frames(30)
	_press("move_right", false)
	var moved := p.global_position - start
	moved.y = 0.0
	var expected := p.move_speed * 0.5
	runner.check(moved.length() > expected * 0.8 and moved.length() < expected * 1.1,
		"moved %.2f m in 0.5 s, expected ~%.2f" % [moved.length(), expected])
	var right := Vector3(1, 0, -1).normalized()
	runner.check(moved.normalized().dot(right) > 0.95, "moves along camera-right")
	await _frames(3)
	runner.check(Vector2(p.velocity.x, p.velocity.z).length() < 0.01, "stops when released")
	await _despawn()


func test_dodge_distance_iframes_cooldown() -> void:
	var p := await _spawn()
	var start := p.global_position
	var first_inv := -1
	var last_inv := -1
	var roll_start := -1
	_press("dodge", true)
	_press("dodge", false)
	for i in 40:
		await _frames(1)
		if roll_start < 0 and p.global_position.distance_to(start) > 0.02:
			roll_start = i - 1  # first frame of the roll is the frame before movement shows
		if p.combatant.invulnerable:
			if first_inv < 0:
				first_inv = i
			last_inv = i
		if roll_start >= 0 and i == roll_start + 5:
			var before := p.global_position
			_press("dodge", true)  # still on cooldown: must not restart the roll
			_press("dodge", false)
			runner.check(p.global_position.distance_to(before) < 0.5, "second press ignored")
	var dist := Vector2(p.global_position.x - start.x, p.global_position.z - start.z).length()
	runner.check(dist > 4.4 and dist < 5.8, "dodge distance %.2f ~5.2" % dist)
	runner.check(first_inv >= 0 and first_inv - roll_start <= 3, "i-frames start early (frame %d of roll)" % (first_inv - roll_start))
	runner.check(last_inv - roll_start >= 18 and last_inv - roll_start <= 25, "i-frames end ~0.38 s (frame %d of roll)" % (last_inv - roll_start))
	runner.check(not p.combatant.invulnerable, "vulnerable after the roll")
	await _despawn()


func test_input_buffer_queues_next_skill() -> void:
	var p := await _spawn()
	var uses: Array = []
	p.runner.skill_used.connect(func(slot: int, _s, _t): uses.append(slot))
	_press("attack", true)
	_press("attack", false)
	await _frames(4)
	runner.check(uses.size() == 1, "first attack used")
	runner.check(p.action_time_left() > 0.2, "swing in progress")
	while p.action_time_left() > 0.2:  # press shortly before the swing ends -> buffered
		await _frames(1)
	_press("attack", true)
	_press("attack", false)
	await _frames(70)
	runner.check(uses.size() == 2, "buffered attack fired after the swing (%d uses)" % uses.size())
	await _despawn()


func test_hold_to_repeat() -> void:
	var p := await _spawn()
	var uses: Array = []
	p.runner.skill_used.connect(func(slot: int, _s, _t): uses.append(slot))
	_press("attack", true)
	await _frames(150)
	_press("attack", false)
	runner.check(uses.size() >= 3, "holding attack repeats (%d uses in 2.5 s)" % uses.size())
	await _frames(90)
	var n := uses.size()
	await _frames(60)
	runner.check(uses.size() == n, "stops after release")
	await _despawn()


func test_gamepad_auto_target_and_cursor_mode() -> void:
	var p := await _spawn()
	var dummy := Node3D.new()
	dummy.add_to_group("enemy")
	_root.add_child(dummy)
	dummy.global_position = p.global_position + p.facing() * 6.0 + Vector3(1.0, 0, 0)
	p.input.device = PlayerInput.Device.GAMEPAD
	var aim: Vector3 = p.call("_aim_point")
	runner.check(aim.distance_to(dummy.global_position) < 0.01, "gamepad aim locks onto the enemy in front")
	dummy.global_position = p.global_position - p.facing() * 6.0
	aim = p.call("_aim_point")
	runner.check(aim.distance_to(dummy.global_position) > 1.0, "enemy behind is not auto-targeted")
	dummy.queue_free()
	await _despawn()


func test_camera_distance_is_clamped() -> void:
	var rig := IsoCameraRig.new()
	rig.set_distance(1.0)
	runner.check(rig.distance == rig.min_distance, "clamped to min")
	rig.set_distance(100.0)
	runner.check(rig.distance == rig.max_distance, "clamped to max")
	rig.set_distance(15.0)
	runner.check(rig.distance == 15.0, "accepted")
	rig.free()
