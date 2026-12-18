extends Node
## QA-03: rendered review stills of the shader telegraphs on real ground, through the game camera.
##   AREA=fields OUT=/tmp/tg xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/telegraph_gallery.tscn
## Lays out every shape and damage type round the player's default spawn (SPAWN env picks another) and
## saves "telegraphs_<area>.png" with staggered progress, "telegraphs_<area>_late.png" near impact and
## "telegraphs_<area>_flash.png" a frame after impact. FX_QUALITY=0 shows the low tier.
## Uses save slot 93 and removes it afterwards.

const SLOT := 93
var out_dir := ""
var area: AreaBase
var tele: Array[Telegraph] = []


func _ready() -> void:
	_run.call_deferred()


static func S(sx: float, sy: float) -> Vector3:
	return Vector3((sx - sy) * 0.7071, 0.0, (-sx - sy) * 0.7071)


func _run() -> void:
	out_dir = OS.get_environment("OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://telegraph_gallery")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var area_id := OS.get_environment("AREA") if OS.get_environment("AREA") != "" else "fields"
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Shots")
	get_window().size = Vector2i(1600, 900)
	area = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate() as AreaBase
	get_tree().root.add_child(area)
	await _frames(20)
	if area.ui != null:
		area.ui.visible = false
	for n in area.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false
	var sp := OS.get_environment("SPAWN") if OS.get_environment("SPAWN") != "" else "default"
	var at: Vector3 = area.to_global(area.spawns.get(sp, area.spawns.values()[0]))
	area.player.global_position = at + Vector3(0, 0.1, 0)
	area.player.velocity = Vector3.ZERO
	area.rig.snap()
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node3D).visible = false
	await _frames(6)
	var g := at.y
	# [shape, damage type, params, screen offset, screen facing]
	var specs := [
		["circle", "fire", {"radius": 2.3}, Vector2(-6.5, 2.6), Vector2(0, 1)],
		["ring", "cold", {"radius": 2.6, "inner_radius": 1.5}, Vector2(0.0, 3.6), Vector2(0, 1)],
		["cone", "chaos", {"radius": 4.2, "degrees": 100.0}, Vector2(4.0, 0.8), Vector2(1, 0.4)],
		["line", "lightning", {"length": 7.5, "width": 2.0}, Vector2(-9.5, -3.2), Vector2(1, 0)],
		["circle", "physical", {"radius": 1.7}, Vector2(1.5, -3.6), Vector2(0, 1)],
		["circle", "ally", {"radius": 1.4}, Vector2(7.2, -3.4), Vector2(0, 1)],
	]
	for i in specs.size():
		var s: Array = specs[i]
		var params: Dictionary = (s[2] as Dictionary).duplicate()
		if s[1] == "ally":
			params["ally"] = true
		else:
			params["damage_type"] = s[1]
		var off: Vector2 = s[3]
		var face: Vector2 = s[4]
		var pos := at + S(off.x, off.y)
		pos.y = g
		var t := Telegraph.spawn(area, pos, S(face.x, face.y), str(s[0]), 100.0, params)
		tele.append(t)
	var stagger := [0.2, 0.45, 0.65, 0.35, 0.85, 0.55]
	await _freeze(stagger)
	await _save("telegraphs_%s.png" % area_id)
	await _freeze([0.93, 0.93, 0.93, 0.93, 0.93, 0.93])
	await _save("telegraphs_%s_late.png" % area_id)
	for t in tele:  # the impact flash, frozen a few frames in
		t.material().set_shader_parameter("progress", 1.0)
		t.material().set_shader_parameter("flash", 0.7)
	await _frames(3)
	await _save("telegraphs_%s_flash.png" % area_id)
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	get_tree().quit(0)


func _freeze(ks: Array) -> void:
	for i in tele.size():
		var t := tele[i]
		t.set_process(false)
		t._t = float(ks[i]) * t.duration
		t._update_material()
	await _frames(4)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	img.save_png(path)
	print("SHOT ", path)
