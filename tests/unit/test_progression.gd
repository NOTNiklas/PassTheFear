extends RefCounted

var runner


func test_xp_and_level_up() -> void:
	GameState.new_character("warrior", "Test")
	var life1 := GameState.stats.get_stat("life")
	GameState.add_xp(GameState.xp_needed(1) + 5.0)
	runner.check(GameState.level == 2 and GameState.passive_points == 1, "level 2 + 1 point")
	runner.check(runner.near(GameState.xp, 5.0), "overflow xp kept")
	runner.check(GameState.stats.get_stat("life") > life1, "life grows per level")


func test_passive_allocation_paths() -> void:
	GameState.new_character("sorcerer", "Test")
	var tree: PassiveTreeData = DB.passive_tree
	var start := tree.start_for_class("sorcerer")
	runner.check(start != "" and GameState.allocated == [start], "starts at class node")
	GameState.passive_points = 3
	runner.check(not GameState.allocate_passive("warrior_notable"), "cannot allocate unconnected node")
	runner.check(GameState.allocate_passive("sorcerer_s0"), "adjacent node")
	runner.check(GameState.allocate_passive("sorcerer_s1"), "next node")
	runner.check(not GameState.refund_passive("sorcerer_s0"), "cannot refund node that disconnects s1")
	runner.check(GameState.refund_passive("sorcerer_s1") and GameState.refund_passive("sorcerer_s0"), "refund leaf first")
	runner.check(GameState.passive_points == 3, "points returned")


func test_every_class_builds() -> void:
	for cid in DB.class_order():
		GameState.new_character(cid, "T")
		runner.check(GameState.stats.get_stat("life") > 40.0, "%s life" % cid)
		runner.check(GameState.skill_bar.size() == 5, "%s has 5 skills" % cid)
		for sid in GameState.skill_bar:
			runner.check(DB.skill(sid) != null, "%s skill %s exists" % [cid, sid])
		runner.check(GameState.inventory.equipment.has("weapon"), "%s starts with a weapon" % cid)
		runner.check(ResourceLoader.exists(GameState.class_def().model_path), "%s model exists" % cid)


func test_supports() -> void:
	GameState.new_character("ranger", "T")
	var it := ItemInstance.create("support_volley")
	GameState.inventory.add(it)
	runner.check(GameState.socket_support(1, it), "volley on explosive arrow")
	runner.check(int(GameState.support_mods(1).get("projectile_add", 0)) == 2, "+2 projectiles")
	var bad := ItemInstance.create("support_volley")
	GameState.inventory.add(bad)
	runner.check(not GameState.socket_support(2, bad), "volley not on poison trap (no projectile tag)")
	runner.check(GameState.unsocket_support(1, "volley"), "unsocket returns item")


func test_save_roundtrip() -> void:
	GameState.new_character("monk", "Saver")
	GameState.save_slot = 9
	GameState.add_xp(500.0)
	GameState.inventory.add(ItemInstance.create("gold_ring", 5))
	QuestManager.reset()
	QuestManager.accept("q_mist")  # VS-03: S1 is given by Brother Caddoc
	QuestManager.notify_reach("forest_shrine")
	runner.check(SaveManager.save_game(9), "save ok")
	var lvl := GameState.level
	var items := GameState.inventory.all_items().size()
	GameState.new_character("warrior", "Other")
	runner.check(SaveManager.load_game(9), "load ok")
	runner.check(GameState.class_id == "monk" and GameState.level == lvl, "class and level restored")
	runner.check(GameState.inventory.all_items().size() == items, "items restored")
	runner.check(int(QuestManager.states["q_mist"]["progress"].get("shrine", 0)) == 1, "quest progress restored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.slot_path(9)))
