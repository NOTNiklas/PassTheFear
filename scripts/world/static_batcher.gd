class_name StaticBatcher
extends RefCounted
## VS-01b: cuts draw calls for static area props (TECH_DEBT A-06, R-04).
##
## Two steps, run once after an area is built (before populate, so interactables stay untouched):
## 1. Flatten: an environment GLB is merged into one mesh with one surface per material. The art kits are
##    built from many small pieces (a wall segment has 35 mesh nodes, a floor tile 16), and every piece
##    was its own draw call. The merged meshes are baked offline with LODs (assets/environment/flat/,
##    tools/batching/bake_flat_meshes.gd) and cached per model.
## 2. Instance: every non-occluding prop and floor tile of the same model in the same cell (32 m, measured against 16 m in VS-01b) becomes
##    one instance of a MultiMeshInstance3D. Colliders stay on the original holders.
## Occluders (props the camera fades when they hide the player) keep their own node, but with the
## flattened mesh, so they still fade on their own.
## Disable with the environment variable STATIC_BATCH=0 (for measurements).
## documentation/architecture/PERFORMANCE_BUDGETS.md "Static batching (VS-01b)"

const ENV_PREFIX := "res://assets/environment/ENV_"
## VS-01s: models with a moving part (blender/environment/build_interactives.py). They are never
## flattened, baked or instanced: the game animates their named nodes (Handle, Bell, DoorL, ...).
const ANIMATED := ["ENV_Lever", "ENV_Bell", "ENV_Beacon", "ENV_Waypoint", "ENV_Gate", "ENV_Gate_Iron", "ENV_Sigil"]
## Baked flattened meshes with LODs (tools/batching/bake_flat_meshes.gd); runtime flattening is the
## fallback for a model without a bake (no LODs – the batcher logs it once).
const BAKED := "res://assets/environment/flat/%s.res"
## Size of a batch cell in metres. Smaller cells cull and pick LODs more finely, larger cells save draw calls.
static var cell: float = float(OS.get_environment("STATIC_BATCH_CELL")) if OS.get_environment("STATIC_BATCH_CELL") != "" else 32.0

static var enabled: bool = OS.get_environment("STATIC_BATCH") != "0"
static var _flat: Dictionary = {}  # model path -> ArrayMesh (null when it cannot be flattened)
## Stats of the last batch() call.
static var last := {}


## True for a kit model with moving parts (path or file name).
static func is_animated(path: String) -> bool:
	return ANIMATED.has(path.get_file().get_basename())


## Merges every MeshInstance3D below `root` into one ArrayMesh, one surface per material.
## Returns null if the model has anything but static meshes (lights, particles, skinning, animation).
static func flatten(root: Node3D) -> ArrayMesh:
	var by_mat: Dictionary = {}  # Material -> SurfaceTool
	var order: Array = []
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var n: Node = it[0]
		var xf: Transform3D = it[1]
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null or mi.skin != null or mi.material_override != null:
				return null
			for s in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
					return null
				var mat: Material = mi.get_surface_override_material(s)
				if mat == null:
					mat = mi.mesh.surface_get_material(s)
				if not by_mat.has(mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					by_mat[mat] = st
					order.append(mat)
				(by_mat[mat] as SurfaceTool).append_from(mi.mesh, s, xf)
		elif n != root and not (n.get_class() == "Node3D" or n is MeshInstance3D):
			return null  # lights, particles, players: keep the model as it is
		for c in n.get_children():
			var c3 := c as Node3D
			if c3 == null:
				return null
			stack.append([c3, xf * c3.transform])
	if order.is_empty():
		return null
	var out := ArrayMesh.new()
	for mat in order:
		(by_mat[mat] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


static func flat_mesh(model: Node3D) -> ArrayMesh:
	var path := model.scene_file_path
	if not _flat.has(path):
		var baked := BAKED % path.get_file().get_basename()
		if ResourceLoader.exists(baked):
			_flat[path] = load(baked)
		else:
			_flat[path] = flatten(model)
			if _flat[path] != null:
				Log.warn("batch", "no baked flat mesh for %s – flattened at runtime without LODs" % path.get_file())
		last["new_flat"] = int(last.get("new_flat", 0)) + 1
	return _flat[path]


## Batches the static props of `area` (children of area.props). Returns the stats dictionary.
static func batch(area: AreaBase) -> Dictionary:
	last = {"models": 0, "instanced": 0, "flattened_occluders": 0, "multimeshes": 0, "skipped": 0,
		"new_flat": 0, "ms": 0.0}
	if not enabled:
		return last
	var t0 := Time.get_ticks_usec()
	var groups: Dictionary = {}  # "path|cx|cz" -> {"mesh": ArrayMesh, "xforms": []}
	for c in area.props.get_children():
		var model: Node3D = null
		var holder: Node3D = null
		if c is Interactable or c is Door:
			continue  # doors animate their model (leaves swing, thorn and flesh petals wither)
		if c is Node3D and String(c.scene_file_path).begins_with(ENV_PREFIX):
			model = c  # floor tile: the model itself is the child
		elif c.get_class() == "Node3D" and c.get_child_count() > 0 and String(c.get_child(0).scene_file_path).begins_with(ENV_PREFIX):
			holder = c
			model = c.get_child(0)
		if model == null or is_animated(model.scene_file_path):
			continue
		last["models"] += 1
		var mesh := flat_mesh(model)
		if mesh == null:
			last["skipped"] += 1
			continue
		if holder != null and holder.is_in_group("occluder"):
			# keep a node of its own so the camera can fade it, but draw it as one merged mesh
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.transform = model.transform
			holder.add_child(mi)
			holder.remove_child(model)
			model.queue_free()
			last["flattened_occluders"] += 1
			continue
		var xf := area.props.global_transform.affine_inverse() * model.global_transform
		var key := "%s|%d|%d" % [model.scene_file_path, floori(xf.origin.x / cell), floori(xf.origin.z / cell)]
		if not groups.has(key):
			groups[key] = {"mesh": mesh, "xforms": []}
		groups[key]["xforms"].append(xf)
		model.get_parent().remove_child(model)
		model.queue_free()
		last["instanced"] += 1
	for key in groups:
		var g: Dictionary = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g["mesh"]
		mm.instance_count = g["xforms"].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, g["xforms"][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Batch_" + str(key).get_file().replace("|", "_")
		mmi.multimesh = mm
		area.props.add_child(mmi)
		last["multimeshes"] += 1
	last["ms"] = snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1)
	return last
