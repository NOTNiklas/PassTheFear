class_name EnemyBrain
extends RefCounted
## Archetype behaviour while an Enemy is in the "chase" state (Day 11). The Enemy keeps the shared
## state machine (idle → chase → windup → recover, stagger, dead); the brain decides how to move
## and whether to start an attack, and may perform extra actions (support).
##   melee  – close in, strafe at reach (default)
##   ranged – shoot from range, back away when the target is closer than KITE_FRACTION × range
##   support – keep to the back line, heal/ward allies, flee when threatened
##   knight  – melee plus a raised shield (block) and a telegraphed charge (KnightBrain, VS-01f)
##   ravager – melee plus a telegraphed leap that makes the target bleed (RavagerBrain, FP-09d)

var enemy: Enemy


static func for_archetype(archetype: String) -> EnemyBrain:
	match archetype:
		"ranged", "caster":
			return RangedBrain.new()
		"support":
			return SupportBrain.new()
		"knight":
			return KnightBrain.new()
		"ravager":
			return RavagerBrain.new()
	return EnemyBrain.new()


func attach(e: Enemy) -> EnemyBrain:
	enemy = e
	return self


## Called every physics frame in "chase" with a valid target. Returns the desired move direction.
## `to` is the flat vector to the target, `reach` the attack reach including the target's radius.
func chase(to: Vector3, dist: float, reach: float) -> Vector3:
	var e := enemy
	if e._wants_attack(dist, reach) and e._cooldown <= 0.0 and e._has_los(e.target):
		e._begin_attack()
		return Vector3.ZERO
	if dist > reach * 0.85 or not e._has_los(e.target):
		return e.motor.nav_dir(e.target.global_position)
	e.visual.face(to)
	return to.normalized().cross(Vector3.UP) * e._strafe * 0.35


## Extra per-frame logic for any living state except dead/stagger (default: none).
func think(_delta: float) -> void:
	pass


## Multiplier on the move speed this frame (KnightBrain: slow guard, fast charge).
func speed_mult() -> float:
	return 1.0


## Clip to hold instead of Run/Idle while moving or standing ("" = default).
func hold_anim() -> String:
	return ""
