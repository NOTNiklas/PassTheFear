class_name AssetCheck
extends RefCounted
## Asset validator (Day 15, ADR-0003 prerequisite): loads a GLB scene and measures it against the
## asset standards (documentation/asset_pipeline/ASSET_STANDARDS.md). Used by tests and by
## tools/asset_check.sh before any Meshy asset is registered.

## Budgets per asset kind (PERFORMANCE_BUDGETS.md). Heights are the model's own height in metres
## before `model_scale`; clips are the required AnimationPlayer clip names.
const STANDARDS := {
	"character": {"max_tris": 25000, "max_materials": 8, "max_texture": 2048, "height": [1.5, 2.2],
		"clips": ["Idle", "Run", "Dodge", "Attack", "Attack2", "Cast", "Hit", "Death"], "skeleton": true},
	"enemy": {"max_tris": 15000, "max_materials": 8, "max_texture": 2048, "height": [0.8, 3.0],
		"clips": ["Idle", "Run", "Attack", "Hit", "Death"], "skeleton": true},
	"boss": {"max_tris": 40000, "max_materials": 10, "max_texture": 2048, "height": [2.0, 6.0],
		"clips": ["Idle", "Run", "Attack", "Attack2", "Cast", "Hit", "Death"], "skeleton": true},
	"weapon": {"max_tris": 5000, "max_materials": 3, "max_texture": 1024, "height": [0.3, 2.5],
		"clips": [], "skeleton": false},
	## A-10: town NPCs stand still and talk; small cast, close camera, so enemy-level budget.
	"npc": {"max_tris": 15000, "max_materials": 8, "max_texture": 2048, "height": [1.4, 2.2],
		"clips": ["Idle", "Talk"], "skeleton": true},
	"environment": {"max_tris": 5000, "max_materials": 6, "max_texture": 2048, "height": [0.05, 12.0],
		"clips": [], "skeleton": false},
}
const LOD_TRIS := 1000  # meshes above this need generated LODs


## Measures a GLB: height/size (metres), tris, materials, max texture size, bones, clips, LOD flag.
static func inspect(path: String) -> Dictionary:
	var out := {"path": path, "ok": false}
	var packed := load(path) as PackedScene
	if packed == null:
		out["error"] = "cannot load"
		return out
	var root := packed.instantiate() as Node3D
	var tris := 0
	var mats := {}
	var max_tex := 0
	var aabb := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for si in m.mesh.get_surface_count():
			var arrays := m.mesh.surface_get_arrays(si)
			var idx = arrays[Mesh.ARRAY_INDEX]
			var verts = arrays[Mesh.ARRAY_VERTEX]
			tris += (idx.size() if idx != null and idx.size() > 0 else verts.size()) / 3
			var mat: Material = m.get_active_material(si)
			if mat != null:
				mats[mat.get_instance_id()] = true
				if mat is BaseMaterial3D:
					for tex in [mat.albedo_texture, mat.normal_texture, mat.roughness_texture, mat.metallic_texture]:
						if tex != null:
							max_tex = maxi(max_tex, maxi(tex.get_width(), tex.get_height()))
		var box := _global_xform(m, root) * m.mesh.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	var bones := 0
	for sk in root.find_children("*", "Skeleton3D", true, false):
		bones += (sk as Skeleton3D).get_bone_count()
	var clips: Array = []
	for ap in root.find_children("*", "AnimationPlayer", true, false):
		for n in (ap as AnimationPlayer).get_animation_list():
			clips.append(str(n))
	out.merge({"ok": true, "tris": tris, "materials": mats.size(), "max_texture": max_tex, "bones": bones,
		"clips": clips, "height": aabb.size.y, "size": aabb.size, "lods": _lods_enabled(path)}, true)
	root.free()
	return out


static func _global_xform(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## Godot generates mesh LODs at import when `meshes/generate_lods=true` in the .import file.
static func _lods_enabled(path: String) -> bool:
	var cf := ConfigFile.new()
	if cf.load(path + ".import") != OK:
		return false
	return bool(cf.get_value("params", "meshes/generate_lods", false))


## Problems of a measured asset against the standards of `kind` (empty array = passes).
static func problems(report: Dictionary, kind: String) -> PackedStringArray:
	var out: PackedStringArray = []
	if not report.get("ok", false):
		out.append("cannot load: %s" % report.get("error", "?"))
		return out
	var std: Dictionary = STANDARDS[kind]
	if int(report["tris"]) > int(std["max_tris"]):
		out.append("tris %d > %d" % [report["tris"], std["max_tris"]])
	if int(report["materials"]) > int(std["max_materials"]):
		out.append("materials %d > %d" % [report["materials"], std["max_materials"]])
	if int(report["max_texture"]) > int(std["max_texture"]):
		out.append("texture %d px > %d" % [report["max_texture"], std["max_texture"]])
	var h: Array = std["height"]
	if float(report["height"]) < float(h[0]) or float(report["height"]) > float(h[1]):
		out.append("height %.2f m outside %.2f–%.2f" % [report["height"], h[0], h[1]])
	if bool(std["skeleton"]) and int(report["bones"]) == 0:
		out.append("no skeleton")
	for c in std["clips"]:
		if not (report["clips"] as Array).has(c):
			out.append("missing clip %s" % c)
	if int(report["tris"]) > LOD_TRIS and not bool(report["lods"]):
		out.append("LOD generation disabled")
	return out


static func summary(report: Dictionary) -> String:
	if not report.get("ok", false):
		return "%s: %s" % [report["path"], report.get("error", "?")]
	return "%s: %.2f m, %d tris, %d mats, tex %d, %d bones, %d clips, LOD %s" % [report["path"],
		report["height"], report["tris"], report["materials"], report["max_texture"], report["bones"],
		(report["clips"] as Array).size(), "on" if report["lods"] else "off"]
