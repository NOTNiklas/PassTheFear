@tool
class_name LayoutProp
extends LayoutNode
## One environment model with an optional collider. Position and Y rotation come from the node.
## Same parameters as AreaBase.prop().

enum Collider { NONE, CYLINDER, BOX }

@export var env_name := "Rock_A":
	set(v):
		env_name = v
		refresh_preview()
@export var model_scale := 1.0:
	set(v):
		model_scale = v
		refresh_preview()
@export var collider: Collider = Collider.NONE
## Cylinder collider (unscaled metres).
@export var radius := 0.5
@export var height := 2.0
## Box collider (unscaled metres); box_y < 0 centres the box at half its height.
@export var box_size := Vector3.ONE
@export var box_y := -1.0
## Hides the model when it stands between the camera and the player.
@export var occluder := false


func collider_dict() -> Dictionary:
	match collider:
		Collider.CYLINDER:
			return {"r": radius, "h": height}
		Collider.BOX:
			var d := {"box": box_size}
			if box_y >= 0.0:
				d["y"] = box_y
			return d
	return {}


func apply(area: AreaBase) -> void:
	area.prop(env_name, area.to_local(global_position), rotation.y, model_scale, collider_dict(), occluder)


func _build_preview(root: Node3D) -> void:
	var m := LayoutNode.env_model(env_name)
	if m != null:
		m.scale = Vector3.ONE * model_scale
		root.add_child(m)
	else:
		LayoutNode.preview_label(root, "missing " + env_name, Color.RED)
