extends RefCounted
## Unit tests for PlayerMotor, PlayerInput helpers and AnimStateMachine (no scene needed).

var runner


func test_motor_dodge_distance_and_iframes() -> void:
	var m := PlayerMotor.new()
	runner.check(m.start_dodge(Vector3(1, 0, 0)), "dodge starts")
	runner.check(not m.start_dodge(Vector3(1, 0, 0)), "no second dodge while rolling")
	var pos := Vector3.ZERO
	var dt := 1.0 / 60.0
	var inv_frames := 0
	for i in 40:
		var v := m.step(dt, pos, Vector3.ZERO)
		pos += v * dt
		if m.is_invulnerable():
			inv_frames += 1
	runner.check(m.is_free(), "roll ended")
	runner.check(absf(pos.x - PlayerMotor.DODGE_DIST) < 0.25, "distance %.2f ~ %.2f" % [pos.x, PlayerMotor.DODGE_DIST])
	var expected := int((PlayerMotor.IFRAME_END - PlayerMotor.IFRAME_START) / dt)
	runner.check(absi(inv_frames - expected) <= 2, "i-frame count %d ~ %d" % [inv_frames, expected])
	runner.check(not m.can_dodge(), "cooldown still running after the roll")
	for i in 30:
		m.step(dt, pos, Vector3.ZERO)
	runner.check(m.can_dodge(), "cooldown over")


func test_motor_dash_is_exact_and_invulnerable() -> void:
	var m := PlayerMotor.new()
	var pos := Vector3(2, 0, 2)
	m.start_dash(pos, Vector3(8, 0, -4), 0.2)
	runner.check(m.is_invulnerable(), "dash grants invulnerability")
	runner.check(not m.start_dodge(Vector3.FORWARD), "cannot dodge out of a dash")
	var dt := 1.0 / 60.0
	for i in 20:
		pos += m.step(dt, pos, Vector3.ZERO) * dt
	runner.check(pos.distance_to(Vector3(8, 0, -4)) < 0.01, "dash lands on target")
	runner.check(m.is_free() and not m.is_invulnerable(), "dash ends cleanly")


func test_motor_free_velocity_passthrough() -> void:
	var m := PlayerMotor.new()
	var v := m.step(0.016, Vector3.ZERO, Vector3(3, 5, 4))
	runner.check(v == Vector3(3, 0, 4), "free movement passes velocity through (no vertical)")


func test_auto_target_prefers_near_and_centred() -> void:
	var o := Vector3.ZERO
	var pts := [Vector3(0, 0, 10), Vector3(3, 0, 4), Vector3(-2, 0, -5), Vector3(0, 0, 30)]
	runner.check(PlayerInput.pick_target(o, Vector3(0, 0, 1), pts) == 1, "nearest in cone wins")
	runner.check(PlayerInput.pick_target(o, Vector3(0, 0, -1), pts) == 2, "behind target chosen when aiming back")
	runner.check(PlayerInput.pick_target(o, Vector3(1, 0, 0), [Vector3(-5, 0, 0)]) == -1, "outside cone ignored")
	runner.check(PlayerInput.pick_target(o, Vector3(0, 0, 1), [Vector3(0, 0, 30)]) == -1, "out of range ignored")
	runner.check(PlayerInput.snap_to_cursor(Vector3(1, 0, 1), [Vector3(5, 0, 5), Vector3(1.5, 0, 1)]) == 1, "cursor snap")
	runner.check(PlayerInput.snap_to_cursor(Vector3(1, 0, 1), [Vector3(5, 0, 5)]) == -1, "no snap when far")


func test_to_world_uses_camera_basis() -> void:
	var w := PlayerInput.to_world(Vector2(0, 1), [Vector3(0, 0, -1), Vector3(1, 0, 0)])
	runner.check(w.is_equal_approx(Vector3(0, 0, -1)), "forward maps to camera forward")
	var d := PlayerInput.to_world(Vector2(1, 0), [])
	runner.check(d.is_equal_approx(Vector3(1, 0, -1).normalized()), "default isometric right")
	runner.check(PlayerInput.to_world(Vector2.ZERO, []) == Vector3.ZERO, "zero stays zero")


func test_device_tracking() -> void:
	var i := PlayerInput.new()
	var jb := InputEventJoypadButton.new()
	jb.pressed = true
	i.note_event(jb)
	runner.check(i.device == PlayerInput.Device.GAMEPAD, "button -> gamepad")
	var small := InputEventJoypadMotion.new()
	small.axis_value = 0.1
	i.device = PlayerInput.Device.KEYBOARD_MOUSE
	i.note_event(small)
	runner.check(i.device == PlayerInput.Device.KEYBOARD_MOUSE, "stick noise ignored")
	i.note_event(InputEventMouseButton.new())
	runner.check(i.device == PlayerInput.Device.KEYBOARD_MOUSE, "mouse -> keyboard/mouse")


func test_anim_state_priorities() -> void:
	var a := AnimStateMachine.new()
	runner.check(a.request(AnimStateMachine.State.ACTION, "Attack", 0.5), "action enters")
	runner.check(not a.request(AnimStateMachine.State.HIT, "Hit", 0.3), "hit cannot interrupt action")
	runner.check(not a.locomotion(true) and a.clip == "Attack", "locomotion blocked while locked")
	runner.check(a.request(AnimStateMachine.State.DODGE, "Dodge", 0.5), "dodge overrides action")
	a.tick(0.6)
	runner.check(a.locomotion(true) and a.clip == "Run", "run after lock expires")
	runner.check(a.request(AnimStateMachine.State.HIT, "Hit", 0.3), "hit while running")
	runner.check(a.request(AnimStateMachine.State.DEAD, "Death", 1.0), "death always enters")
	a.tick(100.0)
	runner.check(a.is_locked() and not a.request(AnimStateMachine.State.ACTION, "Attack", 0.5), "dead stays dead")
	a.reset()
	runner.check(not a.is_locked() and a.clip == "Idle", "reset")
