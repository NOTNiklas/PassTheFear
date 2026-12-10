extends RefCounted
## Day 13: six rarities, affix rules by rarity/type/level, Mythic scaling, artifact slot, item
## comparison, save migration v2, trader values and the status-duration stat.

var runner


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func test_six_rarities_and_drop_weights() -> void:
	runner.check(ItemInstance.RARITY_NAMES.size() == 6 and ItemInstance.RARITY_COLORS.size() == 6, "six rarities")
	runner.check(ItemInstance.RARITY_NAMES[0] == "Common" and ItemInstance.RARITY_NAMES[5] == "Mythic", "names")
	var rng := _rng(13)
	var counts := [0, 0, 0, 0, 0, 0]
	for i in 60000:
		counts[LootGenerator.roll_rarity(rng, 0.0)] += 1
	for r in 6:
		runner.check(counts[r] > 0, "rarity %d drops (%d)" % [r, counts[r]])
	for r in 5:
		runner.check(counts[r] > counts[r + 1], "rarity %d more common than %d" % [r, r + 1])
	var boosted := [0, 0, 0, 0, 0, 0]
	rng.seed = 13
	for i in 20000:
		boosted[LootGenerator.roll_rarity(rng, 300.0)] += 1
	runner.check(boosted[0] < counts[0] / 3, "rarity bonus shifts drops away from Common")


func test_affix_counts_per_rarity() -> void:
	var rng := _rng(7)
	for rarity in [ItemInstance.Rarity.MAGIC, ItemInstance.Rarity.RARE, ItemInstance.Rarity.EPIC]:
		var rule: Dictionary = LootGenerator.AFFIX_RULES[rarity]
		for i in 120:
			var it := LootGenerator.roll_item("bone_amulet", 25, rarity, rng)
			var n := it.affixes.size()
			runner.check(n >= int(rule["min"]) and n <= int(rule["max"]),
				"%s affix count %d in %d..%d" % [it.rarity_name(), n, rule["min"], rule["max"]])
			runner.check(LootGenerator.count_kind(it, "prefix") <= int(rule["per_kind"]) and
				LootGenerator.count_kind(it, "suffix") <= int(rule["per_kind"]), "per-kind limit")
	runner.check(LootGenerator.roll_item("bone_amulet", 25, ItemInstance.Rarity.NORMAL, rng).affixes.is_empty(),
		"common items have no affixes")


func test_min_rarity_gating_and_item_type() -> void:
	var rng := _rng(21)
	var cdr_on_epic := 0
	for i in 300:
		var rare := LootGenerator.roll_item("bone_amulet", 30, ItemInstance.Rarity.RARE, rng)
		for a in rare.affixes:
			runner.check(a["id"] != "cooldown_recovery", "cooldown recovery never rolls below Epic")
		var epic := LootGenerator.roll_item("bone_amulet", 30, ItemInstance.Rarity.EPIC, rng)
		for a in epic.affixes:
			if a["id"] == "cooldown_recovery":
				cdr_on_epic += 1
		var boots := LootGenerator.roll_item("leather_boots" if DB.items.has("leather_boots") else "iron_ring", 30,
			ItemInstance.Rarity.RARE, rng)
		for a in boots.affixes:
			var def: AffixDefinition = DB.affixes[a["id"]]
			var ok := false
			for t in def.allowed_tags:
				ok = ok or boots.base().tags.has(t)
			runner.check(ok, "affix %s allowed on %s" % [a["id"], boots.base_id])
	runner.check(cdr_on_epic > 0, "cooldown recovery appears on Epic amulets (%d)" % cdr_on_epic)
	var low := LootGenerator.roll_item("bone_amulet", 3, ItemInstance.Rarity.EPIC, rng)
	for a in low.affixes:
		runner.check(a["id"] != "res_all", "level-6 affix does not roll at item level 3")


func test_legendary_and_mythic() -> void:
	var rng := _rng(3)
	var leg := LootGenerator.roll_legendary("unique_last_king_heart", 10, false, rng)
	var myth := LootGenerator.roll_legendary("unique_last_king_heart", 10, true, rng)
	runner.check(leg.rarity == ItemInstance.Rarity.LEGENDARY and leg.affixes.is_empty(), "legendary: fixed values")
	runner.check(myth.rarity == ItemInstance.Rarity.MYTHIC and myth.affixes.size() == 1, "mythic: one extra affix")
	runner.expect_near(float(myth.stats().get("damage_spell", 0.0)), 30.0 * ItemInstance.MYTHIC_MULT, 0.01)
	runner.check(ItemInstance.create("unique_hollow_crown").rarity == ItemInstance.Rarity.LEGENDARY, "unique tag → Legendary")
	for cur in ["shard_ascension", "shard_renewal", "shard_fortune"]:
		runner.check(not LootGenerator.apply_currency(cur, myth, rng), "%s cannot modify a Mythic" % cur)
	var epic := LootGenerator.roll_item("bone_amulet", 20, ItemInstance.Rarity.EPIC, rng)
	runner.check(LootGenerator.apply_currency("shard_renewal", epic, rng) and epic.affixes.size() >= 5,
		"renewal rerolls an Epic within its rules")


