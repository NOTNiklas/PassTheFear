class_name KnightBrain
extends EnemyBrain
## Heavy knight archetype (VS-01f, Ashbound Knight). Closes in like a melee monster, plus two
## actions with their own cooldowns:
##   guard  – when the target is within GUARD_RANGE, raises the shield for GUARD_TIME: +GUARD_BLOCK
##            block chance (stat source "guard"), slow advance, "Block" clip. An attack ends it.
##   charge – when the target is CHARGE_MIN..CHARGE_MAX away: a telegraphed line, a short windup,
##            then a dash at CHARGE_SPEED. The first hostile it touches takes CHARGE_MULT × a hit and
##            is briefly stunned; the dash ends on contact, after its length, or against a wall.

const GUARD_TIME := 1.8
const GUARD_COOLDOWN := 6.5
const GUARD_RANGE := 6.0
const GUARD_BLOCK := 60.0
const GUARD_SPEED := 0.35
const CHARGE_MIN := 5.0
const CHARGE_MAX := 11.0
const CHARGE_COOLDOWN := 9.0
const CHARGE_WINDUP := 0.75
const CHARGE_SPEED := 15.0
const CHARGE_EXTRA := 2.5
const CHARGE_MULT := 1.5
const CHARGE_STUN := 0.3

## Tunables (defaults = the constants above); subclasses such as RavagerBrain change them in attach().
var can_guard := true
var charge_min := CHARGE_MIN
var charge_max := CHARGE_MAX
var charge_cooldown := CHARGE_COOLDOWN
var charge_windup := CHARGE_WINDUP
var charge_speed := CHARGE_SPEED
var charge_mult := CHARGE_MULT
## Status the charge applies on contact (stun for the knight, bleed for the ravager) and its duration.
var charge_status := "stun"
var charge_status_time := CHARGE_STUN

## "" (plain melee), "guard", "charge_windup" or "charging".
var mode := ""
var guards_done := 0
var charges_done := 0
var charge_hits := 0
var _mode_t := 0.0
var _guard_cd := 2.0
var _charge_cd := 1.5
var _charge_dir := Vector3.FORWARD
var _charge_left := 0.0
var _mode_len := 0.0
var _last_pos := Vector3.ZERO


func chase(to: Vector3, dist: float, reach: float) -> Vector3:
	var e := enemy
	match mode:
		"charge_windup":
			e.visual.face(_charge_dir)
			return Vector3.ZERO
		"charging":
			return _charging(dist, reach)
		"guard":
			if e._wants_attack(dist, reach) and e._cooldown <= 0.0:
				_end_guard()
				e._begin_attack()
				return Vector3.ZERO
			e.visual.face(to)
			return to.normalized() if dist > reach * 0.85 else Vector3.ZERO
	if _charge_cd <= 0.0 and dist >= charge_min and dist <= charge_max and _clear_line(to, dist):
		_start_charge(to, dist)
		return Vector3.ZERO
	if can_guard and _guard_cd <= 0.0 and dist <= GUARD_RANGE and not e._wants_attack(dist, reach):
		_start_guard()
		return Vector3.ZERO
	return super.chase(to, dist, reach)


func think(delta: float) -> void:
	_guard_cd = max(0.0, _guard_cd - delta)
	_charge_cd = max(0.0, _charge_cd - delta)
	if mode == "":
		return
	if enemy.state != "chase":
		_reset()
		return
	_mode_t -= delta
	match mode:
		"guard":
			if _mode_t <= 0.0:
				_end_guard()
		"charge_windup":
			if _mode_t <= 0.0:
				mode = "charging"
				_charge_left = _mode_len
				_last_pos = enemy.global_position
				if enemy.visual.has("Charge"):
					# the whole clip over the charge (a 5.9 s jump-attack clip at a fixed speed showed only its start)
					enemy.visual.play_timed("Charge", _mode_len / maxf(charge_speed, 1.0) + 0.1, 0.05)
				else:
					enemy.visual.play("Run", 1.4, 0.05, true)
				Sfx.play("dodge", enemy.global_position, -6.0)
		"charging":
			var moved := enemy.global_position.distance_to(_last_pos)
			_last_pos = enemy.global_position
			_charge_left -= moved
			# Ends after its length, or when a wall stops it (moved far less than a dash step).
			if _charge_left <= 0.0 or (_mode_t < -0.15 and moved < charge_speed * delta * 0.25):
				_reset()


## Multiplier on the enemy's move speed this frame (Enemy._physics_step).
func speed_mult() -> float:
	match mode:
		"guard":
			return GUARD_SPEED
		"charging":
			return charge_speed / max(enemy.def.move_speed, 0.1)
	return 1.0


func hold_anim() -> String:
	match mode:
		"guard":
			return "Block" if enemy.visual.has("Block") else "Idle"
		"charge_windup":
			return "Idle"
		"charging":
			return "Charge" if enemy.visual.has("Charge") else "Run"
	return ""



func _start_charge(to: Vector3, dist: float) -> void:
	var e := enemy
	mode = "charge_windup"
	_charge_dir = to.normalized()
	_mode_len = dist + CHARGE_EXTRA
	var wind := charge_windup * (0.85 if e.rarity == Enemy.Rarity.RARE else 1.0) * e.elite_windup_mult()
	_mode_t = wind
	_charge_cd = charge_cooldown + randf_range(0.0, 1.5)
	charges_done += 1
	e.visual.face(_charge_dir, true)
	if e.is_inside_tree():
		Telegraph.spawn(e.get_tree().current_scene, e.global_position, _charge_dir, "line", wind,
			{"length": _mode_len, "width": e.body_radius * 2.0 + 0.6,
			"target_group": "enemy" if e.is_minion else "player_team", "damage_type": e.def.damage_type, "ally": e.is_minion})
		Sfx.play("telegraph", e.global_position, -8.0)


func _charging(dist: float, reach: float) -> Vector3:
	var e := enemy
	if dist <= Enemy.body_r(e.target) + e.body_radius + 0.5:
		charge_hits += 1
		e._deal(e.target, charge_mult)
		var tc = e.target.get("combatant")
		if tc != null and not tc.dead:
			tc.apply_status(charge_status, -1.0, charge_status_time, e.combatant)
		if e.is_inside_tree():
			Vfx.ring(e, e.target.global_position, 1.4, Color(1.0, 0.55, 0.2), 0.3)
			Sfx.play("slam", e.global_position, -4.0)
		_reset()
		e._cooldown = max(e._cooldown, 0.6)
		return Vector3.ZERO
	return _charge_dir


func _start_guard() -> void:
	mode = "guard"
	_mode_t = GUARD_TIME
	_guard_cd = GUARD_COOLDOWN + randf_range(0.0, 1.5)
	guards_done += 1
	enemy.combatant.stats.set_source("guard", {"block": GUARD_BLOCK})


func _end_guard() -> void:
	enemy.combatant.stats.remove_source("guard")
	mode = ""


func _reset() -> void:
	if mode == "guard":
		_end_guard()
	mode = ""


## True when no static geometry blocks the straight line to the target.
func _clear_line(to: Vector3, dist: float) -> bool:
	var e := enemy
	if not e.is_inside_tree():
		return true
	var from := e.global_position + Vector3(0, 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + to.normalized() * dist, 1)
	return e.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
