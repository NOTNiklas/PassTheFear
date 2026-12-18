extends Node
## QA-02: renders the loading-screen backdrop of an area (assets/ui/loading/<area>.jpg): a low, wide
## perspective still across the area from its default spawn (player, HUD and labels hidden).
##   AREA=fields OUT=assets/ui/loading xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/loading_art.tscn
## VIEW="dx,dy,dz>lx,ly,lz" overrides the camera offset and look-at offset from the spawn (default
## "10,7.5,10>-4,0,-4": from the south-east, looking north-west like the game camera, but lower).
## SPAWN picks another spawn. Writes "<area>.jpg" (quality 88). Uses save slot 92 and removes it.

const SLOT := 92


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := OS.get_environment("OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://loading_art")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var area_id := OS.get_environment("AREA") if OS.get_environment("AREA") != "" else "hub"
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Shots")
	get_window().size = Vector2i(1600, 900)
	var area := (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate() as AreaBase
	get_tree().root.add_child(area)
	for i in 20:
		await get_tree().process_frame
	if area.ui != null:
		area.ui.visible = false
	for n in area.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false
	area.player.visible = false
	area.player.process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_tree().get_nodes_in_group("enemy"):  # no fights, life bars or telegraphs in the still
		(e as Node).queue_free()
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is Telegraph:
			n.queue_free()
	var sp := OS.get_environment("SPAWN") if OS.get_environment("SPAWN") != "" else "default"
	var at: Vector3 = area.to_global(area.spawns.get(sp, area.spawns.values()[0]))
	var view := OS.get_environment("VIEW") if OS.get_environment("VIEW") != "" else "10,7.5,10>-4,0,-4"
	var parts := view.split(">")
	var a := parts[0].split(",")
	var b := parts[1].split(",")
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.far = 500.0
	area.add_child(cam)
	cam.global_position = at + Vector3(float(a[0]), float(a[1]), float(a[2]))
	cam.look_at(at + Vector3(float(b[0]), float(b[1]) + 1.0, float(b[2])))
	cam.make_current()
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(area_id + ".jpg")
	img.save_jpg(path, 0.88)
	print("SHOT ", path)
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	get_tree().quit(0)
