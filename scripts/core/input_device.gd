extends Node
## Autoload `InputDevice` (VS-04): which device the player is using right now, button labels for it,
## and controller rumble.
## - `pad` follows the last real input: a button or a stick past the deadzone switches to the gamepad,
##   a key, a click or a real mouse movement switches back. `changed` fires on every switch, and every
##   prompt in the game (interaction prompt, skill bar keys, flask keys, the help line, the passive point
##   reminder, the title screen's controls line) relabels itself.
## - `label(action)` reads the binding from the InputMap, so the labels can never disagree with the real
##   controls: the first key or mouse button for keyboard/mouse, the first joypad button or trigger for
##   the gamepad.
## - `rumble(weak, strong, seconds)` vibrates the active gamepad, scaled by the Vibration setting; it
##   does nothing on keyboard/mouse.

signal changed(pad: bool)

const DEADZONE := 0.35
const PAD_BUTTONS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Home",
	JOY_BUTTON_DPAD_UP: "D-pad ↑", JOY_BUTTON_DPAD_DOWN: "D-pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-pad ←", JOY_BUTTON_DPAD_RIGHT: "D-pad →",
}
const PAD_AXES := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const MOUSE_BUTTONS := {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB",
	MOUSE_BUTTON_WHEEL_UP: "Wheel ↑", MOUSE_BUTTON_WHEEL_DOWN: "Wheel ↓"}

var pad := false
## The joypad that sent the last pad event (rumble goes there).
var joy_id := 0
## Rumble calls made (tests read it; no vibration hardware in CI).
var rumbles := 0
var last_rumble := Vector3.ZERO  # weak, strong, seconds (after the setting's scale)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_pad_accept()


## Godot's built-in ui_accept has no gamepad button: A must press the focused button in every focus menu
## (title, pause, settings, death, dialogue, waypoints). In-game panels have no focusable buttons, so A
## still dodges in play.
static func ensure_pad_accept() -> void:
	for e in InputMap.action_get_events("ui_accept"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A:
			return
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.device = -1  # any controller
	InputMap.action_add_event("ui_accept", a)


func _input(event: InputEvent) -> void:
	note(event)


## Updates the active device from an input event (also used by tests).
func note(event: InputEvent) -> void:
	var to_pad := pad
	if event is InputEventJoypadButton:
		to_pad = true
		joy_id = event.device
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > DEADZONE:
		to_pad = true
		joy_id = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		to_pad = false
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0:
		to_pad = false
	set_pad(to_pad)


func set_pad(on: bool) -> void:
	if on == pad:
		return
	pad = on
	changed.emit(pad)


## The label of the first binding of `action` for the active device ("F", "B", "LMB", "RT", ...).
func label(action: String, for_pad: Variant = null) -> String:
	var want_pad: bool = pad if for_pad == null else bool(for_pad)
	if not InputMap.has_action(action):
		return action
	for e in InputMap.action_get_events(action):
		if want_pad:
			if e is InputEventJoypadButton and PAD_BUTTONS.has((e as InputEventJoypadButton).button_index):
				return PAD_BUTTONS[(e as InputEventJoypadButton).button_index]
			if e is InputEventJoypadMotion and PAD_AXES.has((e as InputEventJoypadMotion).axis):
				return PAD_AXES[(e as InputEventJoypadMotion).axis]
		else:
			if e is InputEventKey:
				var k := e as InputEventKey
				var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
				return OS.get_keycode_string(code)
			if e is InputEventMouseButton and MOUSE_BUTTONS.has((e as InputEventMouseButton).button_index):
				return MOUSE_BUTTONS[(e as InputEventMouseButton).button_index]
	return "–"


## "[F] text" / "(B) text": a prompt with the active device's button. Gamepad buttons get round
## brackets, keys square ones, so the two never read alike.
func prompt(action: String, text: String) -> String:
	var l := label(action)
	return ("(%s) " % l if pad else "[%s] " % l) + text


## Vibrates the active gamepad. weak/strong 0..1 (the high- and low-frequency motors), seconds.
func rumble(weak: float, strong: float, seconds: float) -> void:
	if not pad:
		return
	var scale := float(Settings.get_value("vibration"))
	if scale <= 0.0:
		return
	last_rumble = Vector3(clampf(weak * scale, 0.0, 1.0), clampf(strong * scale, 0.0, 1.0), seconds)
	rumbles += 1
	Input.start_joy_vibration(joy_id, last_rumble.x, last_rumble.y, seconds)
