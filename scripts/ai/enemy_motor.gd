class_name EnemyMotor
extends RefCounted
## Movement of an Enemy (split from enemy.gd, Day 11): navigation direction, crowd separation and
## knockback. Separation runs every SEPARATION_INTERVAL physics frames, staggered per enemy
## (AI budget, R-03), with a proportionally larger push.

const KNOCK_MIN := 1.5
const KNOCK_MAX := 6.0
const KNOCK_DECAY := 40.0
const SEPARATION_INTERVAL := 3
const SEPARATION_PUSH := 0.3  # fraction of the overlap removed per evaluated frame (old per-frame value)

var enemy: Enemy
var knock := Vector3.ZERO
var _repath := 0.0
var _phase := 0


func _init(e: Enemy) -> void:
	enemy = e
	_phase = e.get_instance_id() % SEPARATION_INTERVAL


## Direction toward `goal` along the navigation mesh (direct line without a nav map).
func nav_dir(goal: Vector3) -> Vector3:
	_repath -= enemy.get_physics_process_delta_time()
	if _repath <= 0.0:
		_repath = 0.25
		enemy.agent.target_position = goal
	var nxt := enemy.agent.get_next_path_position()
	var d := nxt - enemy.global_position
	d.y = 0.0
	if d.length() < 0.05 or NavigationServer3D.map_get_iteration_id(enemy.agent.get_navigation_map()) == 0:
		d = goal - enemy.global_position
		d.y = 0.0
	return d.normalized()


## Light crowd separation so packs don't stack on one point.
func separate() -> void:
	if enemy.state == "dead" or (Engine.get_physics_frames() + _phase) % SEPARATION_INTERVAL != 0:
		return
	if _rest_frames > REST_SLEEP_FRAMES:
		return  # sleeping idle body: moving neighbours separate themselves from it
	var push := Vector3.ZERO
	var pos := enemy.global_position
	for e in enemy.get_tree().get_nodes_in_group("enemy" if not enemy.is_minion else "player_team"):
		if e == enemy or not (e is Node3D):
			continue
		var d: Vector3 = pos - (e as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		var min_d := enemy.body_radius + Enemy.body_r(e)
		if l > 0.01 and l < min_d:
			push += d / l * (min_d - l)
	if push.length() > 0.0:
		enemy.global_position += push * minf(0.9, SEPARATION_PUSH * SEPARATION_INTERVAL)


## Pushes the enemy away from `origin`; strength grows with the share of life lost.
func apply_knockback(origin: Vector3, dealt: float, crit: bool) -> void:
	var away := enemy.global_position - origin
	away.y = 0.0
	if away.length() < 0.01:
		return
	var k := clampf(dealt / maxf(1.0, enemy.combatant.max_life()) * 20.0, KNOCK_MIN, KNOCK_MAX)
	if crit:
		k = minf(KNOCK_MAX, k * 1.5)
	knock = away.normalized() * k


## Physics frames an idle enemy has been at rest (no input, no knockback, on the floor).
var _rest_frames := 0
## Bodies resting this long skip move_and_slide until something moves them (AI budget).
const REST_SLEEP_FRAMES := 10


## Applies the desired direction (or braking), knockback, and moves the body.
func move(desired: Vector3, speed: float, delta: float) -> void:
	var e := enemy
	var resting := e.state == "idle" and desired.length() <= 0.01 and knock.length() < 0.01 and e.is_on_floor() \
		and absf(e.velocity.x) < 0.01 and absf(e.velocity.z) < 0.01
	_rest_frames = _rest_frames + 1 if resting else 0
	if _rest_frames > REST_SLEEP_FRAMES:
		return
	if desired.length() > 0.01 and e.state in ["chase", "idle"]:
		desired = desired.normalized()
		e.velocity.x = desired.x * speed
		e.velocity.z = desired.z * speed
		e.visual.face(desired)
		var hold := e.brain.hold_anim() if e.brain != null else ""
		e.visual.play(hold if hold != "" else "Run", 1.0 if hold != "" else speed / 4.0)
	else:
		e.velocity.x = move_toward(e.velocity.x, 0.0, 30.0 * delta)
		e.velocity.z = move_toward(e.velocity.z, 0.0, 30.0 * delta)
		if e.state in ["chase", "idle"]:
			var hold_idle := e.brain.hold_anim() if e.brain != null else ""
			e.visual.play(hold_idle if hold_idle != "" else "Idle")
	e.velocity.x += knock.x
	e.velocity.z += knock.z
	e.move_and_slide()
	e.velocity.x -= knock.x
	e.velocity.z -= knock.z
	knock = knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)
