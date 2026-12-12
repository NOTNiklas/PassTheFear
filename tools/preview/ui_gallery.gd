extends Node
## VS-05: renders the game's UI screens for art review (before/after shots of the UI chrome and icons).
## Needs a rendered run (Xvfb):
##   OUT=/tmp/ui TAG=after xvfb-run -a -s "-screen 0 1600x900x24" \
##     .tools/godot --rendering-driver opengl3 --path . res://tools/preview/ui_gallery.tscn
## OUT: output directory (default user://ui_gallery). TAG: file name prefix (default "ui").
## SHOTS: optional comma list of shot names to take (default all). One PNG per shot, log line "SHOT <file>".
## GALLERY_CLASS: class id for the gallery character (default warden), e.g. to frame another start on the tree.
## GALLERY_ZOOM: optional passive-tree zoom for 32_passives, centred on the class cluster beyond the start.
## The character is a level 12 Warden in Ashfall Camp with a stocked inventory (every rarity, every
## item class), so icons, frames and tooltips are all on screen.

const SLOT := 94  # never the player's save slots (smoke uses 95, loop 9)

func _ready() -> void:
	SaveManager.autosave_enabled = false
	GameState.save_slot = SLOT
	var drv := _Driver.new()
	drv.out_dir = OS.get_environment("OUT")
	if drv.out_dir == "":
		drv.out_dir = ProjectSettings.globalize_path("user://ui_gallery")
	DirAccess.make_dir_recursive_absolute(drv.out_dir)
	if OS.get_environment("TAG") != "":
		drv.tag = OS.get_environment("TAG")
	drv.only = OS.get_environment("SHOTS").split(",", false)
	drv.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(drv)  # under the root, so it survives scene changes


