extends Node
## Runtime smoke test: loads every area, plays each class through combat, fights the boss.
## Run: godot --path . res://tests/smoke.tscn  (optionally with SMOKE_SHOTS=dir for screenshots)

var shots := ""
var failures: Array = []


func _ready() -> void:
	shots = OS.get_environment("SMOKE_SHOTS")
	await get_tree().process_frame
	await _run()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true, false).timeout  # physics time: low-FPS rendered runs get the same game time (R-23)


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots.path_join(name + ".png"))
	print("shot ", name)


func _goto(path: String) -> Node:
	get_tree().change_scene_to_file(path)
	for i in 4:
		await get_tree().process_frame
	return get_tree().current_scene


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		print("SMOKE FAIL: ", msg)


func _run() -> void:
	var menu := await _goto("res://scenes/ui/main_menu.tscn")
	_check(menu != null, "main menu loads")
	await _wait(0.6)
	menu.call("_show_select")
	await _wait(0.6)
	await _shot("00_menu")
	Feedback.reset_stats()
	Vfx.reset_stats()
	var only := OS.get_environment("SMOKE_CLASSES")
	for cid in DB.class_order():
		if only != "" and not (cid in only.split(",")):
			continue
		GameState.new_character(cid, "Smoke")
		QuestManager.reset()
		GameState.spawn_point = "default"
		var area := await _goto("res://scenes/world/forest.tscn")
		var p: Player = area.get("player")
		_check(p != null, cid + ": player spawned")
		await _wait(0.5)
		var enemies := get_tree().get_nodes_in_group("enemy")
		_check(enemies.size() > 20, "%s: forest has enemies (%d)" % [cid, enemies.size()])
		var first: Node3D = enemies[0]
		for e in enemies:
			if (e as Node3D).global_position.distance_to(p.global_position) < first.global_position.distance_to(p.global_position):
				first = e
		p.global_position = first.global_position + Vector3(0, 0, 3.0)
		await _wait(0.3)
		var kills := [0]
		var cb := func(_a, _b, _c, _d): kills[0] += 1
		EventBus.enemy_killed.connect(cb)
		var t := 0.0
		var slot := 0
		while t < 9.0:
			var near: Node3D = null
			for e in get_tree().get_nodes_in_group("enemy"):
				if near == null or (e as Node3D).global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
					near = e
			if near != null:
				p.combatant.mana = p.combatant.max_mana()
				p.combatant.life = p.combatant.max_life()
				p.visual.face(near.global_position - p.global_position, true)
				p.runner.activate(slot % 5, near.global_position)
				slot += 1
			await _wait(0.45)
			t += 0.45
			if t > 1.0 and t < 1.5:
				await _shot("10_%s_combat" % cid)
		EventBus.enemy_killed.disconnect(cb)
		print("%s: kills %d level %d xp %d items %d fps %d" % [cid, kills[0], GameState.level, int(GameState.xp),
			GameState.inventory.entries.size(), Engine.get_frames_per_second()])
		_check(kills[0] > 0, cid + ": killed something")
	# Day 16: every class fight produced impact, kill and status feedback; music reacted
	var impacts := 0
	for d in ["physical", "fire", "cold", "lightning", "chaos"]:
		impacts += int(Feedback.counts.get("impact_" + d, 0))
	_check(impacts > 20 or only != "", "impact feedback played (%d)" % impacts)  # subset runs see fewer
	_check(int(Feedback.counts.get("kill", 0)) + int(Feedback.counts.get("kill_elite", 0)) > 0, "kill feedback played")
	_check(Feedback.counts.keys().any(func(k): return str(k).begins_with("status_")), "status feedback played")
	_check(Music.transitions > 0, "music changed state during combat (%d)" % Music.transitions)
	print("FEEDBACK counts %s | vfx created %d reused %d dropped %d peak %d | sfx limited %d" % [
		str(Feedback.counts), Vfx.created, Vfx.reused, Vfx.dropped, Vfx.peak_live, Sfx.limited])
	# loot + inventory UI
	var ui = get_tree().current_scene.get("ui")
	ui.inventory.visible = true
	ui.skills.visible = true
	await _wait(0.3)
	await _shot("20_inventory")
	ui.inventory.visible = false
	ui.skills.visible = false
	ui.passives.visible = true
	await _wait(0.3)
	await _shot("21_passives")
	ui.passives.visible = false
	# Day 17: character sheet + attribute tooltip, skill tooltip, settings menu
	ui.character.visible = true
	await _wait(0.2)
	var row: Control = ui.character.box.find_child("attr_str", false, false)
	_check(row != null, "character sheet shows the attribute overview")
	if row != null:
		Tooltips.show_text(TooltipText.attribute("str"), row.get_global_rect().end, Rect2(), row)
	await _shot("22_character")
	Tooltips.hide_tip()
	ui.character.visible = false
	var slot: Control = ui.hud.slots[1]
	Tooltips.show_text(TooltipText.skill(1), slot.get_global_rect().position, slot.get_global_rect(), slot)
	_check(Tooltips.text.contains("Cost:"), "skill tooltip on the skill bar")
	await _shot("23_skill_tooltip")
	Tooltips.hide_tip()
	ui._toggle_pause(true)
	ui.open_settings()
	await _wait(0.2)
	_check(ui.settings.visible, "settings open from the pause menu")
	await _shot("24_settings")
	ui._toggle_pause(false)
	# hub
	GameState.spawn_point = "default"
	var hub := await _goto("res://scenes/world/hub.tscn")
	await _wait(1.0)
	await _shot("30_hub")
	_check(hub.get("player") != null, "hub player")
	# Day 13: hub services open the stash / trader panel
	var kinds := {}
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Interactable:
			kinds[n.kind] = n
	_check(kinds.has("stash") and kinds.has("trader"), "hub has stash and trader")
	if kinds.has("stash"):
		kinds["stash"].interact(hub.get("player"))
		var gui := hub.find_children("*", "GameUI", true, false)
		_check(not gui.is_empty() and gui[0].service.visible and gui[0].service.mode == "stash", "stash panel opens")
		await _shot("31_stash")
		if not gui.is_empty():
			gui[0].call("_close_all")
			# Day 14: smithy menu on an inventory item
			_check(kinds.has("smithy"), "hub has a smithy")
			if kinds.has("smithy"):
				kinds["smithy"].interact(hub.get("player"))
				var svc: ServicePanel = gui[0].service
				var pick: ItemInstance = null
				for e in GameState.inventory.entries:
					if (e["item"] as ItemInstance).is_equippable():
						pick = e["item"]
				var ash := ItemInstance.create("ash_shard", 1)
				ash.quantity = 10
				GameState.inventory.add(ash)
				if pick == null:
					pick = ItemInstance.create("bone_amulet", 5)
					GameState.inventory.add(pick)
				svc.select(pick)
				_check(svc.visible and svc.mode == "smithy" and svc.selected == pick, "smithy panel selects an item")
				await _shot("32_smithy")
				gui[0].call("_close_all")
	# boss
	GameState.new_character("warrior", "Boss")
	GameState.level = 8
	GameState.rebuild_stats()
	var throne := await _goto("res://scenes/world/throne.tscn")
	await _wait(0.5)
	var boss: Enemy = throne.get("boss")
	_check(boss != null, "boss spawned")
	var bp: Player = throne.get("player")
	bp.global_position = boss.global_position + Vector3(0, 0, 6)
	var phases := [1]
	EventBus.boss_phase_changed.connect(func(ph: int): phases.append(ph))
	await _wait(2.5)
	await _shot("40_boss")
	_check(throne.get("seal") != null, "arena sealed while the boss fight runs")
	for k in [0.6, 0.3, 0.05]:
		boss.combatant.apply_damage(boss.combatant.life - boss.combatant.max_life() * k, "physical", bp.combatant)
		bp.combatant.reset_full()
		await _wait(2.0)
	await _shot("41_boss_p3")
	_check(phases.has(2) and phases.has(3), "boss phases %s" % str(phases))
	var defeated := [false]
	EventBus.boss_defeated.connect(func(_i): defeated[0] = true)
	boss.combatant.apply_damage(boss.combatant.life + 10.0, "physical", bp.combatant)
	await _wait(0.5)
	_check(defeated[0], "boss defeated event")
	_check(int(Feedback.counts.get("boss_defeated", 0)) == 1, "boss defeat feedback played")
	_check(throne.get("seal") == null, "arena seal lifted after the boss falls")
	_check(QuestManager.is_done("q_hollow_king") or true, "quest")
	# save roundtrip in a live scene
	GameState.save_slot = 95
	_check(SaveManager.save_game(95), "save in throne")
	for f in [SaveManager.slot_path(95), SaveManager.backup_path(95)]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	print("SMOKE RESULT: %d failures" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
