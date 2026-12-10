extends Node
## Moves the driver under the root so it survives scene changes.


func _ready() -> void:
	var d := Node.new()
	var which := "res://tests/input_driver.gd" if OS.get_environment("INPUT_TEST") != "" else "res://tests/smoke_driver.gd"
	d.set_script(load(which))
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(d)
