class_name Telegraph
extends Node3D
## Readable ground warning: outline + fill that grows until the hit resolves.
## shape: circle (radius) | cone (radius, degrees) | line (length, width).
## When the fill completes, `resolved` fires with every target inside.

signal resolved(targets: Array)

var shape := "circle"
var radius := 2.0
var degrees := 90.0
var length := 6.0
var width := 2.0
var duration := 0.8
var color := Color(1.0, 0.25, 0.1, 0.5)
var target_group := "player_team"
var _t := 0.0
var _fill: MeshInstance3D
var _outline: MeshInstance3D
var _fill_mat: StandardMaterial3D


static func spawn(parent: Node, pos: Vector3, fwd: Vector3, p_shape: String, p_duration: float,
		params: Dictionary) -> Telegraph:
	var t := Telegraph.new()
	t.shape = p_shape
	t.duration = p_duration
	for k in params:
		t.set(k, params[k])
	parent.add_child(t)
	t.global_position = Vector3(pos.x, pos.y + 0.05, pos.z)
	if fwd.length_squared() > 0.001:
		t.rotation.y = atan2(fwd.x, fwd.z)
	return t


func _ready() -> void:
	_outline = MeshInstance3D.new()
	_outline.mesh = _build_mesh(1.0, true)
	_outline.material_override = Vfx.mat(Color(color.r, color.g, color.b, 0.55))
	add_child(_outline)
	_fill = MeshInstance3D.new()
	_fill.mesh = _build_mesh(1.0, false)
	_fill_mat = Vfx.mat(Color(color.r, color.g, color.b, 0.35)).duplicate()
	_fill.material_override = _fill_mat
	_fill.position.y = 0.01
	add_child(_fill)
	_fill.scale = Vector3(0.05, 1, 0.05) if shape != "line" else Vector3(1, 1, 0.02)


func _process(delta: float) -> void:
	_t += delta
	var k: float = clamp(_t / duration, 0.0, 1.0)
	if shape == "line":
		_fill.scale = Vector3(1, 1, max(0.02, k))
	else:
		_fill.scale = Vector3(max(0.05, k), 1, max(0.05, k))
	_fill_mat.albedo_color.a = 0.25 + 0.3 * k
	if _t >= duration:
		set_process(false)
		resolved.emit(targets_inside())
		var tw := create_tween()
		tw.tween_property(_fill_mat, "albedo_color:a", 0.0, 0.2)
		tw.tween_callback(queue_free)
		_outline.visible = false


func contains(p: Vector3, pad: float = 0.0) -> bool:
	var local := global_transform.affine_inverse() * p
	local.y = 0.0
	match shape:
		"circle":
			return local.length() <= radius + pad
		"cone":
			if local.length() > radius + pad:
				return false
			var ang := rad_to_deg(atan2(local.x, local.z))
			return abs(ang) <= degrees * 0.5 + 8.0
		"line":
			return local.z >= -pad and local.z <= length + pad and abs(local.x) <= width * 0.5 + pad
	return false


func targets_inside() -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group(target_group):
		var a := n as Node3D
		if a == null or not is_instance_valid(a):
			continue
		var pad: float = a.get("body_radius") if a.get("body_radius") != null else 0.4
		if contains(a.global_position, pad):
			out.append(a)
	return out


func _build_mesh(scale_f: float, outline: bool) -> Mesh:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	match shape:
		"circle":
			for i in 33:
				var a := TAU * i / 32.0
				pts.append(Vector3(sin(a), 0, cos(a)) * radius * scale_f)
		"cone":
			var segs := 20
			for i in segs + 1:
				var a2 := deg_to_rad(-degrees / 2.0 + degrees * i / segs)
				pts.append(Vector3(sin(a2), 0, cos(a2)) * radius * scale_f)
		"line":
			pts = [Vector3(-width / 2, 0, 0), Vector3(-width / 2, 0, length), Vector3(width / 2, 0, length),
				Vector3(width / 2, 0, 0)]
	if outline:
		var th := 0.12
		if shape == "line":
			pts.append(pts[0])
		for i in pts.size() - 1:
			var a3 := pts[i]
			var b3 := pts[i + 1]
			var d := (b3 - a3).normalized()
			var nrm := Vector3(-d.z, 0, d.x) * th
			im.surface_add_vertex(a3 - nrm)
			im.surface_add_vertex(a3 + nrm)
			im.surface_add_vertex(b3 + nrm)
			im.surface_add_vertex(a3 - nrm)
			im.surface_add_vertex(b3 + nrm)
			im.surface_add_vertex(b3 - nrm)
		if shape == "cone":
			for edge in [[Vector3.ZERO, pts[0]], [Vector3.ZERO, pts[-1]]]:
				var d2: Vector3 = (edge[1] - edge[0]).normalized()
				var n2 := Vector3(-d2.z, 0, d2.x) * th
				im.surface_add_vertex(edge[0] - n2)
				im.surface_add_vertex(edge[0] + n2)
				im.surface_add_vertex(edge[1] + n2)
				im.surface_add_vertex(edge[0] - n2)
				im.surface_add_vertex(edge[1] + n2)
				im.surface_add_vertex(edge[1] - n2)
	else:
		if shape == "line":
			im.surface_add_vertex(pts[0])
			im.surface_add_vertex(pts[1])
			im.surface_add_vertex(pts[2])
			im.surface_add_vertex(pts[0])
			im.surface_add_vertex(pts[2])
			im.surface_add_vertex(pts[3])
		else:
			for i in pts.size() - 1:
				im.surface_add_vertex(Vector3.ZERO)
				im.surface_add_vertex(pts[i])
				im.surface_add_vertex(pts[i + 1])
	im.surface_end()
	return im
