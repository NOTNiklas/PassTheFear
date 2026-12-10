class_name PlayerInput
extends RefCounted
## Turns raw input into intents: movement vector, aim point and the active device.
## Keyboard/mouse aims at the cursor; a gamepad aims with the right stick and falls back to
## auto-targeting the nearest enemy in front of the player.

enum Device { KEYBOARD_MOUSE, GAMEPAD }

const STICK_DEADZONE := 0.3
const AUTO_TARGET_RANGE := 14.0
const AUTO_TARGET_CONE_DEG := 70.0
const CURSOR_SNAP_RADIUS := 1.2

var device: int = Device.KEYBOARD_MOUSE


## Call from _input/_unhandled_input to track which device the player is using.
func note_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		device = Device.GAMEPAD
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > STICK_DEADZONE:
		device = Device.GAMEPAD
	elif event is InputEventMouseButton or event is InputEventKey:
		device = Device.KEYBOARD_MOUSE
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0:
		device = Device.KEYBOARD_MOUSE


func move_vector() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	return v if v.length() >= 0.1 else Vector2.ZERO


func aim_stick() -> Vector2:
	var v := Input.get_vector("aim_left", "aim_right", "aim_back", "aim_forward")
	return v if v.length() >= STICK_DEADZONE else Vector2.ZERO


## Converts a stick/WASD vector to a world direction using the camera's ground basis
## ([forward, right]); without a camera the default isometric basis is used.
static func to_world(v: Vector2, basis: Array) -> Vector3:
	if v == Vector2.ZERO:
		return Vector3.ZERO
	var fwd := Vector3(-1, 0, -1).normalized()
	var right := Vector3(1, 0, -1).normalized()
	if basis.size() == 2:
		fwd = basis[0]
		right = basis[1]
	return fwd * v.y + right * v.x


## Index of the best target in `points` for a player at `origin` looking along `dir`:
## nearest point inside the cone and range, ties broken by angle. -1 if none.
static func pick_target(origin: Vector3, dir: Vector3, points: Array, max_dist: float = AUTO_TARGET_RANGE,
		cone_deg: float = AUTO_TARGET_CONE_DEG) -> int:
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.0001:
		return -1
	flat_dir = flat_dir.normalized()
	var cos_limit := cos(deg_to_rad(cone_deg))
	var best := -1
	var best_score := INF
	for i in points.size():
		var p: Vector3 = points[i]
		var to := Vector3(p.x - origin.x, 0.0, p.z - origin.z)
		var d := to.length()
		if d > max_dist or d < 0.001:
			continue
		var c := flat_dir.dot(to / d)
		if c < cos_limit:
			continue
		var score := d * (2.0 - c)  # prefer near and centred
		if score < best_score:
			best_score = score
			best = i
	return best


## Index of the point within `radius` of `cursor` (ground distance), nearest first. -1 if none.
static func snap_to_cursor(cursor: Vector3, points: Array, radius: float = CURSOR_SNAP_RADIUS) -> int:
	var best := -1
	var bd := radius
	for i in points.size():
		var p: Vector3 = points[i]
		var d := Vector2(p.x - cursor.x, p.z - cursor.z).length()
		if d < bd:
			bd = d
			best = i
	return best
