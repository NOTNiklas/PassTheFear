class_name RangedBrain
extends EnemyBrain
## Ranged/caster archetype: same as melee, but backs away when the target is too close.

const KITE_FRACTION := 0.45


func chase(to: Vector3, dist: float, reach: float) -> Vector3:
	var e := enemy
	if e._wants_attack(dist, reach) and e._cooldown <= 0.0 and e._has_los(e.target):
		e._begin_attack()
		return Vector3.ZERO
	if dist < e.def.attack_range * KITE_FRACTION:
		return -to.normalized()  # kite away
	return super.chase(to, dist, reach)
