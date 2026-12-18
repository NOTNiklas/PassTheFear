class_name SettingsPanel
extends PanelContainer
## Options window (pause menu and main menu), in three tabs:
## - General: one row per display/audio `Settings` key, a slider (or a choice for the effects tier).
## - Gameplay (QA-04/05): toggles and the loot filter (Settings.GAMEPLAY_KEYS).
## - Controls (QA-05): one row per rebindable keyboard/mouse action; press the button, then a key or
##   mouse button. A key another action used swaps with it. Esc cancels the capture.
## Every change applies immediately and saves. Keyboard/gamepad: up/down moves between rows, left/right
## changes the value, cancel closes.

signal closed

const TABS := ["General", "Gameplay", "Controls"]
const BODY_H := 340.0

var rows: Dictionary = {}  # key -> Range, OptionButton or CheckButton
var bind_buttons: Dictionary = {}  # action -> Button
var tab_buttons: Array[Button] = []
var pages: Array[Control] = []
var tab := 0
## The action waiting for a key press ("" = none).
var capturing := ""
var _values: Dictionary = {}  # key -> value Label
var _status: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(560, 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var t := UIKit.label("Settings", 24, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	for i in TABS.size():
		var idx := i
		var b := UIKit.button(TABS[i], func(): show_tab(idx), 16)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(130, 0)
		tabs.add_child(b)
		tab_buttons.append(b)
	v.add_child(HSeparator.new())
	var general := _page(v)
	for key in Settings.DEFAULTS:
		if not Settings.GAMEPLAY_KEYS.has(key):
			general.add_child(_row(key))
	var gameplay := _page(v)
	for key in Settings.GAMEPLAY_KEYS:
		gameplay.add_child(_row(key))
	var controls := _page(v, true)
	for a in Settings.REBINDABLE:
		if InputMap.has_action(a):
			controls.add_child(_bind_row(a))
	v.add_child(HSeparator.new())
	_status = UIKit.label("", 14, UIKit.DIM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	h.add_child(UIKit.button("Reset to defaults", reset_tab, 16))
	h.add_child(UIKit.button("Back", close, 16))
	v.add_child(h)
	UIKit.focusable(self)
	Settings.changed.connect(func(_k, _v): refresh())
	InputDevice.changed.connect(_on_input_device_changed)
	visibility_changed.connect(func():
		capturing = ""
		if visible:
			show_tab(0)
			refresh()
			_recenter.call_deferred())
	show_tab(0)


## A page of rows; the Controls page scrolls (twenty actions do not fit the window).
func _page(parent: Control, scroll: bool = false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10 if not scroll else 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if scroll:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(530, BODY_H)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.follow_focus = true
		sc.add_child(box)
		parent.add_child(sc)
		pages.append(sc)
	else:
		box.custom_minimum_size = Vector2(530, BODY_H)
		parent.add_child(box)
		pages.append(box)
	return box


func show_tab(i: int) -> void:
	tab = clampi(i, 0, pages.size() - 1)
	capturing = ""
	for k in pages.size():
		pages[k].visible = k == tab
		tab_buttons[k].set_pressed_no_signal(k == tab)
		tab_buttons[k].add_theme_color_override("font_color", UIKit.GOLD if k == tab else UIKit.DIM)
		tab_buttons[k].add_theme_stylebox_override("normal",
			UITheme.box("button_pressed" if k == tab else "button_normal", "button"))
	_status.text = "Press a button, then the new key or mouse button. Esc cancels." if tab == 2 else ""
	if visible:
		focus_first()


func _row(key: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UIKit.label(Settings.LABELS.get(key, key), 16)
	l.custom_minimum_size = Vector2(230, 0)
	h.add_child(l)
	var ctl: Control
	var def: Variant = Settings.DEFAULTS[key]
	if key == "fx_quality" or key == "loot_filter":
		var ob := OptionButton.new()
		for n in (Vfx.QUALITY_NAMES if key == "fx_quality" else Settings.LOOT_FILTER_NAMES):
			ob.add_item(n)
		ob.item_selected.connect(func(i: int): Settings.set_value(key, i))
		ob.custom_minimum_size = Vector2(220, 0)
		ctl = ob
	elif def is bool:
		var cb := CheckButton.new()
		cb.toggled.connect(func(on: bool): Settings.set_value(key, on))
		ctl = cb
	else:
		var r: Array = Settings.RANGES[key]
		var s := HSlider.new()
		s.min_value = float(r[0])
		s.max_value = float(r[1])
		s.step = float(r[2])
		s.custom_minimum_size = Vector2(200, 24)
		s.value_changed.connect(func(x: float): Settings.set_value(key, x))
		ctl = s
	ctl.focus_mode = Control.FOCUS_ALL
	ctl.name = key
	UIKit.tip(ctl, HELP.get(key, ""))
	h.add_child(ctl)
	var val := UIKit.label("", 16, UIKit.GOLD)
	val.custom_minimum_size = Vector2(60, 0)
	h.add_child(val)
	rows[key] = ctl
	_values[key] = val
	return h


func _bind_row(action: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UIKit.label(Settings.ACTION_NAMES.get(action, action), 16)
	l.custom_minimum_size = Vector2(250, 0)
	h.add_child(l)
	var b := UIKit.button("", func(): start_capture(action), 15)
	b.custom_minimum_size = Vector2(150, 0)
	b.name = action
	h.add_child(b)
	var pad := UIKit.label("", 14, UIKit.DIM)
	pad.custom_minimum_size = Vector2(90, 0)
	h.add_child(pad)
	bind_buttons[action] = b
	_values["bind_" + action] = pad
	return h


const HELP := {
	"ui_scale": "Size of the in-game interface (HUD, panels, tooltips). Panels stay on screen at every size; the title screen keeps its full size.",
	"fx_quality": "Low / Medium / High: particle amounts and the cap on simultaneous effects.",
	"vol_master": "Overall volume.",
	"vol_music": "Background music.",
	"vol_sfx": "Combat, interface and loot sounds.",
	"vol_ambience": "Area ambience (wind, embers, crypt).",
	"screen_shake": "Camera shake on heavy hits, crits and boss attacks (0 turns it off).",
	"vibration": "Gamepad rumble when you are hit, on boss attacks, deaths and level-ups (0 turns it off).",
	"tutorial_hints": "The guided first steps and the one-time hints, for every character. The Help page of the menu lists them all.",
	"damage_numbers": "Floating damage numbers over enemies and you. Reaction names still show.",
	"loot_filter": "Hides the name and light beam of low items on the ground. Hold the label key to show them all.",
	"always_show_labels": "Show the name of every item on the ground, not only near you or while the label key is held.",
	"auto_pickup": "Walk over shards and crafting materials to pick them up.",
}


func refresh() -> void:
	for key in rows:
		var v = Settings.get_value(key)
		var c: Control = rows[key]
		if c is OptionButton:
			(c as OptionButton).select(int(v))
			_values[key].text = ""
		elif c is CheckButton:
			(c as CheckButton).set_pressed_no_signal(bool(v))
			_values[key].text = "On" if bool(v) else "Off"
		else:
			(c as Range).set_value_no_signal(float(v))
			_values[key].text = ("%d %%" % int(round(float(v) * 100.0)))
	for a in bind_buttons:
		(bind_buttons[a] as Button).text = "Press a key..." if capturing == a else InputDevice.label(a, false)
		var pl := "Left stick" if str(a).begins_with("move_") else InputDevice.label(a, true)
		(_values["bind_" + a] as Label).text = "Pad: " + pl if pl != "–" else ""


func start_capture(action: String) -> void:
	capturing = action
	_status.text = "Press the new key for \"%s\" (Esc cancels)." % Settings.ACTION_NAMES.get(action, action)
	refresh()


## Takes the captured key or mouse button (called from _input while capturing). Returns true if bound.
func capture(e: InputEvent) -> bool:
	if capturing == "":
		return false
	var action := capturing
	capturing = ""
	var swapped := Settings.bind(action, e)
	_status.text = "%s: %s" % [Settings.ACTION_NAMES.get(action, action), InputDevice.label(action, false)]
	if swapped != "":
		_status.text += "   (swapped with %s)" % Settings.ACTION_NAMES.get(swapped, swapped)
	refresh()
	return true


func _input(event: InputEvent) -> void:
	if not visible or capturing == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE or (event as InputEventKey).keycode == KEY_ESCAPE:
			capturing = ""
			_status.text = "Cancelled."
			refresh()
			return
		var k := InputEventKey.new()
		k.physical_keycode = (event as InputEventKey).physical_keycode if (event as InputEventKey).physical_keycode != KEY_NONE \
			else (event as InputEventKey).keycode
		capture(k)
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		var m := InputEventMouseButton.new()
		m.button_index = (event as InputEventMouseButton).button_index
		capture(m)


func reset_tab() -> void:
	if tab == 2:
		Settings.reset_binds()
		_status.text = "Keys reset to the defaults."
	else:
		for key in (Settings.GAMEPLAY_KEYS if tab == 1 else Settings.DEFAULTS.keys()):
			if tab == 0 and Settings.GAMEPLAY_KEYS.has(key):
				continue
			Settings.set_value(key, Settings.DEFAULTS[key])
	refresh()


func focus_first() -> void:
	var first: Control = null
	match tab:
		0:
			first = rows.get("ui_scale")
		1:
			first = rows.get(Settings.GAMEPLAY_KEYS[0])
		2:
			first = bind_buttons.get(Settings.REBINDABLE[0])
	if first != null:
		first.grab_focus()


## Centres the window in its parent (the pause dim or the title screen) once its size is known.
func _recenter() -> void:
	var parent := get_parent() as Control
	if parent == null:
		return
	reset_size()
	var area := parent.size if parent.size != Vector2.ZERO else get_viewport_rect().size
	position = ((area - size) * 0.5).max(Vector2.ZERO)


func close() -> void:
	visible = false
	capturing = ""
	Tooltips.hide_tip()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif visible and event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_LEFT_SHOULDER or jb == JOY_BUTTON_RIGHT_SHOULDER:  # LB/RB switch tabs
			show_tab((tab + (1 if jb == JOY_BUTTON_RIGHT_SHOULDER else -1) + pages.size()) % pages.size())
			get_viewport().set_input_as_handled()


## Bound method (not a lambda), so the connection dies with this node.
func _on_input_device_changed(_pad: bool) -> void:
	refresh()
