class_name LootGenerator
extends RefCounted
## Seeded loot rolls: drop chance -> base -> item level -> rarity -> affixes -> tiers/values.

const RARE_A := ["Grim", "Dusk", "Ash", "Blood", "Hollow", "Storm", "Bone", "Woe", "Mire", "Ember", "Gloom",
	"Rune", "Dread", "Thorn", "Wraith", "Iron"]
const RARE_B := ["Bite", "Shroud", "Grasp", "Ward", "Fang", "Veil", "Song", "Mark", "Coil", "Spire", "Brand",
	"Knell", "Hide", "Whisper", "Edge", "Crest"]

## Drop weights per rarity (Common … Mythic); item rarity bonus multiplies every non-common weight.
const RARITY_WEIGHTS := [600.0, 300.0, 90.0, 18.0, 7.0, 0.6]
## Affix rules per rarity (Master Plan §34): total count range and limit per prefix/suffix kind.
## Mythic gets one extra affix on top of its fixed legendary values.
const AFFIX_RULES := {
	1: {"min": 1, "max": 2, "per_kind": 1},
	2: {"min": 3, "max": 5, "per_kind": 3},
	3: {"min": 5, "max": 6, "per_kind": 3},
	5: {"min": 1, "max": 1, "per_kind": 1},
}

static var debug_last: Dictionary = {}


static func roll_rarity(rng: RandomNumberGenerator, rarity_bonus: float = 0.0) -> int:
	var m := 1.0 + rarity_bonus / 100.0
	var weights: Array = []
	for i in RARITY_WEIGHTS.size():
		weights.append(RARITY_WEIGHTS[i] * (1.0 if i == 0 else m))
	var total := 0.0
	for w in weights:
		total += w
	var r := rng.randf() * total
	for i in weights.size():
		r -= weights[i]
		if r <= 0.0:
			return i
	return 0


## Picks a random droppable base (or null) for an area level.
static func roll_base_id(area_level: int, rng: RandomNumberGenerator) -> String:
	var r := rng.randf()
	if r < 0.14:
		return ["shard_ascension", "shard_ascension", "shard_renewal", "shard_fortune"][rng.randi() % 4]
	if r < 0.22:
		return roll_material(area_level, rng)
	if r < 0.32:
		return "life_flask" if rng.randf() < 0.6 else "mana_flask"
	if r < 0.36:
		var sup := []
		for id in DB.items:
			if id.begins_with("support_"):
				sup.append(id)
		if not sup.is_empty():
			return sup[rng.randi() % sup.size()]
	var pool := []
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		if b.slot != "" and not b.tags.has("unique") and b.drop_level <= area_level + 2:
			pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]


## Crafting materials by drop weight; rarer materials need a higher area level (ItemBase.drop_level).
const MATERIAL_WEIGHTS := {"ash_shard": 40.0, "rune_dust": 30.0, "soul_essence": 12.0, "elemental_core": 10.0,
	"lost_memory": 5.0, "primal_fragment": 3.0}


static func roll_material(area_level: int, rng: RandomNumberGenerator) -> String:
	var ids: Array = MATERIAL_WEIGHTS.keys()
	ids.sort()
	var total := 0.0
	var pool: Array = []
	for id in ids:
		var b := DB.item(id)
		if b != null and b.drop_level <= area_level + 2:
			pool.append(id)
			total += float(MATERIAL_WEIGHTS[id])
	var x := rng.randf() * total
	for id in pool:
		x -= float(MATERIAL_WEIGHTS[id])
		if x <= 0.0:
			return id
	return pool[-1] if not pool.is_empty() else "ash_shard"


static func roll_drop(area_level: int, rng: RandomNumberGenerator, rarity_bonus: float = 0.0) -> ItemInstance:
	var base_id := roll_base_id(area_level, rng)
	if base_id == "":
		return null
	var b := DB.item(base_id)
	var ilvl := clampi(area_level + rng.randi_range(-1, 1), 1, 100)
	if b.slot == "":
		var it := ItemInstance.create(base_id, ilvl)
		if b.item_class == "currency":
			it.quantity = 1
		return it
	var rarity := roll_rarity(rng, rarity_bonus)
	if rarity >= ItemInstance.Rarity.LEGENDARY:
		var uniq := unique_for_level(area_level, rng)
		if uniq != "":
			return roll_legendary(uniq, ilvl, rarity == ItemInstance.Rarity.MYTHIC, rng)
		rarity = ItemInstance.Rarity.EPIC
	return roll_item(base_id, ilvl, rarity, rng)


