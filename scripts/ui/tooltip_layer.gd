extends CanvasLayer
## Autoload `Tooltips`: the one tooltip every panel uses. Panels either call `show_text` /
## `hide_tip` themselves (custom-drawn grids, the passive tree) or `attach` a control with a
## text provider; attached controls show their tooltip on mouse hover *and* on keyboard/gamepad
## focus, so the whole UI explains itself without a mouse. Text comes from `TooltipText`.

const OFFSET := Vector2(18, 12)
const WIDTH := 340.0

var panel: PanelContainer
var label: RichTextLabel
## Text currently shown ("" when hidden); read by tests.
var text: String = ""
var owner_node: Object = null


func _ready() -> void:
	UITheme.install()  # game-wide chrome and fonts (VS-05d)
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	panel.name = "Tooltip"
	panel.add_theme_stylebox_override("panel", UITheme.box("tooltip"))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = RichTextLabel.new()
	label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # item icons in tooltip headers
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH, 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	add_child(panel)
	panel.visible = false


## Shows `bbcode` next to `at` (canvas position, usually the mouse). With `avoid` (a control's
## rect, for focus) the tooltip sits beside that rect instead of covering it. Clamped on screen.
func show_text(bbcode: String, at: Vector2, avoid: Rect2 = Rect2(), who: Object = null) -> void:
	if bbcode == "":
		hide_tip()
		return
	owner_node = who
	if bbcode != text:
		text = bbcode
		label.text = bbcode
	panel.visible = true
	panel.reset_size()
	_place(at, avoid)


func hide_tip(who: Object = null) -> void:
	if who != null and who != owner_node:
		return
	panel.visible = false
	text = ""
	owner_node = null


func is_showing() -> bool:
	return panel.visible


## Hover and focus tooltips for an ordinary control. `provider` returns BBCode (called each time
## the tooltip opens, so it is always current).
func attach(c: Control, provider: Callable) -> void:
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.mouse_entered.connect(func():
		show_text(str(provider.call()), c.get_global_mouse_position(), Rect2(), c))
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion and owner_node == c:
			_place(c.get_global_mouse_position(), Rect2()))
	c.mouse_exited.connect(func(): hide_tip(c))
	c.focus_entered.connect(func():
		show_text(str(provider.call()), c.get_global_rect().position, c.get_global_rect(), c))
	c.focus_exited.connect(func(): hide_tip(c))
	c.visibility_changed.connect(func():
		if not c.is_visible_in_tree():
			hide_tip(c))
	c.tree_exiting.connect(func(): hide_tip(c))


func _place(at: Vector2, avoid: Rect2) -> void:
	var vs := panel.get_viewport_rect().size
	var sz := panel.size
	var p := at + OFFSET
	if avoid.size != Vector2.ZERO:
		if avoid.get_center().y > vs.y * 0.6:  # bottom elements (skill bar): above the element
			p = Vector2(avoid.position.x, avoid.position.y - sz.y - 8.0)
		else:  # beside the element
			p = Vector2(avoid.end.x + 8.0, avoid.position.y)
			if p.x + sz.x > vs.x:
				p.x = avoid.position.x - sz.x - 8.0
	elif p.x + sz.x > vs.x:
		p.x = at.x - sz.x - OFFSET.x
	p.x = clampf(p.x, 4.0, maxf(4.0, vs.x - sz.x - 4.0))
	p.y = clampf(p.y, 4.0, maxf(4.0, vs.y - sz.y - 4.0))
	panel.position = p
