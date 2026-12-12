extends Node
## Autoload `Settings`: player options, stored in user://settings.cfg and applied at boot and on
## every change. Values: UI scale, FX quality (Vfx tiers), bus volumes (linear 0..1), screen shake,
## controller vibration (VS-04).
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
}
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
}
const BUSES := {"vol_master": "Master", "vol_music": "Music", "vol_sfx": "SFX", "vol_ambience": "Ambience"}

var values: Dictionary = DEFAULTS.duplicate()
## The title screen has its own fixed full-size layout: it suspends the interface scale while open.
var ui_scale_suspended := false
## File used by load/save; tests point this elsewhere so they never touch the player's file.
var path: String = PATH


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	return true


func save_to(file: String) -> bool:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value(SECTION, k, values[k])
	return cfg.save(file) == OK


func apply_all() -> void:
	for k in DEFAULTS:
		_apply(k)


func suspend_ui_scale(on: bool) -> void:
	ui_scale_suspended = on
	_apply("ui_scale")


func shake_scale() -> float:
	return float(get_value("screen_shake"))


func _clamp(key: String, v: Variant) -> Variant:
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
