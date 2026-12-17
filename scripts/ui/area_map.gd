class_name AreaMap
extends Control
## QA-05: the full-screen area map (area_map action: Tab / L3). A translucent overlay in the radar's
## orientation, centred on the player: the path walked so far in this visit (a breadcrumb trail, the
## cheapest honest picture of the area), every point of interest with its name (waypoints, exits,
## people, services, shrines), loot, enemies and a legend. Play goes on underneath; it takes no input.

## Metres from the centre to the edge of the map circle: fitted to the farthest point of interest,
## within these bounds (a small camp fills the map, a long road still shows its far exit on the rim).
const MIN_RANGE := 28.0
const MAX_RANGE := 90.0
const CRUMB_STEP := 2.0
const MAX_CRUMBS := 4000

var player: Node3D
var yaw := deg_to_rad(45.0)
var crumbs: PackedVector2Array = []  # world x/z
var range_m := 60.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func toggle() -> void:
	visible = not visible
	EventBus.ui_panel_toggled.emit("area_map", visible)


func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	if crumbs.is_empty() or crumbs[crumbs.size() - 1].distance_to(p) >= CRUMB_STEP:
		if crumbs.size() >= MAX_CRUMBS:
			crumbs.remove_at(0)
		crumbs.append(p)
	if visible:
		position = Vector2.ZERO
		size = get_viewport_rect().size  # a Control under a CanvasLayer is not sized by its anchors
		var far := MIN_RANGE
		for n in get_tree().get_nodes_in_group("interactable"):
			if not Radar.marker(n).is_empty() and not n is WorldItem:
				far = maxf(far, (n as Node3D).global_position.distance_to(player.global_position) * 1.1)
		range_m = lerpf(range_m, minf(far, MAX_RANGE), 0.2)
		queue_redraw()


func _scale() -> float:
	return minf(size.x, size.y) * 0.42 / range_m


func to_map(world: Vector3) -> Vector2:
	var d := Vector2(world.x - player.global_position.x, world.z - player.global_position.z).rotated(yaw)
	return size * 0.5 + d * _scale()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.42
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	draw_circle(c, r + 18.0, Color(UIPalette.SOOT_900, 0.55))
	draw_arc(c, r + 18.0, 0.0, TAU, 96, Color(UIPalette.BRONZE_500, 0.9), 2.0, true)
	draw_arc(c, r + 12.0, 0.0, TAU, 96, Color(UIPalette.BRONZE_700, 0.9), 1.0, true)
	var font := UIKit.display_font()
	# the trail walked this visit
	var s := _scale()
	var prev := Vector2.INF
	for q in crumbs:
		var m := c + (q - Vector2(player.global_position.x, player.global_position.z)).rotated(yaw) * s
		if m.distance_to(c) > r:
			prev = Vector2.INF
			continue
		if prev != Vector2.INF and prev.distance_to(m) < CRUMB_STEP * s * 3.0:
			draw_line(prev, m, Color(UIPalette.EMBER_300, 0.35), 6.0 * s / 2.0 + 2.0, true)
		prev = m
	var labels: Array = []
	for n in get_tree().get_nodes_in_group("interactable"):
		var mk := Radar.marker(n)
		if mk.is_empty():
			continue
		var at := to_map((n as Node3D).global_position)
		if at.distance_to(c) > r:
			at = c + (at - c).normalized() * r  # off the map: pinned to the rim, still pointing the way
		Radar.draw_marker(self, at, mk, 1.5)
		if str(mk["name"]) != "":
			labels.append([at, str(mk["name"]), mk["color"]])
	for e in get_tree().get_nodes_in_group("enemy"):
		var at2 := to_map((e as Node3D).global_position)
		if at2.distance_to(c) <= r:
			var big: bool = e.is_in_group("boss")
			draw_circle(at2, 7.0 if big else 3.5, Color(1.0, 0.5, 0.1) if big else Color(0.95, 0.2, 0.15, 0.9))
	# names: nudged down until they no longer overlap a name already placed
	labels.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	var placed: Array[Rect2] = []
	for l in labels:
		var pos: Vector2 = l[0] + Vector2(12, 5)
		var w := font.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		for tries in 6:
			var rr := Rect2(pos + Vector2(0, -14), Vector2(w, 17))
			var hit := false
			for q in placed:
				hit = hit or q.intersects(rr)
			if not hit:
				break
			pos.y += 17.0
		placed.append(Rect2(pos + Vector2(0, -14), Vector2(w, 17)))
		draw_string_outline(font, pos, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.85))
		draw_string(font, pos, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, (l[2] as Color).lightened(0.2))
	Radar.draw_player_arrow(self, c, player, yaw, 1.6)
	# title and legend
	var title := SceneRouter.area_name(GameState.current_area)
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var tp := Vector2(c.x - tw * 0.5, maxf(40.0, c.y - r - 30.0))
	draw_string_outline(font, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0, 0, 0, 0.9))
	draw_string(font, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UIPalette.GOLD_200)
	var hint := "%s close" % InputDevice.label("area_map")
	var f2 := get_theme_default_font()
	var hw := f2.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var hp := Vector2(c.x - hw * 0.5, tp.y + 22.0)
	draw_string_outline(f2, hp, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.9))
	draw_string(f2, hp, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.DIM)
	var legend := [["diamond", Radar.WAYPOINT, "Waypoint"], ["ring", Radar.PORTAL, "Exit / portal"],
		["circle", Radar.NPC, "Person"], ["square", Radar.SERVICE, "Stash, trader, smithy"],
		["circle", Radar.SHRINE, "Shrine"], ["circle", Color(0.95, 0.2, 0.15), "Enemy"]]
	var lp := Vector2(c.x + r + 40.0, c.y - legend.size() * 13.0)
	if lp.x + 190.0 > size.x:
		lp = Vector2(24.0, size.y - legend.size() * 26.0 - 24.0)
	for i in legend.size():
		var row: Array = legend[i]
		var y := lp.y + i * 26.0
		Radar.draw_marker(self, Vector2(lp.x + 8.0, y), {"shape": row[0], "color": row[1], "size": 5.0}, 1.0)
		draw_string_outline(f2, Vector2(lp.x + 24.0, y + 5.0), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.9))
		draw_string(f2, Vector2(lp.x + 24.0, y + 5.0), row[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIKit.TEXT)
