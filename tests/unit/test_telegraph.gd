extends RefCounted
## QA-03: shader telegraphs – palette, shapes, progress/resolve timing, cancel, FX quality, migration.

var runner

const TYPES := ["physical", "fire", "cold", "lightning", "chaos"]


func _spawn(shape: String, dur: float, params: Dictionary) -> Telegraph:
	return Telegraph.spawn(runner, Vector3.ZERO, Vector3.FORWARD, shape, dur, params)


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().process_frame


func test_palette_one_hue_per_damage_type() -> void:
	for a in TYPES:
		runner.check(Telegraph.PALETTE.has(a), "palette has %s" % a)
		for b in TYPES:
			if a < b:
				var ca := Telegraph.color_for(a)
				var cb := Telegraph.color_for(b)
				var dist := Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length()
				runner.check(dist > 0.25, "%s and %s read apart (%.2f)" % [a, b, dist])
	runner.check(Telegraph.color_for("nonsense") == Telegraph.color_for("physical"), "unknown type → physical")
	var t := _spawn("circle", 5.0, {"damage_type": "cold"})
	runner.check(t.tint() == Telegraph.color_for("cold"), "damage_type picks the tint")
	runner.check(t.material().get_shader_parameter("tint") == Telegraph.color_for("cold"), "tint reaches the shader")
	t.free()
	var al := _spawn("circle", 5.0, {"damage_type": "fire", "ally": true})
	runner.check(al.tint() == Telegraph.PALETTE["ally"], "ally telegraphs draw green")
	al.free()
	var legacy := _spawn("circle", 5.0, {"color": Color(0.1, 0.2, 0.9, 0.5)})
	runner.check(legacy.tint().is_equal_approx(Color(0.1, 0.2, 0.9, 1.0)), "legacy colour still works")
	legacy.free()


func test_shapes_contain() -> void:
	var c := _spawn("circle", 5.0, {"radius": 2.0})
	runner.check(c.contains(Vector3(1.9, 0, 0)) and not c.contains(Vector3(2.3, 0, 0)), "circle")
	runner.check(c.contains(Vector3(2.3, 0, 0), 0.4), "circle pad")
	c.free()
	var r := _spawn("ring", 5.0, {"radius": 3.0, "inner_radius": 1.5})
	runner.check(r.contains(Vector3(0, 0, 2.2)) and not r.contains(Vector3(0, 0, 0.5)) and not r.contains(Vector3(0, 0, 3.4)),
		"ring: band only, hole is safe")
	runner.check(int(r.material().get_shader_parameter("shape")) == 1, "ring shader id")
	r.free()
	var dr := _spawn("ring", 5.0, {"radius": 4.0})
	runner.check(is_equal_approx(dr.inner_radius, 2.0), "ring default inner radius = half")
	dr.free()
	var k := _spawn("cone", 5.0, {"radius": 4.0, "degrees": 90.0})
	var ahead := k.global_transform.basis.z * 3.0
	runner.check(k.contains(ahead) and not k.contains(-ahead), "cone: ahead in, behind out")
	var side := k.global_transform.basis.x * 3.0
	runner.check(not k.contains(side), "cone: side out")
	k.free()
	var l := _spawn("rect", 5.0, {"length": 6.0, "width": 2.0})
	runner.check(l.shape == "line", "rect is an alias of line")
	var fwd := l.global_transform.basis.z
	runner.check(l.contains(fwd * 5.5) and not l.contains(fwd * 6.6) and not l.contains(-fwd * 0.5), "line: length")
	runner.check(not l.contains(l.global_transform.basis.x * 1.3), "line: width")
	var pm := (l.get_child(0) as MeshInstance3D).mesh as PlaneMesh
	runner.check(pm.size.y >= 6.0 and is_equal_approx(pm.center_offset.z, 3.0), "line quad covers the length")
	l.free()


func test_progress_resolve_and_free() -> void:
	var t := _spawn("circle", 0.3, {"radius": 1.0})
	var hits := [0]
	t.resolved.connect(func(_ts: Array): hits[0] += 1)
	var last := -1.0
	var monotonic := true
	var start := Time.get_ticks_msec()
	while hits[0] == 0 and Time.get_ticks_msec() - start < 3000:
		var p := t.progress()
		monotonic = monotonic and p >= last
		last = p
		if p > 0.0 and p < 1.0:
			runner.check(is_equal_approx(float(t.material().get_shader_parameter("progress")), p), "shader progress follows")
		runner.check(is_equal_approx(float(t.material().get_shader_parameter("progress")), p), "shader progress follows") if p > 0.0 and p < 1.0 and false else null
		await runner.get_tree().process_frame
	runner.check(hits[0] == 1, "resolved fired once")
	runner.check(monotonic, "progress only grows")
	runner.check(t.progress() == 1.0, "progress is 1 at impact")
	runner.check(float(t.material().get_shader_parameter("flash")) > 0.0, "impact flash starts")
	var wr: WeakRef = weakref(t)
	await _frames(2)
	var until := Time.get_ticks_msec() + 1500
	while wr.get_ref() != null and Time.get_ticks_msec() < until:
		await runner.get_tree().process_frame
	runner.check(wr.get_ref() == null, "telegraph frees itself after the flash")
	runner.check(hits[0] == 1, "still resolved only once")


func test_cancel_never_resolves() -> void:
	var t := _spawn("cone", 0.25, {"radius": 2.0})
	var hits := [0]
	t.resolved.connect(func(_ts: Array): hits[0] += 1)
	await _frames(2)
	t.cancel()
	var wr: WeakRef = weakref(t)
	var until := Time.get_ticks_msec() + 1500
	while wr.get_ref() != null and Time.get_ticks_msec() < until:
		await runner.get_tree().process_frame
	runner.check(hits[0] == 0, "a cancelled telegraph does not hit")
	runner.check(wr.get_ref() == null, "a cancelled telegraph frees itself")


func test_fx_quality_reaches_shader() -> void:
	var old := Vfx.quality
	for q in [0, 1, 2]:
		Vfx.set_quality(q)
		var t := _spawn("line", 5.0, {})
		runner.check(int(t.material().get_shader_parameter("detail")) == q, "detail = quality %d" % q)
		t.free()
	Vfx.set_quality(old)
	runner.check(ResourceLoader.exists("res://shaders/fx/telegraph.gdshader"), "telegraph shader exists")


## Enemy and knight-brain telegraphs name their damage type (no hand-picked colours left). Boss patterns
## are checked loosely: the legacy `color` parameter stays supported for patterns added elsewhere.
func test_callers_migrated() -> void:
	var boss_src := FileAccess.get_file_as_string("res://scripts/ai/boss.gd")
	runner.check(boss_src.contains("\"damage_type\": def.damage_type"), "boss telegraphs use the damage palette")
	for path in ["res://scripts/ai/enemy.gd", "res://scripts/ai/brains/knight_brain.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var calls := src.split("Telegraph.spawn(")
		runner.check(calls.size() > 1, "%s spawns telegraphs" % path)
		for i in range(1, calls.size()):
			var call_text := calls[i].substr(0, 260)
			var params := call_text.substr(0, call_text.find("})") + 1)
			runner.check(params.contains("damage_type") and not params.contains("\"color\""),
				"%s call %d uses damage_type" % [path.get_file(), i])
