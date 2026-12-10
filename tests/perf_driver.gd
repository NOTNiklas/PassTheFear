extends Node
## Performance probe: loads each area, lets it settle, then samples frame/process/physics
## times, draw calls and object counts for a few seconds. Run with PERF=1.


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_character("warrior", "Perf")
	for area in ["hub", "forest", "throne"]:
		GameState.spawn_point = "default"
		get_tree().change_scene_to_file(SceneRouter.AREAS[area]["scene"])
		await get_tree().create_timer(2.0).timeout
		var p: Node3D = get_tree().current_scene.get("player")
		if area == "forest":
			p.global_position = Vector3(0, 0.1, 30)  # in view of several packs
		var frames := 0
		var proc := 0.0
		var phys := 0.0
		var worst := 0.0
		var t0 := Time.get_ticks_msec()
		var last := t0
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().process_frame
			frames += 1
			var now := Time.get_ticks_msec()
			worst = maxf(worst, float(now - last))
			last = now
			proc += Performance.get_monitor(Performance.TIME_PROCESS)
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		var secs := (Time.get_ticks_msec() - t0) / 1000.0
		print("PERF %-7s fps %5.1f  worst_frame %5.1f ms  process %5.2f ms  physics %5.2f ms  draw_calls %4d  objects %5d  nodes %4d  enemies %d" % [
			area, frames / secs, worst, proc / frames * 1000.0, phys / frames * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			get_tree().get_nodes_in_group("enemy").size()])
	get_tree().quit(0)
