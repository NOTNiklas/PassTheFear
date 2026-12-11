@tool
class_name LayoutFloor
extends LayoutNode
## A rectangle of 4 m floor tiles on the area's tile grid (visual only; the area ground collides).
## Same parameters as AreaBase.floor_tiles(); the node's own transform is ignored.

@export var tile := "Floor_Stone":
	set(v):
		tile = v
		refresh_preview()
@export var from_cell := Vector2i(-1, -1):
	set(v):
		from_cell = v
		refresh_preview()
@export var to_cell := Vector2i(1, 1):
	set(v):
		to_cell = v
		refresh_preview()


func apply(area: AreaBase) -> void:
	area.floor_tiles(tile, from_cell, to_cell)


func _build_preview(root: Node3D) -> void:
	root.top_level = true
	for x in range(from_cell.x, to_cell.x + 1):
		for z in range(from_cell.y, to_cell.y + 1):
			var t := LayoutNode.env_model(tile)
			if t == null:
				return
			root.add_child(t)
			t.position = Vector3(x * 4.0, 0.0, z * 4.0)
			t.rotation.y = PI * 0.5 * ((x * 7 + z * 13) % 4)
