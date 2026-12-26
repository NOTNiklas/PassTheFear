extends RefCounted
## VS-01k: the Ashmark kit (village, fortress, mine, nature) and its shared material library.
## Every piece is in KitCatalog, imports with library materials only (no per-model textures), stays
## inside the triangle budget, has a current bake, and its catalog collider blocks where it should.

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
## Triangle budget per piece (LOD 0): props 3k, buildings and cliffs 20k (KIT_REFERENCE.md).
const BIG := ["Blood_Tree_A", "Blood_Tree_B", "Blood_Tree_Giant", "Blood_Tree_Hollow", "Blood_Thicket",
	"Blood_Thorn_Wall", "Village_House_Small", "Village_House_Long", "Village_House_Burned", "Village_BellTower",
	"Fort_Gatehouse", "Fort_Wall_Breach", "Fort_Tower", "Mine_Entrance", "Mine_Wall", "Nature_Cliff_A",
	"Nature_Cliff_B", "Nature_Tree_Charred_A", "Nature_Tree_Charred_B", "Village_Watchtower", "Village_Well",
	"Village_Cart", "Village_Cart_Broken", "Nature_Rock_Ash", "Village_Chapel_Ruin", "Village_Smithy",
	"Village_Tent_Command", "Village_Wagon_Trader", "Village_Palisade_Gate"]


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _stub() -> StubArea:
	var a := StubArea.new()
	runner.add_child(a)
	_stubs.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	return a


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for i in 3:
		await runner.get_tree().physics_frame


func _kit_files() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(ENV):
		if f.ends_with(".glb") and (f.begins_with("ENV_Village_") or f.begins_with("ENV_Fort_")
				or f.begins_with("ENV_Mine_") or f.begins_with("ENV_Nature_")
				or f.begins_with("ENV_Blood_") or f.begins_with("ENV_Root_") or f.begins_with("ENV_Sunk_")
				or f.begins_with("ENV_Waste_") or f.begins_with("ENV_Echo_") or f.begins_with("ENV_Rift_")
				or f.begins_with("ENV_Heart_")):
			out.append(f.trim_prefix("ENV_").trim_suffix(".glb"))
	return out


