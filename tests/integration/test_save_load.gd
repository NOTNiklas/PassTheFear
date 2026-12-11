extends RefCounted
## Day 18: a character is saved, loaded and restored exactly – for every class, from older save
## versions, and through damaged or unknown data.

var runner

const SLOT := 96
const FIXTURES := "res://tests/fixtures/saves/"


func _cleanup() -> void:
	for p in [SaveManager.slot_path(SLOT), SaveManager.slot_path(SLOT) + ".tmp", SaveManager.backup_path(SLOT)]:
		if DirAccess.dir_exists_absolute(p):
			DirAccess.remove_absolute(p)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Everything a save should restore, including derived values the save does not store.
func _snapshot() -> Dictionary:
	var d := SaveManager.build_save()
	d.erase("saved_at")
	var derived := {}
	for k in ["life", "mana", "armor", "evasion", "str", "dex", "int", "vit", "will", "res_fire", "crit_chance",
			"damage", "life_regen", "mana_regen"]:
		derived[k] = GameState.stats.get_stat(k)
	d["derived"] = derived
	d["weapon"] = GameState.weapon_profile()
	return d


## Deep equality where JSON's int/float difference does not count.
func _same(a: Variant, b: Variant, path: String = "") -> String:
	if (a is int or a is float) and (b is int or b is float):
		return "" if absf(float(a) - float(b)) < 0.0001 else "%s: %s != %s" % [path, a, b]
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return "%s: keys %s != %s" % [path, a.keys(), b.keys()]
		for k in a:
			if not b.has(k):
				return "%s: missing %s" % [path, k]
			var r := _same(a[k], b[k], "%s/%s" % [path, k])
			if r != "":
				return r
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: length %d != %d" % [path, a.size(), b.size()]
		for i in a.size():
			var r2 := _same(a[i], b[i], "%s[%d]" % [path, i])
			if r2 != "":
				return r2
		return ""
	if typeof(a) != typeof(b) and not (a is String or a is StringName) :
		return "%s: type %s != %s" % [path, typeof(a), typeof(b)]
	return "" if str(a) == str(b) else "%s: %s != %s" % [path, a, b]


## A character with something in every saved system.
func _rich_character(cid: String, rng: RandomNumberGenerator) -> void:
	GameState.new_character(cid, "Saver " + cid)
	GameState.add_xp(GameState.xp_needed(1) + GameState.xp_needed(2) + GameState.xp_needed(3) + 7.0)
	# passives: spend every point on reachable nodes
	var guard := 0
	while GameState.passive_points > 0 and guard < 50:
		guard += 1
		for n in DB.passive_tree.nodes:
			if GameState.can_allocate(n["id"]):
				GameState.allocate_passive(n["id"])
				break
	# a support socketed on the first slot that accepts it
	for slot in GameState.BAR_SIZE:
		for e in GameState.inventory.entries:
			var it: ItemInstance = e["item"]
			if it.base_id.begins_with("support_") and GameState.socket_problem(slot, it.base_id.trim_prefix("support_")) == "":
				GameState.socket_support(slot, it)
				break
		if not GameState.supports[slot].is_empty():
			break
	GameState.swap_bar(0, GameState.skill_bar[1])
	# crafted / rolled items in the bag and in the stash
	for i in 3:
		GameState.inventory.add(LootGenerator.roll_item("gold_ring", 8, ItemInstance.Rarity.RARE, rng))
	GameState.stash.add(LootGenerator.roll_item("knight_sword", 9, ItemInstance.Rarity.EPIC, rng))
	GameState.stash.add(ItemInstance.create("ash_shard", 7))
	# quests, world progress, location
	for i in 5:
		EventBus.enemy_killed.emit("skeleton", Vector3.ZERO, 1.0, false)
	EventBus.boss_defeated.emit("hollow_king")
	GameState.unlocked_areas.append("forest")
	GameState.current_area = "forest"
	GameState.spawn_point = "from_throne"
	GameState.playtime = 1234.5


