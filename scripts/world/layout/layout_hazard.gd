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
## FP-09c: burn (ember ground) | blight (Bloodwood spore ground: poison + Blight stacks)
@export_enum("burn", "blight") var kind := "burn":
	set(v):
		kind = v
		refresh_preview()


func apply(area: AreaBase) -> Hazard:
	return area.hazard(area.to_local(global_position), size, circle, off_flag, rotation.y, kind)


func _build_preview(root: Node3D) -> void:
	var col := Color(0.4, 0.75, 0.2, 0.4) if kind == "blight" else Color(1.0, 0.35, 0.1, 0.4)
	if circle:
		LayoutNode.preview_disc(root, size.x * 0.5, col)
	else:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = size
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = col
		mi.material_override = m
		mi.position.y = 0.05
		root.add_child(mi)
	LayoutNode.preview_label(root, ("spore ground" if kind == "blight" else "burning ground") + (" (off: %s)" % off_flag if off_flag != "" else ""),
		Color(1.0, 0.5, 0.2), 1.2)
