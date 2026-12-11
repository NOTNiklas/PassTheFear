extends Node
## Moves the driver under the root so it survives scene changes.


func _ready() -> void:
	var d := Node.new()
	var which := "res://tests/integration/smoke_driver.gd"
	if OS.get_environment("INPUT_TEST") != "":
		which = "res://tests/integration/input_driver.gd"
	elif OS.get_environment("PERF") != "":
		which = "res://tests/performance/perf_driver.gd"
	elif OS.get_environment("LOOP") != "":
		which = "res://tests/integration/loop_driver.gd"
	elif OS.get_environment("BALANCE") != "":
		which = "res://tests/integration/balance_driver.gd"
	var sc := load(which) as GDScript
	if sc == null or not sc.can_instantiate():
		push_error("driver failed to compile: " + which)
		get_tree().quit(2)
		return
	d.set_script(sc)
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(d)
