class_name ItemInstance
extends RefCounted
## Runtime item: a base id plus rolled properties. Serialisable with to_dict()/from_dict().

## Day 13: six rarities (Master Plan §33). NORMAL is shown as "Common". Legendary items are fixed
## data bases (tag "unique") with legendary effects; Mythic is a rarer Legendary with +25 % base
## values and one extra random affix. Saves before schema 2 stored the old UNIQUE (3) → migrated to 4.
enum Rarity { NORMAL, MAGIC, RARE, EPIC, LEGENDARY, MYTHIC }

const RARITY_COLORS := [Color(0.85, 0.85, 0.85), Color(0.45, 0.6, 1.0), Color(1.0, 0.9, 0.35),
	Color(0.72, 0.42, 1.0), Color(0.95, 0.55, 0.15), Color(1.0, 0.28, 0.32)]
const RARITY_NAMES := ["Common", "Magic", "Rare", "Epic", "Legendary", "Mythic"]
const MYTHIC_MULT := 1.25

static var _counter: int = 0

var uid: String = ""
var base_id: String = ""
var item_level: int = 1
var rarity: int = Rarity.NORMAL
## [{id, stat, v}] where v is a float or [min, max] for added damage
var affixes: Array = []
var rare_name: String = ""
var quantity: int = 1


static func create(base_id_: String, ilvl: int = 1, rarity_: int = Rarity.NORMAL) -> ItemInstance:
	var it := ItemInstance.new()
	it.uid = new_uid()
	it.base_id = base_id_
	it.item_level = ilvl
	it.rarity = rarity_
	var b := it.base()
	if b != null and b.tags.has("unique") and it.rarity < Rarity.LEGENDARY:
		it.rarity = Rarity.LEGENDARY
	return it


func is_legendary() -> bool:
	return rarity >= Rarity.LEGENDARY


## Rarities whose affixes can be changed by currency/crafting.
func is_modifiable() -> bool:
	return is_equippable() and rarity < Rarity.LEGENDARY


func rarity_name() -> String:
	return RARITY_NAMES[clampi(rarity, 0, RARITY_NAMES.size() - 1)]


static func new_uid() -> String:
	_counter += 1
	return "%d_%d_%d" % [Time.get_ticks_usec(), _counter, randi() % 100000]


func base() -> ItemBase:
	return DB.item(base_id)


func is_stackable() -> bool:
	var b := base()
	return b != null and b.stack_size > 1


func is_equippable() -> bool:
	var b := base()
	return b != null and b.slot != ""


func footprint() -> Vector2i:
	var b := base()
	return b.footprint if b != null else Vector2i.ONE


func display_name() -> String:
	var b := base()
	if b == null:
		return "Unknown item"
	match rarity:
		Rarity.MAGIC:
			var pre := ""
			var suf := ""
			for a in affixes:
				var def: AffixDefinition = DB.affixes.get(a["id"])
				if def == null:
					continue
				if def.kind == "prefix" and pre == "":
					pre = _prefix_word(def.stat) + " "
				elif def.kind == "suffix" and suf == "":
					suf = " of " + _suffix_word(def.stat)
			return pre + b.display_name + suf
		Rarity.RARE, Rarity.EPIC:
			return rare_name if rare_name != "" else b.display_name
	return b.display_name


func color() -> Color:
	return RARITY_COLORS[clampi(rarity, 0, RARITY_COLORS.size() - 1)]


## Every stat this item grants when equipped.
func stats() -> Dictionary:
	var out := {}
	var b := base()
	if b == null:
		return out
	var bm := MYTHIC_MULT if rarity == Rarity.MYTHIC else 1.0
	for k in b.base_stats:
		out[k] = out.get(k, 0.0) + float(b.base_stats[k]) * bm
	for a in affixes:
		var v = a["v"]
		var stat: String = a["stat"]
		if v is Array:
			out[stat + "_min"] = out.get(stat + "_min", 0.0) + float(v[0])
			out[stat + "_max"] = out.get(stat + "_max", 0.0) + float(v[1])
		else:
			out[stat] = out.get(stat, 0.0) + float(v)
	return out


func affix_lines() -> Array:
	var lines := []
	for a in affixes:
		var def: AffixDefinition = DB.affixes.get(a["id"])
		var v = a["v"]
		var txt: String = def.text if def != null else a["stat"] + " {v}"
		var vs: String = ("%d to %d" % [int(v[0]), int(v[1])]) if v is Array else str(int(round(float(v))))
		lines.append(txt.replace("{v}", vs))
	return lines


func to_dict() -> Dictionary:
	return {"uid": uid, "base": base_id, "ilvl": item_level, "rarity": rarity, "affixes": affixes,
		"name": rare_name, "qty": quantity}


static func from_dict(d: Dictionary) -> ItemInstance:
	var it := ItemInstance.new()
	it.uid = str(d.get("uid", new_uid()))
	it.base_id = str(d.get("base", ""))
	it.item_level = int(d.get("ilvl", 1))
	it.rarity = int(d.get("rarity", 0))
	it.affixes = d.get("affixes", []).duplicate(true)
	it.rare_name = str(d.get("name", ""))
	it.quantity = int(d.get("qty", 1))
	return it


static func _prefix_word(stat: String) -> String:
	var words := {"life": "Hale", "mana": "Azure", "armor": "Iron", "evasion": "Shadowed", "armor_inc": "Fortified",
		"added_phys": "Jagged", "added_fire": "Smouldering", "added_cold": "Icy", "added_lightning": "Humming",
		"damage_physical": "Cruel", "damage_spell": "Runic", "damage_elemental": "Primal", "damage_minion": "Bonelord's"}
	return words.get(stat, "Fine")


static func _suffix_word(stat: String) -> String:
	var words := {"res_fire": "the Kiln", "res_cold": "the Thaw", "res_lightning": "Grounding", "res_chaos": "Purity",
		"str": "the Brute", "dex": "the Fox", "int": "the Sage", "attack_speed": "Haste", "cast_speed": "Chanting",
		"crit_chance": "Precision", "crit_multi": "Ruin", "move_speed": "the Wind", "life_regen": "Mending",
		"mana_regen": "Focus", "life_leech": "the Leech", "life_on_kill": "the Feast", "mana_on_kill": "Siphoning",
		"block": "the Wall", "area": "Reach", "damage_projectile": "the Archer"}
	return words.get(stat, "Worth")
