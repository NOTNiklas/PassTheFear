@tool
class_name LayoutGround
extends LayoutNode
## VS-01s: a large ground patch (one quad, a GroundKit material). The node is the patch centre; its
## Y rotation turns the patch (a road at an angle). `layer` stacks patches 1 cm apart (road over ash).
## Visual only: the walkable ground is AreaLayout.ground_size.

@export var ground := "ash":
	set(v):
		ground = v
		refresh_preview()
@export var size := Vector2(40, 40):
	set(v):
		size = v
		refresh_preview()
@export var layer := 0


func apply(area: AreaBase) -> MeshInstance3D:
	var c := area.to_local(global_position)
	return area.ground_patch(ground, Rect2(Vector2(c.x, c.z) - size * 0.5, size), layer, rotation.y)


func _build_preview(root: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	if GroundKit.has(ground):
		mi.material_override = GroundKit.material(ground)
	mi.position.y = 0.01 * layer
	root.add_child(mi)
	LayoutNode.preview_label(root, "ground: %s %dx%d" % [ground, int(size.x), int(size.y)], Color(0.8, 0.75, 0.6), 0.6)
