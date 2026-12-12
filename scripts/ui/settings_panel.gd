class_name SettingsPanel
extends PanelContainer
## Options window (pause menu and main menu). One row per `Settings` key: a slider (or a choice
## for the effects tier) that applies immediately and saves. Keyboard/gamepad: up/down moves
## between rows, left/right changes the value, cancel closes.

signal closed

var rows: Dictionary = {}  # key -> Range or OptionButton
var _values: Dictionary = {}  # key -> value Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(520, 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var t := UIKit.label("Settings", 24, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(HSeparator.new())
	for key in Settings.DEFAULTS:
		v.add_child(_row(key))
	v.add_child(HSeparator.new())
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	h.add_child(UIKit.button("Reset to defaults", func():
		Settings.reset_defaults()
		refresh(), 16))
	h.add_child(UIKit.button("Back", close, 16))
	v.add_child(h)
	UIKit.focusable(self)
	Settings.changed.connect(func(_k, _v): refresh())
	visibility_changed.connect(func():
		if visible:
			refresh()
			focus_first())


func _row(key: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UIKit.label(Settings.LABELS.get(key, key), 16)
	l.custom_minimum_size = Vector2(170, 0)
	h.add_child(l)
	var r: Array = Settings.RANGES[key]
	var ctl: Control
	if key == "fx_quality":
		var ob := OptionButton.new()
		for n in Vfx.QUALITY_NAMES:
			ob.add_item(n)
		ob.item_selected.connect(func(i: int): Settings.set_value(key, i))
		ob.custom_minimum_size = Vector2(220, 0)
		ctl = ob
	else:
		var s := HSlider.new()
		s.min_value = float(r[0])
		s.max_value = float(r[1])
		s.step = float(r[2])
		s.custom_minimum_size = Vector2(220, 24)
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


const HELP := {
	"ui_scale": "Size of the in-game interface (HUD, panels, tooltips). Panels stay on screen at every size; the title screen keeps its full size.",
	"fx_quality": "Low / Medium / High: particle amounts and the cap on simultaneous effects.",
	"vol_master": "Overall volume.",
	"vol_music": "Background music.",
	"vol_sfx": "Combat, interface and loot sounds.",
	"vol_ambience": "Area ambience (wind, embers, crypt).",
	"screen_shake": "Camera shake on heavy hits, crits and boss attacks (0 turns it off).",
	"vibration": "Gamepad rumble when you are hit, on boss attacks, deaths and level-ups (0 turns it off).",
}


func refresh() -> void:
	for key in rows:
		var v = Settings.get_value(key)
		var c: Control = rows[key]
		if c is OptionButton:
			(c as OptionButton).select(int(v))
			_values[key].text = ""
		else:
			(c as Range).set_value_no_signal(float(v))
			_values[key].text = ("%d %%" % int(round(float(v) * 100.0)))


func focus_first() -> void:
	if rows.has("ui_scale"):
		(rows["ui_scale"] as Control).grab_focus()


func close() -> void:
	visible = false
	Tooltips.hide_tip()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