func test_artifact_slot() -> void:
	GameState.new_character("warden", "Artifact")
	var inv := GameState.inventory
	runner.check(Inventory.SLOTS.has("artifact"), "artifact is the 11th slot")
	var idol := ItemInstance.create("ashen_idol", 5)
	runner.check(inv.add(idol) and inv.equip(idol), "artifact equips")
	runner.check(inv.equipment.get("artifact") == idol, "into the artifact slot")
	runner.check(not inv.slot_accepts("amulet", idol) and not inv.slot_accepts("artifact", ItemInstance.create("bone_amulet")),
		"artifact slot only takes artifacts")
	GameState.rebuild_stats()
	runner.expect_near(GameState.stats.get_stat("cooldown_recovery"), 6.0, 0.01)
	var d := GameState.to_dict()
	GameState.load_dict(d)
	runner.check(GameState.inventory.equipment.has("artifact"), "artifact survives save/load")


func test_item_comparison() -> void:
	GameState.new_character("warden", "Compare")
	var a := ItemInstance.create("iron_ring", 5)
	a.affixes = [{"id": "life_flat", "stat": "life", "v": 20.0}]
	var b := ItemInstance.create("iron_ring", 5)
	b.affixes = [{"id": "life_flat", "stat": "life", "v": 5.0}, {"id": "res_fire", "stat": "res_fire", "v": 10.0}]
	var d := ItemCompare.delta(b, a)
	runner.expect_near(float(d.get("life", 0.0)), -15.0, 0.01)
	runner.expect_near(float(d.get("res_fire", 0.0)), 10.0, 0.01)
	runner.check(not d.has("unknown"), "only real stats")
	GameState.inventory.equip(a)
	runner.check(GameState.inventory.compare_target(b) == a, "rings compare against the equipped ring")
	var txt := UIKit.item_bbcode(b, a)
	runner.check(txt.contains("-15") and txt.contains("+10"), "tooltip shows deltas")


func test_save_migration_v2() -> void:
	var old := {"schema_version": 1, "character": {
		"inventory": {"grid": [{"item": {"base": "unique_hollow_crown", "rarity": 3}, "x": 0, "y": 0},
			{"item": {"base": "iron_ring", "rarity": 2}, "x": 2, "y": 0}],
			"equipment": {"amulet": {"base": "unique_ember_heart", "rarity": 3}}},
		"stash": {"grid": [{"item": {"base": "unique_mistwalker", "rarity": 3}, "x": 0, "y": 0}], "equipment": {}}}}
	var m := SaveManager.migrate(old)
	var ch: Dictionary = m["character"]
	runner.check(int(m["schema_version"]) == SaveManager.SCHEMA_VERSION, "schema bumped to %d" % SaveManager.SCHEMA_VERSION)
	runner.check(int(ch["inventory"]["grid"][0]["item"]["rarity"]) == ItemInstance.Rarity.LEGENDARY, "old Unique → Legendary")
	runner.check(int(ch["inventory"]["grid"][1]["item"]["rarity"]) == ItemInstance.Rarity.RARE, "rare untouched")
	runner.check(int(ch["inventory"]["equipment"]["amulet"]["rarity"]) == 4, "equipment migrated")
	runner.check(int(ch["stash"]["grid"][0]["item"]["rarity"]) == 4, "stash migrated")
	var again := SaveManager.migrate(m)
	runner.check(int(again["character"]["inventory"]["grid"][0]["item"]["rarity"]) == 4, "migration is idempotent")


func test_trader_values() -> void:
	var rng := _rng(1)
	var epic := LootGenerator.roll_item("bone_amulet", 10, ItemInstance.Rarity.EPIC, rng)
	var myth := LootGenerator.roll_legendary("unique_mistwalker", 10, true, rng)
	runner.check(Trade.sell_value(epic).size() == 2, "epics sell for two kinds of shard")
	runner.check(int(Trade.sell_value(myth)[0][1]) == 3, "mythics sell for 3 Fortune shards")
	runner.check(Trade.sell_value(ItemInstance.create("bone_amulet")).is_empty(), "common items are worthless")


func test_status_duration_stat() -> void:
	var src := Combatant.new()
	var dst := Combatant.new()
	runner.add_child(src)
	runner.add_child(dst)
	src.stats.set_source("t", {"status_duration": 50.0, "life": 100.0})
	dst.stats.set_source("t", {"life": 1000.0})
	src.reset_full()
	dst.reset_full()
	dst.apply_status("burn", 1.0, -1.0, src)
	runner.expect_near(dst.status.remaining("burn"), DB.status("burn").default_duration * 1.5, 0.01)
	src.queue_free()
	dst.queue_free()
