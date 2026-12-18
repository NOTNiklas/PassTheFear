class_name CodexPanel
extends PanelContainer
## QA-04: the Help page of the pause menu. Lists every tutorial step and hint (data/tutorial) and the
## controls of the active device; the entries already met are bright, the rest muted. Also skips or
## restarts this character's tutorial. Keyboard/gamepad: up/down through the list (the text follows
## the focus), cancel closes.

signal closed

const LIST_W := 250.0
const TEXT_W := 430.0
const HEIGHT := 440.0

var list: VBoxContainer
var title: Label
var status: Label
var text: RichTextLabel
var toggle_button: Button
var entries: Dictionary = {}  # id -> Button
var _shown := ""


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var t := UIKit.label("Help", 24, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(HSeparator.new())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LIST_W, HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	h.add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var sep := VSeparator.new()
	h.add_child(sep)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(TEXT_W, HEIGHT)
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	title = UIKit.label("", 22, UIKit.GOLD)
	right.add_child(title)
	status = UIKit.label("", 13, UIPalette.BRONZE_300)
	right.add_child(status)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(TEXT_W, 0)
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 16)
	text.add_theme_color_override("default_color", UIKit.TEXT)
	text.add_theme_constant_override("line_separation", 4)
	right.add_child(text)
	v.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	v.add_child(foot)
	toggle_button = UIKit.button("", toggle_tutorial, 16)
	foot.add_child(toggle_button)
	foot.add_child(UIKit.button("Back", close, 16))
	_build_list()
	UIKit.focusable(self)
	InputDevice.changed.connect(_on_input_device_changed)
	visibility_changed.connect(func():
		if visible:
			refresh()
			focus_first()
			_recenter.call_deferred())


func _build_list() -> void:
	_section("Getting started")
	for s in Tutorial.data().steps:
		_entry(str(s["id"]), str(s.get("title", "")))
	_section("Hints")
	for hnt in Tutorial.data().hints:
		_entry(str(hnt["id"]), str(hnt.get("title", "")))
	_section("Reference")
	_entry("controls", "Controls")


func _section(caption: String) -> void:
	var l := UIKit.label(caption.to_upper(), 12, UIPalette.BRONZE_300)
	if list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 6)
		list.add_child(gap)
	list.add_child(l)


func _entry(id: String, caption: String) -> void:
	var b := Button.new()
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_hover_color", UIKit.GOLD)
	b.add_theme_color_override("font_focus_color", UIKit.GOLD)
	b.add_theme_color_override("font_pressed_color", UIKit.GOLD)
	# a compact list row: no frame, a soft bronze wash on hover, the theme's focus ring on focus
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0, 0, 0, 0)
	flat.content_margin_left = 10
	flat.content_margin_right = 8
	flat.content_margin_top = 3
	flat.content_margin_bottom = 3
	var wash := flat.duplicate() as StyleBoxFlat
	wash.bg_color = Color(UIPalette.BRONZE_700, 0.55)
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, flat)
	for st in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, wash)
	b.add_theme_stylebox_override("focus", UITheme.box("focus"))
	b.focus_entered.connect(func(): show_entry(id))
	b.mouse_entered.connect(func(): show_entry(id))
	b.pressed.connect(func(): show_entry(id))
	list.add_child(b)
	entries[id] = b


## Muted entries are the ones this character has not met yet.
func refresh() -> void:
	for id in entries:
		var met: bool = id == "controls" or Tutorial.is_done(id) or Tutorial.is_seen(id)
		(entries[id] as Button).add_theme_color_override("font_color", UIKit.TEXT if met else UIPalette.ASH_400)
	toggle_button.text = "Restart tutorial" if bool(Tutorial.state().get("skipped", false)) \
		or Tutorial.state()["done"].size() >= Tutorial.data().steps.size() else "Skip tutorial"
	show_entry(_shown if _shown != "" else str(Tutorial.data().steps[0]["id"]))


func show_entry(id: String) -> void:
	if id == "":
		return
	_shown = id
	if id == "controls":
		title.text = "Controls"
		status.text = "KEYBOARD AND MOUSE" if not InputDevice.pad else "GAMEPAD"
		text.text = controls_text()
		return
	var e := Tutorial.entry(id)
	title.text = str(e.get("title", ""))
	var is_step := Tutorial.ids(Tutorial.data().steps).has(id)
	if is_step:
		status.text = "TUTORIAL STEP  ·  DONE" if Tutorial.is_done(id) else "TUTORIAL STEP  ·  NOT YET"
	else:
		status.text = "HINT  ·  SEEN" if Tutorial.is_seen(id) else "HINT  ·  NOT MET YET"
	text.text = Tutorial.format(str(e.get("text", "")))


## Every binding of the active device, two per line.
static func controls_text() -> String:
	var lines: Array = []
	lines.append(Tutorial.format("{move}  Move"))
	for a in Settings.REBINDABLE:
		if str(a).begins_with("move_"):
			continue
		lines.append(Tutorial.format("{%s}  %s" % [a, Settings.ACTION_NAMES.get(a, a)]))
	lines.append(Tutorial.format("{pause}  Menu"))
	return "\n".join(lines) + "\n\n[color=#%s]Keyboard and mouse keys can be changed under Settings > Controls.[/color]" \
		% UIKit.DIM.to_html(false)


func toggle_tutorial() -> void:
	if toggle_button.text == "Skip tutorial":
		Tutorial.skip()
	else:
		Tutorial.restart()
	for t in get_tree().get_nodes_in_group("tutorial"):
		(t as Tutorial).refresh()
	refresh()


func focus_first() -> void:
	var first: Button = entries.get(_shown, null)
	if first == null and not entries.is_empty():
		first = entries.values()[0]
	if first != null:
		first.grab_focus.call_deferred()


func _recenter() -> void:
	var parent := get_parent() as Control
	if parent == null:
		return
	reset_size()
	var area := parent.size if parent.size != Vector2.ZERO else get_viewport_rect().size
	position = ((area - size) * 0.5).max(Vector2.ZERO)


func close() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Bound method (not a lambda), so the connection dies with this node.
func _on_input_device_changed(_pad: bool) -> void:
	show_entry(_shown)
