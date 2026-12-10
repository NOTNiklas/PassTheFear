class_name ReactionZone
extends Node3D
## Ground area left by a zone reaction (e.g. electric field). Ticks damage + status on the allies of
## the reacting target inside the radius. Without a 3D world (unit tests) it only affects `anchor`.

var reaction: ReactionData
var source: Combatant
var anchor: Combatant
var base: float = 0.0
var mask: int = 0
var time_left: float = 0.0
var _tick_t: float = 0.0
var ticks: int = 0


func setup(r: ReactionData, p_source: Combatant, p_anchor: Combatant, p_base: float, p_mask: int) -> void:
	reaction = r
	source = p_source
	anchor = p_anchor
	base = p_base
	mask = p_mask
	time_left = r.zone_duration


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the zone; returns false once it has expired (and frees itself).
func step(delta: float) -> bool:
	time_left -= delta
	_tick_t -= delta
	if _tick_t <= 0.0 and time_left > -0.001:
		_tick_t += reaction.zone_tick
		ticks += 1
		for c in _targets():
			ReactionManager.deliver(reaction, source, c, base)
	if time_left <= 0.0:
		queue_free()
		return false
	return true


func _targets() -> Array:
	var out := []
	if is_inside_tree() and mask != 0 and get_world_3d() != null:
		for hb in HitQuery.hurtboxes_in_radius(self, global_position, reaction.radius, mask):
			var c: Combatant = hb.actor.get("combatant")
			if c != null and not c.dead:
				out.append(c)
	elif anchor != null and is_instance_valid(anchor) and not anchor.dead:
		out.append(anchor)
	return out
