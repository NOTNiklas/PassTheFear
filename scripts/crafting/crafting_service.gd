class_name CraftingService
extends RefCounted
## Crafting rules (Day 14). Static and atomic like Trade: `check` explains why a recipe cannot be
## used; `craft` either changes the item and consumes the materials, or changes nothing.
## Salvage turns unwanted items into materials (resource loop). documentation/gameplay/CRAFTING.md

const MAX_ITEM_LEVEL := 60
## Materials returned by salvaging an item, by rarity (Common … Mythic).
const SALVAGE := [
	{"ash_shard": 1},
	{"ash_shard": 2},
	{"ash_shard": 2, "rune_dust": 1},
	{"rune_dust": 2, "soul_essence": 1},
	{"soul_essence": 1, "lost_memory": 1},
	{"lost_memory": 2, "primal_fragment": 1},
]

static var last_result: String = ""


## Recipes of one workshop the player knows, sorted for display (`include_locked` adds the rest).
static func recipes(workshop: String = "smithy", include_locked := false) -> Array:
	var out: Array = []
	for id in DB.recipes:
		var r: CraftingRecipeData = DB.recipes[id]
		if r.workshop == workshop and (include_locked or is_known(r)):
			out.append(r)
	out.sort_custom(func(a, b): return a.sort_order < b.sort_order)
	return out


## FP-09h: the world flag that marks a locked recipe as learned.
static func unlock_flag(recipe_id: String) -> String:
	return "recipe_" + recipe_id


static func is_known(r: CraftingRecipeData) -> bool:
	return r != null and (not r.locked or GameState.has_flag(unlock_flag(r.recipe_id)))


## Teaches a locked recipe. Returns true when it was newly learned.
static func unlock(recipe_id: String) -> bool:
	var r := DB.recipe(recipe_id)
	if r == null or is_known(r):
		return false
	GameState.set_flag(unlock_flag(recipe_id))
	return true


## Empty string when the recipe can be applied, otherwise the reason (shown in the smithy menu).
static func check(r: CraftingRecipeData, it: ItemInstance, inv: Inventory) -> String:
	if r == null:
		return "Unknown recipe"
	if not is_known(r):
		return "Recipe not learned yet"
	if it == null or not it.is_equippable():
		return "Select an equippable item"
	if it.is_legendary():
		return "Legendary and Mythic items cannot be changed"
	if it.rarity < r.min_rarity or it.rarity > r.max_rarity:
		return "Needs a %s item" % _rarity_span(r)
	if not r.valid_tags.is_empty():
		var ok := false
		for t in r.valid_tags:
			ok = ok or it.base().tags.has(t)
		if not ok:
			return "Not usable on %s" % it.base().item_class.replace("_", " ")
	if it.item_level < r.min_item_level:
		return "Needs item level %d" % r.min_item_level
	match r.operation:
		"add_affix":
			if it.affixes.size() >= LootGenerator.max_total_affixes(it):
				return "No room for another property"
		"remove_affix", "reroll_values", "reroll_one_affix":
			if it.affixes.is_empty():
				return "The item has no properties"
		"upgrade_rarity":
			if it.rarity >= ItemInstance.Rarity.EPIC:
				return "Already at the highest craftable rarity"
		"improve":
			if it.item_level >= MAX_ITEM_LEVEL:
				return "Already at the maximum item level"
	var missing: PackedStringArray = []
	for mid in r.inputs:
		var have := inv.count_of(mid)
		var need := int(r.inputs[mid])
		if have < need:
			missing.append("%d %s" % [need - have, DB.item(mid).display_name])
	if not missing.is_empty():
		return "Missing " + ", ".join(missing)
	return ""


static func _rarity_span(r: CraftingRecipeData) -> String:
	var a: String = ItemInstance.RARITY_NAMES[r.min_rarity]
	var b: String = ItemInstance.RARITY_NAMES[r.max_rarity]
	return a if a == b else "%s to %s" % [a, b]


