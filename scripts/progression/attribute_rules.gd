class_name AttributeRules
extends RefCounted
## The five attributes and everything they grant – the only place these formulas live
## (documentation/gameplay/ATTRIBUTES_AND_PASSIVES.md).
##   Strength     (str)  +0.5 life per point, +1 % melee damage per 5
##   Dexterity    (dex)  +2 % evasion per 5, +1 % projectile damage per 5
##   Intelligence (int)  +0.5 mana per point, +1 % spell damage per 5
##   Vitality     (vit)  +1 life per point, +0.2 life regen/s per 10
##   Willpower    (will) +0.2 mana regen/s per 10, 1 % shorter statuses on you per 2 (max 50 %)

const ATTRIBUTES := ["str", "dex", "int", "vit", "will"]
const NAMES := {"str": "Strength", "dex": "Dexterity", "int": "Intelligence", "vit": "Vitality",
	"will": "Willpower"}
const MAX_STATUS_REDUCTION := 50.0


## Derived stat bonuses for the given attribute values {attr: value}.
static func derived(a: Dictionary) -> Dictionary:
	var s := float(a.get("str", 0.0))
	var d := float(a.get("dex", 0.0))
	var i := float(a.get("int", 0.0))
	var v := float(a.get("vit", 0.0))
	var w := float(a.get("will", 0.0))
	return {
		"life": floor(s / 2.0) + v,
		"damage_melee": floor(s / 5.0),
		"evasion_inc": floor(d / 5.0) * 2.0,
		"damage_projectile": floor(d / 5.0),
		"mana": floor(i / 2.0),
		"damage_spell": floor(i / 5.0),
		"life_regen": floor(v / 10.0) * 0.2,
		"mana_regen": floor(w / 10.0) * 0.2,
		"status_duration_reduction": minf(floor(w / 2.0), MAX_STATUS_REDUCTION),
	}


## One line per attribute for UI: "Vitality 14: +14 Life, +0.2 Life Regen/s".
static func describe(attr: String, value: float) -> String:
	var dv := derived({attr: value})
	var parts: Array = []
	for k in dv:
		if float(dv[k]) != 0.0:
			var x := float(dv[k])
			parts.append("+%s %s" % [str(int(x)) if x == floor(x) else "%.1f" % x, UIKit.stat_name(k)])
	return "%s %d: %s" % [NAMES.get(attr, attr), int(value), ", ".join(parts) if not parts.is_empty() else "—"]