class _Driver extends Node:
	var out_dir := ""
	var tag := "ui"
	var only: PackedStringArray = []

	func _ready() -> void:
		await get_tree().process_frame
		await _run()
		get_tree().quit(0)

	func _wait(sec: float) -> void:
		await get_tree().create_timer(sec, true, true, false).timeout

	func _wants(name: String) -> bool:
		return only.is_empty() or name in only

	func _shot(name: String) -> void:
		if not _wants(name):
			return
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := out_dir.path_join("%s_%s.png" % [tag, name])
		img.save_png(path)
		print("SHOT ", path)

	func _goto(path: String) -> Node:
		get_tree().change_scene_to_file(path)
		for i in 4:
			await get_tree().process_frame
		return get_tree().current_scene

	func _stock() -> void:
		GameState.new_character(OS.get_environment("GALLERY_CLASS") if OS.get_environment("GALLERY_CLASS") != "" else "warden", "Gallery")
		QuestManager.reset()
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 11:
			GameState.add_xp(GameState.xp_needed())
		var inv := GameState.inventory
		inv.entries.clear()
		for s in inv.equipment.keys():
			inv.equipment[s] = null
		var gear := {"weapon": ["knight_sword", 3], "offhand": ["kite_shield", 2], "helmet": ["plate_helm", 3],
			"body": ["plate_cuirass", 2], "gloves": ["iron_gauntlets", 1], "boots": ["iron_greaves", 2],
			"belt": ["leather_belt", 1], "amulet": ["unique_ember_heart", 4], "ring_l": ["gold_ring", 3],
			"ring_r": ["iron_ring", 1], "artifact": ["ember_sigil", 3]}
		for slot in gear:
			var spec: Array = gear[slot]
			var it: ItemInstance
			if int(spec[1]) == 4:
				it = LootGenerator.roll_legendary(spec[0], 12, false, rng)
			else:
				it = LootGenerator.roll_item(spec[0], 12, int(spec[1]), rng)
			inv.equipment[slot] = it
		var bag := [["battle_axe", 3], ["storm_staff", 2], ["hunting_bow", 1], ["iron_crossbow", 3],
			["bone_wand", 1], ["skull_focus", 2], ["leather_hood", 1], ["leather_boots", 0],
			["bone_amulet", 1], ["unique_hollow_crown", 4], ["iron_knuckles", 1], ["ashen_idol", 2]]
		for spec in bag:
			var it2: ItemInstance
			if int(spec[1]) == 4:
				it2 = LootGenerator.roll_legendary(spec[0], 12, false, rng)
			else:
				it2 = LootGenerator.roll_item(spec[0], 12, int(spec[1]), rng)
			inv.add(it2)
		for spec in [["life_flask", 3], ["mana_flask", 2], ["shard_ascension", 4], ["shard_fortune", 2],
				["shard_renewal", 7], ["ash_shard", 23], ["rune_dust", 9], ["soul_essence", 3],
				["elemental_core", 2], ["support_cinder_infusion", 1], ["support_twin_echo", 1]]:
			var st := ItemInstance.create(spec[0], 1)
			st.quantity = int(spec[1])
			inv.add(st)
		var stash := GameState.stash
		stash.entries.clear()
		for spec in [["chain_vest", 1], ["recurve_bow", 3], ["quarterstaff", 0], ["iron_cap", 2], ["crude_crossbow", 0],
				["war_maul", 0], ["silk_robe", 3], ["round_shield", 0], ["leather_gloves", 2], ["rusted_blade", 1],
				["unique_bone_pact", 4], ["bone_reliquary", 1], ["lost_memory", 0], ["primal_fragment", 0]]:
			var it3: ItemInstance
			if int(spec[1]) == 4:
				it3 = LootGenerator.roll_legendary(spec[0], 12, false, rng)
			else:
				it3 = LootGenerator.roll_item(spec[0], 12, int(spec[1]), rng)
			stash.add(it3)
		GameState.rebuild_stats()

	func _run() -> void:
		var menu := await _goto("res://scenes/ui/main_menu.tscn")
		await _wait(0.6)
		await _shot("00_title")
		if menu != null and menu.has_method("_show_select"):
			menu.call("_show_select")
			await _wait(0.4)
			await _shot("01_class_select")
		_stock()
		GameState.spawn_point = "default"
		var hub := await _goto("res://scenes/world/hub.tscn")
		await _wait(1.2)
		var gui_list := hub.find_children("*", "GameUI", true, false)
		if gui_list.is_empty():
			push_error("ui_gallery: no GameUI in the hub")
			return
		var ui: GameUI = gui_list[0]
		var p: Player = hub.get("player")
		if p != null:
			p.combatant.life = p.combatant.max_life() * 0.72
			p.combatant.mana = p.combatant.max_mana() * 0.45
			p.combatant.health_changed.emit(p.combatant.life, p.combatant.max_life())
			p.combatant.mana_changed.emit(p.combatant.mana, p.combatant.max_mana())
		await _wait(0.3)
		await _shot("10_hud")
		# FP-05: the Runeknight's runes on the ground (one of each kind, linked)
		if p != null and p.class_resource is RuneResonance and _wants("12_runes"):
			var rr: RuneResonance = p.class_resource
			rr.etch("force", p.global_position + Vector3(2.2, 0, 1.0))
			rr.etch("storm", p.global_position + Vector3(-2.4, 0, 1.6))
			rr.etch("ward", p.global_position)
			await _wait(0.5)
			await _shot("12_runes")
			for r in rr.runes():
				r.fade()
		var slot: Control = ui.hud.slots[0]
		Tooltips.show_text(TooltipText.skill(0), slot.get_global_rect().position, slot.get_global_rect(), slot)
		await _shot("11_skill_tooltip")
		Tooltips.hide_tip()
		# inventory + equipment + item tooltip (hover a rare in the grid)
		ui.inventory.visible = true
		ui.relayout()
		await _wait(0.3)
		await _shot("20_inventory")
		var inv_panel: InventoryPanel = ui.inventory
		var target: ItemInstance = null
		var tpos := Vector2i.ZERO
		for e in GameState.inventory.entries:
			var it: ItemInstance = e["item"]
			if it.rarity == ItemInstance.Rarity.RARE and it.is_equippable():
				target = it
				tpos = e["pos"]
				break
		if target != null:
			var local := InventoryPanel.GRID_POS + (Vector2(tpos) + Vector2(target.footprint()) * 0.5) * InventoryPanel.CELL
			inv_panel.call("_update_tooltip", local)
			await _shot("21_item_tooltip")
			Tooltips.hide_tip()
		var eq_r: Rect2 = InventoryPanel.SLOT_RECTS["amulet"]
		inv_panel.call("_update_tooltip", eq_r.get_center())
		await _shot("22_legendary_tooltip")
		Tooltips.hide_tip()
		ui.inventory.visible = false
		ui.character.visible = true
		ui.relayout()
		await _wait(0.3)
		await _shot("30_character")
		ui.character.visible = false
		ui.skills.visible = true
		ui.relayout()
		await _wait(0.3)
		await _shot("31_skills")
		ui.skills.visible = false
		ui.passives.visible = true
		ui.passives.position = Vector2.ZERO
		ui.passives.size = ui.passives.get_viewport_rect().size  # full-rect anchors resolve late off-tree
		ui.passives.call("_center_on_start")
		var gz := OS.get_environment("GALLERY_ZOOM")
		if gz != "":  # zoomed view of the class' own cluster (start -> mastery)
			var n: Dictionary = DB.passive_tree.get_node_data(GameState.class_def().passive_start)
			ui.passives.zoom = gz.to_float()
			ui.passives.offset = -(n["pos"] as Vector2) * 1.6 * ui.passives.zoom
		ui.passives.queue_redraw()
		ui.relayout()
		await _wait(0.3)
		await _shot("32_passives")
		ui.passives.visible = false
		ui.open_service("stash")
		ui.relayout()
		await _wait(0.3)
		await _shot("40_stash")
		ui.call("_close_all")
		ui.open_service("trader")
		ui.relayout()
		await _wait(0.3)
		await _shot("41_vendor")
		ui.call("_close_all")
		ui.open_service("smithy")
		var pick: ItemInstance = GameState.inventory.equipment.get("weapon")
		ui.service.select(pick)
		ui.relayout()
		await _wait(0.3)
		await _shot("42_smithy")
		ui.call("_close_all")
		# VS-03: a story in progress – Q1 handed in, Q2 and Q3 running, S1 ready for its decision
		QuestManager.accept("q1_smoke")
		for f in ["fields_bell_rung", "warning_bell", "mines_lever_a"]:
			GameState.set_flag(f)
		EventBus.area_entered.emit("fields")
		QuestManager.turn_in("q1_smoke")
		QuestManager.accept("q2_deep")
		QuestManager.accept("q3_ramparts")
		GameState.set_flag("ramparts_captain_1")
		QuestManager.accept("q_mist")
		for k in 20:
			EventBus.enemy_killed.emit("skeleton", Vector3.ZERO, 1.0, false)
		QuestManager.notify_reach("forest_shrine")
		ui.open_dialogue("captain_marr")
		ui.relayout()
		await _wait(0.3)
		await _shot("34_dialogue")
		ui.dialogue.show_node("king")
		await _wait(0.2)
		await _shot("35_dialogue_node")
		ui.dialogue.close()
		ui.open_dialogue("caddoc")
		ui.dialogue.show_turn_in("q_mist")
		ui.relayout()
		await _wait(0.3)
		await _shot("36_dialogue_choice")
		ui.dialogue.close()
		ui.quests.visible = true
		ui.call("_refresh_quests")
		ui.relayout()
		await _wait(0.3)
		await _shot("33_quests")
		ui.quests.visible = false
		# loot on the ground with labels
		if p != null:
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			var drops := [LootGenerator.roll_item("battle_axe", 12, 3, rng), LootGenerator.roll_item("silk_robe", 12, 1, rng),
				LootGenerator.roll_legendary("unique_mistwalker", 12, false, rng), ItemInstance.create("shard_fortune", 1),
				ItemInstance.create("life_flask", 1), LootGenerator.roll_item("iron_cap", 12, 0, rng),
				LootGenerator.roll_item("gold_ring", 12, 2, rng)]
			var i := 0
			for it in drops:
				var off := Vector3(cos(i * 0.9) * 2.2, 0, sin(i * 0.9) * 2.2 + 1.5)
				WorldItem.spawn(hub, it, p.global_position + off)
				i += 1
		await _wait(0.6)
		await _shot("50_loot_labels")
		ui._toggle_pause(true)
		await _wait(0.2)
		await _shot("60_pause")
		ui.open_settings()
		await _wait(0.2)
		await _shot("61_settings")
		ui._toggle_pause(false)
		ui.show_death()
		await _wait(0.2)
		await _shot("62_death")