## Applies the recipe. Returns true on success; on failure the item and inventory are unchanged
## and `last_result` holds the reason.
static func craft(r: CraftingRecipeData, it: ItemInstance, inv: Inventory, rng: RandomNumberGenerator) -> bool:
	var why := check(r, it, inv)
	if why != "":
		last_result = why
		return false
	var before := it.to_dict()
	var snap := inv.snapshot()
	if not _operate(r, it, rng):
		_restore_item(it, before)
		last_result = "Nothing could be changed"
		return false
	for mid in r.inputs:
		if not inv.consume(mid, int(r.inputs[mid])):
			inv.restore(snap)
			_restore_item(it, before)
			last_result = "Materials could not be consumed"
			return false
	last_result = "%s: %s" % [r.display_name, it.display_name()]
	CombatEvents.emit_event("resource_consumed", {"source": null, "resource": r.recipe_id, "amount": 1.0})
	EventBus.inventory_changed.emit()
	return true


static func _operate(r: CraftingRecipeData, it: ItemInstance, rng: RandomNumberGenerator) -> bool:
	match r.operation:
		"add_affix":
			return LootGenerator.add_random_affix(it, rng)
		"remove_affix":
			# the rarity stays: an emptied magic item can be tempered again
			it.affixes.remove_at(rng.randi_range(0, it.affixes.size() - 1))
			return true
		"reroll_values":
			LootGenerator.reroll_values(it, rng)
			return true
		"reroll_affixes":
			LootGenerator.reroll_affixes(it, rng)
			return not it.affixes.is_empty()
		"reroll_one_affix":
			var i := rng.randi_range(0, it.affixes.size() - 1)
			var kind: String = DB.affixes[it.affixes[i]["id"]].kind if DB.affixes.has(it.affixes[i]["id"]) else ""
			var old_id: String = it.affixes[i]["id"]
			it.affixes.remove_at(i)
			# prefer the same kind so the prefix/suffix balance stays; never the same affix again
			for attempt in 4:
				var n := it.affixes.size()
				if LootGenerator.add_random_affix(it, rng, kind if attempt < 2 else ""):
					if it.affixes[-1]["id"] != old_id:
						return true
					it.affixes.remove_at(n)
			return false
		"upgrade_rarity":
			return _upgrade(it, rng)
		"improve":
			it.item_level = mini(MAX_ITEM_LEVEL, it.item_level + r.level_step)
			LootGenerator.reroll_values(it, rng)
			return true
	return false


## Common → Magic → Rare → Epic, adding properties up to the new rarity's minimum.
static func _upgrade(it: ItemInstance, rng: RandomNumberGenerator) -> bool:
	it.rarity += 1
	if it.rarity >= ItemInstance.Rarity.RARE and it.rare_name == "":
		it.rare_name = LootGenerator.rare_name(rng)
	var rule: Dictionary = LootGenerator.AFFIX_RULES.get(it.rarity, {})
	var want := maxi(int(rule.get("min", 1)), it.affixes.size() + 1)
	var guard := 0
	while it.affixes.size() < want and guard < 8:
		guard += 1
		if not LootGenerator.add_random_affix(it, rng):
			break
	return it.affixes.size() > 0


static func _restore_item(it: ItemInstance, d: Dictionary) -> void:
	var back := ItemInstance.from_dict(d)
	it.item_level = back.item_level
	it.rarity = back.rarity
	it.affixes = back.affixes
	it.rare_name = back.rare_name


## Materials an item salvages into (empty for non-equipment).
static func salvage_value(it: ItemInstance) -> Dictionary:
	if it == null or not it.is_equippable():
		return {}
	return SALVAGE[clampi(it.rarity, 0, SALVAGE.size() - 1)]


## Destroys an inventory item and adds its materials. Atomic.
static func salvage(inv: Inventory, it: ItemInstance) -> bool:
	var value := salvage_value(it)
	if value.is_empty() or inv.find_entry(it).is_empty():
		last_result = "Only items in the inventory can be salvaged"
		return false
	var snap := inv.snapshot()
	inv.remove(it)
	for mid in value:
		var m := ItemInstance.create(mid, 1)
		m.quantity = int(value[mid])
		if not inv.add(m):
			inv.restore(snap)
			last_result = "No room for the materials"
			return false
	last_result = "Salvaged %s" % it.display_name()
	EventBus.inventory_changed.emit()
	return true
