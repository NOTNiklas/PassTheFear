class_name PassiveTreeUI
extends Control
## Passive tree: drag to pan, wheel to zoom, left click allocates, right click refunds.

var offset := Vector2.ZERO
var zoom := 0.55
var _drag := false
var _drag_moved := 0.0
var _hover := ""


var reset_button: Button
var _reset_armed := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	# FP-07 (§28 respec): refund the whole tree; the first press arms, a second within 3 s confirms
	reset_button = Button.new()
	reset_button.name = "ResetTree"
	reset_button.text = "Refund all points"
	reset_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	reset_button.position = Vector2(-220, 18)
	reset_button.size = Vector2(196, 34)
	reset_button.pressed.connect(press_reset)
	add_child(reset_button)
	EventBus.player_stats_changed.connect(queue_redraw)
	_center_on_start()


func press_reset() -> void:
	if _reset_armed <= 0.0:
		_reset_armed = 3.0
		reset_button.text = "Click again to confirm"
		return
	_reset_armed = 0.0
	reset_button.text = "Refund all points"
	var n := GameState.respec_all()
	if n > 0:
		Sfx.play("ui", null, -4.0)
		EventBus.message.emit("Passive tree reset: %d point(s) refunded" % n, UIKit.GOLD)
	queue_redraw()


func _process(delta: float) -> void:
	if _reset_armed > 0.0:
		_reset_armed -= delta
		if _reset_armed <= 0.0:
			reset_button.text = "Refund all points"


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
		if mb.pressed == false or mb.button_index == MOUSE_BUTTON_RIGHT:
			_hover = _node_at(mb.position)
			_update_tip(mb.position)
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
	if _hover == "" or not is_visible_in_tree():
		Tooltips.hide_tip(self)
		return
	Tooltips.show_text(TooltipText.passive(_hover), get_global_transform() * p, Rect2(), self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		Tooltips.hide_tip(self)


## FP-07: labels drawn on top of every node, most important first; a label that would overlap one already
## drawn is left out (its node still shows its name in the tooltip, and zooming in brings it back).
var labels_drawn := 0
var labels_hidden := 0


func _label_priority(n: Dictionary, is_alloc: bool) -> int:
	if n["id"] == _hover:
		return 0
	if n["type"] == "start" or is_alloc:
		return 1
	if n["type"] == "keystone":
		return 2
	if str(n.get("mastery", "")) != "":
		return 3
	return 4


func _draw_labels(f: Font, labels: Array) -> void:
	labels.sort_custom(func(a, b): return a["prio"] < b["prio"])
	var taken: Array[Rect2] = []
	labels_drawn = 0
	labels_hidden = 0
	for l in labels:
		var nm: String = l["name"]
		var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var base: Vector2 = l["at"] + Vector2(-w * 0.5, float(l["r"]) + 16.0)
		var rect := Rect2(base + Vector2(-2, -12), Vector2(w + 4, 16))
		var clash := false
		for t in taken:
			if t.intersects(rect):
				clash = true
				break
		if clash:
			labels_hidden += 1
			continue
		taken.append(rect)
		labels_drawn += 1
		draw_string_outline(f, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(f, base, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.TEXT)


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
	var labels: Array = []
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
		if str(n.get("mastery", "")) != "" and not is_alloc:
			# FP-01: masteries wear a violet ring; a rival mastery already chosen dims them
			edge = Color(0.35, 0.25, 0.4) if DB.passive_tree.mastery_conflict(n["id"], alloc) != "" else \
				(edge if can else Color(0.6, 0.35, 0.8))
		draw_circle(p, r, fill)
		draw_arc(p, r, 0, TAU, 32, edge, 3.0 if n["id"] == _hover else 2.0, true)
		if n["type"] in ["notable", "keystone", "start"] and zoom > 0.35:
			labels.append({"id": n["id"], "name": n["name"], "at": p, "r": r, "prio": _label_priority(n, is_alloc)})
	_draw_labels(f, labels)
	var head := "Passive Skill Tree — %d point(s) available" % GameState.passive_points
	draw_string_outline(f, Vector2(24, 36), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color.BLACK)
	draw_string(f, Vector2(24, 36), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UIKit.GOLD)
	draw_string(f, Vector2(24, 60), "Drag: pan   Wheel: zoom   Left: allocate   Right: refund   P/Esc: close",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.DIM)
