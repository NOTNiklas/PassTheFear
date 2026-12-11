extends Node
## Performance probe: loads each area, lets it settle, then samples frame/process/physics
## times, draw calls and object counts for a few seconds. Run with PERF=1.
## Values are compared with documentation/architecture/PERFORMANCE_BUDGETS.md. Over-budget
## values print WARN; enforcement (non-zero exit) starts with the Day 20 spike review.

const BUDGETS := {
	"process_ms": 6.0, "physics_ms": 8.0, "draw_calls": 2000.0, "nodes": 5000.0, "enemies": 60.0,
	"enemy_ai_ms": 2.0, "vfx_live": 128.0, "particles": 1000.0,
}

var warnings := 0


func _ready() -> void:
	await get_tree().process_frame
	GameState.new_character("warrior", "Perf")
	var areas: Array = [] if OS.get_environment("PERF_ONLY") == "mem" else ["hub", "forest", "throne", "crucible"]
	if OS.get_environment("PERF_AREAS") != "":  # e.g. PERF_AREAS=hub,throne for slow rendered runs
		areas = Array(OS.get_environment("PERF_AREAS").split(","))
	var skip_rest := OS.get_environment("PERF_AREAS") != ""
	for area in areas:
		GameState.spawn_point = "default"
		get_tree().change_scene_to_file(SceneRouter.AREAS[area]["scene"])
		await get_tree().create_timer(2.0).timeout
		var p: Node3D = get_tree().current_scene.get("player")
		print("PERF %-7s static batch %s" % [area, StaticBatcher.last])
		if OS.get_environment("PERF_SHOTS") != "":  # rendered runs: one still per area, e.g. to compare STATIC_BATCH=0/1
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png(OS.get_environment("PERF_SHOTS").path_join("%s_batch%s.png" % [area, "1" if StaticBatcher.enabled else "0"]))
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
		print("PERF %-7s fps %5.1f  worst_frame %5.1f ms  process %5.2f ms  physics %5.2f ms  draw_calls %4d  primitives %7d  objects %5d  nodes %4d  enemies %d" % [
			area, frames / secs, worst, proc / frames * 1000.0, phys / frames * 1000.0,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			get_tree().get_nodes_in_group("enemy").size()])
		if area == "forest" and not skip_rest:
			await _vfx_stress(p)
	if not skip_rest:
		await _memory_cycles()
	print("PERF RESULT: %d budget warnings" % warnings)
	get_tree().quit(0)


## Day 20: memory and object counts in the hub after each of 3 full area cycles
## (hub → forest → throne → crucible → hub). Growth from cycle to cycle points to a leak.
func _memory_cycles() -> void:
	var rows: Array = []
	for cycle in 4:
		for area in ["forest", "throne", "crucible", "hub"]:
			GameState.spawn_point = "default"
			get_tree().change_scene_to_file(SceneRouter.AREAS[area]["scene"])
			await get_tree().create_timer(1.0).timeout
		for i in 10:
			await get_tree().process_frame
		var row := {
			"cycle": cycle,
			"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			# the VFX pool keeps up to Vfx.POOL_KEEP detached nodes per kind on purpose; only the rest are strays
			"pooled": Vfx.pooled(),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - Vfx.pooled(),
			"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		}
		rows.append(row)
		print("MEM cycle %d  static %.1f MB  video %.1f MB  objects %d  resources %d  nodes %d  vfx pooled %d  stray orphans %d" % [
			cycle, row["static_mb"], row["video_mb"], row["objects"], row["resources"], row["nodes"], row["pooled"], row["orphans"]])
	# cycle 0 warms caches (models, materials, pools); compare cycles 1 → 3
	var grow_obj: int = rows[3]["objects"] - rows[1]["objects"]
	var grow_mb: float = rows[3]["static_mb"] - rows[1]["static_mb"]
	print("MEM growth cycle 1→3: objects %+d  static %+.1f MB  stray orphans %d" % [grow_obj, grow_mb, rows[3]["orphans"]])
	if rows[3]["orphans"] > 0:
		Node.print_orphan_nodes()  # names the nodes that are out of the tree but not freed
	if grow_obj > 200 or grow_mb > 8.0 or rows[3]["orphans"] > 0:
		warnings += 1
		print("BUDGET memory     growth   WARN")
	else:
		print("BUDGET memory     growth   PASS")


## Day 16: heavy-combat VFX load (8 impact/crit/kill/status cues per frame for 3 s around the
## player) at the current quality tier; reports live effects, particles, pool reuse and frame cost.
func _vfx_stress(p: Node3D) -> void:
	Vfx.reset_stats()
	var ids := ["impact_physical", "impact_fire", "impact_cold", "crit", "kill", "status_freeze", "kill_elite", "status_generic"]
	var frames := 0
	var proc := 0.0
	var peak_particles := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		for i in ids.size():
			Feedback._last.clear()  # bypass cue cooldowns: this measures the renderer side
			var off := Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
			Feedback.play(ids[i], p.global_position + off, Vector3.FORWARD, Color(0.8, 0.5, 1.0))
		await get_tree().process_frame
		frames += 1
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		peak_particles = maxi(peak_particles, Vfx.live_particles(p))
	var tier: String = Vfx.QUALITY_NAMES[Vfx.quality]
	_budget("fx_" + tier.to_lower(), "vfx_live", Vfx.peak_live)
	_budget("fx_" + tier.to_lower(), "particles", peak_particles)
	_budget("fx_" + tier.to_lower(), "process_ms", proc / maxf(1.0, frames) * 1000.0)
	print("PERF fx %-6s frames %d  peak_live %d  peak_particles %d  created %d reused %d dropped %d  process %.2f ms" % [
		tier, frames, Vfx.peak_live, peak_particles, Vfx.created, Vfx.reused, Vfx.dropped, proc / maxf(1.0, frames) * 1000.0])
	# (until Day 20 this quit the run here, so the throne was never measured after Day 16)


func _budget(area: String, key: String, value: float) -> void:
	var limit: float = BUDGETS[key]
	var ok := value <= limit
	if not ok:
		warnings += 1
	print("BUDGET %-7s %-11s %8.2f / %8.2f  %s" % [area, key, value, limit, "PASS" if ok else "WARN"])
