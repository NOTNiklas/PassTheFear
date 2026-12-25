class_name Projectile
extends Node3D
## Straight-flying projectile with manual hit tests against the opposing group.
## Supports pierce, fork (split in two after the first hit) and chain (redirect).

var direction := Vector3.FORWARD
var speed := 20.0
var max_range := 20.0
var radius := 0.4
var target_group := "enemy"
var pierce := 0
var fork := false
var chain := 0
var color := Color(1, 0.6, 0.2)
## Callable(target: Node3D) -> void ; applies the hit
var on_hit: Callable
var size := 1.0
## Turn rate toward the nearest target ahead (radians/second, 0 = straight; Arcane Missiles).
var homing := 0.0
var _travelled := 0.0
var _hit: Dictionary = {}
var _light: OmniLight3D


static func spawn(parent: Node, from: Vector3, dir: Vector3, p_speed: float, p_range: float, group: String,
		p_color: Color, hit_fn: Callable, extra: Dictionary = {}) -> Projectile:
	var p := Projectile.new()
	p.direction = Vector3(dir.x, 0, dir.z).normalized()
	p.speed = p_speed
	p.max_range = p_range
	p.target_group = group
	p.color = p_color
	p.on_hit = hit_fn
	for k in extra:
		p.set(k, extra[k])
	parent.add_child(p)
	p.global_position = from
	return p


func _ready() -> void:
	add_to_group("projectile")  # FP-14a: an inversion's fold mirrors the projectiles inside it
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16 * size
	sm.height = 0.32 * size
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.scale = Vector3(0.8, 0.8, 2.6)
	mi.material_override = Vfx.mat(color, true)
	add_child(mi)
	var core := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.08 * size
	cs.height = 0.16 * size
	core.mesh = cs
	core.material_override = Vfx.mat(Color(1, 1, 1, 0.9), true)
	add_child(core)
	if get_tree().get_nodes_in_group("proj_light").size() < 8:
		_light = OmniLight3D.new()
		_light.light_color = color
		_light.light_energy = 1.2
		_light.omni_range = 3.0
		add_child(_light)
		add_to_group("proj_light")
	look_at(global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if homing > 0.0:
		_steer(delta)
	# FP-13a: gravity wells (Hazard "gravity_well") bend a projectile towards their eye as it flies through
	var bent := Hazard.bend(global_position, direction, speed, delta)
	if target_group == "enemy":  # FP-13h Meridian: the player's projectiles fall towards the nearest enemy
		bent = LegendaryEffects.meridian_bend(self, bent, speed, delta)
	if bent != direction:
		direction = bent
		look_at(global_position + direction, Vector3.UP)
	# FP-12a: stilled time (Hazard "time_slow") makes a projectile crawl while it flies through
	var step := speed * delta * Hazard.time_scale_at(global_position)
	var from := global_position
	var to := from + direction * step
	# walls
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		Vfx.sparks(self, hit["position"], color, 8, 3.0, 0.3)
		queue_free()
		return
	global_position = to
	_travelled += step
	for hb in HitQuery.hurtboxes_in_radius(self, global_position, radius, Hurtbox.layer_for(target_group)):
		var a := hb.actor
		if a == null or not is_instance_valid(a):  # the actor died this frame; its hurtbox is still queued
			continue
		if _hit.has(a.get_instance_id()):
			continue
		_hit[a.get_instance_id()] = true
		if on_hit.is_valid():
			on_hit.call(a)
		Vfx.sparks(self, global_position, color, 10, 4.0, 0.35)
		if _after_hit(a):
			return
	if _travelled >= max_range:
		queue_free()


## Homing: turns toward the closest not-yet-hit target within 9 m and a 100° cone ahead.
func _steer(delta: float) -> void:
	var best: Node3D = null
	var bd := 9.0
	for hb in HitQuery.hurtboxes_in_radius(self, global_position, bd, Hurtbox.layer_for(target_group)):
		var a := hb.actor
		if _hit.has(a.get_instance_id()):
			continue
		var to := a.global_position - global_position
		to.y = 0.0
		if to.length() < 0.01 or direction.angle_to(to.normalized()) > deg_to_rad(50.0):
			continue
		if to.length() < bd:
			bd = to.length()
			best = a
	if best == null:
		return
	var want := best.global_position - global_position
	want.y = 0.0
	var ang := direction.signed_angle_to(want.normalized(), Vector3.UP)
	direction = direction.rotated(Vector3.UP, clampf(ang, -homing * delta, homing * delta)).normalized()
	look_at(global_position + direction, Vector3.UP)


## Returns true when the projectile is consumed.
func _after_hit(hit_actor: Node3D) -> bool:
	if fork:
		fork = false
		for ang in [-30.0, 30.0]:
			var d := direction.rotated(Vector3.UP, deg_to_rad(ang))
			var p := Projectile.spawn(get_parent(), global_position, d, speed, max_range * 0.6, target_group, color,
				on_hit, {"pierce": pierce, "chain": chain, "size": size})
			p._hit = _hit.duplicate()
		queue_free()
		return true
	if chain > 0:
		chain -= 1
		var best: Node3D = null
		var bd := 9.0
		for hb in HitQuery.hurtboxes_in_radius(self, global_position, bd, Hurtbox.layer_for(target_group)):
			var a := hb.actor
			if a == hit_actor or _hit.has(a.get_instance_id()):
				continue
			var d2 := a.global_position.distance_to(global_position)
			if d2 < bd:
				bd = d2
				best = a
		if best != null:
			var nd := best.global_position - global_position
			nd.y = 0
			direction = nd.normalized()
			look_at(global_position + direction, Vector3.UP)
			_travelled = max(0.0, _travelled - 6.0)
			return false
	if pierce > 0:
		pierce -= 1
		return false
	queue_free()
	return true
