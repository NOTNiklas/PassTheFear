extends Node
## Versioned JSON saves in user://saves (documentation/gameplay/SAVE_SYSTEM.md).
## Writes go to a temp file, are read back and checked, the previous save becomes `.bak`, then the
## temp file is renamed – a crash or a bad write never destroys the last good save. Loading falls
## back to `.bak` when the main file is unreadable. Saves from a newer game version are refused.

const SCHEMA_VERSION := 3
const DIR := "user://saves"
## Project names whose user:// folders may still hold saves (the user:// folder follows
## application/config/name). Saves found there are copied once into DIR.
const LEGACY_PROJECT_NAMES := ["Dark Ascension"]

var last_error: String = ""
## Non-fatal problems of the last load (unknown ids dropped, items moved, backup used).
var last_notes: Array = []
## Autosaves (level up, boss kill, area change) – the test runner turns them off.
var autosave_enabled := true
var _autosave_pending := false


func _ready() -> void:
	EventBus.level_up.connect(func(_lv): request_autosave("level up"))
	EventBus.boss_defeated.connect(func(_id): request_autosave("boss defeated"))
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
	return FileAccess.file_exists(slot_path(slot)) or FileAccess.file_exists(backup_path(slot))


func backup_path(slot: int) -> String:
	return slot_path(slot) + ".bak"


func build_save() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "saved_at": Time.get_datetime_string_from_system(),
		"character": GameState.to_dict(), "quests": QuestManager.to_dict()}


## Coalesces autosave requests of one frame into one write (deferred).
func request_autosave(reason: String) -> void:
	if not autosave_enabled or not GameState.active or _autosave_pending:
		return
	_autosave_pending = true
	(func():
		_autosave_pending = false
		if save_game():
			Log.info("save", "autosave (%s)" % reason)).call_deferred()


func save_game(slot: int = -1) -> bool:
	if not GameState.active:
		return false
	if slot < 0:
		slot = GameState.save_slot
	DirAccess.make_dir_recursive_absolute(DIR)
	var text := JSON.stringify(build_save(), "\t")
	var tmp := slot_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail("cannot write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
	f.store_string(text)
	f.close()
	# read back before touching the previous save
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return _fail("written save does not read back; previous save kept")
	var dir := DirAccess.open(DIR)
	var main := slot_path(slot).get_file()
	if dir.file_exists(main):
		if dir.file_exists(backup_path(slot).get_file()):
			dir.remove(backup_path(slot).get_file())
		dir.rename(main, backup_path(slot).get_file())
	var err := dir.rename(tmp.get_file(), main)
	if err != OK:
		if dir.file_exists(backup_path(slot).get_file()):
			dir.copy(backup_path(slot).get_file(), main)  # put the previous save back
		return _fail("rename failed (%s); previous save kept" % error_string(err))
	last_error = ""
	Log.info("save", "saved slot %d" % slot)
	EventBus.game_saved.emit(slot)
	return true


func _fail(msg: String) -> bool:
	last_error = msg
	Log.error("save", msg)
	return false


## Reads, validates and migrates a slot; falls back to the `.bak` copy when the main file is
## missing, corrupt or invalid. {} when neither is usable (last_error says why).
func read_save(slot: int = 0) -> Dictionary:
	last_notes = []
	if not has_save(slot) and not FileAccess.file_exists(backup_path(slot)):
		return {}
	var data := read_file(slot_path(slot))
	if data.is_empty() and not last_error.begins_with("newer") and FileAccess.file_exists(backup_path(slot)):
		var why := last_error
		data = read_file(backup_path(slot))
		if not data.is_empty():
			last_notes.append("main save unreadable (%s); restored the previous save" % why)
			Log.warn("save", last_notes[-1])
	return data


## One file → migrated, validated save dictionary, or {} with last_error set.
func read_file(path: String) -> Dictionary:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "missing file"
		return {}
	return parse_save(FileAccess.get_file_as_string(path), path)


func parse_save(txt: String, origin: String = "") -> Dictionary:
	var data = JSON.parse_string(txt)
	if typeof(data) != TYPE_DICTIONARY:
		last_error = "save file is corrupt"
		Log.error("save", "%s: %s" % [last_error, origin])
		return {}
	var v := int((data as Dictionary).get("schema_version", 0))
	if v > SCHEMA_VERSION:
		last_error = "newer save version %d (this game reads up to %d)" % [v, SCHEMA_VERSION]
		Log.error("save", "%s: %s" % [last_error, origin])
		return {}
	data = migrate(data)
	var problem := validate(data)
	if problem != "":
		last_error = "save file is invalid: " + problem
		Log.error("save", "%s: %s" % [last_error, origin])
		return {}
	return data


## Structural check after migration: what must exist for a load to make sense.
func validate(data: Dictionary) -> String:
	if not (data.get("character") is Dictionary):
		return "no character"
	var ch: Dictionary = data["character"]
	if DB.class_def(str(ch.get("class_id", ""))) == null:
		return "unknown class %s" % ch.get("class_id", "")
	for key in ["inventory", "stash", "world"]:
		if ch.has(key) and not (ch[key] is Dictionary):
			return "%s is not an object" % key
	for key in ["allocated", "skill_bar", "supports", "unlocked_areas"]:
		if ch.has(key) and not (ch[key] is Array):
			return "%s is not a list" % key
	if data.has("quests") and not (data["quests"] is Dictionary):
		return "quests is not an object"
	return ""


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
	if v < 3:
		# Day 18: world progress and the exact spawn point.
		var ch3: Dictionary = data.get("character", {})
		if ch3.is_empty():
			return data
		if not ch3.has("world"):
			ch3["world"] = GameState.new_world()
			(ch3["world"]["areas_visited"] as Array).assign(ch3.get("unlocked_areas", ["hub"]))
		ch3["spawn"] = ch3.get("spawn", "default")
		data["schema_version"] = 3
	return data


static func _migrate_item_v2(item: Dictionary) -> void:
	if int(item.get("rarity", 0)) == 3:
		item["rarity"] = 4


func load_game(slot: int = 0) -> bool:
	var data := read_save(slot)
	if data.is_empty():
		return false
	GameState.save_slot = slot
	last_notes.append_array(GameState.load_dict(data["character"]))
	last_notes.append_array(QuestManager.load_dict(data.get("quests", {})))
	for n in last_notes:
		Log.warn("save", "load: %s" % n)
	return true


## The class id of the character in `slot` ("" without a save). The title screen shows it.
func saved_class(slot: int = 0) -> String:
	var d := read_save(slot)
	if d.is_empty():
		return ""
	return str((d["character"] as Dictionary).get("class_id", ""))


func summary(slot: int = 0) -> String:
	var d := read_save(slot)
	if d.is_empty():
		return ""
	var c: Dictionary = d["character"]
	var cd := DB.class_def(c.get("class_id", ""))
	return "%s – Level %d %s" % [c.get("name", "?"), int(c.get("level", 1)), cd.display_name if cd else "?"]
