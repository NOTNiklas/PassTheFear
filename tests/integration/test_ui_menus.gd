extends RefCounted
## Day 17: UI and character menus – tooltips agree with combat, settings persist and apply,
## the layout stays on screen at every scale/aspect, every core panel is reachable by keyboard
## and gamepad, and the gamepad cursor drives the mouse-only panels.

var runner


func _new_char(cid: String = "warden") -> void:
	GameState.new_character(cid, "UITest")


# ------------------------------------------------------------------ tooltips
func test_skill_damage_range_matches_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for cid in DB.class_order():
		_new_char(cid)
		var src := TooltipText._player_combatant()
		for slot in GameState.BAR_SIZE:
			var sk := GameState.skill_in_slot(slot)
			if sk == null:
				continue
			var mods := GameState.activation_mods(slot)
			var range := DamageService.skill_damage_range(src, sk, mods)
			var inside := true
			for i in 60:
				var hit := DamageService.roll_skill_hit(src, sk, mods, rng)
				if hit.is_crit:
					continue
				for dtype in hit.damage:
					var r: Vector2 = range.get(dtype, Vector2(-1, -1))
					var d := float(hit.damage[dtype])
					if d < r.x - 0.01 or d > r.y + 0.01:
						inside = false
			runner.check(inside, "%s/%s: rolled damage inside the tooltip range %s" % [cid, sk.skill_id, range])
			var txt := TooltipText.skill(slot)
			runner.check(txt.contains(sk.display_name) and txt.contains("Cost:"), "%s tooltip names skill and cost" % sk.skill_id)
			if not range.is_empty():
				runner.check(txt.contains("damage:"), "%s tooltip lists damage" % sk.skill_id)
		src.free()


func test_tooltip_texts_and_layer() -> void:
	_new_char("warden")
	var a := TooltipText.attribute("str")
	runner.check(a.contains("Strength") and a.contains("Class base") and a.contains("Grants:"), "attribute tooltip: value, source, grants")
	var st := TooltipText.stat("armor")
	runner.check(st.contains("Armour") and st.contains("Sources:"), "stat tooltip: name and sources")
	var start := GameState.class_def().passive_start
	var neighbour := ""
	GameState.passive_points = 1
	for n in DB.passive_tree.nodes:
		if n["id"] != start and GameState.can_allocate(n["id"]):
			neighbour = n["id"]
			break
	runner.check(TooltipText.passive(neighbour).contains("to allocate"), "passive tooltip shows the allocate hint")
	var it := ItemInstance.create("life_flask", 1)
	runner.check(TooltipText.item(it) != "", "item tooltip")
	# shared layer: hover/focus attach, clamp on screen
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	runner.add_child(b)
	UIKit.tip(b, "hello [b]tip[/b]")
	b.grab_focus()
	await runner.get_tree().process_frame
	runner.check(Tooltips.is_showing() and Tooltips.text.contains("hello"), "focus shows the tooltip")
	var r := Tooltips.panel.get_global_rect()
	var vs := Tooltips.panel.get_viewport_rect().size
	runner.check(r.position.x >= 0.0 and r.end.x <= vs.x + 0.5 and r.end.y <= vs.y + 0.5, "tooltip on screen %s" % r)
	b.release_focus()
	await runner.get_tree().process_frame
	runner.check(not Tooltips.is_showing(), "focus loss hides the tooltip")
	Tooltips.show_text("far", Vector2(vs.x - 2, vs.y - 2))
	r = Tooltips.panel.get_global_rect()
	runner.check(r.end.x <= vs.x + 0.5 and r.end.y <= vs.y + 0.5, "tooltip near the corner is clamped")
	Tooltips.hide_tip()
	b.queue_free()


# ------------------------------------------------------------------ settings
func test_settings_round_trip_and_apply() -> void:
	var tmp := "user://test_settings.cfg"
	var old_path := Settings.path
	var old_values := Settings.values.duplicate()
	Settings.path = tmp
	Settings.set_value("vol_music", 0.25)
	Settings.set_value("fx_quality", 0)
	Settings.set_value("ui_scale", 9.0)  # clamped
	Settings.set_value("screen_shake", 0.0)
	runner.check(is_equal_approx(float(Settings.get_value("ui_scale")), 1.25), "ui scale clamped to 1.25")
	runner.check(is_equal_approx(runner.get_tree().root.content_scale_factor, 1.25), "ui scale applied to the root")
	runner.check(Vfx.quality == 0 or OS.get_environment("FX_QUALITY") != "", "fx quality applied to Vfx")
	var mi := AudioServer.get_bus_index("Music")
	runner.check(absf(AudioServer.get_bus_volume_db(mi) - linear_to_db(0.25)) < 0.05, "music volume applied")
	runner.check(Settings.shake_scale() == 0.0, "screen shake off")
	Settings.values = Settings.DEFAULTS.duplicate()
	runner.check(Settings.load_from(tmp), "settings file loads")
	runner.check(is_equal_approx(float(Settings.get_value("vol_music")), 0.25) and int(Settings.get_value("fx_quality")) == 0,
		"stored values come back")
	Settings.set_value("vol_master", 0.0, false)
	runner.check(AudioServer.is_bus_mute(0), "volume 0 mutes the bus")
	# restore the player's settings
	Settings.path = old_path
	Settings.values = old_values
	Settings.apply_all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


