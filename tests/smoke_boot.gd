extends Node
## Moves the driver under the root so it survives scene changes.

## Save slot used by the smoke, perf and balance drivers (Day 20). The input driver goes through the real
## menu (slot 0) and restores the player's files itself; the loop driver uses slot 9.
const TEST_SLOT := 95


func _ready() -> void:
	var d := Node.new()
	var which := "res://tests/integration/smoke_driver.gd"
	if OS.get_environment("INPUT_TEST") != "":
		which = "res://tests/integration/input_driver.gd"
	elif OS.get_environment("PERF") != "":
		which = "res://tests/performance/perf_driver.gd"
	elif OS.get_environment("REGION") == "6":
		which = "res://tests/integration/region6_driver.gd"
	elif OS.get_environment("REGION") == "5":
		which = "res://tests/integration/region5_driver.gd"
	elif OS.get_environment("REGION") == "4":
		which = "res://tests/integration/region4_driver.gd"
	elif OS.get_environment("REGION") == "3":
		which = "res://tests/integration/region3_driver.gd"
	elif OS.get_environment("REGION") == "2":
		which = "res://tests/integration/region2_driver.gd"
	elif OS.get_environment("REGION") != "":
		which = "res://tests/integration/region_driver.gd"
	elif OS.get_environment("LOOP") != "":
		which = "res://tests/integration/loop_driver.gd"
	elif OS.get_environment("BALANCE") != "":
		which = "res://tests/integration/balance_driver.gd"
	if which != "res://tests/integration/input_driver.gd":
		GameState.save_slot = TEST_SLOT  # autosaves (level up, boss kill, area change) never touch player slots
	var sc := load(which) as GDScript
	if sc == null or not sc.can_instantiate():
		push_error("driver failed to compile: " + which)
		get_tree().quit(2)
		return
	d.set_script(sc)
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(d)
