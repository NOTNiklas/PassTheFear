extends RefCounted
## Day 14: crafting operations, validation reasons, atomicity, salvage, material drops, save round
## trip and the smithy panel.

var runner


func _setup() -> Inventory:
	GameState.new_character("warden", "Smith")
	return GameState.inventory


func _give(inv: Inventory, mid: String, n: int) -> void:
	var m := ItemInstance.create(mid, 1)
	m.quantity = n
	runner.check(inv.add(m), "add %d %s" % [n, mid])


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func _item(inv: Inventory, rarity: int, ilvl: int = 20) -> ItemInstance:
	var it := LootGenerator.roll_item("bone_amulet", ilvl, rarity, _rng(ilvl * 7 + rarity))
	inv.add(it)
	return it


func test_upgrade_path_and_costs() -> void:
	var inv := _setup()
	var rng := _rng(1)
	var it := _item(inv, ItemInstance.Rarity.NORMAL)
	_give(inv, "ash_shard", 6)
	_give(inv, "rune_dust", 2)
	_give(inv, "soul_essence", 2)
	_give(inv, "elemental_core", 1)
	runner.check(CraftingService.craft(DB.recipe("smith_awaken"), it, inv, rng), "awaken")
	runner.check(it.rarity == ItemInstance.Rarity.MAGIC and it.affixes.size() >= 1, "now magic with a property")
	runner.check(inv.count_of("ash_shard") == 4, "2 ash shards consumed")
	runner.check(CraftingService.craft(DB.recipe("smith_ennoble"), it, inv, rng), "ennoble")
	runner.check(it.rarity == ItemInstance.Rarity.RARE and it.affixes.size() >= 3 and it.rare_name != "", "now rare")
	runner.check(inv.count_of("ash_shard") == 0 and inv.count_of("rune_dust") == 0, "ennoble costs paid")
	runner.check(CraftingService.craft(DB.recipe("smith_exalt"), it, inv, rng), "exalt")
	runner.check(it.rarity == ItemInstance.Rarity.EPIC and it.affixes.size() >= 5, "now epic (%d)" % it.affixes.size())
	runner.check(CraftingService.check(DB.recipe("smith_awaken"), it, inv) != "", "awaken refuses a non-common item")


func test_affix_operations() -> void:
	var inv := _setup()
	var rng := _rng(2)
	var it := _item(inv, ItemInstance.Rarity.RARE)
	while it.affixes.size() > 3:
		it.affixes.pop_back()
	_give(inv, "ash_shard", 10)
	_give(inv, "rune_dust", 10)
	_give(inv, "lost_memory", 2)
	var n := it.affixes.size()
	runner.check(CraftingService.craft(DB.recipe("smith_temper"), it, inv, rng) and it.affixes.size() == n + 1, "temper adds")
	runner.check(CraftingService.craft(DB.recipe("smith_grind"), it, inv, rng) and it.affixes.size() == n, "grind removes")
	var ids_before: Array = it.affixes.map(func(a): return a["id"])
	runner.check(CraftingService.craft(DB.recipe("smith_hone"), it, inv, rng), "hone")
	runner.check(it.affixes.map(func(a): return a["id"]) == ids_before, "hone keeps the properties")
	runner.check(CraftingService.craft(DB.recipe("smith_recall"), it, inv, rng), "recall")
	var ids_after: Array = it.affixes.map(func(a): return a["id"])
	var kept := 0
	for id in ids_after:
		if ids_before.has(id):
			kept += 1
	runner.check(ids_after.size() == ids_before.size() and kept == ids_before.size() - 1, "recall replaces exactly one")
	runner.check(CraftingService.craft(DB.recipe("smith_reforge"), it, inv, rng), "reforge")
	runner.check(it.affixes.size() >= 3 and it.affixes.size() <= 5, "reforge stays within rare rules")


func test_improve_raises_item_level() -> void:
	var inv := _setup()
	var it := _item(inv, ItemInstance.Rarity.MAGIC, 10)
	_give(inv, "primal_fragment", 2)
	_give(inv, "ash_shard", 4)
	runner.check(CraftingService.craft(DB.recipe("smith_improve"), it, inv, _rng(3)), "improve")
	runner.check(it.item_level == 13, "+3 item levels (%d)" % it.item_level)
	it.item_level = CraftingService.MAX_ITEM_LEVEL
	runner.check(CraftingService.check(DB.recipe("smith_improve"), it, inv).contains("maximum"), "capped")


