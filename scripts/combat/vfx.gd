class_name Vfx
extends RefCounted
## Lightweight procedural effects (unshaded additive meshes + tweens, CPUParticles3D).
## Compatible with the Compatibility renderer.

static var _mats: Dictionary = {}


static func mat(color: Color, additive: bool = true) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), additive]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.no_depth_test = false
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mats[key] = m
	return m


static func _world(from: Node) -> Node:
	var w := from.get_tree().current_scene
	return w if w != null else from.get_tree().root


static func ring(from: Node, pos: Vector3, radius: float, color: Color, time: float = 0.35,
		thickness: float = 0.3) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = max(0.01, 1.0 - thickness)
	tm.outer_radius = 1.0
	tm.rings = 32
	tm.ring_segments = 6
	mi.mesh = tm
	var m := mat(color).duplicate() as StandardMaterial3D
	mi.material_override = m
	mi.scale = Vector3(0.2, 0.05, 0.2)
	_world(from).add_child(mi)
	mi.global_position = pos + Vector3(0, 0.15, 0)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 0.08, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(mi.queue_free)


static func flash(from: Node, pos: Vector3, radius: float, color: Color, time: float = 0.25) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	var m := mat(color).duplicate() as StandardMaterial3D
	mi.material_override = m
	mi.scale = Vector3.ONE * radius * 0.3
	_world(from).add_child(mi)
	mi.global_position = pos
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3.ONE * radius, time)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(mi.queue_free)


static func sparks(from: Node, pos: Vector3, color: Color, amount: int = 16, speed: float = 5.0,
		lifetime: float = 0.5) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.12
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	var m := mat(color).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material = m
	p.mesh = qm
	_world(from).add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(lifetime + 0.2).timeout.connect(p.queue_free)


## Flat arc slash on the ground in front of an actor.
static func arc(from: Node, pos: Vector3, forward: Vector3, radius: float, degrees: float, color: Color,
		time: float = 0.22) -> void:
	var im := ImmediateMesh.new()
	var segs := int(max(6.0, degrees / 8.0))
	var yaw := atan2(forward.x, forward.z)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := yaw + deg_to_rad(-degrees / 2.0 + degrees * i / segs)
		var a1 := yaw + deg_to_rad(-degrees / 2.0 + degrees * (i + 1) / segs)
		var inner := radius * 0.45
		var p0 := Vector3(sin(a0), 0, cos(a0))
		var p1 := Vector3(sin(a1), 0, cos(a1))
		im.surface_add_vertex(p0 * inner)
		im.surface_add_vertex(p0 * radius)
		im.surface_add_vertex(p1 * radius)
		im.surface_add_vertex(p0 * inner)
		im.surface_add_vertex(p1 * radius)
		im.surface_add_vertex(p1 * inner)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := mat(color).duplicate() as StandardMaterial3D
	mi.material_override = m
	_world(from).add_child(mi)
	mi.global_position = pos + Vector3(0, 0.9, 0)
	var t := mi.create_tween().set_parallel(true)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.tween_property(mi, "scale", Vector3(1.15, 1, 1.15), time)
	t.chain().tween_callback(mi.queue_free)


static func beam(from: Node, a: Vector3, b: Vector3, color: Color, width: float = 0.12, time: float = 0.2) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var len := a.distance_to(b)
	bm.size = Vector3(width, width, len)
	mi.mesh = bm
	var m := mat(color).duplicate() as StandardMaterial3D
	mi.material_override = m
	_world(from).add_child(mi)
	mi.global_position = (a + b) * 0.5
	if len > 0.01:
		mi.look_at(b, Vector3.UP if abs((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var t := mi.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.tween_callback(mi.queue_free)


## Jagged lightning between two points.
static func lightning(from: Node, a: Vector3, b: Vector3, color: Color) -> void:
	var prev := a
	var n := 5
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if i < n:
			p += Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4))
		beam(from, prev, p, color, 0.08, 0.18)
		prev = p


static func ground_decal(from: Node, pos: Vector3, radius: float, color: Color, time: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 32
	mi.mesh = cm
	var m := mat(color).duplicate() as StandardMaterial3D
	mi.material_override = m
	mi.scale = Vector3(radius, 1, radius)
	_world(from).add_child(mi)
	mi.global_position = pos + Vector3(0, 0.06, 0)
	if time > 0.0:
		var t := mi.create_tween()
		t.tween_interval(max(0.0, time - 0.4))
		t.tween_property(m, "albedo_color:a", 0.0, 0.4)
		t.tween_callback(mi.queue_free)
	return mi
