class_name GamepadCursor
extends Control
## Virtual mouse for the mouse-driven panels (inventory grid, passive tree, stash, crafting,
## skills). While a panel is open and the player uses a gamepad: left stick moves this cursor,
## A = left click, X = right click, right stick up/down = mouse wheel (tree zoom), B closes the
## panels. The cursor sends ordinary mouse events, so every panel, hover and tooltip works the
## same as with a mouse. Buttons-only menus (pause, settings, main menu) use focus navigation
## instead. A real mouse movement hands control back to the mouse.

signal close_requested

## True while the cursor owns the gamepad: the player ignores the sticks (Player._move_input).
static var captured := false
## VS-04: a focus menu (dialogue, waypoint travel) is open on the gamepad: the D-pad/stick move the
## button focus, A presses, B closes; the player ignores the pad meanwhile (GameUI sets it).
static var menu_focus := false

const SPEED := 1100.0  # canvas px / s at full deflection
const DEADZONE := 0.2
const SCROLL_REPEAT := 0.12

var panels: Array = []  # Controls; the cursor works while any of them is visible
var active := false
var pos := Vector2(800, 450)
var _scroll_cd := 0.0
var _last_window_pos := Vector2(-999, -999)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(26, 26)
	z_index = 100
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	captured = false


func any_open() -> bool:
	for p in panels:
		if (p as Control).visible:
			return true
	return false


## Called from GameUI._input. Returns true when the event was used (caller marks it handled).
func handle(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if active and mm.position.distance_to(_last_window_pos) > 3.0 and mm.relative.length() > 2.0:
			_set_active(false)  # a real mouse took over
		return false
	if not any_open():
		return false
	var is_pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion
		and absf((event as InputEventJoypadMotion).axis_value) > DEADZONE)
	if not is_pad:
		return false
	if not active:
		pos = get_viewport().get_mouse_position()
		_set_active(true)
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		match jb.button_index:
			JOY_BUTTON_A:
				click(MOUSE_BUTTON_LEFT, jb.pressed)
				return true
			JOY_BUTTON_X:
				click(MOUSE_BUTTON_RIGHT, jb.pressed)
				return true
			JOY_BUTTON_B:
				if jb.pressed:
					close_requested.emit()
				return true
		return false  # panel toggles (Back, LB, D-pad, Start) stay actions for GameUI
	return true  # stick motion belongs to the cursor while a panel is open


func _process(delta: float) -> void:
	if active and not any_open():
		_set_active(false)
	if not active:
		return
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if v.length() > DEADZONE:
		move_by(v * v.length() * SPEED * delta)
	var sy := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	_scroll_cd -= delta
	if absf(sy) > 0.5 and _scroll_cd <= 0.0:
		_scroll_cd = SCROLL_REPEAT
		var wheel := MOUSE_BUTTON_WHEEL_UP if sy < 0.0 else MOUSE_BUTTON_WHEEL_DOWN
		click(wheel, true)
		click(wheel, false)


## Moves the cursor (canvas units) and sends the matching mouse motion.
func move_by(d: Vector2) -> void:
	var view := get_viewport_rect().size
	var np := (pos + d).clamp(Vector2.ZERO, view - Vector2.ONE)
	var rel := np - pos
	pos = np
	position = pos
	var e := InputEventMouseMotion.new()
	_fill(e)
	e.relative = rel
	Input.parse_input_event(e)
	queue_redraw()


func click(button: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	_fill(e)
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)


func _fill(e: InputEventMouse) -> void:
	var wp := get_viewport().get_screen_transform() * pos
	_last_window_pos = wp
	e.position = wp
	e.global_position = wp


func _set_active(on: bool) -> void:
	active = on
	captured = on
	visible = on
	position = pos
	if on:
		move_by(Vector2.ZERO)


func _draw() -> void:
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 20), Vector2(5, 15), Vector2(9, 24),
		Vector2(12, 22), Vector2(8, 14), Vector2(15, 14)])
	draw_colored_polygon(pts, UIKit.GOLD)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.1, 0.07, 0.03), 1.5, true)
