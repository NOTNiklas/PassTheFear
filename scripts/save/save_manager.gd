extends Node
## Versioned JSON saves in user://saves. Writes go to a temp file first and are then
## renamed, so a crash mid-write never corrupts the previous save.

const SCHEMA_VERSION := 2
const DIR := "user://saves"
## Project names whose user:// folders may still hold saves (the user:// folder follows
## application/config/name). Saves found there are copied once into DIR.
const LEGACY_PROJECT_NAMES := ["Dark Ascension"]

var last_error: String = ""


func _ready() -> void:
	for legacy_name in LEGACY_PROJECT_NAMES:
		var legacy_dir := OS.get_user_data_dir().get_base_dir().path_join(legacy_name).path_join("saves")
		var n := import_legacy_saves(legacy_dir)
		if n > 0:
			Log.info("save", "imported %d save(s) from %s" % [n, legacy_dir])


## Copies *.json saves from `legacy_dir` into DIR without overwriting existing files.
## Returns the number of files copied.
func import_legacy_saves(legacy_dir: String) -> int:
	if legacy_dir == ProjectSettings.globalize_path(DIR) or not DirAccess.dir_exists_absolute(legacy_dir):
		return 0
	var src := DirAccess.open(legacy_dir)
	if src == null:
		return 0
	DirAccess.make_dir_recursive_absolute(DIR)
	var copied := 0
	for f in src.get_files():
		if not f.ends_with(".json") or FileAccess.file_exists(DIR.path_join(f)):
			continue
		if DirAccess.copy_absolute(legacy_dir.path_join(f), DIR.path_join(f)) == OK:
			copied += 1
		else:
			Log.warn("save", "could not import %s" % legacy_dir.path_join(f))
	return copied


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [DIR, slot]


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func build_save() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "saved_at": Time.get_datetime_string_from_system(),
		"character": GameState.to_dict(), "quests": QuestManager.to_dict()}


func save_game(slot: int = -1) -> bool:
	if not GameState.active:
		return false
	if slot < 0:
		slot = GameState.save_slot
	DirAccess.make_dir_recursive_absolute(DIR)
	var tmp := slot_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "cannot write %s" % tmp
		Log.error("save", last_error)
		return false
	f.store_string(JSON.stringify(build_save(), "\t"))
	f.close()
	var dir := DirAccess.open(DIR)
	if dir.file_exists(slot_path(slot).get_file()):
		dir.remove(slot_path(slot).get_file())
	var err := dir.rename(tmp.get_file(), slot_path(slot).get_file())
	if err != OK:
		last_error = "rename failed %d" % err
		Log.error("save", last_error)
		return false
	Log.info("save", "saved slot %d" % slot)
	return true


func read_save(slot: int = 0) -> Dictionary:
	if not has_save(slot):
		return {}
	var txt := FileAccess.get_file_as_string(slot_path(slot))
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		last_error = "save file is corrupt"
		Log.error("save", "%s: %s" % [last_error, slot_path(slot)])
		return {}
	return migrate(data)


## Upgrades older schema versions in place. Add a branch per schema bump.
func migrate(data: Dictionary) -> Dictionary:
	var v := int(data.get("schema_version", 0))
	if v < 1:
		data["schema_version"] = 1
		data["quests"] = data.get("quests", {})
	if v < 2:
		# Day 13: six rarities. The old UNIQUE (3) is now LEGENDARY (4); 3 means EPIC.
		var ch: Dictionary = data.get("character", {})
		for key in ["inventory", "stash"]:
			var inv: Dictionary = ch.get(key, {})
			for g in inv.get("grid", []):
				_migrate_item_v2(g.get("item", {}))
			var eq: Dictionary = inv.get("equipment", {})
			for slot in eq:
				_migrate_item_v2(eq[slot])
		data["schema_version"] = 2
	return data


static func _migrate_item_v2(item: Dictionary) -> void:
	if int(item.get("rarity", 0)) == 3:
		item["rarity"] = 4


func load_game(slot: int = 0) -> bool:
	var data := read_save(slot)
	if data.is_empty():
		return false
	GameState.save_slot = slot
	GameState.load_dict(data["character"])
	QuestManager.load_dict(data.get("quests", {}))
	return true


func summary(slot: int = 0) -> String:
	var d := read_save(slot)
	if d.is_empty():
		return ""
	var c: Dictionary = d["character"]
	var cd := DB.class_def(c.get("class_id", ""))
	return "%s – Level %d %s" % [c.get("name", "?"), int(c.get("level", 1)), cd.display_name if cd else "?"]
