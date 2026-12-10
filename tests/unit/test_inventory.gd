extends RefCounted

var runner


func _count(inv: Inventory) -> int:
	return inv.all_items().size()


func test_add_move_remove() -> void:
	var inv := Inventory.new()
	var a := ItemInstance.create("chain_vest")
	runner.check(inv.add(a), "add")
	runner.check(not inv.add(a), "no duplicate add")
	runner.check(inv.move(a, Vector2i(5, 1)), "move")
	runner.check(not inv.move(a, Vector2i(11, 0)), "out of bounds rejected")
	runner.check(inv.item_at(Vector2i(6, 3)) == a, "footprint 2x3 occupies cells")
	runner.check(inv.remove(a) and _count(inv) == 0, "remove")


func test_full_grid_rejects() -> void:
	var inv := Inventory.new()
	var n := 0
	while inv.add(ItemInstance.create("chain_vest")):
		n += 1
	runner.check(n == 6, "6 body armours (2x3) fit a 12x5 grid, got %d" % n)
	runner.check(_count(inv) == n, "no loss")


func test_stacking() -> void:
	var inv := Inventory.new()
	var p := ItemInstance.create("life_flask")
	p.quantity = 7
	inv.add(p)
	var q := ItemInstance.create("life_flask")
	q.quantity = 5
	inv.add(q)
	runner.check(inv.count_of("life_flask") == 12, "12 flasks total")
	runner.check(inv.consume("life_flask", 3) and inv.count_of("life_flask") == 9, "consume")
	runner.check(not inv.consume("life_flask", 50) and inv.count_of("life_flask") == 9, "atomic consume")


func test_equip_swap_and_two_hand() -> void:
	var inv := Inventory.new()
	var sword := ItemInstance.create("knight_sword")
	var shield := ItemInstance.create("round_shield")
	var bow := ItemInstance.create("hunting_bow")
	inv.add(sword)
	inv.add(shield)
	inv.add(bow)
	runner.check(inv.equip(sword) and inv.equip(shield), "equip 1h + shield")
	runner.check(_count(inv) == 3, "3 items total")
	runner.check(inv.equip(bow), "equip 2h bow")
	runner.check(inv.equipment["weapon"] == bow and not inv.equipment.has("offhand"), "2h removes offhand")
	runner.check(_count(inv) == 3 and not inv.find_entry(sword).is_empty() and not inv.find_entry(shield).is_empty(),
		"displaced items back in grid")


func test_equip_fails_atomically_when_full() -> void:
	var inv := Inventory.new()
	var sword := ItemInstance.create("knight_sword")
	var shield := ItemInstance.create("round_shield")
	inv.equip(sword)
	inv.equip(shield)
	while inv.add(ItemInstance.create("chain_vest")):
		pass
	# the grid is full; a 2h weapon would need to place sword + shield
	var bow := ItemInstance.create("hunting_bow")
	var before := _count(inv)
	runner.check(not inv.equip(bow), "equip fails when displaced items do not fit")
	runner.check(_count(inv) == before and inv.equipment["weapon"] == sword, "nothing changed")


func test_level_requirement() -> void:
	var inv := Inventory.new()
	var maul := ItemInstance.create("war_maul")
	inv.add(maul)
	runner.check(not inv.equip(maul), "level 1 cannot equip level 14 maul")
	inv.character_level = 20
	runner.check(inv.equip(maul), "level 20 can")


func test_serialisation_roundtrip() -> void:
	var inv := Inventory.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var r := LootGenerator.roll_item("knight_sword", 10, ItemInstance.Rarity.RARE, rng)
	inv.add(r)
	inv.equip(ItemInstance.create("chain_vest"))
	var d: Dictionary = JSON.parse_string(JSON.stringify(inv.to_dict()))
	var inv2 := Inventory.new()
	inv2.load_dict(d)
	runner.check(_count(inv2) == 2, "2 items after load")
	var r2: ItemInstance = inv2.entries[0]["item"]
	runner.check(r2.uid == r.uid and r2.affixes.size() == r.affixes.size() and r2.display_name() == r.display_name(),
		"rare item identical after roundtrip")


func test_trade_and_stash() -> void:
	var inv := Inventory.new()
	var stash := Inventory.new()
	var rare := LootGenerator.roll_item("knight_sword", 5, ItemInstance.Rarity.RARE, RandomNumberGenerator.new())
	runner.check(inv.add(rare), "rare added")
	runner.check(Trade.sell(inv, rare), "rare sold")
	runner.check(inv.count_of("shard_ascension") == 1 and inv.count_of("shard_renewal") == 1, "paid in shards")
	runner.check(inv.find_entry(rare).is_empty(), "sold item gone")
	runner.check(not Trade.sell(inv, ItemInstance.create("knight_sword", 1)), "item not in inventory cannot be sold")
	runner.check(Trade.buy(inv, "life_flask"), "bought a flask with a renewal shard")
	runner.check(inv.count_of("shard_renewal") == 0 and inv.count_of("life_flask") == 1, "price paid")
	runner.check(not Trade.buy(inv, "mana_flask"), "cannot buy without shards")
	var ring := ItemInstance.create("gold_ring", 1)
	inv.add(ring)
	runner.check(Trade.transfer(inv, stash, ring), "to stash")
	runner.check(stash.find_entry(ring).size() > 0 and inv.find_entry(ring).is_empty(), "ring moved")
	# full target: transfer must fail and leave both sides untouched
	var full := Inventory.new()
	while full.add(ItemInstance.create("gold_ring", 1)):
		pass
	var n_full := full.entries.size()
	runner.check(not Trade.transfer(stash, full, ring), "transfer into a full grid fails")
	runner.check(stash.find_entry(ring).size() > 0 and full.entries.size() == n_full, "atomic on failure")
	# buying with no room for the flask rolls back the consumed shards (stack size restored)
	var tight := Inventory.new()
	var shards := ItemInstance.create("shard_renewal", 1)
	shards.quantity = 3
	tight.add(shards)
	while tight.add(ItemInstance.create("gold_ring", 1)):
		pass
	runner.check(not Trade.buy(tight, "life_flask"), "no room for the flask")
	runner.check(tight.count_of("shard_renewal") == 3, "shards restored after failed buy")
