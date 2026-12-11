extends SceneTree
## Region characters (chars): renders one model in several clips side by side under the Ashmark light,
## for the visual check of generated characters (ASSET_STANDARDS §3). Needs a rendered run (Xvfb):
##   xvfb-run -a -s "-screen 0 1600x900x24" .tools/godot --rendering-driver opengl3 --path . \
##     -s res://tools/preview/clip_sheet.gd -- out.png <model> Idle@0.3 Attack@0.45 Death@1.0 ...
## <model>: a GLB path, or "target@fallback" to go through CharacterVisual and AssetRegistry (with the
## registry attachments, e.g. weapons). Each clip is frozen at the given fraction of its length.
## Env: VIEW=front|game (default front; the models turn YAW degrees, default 25), SIZE=WxH (default 1600x700),
##      SPACING=<m> between models (default: model width + 0.6).

var GAME_VIEW := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(-55.0)).rotated(Vector3.UP, deg_to_rad(45.0))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		print("usage: -- out.png <model|target@fallback> Clip@fraction ...")
		quit(2)
		return
	var size_env := OS.get_environment("SIZE")
	var size := Vector2i(1600, 700)
	if size_env != "":
		var p := size_env.split("x")
		size = Vector2i(int(p[0]), int(p[1]))
	get_root().size = size
	await process_frame
	var root := Node3D.new()
	get_root().add_child(root)
	_stage(root)
	var clips := args.slice(2)
	var models: Array[Node3D] = []
	var height := 0.0
	var width := 0.0
	for i in clips.size():
		var inst := _instance(args[1], root)
		models.append(inst)
		var aabb := _bounds(inst)
		height = maxf(height, aabb.size.y)
		width = maxf(width, maxf(aabb.size.x, aabb.size.z))
	var spacing := float(OS.get_environment("SPACING")) if OS.get_environment("SPACING") != "" else width * 0.75 + 0.6
	for i in models.size():
		var spec: PackedStringArray = str(clips[i]).split("@")
		var clip := spec[0]
		var at := float(spec[1]) if spec.size() > 1 else 0.4
		models[i].position.x = (i - (models.size() - 1) * 0.5) * spacing
		models[i].rotation.y = deg_to_rad(float(OS.get_environment("YAW")) if OS.get_environment("YAW") != "" else 25.0)
		_pose(models[i], clip, at)
		var label := Label3D.new()
		label.text = clip
		label.font_size = 48
		label.pixel_size = 0.004 * maxf(height, 1.6) / 1.8
		label.outline_size = 10
		label.modulate = Color(0.95, 0.85, 0.65)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(models[i].position.x, height * 1.08, 0.0)
		root.add_child(label)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 30.0
	var span := spacing * models.size()
	var vp := get_root().get_visible_rect().size
	var aspect := vp.x / vp.y
	var dist := maxf(height * 1.4, span / aspect * 1.1) / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	var target := Vector3(0, height * 0.52, 0)
	var view := OS.get_environment("VIEW")
	var dir := Vector3(0, 0.12, 1).normalized()
	if view == "game":
		dir = GAME_VIEW
	cam.look_at_from_position(target + dir * dist, target)
	for _i in 10:
		await process_frame
	get_root().get_texture().get_image().save_png(args[0])
	print("saved ", args[0])
	quit(0)


func _stage(root: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.045, 0.045)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.39, 0.44)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_hdr_threshold = 1.4
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 160, 0)
	rim.light_color = Color(0.55, 0.62, 0.8)
	rim.light_energy = 0.7
	root.add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.13)
	mat.roughness = 1.0
	floor_mesh.material_override = mat
	root.add_child(floor_mesh)


func _instance(spec: String, root: Node3D) -> Node3D:
	if "@" in spec:  # target@fallback: CharacterVisual + AssetRegistry (attachments included)
		var parts := spec.split("@")
		var vis := CharacterVisual.new()
		root.add_child(vis)
		vis.load_model(parts[1], 1.0, parts[0])
		vis.set_process(false)
		return vis
	var inst := (load(spec) as PackedScene).instantiate() as Node3D
	root.add_child(inst)
	return inst


func _pose(inst: Node3D, clip: String, at: float) -> void:
	var players := inst.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var ap := players[0] as AnimationPlayer
	if not ap.has_animation(clip):
		push_warning("clip_sheet: no clip %s" % clip)
		return
	ap.play(clip)
	ap.seek(ap.get_animation(clip).length * clampf(at, 0.0, 1.0), true)
	ap.pause()


func _bounds(inst: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var box := m.global_transform * m.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out
