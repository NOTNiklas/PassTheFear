@tool
class_name LayoutWall
extends LayoutNode
## A wall from this node's position to `end_point` (area space), built from 4 m segments with colliders.
## Same parameters as AreaBase.wall_line().

@export var end_point := Vector3(4, 0, 0):
	set(v):
		end_point = v
		refresh_preview()
## Every n-th segment is a broken one (0 = none).
@export var broken_every := 0:
	set(v):
		broken_every = v
		refresh_preview()
@export var height_scale := 1.0


func apply(area: AreaBase) -> void:
	area.wall_line(area.to_local(global_position), end_point, broken_every, height_scale)


func _build_preview(root: Node3D) -> void:
	root.top_level = true
	var a := global_position
	var d := end_point - a
	var n := int(ceil(d.length() / 4.0))
	if n <= 0:
		return
	var dir := d.normalized()
	var rot := atan2(-dir.z, dir.x)
	for i in n:
		var broken := broken_every > 0 and i % broken_every == broken_every - 1
		var m := LayoutNode.env_model("Wall_Broken" if broken else "Wall")
		if m == null:
			return
		root.add_child(m)
		m.position = a + dir * (4.0 * i + 2.0)
		m.rotation.y = rot
