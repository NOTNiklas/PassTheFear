extends RefCounted
## VS-01b: static batching. Environment models are flattened to one surface per material, plain props
## and floor tiles of a model become MultiMesh instances, occluders keep their own (flattened) node so
## the camera can still fade them, and colliders stay where they were.

var runner
var _stubs: Array = []


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _stub() -> StubArea:
	var a := StubArea.new()
	runner.add_child(a)
	_stubs.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	return a


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	await _frames(2)


func _vertices(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


func test_flatten_merges_kit_pieces() -> void:
	for env_name in ["Wall", "Floor_Stone", "Tree_Pine", "Brazier"]:
		var model := LayoutNode.env_model(env_name)
		var pieces := model.find_children("*", "MeshInstance3D", true, false)
		var src_vertices := 0
		var src_surfaces := 0
		for p in pieces:
			src_vertices += _vertices((p as MeshInstance3D).mesh)
			src_surfaces += (p as MeshInstance3D).mesh.get_surface_count()
		var flat := StaticBatcher.flatten(model)
		runner.check(flat != null, "%s flattens" % env_name)
		if flat != null:
			runner.check(flat.get_surface_count() <= src_surfaces and flat.get_surface_count() <= 4,
				"%s: %d pieces → %d surfaces" % [env_name, pieces.size(), flat.get_surface_count()])
			runner.check(_vertices(flat) == src_vertices, "%s keeps every vertex (%d)" % [env_name, src_vertices])
			for s in flat.get_surface_count():
				runner.check(flat.surface_get_material(s) != null, "%s surface %d keeps its material" % [env_name, s])
		model.free()


func test_batch_instances_props_and_keeps_occluders_and_colliders() -> void:
	var was := StaticBatcher.enabled
	var was_cell := StaticBatcher.cell
	StaticBatcher.enabled = true
	StaticBatcher.cell = 32.0
	var a := _stub()
	for i in 10:
		a.prop("Rock_A", Vector3(i * 2.0, 0, 0), 0.3 * i, 1.0, {"r": 0.9, "h": 1.2})
	a.prop("Rock_A", Vector3(40, 0, 40), 0.0)  # another 32 m cell → its own batch
	for i in 2:
		a.prop("Tree_Pine", Vector3(0, 0, 6 + i * 3.0), 0.0, 1.0, {"r": 0.45, "h": 4.0}, true)
	a.floor_tiles("Floor_Stone", Vector2i(0, 0), Vector2i(1, 1))
	var st := StaticBatcher.batch(a)
	runner.check(st["models"] == 17, "17 models seen (%d)" % st["models"])
	runner.check(st["instanced"] == 15 and st["flattened_occluders"] == 2, "15 instanced, 2 occluders flattened %s" % str(st))
	var mmis := a.props.find_children("*", "MultiMeshInstance3D", false, false)
	var instances := 0
	for m in mmis:
		instances += (m as MultiMeshInstance3D).multimesh.instance_count
	runner.check(mmis.size() == 3 and instances == 15, "3 batches (rocks ×2 cells, floor) hold 15 instances (%d, %d)" % [mmis.size(), instances])
	var bodies := 0
	var occluders := 0
	for c in a.props.get_children():
		if c.find_children("*", "StaticBody3D", false, false).size() > 0:
			bodies += 1
		if c.is_in_group("occluder"):
			occluders += 1
			var meshes := c.find_children("*", "MeshInstance3D", true, false)
			runner.check(meshes.size() == 1 and (meshes[0] as MeshInstance3D).mesh is ArrayMesh, "occluder drawn as one merged mesh")
	runner.check(bodies == 12, "all 12 colliders kept (%d)" % bodies)
	runner.check(occluders == 2, "occluders still in their group")
	StaticBatcher.enabled = was
	StaticBatcher.cell = was_cell
	await _cleanup()


func test_batch_can_be_switched_off() -> void:
	var was := StaticBatcher.enabled
	StaticBatcher.enabled = false
	var a := _stub()
	a.prop("Rock_A", Vector3.ZERO)
	var st := StaticBatcher.batch(a)
	runner.check(st["instanced"] == 0 and a.props.find_children("*", "MultiMeshInstance3D", false, false).is_empty(), "STATIC_BATCH=0 leaves props alone")
	StaticBatcher.enabled = was
	await _cleanup()


## The baked meshes (tools/batching/bake_flat_meshes.gd) must exist for every environment model, carry
## LODs, and match the current model; a changed GLB without a re-bake fails here.
func test_baked_flat_meshes_are_present_and_current() -> void:
	var dir := "res://assets/environment/"
	var models := 0
	for f in DirAccess.get_files_at(dir):
		if not (f.begins_with("ENV_") and f.ends_with(".glb")):
			continue
		if StaticBatcher.is_animated(f):
			runner.check(not ResourceLoader.exists(StaticBatcher.BAKED % f.get_basename()), "no bake for animated " + f)
			continue
		models += 1
		var baked_path := StaticBatcher.BAKED % f.get_basename()
		runner.check(ResourceLoader.exists(baked_path), "baked flat mesh for " + f)
		if not ResourceLoader.exists(baked_path):
			continue
		var baked: ArrayMesh = load(baked_path)
		var scene: Node3D = (load(dir + f) as PackedScene).instantiate()
		var fresh := StaticBatcher.flatten(scene)
		scene.free()
		runner.check(fresh != null and _vertices(baked) == _vertices(fresh) and baked.get_surface_count() == fresh.get_surface_count(),
			"%s bake is current (%d vs %d vertices)" % [f, _vertices(baked), _vertices(fresh) if fresh else -1])
		var lods := 0
		for s in baked.get_surface_count():
			lods = maxi(lods, (RenderingServer.mesh_get_surface(baked.get_rid(), s).get("lods", []) as Array).size())
		runner.check(lods > 0, "%s bake has LODs (%d)" % [f, lods])
		for s in baked.get_surface_count():
			var mat := baked.surface_get_material(s) as BaseMaterial3D
			runner.check(mat != null and (mat.albedo_texture == null or mat.albedo_texture.resource_path.begins_with(dir)),
				"%s surface %d material references the shared texture" % [f, s])
	runner.check(models >= 20, "environment models found (%d)" % models)


## The camera fades occluders between it and the player by setting `transparency` on every
## GeometryInstance3D below the occluder holder; a batched occluder must still answer to that.
func test_batched_occluder_still_fades() -> void:
	var was := StaticBatcher.enabled
	StaticBatcher.enabled = true
	var a := _stub()
	var holder := a.prop("Wall", Vector3.ZERO, 0.0, 1.0, {"box": Vector3(4.0, 3.0, 0.7)}, true)
	StaticBatcher.batch(a)
	var rig := IsoCameraRig.new()
	rig._set_alpha(holder, 0.25)
	var geos := holder.find_children("*", "MeshInstance3D", true, false)
	var mi := geos[0] as MeshInstance3D if geos.size() == 1 else null
	var faded := mi != null and mi.mesh.get_surface_count() > 0
	if faded:
		for i in mi.mesh.get_surface_count():
			var o := mi.get_surface_override_material(i) as BaseMaterial3D
			faded = faded and o != null and o.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA \
				and is_equal_approx(o.albedo_color.a, 0.25)
	runner.check(faded, "faded to 25 % opacity (alpha material copies)")
	rig._set_alpha(holder, 0.0)
	var restored := mi != null
	if restored:
		for i in mi.mesh.get_surface_count():
			restored = restored and mi.get_surface_override_material(i) == null
	runner.check(restored, "restored")
	rig.free()
	StaticBatcher.enabled = was
	await _cleanup()
