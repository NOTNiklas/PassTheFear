extends RefCounted
## QA-05: quality-of-life features – gameplay settings and key rebinding persist, inventory/stash sort,
## loot filter, auto-pickup, ground labels under the mouse, damage-number toggle, confirm dialogs, map
## markers and the area map, and the death screen's checkpoint.

var runner


func _restore_settings(old_path: String) -> void:
	Settings.reset_binds(false)
	Settings.values = Settings.DEFAULTS.duplicate()
	Settings.path = old_path


func test_gameplay_settings_and_rebinding_persist() -> void:
	var old_path := Settings.path
	Settings.path = "user://test_qol_settings.cfg"
	Settings.set_value("damage_numbers", false)
	Settings.set_value("loot_filter", 7)  # clamped
	Settings.set_value("auto_pickup", 0)  # coerced to bool
	runner.check(Settings.get_value("loot_filter") == 2 and Settings.get_value("auto_pickup") == false, "clamped and coerced")
	# rebinding: inventory to K swaps with the skills panel; arrow keys on movement survive a rebind
	var k := InputEventKey.new()
	k.physical_keycode = KEY_K
	var swapped := Settings.bind("inventory", k)
	runner.check(swapped == "skills_menu", "K was the skills panel: they swap")
	runner.check(InputDevice.label("inventory", false) == "K" and InputDevice.label("skills_menu", false) == "I", "labels follow the new keys")
	var pad_ok := false
	for e in InputMap.action_get_events("inventory"):
		pad_ok = pad_ok or e is InputEventJoypadButton
	runner.check(pad_ok, "the gamepad button stays")
	var t := InputEventKey.new()
	t.physical_keycode = KEY_T
	Settings.bind("move_forward", t)
	var up := false
	for e in InputMap.action_get_events("move_forward"):
		up = up or e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_UP
	runner.check(InputDevice.label("move_forward", false) == "T" and up, "primary key replaced, arrow key kept")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_MIDDLE
	Settings.bind("dodge", m)
	runner.check(InputDevice.label("dodge", false) == "MMB", "a mouse button can be bound")
	# a fresh load restores everything
	Settings.reset_binds(false)
	Settings.values = Settings.DEFAULTS.duplicate()
	runner.check(InputDevice.label("inventory", false) == "I", "reset restores the default key")
	runner.check(Settings.load_from(Settings.path), "settings file loads")
	runner.check(Settings.get_value("damage_numbers") == false and int(Settings.get_value("loot_filter")) == 2, "options come back")
	runner.check(InputDevice.label("inventory", false) == "K" and InputDevice.label("move_forward", false) == "T"
		and InputDevice.label("dodge", false) == "MMB", "bindings come back")
	runner.check(Settings.decode_event("junk") == null and Settings.decode_event("key:x") == null, "bad entries are ignored")
	_restore_settings(old_path)
	runner.check(InputDevice.label("move_forward", false) == "W", "defaults restored")


func test_settings_panel_tabs_and_capture() -> void:
	var old_path := Settings.path
	Settings.path = "user://test_qol_settings2.cfg"
	var p := SettingsPanel.new()
	runner.add_child(p)
	p.visible = true
	await runner.get_tree().process_frame
	runner.check(p.rows.has("damage_numbers") and p.rows["damage_numbers"] is CheckButton, "gameplay toggles are check buttons")
	runner.check(p.rows["loot_filter"] is OptionButton, "the loot filter is a choice")
	p.show_tab(2)
	runner.check(p.pages[2].visible and not p.pages[0].visible, "Controls tab")
	runner.check(p.bind_buttons.size() == Settings.REBINDABLE.size(), "one row per rebindable action")
	p.start_capture("potion_life")
	runner.check((p.bind_buttons["potion_life"] as Button).text.begins_with("Press"), "the button waits for a key")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_G
	e.pressed = true
	p._input(e)
	runner.check(p.capturing == "" and InputDevice.label("potion_life", false) == "G", "the next key is bound")
	p.reset_tab()
	runner.check(InputDevice.label("potion_life", false) == "1", "Reset on the Controls tab restores keys")
	p.queue_free()
	_restore_settings(old_path)
	await runner.get_tree().process_frame


