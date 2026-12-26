extends SceneTree
## VS-01k: renders environment kit pieces and ground materials with the game's lighting, for review.
## Needs a rendered run (Xvfb), e.g.:
##   GALLERY=ground OUT=/tmp/shots xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . -s res://tools/preview/kit_gallery.gd
## GALLERY: "ground" (one 16 m patch per GroundKit id, game camera) or a comma list of ENV model name
## prefixes, e.g. "Village_,Fort_" (one still per model, framed from the game's camera angle).
## OUT: output directory (default user://gallery). One PNG per shot plus a log line "SHOT <file>".
## LIGHT: "ashmark" (default; the region's look: low warm side sun, dark ambient, ash haze),
## "bloodwood" (FP-09b: RegionComposition.BLOODWOOD, models on moss), "sunken" (FP-10b:
## RegionComposition.SUNKEN, models on stone), "ember" (FP-11b: RegionComposition.WASTE, models on dune sand),
## "echoes" (FP-12b: RegionComposition.ECHOES, models on the city's setts), "rift" (FP-13b: RegionComposition.RIFT,
## models on void rock), "heart" (FP-14b: RegionComposition.HEARTDEEP, models on ash-vein stone) or "default" (AreaBase's
## spike lighting).

const ENV_DIR := "res://assets/environment/"
## Copies of RegionComposition.ASHMARK / BLOODWOOD / SUNKEN / WASTE (here EMBER) / ECHOES / RIFT / HEARTDEEP (a -s script cannot load the layout classes: they need the
## autoloads). Keep them in step.
const ASHMARK := {"background_color": Color(0.05, 0.04, 0.035), "fog_color": Color(0.16, 0.12, 0.1),
	"fog_density": 0.012, "ambient_color": Color(0.36, 0.33, 0.38), "ambient_energy": 0.5,
	"sun_color": Color(1.0, 0.8, 0.62), "sun_energy": 1.0, "sun_rotation": Vector3(-38, -50, 0)}
const BLOODWOOD := {"background_color": Color(0.03, 0.025, 0.025), "fog_color": Color(0.1, 0.11, 0.085),
	"fog_density": 0.02, "ambient_color": Color(0.32, 0.38, 0.33), "ambient_energy": 0.55,
	"sun_color": Color(1.0, 0.72, 0.66), "sun_energy": 0.9, "sun_rotation": Vector3(-46, -50, 0)}
const SUNKEN := {"background_color": Color(0.025, 0.04, 0.05), "fog_color": Color(0.08, 0.13, 0.15),
	"fog_density": 0.016, "ambient_color": Color(0.3, 0.4, 0.45), "ambient_energy": 0.55,
	"sun_color": Color(0.78, 0.9, 1.0), "sun_energy": 0.95, "sun_rotation": Vector3(-48, -50, 0)}
const EMBER := {"background_color": Color(0.06, 0.035, 0.02), "fog_color": Color(0.16, 0.1, 0.06),
	"fog_density": 0.014, "ambient_color": Color(0.4, 0.32, 0.28), "ambient_energy": 0.42,
	"sun_color": Color(1.0, 0.8, 0.58), "sun_energy": 1.0, "sun_rotation": Vector3(-44, -50, 0)}
const ECHOES := {"background_color": Color(0.03, 0.03, 0.05), "fog_color": Color(0.1, 0.1, 0.15),
	"fog_density": 0.014, "ambient_color": Color(0.34, 0.34, 0.42), "ambient_energy": 0.5,
	"sun_color": Color(0.84, 0.86, 0.96), "sun_energy": 0.85, "sun_rotation": Vector3(-40, -50, 0)}
const RIFT := {"background_color": Color(0.015, 0.015, 0.04), "fog_color": Color(0.05, 0.04, 0.11),
	"fog_density": 0.012, "ambient_color": Color(0.28, 0.28, 0.4), "ambient_energy": 0.42,
	"sun_color": Color(0.78, 0.78, 1.0), "sun_energy": 0.8, "sun_rotation": Vector3(-46, -50, 0)}
const HEARTDEEP := {"background_color": Color(0.03, 0.012, 0.008), "fog_color": Color(0.12, 0.05, 0.035),
	"fog_density": 0.014, "ambient_color": Color(0.4, 0.29, 0.25), "ambient_energy": 0.42,
	"sun_color": Color(1.0, 0.66, 0.46), "sun_energy": 0.72, "sun_rotation": Vector3(-42, -50, 0)}
## Direction from the target to the game camera (IsoCameraRig: pitch -55, yaw 45).
var GAME_VIEW := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(-55.0)).rotated(Vector3.UP, deg_to_rad(45.0))
var out_dir := ""
var root3d: Node3D
var cam: Camera3D
var floor_id := "ash"


func _initialize() -> void:
	out_dir = OS.get_environment("OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://gallery")
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame  # the root is not inside the tree during _initialize
	_stage()
	var what := OS.get_environment("GALLERY")
	if what == "calib":
		await _calib()
	elif what == "" or what == "ground":
		await _ground()
	else:
		await _models(what.split(","))
	quit(0)


