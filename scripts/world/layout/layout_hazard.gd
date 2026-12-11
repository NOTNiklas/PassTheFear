@tool
class_name LayoutHazard
extends LayoutNode
## VS-01s: burning ground (Hazard). Round (`size.x` = diameter) or a rectangle turned by the node's
## Y rotation. Damage scales with the area level; `off_flag` puts it out for good.

@export var circle := true:
	set(v):
		circle = v
		refresh_preview()
@export var size := Vector2(4, 4):
	set(v):
		size = v
		refresh_preview()
@export var off_flag := ""


func apply(area: AreaBase) -> Hazard:
	return area.hazard(area.to_local(global_position), size, circle, off_flag, rotation.y)


func _build_preview(root: Node3D) -> void:
	if circle:
		LayoutNode.preview_disc(root, size.x * 0.5, Color(1.0, 0.35, 0.1, 0.4))
	else:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = size
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.35, 0.1, 0.4)
		mi.material_override = m
		mi.position.y = 0.05
		root.add_child(mi)
	LayoutNode.preview_label(root, "burning ground" + (" (off: %s)" % off_flag if off_flag != "" else ""),
		Color(1.0, 0.5, 0.2), 1.2)
