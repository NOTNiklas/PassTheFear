extends SceneTree
## Renders GLBs side by side for a visual check (needs a display; see TESTING.md).
## Usage: godot --path . --rendering-driver opengl3 -s tools/asset_preview.gd -- out.png clip res://a.glb [res://b.glb ...]
## Each model plays `clip` and is frozen at 40 % of it; models face the camera (+Z).

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var clip := args[1]
	var paths := args.slice(2)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.22, 0.22, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var cam := Camera3D.new()
	var zoom := OS.get_environment("PREVIEW_ZOOM") == "1"
	var span := 1.6 * paths.size()
	root.add_child(cam)
	if zoom:
		cam.look_at_from_position(Vector3(0.3, 1.5, 1.6), Vector3(0, 1.1, 0))
	else:
		cam.look_at_from_position(Vector3(0, 1.4, 1.0 + span), Vector3(0, 0.9, 0))
	for i in paths.size():
		var inst: Node3D
		if "@" in paths[i]:  # target@fallback: goes through CharacterVisual + AssetRegistry
			var parts: PackedStringArray = paths[i].split("@")
			var vis := CharacterVisual.new()
			root.add_child(vis)
			vis.load_model(parts[1], 1.0, parts[0])
			inst = vis
		else:
			inst = (load(paths[i]) as PackedScene).instantiate() as Node3D
			root.add_child(inst)
		inst.position.x = (i - (paths.size() - 1) * 0.5) * 1.6
		var players := inst.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			var ap := players[0] as AnimationPlayer
			if ap.has_animation(clip):
				ap.play(clip)
				ap.seek(ap.get_animation(clip).length * 0.4, true)
				ap.pause()
	for _i in 8:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
