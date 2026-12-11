@tool
class_name LayoutEvent
extends LayoutNode
## VS-01s: an area event (AreaEvent). Its direct LayoutEncounter children are the waves, in order;
## they spawn only when the event reaches them (AreaLayout skips them in the normal populate pass).
## Starts when `start_flag` is set ("" = none needed) and the player is within `radius`; when the
## last wave falls it sets `flag` (default: the event id), shows `done_text` and drops a reward chest
## at the node.

@export var event_id := "event":
	set(v):
		event_id = v
		refresh_preview()
## World flag set when the event is won ("" = event_id).
@export var flag := ""
## World flag that must be set before the event can start (a bell rung, a lever pulled).
@export var start_flag := "":
	set(v):
		start_flag = v
		refresh_preview()
@export var radius := 12.0:
	set(v):
		radius = v
		refresh_preview()
@export var wave_delay := 2.0
@export var reward_chest := true
@export_multiline var start_text := ""
@export_multiline var done_text := ""


func waves() -> Array:
	var out: Array = []
	for c in get_children():
		if c is LayoutEncounter:
			out.append(c)
	return out


func done_flag() -> String:
	return flag if flag != "" else event_id


func apply(area: AreaBase) -> AreaEvent:
	var ev := AreaEvent.new()
	ev.name = "Event_" + event_id
	ev.event_id = event_id
	ev.flag = done_flag()
	ev.start_flag = start_flag
	ev.radius = radius
	ev.wave_delay = wave_delay
	ev.reward_chest = reward_chest
	ev.start_text = start_text
	ev.done_text = done_text
	ev.waves = waves()
	ev.area = area
	area.add_child(ev)
	ev.global_transform = global_transform
	return ev


func _build_preview(root: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.15
	tm.outer_radius = radius
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.55, 0.2)
	mi.material_override = m
	mi.position.y = 0.1
	root.add_child(mi)
	var cap := "EVENT %s: %d waves" % [event_id, waves().size()]
	if start_flag != "":
		cap += " (after %s)" % start_flag
	LayoutNode.preview_label(root, cap, Color(1.0, 0.6, 0.25), 3.0)
