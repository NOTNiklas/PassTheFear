extends Node
## Autoload `Settings`: player options, stored in user://settings.cfg and applied at boot and on
## every change. Values: UI scale, FX quality (Vfx tiers), bus volumes (linear 0..1), screen shake,
## controller vibration (VS-04); QA-04/05 gameplay options (tutorial hints, damage numbers, loot filter, item
## labels, auto-pickup) and key rebinding for keyboard/mouse (section [keys], see `bind`).
## Env overrides for test runs: FX_QUALITY (wins over the stored tier), UI_SCALE.

signal changed(key: String, value: Variant)

const PATH := "user://settings.cfg"
const SECTION := "settings"
const DEFAULTS := {
	"ui_scale": 1.0,
	"fx_quality": 2,
	"vol_master": 1.0,
	"vol_music": 0.7,
	"vol_sfx": 1.0,
	"vol_ambience": 0.8,
	"screen_shake": 1.0,
	"vibration": 1.0,
	# QA-04 / QA-05 gameplay options (bools are toggles in the settings panel)
	"tutorial_hints": true,
	"damage_numbers": true,
	"loot_filter": 0,
	"always_show_labels": false,
	"auto_pickup": true,
}
## Keys shown on the settings panel's Gameplay tab (the rest are on the General tab).
const GAMEPLAY_KEYS := ["tutorial_hints", "damage_numbers", "loot_filter", "always_show_labels", "auto_pickup"]
## QA-05 loot filter tiers: which ground items lose their label and beam.
const LOOT_FILTER_NAMES := ["Show all items", "Hide normal items", "Hide normal and magic items"]
## [min, max, step] for the numeric options (the settings panel builds its sliders from this).
const RANGES := {
	"ui_scale": [0.8, 1.25, 0.05],
	"fx_quality": [0, 2, 1],
	"vol_master": [0.0, 1.0, 0.05],
	"vol_music": [0.0, 1.0, 0.05],
	"vol_sfx": [0.0, 1.0, 0.05],
	"vol_ambience": [0.0, 1.0, 0.05],
	"screen_shake": [0.0, 1.0, 0.25],
	"vibration": [0.0, 1.0, 0.25],
	"loot_filter": [0, 2, 1],
}
const LABELS := {
	"ui_scale": "Interface scale",
	"fx_quality": "Effects quality",
	"vol_master": "Master volume",
	"vol_music": "Music volume",
	"vol_sfx": "Effects volume",
	"vol_ambience": "Ambience volume",
	"screen_shake": "Screen shake",
	"vibration": "Controller vibration",
	"tutorial_hints": "Tutorial and hints",
	"damage_numbers": "Damage numbers",
	"loot_filter": "Loot filter",
	"always_show_labels": "Always show item labels",
	"auto_pickup": "Auto-pickup shards and materials",
}
## QA-05: keyboard/mouse actions the player may rebind (gamepad bindings stay fixed), in panel order.
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "attack", "skill_1", "skill_2",
	"skill_3", "skill_4", "dodge", "interact", "potion_life", "potion_mana", "show_loot", "area_map", "inventory",
	"character", "passives", "skills_menu", "quest_log"]
const ACTION_NAMES := {
	"move_forward": "Move up", "move_back": "Move down", "move_left": "Move left", "move_right": "Move right",
	"attack": "Primary skill", "skill_1": "Skill 2", "skill_2": "Skill 3", "skill_3": "Skill 4", "skill_4": "Skill 5",
	"dodge": "Dodge roll", "interact": "Interact / pick up", "potion_life": "Life flask", "potion_mana": "Mana flask",
	"show_loot": "Show item labels (hold)", "area_map": "Area map", "inventory": "Inventory", "character": "Character",
	"passives": "Passive tree", "skills_menu": "Skills", "quest_log": "Quest log",
}
const KEYS_SECTION := "keys"
const BUSES := {"vol_master": "Master", "vol_music": "Music", "vol_sfx": "SFX", "vol_ambience": "Ambience"}

var values: Dictionary = DEFAULTS.duplicate()
## The title screen has its own fixed full-size layout: it suspends the interface scale while open.
var ui_scale_suspended := false
## File used by load/save; tests point this elsewhere so they never touch the player's file.
var path: String = PATH
## QA-05: the project's default keyboard/mouse binding per rebindable action (captured at boot), and the
## player's overrides (action -> InputEvent), applied to the InputMap.
var default_binds: Dictionary = {}
var _default_events: Dictionary = {}  # action -> every event, for a full reset
var binds: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capture_default_binds()
	load_from(path)
	if OS.get_environment("UI_SCALE") != "":
		values["ui_scale"] = _clamp("ui_scale", float(OS.get_environment("UI_SCALE")))
	apply_all()


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


## Changes one option: clamped to its range, applied at once, saved, `changed` emitted.
func set_value(key: String, v: Variant, persist: bool = true) -> void:
	if not DEFAULTS.has(key):
		push_warning("Settings: unknown key " + key)
		return
	values[key] = _clamp(key, v)
	_apply(key)
	if persist:
		save_to(path)
	changed.emit(key, values[key])


func reset_defaults(persist: bool = true) -> void:
	values = DEFAULTS.duplicate()
	apply_all()
	if persist:
		save_to(path)
	for k in values:
		changed.emit(k, values[k])