# ------------------------------------------------------------------ layout
func test_layout_stays_on_screen() -> void:
	_new_char("warden")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	for c in [ui.inventory, ui.character, ui.skills, ui.quests]:
		(c as Control).visible = true
	await runner.get_tree().process_frame
	# visible canvas sizes: scale 1 / 1.25 / 0.8 at 16:9, 21:9 and 5:4 windows at scale 1
	for view in [Vector2(1600, 900), Vector2(1280, 720), Vector2(2000, 1125), Vector2(2133, 900), Vector2(1600, 1280)]:
		UILayout.relayout(ui, view)
		var bad: Array = []
		for c in UILayout.pinned(ui):
			var ctl := c as Control
			var sz := UILayout.size_of(ctl)
			var rect := Rect2(ctl.position, sz)
			if sz.x <= view.x and sz.y <= view.y and not Rect2(Vector2.ZERO, view).grow(0.5).encloses(rect):
				bad.append("%s %s" % [ctl.name, rect])
		runner.check(bad.is_empty(), "all panels/HUD on screen at %s %s" % [view, bad])
		var lo: Control = ui.hud.life_orb
		var mo: Control = ui.hud.mana_orb
		runner.check(lo.position.x < view.x * 0.2 and lo.position.y > view.y * 0.6, "life orb bottom-left at %s" % view)
		runner.check(mo.position.x > view.x * 0.8 and mo.position.y > view.y * 0.6, "mana orb bottom-right at %s" % view)
		runner.check(not Rect2(lo.position, lo.size).intersects(Rect2(mo.position, mo.size)), "orbs never overlap at %s" % view)
	UILayout.relayout(ui, Vector2(1600, 900))
	runner.check(ui.inventory.position == Vector2(716, 170), "design layout unchanged at 1600x900")
	ui.queue_free()
	await runner.get_tree().process_frame