func test_inventory_sort_keeps_every_item() -> void:
	GameState.new_character("warden", "Sorter")
	var inv := Inventory.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ids := ["life_flask", "battle_axe", "iron_ring", "shard_fortune", "iron_cap", "leather_boots", "knight_sword",
		"chain_vest", "ash_shard", "bone_amulet", "mana_flask", "kite_shield"]
	for i in 3:
		for id in ids:
			inv.add(LootGenerator.roll_item(id, 5, i % 3, rng) if DB.item(id).slot != "" else ItemInstance.create(id, 1))
	var before := inv.entries.size()
	var objs := inv.entries.map(func(e: Dictionary) -> Object: return e["item"])
	runner.check(inv.sort(), "sort succeeds")
	runner.check(inv.entries.size() == before, "no item lost (%d)" % before)
	for o in objs:
		runner.check(not inv.find_entry(o).is_empty(), "same objects after sorting")
	var cells := {}
	var overlap := false
	for e in inv.entries:
		var fp: Vector2i = (e["item"] as ItemInstance).footprint()
		for x in fp.x:
			for y in fp.y:
				var c: Vector2i = e["pos"] + Vector2i(x, y)
				overlap = overlap or cells.has(c) or c.x >= Inventory.WIDTH or c.y >= Inventory.HEIGHT
				cells[c] = true
	runner.check(not overlap, "no overlap, all inside the grid")
	# gear comes first in reading order (column-major), loose stuff after
	var first: ItemInstance = inv.item_at(Vector2i(0, 0))
	runner.check(first != null and first.is_equippable(), "equipment starts the grid")
	# the inventory panel's Sort button works on the character's bags
	var ui := InventoryPanel.new()
	runner.add_child(ui)
	GameState.inventory.add(ItemInstance.create("ash_shard", 1))
	runner.check(ui.sort_items(), "the panel sorts the bags")
	ui.queue_free()
	await runner.get_tree().process_frame


func test_loot_filter_and_auto_pickup() -> void:
	GameState.new_character("warden", "Looter")
	var old := Settings.values.duplicate()
	var host := Node3D.new()
	runner.add_child(host)
	var fake := Node3D.new()
	fake.add_to_group("player")
	host.add_child(fake)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var normal := WorldItem.spawn(host, LootGenerator.roll_item("iron_cap", 3, 0, rng), Vector3(20, 0, 0))
	var magic := WorldItem.spawn(host, LootGenerator.roll_item("iron_cap", 3, 1, rng), Vector3(21, 0, 0))
	var rare := WorldItem.spawn(host, LootGenerator.roll_item("iron_cap", 3, 2, rng), Vector3(22, 0, 0))
	var flask := WorldItem.spawn(host, ItemInstance.create("life_flask", 1), Vector3(23, 0, 0))
	Settings.values["loot_filter"] = 0
	runner.check(not normal.is_filtered(), "filter off shows normal items")
	Settings.values["loot_filter"] = 1
	runner.check(normal.is_filtered() and not magic.is_filtered() and not flask.is_filtered(), "tier 1 hides normal gear only")
	Settings.values["loot_filter"] = 2
	runner.check(magic.is_filtered() and not rare.is_filtered(), "tier 2 hides magic too, never rare")
	normal._process(0.0)
	runner.check(not normal._label.visible, "a filtered label is hidden")
	Settings.values["always_show_labels"] = true
	normal._process(0.0)
	runner.check(normal._label.visible, "Always show labels overrides the filter")
	# auto-pickup: shards and materials when walked over, gear never
	var count := GameState.inventory.count_of("shard_fortune")
	var shard := WorldItem.spawn(host, ItemInstance.create("shard_fortune", 1), Vector3(0.6, 0, 0))
	var qty := shard.item.quantity
	var cap := WorldItem.spawn(host, LootGenerator.roll_item("iron_cap", 3, 0, rng), Vector3(0.5, 0, 0.2))
	Settings.values["auto_pickup"] = false
	shard._try_auto_pickup()
	runner.check(GameState.inventory.count_of("shard_fortune") == count, "auto-pickup off: nothing taken")
	Settings.values["auto_pickup"] = true
	shard._try_auto_pickup()
	cap._try_auto_pickup()
	runner.check(GameState.inventory.count_of("shard_fortune") == count + qty and shard.is_queued_for_deletion(), "the shard is picked up")
	runner.check(not cap.is_queued_for_deletion(), "gear is never auto-picked")
	Settings.values = old
	host.queue_free()
	await runner.get_tree().process_frame


func test_labels_under_the_mouse_and_click_pickup() -> void:
	GameState.new_character("warden", "Clicker")
	var host := Node3D.new()
	runner.add_child(host)
	var cam := Camera3D.new()
	host.add_child(cam)
	cam.position = Vector3(0, 6, 8)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var w := WorldItem.spawn(host, LootGenerator.roll_item("iron_cap", 3, 2, rng), Vector3.ZERO)
	await runner.get_tree().process_frame
	w._process(0.0)
	var r := w.screen_rect(cam)
	var c := cam.unproject_position(w._label.global_position)
	runner.check(r.size.x > 20.0 and r.size.y > 5.0 and r.has_point(c), "the label has a screen rectangle (%s)" % r)
	runner.check(WorldItem.label_at(runner.get_tree(), cam, c) == w, "the label under the point is found")
	runner.check(WorldItem.label_at(runner.get_tree(), cam, c + Vector2(0, 200)) == null, "nothing beside it")
	w.hovered = true
	runner.check(w._label.outline_modulate.is_equal_approx(Color(UIPalette.GOLD_200, 0.95)), "hover outlines the label in gold")
	host.queue_free()
	await runner.get_tree().process_frame


