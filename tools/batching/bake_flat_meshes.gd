extends SceneTree
## VS-01b: bakes the flattened environment meshes used by StaticBatcher, with LODs.
##   .tools/godot --headless --path . -s res://tools/batching/bake_flat_meshes.gd
## For every assets/environment/ENV_*.glb: merge all pieces into one mesh with one surface per material
## (StaticBatcher.flatten), generate LODs (meshoptimizer, editor builds only – exported templates may not
## have it, which is why this runs offline), and save assets/environment/flat/ENV_<name>.res.
## Re-run after changing or adding an environment model; test_static_batcher fails on a stale bake.
## documentation/architecture/PERFORMANCE_BUDGETS.md "Static batching (VS-01b)"

const SRC := "res://assets/environment/"
const OUT := "res://assets/environment/flat/"
const NORMAL_MERGE_ANGLE := 25.0
const NORMAL_SPLIT_ANGLE := 60.0


func _initialize() -> void:
	var batcher: GDScript = load("res://scripts/world/static_batcher.gd")
	DirAccess.make_dir_recursive_absolute(OUT)
	var baked := 0
	var skipped: Array = []
	for f in DirAccess.get_files_at(SRC):
		if not (f.begins_with("ENV_") and f.ends_with(".glb")):
			continue
		if batcher.is_animated(f):  # moving parts: never batched
			continue
		var scene: Node3D = (load(SRC + f) as PackedScene).instantiate()
		var flat: ArrayMesh = batcher.flatten(scene)
		scene.free()
		if flat == null:
			skipped.append(f)
			continue
		var im := ImporterMesh.new()
		for s in flat.get_surface_count():
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, flat.surface_get_arrays(s), [], {}, flat.surface_get_material(s),
				"surface_%d" % s)
		im.generate_lods(NORMAL_MERGE_ANGLE, NORMAL_SPLIT_ANGLE, [])
		var mesh := im.get_mesh()
		var lods: Array = []
		for s in im.get_surface_count():
			lods.append(im.get_surface_lod_count(s))
		var path := OUT + f.trim_suffix(".glb") + ".res"
		var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("BAKE %-28s surfaces %d  lods %s  %s" % [f, mesh.get_surface_count(), str(lods), error_string(err)])
		if err == OK:
			baked += 1
	print("BAKE RESULT: %d baked, %d skipped %s" % [baked, skipped.size(), str(skipped)])
	quit(0)
