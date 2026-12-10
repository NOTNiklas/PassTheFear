class_name AssetRegistry
extends RefCounted
## Registry of generated (Meshy) assets that replace procedural Blender assets (Day 15).
##
## Data lives in res://assets/asset_registry.json (schema in documentation/asset_pipeline/
## ASSET_STANDARDS.md §Registry). Every entry names the gameplay targets it replaces
## ("class:warden", "enemy:skeleton") rather than a file path, because several classes share
## one procedural GLB. The procedural model is always the fallback: an entry is only used when
## it is approved, its GLB exists and generated assets are enabled. Setting the environment
## variable PROCEDURAL_ASSETS=1 (or `enabled = false`) forces procedural assets everywhere,
## which the perf comparison and asset-off smoke runs use.

const PATH := "res://assets/asset_registry.json"
const APPROVED := "approved"

static var enabled: bool = OS.get_environment("PROCEDURAL_ASSETS") != "1"
static var _data: Dictionary = {}
static var _loaded := false


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		_data = {}
		if FileAccess.file_exists(PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if parsed is Dictionary:
				_data = parsed
			else:
				push_error("AssetRegistry: %s is not a JSON object" % PATH)
	return _data


static func entries() -> Array:
	var list: Variant = data().get("assets", [])
	return list if list is Array else []


static func reload() -> void:
	_loaded = false


## The approved entry for a gameplay target ("class:warden"), or {} if none is usable.
static func entry_for(target: String) -> Dictionary:
	if not enabled or target == "":
		return {}
	for e in entries():
		var entry := e as Dictionary
		var targets: Array = entry.get("targets", [])
		if not targets.has(target):
			continue
		if str(entry.get("status", "")) != APPROVED:
			continue
		if not ResourceLoader.exists(str(entry.get("path", ""))):
			continue
		return entry
	return {}


## The model path to load for `target`: the registered asset when usable, else `fallback`.
static func resolve(target: String, fallback: String) -> String:
	var e := entry_for(target)
	return str(e["path"]) if not e.is_empty() else fallback


## Bone attachments (weapons) of the asset registered for `target`.
static func attachments(target: String) -> Array:
	var e := entry_for(target)
	var list: Variant = e.get("attachments", [])
	return list if list is Array else []


## Total credits recorded in the registry (budget accounting, ADR-0003).
static func credits_spent() -> int:
	var total := 0
	for e in entries():
		total += int((e as Dictionary).get("credits_spent", 0))
	return total