func test_damage_numbers_toggle() -> void:
	var old := Settings.values.duplicate()
	var dn := DamageNumbers.new()
	runner.add_child(dn)
	Settings.values["damage_numbers"] = false
	EventBus.damage_number.emit(Vector3.ZERO, 12.0, false, "fire", false)
	runner.check(dn.get_child_count() == 0, "off: no number")
	EventBus.reaction_triggered.emit(Vector3.ZERO, "Melt", Color.ORANGE)
	runner.check(dn.get_child_count() == 1, "reaction names still show")
	Settings.values["damage_numbers"] = true
	EventBus.damage_number.emit(Vector3.ZERO, 12.0, false, "fire", false)
	runner.check(dn.get_child_count() == 2, "on: the number shows")
	Settings.values = old
	dn.queue_free()
	await runner.get_tree().process_frame


func test_confirm_dialogs_guard_rare_items() -> void:
	GameState.new_character("warden", "Careful")
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	var ran := [0]
	runner.check(ConfirmDialog.ask(runner.get_tree(), "T", "x", "Do", func(): ran[0] += 1), "a dialog is shown")
	runner.check(ui.confirm.visible and ran[0] == 0, "nothing happens before the answer")
	ui.confirm.cancel()
	runner.check(not ui.confirm.visible and ran[0] == 0, "cancel does nothing")
	ConfirmDialog.ask(runner.get_tree(), "T", "x", "Do", func(): ran[0] += 1)
	ui.confirm.confirm()
	runner.check(ran[0] == 1, "confirm runs the action once")
	# salvaging a rare in the smithy asks first
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var rare := LootGenerator.roll_item("iron_cap", 5, ItemInstance.Rarity.RARE, rng)
	GameState.inventory.add(rare)
	ui.open_service("smithy")
	ui.service.select(rare)
	ui.service.ask_salvage()
	runner.check(ui.confirm.visible and not GameState.inventory.find_entry(rare).is_empty(), "salvage of a rare waits for the answer")
	ui.confirm.confirm()
	runner.check(GameState.inventory.find_entry(rare).is_empty(), "confirmed: salvaged")
	var normal := LootGenerator.roll_item("iron_cap", 5, 0, rng)
	GameState.inventory.add(normal)
	ui.service.select(normal)
	ui.service.ask_salvage()
	runner.check(not ui.confirm.visible and GameState.inventory.find_entry(normal).is_empty(), "a normal item salvages at once")
	ui.queue_free()
	await runner.get_tree().process_frame


func test_map_markers_area_map_and_checkpoint() -> void:
	GameState.new_character("warden", "Mapper")
	var wp := Interactable.new()
	wp.kind = "waypoint"
	var npc := Interactable.new()
	npc.kind = "npc"
	npc.npc_id = str(DB.npcs.keys()[0]) if not DB.npcs.is_empty() else ""
	var exit := Interactable.new()
	exit.kind = "portal"
	exit.target_area = "fields"
	runner.check(Radar.marker(wp)["shape"] == "diamond", "waypoint marker")
	runner.check(Radar.marker(exit)["name"] == "The Cinder Fields", "exits are named")
	runner.check(Radar.marker(npc)["shape"] == "circle", "people are marked")
	for n in [wp, npc, exit]:
		n.free()
	var ui := GameUI.new()
	runner.add_child(ui)
	await runner.get_tree().process_frame
	var e := InputEventAction.new()
	e.action = "area_map"
	e.pressed = true
	ui._unhandled_input(e)
	runner.check(ui.area_map.visible, "the map key opens the area map")
	ui._unhandled_input(e)
	runner.check(not ui.area_map.visible, "and closes it")
	GameState.current_area = "fields"
	ui.show_death()
	runner.check(ui.death_checkpoint.visible and ui.death_camp.text == "Return to Ashfall Camp", "death offers checkpoint and camp")
	GameState.current_area = "hub"
	ui.show_death()
	runner.check(not ui.death_checkpoint.visible, "in the camp only the camp")
	ui.death.visible = false
	ui.queue_free()
	await runner.get_tree().process_frame
