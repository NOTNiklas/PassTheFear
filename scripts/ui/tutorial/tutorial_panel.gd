class_name TutorialPanel
extends Control
## QA-04: the non-blocking tutorial card on the left of the HUD and the first-occurrence hint toasts
## under it. Neither takes input except the card's "Skip tutorial" link and the toast's "Got it"; play
## goes on underneath. Key glyphs follow the active device (InputDevice) and relabel on a switch.
## GameUI hides the whole column while the pause menu or a left-hand panel is open.

const WIDTH := 372.0
const HINT_TIME := 10.0
const ACCENT := UIPalette.EMBER_500

var tutorial: Tutorial
var card: PanelContainer
var card_kicker: Label
var card_title: Label
var card_text: RichTextLabel
var pips: Control
var skip_button: Button
var toast: PanelContainer
var toast_title: Label
var toast_text: RichTextLabel
var _hints: Array[Dictionary] = []
var _hint_t := 0.0
var _step: Dictionary = {}
var _hint: Dictionary = {}
var _tween: Tween
var _toast_tween: Tween
## True while the death screen is up: the step card steps aside, hints still show.
var quiet := false:
	set(v):
		if v != quiet:
			quiet = v
			card.visible = not v and not _step.is_empty()
			card.modulate.a = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	size = Vector2(WIDTH, 360)


func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(col)
	card = _make_card(true)
	col.add_child(card)
	toast = _make_card(false)
	col.add_child(toast)
	card.visible = false
	toast.visible = false
	InputDevice.changed.connect(_on_input_device_changed)
	Settings.changed.connect(func(k: String, _v: Variant):
		if k == "tutorial_hints" or k == "keys":
			_relabel()
			if tutorial != null:
				tutorial.refresh())


## Connects the panel to a Tutorial and shows its current step.
func bind(t: Tutorial) -> void:
	tutorial = t
	t.step_changed.connect(show_step)
	t.hint_shown.connect(queue_hint)
	show_step(t.next_step())


func _make_card(is_step: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UIKit.panel_style().duplicate() as StyleBox
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).bg_color.a = 0.9
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var bar := ColorRect.new()  # ember accent along the left edge (steps) / bronze (hints)
	bar.color = ACCENT if is_step else UIPalette.BRONZE_300
	bar.custom_minimum_size = Vector2(3, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var kicker := UIKit.label("TUTORIAL" if is_step else "HINT", 12, UIPalette.BRONZE_300)
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(kicker)
	var title := UIKit.label("", 22, UIKit.GOLD)
	v.add_child(title)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.custom_minimum_size = Vector2(WIDTH - 48, 0)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_size_override("normal_font_size", 15)
	rt.add_theme_font_size_override("bold_font_size", 15)
	rt.add_theme_color_override("default_color", UIKit.TEXT)
	rt.add_theme_constant_override("line_separation", 3)
	v.add_child(rt)
	if is_step:
		card_kicker = kicker
		card_title = title
		card_text = rt
		var foot := HBoxContainer.new()
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(foot)
		pips = _Pips.new()
		pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(pips)
		skip_button = _link("Skip tutorial", skip)
		foot.add_child(skip_button)
	else:
		toast_title = title
		toast_text = rt
		top.add_child(_link("Got it", dismiss_hint))
	return p


## A small text button that reads as a link (the panels' bronze button would be too loud here).
func _link(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UIKit.DIM)
	b.add_theme_color_override("font_hover_color", UIKit.GOLD)
	b.add_theme_color_override("font_pressed_color", UIKit.GOLD)
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, empty)
	b.pressed.connect(cb)
	return b


func show_step(step: Dictionary) -> void:
	_step = step
	if step.is_empty():
		if card.visible:
			_fade(card, false)
		return
	_relabel()
	if not quiet:
		_fade(card, true)


func queue_hint(hint: Dictionary) -> void:
	_hints.append(hint)
	if _hint.is_empty():
		_next_hint()


func dismiss_hint() -> void:
	_hint = {}
	_hint_t = 0.0
	if _hints.is_empty():
		_fade(toast, false)
	else:
		_next_hint()


func _next_hint() -> void:
	if _hints.is_empty():
		return
	_hint = _hints.pop_front()
	_hint_t = HINT_TIME
	_relabel()
	_fade(toast, true)


func skip() -> void:
	Tutorial.skip()
	_hints.clear()
	_hint = {}
	if tutorial != null:
		tutorial.refresh()
	_fade(card, false)
	_fade(toast, false)
	EventBus.message.emit("Tutorial skipped. Every tip stays on the Help page of the menu.", UIKit.DIM)


func _relabel() -> void:
	if not _step.is_empty():
		card_title.text = str(_step.get("title", ""))
		card_text.text = Tutorial.format(str(_step.get("text", "")))
		var steps := Tutorial.data().steps
		var done := 0
		for s in steps:
			if Tutorial.is_done(str(s.get("id", ""))):
				done += 1
		card_kicker.text = "TUTORIAL   %d / %d" % [done + 1, steps.size()]
		(pips as _Pips).total = steps.size()
		(pips as _Pips).done = done
		pips.queue_redraw()
	if not _hint.is_empty():
		toast_title.text = str(_hint.get("title", ""))
		toast_text.text = Tutorial.format(str(_hint.get("text", "")))


func _fade(c: Control, on: bool) -> void:
	var tw := c.create_tween()
	if c == card:
		if _tween != null:
			_tween.kill()
		_tween = tw
	else:
		if _toast_tween != null:
			_toast_tween.kill()
		_toast_tween = tw
	if on:
		c.visible = true
		c.modulate.a = 0.0
		c.position.x = -14.0
		tw.set_parallel(true)
		tw.tween_property(c, "modulate:a", 1.0, 0.28)
		tw.tween_property(c, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(c, "modulate:a", 0.0, 0.3)
		tw.tween_callback(func(): c.visible = false)


func _process(delta: float) -> void:
	if _hint.is_empty():
		return
	_hint_t -= delta
	if _hint_t <= 0.0:
		dismiss_hint()


## Progress pips: one per step, gold when done, ember for the current one.
class _Pips extends Control:
	var total := 0
	var done := 0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in total:
			var c := Vector2(5.0 + i * 13.0, size.y * 0.5)
			if i < done:
				draw_circle(c, 3.5, UIPalette.GOLD_200)
			elif i == done:
				draw_circle(c, 4.0, UIPalette.EMBER_500)
				draw_arc(c, 6.0, 0.0, TAU, 20, Color(UIPalette.EMBER_300, 0.5), 1.0, true)
			else:
				draw_arc(c, 3.5, 0.0, TAU, 16, UIPalette.ASH_400, 1.2, true)


## Bound method (not a lambda), so the connection dies with this node.
func _on_input_device_changed(_pad: bool) -> void:
	_relabel()
