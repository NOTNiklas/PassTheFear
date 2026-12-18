extends Node
## QA-02: rendered review stills of the launch flow and the area loading screen, as the game runs them.
##   OUT=/tmp/launch xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/launch_shots.tscn
## Shots: boot_card (studio card fully in), boot_handoff (cross-fade into the menu), menu, loading_<area>
## (mid-load) and arrived_<area>. AREA picks the area (default fields). MODE=icon instead writes the
## window icon (assets/ui/brand/icon.png, 256 px) and a 1024 px crest (crest_1024.png) to OUT.
## Uses save slot 91 and removes it afterwards.

const SLOT := 91
var out_dir := ""


func _ready() -> void:
	out_dir = OS.get_environment("OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://launch_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	get_window().size = Vector2i(1600, 900)
	if OS.get_environment("MODE") == "icon":
		_icons.call_deferred()
		return
	if not has_meta("driver"):  # the scene root dies at the first scene change: run from a root child
		var d := Node.new()
		d.set_script(get_script())
		d.set_meta("driver", true)
		get_tree().root.add_child.call_deferred(d)
		return
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.save_slot = SLOT
	get_tree().change_scene_to_file("res://scenes/boot/boot.tscn")
	await _wait(2.2)
	await _save("boot_card.png")
	while not (get_tree().current_scene is Control and get_tree().current_scene.name != "Boot"):
		await get_tree().process_frame
	await _wait(0.25)
	await _save("boot_handoff.png")
	await _wait(1.5)
	await _save("menu.png")
	var area_id := OS.get_environment("AREA") if OS.get_environment("AREA") != "" else "fields"
	GameState.new_character("warden", "Shots")
	SceneRouter.go_to_area(area_id, "default")
	await _wait(0.75)
	await _save("loading_%s.png" % area_id)
	await EventBus.area_entered
	await _wait(1.0)
	await _save("arrived_%s.png" % area_id)
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	get_tree().quit(0)


func _icons() -> void:
	for spec in [[256, "icon.png"], [1024, "crest_1024.png"]]:
		var px: int = spec[0]
		var vp := SubViewport.new()
		vp.size = Vector2i(px, px)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var crest := CovenantCrest.new()
		crest.flicker = false
		crest.backdrop = true
		crest.glow = 0.6
		crest.size = Vector2(px, px)
		vp.add_child(crest)
		add_child(vp)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(out_dir.path_join(str(spec[1])))
		print("SHOT ", out_dir.path_join(str(spec[1])))
		vp.queue_free()
	get_tree().quit(0)


func _wait(sec: float) -> void:
	var until := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	img.save_png(path)
	print("SHOT ", path)
