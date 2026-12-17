class_name ConfirmDialog
extends Control
## QA-05: a small modal "Are you sure?" window for destructive actions (selling or salvaging a rare or
## better item). GameUI owns one; panels call `ConfirmDialog.ask(tree, ...)`. Without a dialog in the
## tree (tests, tools) the action runs at once. Cancel has the focus, Esc / B cancels.

const GROUP := "confirm_dialog"

var box: PanelContainer
var title_label: Label
var text_label: Label
var ok_button: Button
var cancel_button: Button
var _action := Callable()


## Asks before running `action`. Returns true when a dialog was shown (false = ran immediately).
static func ask(tree: SceneTree, title: String, text: String, confirm: String, action: Callable) -> bool:
	var d := tree.get_first_node_in_group(GROUP) as ConfirmDialog if tree != null else null
	if d == null:
		action.call()
		return false
	d.open(title, text, confirm, action)
	return true


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIKit.panel_style())
	box.custom_minimum_size = Vector2(420, 0)
	center.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)
	title_label = UIKit.label("", 22, UIKit.GOLD)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_label)
	v.add_child(HSeparator.new())
	text_label = UIKit.label("", 16, UIKit.TEXT)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.custom_minimum_size = Vector2(390, 0)
	v.add_child(text_label)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	ok_button = UIKit.button("", confirm, 16)
	ok_button.add_theme_color_override("font_color", UIPalette.EMBER_300)
	h.add_child(ok_button)
	cancel_button = UIKit.button("Cancel", cancel, 16)
	h.add_child(cancel_button)
	UIKit.focusable(self)


func open(title: String, text: String, confirm_text: String, action: Callable) -> void:
	_action = action
	title_label.text = title
	text_label.text = text
	ok_button.text = confirm_text
	visible = true
	position = Vector2.ZERO
	size = get_viewport_rect().size  # full screen under GameUI's CanvasLayer
	Tooltips.hide_tip()
	cancel_button.grab_focus.call_deferred()


func confirm() -> void:
	var a := _action
	_action = Callable()
	visible = false
	if a.is_valid():
		a.call()


func cancel() -> void:
	_action = Callable()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") \
			or event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		cancel()
	get_viewport().set_input_as_handled()  # nothing behind the dialog reacts while it is open