## VS-01g: an equipment drop of rare rarity or better (boss guarantees). Null if no equipment base rolls.
static func roll_rare_or_better(area_level: int, rng: RandomNumberGenerator, rarity_bonus: float = 0.0) -> ItemInstance:
	for attempt in 30:
		var base_id := roll_base_id(area_level, rng)
		if base_id == "" or DB.item(base_id).slot == "":
			continue
		var ilvl := clampi(area_level + rng.randi_range(0, 1), 1, 100)
		var rarity := maxi(roll_rarity(rng, rarity_bonus), ItemInstance.Rarity.RARE)
		if rarity >= ItemInstance.Rarity.LEGENDARY:
			var uniq := unique_for_level(area_level, rng)
			if uniq != "":
				return roll_legendary(uniq, ilvl, rarity == ItemInstance.Rarity.MYTHIC, rng)
			rarity = ItemInstance.Rarity.EPIC
		return roll_item(base_id, ilvl, rarity, rng)
	return null


## A Legendary base; as Mythic it gets +25 % base values (ItemInstance.MYTHIC_MULT) and one affix.
static func roll_legendary(base_id: String, ilvl: int, mythic: bool, rng: RandomNumberGenerator) -> ItemInstance:
	var it := ItemInstance.create(base_id, ilvl, ItemInstance.Rarity.MYTHIC if mythic else ItemInstance.Rarity.LEGENDARY)
	if mythic:
		add_random_affix(it, rng)
	debug_last = {"base": base_id, "ilvl": ilvl, "rarity": it.rarity, "affixes": it.affixes.duplicate(true)}
	return it


static func rare_name(rng: RandomNumberGenerator) -> String:
	return RARE_A[rng.randi() % RARE_A.size()] + " " + RARE_B[rng.randi() % RARE_B.size()]


## Rolls a fresh affix set for magic/rare/epic items (used by drops and by renewal currency).
static func reroll_affixes(it: ItemInstance, rng: RandomNumberGenerator) -> void:
	it.affixes.clear()
	var rule: Dictionary = AFFIX_RULES.get(it.rarity, {})
	if rule.is_empty():
		return
	var n := rng.randi_range(int(rule["min"]), int(rule["max"]))
	for i in n:
		var force := ""
		if it.rarity == ItemInstance.Rarity.MAGIC and i == 0 and rng.randf() < 0.5:
			force = "prefix"
		add_random_affix(it, rng, force)


