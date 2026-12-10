class_name PassiveTreeUI
extends Control
## Passive tree: drag to pan, wheel to zoom, left click allocates, right click refunds.

var offset := Vector2.ZERO
var zoom := 0.55
var _drag := false
var _drag_moved := 0.0
var _hover := ""
var tip: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	tip = UIKit.label("", 15)
	tip.add_theme_stylebox_override("normal", UIKit.panel_style(Color(0.03, 0.03, 0.035, 0.96)))
	tip.visible = false
	tip.z_index = 10
	add_child(tip)
	EventBus.player_stats_changed.connect(queue_redraw)
	_center_on_start()


func _center_on_start() -> void:
	var cdef := GameState.class_def()
	if cdef == null:
		return
	var n := DB.passive_tree.get_node_data(cdef.passive_start)
	if not n.is_empty():
		offset = -(n["pos"] as Vector2) * zoom * 0.6


func _to_screen(p: Vector2) -> Vector2:
	return size * 0.5 + offset + p * zoom


func _node_at(p: Vector2) -> String:
	for n in DB.passive_tree.nodes:
		var r := _radius(n) + 4.0
		if _to_screen(n["pos"]).distance_to(p) <= r:
			return n["id"]
	return ""


func _radius(n: Dictionary) -> float:
	match n.get("type", "small"):
		"keystone":
			return 22.0 * clamp(zoom * 1.6, 0.6, 1.6)
		"notable":
			return 16.0 * clamp(zoom * 1.6, 0.6, 1.6)
		"start":
			return 18.0 * clamp(zoom * 1.6, 0.6, 1.6)
	return 9.0 * clamp(zoom * 1.6, 0.6, 1.6)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 1.0 / 1.12)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag = true
				_drag_moved = 0.0
			else:
				_drag = false
				if _drag_moved < 6.0:
					var id := _node_at(mb.position)
					if id != "" and GameState.allocate_passive(id):
						Sfx.play("ui")
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var id2 := _node_at(mb.position)
			if id2 != "" and GameState.refund_passive(id2):
				Sfx.play("ui", null, -6.0)
		accept_event()
		queue_redraw()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag:
			offset += mm.relative
			_drag_moved += mm.relative.length()
		_hover = _node_at(mm.position)
		_update_tip(mm.position)
		queue_redraw()


func _zoom_at(p: Vector2, f: float) -> void:
	var nz: float = clamp(zoom * f, 0.25, 1.6)
	var world := (p - size * 0.5 - offset) / zoom
	zoom = nz
	offset = p - size * 0.5 - world * zoom


func _update_tip(p: Vector2) -> void:
	if _hover == "":
		tip.visible = false
		return
	var pn := DB.passive_tree.node(_hover)
	var lines: Array = ["%s   [%s]" % [pn.display_name, pn.kind.capitalize()]]
	for k in pn.stats:
		var v := float(pn.stats[k])
		lines.append("%s%s %s" % ["+" if v > 0 else "", str(int(v)) if v == floor(v) else "%.1f" % v, UIKit.stat_name(k)])
	for k in pn.more_stats:
		var m := float(pn.more_stats[k])
		lines.append("%d%% %s %s" % [int(absf(m)), "more" if m > 0 else "less", UIKit.stat_name(k).trim_prefix("Maximum ")])
	if pn.description != "":
		lines.append(pn.description)
	if GameState.allocated.has(_hover):
		lines.append("(allocated — right click to refund)")
	elif GameState.can_allocate(_hover):
		lines.append("(left click to allocate)")
	tip.text = "\n".join(lines)
	tip.visible = true
	tip.reset_size()
	tip.position = p + Vector2(16, 16)
	if tip.position.x + tip.size.x > size.x:
		tip.position.x = p.x - tip.size.x - 16


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.025, 0.97))
	var tree := DB.passive_tree
	var alloc: Array = GameState.allocated
	for n in tree.nodes:
		for l in n["links"]:
			var o := tree.get_node_data(l)
			if o.is_empty():
				continue
			var both: bool = alloc.has(n["id"]) and alloc.has(l)
			var one: bool = alloc.has(n["id"]) or alloc.has(l)
			var col := UIKit.GOLD if both else (Color(0.45, 0.4, 0.32) if one else Color(0.22, 0.2, 0.18))
			draw_line(_to_screen(n["pos"]), _to_screen(o["pos"]), col, 3.0 if both else 2.0, true)
	var f := get_theme_default_font()
	for n in tree.nodes:
		var p := _to_screen(n["pos"])
		if p.x < -40 or p.y < -40 or p.x > size.x + 40 or p.y > size.y + 40:
			continue
		var r := _radius(n)
		var is_alloc: bool = alloc.has(n["id"])
		var can: bool = GameState.can_allocate(n["id"])
		var fill := Color(0.12, 0.11, 0.1)
		var edge := Color(0.35, 0.3, 0.25)
		if is_alloc:
			fill = Color(0.55, 0.42, 0.18)
			edge = UIKit.GOLD
		elif can:
			edge = Color(0.4, 0.85, 0.4)
		if n["type"] == "start":
			var cd := DB.class_def(n.get("class_id", ""))
			fill = cd.color.darkened(0.4) if cd != null else fill
		if n["type"] == "keystone":
			fill = fill.lerp(Color(0.4, 0.15, 0.4), 0.5)
		draw_circle(p, r, fill)
		draw_arc(p, r, 0, TAU, 32, edge, 3.0 if n["id"] == _hover else 2.0, true)
		if n["type"] in ["notable", "keystone", "start"] and zoom > 0.35:
			var nm: String = n["name"]
			var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			draw_string_outline(f, p + Vector2(-w * 0.5, r + 16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
			draw_string(f, p + Vector2(-w * 0.5, r + 16), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.TEXT)
	var head := "Passive Skill Tree — %d point(s) available" % GameState.passive_points
	draw_string_outline(f, Vector2(24, 36), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color.BLACK)
	draw_string(f, Vector2(24, 36), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.GOLD)
	draw_string(f, Vector2(24, 60), "Drag: pan   Wheel: zoom   Left: allocate   Right: refund   P/Esc: close",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.DIM)
