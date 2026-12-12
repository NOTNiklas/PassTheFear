extends RefCounted
## VS-04 controller support:
## - the active device follows the last real input and every prompt relabels for it (interaction prompt,
##   skill bar, flasks, help line, passive point reminder, title screen controls line);
## - labels come from the input map for both devices;
## - rumble: scaled by the setting, only on the gamepad, hit strength by share of life, throttled;
## - dialogue and waypoint menus work by focus on the pad (first button focused, the player ignores the
##   pad, B closes) and stay untouched for mouse/keyboard;
## - a character name without a keyboard.

var runner


func _new_char(cid: String) -> void:
	GameState.new_character(cid, "Pad")
	QuestManager.reset()


func _button(idx: int, pressed: bool = true) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = idx
	e.pressed = pressed
	return e


func _restore() -> void:
	InputDevice.set_pad(false)
	GamepadCursor.menu_focus = false
	Settings.set_value("vibration", 1.0, false)


func test_device_tracking_and_labels() -> void:
	_restore()
	var switches: Array = []
	var cb := func(p: bool): switches.append(p)
	InputDevice.changed.connect(cb)
	InputDevice.note(_button(JOY_BUTTON_A))
	runner.check(InputDevice.pad, "a pad button switches to the gamepad")
	var small := InputEventJoypadMotion.new()
	small.axis = JOY_AXIS_LEFT_X
	small.axis_value = 0.1
	InputDevice.note(small)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	InputDevice.note(key)
	runner.check(not InputDevice.pad, "a key switches back")
	var drift := InputEventMouseMotion.new()
	drift.relative = Vector2(0.5, 0)
	InputDevice.set_pad(true)
	InputDevice.note(drift)
	runner.check(InputDevice.pad, "mouse jitter does not steal the device from the pad")
	runner.check(switches == [true, false, true], "changed fires once per switch %s" % [switches])
	InputDevice.changed.disconnect(cb)
	# labels from the input map, per device
	var expect_kb := {"interact": "F", "attack": "LMB", "skill_1": "RMB", "skill_2": "Q", "dodge": "Space",
		"potion_life": "1", "inventory": "I"}
	var expect_pad := {"interact": "B", "attack": "RT", "skill_1": "LT", "skill_2": "X", "skill_3": "Y",
		"skill_4": "RB", "dodge": "A", "pause": "Start"}
	for a in expect_kb:
		runner.check(InputDevice.label(a, false) == expect_kb[a], "keyboard label %s = %s (%s)" % [a, expect_kb[a], InputDevice.label(a, false)])
	for a in expect_pad:
		runner.check(InputDevice.label(a, true) == expect_pad[a], "pad label %s = %s (%s)" % [a, expect_pad[a], InputDevice.label(a, true)])
	for a in ["inventory", "character", "passives", "skills_menu", "quest_log", "potion_life", "potion_mana"]:
		runner.check(InputDevice.label(a, true) != "–", "%s has a pad label (%s)" % [a, InputDevice.label(a, true)])
	runner.check(InputDevice.prompt("interact", "Talk") == "(B) Talk", "pad prompt uses round brackets")
	InputDevice.set_pad(false)
	runner.check(InputDevice.prompt("interact", "Talk") == "[F] Talk", "keyboard prompt uses square brackets")
	_restore()


func test_hud_and_title_relabel_for_the_pad() -> void:
	_restore()
	_new_char("warden")
	var hud := HUD.new()
	runner.add_child(hud)
	await runner.get_tree().process_frame
	EventBus.interact_prompt.emit("Talk to Hesk the Smith")
	runner.check(hud.prompt.text == "[F] Talk to Hesk the Smith", "keyboard prompt %s" % hud.prompt.text)
	runner.check(hud.slots[0].key_text == "LMB" and hud.flask_slots[0].key_text == "1", "keyboard slot keys")
	InputDevice.set_pad(true)
	runner.check(hud.prompt.text == "(B) Talk to Hesk the Smith", "the open prompt relabels for the pad (%s)" % hud.prompt.text)
	var keys: Array = []
	for s in hud.slots:
		keys.append(s.key_text)
	runner.check(keys == ["RT", "LT", "X", "Y", "RB"], "skill bar keys for the pad %s" % [keys])
	runner.check(hud.flask_slots[0].key_text.begins_with("D-pad"), "flask keys for the pad")
	runner.check(hud.help_label.text.contains("Start Menu") and not hud.help_label.text.contains("Esc"),
		"help line for the pad: %s" % hud.help_label.text)
	var pad_line: String = load("res://scripts/ui/main_menu.gd").controls_line(true)
	runner.check(pad_line.contains("Left stick move") and pad_line.contains("B interact") and pad_line.contains("RT/LT/X/Y/RB"),
		"title controls line for the pad: %s" % pad_line)
	InputDevice.set_pad(false)
	runner.check(hud.slots[2].key_text == "Q", "back to keyboard labels")
	hud.queue_free()
	await runner.get_tree().process_frame
	_restore()


