class_name Radar
extends Control
## Minimap radar: player-centred, rotated to the camera yaw, shows enemies, portals, loot.

var player: Node3D
var view_range := 32.0
var yaw := deg_to_rad(45.0)


func _init() -> void:
	custom_minimum_size = Vector2(190, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _to_map(p: Vector3) -> Vector2:
	var d := Vector2(p.x - player.global_position.x, p.z - player.global_position.z)
	d = d.rotated(yaw)
	var r := size.x * 0.5
	var v := d / view_range * r
	if v.length() > r - 4:
		v = v.normalized() * (r - 4)
	return size * 0.5 + v


func _draw() -> void:
	var r := size.x * 0.5
	draw_circle(size * 0.5, r, Color(0.03, 0.03, 0.035, 0.75))
	draw_arc(size * 0.5, r, 0, TAU, 48, UIKit.EDGE, 2.0, true)
	if player == null or not is_instance_valid(player):
		return
	for n in get_tree().get_nodes_in_group("interactable"):
		var k = n.get("kind")
		if k == "portal":
			draw_circle(_to_map(n.global_position), 5, Color(0.4, 0.6, 1.0))
		elif k == "shrine":
			draw_circle(_to_map(n.global_position), 4, Color(0.6, 0.95, 1.0))
		elif k == "chest":
			draw_rect(Rect2(_to_map(n.global_position) - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.8, 0.3))
		elif n is WorldItem:
			draw_circle(_to_map(n.global_position), 2, (n as WorldItem).item.color())
	for e in get_tree().get_nodes_in_group("enemy"):
		var big: bool = e.is_in_group("boss")
		draw_circle(_to_map(e.global_position), 6 if big else 3, Color(1.0, 0.5, 0.1) if big else Color(0.95, 0.2, 0.15))
	for m in get_tree().get_nodes_in_group("minion"):
		draw_circle(_to_map(m.global_position), 3, Color(0.3, 1.0, 0.5))
	var c := size * 0.5
	var fwd := Vector2(0, -1)
	var v = player.get("visual")
	if v != null:
		var f3: Vector3 = v.forward()
		fwd = Vector2(f3.x, f3.z).rotated(yaw).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	draw_colored_polygon(PackedVector2Array([c + fwd * 8, c - fwd * 5 + side * 5, c - fwd * 5 - side * 5]),
		Color(1, 0.95, 0.8))
