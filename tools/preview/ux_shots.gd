extends Node
## QA-04/05: renders the tutorial and quality-of-life UI for review. Needs a rendered run (Xvfb):
##   OUT=/tmp/ux xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/ux_shots.tscn
## OUT: output directory (default user://ux_shots). SHOTS: optional comma list of shot names.
## PAD=1 renders the gamepad glyphs. A fresh level 1 Warden in Ashfall Camp.

const SLOT := 93  # never the player's save slots


func _ready() -> void:
	SaveManager.autosave_enabled = false
	GameState.save_slot = SLOT
	var drv := _Driver.new()
	drv.out_dir = OS.get_environment("OUT")
	if drv.out_dir == "":
		drv.out_dir = ProjectSettings.globalize_path("user://ux_shots")
	DirAccess.make_dir_recursive_absolute(drv.out_dir)
	drv.only = OS.get_environment("SHOTS").split(",", false)
	drv.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(drv)


class _Driver extends Node:
	var out_dir := ""
	var only: PackedStringArray = []

	func _ready() -> void:
		await get_tree().process_frame
		await _run()
		get_tree().quit(0)

	func _wait(sec: float) -> void:
		await get_tree().create_timer(sec, true, true, false).timeout

	func _shot(name: String) -> void:
		if not only.is_empty() and not name in only:
			return
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := out_dir.path_join("ux_%s.png" % name)
		img.save_png(path)
		print("SHOT ", path)

	func _goto(path: String) -> Node:
		get_tree().change_scene_to_file(path)
		for i in 4:
			await get_tree().process_frame
		return get_tree().current_scene

	func _run() -> void:
		GameState.new_character("warden", "Wanderer")
		QuestManager.reset()
		Settings.values["tutorial_hints"] = true
		GameState.spawn_point = "default"
		var hub := await _goto("res://scenes/world/hub.tscn")
		await _wait(1.2)
		var ui: GameUI = hub.find_children("*", "GameUI", true, false)[0]
		var p: Player = hub.get("player")
		InputDevice.set_pad(OS.get_environment("PAD") == "1")
		await _wait(0.6)
		await _shot("10_tutorial_step")
		ui.tutorial.notify("move")
		ui.tutorial.notify("skill_0")
		EventBus.level_up.emit(2)
		await _wait(0.6)
		await _shot("11_tutorial_hint")
		ui.tutorial_panel.dismiss_hint()
		# loot on the ground: one label under the mouse with its compare tooltip
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var drops := [LootGenerator.roll_item("iron_cap", 3, 2, rng), LootGenerator.roll_item("leather_boots", 3, 0, rng),
			LootGenerator.roll_item("battle_axe", 3, 1, rng), ItemInstance.create("shard_fortune", 1),
			LootGenerator.roll_item("gold_ring", 3, 0, rng)]
		var items: Array = []
		var i := 0
		for it in drops:
			items.append(WorldItem.spawn(hub, it, p.global_position + Vector3(cos(i * 1.1) * 2.4, 0, sin(i * 1.1) * 2.4 + 1.0)))
			i += 1
		Settings.values["auto_pickup"] = false
		await _wait(0.5)
		var cam := get_viewport().get_camera_3d()
		var w: WorldItem = items[0]
		Input.warp_mouse(w.screen_rect(cam).get_center())
		await _wait(0.4)
		await _shot("20_loot_hover")
		Settings.values["loot_filter"] = 2
		Input.warp_mouse(Vector2(800, 120))
		await _wait(0.4)
		await _shot("21_loot_filtered")
		Settings.values["loot_filter"] = 0
		# inventory with the Sort button, then the confirm dialog of a rare salvage
		ui.inventory.visible = true
		ui.relayout()
		await _wait(0.3)
		await _shot("30_inventory")
		ui.call("_close_all")
		var rare := LootGenerator.roll_item("plate_helm", 3, 2, rng)
		GameState.inventory.add(rare)
		ui.open_service("smithy")
		ui.service.select(rare)
		ui.relayout()
		ui.service.ask_salvage()
		await _wait(0.3)
		await _shot("31_confirm")
		ui.confirm.cancel()
		ui.call("_close_all")
		# the area map with a walked trail
		for k in 60:
			p.global_position += Vector3(0.45, 0, 0.12 * sin(k * 0.2))
			await get_tree().physics_frame
		ui.area_map.toggle()
		await _wait(0.4)
		await _shot("40_area_map")
		ui.area_map.toggle()
		# pause: Help page and the two new settings tabs
		ui._toggle_pause(true)
		ui.open_codex()
		await _wait(0.2)
		(ui.codex.entries["dodge"] as Button).grab_focus()
		await _wait(0.2)
		await _shot("50_help")
		(ui.codex.entries["controls"] as Button).grab_focus()
		await _wait(0.2)
		await _shot("51_help_controls")
		ui.codex.close()
		ui.open_settings()
		ui.settings.show_tab(1)
		await _wait(0.3)
		await _shot("60_settings_gameplay")
		ui.settings.show_tab(2)
		await _wait(0.3)
		await _shot("61_settings_controls")
		ui._toggle_pause(false)
		GameState.current_area = "fields"
		ui.show_death()
		await _wait(0.3)
		await _shot("70_death")
