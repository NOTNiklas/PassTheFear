class_name Radar
extends Control
## Minimap radar: player-centred, rotated to the camera yaw, shows enemies, loot and (QA-05) every
## point of interest: waypoints, portals and road exits, people, the camp services, shrines, chests.
## `marker` is shared with the full-screen AreaMap so both read the same.

const WAYPOINT := Color(0.45, 0.75, 1.0)
const PORTAL := Color(0.4, 0.6, 1.0)
const NPC := UIPalette.GOLD_200
const SERVICE := UIPalette.BRONZE_300
const SHRINE := Color(0.6, 0.95, 1.0)
const CHEST := Color(1, 0.8, 0.3)

var player: Node3D
var view_range := 32.0
var yaw := deg_to_rad(45.0)


func _init() -> void:
	custom_minimum_size = Vector2(190, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


## How an interactable shows on the maps: {"shape": "circle"|"diamond"|"square"|"ring", "color", "size",
## "name"} or {} when it is not drawn.
static func marker(n: Node) -> Dictionary:
	if n is WorldItem:
		return {"shape": "circle", "color": (n as WorldItem).item.color(), "size": 2.0, "name": ""}
	if not n is Interactable:
		return {}
	var it := n as Interactable
	match it.kind:
		"waypoint":
			return {"shape": "diamond", "color": WAYPOINT, "size": 6.0, "name": "Waypoint"}
		"portal":
			return {"shape": "ring", "color": PORTAL, "size": 5.0, "name": SceneRouter.area_name(it.target_area)}
		"npc":
			var d := DB.npc(it.npc_id)
			return {"shape": "circle", "color": NPC, "size": 4.0, "name": d.display_name if d != null else ""}
		"stash", "trader", "smithy":
			return {"shape": "square", "color": SERVICE, "size": 4.0, "name": it.kind.capitalize()}
		"shrine":
			return {"shape": "circle", "color": SHRINE, "size": 4.0, "name": "Shrine"}
		"chest":
			return {"shape": "square", "color": CHEST, "size": 3.0, "name": ""}
		"collectible":  # FP-09h: a quest collectible an enemy dropped
			var qd := DB.quest_item(it.item_id)
			return {"shape": "diamond", "color": qd.color if qd != null else CHEST, "size": 3.0, "name": ""}
	return {}


static func draw_marker(ci: CanvasItem, at: Vector2, m: Dictionary, scale: float = 1.0) -> void:
	var s: float = float(m["size"]) * scale
	var c: Color = m["color"]
	match str(m["shape"]):
		"diamond":
			var pts := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)])
			ci.draw_colored_polygon(pts, c)
			pts.append(pts[0])
			ci.draw_polyline(pts, Color(0, 0, 0, 0.7), 1.0, true)
		"square":
			ci.draw_rect(Rect2(at - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), c)
			ci.draw_rect(Rect2(at - Vector2(s, s) * 0.8, Vector2(s, s) * 1.6), Color(0, 0, 0, 0.7), false, 1.0)
		"ring":
			ci.draw_circle(at, s, Color(c, 0.35))
			ci.draw_arc(at, s, 0.0, TAU, 20, c, 2.0, true)
		_:
			ci.draw_circle(at, s, c)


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
		var m := marker(n)
		if not m.is_empty():
			draw_marker(self, _to_map((n as Node3D).global_position), m)
	for e in get_tree().get_nodes_in_group("enemy"):
		var big: bool = e.is_in_group("boss")
		draw_circle(_to_map(e.global_position), 6 if big else 3, Color(1.0, 0.5, 0.1) if big else Color(0.95, 0.2, 0.15))
	for m2 in get_tree().get_nodes_in_group("minion"):
		draw_circle(_to_map(m2.global_position), 3, Color(0.3, 1.0, 0.5))
	draw_player_arrow(self, size * 0.5, player, yaw)


static func draw_player_arrow(ci: CanvasItem, c: Vector2, p: Node3D, map_yaw: float, scale: float = 1.0) -> void:
	var fwd := Vector2(0, -1)
	var v = p.get("visual")
	if v != null:
		var f3: Vector3 = v.forward()
		fwd = Vector2(f3.x, f3.z).rotated(map_yaw).normalized()
	var side := Vector2(-fwd.y, fwd.x)
	ci.draw_colored_polygon(PackedVector2Array([c + fwd * 8 * scale, c - fwd * 5 * scale + side * 5 * scale,
		c - fwd * 5 * scale - side * 5 * scale]), Color(1, 0.95, 0.8))
