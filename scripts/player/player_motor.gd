class_name PlayerMotor
extends RefCounted
## Movement modes of the player: free movement, dodge roll and scripted dash.
## Pure logic (no nodes) so it can be unit-tested; Player applies the returned velocity.
## Cancel rules: a dodge can start from FREE only (it cancels a skill's recovery, see Player);
## a dash cannot be cancelled; a dodge cannot be cancelled.

enum Mode { FREE, DODGE, DASH }

const DODGE_TIME := 0.5
const DODGE_DIST := 5.2
const DODGE_COOLDOWN := 0.85
const IFRAME_START := 0.04
const IFRAME_END := 0.38
const MIN_DASH_TIME := 0.08

var mode: int = Mode.FREE
var dodge_cooldown := 0.0
var _t := 0.0
var _dir := Vector3.ZERO
var _dash_from := Vector3.ZERO
var _dash_to := Vector3.ZERO
var _dash_time := 0.2


func is_free() -> bool:
	return mode == Mode.FREE


func can_dodge() -> bool:
	return mode == Mode.FREE and dodge_cooldown <= 0.0


## Starts a roll along `dir` (horizontal). Returns false if not allowed right now.
func start_dodge(dir: Vector3) -> bool:
	if not can_dodge():
		return false
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return false
	_dir = dir.normalized()
	_t = 0.0
	mode = Mode.DODGE
	dodge_cooldown = DODGE_COOLDOWN
	return true


func start_dash(from: Vector3, to: Vector3, duration: float) -> void:
	_dash_from = from
	_dash_to = to
	_dash_time = maxf(MIN_DASH_TIME, duration)
	_t = 0.0
	mode = Mode.DASH


func dodge_direction() -> Vector3:
	return _dir


func is_invulnerable() -> bool:
	match mode:
		Mode.DASH:
			return true
		Mode.DODGE:
			return _t >= IFRAME_START and _t <= IFRAME_END
	return false


## Advances timers by `delta` and returns the horizontal velocity for this physics step.
## `free_velocity` is used when no special mode is active.
func step(delta: float, position: Vector3, free_velocity: Vector3) -> Vector3:
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	match mode:
		Mode.DASH:
			_t += delta
			var k := clampf(_t / _dash_time, 0.0, 1.0)
			var p := _dash_from.lerp(_dash_to, k)
			if k >= 1.0:
				mode = Mode.FREE
			return Vector3((p.x - position.x) / delta, 0.0, (p.z - position.z) / delta)
		Mode.DODGE:
			_t += delta
			var k2 := _t / DODGE_TIME
			var spd := DODGE_DIST / DODGE_TIME * (1.6 - 1.2 * k2)
			if _t >= DODGE_TIME:
				mode = Mode.FREE
			return Vector3(_dir.x * spd, 0.0, _dir.z * spd)
	return Vector3(free_velocity.x, 0.0, free_velocity.z)
