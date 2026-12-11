class_name Vfx
extends RefCounted
## Lightweight procedural effects (unshaded additive meshes + tweens, CPUParticles3D).
## Compatible with the Compatibility renderer.
##
## Day 16: ring/flash/sparks/beam/streak nodes are pooled (reused instead of freed), the number of
## live effects is capped per quality tier (excess effects are dropped and counted), and particle
## amounts scale with the tier. Quality: 0 Low, 1 Medium, 2 High (env FX_QUALITY overrides).

const QUALITY_NAMES := ["Low", "Medium", "High"]
const AMOUNT_MULT := [0.35, 0.65, 1.0]
const MAX_LIVE := [32, 64, 128]
const MAX_PARTICLES := [250, 500, 1000]  # CPU particle budget (PERFORMANCE_BUDGETS)
const POOL_KEEP := 24  # free nodes kept per kind
const LIVE_GROUP := "vfx_live"

static var _mats: Dictionary = {}
static var quality: int = clampi(int(OS.get_environment("FX_QUALITY")) if OS.get_environment("FX_QUALITY") != "" else 2, 0, 2)
static var _pool: Dictionary = {}  # kind -> Array[Node3D] (detached, reusable)
static var created := 0
static var reused := 0
static var dropped := 0
static var peak_live := 0


static func set_quality(tier: int) -> void:
	quality = clampi(tier, 0, 2)


static func amount(n: int) -> int:
	return maxi(1, int(round(n * float(AMOUNT_MULT[quality]))))


## Live pooled effects in the current tree.
static func live(from: Node) -> int:
	return from.get_tree().get_nodes_in_group(LIVE_GROUP).size() if from.is_inside_tree() else 0


## Particles currently emitted by live spark effects.
static func live_particles(from: Node) -> int:
	var n := 0
	if from.is_inside_tree():
		for p in from.get_tree().get_nodes_in_group(LIVE_GROUP):
			if p is CPUParticles3D:
				n += (p as CPUParticles3D).amount
	return n


static func pooled() -> int:
	var n := 0
	for k in _pool:
		n += (_pool[k] as Array).size()
	return n


static func reset_stats() -> void:
	created = 0
	reused = 0
	dropped = 0
	peak_live = 0


## Frees every pooled node (called when the game exits so nothing leaks).
static func clear_pool() -> void:
	for k in _pool:
		for n in _pool[k]:
			if is_instance_valid(n):
				(n as Node).free()
	_pool.clear()


## Takes a node of `kind` from the pool (or makes one with `make`) and adds it to the world.
## Returns null when the live cap of the current tier is reached.
static func _take(from: Node, kind: String, make: Callable) -> Node3D:
	if from == null or not from.is_inside_tree():
		return null
	var n_live := live(from)
	if n_live >= int(MAX_LIVE[quality]):
		dropped += 1
		return null
	var list: Array = _pool.get(kind, [])
	var node: Node3D = null
	while not list.is_empty() and node == null:
		var cand = list.pop_back()
		if is_instance_valid(cand):
			node = cand
	if node != null:
		reused += 1
	else:
		node = make.call()
		node.set_meta("vfx_kind", kind)
		created += 1
	node.add_to_group(LIVE_GROUP)
	_world(from).add_child(node)
	peak_live = maxi(peak_live, n_live + 1)
	return node


