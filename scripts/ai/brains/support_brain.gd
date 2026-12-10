class_name SupportBrain
extends EnemyBrain
## Support archetype (Day 11): stays behind its pack, periodically heals the most hurt ally within
## `support_radius` and wards it (status from `support_status`), flees when the target comes close,
## and only attacks when nobody needs help.

const FLEE_DISTANCE := 4.0
const KEEP_FRACTION := 0.7

var _support_t := 0.0
var heals_done := 0


func attach(e: Enemy) -> EnemyBrain:
	super.attach(e)
	_support_t = e.def.support_cooldown * 0.5
	return self


func think(delta: float) -> void:
	_support_t -= delta
	if _support_t > 0.0 or enemy.state != "chase":
		return
	var ally := _most_hurt_ally()
	if ally == null:
		return
	_support_t = enemy.def.support_cooldown
	var amount := ally.combatant.max_life() * enemy.def.support_heal_pct / 100.0
	ally.combatant.heal(amount)
	if enemy.def.support_status != "":
		ally.combatant.apply_status(enemy.def.support_status, -1.0, -1.0, enemy.combatant)
	heals_done += 1
	enemy.visual.play_timed("Cast", 0.5)
	if enemy.is_inside_tree():
		Vfx.beam(enemy, enemy.global_position + Vector3(0, 1.4, 0), ally.global_position + Vector3(0, 1.2, 0),
			Color(0.5, 1.0, 0.6), 0.1, 0.35)
		Vfx.ring(ally, ally.global_position, 1.2, Color(0.5, 1.0, 0.6), 0.4)


func chase(to: Vector3, dist: float, reach: float) -> Vector3:
	var e := enemy
	if dist < FLEE_DISTANCE:
		return -to.normalized()
	if dist < e.def.attack_range * KEEP_FRACTION:
		return -to.normalized() * 0.6
	return super.chase(to, dist, reach)


## Living ally (same group, not self) within support_radius missing the largest share of life.
func _most_hurt_ally() -> Enemy:
	var best: Enemy = null
	var worst := 0.999
	for n in enemy.get_tree().get_nodes_in_group("enemy" if not enemy.is_minion else "player_team"):
		var a := n as Enemy
		if a == null or a == enemy or a.combatant.dead:
			continue
		if a.global_position.distance_to(enemy.global_position) > enemy.def.support_radius:
			continue
		var r := a.combatant.life_ratio()
		if r < worst:
			worst = r
			best = a
	return best