# ------------------------------------------------------------------ reachability
func _press(ui: GameUI, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	ui._unhandled_input(e)


func _pad(ui: GameUI, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	if not ui.cursor.handle(e):
		ui._unhandled_input(e)


func test_every_core_panel_is_reachable() -> void:
	_new_char("warden")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	var map := {"inventory": ui.inventory, "character": ui.character, "passives": ui.passives,
		"skills_menu": ui.skills, "quest_log": ui.quests}
	for a in map:
		_press(ui, a)
		runner.check((map[a] as Control).visible, "%s opens from its key" % a)
		_press(ui, a)
		runner.check(not (map[a] as Control).visible, "%s closes from its key" % a)
	# every panel action also has a gamepad button
	for a in map.keys() + ["pause"]:
		var has_pad := false
		for ev in InputMap.action_get_events(a):
			has_pad = has_pad or ev is InputEventJoypadButton
		runner.check(has_pad, "%s has a gamepad button" % a)
	# B-04: the skills panel never shares the screen with the inventory, character sheet or quest log
	for a in ["inventory", "character", "quest_log"]:
		_press(ui, a)
		_press(ui, "skills_menu")
		runner.check(ui.skills.visible and not (map[a] as Control).visible, "skills closes the %s" % a)
		_press(ui, a)
		runner.check((map[a] as Control).visible and not ui.skills.visible, "the %s closes skills" % a)
		_press(ui, a)
	# character sheet lists every attribute with its derived line
	_press(ui, "character")
	await runner.get_tree().process_frame
	for at in AttributeRules.ATTRIBUTES:
		runner.check(ui.character.box.find_child("attr_" + at, false, false) != null, "character sheet row for %s" % at)
	_press(ui, "character")
	# pause → settings → back, all by focus
	_press(ui, "pause")
	runner.check(ui.pause_menu.visible and runner.get_tree().paused, "pause opens and pauses")
	await runner.get_tree().process_frame
	runner.check(ui.pause_box.get_viewport().gui_get_focus_owner() != null, "pause menu has keyboard/gamepad focus")
	ui.open_settings()
	runner.check(ui.settings.visible and not ui.pause_box.visible, "settings open from pause")
	await runner.get_tree().process_frame
	runner.check(ui.settings.get_viewport().gui_get_focus_owner() == ui.settings.rows["ui_scale"], "settings focus the first slider")
	_press(ui, "pause")
	runner.check(not ui.settings.visible and ui.pause_box.visible and ui.pause_menu.visible, "Esc/Start goes back to pause")
	_press(ui, "pause")
	runner.check(not ui.pause_menu.visible and not runner.get_tree().paused, "Esc/Start resumes")
	# gamepad: Back opens the inventory, the cursor takes the sticks, A clicks, B closes
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_BACK
	ev.pressed = true
	Input.parse_input_event(ev)
	await runner.get_tree().process_frame
	await runner.get_tree().process_frame
	runner.check(ui.inventory.visible, "Back opens the inventory")
	var mo := InputEventJoypadMotion.new()
	mo.axis = JOY_AXIS_LEFT_X
	mo.axis_value = 0.8
	runner.check(ui.cursor.handle(mo), "stick motion goes to the cursor while a panel is open")
	runner.check(GamepadCursor.captured and ui.cursor.visible, "cursor active, player sticks captured")
	var before := ui.cursor.pos
	ui.cursor.move_by(Vector2(40, 0))
	runner.check(ui.cursor.pos.x > before.x, "cursor moves")
	_pad(ui, JOY_BUTTON_B)
	runner.check(not ui.inventory.visible, "B closes the panels")
	await runner.get_tree().process_frame
	runner.check(not GamepadCursor.captured, "player gets the sticks back")
	ui.queue_free()
	await runner.get_tree().process_frame
	runner.get_tree().paused = false


## B-05: "Save & quit" leaves only after a good save; a failed save keeps the player in the game and asks.
func test_save_and_quit_stays_when_saving_fails() -> void:
	_new_char("warden")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	_press(ui, "pause")
	var left := [0]
	var leave := func(): left[0] += 1
	GameState.active = false  # save_game refuses: no active character
	runner.check(not ui.save_then(leave) and left[0] == 0, "a failed save does not leave")
	runner.check(ui.quit_confirm.visible and not ui.pause_box.visible, "the could-not-save dialog replaces the pause menu")
	runner.check(ui.quit_error.text.begins_with("Saving failed"), "the dialog names the failure")
	await runner.get_tree().process_frame
	var owner := ui.get_viewport().gui_get_focus_owner()
	runner.check(owner != null and ui.quit_confirm.is_ancestor_of(owner), "the dialog has focus")
	var buttons := ui.quit_confirm.find_children("*", "Button", true, false)
	(buttons[0] as Button).pressed.emit()  # stay
	runner.check(left[0] == 0 and ui.pause_box.visible and not ui.quit_confirm.visible, "Stay goes back to the pause menu")
	ui.save_then(leave)
	(buttons[1] as Button).pressed.emit()  # leave without saving
	runner.check(left[0] == 1, "Leave without saving leaves")
	GameState.active = true
	var prev_slot := GameState.save_slot
	GameState.save_slot = 92  # a test slot, never a player's
	ui.save_then(leave)  # good save now: leaves at once
	runner.check(left[0] == 2, "a good save leaves at once")
	for f in [SaveManager.slot_path(92), SaveManager.backup_path(92)]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	GameState.save_slot = prev_slot
	ui._toggle_pause(true)
	runner.check(not ui.quit_confirm.visible and ui.pause_box.visible, "reopening the pause menu shows the menu, not the dialog")
	ui._toggle_pause(false)
	ui.queue_free()
	await runner.get_tree().process_frame


## B-06: the item chosen for the smithy is outlined in the inventory while the smithy is open.
func test_smithy_selection_is_marked_in_the_inventory() -> void:
	_new_char("warden")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	ui.open_service("smithy")
	await runner.get_tree().process_frame
	var it: ItemInstance = GameState.inventory.equipment.values()[0]
	ui.service.select(it)
	await runner.get_tree().process_frame
	runner.check(ui.inventory.marked == it, "the selected item is marked in the inventory")
	ui._close_all()
	await runner.get_tree().process_frame
	runner.check(ui.inventory.marked == null, "no mark once the smithy closes")
	ui.queue_free()
	await runner.get_tree().process_frame
