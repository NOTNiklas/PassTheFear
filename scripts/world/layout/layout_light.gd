@tool
class_name LayoutLight
extends LayoutNode
## A flickering fire light. Same parameters as AreaBase.fire_light().

@export var energy := 2.0
@export var light_range := 7.0


func apply(area: AreaBase) -> void:
	area.fire_light(area.to_local(global_position), energy, light_range)


func _build_preview(root: Node3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = energy
	l.omni_range = light_range
	root.add_child(l)
