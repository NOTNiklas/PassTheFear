extends Node
## VS-01c: rendered review stills of a whole area, as the game builds it (layout, batching, lights).
##   AREA=hub OUT=/tmp/shots xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/area_shots.tscn
## (a scene, not `-s`, so the autoloads exist)
## Shots: "top.png" (orthographic, straight down, screen-up = the game's screen-up, `TOP` metres across,
## default 90) and one game-camera still per point of interest: every NPC, service, shrine, waypoint,
## portal and door, plus every spawn point. POINTS="x,z;x,z" adds world positions; ONLY="top" or
## ONLY="game" limits the set. The HUD is hidden. DIST sets the camera distance (default the game's 17 m).
## CINE="x,y,z>tx,ty,tz;..." renders free perspective stills ("cine_<n>.png", FOV env, default 50) with
## the player hidden – used for the title screen backdrop (assets/ui/title/).
## Uses save slot 94 and removes it afterwards.

const SLOT := 94
var out_dir := ""
var area: AreaBase


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out_dir = OS.get_environment("OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://area_shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var area_id := OS.get_environment("AREA") if OS.get_environment("AREA") != "" else "hub"
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Shots")
	get_window().size = Vector2i(1600, 900)
	area = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate() as AreaBase
	get_tree().root.add_child(area)
	await _frames(20)
	if area.ui != null:
		area.ui.visible = false
	for n in area.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = OS.get_environment("LABELS") == "1"
	var only := OS.get_environment("ONLY")
	if OS.get_environment("CINE") != "":
		await _cine(OS.get_environment("CINE"))
		only = "none"
	if only != "game" and only != "none":
		await _top(float(OS.get_environment("TOP")) if OS.get_environment("TOP") != "" else 90.0)
	if only != "top" and only != "none":
		await _game_shots()
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	img.save_png(path)
	print("SHOT ", path)


func _top(size: float) -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size * 9.0 / 16.0  # vertical extent; the width is `size`
	cam.far = 400.0
	area.add_child(cam)
	cam.rotation_degrees = Vector3(-90, 45, 0)
	cam.global_position = Vector3(0, 120, 0)
	cam.make_current()
	await _frames(8)
	await _save("top.png")
	cam.queue_free()
	area.rig.camera.make_current()


func _cine(spec: String) -> void:
	area.player.visible = false
	var cam := Camera3D.new()
	cam.fov = float(OS.get_environment("FOV")) if OS.get_environment("FOV") != "" else 50.0
	cam.far = 500.0
	area.add_child(cam)
	cam.make_current()
	var i := 0
	for shot in spec.split(";", false):
		var parts := shot.split(">")
		var a := parts[0].split(",")
		var b := parts[1].split(",")
		cam.global_position = Vector3(float(a[0]), float(a[1]), float(a[2]))
		cam.look_at(Vector3(float(b[0]), float(b[1]), float(b[2])))
		await _frames(10)
		await _save("cine_%d.png" % i)
		i += 1
	cam.queue_free()
	area.player.visible = true
	area.rig.camera.make_current()


func _game_shots() -> void:
	var points: Array = []
	for n in area.props.get_children():
		if n is Interactable:
			points.append([str((n as Interactable).kind) + "_" + str(n.get("npc_id") if n.get("npc_id") else n.get("target_area")), (n as Node3D).global_position])
		elif n is Door:
			points.append(["door", (n as Node3D).global_position])
	for k in area.spawns:
		points.append(["spawn_" + str(k), area.to_global(area.spawns[k])])
	for s in OS.get_environment("POINTS").split(";", false):
		var xz := s.split(",")
		points.append(["point_%s_%s" % [xz[0], xz[1]], Vector3(float(xz[0]), 0, float(xz[1]))])
	if OS.get_environment("DIST") != "":
		area.rig.set_distance(float(OS.get_environment("DIST")))
	var seen := {}
	for pt in points:
		var name: String = str(pt[0]).replace("<null>", "").replace("/", "_")
		if seen.has(name):
			name += "_%d" % seen[name]
		seen[name] = seen.get(name, 0) + 1
		area.player.global_position = pt[1] + Vector3(0, 0.1, 0)
		area.player.velocity = Vector3.ZERO
		area.rig.snap()
		await _frames(12)
		await _save("%s.png" % name)