func _triangles(scene: Node) -> int:
	var n := 0
	for c in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (c as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var idx: PackedInt32Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
			n += idx.size() / 3 if idx.size() > 0 else (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func test_every_piece_is_catalogued_and_imported_with_library_materials() -> void:
	var pieces := _kit_files()
	runner.check(pieces.size() == KitCatalog.PIECES.size(), "kit pieces on disk (%d) match the catalog (%d)" % [pieces.size(), KitCatalog.PIECES.size()])
	for p in KitCatalog.PIECES:
		runner.check(ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "catalogued piece %s exists" % p)
	for p in pieces:
		runner.check(KitCatalog.has(p), "piece %s is in KitCatalog" % p)
		var scene: Node3D = (load(ENV + "ENV_%s.glb" % p) as PackedScene).instantiate()
		var foreign: Array = []
		for c in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := (c as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				var m := mesh.surface_get_material(s)
				if m == null or not m.resource_path.begins_with(LIB):
					foreign.append(m.resource_name if m else "<none>")
		runner.check(foreign.is_empty(), "%s uses only library materials %s" % [p, str(foreign)])
		var tris := _triangles(scene)
		# FP-11b/FP-12b/FP-13b/FP-14b: the Ember Waste, City of Echoes, Rift and Heart props follow the environment
		# standard's 5k (ASSET_STANDARDS §1)
		var budget := 20000 if BIG.has(p) else (5000 if p.begins_with("Waste_") or p.begins_with("Echo_") or p.begins_with("Rift_")
			or p.begins_with("Heart_") else 3000)
		runner.check(tris > 0 and tris <= budget, "%s triangles %d <= %d" % [p, tris, budget])
		scene.free()
		runner.check(not FileAccess.file_exists(ENV + "ENV_%s_T_stone_0_C.png" % p), "%s has no extracted per-model textures" % p)
		var imp := FileAccess.get_file_as_string(ENV + "ENV_%s.glb.import" % p)
		runner.check(imp.contains("kit_post_import.gd"), "%s imports through kit_post_import" % p)
		runner.check(ResourceLoader.exists(StaticBatcher.BAKED % ("ENV_" + p)), "%s has a baked flat mesh" % p)


func test_material_library_is_complete_with_mipmaps() -> void:
	var mats := 0
	for f in DirAccess.get_files_at(LIB):
		if not f.ends_with(".tres"):
			continue
		mats += 1
		var m := load(LIB + f) as StandardMaterial3D
		runner.check(m != null and m.resource_name == f.get_basename(), "library material " + f)
		if m == null:
			continue
		for t: Texture2D in [m.albedo_texture, m.normal_texture]:
			if t != null:
				runner.check(t.resource_path.begins_with(LIB), "%s texture lives in the library" % f)
				runner.check(t.get_image().has_mipmaps(), "%s texture %s has mipmaps" % [f, t.resource_path.get_file()])
		if m.albedo_texture != null:
			runner.check(m.normal_enabled and m.normal_texture != null, "%s has a normal map" % f)
	runner.check(mats >= 28, "material library has %d materials" % mats)
	for f in DirAccess.get_files_at("res://assets/environment/ground/"):
		if f.ends_with(".png"):
			var t: Texture2D = load("res://assets/environment/ground/" + f)
			runner.check(t.get_image().has_mipmaps(), "ground texture %s has mipmaps" % f)


func test_catalog_colliders_block_where_the_piece_stands() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	# a house blocks its footprint; the gatehouse blocks its towers but not the passage
	var house := a.kit_prop("Village_House_Small", Vector3(0, 0, 0))
	var gate := a.kit_prop("Fort_Gatehouse", Vector3(40, 0, 0))
	var breach := a.kit_prop("Fort_Wall_Breach", Vector3(80, 0, 0))
	runner.check(house.is_in_group("occluder"), "a house fades for the camera")
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(hits.call(Vector3(0, 1, 0)), "house blocks its centre")
	runner.check(not hits.call(Vector3(0, 1, 4)), "house does not block 4 m in front")
	runner.check(hits.call(Vector3(40 - 4.9, 1, 0)) and hits.call(Vector3(40 + 4.9, 1, 0)), "gatehouse towers block")
	runner.check(not hits.call(Vector3(40, 1, 0)), "gatehouse passage is open")
	runner.check(not hits.call(Vector3(80, 1, 0)), "the rampart breach can be walked through")
	runner.check(hits.call(Vector3(80 - 2.6, 1, 0)), "the rampart beside the breach blocks")
	# rotated pieces rotate their shapes
	var tower := a.kit_prop("Fort_Gatehouse", Vector3(0, 0, 60), PI / 2)
	for i in 3:
		await runner.get_tree().physics_frame
	runner.check(hits.call(Vector3(0, 1, 60 + 4.9)) and not hits.call(Vector3(0, 1, 60)), "rotated gatehouse keeps its passage")
	runner.check(tower != null and gate != null and breach != null, "kit props built")
	# VS-01c hub pieces: the chapel can be entered through its door; the apse (rotated shapes) closes the
	# nave; the smithy is open at the front and solid at the hearth
	a.kit_prop("Village_Chapel_Ruin", Vector3(0, 0, 120))
	a.kit_prop("Village_Smithy", Vector3(40, 0, 120))
	for i in 3:
		await runner.get_tree().physics_frame
	runner.check(not hits.call(Vector3(0, 1, 126.4)) and not hits.call(Vector3(0, 1, 120)), "chapel door and nave are open")
	runner.check(hits.call(Vector3(0, 1, 120 - 8.9)) and hits.call(Vector3(3.9, 1, 120)), "chapel apse and side wall block")
	runner.check(not hits.call(Vector3(40.25, 1, 121.6)) and hits.call(Vector3(41.45, 0.5, 118.75)), "smithy open at the front, hearth solid")
	# the layout marker takes the same defaults
	var lp := LayoutProp.new()
	lp.env_name = "Nature_Cliff_A"
	lp.collider = LayoutProp.Collider.AUTO
	runner.check(lp.collider_dict() == KitCatalog.collider("Nature_Cliff_A") and lp.fades(), "LayoutProp AUTO uses the catalog")
	lp.free()
	await _cleanup()
