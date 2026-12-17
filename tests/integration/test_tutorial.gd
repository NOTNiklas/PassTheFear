extends RefCounted
## QA-04: the data-driven tutorial – content integrity, steps completed by real gameplay events in any
## order, area and condition gates, first-occurrence hints, skip and the setting, save round trip and
## legacy saves, key glyphs per device, the HUD card and the Help page.

var runner

## Every event the game feeds into Tutorial.notify (EventBus wiring + polled states).
const EVENTS := ["move", "skill_0", "skill_1", "skill_2", "skill_3", "skill_4", "dodge", "flask_life", "flask_mana",
	"item_picked", "item_rare", "item_legendary", "item_currency", "equip", "passive", "waypoint", "area_wild",
	"level_up", "low_life", "inventory_full", "boss", "death", "service_stash", "service_trader", "service_smithy",
	"service_waypoint", "panel_skills_menu"]


func _fresh() -> Tutorial:
	GameState.new_character("warden", "TutTest")
	GameState.current_area = "hub"
	Settings.values["tutorial_hints"] = true
	var inv := GameState.inventory
	inv.entries = inv.entries.filter(func(e: Dictionary) -> bool: return not (e["item"] as ItemInstance).is_equippable())
	var t := Tutorial.new()
	runner.add_child(t)
	return t


func test_content_is_complete() -> void:
	var d := Tutorial.data()
	runner.check(d.steps.size() >= 8, "at least 8 guided steps (%d)" % d.steps.size())
	runner.check(d.hints.size() >= 6, "contextual hints (%d)" % d.hints.size())
	var seen := {}
	for e in d.steps + d.hints:
		var id := str(e.get("id", ""))
		runner.check(id != "" and not seen.has(id), "unique id %s" % id)
		seen[id] = true
		runner.check(str(e.get("title", "")) != "" and str(e.get("text", "")) != "", "%s has a title and text" % id)
		var evs: Array = [e.get("event", "")] + (e.get("events", []) as Array)
		for ev in evs:
			runner.check(EVENTS.has(str(ev)), "%s waits for a real event (%s)" % [id, ev])
		var txt := str(e["text"])
		var i := txt.find("{")
		while i >= 0:
			var tok := txt.substr(i + 1, txt.find("}", i) - i - 1)
			runner.check(tok in ["move", "click", "rclick"] or InputMap.has_action(tok), "%s: token {%s} is a real action" % [id, tok])
			i = txt.find("{", i + 1)
		runner.check(str(e.get("area", "any")) in ["any", "hub", "wild"], "%s: area gate" % id)
		runner.check(str(e.get("when", "")) in ["", "wounded", "has_gear", "has_point"], "%s: condition" % id)


func test_steps_follow_real_events_in_any_order() -> void:
	var t := _fresh()
	var changes: Array = []
	t.step_changed.connect(func(s: Dictionary): changes.append(str(s.get("id", ""))))
	runner.check(str(t.next_step().get("id", "")) == "move", "a new character starts with moving")
	EventBus.player_action.emit("dodge")  # rolled before being asked: never asked again
	runner.check(Tutorial.is_done("dodge"), "the dodge step completes from the player's real roll")
	t.notify("move")
	runner.check(str(t.next_step().get("id", "")) == "attack", "then the primary skill")
	EventBus.player_action.emit("skill_0")
	EventBus.player_action.emit("skill_3")
	runner.check(Tutorial.is_done("attack") and Tutorial.is_done("skill"), "slot 0 and any other slot complete their steps")
	runner.check(str(t.next_step().get("id", "")) == "leave_camp", "in the camp: head out (dodge already done)")
	runner.check(changes.has("attack") and changes.has("leave_camp"), "the card follows (step_changed)")
	# outside the camp the hub-only step is gone and the wild steps come in
	GameState.current_area = "fields"
	EventBus.area_entered.emit("fields")
	runner.check(Tutorial.is_done("leave_camp"), "entering the Cinder Fields completes leaving camp")
	runner.check(str(t.next_step().get("id", "")) == "loot", "in the wild: pick up loot")
	EventBus.item_picked.emit(ItemInstance.create("life_flask", 1))
	# flask waits until wounded, gear until there is gear, passives until a point
	var nxt := str(t.next_step().get("id", ""))
	runner.check(nxt != "flask" and nxt != "equip" and nxt != "passive", "conditional steps wait (%s)" % nxt)
	GameState.inventory.add(ItemInstance.create("iron_cap", 1))
	runner.check(str(t.next_step().get("id", "")) == "equip", "equippable gear in the bags brings the equip step")
	GameState.passive_points = 1
	t.free()


func test_equip_and_passive_are_polled_from_state() -> void:
	var t := _fresh()
	await runner.get_tree().process_frame
	var cap := ItemInstance.create("iron_cap", 1)
	GameState.inventory.add(cap)
	GameState.inventory.equip(cap)
	await runner.get_tree().create_timer(0.3).timeout
	runner.check(Tutorial.is_done("equip"), "equipping an item completes the equip step")
	GameState.passive_points = 1
	var start := GameState.class_def().passive_start
	for n in DB.passive_tree.nodes:
		if GameState.allocate_passive(str((n as Dictionary)["id"])):
			break
	runner.check(GameState.allocated.size() > 1 and GameState.allocated[0] == start, "a passive was allocated")
	await runner.get_tree().create_timer(0.3).timeout
	runner.check(Tutorial.is_done("passive"), "allocating a passive completes its step")
	t.free()