func test_validation_and_atomicity() -> void:
	var inv := _setup()
	var rng := _rng(4)
	var it := _item(inv, ItemInstance.Rarity.RARE)
	var before := str(it.to_dict())
	var why := CraftingService.check(DB.recipe("smith_temper"), it, inv)
	runner.check(why.begins_with("Missing"), "missing materials reported (%s)" % why)
	runner.check(not CraftingService.craft(DB.recipe("smith_temper"), it, inv, rng), "craft refused")
	runner.check(str(it.to_dict()) == before, "item unchanged on failure")
	var legend := ItemInstance.create("unique_hollow_crown", 10)
	inv.add(legend)
	_give(inv, "ash_shard", 20)
	runner.check(CraftingService.check(DB.recipe("smith_temper"), legend, inv).contains("Legendary"), "legendaries protected")
	runner.check(CraftingService.check(DB.recipe("smith_exalt"), _item(inv, ItemInstance.Rarity.RARE, 5), inv).contains("item level"),
		"exalt needs item level 10")
	var full := _item(inv, ItemInstance.Rarity.MAGIC)
	while full.affixes.size() < 2:
		LootGenerator.add_random_affix(full, rng)
	var ash := inv.count_of("ash_shard")
	runner.check(not CraftingService.craft(DB.recipe("smith_temper"), full, inv, rng), "full magic item cannot be tempered")
	runner.check(inv.count_of("ash_shard") == ash, "no materials lost on refusal")
	runner.check(CraftingService.check(DB.recipe("smith_temper"), null, inv) != "", "needs an item")


func test_salvage() -> void:
	var inv := _setup()
	var epic := _item(inv, ItemInstance.Rarity.EPIC)
	runner.check(CraftingService.salvage(inv, epic), "salvage an epic")
	runner.check(inv.find_entry(epic).is_empty(), "item destroyed")
	runner.check(inv.count_of("rune_dust") == 2 and inv.count_of("soul_essence") == 1, "epic → 2 rune dust + 1 soul essence")
	runner.check(not CraftingService.salvage(inv, ItemInstance.create("ash_shard")), "materials cannot be salvaged")
	var eq := _item(inv, ItemInstance.Rarity.MAGIC)
	inv.equip(eq)
	runner.check(not CraftingService.salvage(inv, eq), "equipped items are not salvaged")


func test_material_drops_and_save_roundtrip() -> void:
	var rng := _rng(5)
	var seen := {}
	for i in 400:
		seen[LootGenerator.roll_material(1, rng)] = true
	runner.check(seen.has("ash_shard") and seen.has("rune_dust"), "basic materials drop at level 1")
	runner.check(not seen.has("primal_fragment"), "primal fragments need area level 6+")
	for i in 2000:
		seen[LootGenerator.roll_material(20, rng)] = true
	runner.check(seen.size() == 6, "all six materials drop at level 20")
	var inv := _setup()
	var it := _item(inv, ItemInstance.Rarity.MAGIC)
	_give(inv, "ash_shard", 3)
	CraftingService.craft(DB.recipe("smith_temper"), it, inv, rng)
	var copy := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())))
	runner.check(copy.affixes.size() == it.affixes.size() and copy.rarity == it.rarity, "crafted item survives JSON save")


func test_smithy_panel() -> void:
	var inv := _setup()
	var panel := ServicePanel.new()
	runner.add_child(panel)
	panel.open("smithy")
	var it := _item(inv, ItemInstance.Rarity.NORMAL)
	panel.select(it)
	runner.check(not panel.craft("smith_awaken"), "no materials → refused")
	_give(inv, "ash_shard", 2)
	panel.select(it)
	runner.check(panel.craft("smith_awaken") and it.rarity == ItemInstance.Rarity.MAGIC, "craft through the panel")
	runner.check(panel.salvage_selected() and panel.selected == null, "salvage through the panel")
	panel.queue_free()
