class_name Stats
extends RefCounted
## Stat container. Values are contributed by named sources (class, level, passives,
## equipment, buffs) so any source can be replaced or removed without drift.
## final(stat) = sum(flat) * (1 + sum(stat_inc)/100) * product(1 + more/100)

signal changed

const RESISTS := ["res_fire", "res_cold", "res_lightning"]

var _sources: Dictionary = {}
var _more: Dictionary = {}
var _cache: Dictionary = {}


func set_source(source: String, stats: Dictionary) -> void:
	if stats.is_empty():
		_sources.erase(source)
	else:
		_sources[source] = stats.duplicate()
	_cache.clear()
	changed.emit()


func remove_source(source: String) -> void:
	if _sources.erase(source) or _more.erase(source):
		_cache.clear()
		changed.emit()


func has_source(source: String) -> bool:
	return _sources.has(source)


func set_more(source: String, stats: Dictionary) -> void:
	_more[source] = stats.duplicate()
	_cache.clear()
	changed.emit()


func raw(stat: String) -> float:
	var total := 0.0
	for s in _sources.values():
		total += float(s.get(stat, 0.0))
	if stat in RESISTS:
		for s in _sources.values():
			total += float(s.get("res_all", 0.0))
	return total


func more(stat: String) -> float:
	var m := 1.0
	for s in _more.values():
		if s.has(stat):
			m *= 1.0 + float(s[stat]) / 100.0
	return m


func get_stat(stat: String) -> float:
	if _cache.has(stat):
		return _cache[stat]
	var v := raw(stat) * (1.0 + raw(stat + "_inc") / 100.0) * more(stat)
	_cache[stat] = v
	return v


func sources() -> Dictionary:
	return _sources