func _stage() -> void:
	root3d = Node3D.new()
	get_root().add_child(root3d)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	var light := OS.get_environment("LIGHT")
	var look: Dictionary = BLOODWOOD if light == "bloodwood" else (SUNKEN if light == "sunken" else ASHMARK)
	if light == "ember":
		look = EMBER
	elif light == "echoes":
		look = ECHOES
	elif light == "rift":
		look = RIFT
	elif light == "heart":
		look = HEARTDEEP
	if light == "default":
		look = {"background_color": Color(0.03, 0.035, 0.045), "ambient_color": Color(0.42, 0.45, 0.55),
			"ambient_energy": 0.55, "fog_color": Color(0.12, 0.13, 0.16), "fog_density": 0.012,
			"sun_rotation": Vector3(-52, 35, 0), "sun_color": Color(0.75, 0.78, 0.9), "sun_energy": 0.75}
	floor_id = "moss" if light == "bloodwood" else ("stone" if light == "sunken" else "ash")
	if light == "ember":
		floor_id = "dune_sand"
	elif light == "echoes":
		floor_id = "echo_cobble"
	elif light == "rift":
		floor_id = "rift_rock"
	elif light == "heart":
		floor_id = "heart_ashvein"
	# same values as AreaBase._setup_environment / the region AreaLayout looks, so stills match the game
	e.background_color = look["background_color"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = look["ambient_color"]
	e.ambient_light_energy = look["ambient_energy"]
	e.fog_enabled = true
	e.fog_light_color = look["fog_color"]
	e.fog_density = minf(look["fog_density"], 0.012)  # the gallery frames from further away than the game
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.4
	env.environment = e
	root3d.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = look["sun_rotation"]
	sun.light_color = look["sun_color"]
	sun.light_energy = look["sun_energy"]
	sun.shadow_enabled = true
	root3d.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 42
	root3d.add_child(cam)
	cam.current = true


func _snap(file: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	var path := out_dir.path_join(file)
	img.save_png(path)
	print("SHOT ", path)


func _ground() -> void:
	var ids: Array = GroundKit.MATERIALS.keys()
	var cols := 3
	for i in ids.size():
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(15.6, 15.6)
		mi.mesh = pm
		mi.material_override = GroundKit.material(ids[i])
		mi.position = Vector3((i % cols) * 16.0, 0, (i / cols) * 16.0)
		root3d.add_child(mi)
		var label := Label3D.new()
		label.text = ids[i]
		label.font_size = 160
		label.pixel_size = 0.01
		label.rotation_degrees = Vector3(-90, 0, 0)
		label.position = mi.position + Vector3(0, 0.05, 6.5)
		root3d.add_child(label)
	# overview, then a close-up at the game's camera distance on each patch
	cam.look_at_from_position(Vector3(16, 46, 58), Vector3(16, 0, 16))
	await _snap("ground_overview.png")
	for i in ids.size():
		var c := Vector3((i % cols) * 16.0, 0, (i / cols) * 16.0)
		# the game camera: 17 m away, pitched 55 degrees down
		cam.look_at_from_position(c + GAME_VIEW * 17.0, c)
		await _snap("ground_%s.png" % ids[i])


## Same texture through StandardMaterial3D (left) and the ground shader (right): they must match.
func _calib() -> void:
	var std := StandardMaterial3D.new()
	std.albedo_texture = load(GroundKit.texture_path("ash", "C"))
	std.uv1_triplanar = true
	std.uv1_world_triplanar = true
	std.uv1_scale = Vector3.ONE / 8.0
	std.roughness = 0.95
	for i in 2:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(15.6, 15.6)
		mi.mesh = pm
		mi.material_override = std if i == 0 else GroundKit.material("ash")
		mi.position = Vector3(i * 16.0, 0, 0)
		root3d.add_child(mi)
	cam.look_at_from_position(Vector3(8, 22, 18), Vector3(8, 0, 0))
	await _snap("calib.png")


func _models(prefixes: PackedStringArray) -> void:
	var names: Array = []
	for f in DirAccess.get_files_at(ENV_DIR):
		if not (f.begins_with("ENV_") and f.ends_with(".glb")):
			continue
		var n := f.trim_prefix("ENV_").trim_suffix(".glb")
		for p in prefixes:
			if n.begins_with(p.strip_edges()):
				names.append(n)
				break
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_mi.mesh = pm
	floor_mi.material_override = GroundKit.material(floor_id)
	root3d.add_child(floor_mi)
	for n in names:
		var model: Node3D = (load(ENV_DIR + "ENV_%s.glb" % n) as PackedScene).instantiate()
		root3d.add_child(model)
		await process_frame
		var box := _bounds(model)
		var target := box.get_center()
		# frame the bounding sphere: distance = radius / sin(half fov)
		var dist := maxf(box.size.length() * 0.5 / sin(deg_to_rad(cam.fov * 0.5)) * 0.95, 4.0)
		cam.look_at_from_position(target + GAME_VIEW * dist, target)
		await _snap("%s.png" % n)
		model.free()


func _bounds(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