## Returns a pooled node: detached from the tree and kept for reuse (or freed past POOL_KEEP).
static func _release(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	var tw = node.get_meta("vfx_tween", null)
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	node.remove_from_group(LIVE_GROUP)
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	var kind := str(node.get_meta("vfx_kind", ""))
	var list: Array = _pool.get(kind, [])
	if list.size() >= POOL_KEEP:
		node.free()
		return
	list.append(node)
	_pool[kind] = list


static func _tween(node: Node3D) -> Tween:
	var t := node.create_tween()
	node.set_meta("vfx_tween", t)
	return t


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
	var mi := _take(from, "ring", func():
		var n := MeshInstance3D.new()
		n.mesh = TorusMesh.new()
		n.material_override = mat(Color.WHITE).duplicate()
		return n) as MeshInstance3D
	if mi == null:
		return
	var tm := mi.mesh as TorusMesh
	tm.inner_radius = max(0.01, 1.0 - thickness)
	tm.outer_radius = 1.0
	tm.rings = 32 if quality > 0 else 16
	tm.ring_segments = 6
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = color
	mi.scale = Vector3(0.2, 0.05, 0.2)
	mi.global_position = pos + Vector3(0, 0.15, 0)
	var t := _tween(mi).set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 0.08, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(_release.bind(mi))


static func flash(from: Node, pos: Vector3, radius: float, color: Color, time: float = 0.25) -> void:
	var mi := _take(from, "flash", func():
		var n := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 16
		sm.rings = 8
		n.mesh = sm
		n.material_override = mat(Color.WHITE).duplicate()
		return n) as MeshInstance3D
	if mi == null:
		return
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = color
	mi.scale = Vector3.ONE * radius * 0.3
	mi.global_position = pos
	var t := _tween(mi).set_parallel(true)
	t.tween_property(mi, "scale", Vector3.ONE * radius, time)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(_release.bind(mi))


static func sparks(from: Node, pos: Vector3, color: Color, amount: int = 16, speed: float = 5.0,
		lifetime: float = 0.5, gravity: float = -9.0) -> void:
	if from != null and from.is_inside_tree() \
			and live_particles(from) + Vfx.amount(amount) > int(MAX_PARTICLES[quality]):
		dropped += 1
		return
	var p := _take(from, "sparks", func():
		var n := CPUParticles3D.new()
		n.one_shot = true
		n.emitting = false
		n.explosiveness = 0.95
		n.direction = Vector3.UP
		n.spread = 80.0
		n.scale_amount_min = 0.45
		n.scale_amount_max = 1.0
		var qm := QuadMesh.new()
		qm.size = Vector2(0.12, 0.12)  # size in the mesh, not the particle scale (see Hazard)
		var m := mat(Color.WHITE).duplicate() as StandardMaterial3D
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = m
		n.mesh = qm
		return n) as CPUParticles3D
	if p == null:
		return
	p.amount = Vfx.amount(amount)
	p.lifetime = lifetime
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	((p.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = color
	p.global_position = pos
	p.restart()
	p.emitting = true
	var t := _tween(p)
	t.tween_interval(lifetime + 0.2)
	t.tween_callback(_release.bind(p))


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
	var mi := _take(from, "beam", func():
		var n := MeshInstance3D.new()
		n.mesh = BoxMesh.new()
		n.material_override = mat(Color.WHITE).duplicate()
		return n) as MeshInstance3D
	if mi == null:
		return
	var len := a.distance_to(b)
	(mi.mesh as BoxMesh).size = Vector3(width, width, maxf(len, 0.01))
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = color
	mi.scale = Vector3.ONE
	mi.global_position = (a + b) * 0.5
	if len > 0.01:
		mi.look_at(b, Vector3.UP if abs((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var t := _tween(mi)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.tween_callback(_release.bind(mi))


## Fading streak along a movement (dodge, dash): a widening beam plus a puff of dust.
static func streak(from: Node, a: Vector3, b: Vector3, color: Color, width: float = 0.5, time: float = 0.3) -> void:
	beam(from, a, b, Color(color, color.a * 0.6), width, time)
	if quality > 0:
		sparks(from, a, Color(0.55, 0.5, 0.45, 0.7), 10, 2.0, 0.45, -2.0)


## Vertical pillar of light (loot drops, level up): a thin tall flash that fades.
static func pillar(from: Node, pos: Vector3, height: float, color: Color, time: float = 0.8) -> void:
	beam(from, pos, pos + Vector3(0, height, 0), color, 0.35, time)
	flash(from, pos + Vector3(0, 0.3, 0), 0.9, Color(color, color.a * 0.6), time * 0.5)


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
