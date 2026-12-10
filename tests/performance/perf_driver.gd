extends Node
## Performance probe: loads each area, lets it settle, then samples frame/process/physics
## times, draw calls and object counts for a few seconds. Run with PERF=1.
## Values are compared with documentation/architecture/PERFORMANCE_BUDGETS.md. Over-budget
## values print WARN; enforcement (non-zero exit) starts with the Day 20 spike review.

const BUDGETS := {
	"process_ms": 6.0, "physics_ms": 8.0, "draw_calls": 2000.0, "nodes": 5000.0, "enemies": 60.0,
	"enemy_ai_ms": 2.0,
}

var warnings := 0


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
		Enemy.profiling = true
		Enemy.profile_usec = 0
		var pf0 := Engine.get_physics_frames()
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
		var ai_ms := Enemy.profile_usec / 1000.0 / maxf(1.0, float(Engine.get_physics_frames() - pf0))
		Enemy.profiling = false
		_budget(area, "enemy_ai_ms", ai_ms)
		var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_budget(area, "process_ms", proc / frames * 1000.0)
		_budget(area, "physics_ms", phys / frames * 1000.0)
		if draw_calls > 0.0:  # headless runs do not render
			_budget(area, "draw_calls", draw_calls)
		_budget(area, "nodes", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_budget(area, "enemies", get_tree().get_nodes_in_group("enemy").size())
		print("PERF %-7s enemy AI %.3f ms per physics frame (%d enemies)" % [area, ai_ms,
			get_tree().get_nodes_in_group("enemy").size()])
		print("PERF %-7s fps %5.1f  worst_frame %5.1f ms  process %5.2f ms  physics %5.2f ms  draw_calls %4d  objects %5d  nodes %4d  enemies %d" % [
			area, frames / secs, worst, proc / frames * 1000.0, phys / frames * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			get_tree().get_nodes_in_group("enemy").size()])
	print("PERF RESULT: %d budget warnings" % warnings)
	get_tree().quit(0)


func _budget(area: String, key: String, value: float) -> void:
	var limit: float = BUDGETS[key]
	var ok := value <= limit
	if not ok:
		warnings += 1
	print("BUDGET %-7s %-11s %8.2f / %8.2f  %s" % [area, key, value, limit, "PASS" if ok else "WARN"])