func test_round_trip_every_class() -> void:
	_cleanup()
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	var prev_slot := GameState.save_slot
	for cid in DB.class_order():
		_rich_character(cid, rng)
		runner.check(GameState.allocated.size() > 1 and GameState.supports.any(func(l): return not l.is_empty())
			and GameState.stash.entries.size() >= 2 and GameState.level >= 4, "%s: rich state built" % cid)
		var before := _snapshot()
		runner.check(SaveManager.save_game(SLOT), "%s: save" % cid)
		GameState.new_character("warrior" if cid != "warrior" else "ranger", "Someone else")
		runner.check(SaveManager.load_game(SLOT), "%s: load" % cid)
		var diff := _same(before, _snapshot())
		runner.check(diff == "", "%s: everything restored %s" % [cid, diff])
		runner.check(SaveManager.last_notes.is_empty(), "%s: clean load %s" % [cid, SaveManager.last_notes])
		runner.check(GameState.boss_kills("hollow_king") == 1 and int(GameState.world["counters"]["kills"]) >= 5,
			"%s: world progress restored" % cid)
		runner.check(QuestManager.states["q_mist"]["progress"].get("kill", 0) == 5, "%s: quest progress restored" % cid)
		# stability: saving a loaded game twice gives the same file
		SaveManager.save_game(SLOT)
		var a := FileAccess.get_file_as_string(SaveManager.slot_path(SLOT))
		SaveManager.load_game(SLOT)
		SaveManager.save_game(SLOT)
		var b := FileAccess.get_file_as_string(SaveManager.slot_path(SLOT))
		var ja: Dictionary = JSON.parse_string(a)
		var jb: Dictionary = JSON.parse_string(b)
		ja.erase("saved_at")
		jb.erase("saved_at")
		runner.check(JSON.stringify(ja) == JSON.stringify(jb), "%s: save → load → save is stable" % cid)
	GameState.save_slot = prev_slot
	_cleanup()


func test_migration_from_old_versions() -> void:
	var v1 := SaveManager.parse_save(FileAccess.get_file_as_string(FIXTURES + "save_v1.json"), "v1")
	runner.check(int(v1.get("schema_version", 0)) == SaveManager.SCHEMA_VERSION, "v1 migrated to the current version")
	runner.check(v1["character"].has("world") and v1["character"]["spawn"] == "default", "v1 gains world and spawn")
	var ring: Dictionary = v1["character"]["inventory"]["grid"][0]["item"]
	runner.check(int(ring["rarity"]) == ItemInstance.Rarity.LEGENDARY, "v1 unique became legendary (v2 step)")
	var notes: Array = GameState.load_dict(v1["character"])
	notes.append_array(QuestManager.load_dict(v1["quests"]))
	runner.check(notes.is_empty(), "v1 loads cleanly %s" % [notes])
	runner.check(GameState.class_id == "ranger" and GameState.level == 3 and GameState.current_area == "forest",
		"v1 character restored")
	runner.check(GameState.inventory.equipment.has("weapon"), "v1 equipment restored")
	runner.check(int(QuestManager.states["q_mist"]["progress"]["kill"]) == 7, "v1 quest progress restored")
	runner.check((GameState.world["areas_visited"] as Array).has("forest"), "v1 visited areas from unlocked areas")
	var v2 := SaveManager.parse_save(FileAccess.get_file_as_string(FIXTURES + "save_v2.json"), "v2")
	runner.check(int(v2["character"]["inventory"]["grid"][0]["item"]["rarity"]) == ItemInstance.Rarity.EPIC,
		"v2 epic stays epic")
	notes = GameState.load_dict(v2["character"])
	runner.check(GameState.skill_bar.size() == GameState.BAR_SIZE and DB.skill(GameState.skill_bar[0]) != null,
		"v2 empty skill bar refilled from the class")
	runner.check(GameState.supports.size() == GameState.BAR_SIZE, "v2 supports padded")
	QuestManager.load_dict(v2["quests"])
	runner.check(QuestManager.is_done("q_mist") and QuestManager.states["q_hollow_king"]["status"] == "active",
		"v2 quest states restored")


