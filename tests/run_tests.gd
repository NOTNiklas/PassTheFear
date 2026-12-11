extends Node
## Headless test runner:  godot --headless --path . res://tests/run_tests.tscn
## 1) compiles every script in the project (reports parse errors with file:line)
## 2) runs every tests/test_*.gd (methods named test_*), prints PASS/FAIL, exits with code.
## TEST_FILTER=a,b runs only the test files whose name contains one of the substrings (the compile
## check always covers every script). Example: TEST_FILTER=ashmark_kit,region tools/run_tests.sh

var failures := 0
var passes := 0
var _current := ""


func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(func():
		print("RESULT: TIMEOUT")
		get_tree().quit(2))
	await get_tree().process_frame
	SaveManager.autosave_enabled = false  # tests level up and kill bosses; never touch the player's slots
	var scripts := _find("res://", ".gd")
	var broken := 0
	for path in scripts:
		if path.begins_with("res://.") or path.begins_with("res://addons"):
			continue
		var s = load(path)
		if s == null or (s is GDScript and not s.can_instantiate() and not _is_static_only(path)):
			print("COMPILE FAIL: ", path)
			broken += 1
	print("compiled %d scripts, %d broken" % [scripts.size(), broken])
	failures += broken
	var filters := OS.get_environment("TEST_FILTER").split(",", false)
	for path in _find("res://tests", ".gd"):
		if not path.get_file().begins_with("test_"):
			continue
		if not filters.is_empty() and not Array(filters).any(func(f: String) -> bool: return path.get_file().contains(f)):
			continue
		var script = load(path)
		if script == null or not script.can_instantiate():
			continue
		var t = script.new()
		for m in t.get_method_list():
			var mname: String = m["name"]
			if mname.begins_with("test_"):
				_current = path.get_file() + "::" + mname
				t.set("runner", self)
				var before := failures
				await t.call(mname)
				if failures == before:
					passes += 1
					print("PASS ", _current)
		if t is Node:
			t.queue_free()
	print("RESULT: %d passed, %d failed" % [passes, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _is_static_only(_path: String) -> bool:
	return false


func check(cond: bool, msg: String = "") -> void:
	if not cond:
		failures += 1
		print("FAIL ", _current, ": ", msg)


## Pure comparison for use inside check(). A bare `runner.near(...)` statement asserts nothing;
## use expect_near() for that (Day 13 fix: 59 bare calls had silently passed).
func near(a: float, b: float, eps: float = 0.01) -> bool:
	return abs(a - b) <= eps


## Records a failure when |a - b| > eps.
func expect_near(a: float, b: float, eps: float = 0.01, msg: String = "") -> void:
	check(abs(a - b) <= eps, "%s expected %.4f got %.4f" % [msg, b, a])


func _find(root: String, ext: String) -> Array:
	var out := []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(ext):
			out.append(root.path_join(f))
	for d in dir.get_directories():
		if d.begins_with("."):
			continue
		out += _find(root.path_join(d), ext)
	return out