func test_rumble_scaling_and_throttle() -> void:
	_restore()
	var n := InputDevice.rumbles
	InputDevice.rumble(0.5, 0.5, 0.2)
	runner.check(InputDevice.rumbles == n, "no rumble on keyboard/mouse")
	InputDevice.set_pad(true)
	InputDevice.rumble(0.5, 0.8, 0.2)
	runner.check(InputDevice.rumbles == n + 1 and is_equal_approx(InputDevice.last_rumble.y, 0.8), "rumble on the pad")
	Settings.set_value("vibration", 0.5, false)
	InputDevice.rumble(0.5, 0.8, 0.2)
	runner.check(is_equal_approx(InputDevice.last_rumble.y, 0.4), "the setting scales it")
	Settings.set_value("vibration", 0.0, false)
	var m := InputDevice.rumbles
	InputDevice.rumble(1.0, 1.0, 0.2)
	runner.check(InputDevice.rumbles == m, "vibration 0 turns it off")
	Settings.set_value("vibration", 1.0, false)
	# hits: by share of life, throttled
	_new_char("warden")
	var c := Combatant.new()
	c.team = "player"
	runner.add_child(c)
	c.stats.set_source("base", {"life": 200.0})
	var small := HitData.new()
	small.damage = {"physical": 4.0}
	var big := HitData.new()
	big.damage = {"physical": 60.0}
	Feedback._rumble_at = -10.0
	Feedback._rumble_hit(c, big)
	var strong_big := InputDevice.last_rumble.y
	var k := InputDevice.rumbles
	Feedback._rumble_hit(c, big)
	runner.check(InputDevice.rumbles == k, "a second hit inside the gap does not rumble again")
	Feedback._rumble_at = -10.0
	Feedback._rumble_hit(c, small)
	runner.check(InputDevice.last_rumble.y < strong_big, "a small hit rumbles less than a heavy one")
	c.queue_free()
	_restore()


func test_dialogue_menu_by_focus_on_the_pad() -> void:
	_restore()
	_new_char("warden")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	ui.open_dialogue("captain_marr")
	ui._process(0.016)
	runner.check(not GamepadCursor.menu_focus and ui.get_viewport().gui_get_focus_owner() == null,
		"mouse/keyboard: no focus grab in the dialogue")
	InputDevice.set_pad(true)
	ui._process(0.016)
	var focus := ui.get_viewport().gui_get_focus_owner()
	runner.check(GamepadCursor.menu_focus and focus != null and ui.dialogue.is_ancestor_of(focus),
		"pad: the dialogue's first button has focus")
	runner.check(not ui.cursor.panels.has(ui.dialogue), "the virtual cursor leaves the dialogue alone")
	# a page change rebuilds the buttons: focus comes back
	ui.dialogue.show_node("camp")
	await runner.get_tree().process_frame
	ui._process(0.016)
	focus = ui.get_viewport().gui_get_focus_owner()
	runner.check(focus != null and ui.dialogue.is_ancestor_of(focus) and (focus as Button).text == "Why stay?",
		"focus follows to the new page")
	ui._input(_button(JOY_BUTTON_B))
	runner.check(not ui.dialogue.visible, "B closes the dialogue")
	ui._process(0.016)
	runner.check(not GamepadCursor.menu_focus, "the player gets the pad back")
	ui.queue_free()
	await runner.get_tree().process_frame
	_restore()


func test_player_ignores_the_pad_while_a_menu_has_focus() -> void:
	_restore()
	_new_char("warden")
	var area: AreaBase = load("res://scenes/world/hub.tscn").instantiate()
	runner.add_child(area)
	for i in 4:
		await runner.get_tree().process_frame
	var p: Player = area.player
	GamepadCursor.menu_focus = true
	runner.check(p.call("_move_input") == Vector3.ZERO, "no movement while the pad drives a menu")
	var flasks := GameState.inventory.count_of("life_flask")
	p.combatant.life = p.combatant.max_life() * 0.5
	var e := _button(JOY_BUTTON_DPAD_LEFT)
	p._unhandled_input(e)
	runner.check(GameState.inventory.count_of("life_flask") == flasks, "D-pad does not drink a flask behind the menu")
	GamepadCursor.menu_focus = false
	area.queue_free()
	await runner.get_tree().process_frame
	_restore()


func test_random_name_for_pad_players() -> void:
	var script: GDScript = load("res://scripts/ui/main_menu.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 30:
		var n: String = script.random_name(rng)
		runner.check(n.length() <= 20 and n.contains(" "), "name '%s' fits the field" % n)
		seen[n] = true
	runner.check(seen.size() > 10, "names vary (%d distinct of 30)" % seen.size())