## FP-10h: the uniques `boss_id` drops on a defeat (ItemBase.boss_drop), each rolled at its own chance.
static func boss_uniques(boss_id: String, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		if b.boss_drop == boss_id and b.boss_drop != "" and rng.randf() < b.boss_drop_chance:
			out.append(id)
	out.sort()
	return out


static func unique_for_level(area_level: int, rng: RandomNumberGenerator) -> String:
	var pool := []
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		if b.tags.has("unique") and b.drop_level <= area_level + 2:
			pool.append(id)
	return "" if pool.is_empty() else pool[rng.randi() % pool.size()]


static func roll_item(base_id: String, ilvl: int, rarity: int, rng: RandomNumberGenerator) -> ItemInstance:
	var it := ItemInstance.create(base_id, ilvl, rarity)
	reroll_affixes(it, rng)
	if rarity in [ItemInstance.Rarity.RARE, ItemInstance.Rarity.EPIC]:
		it.rare_name = rare_name(rng)
	debug_last = {"base": base_id, "ilvl": ilvl, "rarity": rarity, "affixes": it.affixes.duplicate(true)}
	return it


static func max_affixes(it: ItemInstance, _kind: String) -> int:
	var rule: Dictionary = AFFIX_RULES.get(it.rarity, {})
	return int(rule.get("per_kind", 0))


## Total affix cap for the item's rarity (Mythic: 1 on top of its fixed values).
static func max_total_affixes(it: ItemInstance) -> int:
	var rule: Dictionary = AFFIX_RULES.get(it.rarity, {})
	return int(rule.get("max", 0))


static func count_kind(it: ItemInstance, kind: String) -> int:
	var n := 0
	for a in it.affixes:
		var d: AffixDefinition = DB.affixes.get(a["id"])
		if d != null and d.kind == kind:
			n += 1
	return n


## Adds one affix respecting tags, item level, weights, groups and prefix/suffix limits.
static func add_random_affix(it: ItemInstance, rng: RandomNumberGenerator, force_kind: String = "") -> bool:
	var b := it.base()
	if b == null:
		return false
	var used_groups := {}
	for a in it.affixes:
		var d: AffixDefinition = DB.affixes.get(a["id"])
		if d != null:
			used_groups[d.group] = true
	if it.affixes.size() >= max_total_affixes(it):
		return false
	var candidates := []
	var total := 0.0
	var ids: Array = DB.affixes.keys()
	ids.sort()  # deterministic candidate order for seeded rolls
	for id in ids:
		var def: AffixDefinition = DB.affixes[id]
		if used_groups.has(def.group) or it.rarity < def.min_rarity:
			continue
		if force_kind != "" and def.kind != force_kind:
			continue
		if count_kind(it, def.kind) >= max_affixes(it, def.kind):
			continue
		var ok := false
		for t in def.allowed_tags:
			if b.tags.has(t):
				ok = true
				break
		if not ok:
			continue
		var tiers := []
		for row in def.tiers:
			if int(row[0]) <= it.item_level:
				tiers.append(row)
		if tiers.is_empty():
			continue
		var w := 0.0
		for row in tiers:
			w += float(row[3])
		candidates.append([def, tiers, w])
		total += w
	if candidates.is_empty():
		if force_kind != "":
			return add_random_affix(it, rng, "")
		return false
	var r := rng.randf() * total
	for c in candidates:
		r -= c[2]
		if r <= 0.0:
			_apply(it, c[0], c[1], rng)
			return true
	_apply(it, candidates[-1][0], candidates[-1][1], rng)
	return true


static func _apply(it: ItemInstance, def: AffixDefinition, tiers: Array, rng: RandomNumberGenerator) -> void:
	it.affixes.append({"id": def.affix_id, "stat": def.stat, "v": _roll_value(it, def, tiers, rng)})


## Tiers of `def` available at the item's level (empty if none).
static func tiers_for(it: ItemInstance, def: AffixDefinition) -> Array:
	var out := []
	for row in def.tiers:
		if int(row[0]) <= it.item_level:
			out.append(row)
	return out


## Rerolls the value (tier + roll) of every affix the item has, keeping the affixes themselves
## (crafting "Hone" / "Improve"). Unknown affix ids keep their value.
static func reroll_values(it: ItemInstance, rng: RandomNumberGenerator) -> void:
	for a in it.affixes:
		var def: AffixDefinition = DB.affixes.get(a["id"])
		if def == null:
			continue
		var tiers := tiers_for(it, def)
		if not tiers.is_empty():
			a["v"] = _roll_value(it, def, tiers, rng)


static func _roll_value(it: ItemInstance, def: AffixDefinition, tiers: Array, rng: RandomNumberGenerator) -> Variant:
	var tw := 0.0
	for row in tiers:
		tw += float(row[3])
	var tier: Array = _pick_tier(tiers, tw, rng)
	if it.rarity == ItemInstance.Rarity.EPIC:
		# Epic: best of two tier rolls (higher tiers are listed later)
		var t2: Array = _pick_tier(tiers, tw, rng)
		if tiers.find(t2) > tiers.find(tier):
			tier = t2
	var lo := float(tier[1])
	var hi := float(tier[2])
	if def.stat.begins_with("added_"):
		var a := roundf(rng.randf_range(lo, (lo + hi) * 0.5))
		var b := roundf(rng.randf_range(max(a + 1.0, (lo + hi) * 0.5), hi * 1.6))
		return [a, b]
	return roundf(rng.randf_range(lo, hi))


static func _pick_tier(tiers: Array, tw: float, rng: RandomNumberGenerator) -> Array:
	var r := rng.randf() * tw
	for row in tiers:
		r -= float(row[3])
		if r <= 0.0:
			return row
	return tiers[-1]


# ------------------------------------------------------------------ currency crafting
static func apply_currency(currency_id: String, target: ItemInstance, rng: RandomNumberGenerator) -> bool:
	if target == null or not target.is_modifiable():
		return false
	match currency_id:
		"shard_ascension":
			if target.rarity == ItemInstance.Rarity.NORMAL:
				target.rarity = ItemInstance.Rarity.MAGIC
				add_random_affix(target, rng)
				return true
			if target.rarity == ItemInstance.Rarity.MAGIC:
				target.rarity = ItemInstance.Rarity.RARE
				target.rare_name = rare_name(rng)
				add_random_affix(target, rng)
				return true
		"shard_renewal":
			if AFFIX_RULES.has(target.rarity):
				reroll_affixes(target, rng)
				return true
		"shard_fortune":
			if AFFIX_RULES.has(target.rarity):
				return add_random_affix(target, rng)
	return false
