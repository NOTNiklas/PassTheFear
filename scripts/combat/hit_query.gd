class_name HitQuery
extends RefCounted
## Target detection against Hurtboxes through the physics broadphase. All distances are flat
## (XZ plane) and include the target's hurtbox radius, matching the previous group-scan rules.

const MAX_HURTBOX_RADIUS := 1.5
const MAX_RESULTS := 128


static func hostile_group(caster: Node) -> String:
	return "enemy" if caster.is_in_group("player_team") else "player_team"


static func hostile_mask(caster: Node) -> int:
	return Hurtbox.layer_for(hostile_group(caster))


## Living hurtboxes whose flat distance to `center` is <= radius + hurtbox radius.
static func hurtboxes_in_radius(world_node: Node3D, center: Vector3, radius: float, mask: int) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if not world_node.is_inside_tree():
		return out
	var shape := SphereShape3D.new()
	shape.radius = radius + MAX_HURTBOX_RADIUS
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), center + Vector3(0, Hurtbox.HEIGHT * 0.5, 0))
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = mask
	var seen := {}
	for r in world_node.get_world_3d().direct_space_state.intersect_shape(q, MAX_RESULTS):
		var hb := r["collider"] as Hurtbox
		if hb == null or seen.has(hb.get_instance_id()) or not hb.is_alive():
			continue
		seen[hb.get_instance_id()] = true
		var flat := hb.actor.global_position - center
		flat.y = 0.0
		if flat.length() <= radius + hb.radius:
			out.append(hb)
	return out


## Actors (hurtbox owners) of `caster`'s enemies within `radius` of `center`.
static func actors_in_radius(caster: Node3D, center: Vector3, radius: float) -> Array:
	var out := []
	for hb in hurtboxes_in_radius(caster, center, radius, hostile_mask(caster)):
		out.append(hb.actor)
	return out


## Actors inside a horizontal arc (sector) in front of `origin`. Targets closer than 0.3 m
## always count (they overlap the attacker).
static func actors_in_arc(caster: Node3D, origin: Vector3, fwd: Vector3, reach: float, arc_deg: float) -> Array:
	var out := []
	for hb in hurtboxes_in_radius(caster, origin, reach, hostile_mask(caster)):
		var to := hb.actor.global_position - origin
		to.y = 0.0
		if arc_deg < 360.0 and to.length() > 0.3 and rad_to_deg(fwd.angle_to(to.normalized())) > arc_deg * 0.5:
			continue
		out.append(hb.actor)
	return out
