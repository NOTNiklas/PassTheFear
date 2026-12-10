extends RefCounted

var runner


func test_seeded_rolls_are_reproducible() -> void:
	var a := RandomNumberGenerator.new()
	a.seed = 99
	var b := RandomNumberGenerator.new()
	b.seed = 99
	for i in 30:
		var x := LootGenerator.roll_drop(5, a)
		var y := LootGenerator.roll_drop(5, b)
		runner.check(x.base_id == y.base_id and x.rarity == y.rarity and str(x.affixes) == str(y.affixes),
			"same seed same item")


func test_affix_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 200:
		var it := LootGenerator.roll_item("chain_vest", 20, ItemInstance.Rarity.RARE, rng)
		runner.check(it.affixes.size() >= 1 and it.affixes.size() <= 6, "rare affix count")
		runner.check(LootGenerator.count_kind(it, "prefix") <= 3 and LootGenerator.count_kind(it, "suffix") <= 3,
			"max 3 prefixes / 3 suffixes")
		var groups := {}
		for a in it.affixes:
			var def: AffixDefinition = DB.affixes[a["id"]]
			runner.check(not groups.has(def.group), "no duplicate group")
			groups[def.group] = true
			var ok := false
			for t in def.allowed_tags:
				if it.base().tags.has(t):
					ok = true
			runner.check(ok, "affix %s allowed on chain vest" % def.affix_id)
	var m := LootGenerator.roll_item("iron_ring", 1, ItemInstance.Rarity.MAGIC, rng)
	runner.check(m.affixes.size() >= 1 and m.affixes.size() <= 2, "magic 1-2 affixes")


func test_item_level_gates_tiers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 100:
		var it := LootGenerator.roll_item("leather_belt", 1, ItemInstance.Rarity.RARE, rng)
		for a in it.affixes:
			if a["stat"] == "life":
				runner.check(float(a["v"]) <= 15.0, "ilvl 1 belt cannot roll tier-2 life")


func test_currency() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var it := ItemInstance.create("iron_cap", 10)
	runner.check(LootGenerator.apply_currency("shard_ascension", it, rng) and it.rarity == 1, "normal->magic")
	runner.check(LootGenerator.apply_currency("shard_ascension", it, rng) and it.rarity == 2, "magic->rare")
	var n := it.affixes.size()
	runner.check(LootGenerator.apply_currency("shard_renewal", it, rng) and it.affixes.size() >= 3, "renewal rerolls")
	runner.check(not LootGenerator.apply_currency("shard_ascension", ItemInstance.create("life_flask"), rng),
		"cannot craft on flasks")
	runner.check(n >= 2, "had affixes")
