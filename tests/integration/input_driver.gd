extends Node
## Drives the game with synthetic keyboard/mouse events (same path as real input):
## menu buttons -> new character -> movement, dodge, skills, panels, pause.

var failures: Array = []


## The driver goes through the real menu and shrine, which write save slot 0. The player's own
## slot-0 files are kept here and put back at the end (Day 20), and the shrine check starts from an
## empty slot so it proves the save really happened.
var _kept: Dictionary = {}


func _ready() -> void:
	for f in _slot0_files():
		if FileAccess.file_exists(f):
			_kept[f] = FileAccess.get_file_as_bytes(f)
			DirAccess.remove_absolute(f)
	await get_tree().process_frame
	await _run()


func _slot0_files() -> Array:
	return [SaveManager.slot_path(0), SaveManager.backup_path(0)]


func _restore_slot0() -> void:
	for f in _slot0_files():
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	for f in _kept:
		var w := FileAccess.open(f, FileAccess.WRITE)
		if w != null:
			w.store_buffer(_kept[f])
			w.close()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _check(cond: bool, msg: String) -> void:
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		failures.append(msg)


func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)


func _tap(code: Key) -> void:
	_key(code, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_key(code, false)
	await get_tree().process_frame


func _click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	Input.parse_input_event(m)
	await get_tree().process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = pos
		e.global_position = pos
		e.button_index = button
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame


## VS-04: gamepad events, as a controller sends them.
func _pad(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	e.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(e)


func _pad_tap(button: JoyButton) -> void:
	_pad(button, true)
	await _wait(0.08)
	_pad(button, false)
	await _wait(0.12)


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _find_button(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with(text) and (b as Button).is_visible_in_tree():
			return b
	return null


func _button_centre(b: Button) -> Vector2:
	# GUI coordinates -> window coordinates (canvas_items stretch)
	var r := b.get_global_rect()
	return get_viewport().get_screen_transform() * r.get_center()


## VS-04: the same camp played with a controller – stick, trigger, a dialogue chosen by focus, pause.
func _gamepad(area: Node, p: Player, used: Array) -> void:
	var ui = area.get("ui")
	var start := p.global_position
	_axis(JOY_AXIS_LEFT_Y, -0.95)
	await _wait(0.8)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(0.1)
	_check(InputDevice.pad, "the stick switches the game to the gamepad")
	var moved := p.global_position - start
	_check(moved.length() > 0.5 and moved.x < 0.0 and moved.z < 0.0, "left stick moves up-screen %s" % str(moved))
	_check(ui.hud.slots[0].key_text == "RT" and ui.hud.help_label.text.contains("Start Menu"), "HUD shows pad buttons")
	var used0: int = used[0]
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(0.4)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _wait(0.4)
	_check(used[0] > used0, "RT uses the basic attack")
	# talk to Captain Marr with B, take Q1 with A twice (focus navigation), leave with B
	var marr: Interactable = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Interactable and (n as Interactable).npc_id == "captain_marr":
			marr = n
	_check(marr != null, "Captain Marr stands in the camp")
	if marr == null:
		return
	QuestManager.reset()
	p.global_position = marr.global_position + marr.global_basis.z.normalized() * 1.5 + Vector3(0, 0.1, 0)
	await _wait(0.4)
	_check(ui.hud.prompt.text.begins_with("(B) "), "the prompt names the pad button (%s)" % ui.hud.prompt.text)
	await _pad_tap(JOY_BUTTON_B)
	await _wait(0.3)
	_check(ui.dialogue.visible and ui.dialogue.npc_id == "captain_marr", "B talks to Marr")
	var focus := get_viewport().gui_get_focus_owner()
	_check(focus is Button and (focus as Button).text == "[!] Smoke over Hollowbrook",
		"the offer has focus (%s)" % (focus.get("text") if focus != null else "none"))
	var pos0 := p.global_position
	await _pad_tap(JOY_BUTTON_A)  # open the offer (A presses the focused button, no dodge)
	await _wait(0.2)
	_check(p.global_position.distance_to(pos0) < 0.3, "A in the dialogue does not dodge")
	focus = get_viewport().gui_get_focus_owner()
	_check(focus is Button and (focus as Button).text.begins_with("Accept"), "the offer page focuses Accept (%s, page '%s')" % [
		focus.get("text") if focus != null else "none", ui.dialogue._text.text.substr(0, 40)])
	await _pad_tap(JOY_BUTTON_A)
	await _wait(0.2)
	_check(QuestManager.status("q1_smoke") == "active", "Q1 accepted with the controller")
	await _pad_tap(JOY_BUTTON_B)
	await _wait(0.2)
	_check(not ui.dialogue.visible and not GamepadCursor.menu_focus, "B leaves the dialogue and returns the pad")
	await _pad_tap(JOY_BUTTON_START)
	await _wait(0.1)
	_check(get_tree().paused and ui.pause_menu.visible, "Start pauses")
	await _pad_tap(JOY_BUTTON_START)
	await _wait(0.1)
	_check(not get_tree().paused, "Start resumes")


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.slot_path(0)))
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(0.8)
	var menu := get_tree().current_scene
	var nb := _find_button(menu, "New Character")
	_check(nb != null, "menu has New Character")
	await _click(_button_centre(nb))
	await _wait(0.3)
	var rb := _find_button(menu, "Ranger")
	_check(rb != null, "class buttons visible after click")
	await _click(_button_centre(rb))
	await _wait(0.2)
	_check(menu.get("selected") == "ranger", "clicking Ranger selects it")
	await _click(_button_centre(_find_button(menu, "Begin")))
	await _wait(2.0)
	var area := get_tree().current_scene
	_check(area.get("area_id") == "hub", "Begin loads the camp")
	var p: Player = area.get("player")
	_check(p != null and GameState.class_id == "ranger", "ranger spawned")
	# movement
	var start := p.global_position
	var f0 := Engine.get_physics_frames()
	_key(KEY_W, true)
	await _wait(0.8)
	_key(KEY_W, false)
	# expected distance from the physics steps that actually ran (software GL can run at ~2 fps)
	var expected := p.move_speed * float(Engine.get_physics_frames() - f0) / Engine.physics_ticks_per_second
	await _wait(0.1)
	var moved := p.global_position - start
	_check(moved.length() > 0.5 and moved.length() > expected * 0.7,
		"W moves the player (%.2f m, expected ~%.2f m)" % [moved.length(), expected])
	_check(moved.x < 0.0 and moved.z < 0.0, "W moves up-screen (camera relative) %s" % str(moved))
	_check(p.visual.current == "Idle", "back to Idle after release (%s)" % p.visual.current)
	# dodge
	var before := p.global_position
	_key(KEY_D, true)
	await get_tree().process_frame
	var inv_seen := [false]
	var probe := func(): inv_seen[0] = inv_seen[0] or p.combatant.invulnerable
	get_tree().physics_frame.connect(probe)
	await _tap(KEY_SPACE)
	await _wait(0.7)
	get_tree().physics_frame.disconnect(probe)
	_check(inv_seen[0], "dodge grants i-frames")
	_key(KEY_D, false)
	_check(p.global_position.distance_to(before) > 3.0, "dodge travels (%.2f m)" % p.global_position.distance_to(before))
	_check(not p.combatant.invulnerable, "i-frames end")
	# skill via mouse
	var used := [0]
	p.runner.skill_used.connect(func(_s, _k, _t): used[0] += 1)
	await _click(get_viewport().get_visible_rect().size * Vector2(0.7, 0.4))
	await _wait(0.5)
	_check(used[0] >= 1, "LMB uses the basic attack")
	var mana0 := p.combatant.mana
	await _click(get_viewport().get_visible_rect().size * Vector2(0.3, 0.4), MOUSE_BUTTON_RIGHT)
	await _wait(0.6)
	_check(used[0] >= 2 and p.combatant.mana < mana0 + 0.5, "RMB uses skill 2 and spends mana")
	await _tap(KEY_Q)
	await _wait(0.7)
	_check(used[0] >= 3, "Q uses skill 3")
	# flask
	p.combatant.life = p.combatant.max_life() * 0.3
	var life0 := p.combatant.life
	await _tap(KEY_1)
	await _wait(1.5)
	_check(p.combatant.life > life0 + 5.0, "1 drinks a life flask")
	# panels
	var ui = area.get("ui")
	await _tap(KEY_I)
	await _wait(0.1)
	_check(ui.inventory.visible, "I opens inventory")
	var used_before: int = used[0]
	# click inside the panel wherever the layout placed it (UILayout, Day 17)
	await _click(get_viewport().get_screen_transform() * ui.inventory.get_global_rect().get_center())
	await _wait(0.4)
	_check(used[0] == used_before, "clicks on the inventory do not fire skills")
	await _tap(KEY_ESCAPE)
	await _wait(0.1)
	_check(not ui.inventory.visible and not get_tree().paused, "Esc closes panels first")
	await _tap(KEY_P)
	await _wait(0.1)
	_check(ui.passives.visible, "P opens passive tree")
	await _tap(KEY_P)
	await _tap(KEY_ESCAPE)
	await _wait(0.1)
	_check(get_tree().paused and ui.pause_menu.visible, "Esc pauses")
	await _tap(KEY_ESCAPE)
	await _wait(0.1)
	_check(not get_tree().paused, "Esc resumes")
	# interact: walk to shrine via F (VS-01c: the shrine is found by kind; stand in front of it)
	var shrine: Node3D = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Interactable and (n as Interactable).kind == "shrine":
			shrine = n
	_check(shrine != null, "the camp has a shrine")
	if shrine != null:
		p.global_position = shrine.global_position + shrine.global_basis.z.normalized() * 1.6 + Vector3(0, 0.1, 0)
	for f in _slot0_files():  # "Begin" already saved: start empty so the check proves the shrine save
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	await _wait(0.3)
	await _tap(KEY_F)
	await _wait(0.3)
	_check(SaveManager.has_save(0), "F at the shrine saves the game")
	await _gamepad(area, p, used)
	print("INPUT RESULT: %d failures" % failures.size())
	_restore_slot0()
	get_tree().quit(1 if failures.size() > 0 else 0)
