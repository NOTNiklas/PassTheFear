@tool
extends EditorScenePostImport
## VS-01k: environment kit GLBs share one material library instead of carrying their own textures.
## Every surface material named "AM_<Name>" (the Blender material name) is replaced by
## res://assets/environment/materials/AM_<Name>.tres, written by blender/environment/build_ashmark_kit.py.
## The kit script exports GLBs without images and sets this script in each GLB's .import file, so a
## texture exists once on disk and in memory, and every piece that uses it draws with the same material.

const LIB := "res://assets/environment/materials/%s.tres"


func _post_import(scene: Node) -> Object:
	var swapped := 0
	var missing: Array = []
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m == null or not m.resource_name.begins_with("AM_"):
				continue
			var path := LIB % m.resource_name
			if ResourceLoader.exists(path):
				mesh.surface_set_material(i, load(path))
				swapped += 1
			elif not missing.has(m.resource_name):
				missing.append(m.resource_name)
	if not missing.is_empty():
		push_warning("kit_post_import %s: no library material for %s" % [get_source_file(), str(missing)])
	return scene
