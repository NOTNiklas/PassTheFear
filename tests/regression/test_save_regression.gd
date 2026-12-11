extends RefCounted
## Regression: saves must survive a round trip and project renames.

var runner

const SLOT := 97


func _cleanup() -> void:
	for p in [SaveManager.slot_path(SLOT), SaveManager.slot_path(SLOT) + ".tmp", SaveManager.backup_path(SLOT)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_round_trip_restores_character() -> void:
	_cleanup()
	GameState.new_character("ranger", "Regress")
	GameState.add_xp(GameState.xp_needed(1) + 3.0)
	GameState.passive_points = 0
	var level := GameState.level
	var items := GameState.inventory.all_items().size()
	var prev_slot := GameState.save_slot
	GameState.save_slot = SLOT
	runner.check(SaveManager.save_game(SLOT), "save succeeds")
	GameState.new_character("warrior", "Other")
	runner.check(SaveManager.load_game(SLOT), "load succeeds")
	runner.check(GameState.class_id == "ranger" and GameState.level == level, "class and level restored")
	runner.check(GameState.inventory.all_items().size() == items, "inventory restored")
	runner.check(SaveManager.read_save(SLOT).get("schema_version") == SaveManager.SCHEMA_VERSION, "schema version written")
	GameState.save_slot = prev_slot
	_cleanup()


func test_corrupt_save_is_rejected_without_crash() -> void:
	_cleanup()
	DirAccess.make_dir_recursive_absolute(SaveManager.DIR)
	var f := FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var prev_echo := Log.echo
	Log.echo = false
	runner.check(SaveManager.read_save(SLOT).is_empty(), "corrupt save returns empty")
	runner.check(SaveManager.last_error != "", "error recorded")
	Log.echo = prev_echo
	_cleanup()


func test_legacy_saves_are_imported_once() -> void:
	_cleanup()
	var legacy := ProjectSettings.globalize_path("user://legacy_test/saves")
	DirAccess.make_dir_recursive_absolute(legacy)
	var f := FileAccess.open(legacy.path_join("slot_%d.json" % SLOT), FileAccess.WRITE)
	f.store_string("{\"schema_version\": 1}")
	f.close()
	runner.check(SaveManager.import_legacy_saves(legacy) == 1, "one legacy save imported")
	runner.check(FileAccess.file_exists(SaveManager.slot_path(SLOT)), "file present in new folder")
	runner.check(SaveManager.import_legacy_saves(legacy) == 0, "existing files are not overwritten")
	DirAccess.remove_absolute(legacy.path_join("slot_%d.json" % SLOT))
	_cleanup()