func test_hints_once_and_skip_and_setting() -> void:
	var t := _fresh()
	var hints: Array = []
	t.hint_shown.connect(func(h: Dictionary): hints.append(str(h["id"])))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rare := LootGenerator.roll_item("iron_cap", 5, ItemInstance.Rarity.RARE, rng)
	EventBus.item_picked.emit(rare)
	EventBus.item_picked.emit(rare)
	runner.check(hints.count("rare") == 1, "the rare hint shows once")
	runner.check(Tutorial.is_done("loot"), "picking up also completes the loot step")
	EventBus.level_up.emit(2)
	EventBus.boss_engaged.emit("Test Boss", null)
	EventBus.inventory_full.emit()
	runner.check(hints.has("level_up") and hints.has("boss") and hints.has("inventory_full"), "level, boss and full-bag hints")
	# the setting turns everything off for every character
	Settings.values["tutorial_hints"] = false
	EventBus.player_died.emit()
	runner.check(not hints.has("death") and t.next_step().is_empty(), "setting off: no hint, no step")
	Settings.values["tutorial_hints"] = true
	# skipping stops this character's tutorial; restarting brings it back
	Tutorial.skip()
	EventBus.service_opened.emit("stash")
	runner.check(not hints.has("stash") and t.next_step().is_empty(), "skipped: no hint, no step")
	Tutorial.restart()
	runner.check(str(t.next_step().get("id", "")) == "move", "restart begins again")
	t.free()


func test_state_saves_and_legacy_saves_skip() -> void:
	var t := _fresh()
	t.notify("move")
	t.notify("boss")
	var d := GameState.to_dict()
	GameState.new_character("warden", "Other")
	GameState.load_dict(JSON.parse_string(JSON.stringify(d)))
	runner.check(Tutorial.is_done("move") and Tutorial.is_seen("boss"), "progress survives a save round trip (JSON)")
	runner.check(not bool(Tutorial.state()["skipped"]), "not skipped")
	# a save from before the tutorial: an advanced character counts as skipped, a fresh one does not
	var legacy := d.duplicate(true)
	(legacy["world"] as Dictionary).erase("tutorial")
	legacy["level"] = 6
	GameState.load_dict(legacy)
	runner.check(bool(Tutorial.state()["skipped"]), "an old level 6 save skips the tutorial")
	legacy["level"] = 1
	GameState.load_dict(legacy)
	runner.check(not bool(Tutorial.state()["skipped"]), "an old fresh save gets the tutorial")
	var bad := Tutorial.sanitize({"done": ["move", "nope"], "seen": ["boss", 7], "skipped": 0}, false)
	runner.check(bad["done"] == ["move"] and bad["seen"] == ["boss"], "unknown ids are dropped")
	t.free()


func test_glyphs_follow_the_device() -> void:
	runner.check(Tutorial.format("{attack}", false, false) == "[%s]" % InputDevice.label("attack", false), "keyboard glyph in square brackets")
	runner.check(Tutorial.format("{dodge}", false, true) == "(%s)" % InputDevice.label("dodge", true), "pad glyph in round brackets")
	runner.check(Tutorial.format("{move}", false, false) == "[WASD]", "movement keys")
	runner.check(Tutorial.format("{move}", false, true) == "(Left stick)", "movement stick")
	var bb := Tutorial.format("Press {inventory}.", true, false)
	runner.check(bb.contains("[lb]I]") and bb.contains("[color="), "bbcode chip escapes its bracket")


func test_card_and_help_page() -> void:
	GameState.new_character("warden", "TutUI")
	GameState.current_area = "hub"
	Settings.values["tutorial_hints"] = true
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	await runner.get_tree().process_frame
	var p := ui.tutorial_panel
	runner.check(p.card.visible and p.card_title.text == str(Tutorial.data().steps[0]["title"]), "the card shows the first step")
	runner.check(p.card_text.text.contains(InputDevice.label("move_forward", false)), "with the movement keys")
	InputDevice.set_pad(true)
	runner.check(p.card_text.get_parsed_text().contains("(Left stick)"), "a gamepad switch relabels the card")
	InputDevice.set_pad(false)
	EventBus.boss_engaged.emit("Test Boss", null)
	runner.check(p.toast.visible and p.toast_title.text == str(Tutorial.entry("boss")["title"]), "a hint toast appears")
	p.dismiss_hint()
	ui.character.visible = true
	ui._process(0.0)
	runner.check(not p.visible, "the card steps aside for the character sheet")
	ui.character.visible = false
	ui._process(0.0)
	runner.check(p.visible, "and comes back")
	p.skip()
	runner.check(bool(Tutorial.state()["skipped"]), "Skip tutorial marks the character")
	# Help page: every step and hint plus the controls, from the pause menu
	ui._toggle_pause(true)
	ui.open_codex()
	runner.check(ui.codex.visible and not ui.pause_box.visible, "Help opens from the pause menu")
	runner.check(ui.codex.entries.size() == Tutorial.data().steps.size() + Tutorial.data().hints.size() + 1, "every entry is listed")
	runner.check(ui.codex.toggle_button.text == "Restart tutorial", "a skipped tutorial can be restarted")
	ui.codex.show_entry("controls")
	runner.check(ui.codex.text.get_parsed_text().contains(InputDevice.label("inventory", false)), "controls list the bindings")
	ui.codex.toggle_tutorial()
	runner.check(not bool(Tutorial.state()["skipped"]), "restart clears the skip")
	var e := InputEventAction.new()
	e.action = "pause"
	e.pressed = true
	ui._unhandled_input(e)
	runner.check(not ui.codex.visible and ui.pause_box.visible, "Esc goes back to the pause menu")
	ui._toggle_pause(false)
	ui.queue_free()
	await runner.get_tree().process_frame