func test_unknown_ids_are_dropped_safely() -> void:
	var prev_echo := Log.echo
	Log.echo = false
	GameState.new_character("ranger", "Base")
	var d := GameState.to_dict()
	d["allocated"] = ["start_ranger", "no_such_node"]
	d["passive_points"] = 0
	d["skill_bar"] = ["quick_shot", "no_such_skill", "venom_arrow", "arrow_rain", "rift_step"]
	d["supports"] = [["no_such_support"], [], [], [], []]
	d["unlocked_areas"] = ["hub", "atlantis"]
	d["area"] = "atlantis"
	d["level"] = 999
	(d["inventory"]["grid"] as Array).append({"item": {"base": "no_such_item"}, "x": 0, "y": 0})
	(d["inventory"]["grid"] as Array).append({"item": {"base": "gold_ring", "rarity": 9, "qty": 5}, "x": 99, "y": 0})
	d["inventory"]["equipment"]["helmet"] = {"base": "hunting_bow"}
	var notes: Array = GameState.load_dict(d)
	runner.check(notes.size() >= 7, "every problem reported (%d) %s" % [notes.size(), notes])
	runner.check(GameState.passive_points == 1 and not GameState.allocated.has("no_such_node"), "unknown passive refunded")
	runner.check(GameState.skill_bar[1] == "split_arrow", "unknown skill replaced by the class skill")
	runner.check(GameState.supports[0].is_empty(), "unknown support removed")
	runner.check(GameState.current_area == "hub" and not GameState.unlocked_areas.has("atlantis"), "unknown area removed")
	runner.check(GameState.level == GameState.MAX_LEVEL, "level clamped")
	var ring_ok := false
	var bow_in_bag := false
	for it in GameState.inventory.all_items():
		var item := it as ItemInstance
		if item.base_id == "gold_ring":
			ring_ok = item.rarity <= ItemInstance.Rarity.MYTHIC and item.quantity == 1
		if item.base_id == "hunting_bow" and not GameState.inventory.equipment.values().has(item):
			bow_in_bag = true
	runner.check(ring_ok, "misplaced ring re-placed with clamped rarity and stack")
	runner.check(bow_in_bag, "bow worn in the helmet slot moved to the bag")
	Log.echo = prev_echo


func test_damaged_files_and_backup() -> void:
	_cleanup()
	var prev_echo := Log.echo
	Log.echo = false
	var prev_slot := GameState.save_slot
	GameState.new_character("monk", "First")
	runner.check(SaveManager.save_game(SLOT), "first save")
	GameState.char_name = "Second"
	runner.check(SaveManager.save_game(SLOT), "second save")
	runner.check(FileAccess.file_exists(SaveManager.backup_path(SLOT)), "previous save kept as .bak")
	var bak := SaveManager.read_file(SaveManager.backup_path(SLOT))
	runner.check(str(bak["character"]["name"]) == "First", "backup holds the previous save")
	# truncated main file → backup is used
	var text := FileAccess.get_file_as_string(SaveManager.slot_path(SLOT))
	var f := FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string(text.left(text.length() / 2))
	f.close()
	runner.check(SaveManager.load_game(SLOT), "truncated save falls back to the backup")
	runner.check(GameState.char_name == "First" and not SaveManager.last_notes.is_empty(), "backup loaded and reported")
	# structurally invalid main file (unknown class)
	f = FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version": 3, "character": {"class_id": "dragon"}}))
	f.close()
	runner.check(SaveManager.read_file(SaveManager.slot_path(SLOT)).is_empty() and SaveManager.last_error.contains("unknown class"),
		"invalid save refused with a reason")
	# a save from a newer game version is refused, the backup is not used in its place
	f = FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version": SaveManager.SCHEMA_VERSION + 1, "character": {"class_id": "monk"}}))
	f.close()
	runner.check(SaveManager.read_save(SLOT).is_empty() and SaveManager.last_error.begins_with("newer"),
		"newer save version refused")
	# write failure: the temp path is blocked by a folder → previous save untouched
	GameState.new_character("monk", "Third")
	SaveManager.save_game(SLOT)
	DirAccess.make_dir_recursive_absolute(SaveManager.slot_path(SLOT) + ".tmp")
	GameState.char_name = "Fourth"
	runner.check(not SaveManager.save_game(SLOT), "blocked write reports failure")
	runner.check(str(SaveManager.read_file(SaveManager.slot_path(SLOT))["character"]["name"]) == "Third",
		"previous save survives a failed write")
	Log.echo = prev_echo
	GameState.save_slot = prev_slot
	_cleanup()


func test_autosave_points() -> void:
	_cleanup()
	var prev := SaveManager.autosave_enabled
	var prev_slot := GameState.save_slot
	SaveManager.autosave_enabled = true
	GameState.new_character("witch", "Auto")
	GameState.save_slot = SLOT
	var saved := [0]
	var cb := func(slot: int):
		if slot == SLOT:
			saved[0] += 1
	EventBus.game_saved.connect(cb)
	GameState.add_xp(GameState.xp_needed() + 1.0)
	await runner.get_tree().process_frame
	runner.check(saved[0] == 1, "level up autosaves once")
	EventBus.boss_defeated.emit("hollow_king")
	EventBus.level_up.emit(GameState.level)  # same frame: coalesced into one write
	await runner.get_tree().process_frame
	runner.check(saved[0] == 2, "boss kill autosaves; requests in one frame are coalesced (%d)" % saved[0])
	EventBus.game_saved.disconnect(cb)
	SaveManager.autosave_enabled = prev
	GameState.save_slot = prev_slot
	_cleanup()