func load_from(file: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(file) != OK:
		return false
	for k in DEFAULTS:
		if cfg.has_section_key(SECTION, k):
			values[k] = _clamp(k, cfg.get_value(SECTION, k))
	for a in REBINDABLE:
		if cfg.has_section_key(KEYS_SECTION, a):
			var e := decode_event(str(cfg.get_value(KEYS_SECTION, a)))
			if e != null:
				_apply_bind(a, e)
	return true


func save_to(file: String) -> bool:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value(SECTION, k, values[k])
	for a in binds:
		cfg.set_value(KEYS_SECTION, a, encode_event(binds[a]))
	return cfg.save(file) == OK


func apply_all() -> void:
	for k in DEFAULTS:
		_apply(k)


func suspend_ui_scale(on: bool) -> void:
	ui_scale_suspended = on
	_apply("ui_scale")


func flag(key: String) -> bool:
	return bool(get_value(key))


# ------------------------------------------------------------------ key rebinding (QA-05)
func _capture_default_binds() -> void:
	for a in REBINDABLE:
		if not InputMap.has_action(a):
			continue
		_default_events[a] = InputMap.action_get_events(a).duplicate()
		for e in InputMap.action_get_events(a):
			if e is InputEventKey or e is InputEventMouseButton:
				default_binds[a] = e
				break


## The keyboard/mouse event bound to `action` now (null if none).
func bound_event(action: String) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for e in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventMouseButton:
			return e
	return null


## The other rebindable action that already uses `e` on any of its keys ("" if none).
func action_using(e: InputEvent, except: String = "") -> String:
	var code := encode_event(e)
	for a in REBINDABLE:
		if a == except or not InputMap.has_action(a):
			continue
		for x in InputMap.action_get_events(a):
			if encode_event(x) == code:
				return a
	return ""


## Binds `e` (a key or mouse button) to `action` as its primary keyboard/mouse input (the one the prompts
## show); a secondary key (arrow keys) and the gamepad stay. If another action used the same input as its
## primary, it takes `action`'s old primary (a swap, so nothing is left unbound); a secondary use is removed.
## Returns the action that changed with it ("" if none).
func bind(action: String, e: InputEvent, persist: bool = true) -> String:
	if not REBINDABLE.has(action) or not InputMap.has_action(action) or encode_event(e) == "":
		return ""
	var old := bound_event(action)
	var other := action_using(e, action)
	if other != "":
		var other_primary := bound_event(other)
		if other_primary != null and encode_event(other_primary) == encode_event(e) and old != null:
			_apply_bind(other, old)
		else:
			for x in InputMap.action_get_events(other):
				if encode_event(x) == encode_event(e):
					InputMap.action_erase_event(other, x)
	_apply_bind(action, e)
	if persist:
		save_to(path)
	changed.emit("keys", action)
	return other


func reset_binds(persist: bool = true) -> void:
	for a in _default_events:
		InputMap.action_erase_events(a)
		for e in _default_events[a]:
			InputMap.action_add_event(a, e)
	binds.clear()
	if persist:
		save_to(path)
	changed.emit("keys", "")


## Replaces the action's first keyboard/mouse event with `e`, keeping the order of the others.
func _apply_bind(action: String, e: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	var events: Array = InputMap.action_get_events(action)
	var replaced := false
	for i in events.size():
		if events[i] is InputEventKey or events[i] is InputEventMouseButton:
			events[i] = e
			replaced = true
			break
	if not replaced:
		events.push_front(e)
	InputMap.action_erase_events(action)
	for x in events:
		InputMap.action_add_event(action, x)
	var d: InputEvent = default_binds.get(action)
	if d != null and encode_event(d) == encode_event(e):
		binds.erase(action)
	else:
		binds[action] = e


## "key:<physical keycode>" / "mouse:<button index>" ("" for anything else).
static func encode_event(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		return "key:%d" % (k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)
	if e is InputEventMouseButton:
		return "mouse:%d" % (e as InputEventMouseButton).button_index
	return ""


static func decode_event(s: String) -> InputEvent:
	var parts := s.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "key":
		var k := InputEventKey.new()
		k.physical_keycode = int(parts[1]) as Key
		return k
	if parts[0] == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(parts[1]) as MouseButton
		return m
	return null


func shake_scale() -> float:
	return float(get_value("screen_shake"))


func _clamp(key: String, v: Variant) -> Variant:
	if DEFAULTS.get(key) is bool:
		return bool(v)
	var r: Array = RANGES.get(key, [])
	if r.is_empty():
		return v
	if DEFAULTS[key] is int:
		return clampi(int(v), int(r[0]), int(r[1]))
	return snappedf(clampf(float(v), float(r[0]), float(r[1])), 0.001)


func _apply(key: String) -> void:
	match key:
		"ui_scale":
			var tree := get_tree()
			if tree != null:
				tree.root.content_scale_factor = 1.0 if ui_scale_suspended else float(values[key])
		"fx_quality":
			if OS.get_environment("FX_QUALITY") == "":
				Vfx.set_quality(int(values[key]))
		"vol_master", "vol_music", "vol_sfx", "vol_ambience":
			var idx := AudioServer.get_bus_index(BUSES[key])
			if idx >= 0:
				var lin := float(values[key])
				AudioServer.set_bus_mute(idx, lin <= 0.001)
				AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(lin, 0.001)))
