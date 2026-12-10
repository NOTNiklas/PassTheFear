class_name LootGenerator
extends RefCounted
## Seeded loot rolls: drop chance -> base -> item level -> rarity -> affixes -> tiers/values.

const RARE_A := ["Grim", "Dusk", "Ash", "Blood", "Hollow", "Storm", "Bone", "Woe", "Mire", "Ember", "Gloom",
	"Rune", "Dread", "Thorn", "Wraith", "Iron"]
const RARE_B := ["Bite", "Shroud", "Grasp", "Ward", "Fang", "Veil", "Song", "Mark", "Coil", "Spire", "Brand",
	"Knell", "Hide", "Whisper", "Edge", "Crest"]

static var debug_last: Dictionary = {}


static func roll_rarity(rng: RandomNumberGenerator, rarity_bonus: float = 0.0) -> int:
	var m := 1.0 + rarity_bonus / 100.0
	var weights := [600.0, 300.0 * m, 90.0 * m, 8.0 * m]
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
	if r < 0.24:
		return "life_flask" if rng.randf() < 0.6 else "mana_flask"
	if r < 0.28:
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
	if rarity == ItemInstance.Rarity.UNIQUE:
		var uniq := unique_for_level(area_level, rng)
		if uniq != "":
			return ItemInstance.create(uniq, ilvl, ItemInstance.Rarity.UNIQUE)
		rarity = ItemInstance.Rarity.RARE
	return roll_item(base_id, ilvl, rarity, rng)


static func unique_for_level(area_level: int, rng: RandomNumberGenerator) -> String:
	var pool := []
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		if b.tags.has("unique") and b.drop_level <= area_level + 2:
			pool.append(id)
	return "" if pool.is_empty() else pool[rng.randi() % pool.size()]


static func roll_item(base_id: String, ilvl: int, rarity: int, rng: RandomNumberGenerator) -> ItemInstance:
	var it := ItemInstance.create(base_id, ilvl, rarity)
	match rarity:
		ItemInstance.Rarity.MAGIC:
			var n := rng.randi_range(1, 2)
			for i in n:
				add_random_affix(it, rng, "prefix" if i == 0 and rng.randf() < 0.5 else "")
		ItemInstance.Rarity.RARE:
			var n2 := rng.randi_range(3, 5)
			for i in n2:
				add_random_affix(it, rng)
			it.rare_name = RARE_A[rng.randi() % RARE_A.size()] + " " + RARE_B[rng.randi() % RARE_B.size()]
	debug_last = {"base": base_id, "ilvl": ilvl, "rarity": rarity, "affixes": it.affixes.duplicate(true)}
	return it


static func max_affixes(it: ItemInstance, kind: String) -> int:
	match it.rarity:
		ItemInstance.Rarity.MAGIC:
			return 1
		ItemInstance.Rarity.RARE:
			return 3
	return 0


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
	var candidates := []
	var total := 0.0
	for id in DB.affixes:
		var def: AffixDefinition = DB.affixes[id]
		if used_groups.has(def.group):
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
	var tw := 0.0
	for row in tiers:
		tw += float(row[3])
	var r := rng.randf() * tw
	var tier: Array = tiers[0]
	for row in tiers:
		r -= float(row[3])
		if r <= 0.0:
			tier = row
			break
	var lo := float(tier[1])
	var hi := float(tier[2])
	var v
	if def.stat.begins_with("added_"):
		var a := roundf(rng.randf_range(lo, (lo + hi) * 0.5))
		var b := roundf(rng.randf_range(max(a + 1.0, (lo + hi) * 0.5), hi * 1.6))
		v = [a, b]
	else:
		v = roundf(rng.randf_range(lo, hi))
	it.affixes.append({"id": def.affix_id, "stat": def.stat, "v": v})


# ------------------------------------------------------------------ currency crafting
static func apply_currency(currency_id: String, target: ItemInstance, rng: RandomNumberGenerator) -> bool:
	if target == null or not target.is_equippable() or target.rarity == ItemInstance.Rarity.UNIQUE:
		return false
	match currency_id:
		"shard_ascension":
			if target.rarity == ItemInstance.Rarity.NORMAL:
				target.rarity = ItemInstance.Rarity.MAGIC
				add_random_affix(target, rng)
				return true
			if target.rarity == ItemInstance.Rarity.MAGIC:
				target.rarity = ItemInstance.Rarity.RARE
				target.rare_name = RARE_A[rng.randi() % RARE_A.size()] + " " + RARE_B[rng.randi() % RARE_B.size()]
				add_random_affix(target, rng)
				return true
		"shard_renewal":
			if target.rarity in [ItemInstance.Rarity.MAGIC, ItemInstance.Rarity.RARE]:
				target.affixes.clear()
				var n := rng.randi_range(1, 2) if target.rarity == ItemInstance.Rarity.MAGIC else rng.randi_range(3, 5)
				for i in n:
					add_random_affix(target, rng)
				return true
		"shard_fortune":
			if target.rarity in [ItemInstance.Rarity.MAGIC, ItemInstance.Rarity.RARE]:
				return add_random_affix(target, rng)
	return false
