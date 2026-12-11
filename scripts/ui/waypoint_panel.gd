class_name WaypointPanel
extends PanelContainer
## VS-01s: travel between discovered waypoints (GameState.world.waypoints). Opened by a waypoint
## interactable (EventBus.service_opened "waypoint"); closes when the player walks away. Travel
## arrives at the target area's "waypoint" spawn point (the area's default spawn if it has none).

const WALK_AWAY := 4.0

var _list: VBoxContainer
var _opened_at := Vector3.INF


func _init() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(380, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.name = "Body"
	add_child(v)
	var t := UIKit.label("Waypoints", 22, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(HSeparator.new())
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	v.add_child(_list)
	v.add_child(HSeparator.new())
	v.add_child(UIKit.button("Close", close, 16))


func open() -> void:
	refresh()
	visible = true
	var p := get_tree().get_first_node_in_group("player") as Node3D
	_opened_at = p.global_position if p != null else Vector3.INF


func close() -> void:
	if visible:
		visible = false
		EventBus.ui_panel_toggled.emit("waypoint", false)


## The discovered waypoints in area order (SceneRouter.AREAS), as [area_id].
static func destinations() -> Array:
	var out: Array = []
	for id in SceneRouter.AREAS:
		if GameState.has_waypoint(id):
			out.append(id)
	return out


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for id in destinations():
		var here: bool = id == GameState.current_area
		var txt := "%s   (level %d)%s" % [SceneRouter.area_name(id), SceneRouter.area_level(id), "   - you are here" if here else ""]
		var b := UIKit.button(txt, func(): travel(id), 16)
		b.disabled = here
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_list.add_child(b)


func travel(area_id: String) -> void:
	if not GameState.has_waypoint(area_id) or SceneRouter.busy:
		return
	close()
	Sfx.play("waypoint")
	SceneRouter.go_to_area(area_id, "waypoint")


func _process(_d: float) -> void:
	if not visible or _opened_at == Vector3.INF:
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p != null and p.global_position.distance_to(_opened_at) > WALK_AWAY:
		close()
