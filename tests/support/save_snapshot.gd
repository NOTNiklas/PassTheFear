class_name SaveSnapshot
extends RefCounted
## Shared by test_save_load (Day 18) and the loop driver (Day 19): what a save must restore, and a
## deep comparison that ignores JSON's int/float difference.


## Everything a save should restore, including derived values the save does not store.
static func take() -> Dictionary:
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
static func diff(a: Variant, b: Variant, path: String = "") -> String:
	if (a is int or a is float) and (b is int or b is float):
		return "" if absf(float(a) - float(b)) < 0.0001 else "%s: %s != %s" % [path, a, b]
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return "%s: keys %s != %s" % [path, a.keys(), b.keys()]
		for k in a:
			if not b.has(k):
				return "%s: missing %s" % [path, k]
			var r := diff(a[k], b[k], "%s/%s" % [path, k])
			if r != "":
				return r
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: length %d != %d" % [path, a.size(), b.size()]
		for i in a.size():
			var r2 := diff(a[i], b[i], "%s[%d]" % [path, i])
			if r2 != "":
				return r2
		return ""
	if typeof(a) != typeof(b) and not (a is String or a is StringName) :
		return "%s: type %s != %s" % [path, typeof(a), typeof(b)]
	return "" if str(a) == str(b) else "%s: %s != %s" % [path, a, b]
