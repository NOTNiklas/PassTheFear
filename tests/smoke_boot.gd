extends Node
## Moves the driver under the root so it survives scene changes.


func _ready() -> void:
	var d := Node.new()
	d.set_script(load("res://tests/smoke_driver.gd"))
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(d)
