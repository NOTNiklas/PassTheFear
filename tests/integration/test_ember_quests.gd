extends RefCounted
## FP-11h: the Ember Waste chain Q15–Q19 and the side quest S4 (REGION_EMBER_WASTE.md §6, ids per §13/§14).
## - Q15 from Tide-Reader Oriel after the Emperor, handed in to Forge-Speaker Idris at Emberrest;
## - Q16–Q19 from Idris through the region's objectives (event, interact, item, kill_boss, enter); Q17 and Q18
##   both follow Q16 and Q19 waits for both;
## - rewards: Q15 flasks, Q16 ash shards, Q17 a passive point, Q18 the Sunforge recipe, Q19 a passive point and
##   the Crown of the Devoured Sun; S4 (Mirelle) shards, the Cinder Infusion support gem and a rare amulet;
## - the NPC lines (Oriel's hand-off, Idris's chain, Mirelle's S4) and greetings;
## - the region's uniques: the Crown (devoured_sun), Dawnbreaker (dawnbreaker, the Sunswallower's rare drop) and
##   the Tyrant's Anvil (tyrant_anvil, Anvilheart's rare drop).

const SLOT := 96
const FLAGS := ["glass_dunes_red_wind", "glass_dunes_wind_banked", "brass_valve_north", "brass_valve_south",
	"brass_valve_east", "brass_storm_stilled", "brass_vask_defeated", "underforge_lock_ember",
	"underforge_lock_crucible", "anvilheart_defeated", "sunswallower_defeated", "glass_dunes_cache",
	"brass_graveyard_cache", "underforge_cache", "drowned_emperor_defeated"]
const MAIN := ["q15_salt_road", "q16_red_wind", "q17_gears_of_the_concord", "q18_heart_ingot", "q19_sun_devourer"]
const SIDE := "s4_glass_remembers"

var runner
var _prev_slot := 0
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Ember")
	QuestManager.reset()
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart", "q10_coast_road", "q11_turning_tide",
			"q12_sluice_and_sigil", "q13_pearl_vaults", "q14_drowned_emperor", "s3_what_the_sea_kept"]:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func _cleanup() -> void:
	for f in FLAGS:
		GameState.set_flag(f, false)
	for qi in ["sun_gear", "heart_ingot"]:
		GameState.take_quest_item(qi)
	GameState.set_flag(CraftingService.unlock_flag("smith_sunforge"), false)
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	QuestManager.reset()
	GameState.save_slot = _prev_slot
	await _frames(2)


func _has_item(base_id: String) -> bool:
	for it in GameState.inventory.all_items():
		if (it as ItemInstance).base_id == base_id:
			return true
	return false


func _force(states: Dictionary) -> void:
	var d := QuestManager.to_dict()
	for q in states:
		d[q] = {"status": states[q], "progress": {}}
	QuestManager.load_dict(d)


func test_quest_data() -> void:
	for qid in MAIN + [SIDE]:
		runner.check(DB.quests.has(qid), "quest %s exists" % qid)
	if not DB.quests.has("q19_sun_devourer"):
		return
	var q15: QuestDefinition = DB.quests["q15_salt_road"]
	runner.check(q15.giver == "oriel" and q15.turn_in == "idris" and q15.prerequisites == PackedStringArray(["q14_drowned_emperor"]),
		"Q15: Oriel after the Emperor, handed in to Idris")
	var targets := {}
	for qid in MAIN + [SIDE]:
		var q: QuestDefinition = DB.quests[qid]
		runner.check(q.kind == ("side" if qid.begins_with("s") else "main"), "%s kind" % qid)
		if qid != "q15_salt_road":
			runner.check(q.giver == ("mirelle" if qid.begins_with("s") else "idris") and q.turn_in == q.giver,
				"%s given and taken back by %s" % [qid, q.giver])
		for o in q.objectives:
			targets["%s:%s" % [o["type"], o["target"]]] = qid
	for want in ["enter:emberrest", "talk:idris", "enter:glass_dunes", "event:glass_dunes_red_wind",
			"interact:glass_dunes_wind_banked", "interact:brass_valve_north", "interact:brass_valve_south",
			"interact:brass_valve_east", "event:brass_vask_defeated", "item:sun_gear", "enter:underforge",
			"interact:underforge_lock_ember", "interact:underforge_lock_crucible", "event:anvilheart_defeated",
			"item:heart_ingot", "enter:sun_temple", "kill_boss:sunswallower", "interact:glass_dunes_cache",
			"interact:brass_graveyard_cache", "interact:underforge_cache"]:
		runner.check(targets.has(want), "an objective %s" % want)
	# every target is a real id: areas route, quest items exist, the bosses exist
	for k in targets:
		var parts: PackedStringArray = str(k).split(":")
		match parts[0]:
			"enter":
				runner.check(SceneRouter.AREAS.has(parts[1]), "area %s is routed" % parts[1])
			"item":
				runner.check(DB.quest_items.has(parts[1]), "quest item %s exists" % parts[1])
			"kill_boss":
				runner.check(DB.enemy(parts[1]) != null, "boss %s exists" % parts[1])
	runner.check(DB.quests["q17_gears_of_the_concord"].prerequisites == PackedStringArray(["q16_red_wind"])
		and DB.quests["q18_heart_ingot"].prerequisites == PackedStringArray(["q16_red_wind"]), "Q17 and Q18 follow Q16")
	runner.check(DB.quests["q19_sun_devourer"].prerequisites == PackedStringArray(["q17_gears_of_the_concord", "q18_heart_ingot"]),
		"Q19 needs the Gear and the Ingot")
	runner.check(DB.quests[SIDE].prerequisites == PackedStringArray(["q15_salt_road"]), "S4 opens at Emberrest")
	# rewards per §6 (the plan's gold is paid in shards)
	runner.check(Array(q15.reward_items).has("life_flask") and q15.reward_xp > 0.0, "Q15: xp and a flask")
	runner.check(DB.quests["q16_red_wind"].reward_items.has("ash_shard"), "Q16: ash shards")
	runner.check(DB.quests["q17_gears_of_the_concord"].reward_passive_points == 1, "Q17: a passive point")
	runner.check(DB.quests["q18_heart_ingot"].reward_recipes == PackedStringArray(["smith_sunforge"]), "Q18: a recipe")
	var q19: QuestDefinition = DB.quests["q19_sun_devourer"]
	runner.check(q19.reward_passive_points == 1 and q19.reward_items == PackedStringArray(["unique_crown_devoured_sun"]),
		"Q19: a passive point and the Crown of the Devoured Sun")
	var s4: QuestDefinition = DB.quests[SIDE]
	runner.check(not s4.reward_items.is_empty() and s4.reward_gems.size() == 1 and s4.reward_rare_items == PackedStringArray(["bone_amulet"]),
		"S4: shards, a support gem, a rare amulet")
	# XP: about 1.15 × Region III's progression (2600, 2900, 3200, 3500, 4800; S3 1500)
	var r3 := [2600.0, 2900.0, 3200.0, 3500.0, 4800.0]
	for i in MAIN.size():
		var x: float = DB.quests[MAIN[i]].reward_xp
		runner.check(x >= r3[i] * 1.1 and x <= r3[i] * 1.2, "%s xp %.0f ≈ 1.15 × %.0f" % [MAIN[i], x, r3[i]])
	runner.check(s4.reward_xp >= 1500.0 * 1.1 and s4.reward_xp <= 1500.0 * 1.2, "S4 xp ≈ 1.15 × S3")


func test_ember_chain_q15_to_q19() -> void:
	await _begin()
	GameState.set_flag("drowned_emperor_defeated")
	runner.check(QuestManager.status("q15_salt_road") == "available", "Q15 offered after the Emperor")
	runner.check(QuestManager.npc_topics("oriel").has({"quest": "q15_salt_road", "role": "offer"}), "Oriel offers Q15")
	QuestManager.accept("q15_salt_road")
	EventBus.area_entered.emit("emberrest")
	runner.check(QuestManager.status("q15_salt_road") == "active", "Idris still to meet")
	QuestManager.notify_talk("idris")
	runner.check(QuestManager.status("q15_salt_road") == "ready", "Emberrest and Idris complete Q15")
	runner.check(QuestManager.npc_topics("idris").has({"quest": "q15_salt_road", "role": "turn_in"}), "Idris takes Q15")
	var flasks := GameState.inventory.count_of("life_flask")
	QuestManager.turn_in("q15_salt_road")
	runner.check(GameState.inventory.count_of("life_flask") == flasks + 1, "Q15 pays a flask")
	runner.check(QuestManager.status("q16_red_wind") == "available" and QuestManager.status(SIDE) == "available",
		"Q15 opens Q16 (Idris) and S4 (Mirelle)")
	runner.check(QuestManager.npc_topics("idris").has({"quest": "q16_red_wind", "role": "offer"}), "Idris offers Q16")
	# Q16: the Red Wind
	QuestManager.accept("q16_red_wind")
	EventBus.area_entered.emit("glass_dunes")
	GameState.set_flag("glass_dunes_red_wind")
	runner.check(QuestManager.status("q16_red_wind") == "active", "the wind-forge still to bank")
	GameState.set_flag("glass_dunes_wind_banked")
	runner.check(QuestManager.status("q16_red_wind") == "ready", "the Red Wind survived and the forge banked")
	var shards := GameState.inventory.count_of("ash_shard")
	QuestManager.turn_in("q16_red_wind")
	runner.check(GameState.inventory.count_of("ash_shard") >= shards + 4, "Q16 pays ash shards")
	runner.check(QuestManager.status("q17_gears_of_the_concord") == "available" and QuestManager.status("q18_heart_ingot") == "available",
		"Q16 opens Q17 and Q18")
	runner.check(QuestManager.status("q19_sun_devourer") == "locked", "Q19 waits for both")
	# Q17: a valve closed before the quest still counts
	GameState.set_flag("brass_valve_north")
	QuestManager.accept("q17_gears_of_the_concord")
	QuestManager.accept("q18_heart_ingot")
	GameState.set_flag("brass_valve_south")
	GameState.set_flag("brass_valve_east")
	GameState.set_flag("brass_vask_defeated")
	runner.check(QuestManager.status("q17_gears_of_the_concord") == "active", "Q17 still needs the Sun Gear")
	GameState.give_quest_item("sun_gear")
	runner.check(QuestManager.status("q17_gears_of_the_concord") == "ready", "valves, Vask and the Gear complete Q17")
	var points := GameState.passive_points - GameState.level
	QuestManager.turn_in("q17_gears_of_the_concord")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q17 grants a passive point")
	runner.check(QuestManager.status("q19_sun_devourer") == "locked", "Q19 still waits for the Heart Ingot")
	# Q18: the Underforge and the Crucible Deep
	EventBus.area_entered.emit("underforge")
	GameState.set_flag("underforge_lock_ember")
	GameState.set_flag("underforge_lock_crucible")
	GameState.set_flag("anvilheart_defeated")
	runner.check(QuestManager.status("q18_heart_ingot") == "active", "Q18 still needs the Ingot")
	GameState.give_quest_item("heart_ingot")
	runner.check(QuestManager.status("q18_heart_ingot") == "ready", "locks, Anvilheart and the Ingot complete Q18")
	runner.check(QuestManager.turn_in("q18_heart_ingot"), "Q18 handed in")
	runner.check(QuestManager.status("q19_sun_devourer") == "available", "Q17 + Q18 open Q19")
	# Q19: the Sun-Devourer
	QuestManager.accept("q19_sun_devourer")
	EventBus.area_entered.emit("sun_temple")
	runner.check(QuestManager.status("q19_sun_devourer") == "active", "the Sunswallower still lives")
	EventBus.boss_defeated.emit("sunswallower")
	runner.check(QuestManager.status("q19_sun_devourer") == "ready", "the Sunswallower's defeat completes Q19")
	runner.check(QuestManager.reward_lines("q19_sun_devourer").has("Crown of the Devoured Sun"), "Q19 lists the Crown")
	QuestManager.turn_in("q19_sun_devourer")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q19 grants a passive point")
	runner.check(_has_item("unique_crown_devoured_sun"), "Q19 rewards the Crown of the Devoured Sun")
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in MAIN:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_gating() -> void:
	await _begin()
	_force({"q14_drowned_emperor": "active", "q15_salt_road": "locked"})
	runner.check(QuestManager.status("q15_salt_road") == "locked", "no Q15 before the Emperor falls")
	_force({"q14_drowned_emperor": "done", "q15_salt_road": "done", "q16_red_wind": "done", "q17_gears_of_the_concord": "done"})
	runner.check(QuestManager.status("q19_sun_devourer") == "locked", "Q17 alone does not open Q19")
	_force({"q17_gears_of_the_concord": "active", "q18_heart_ingot": "done", "q19_sun_devourer": "locked"})
	runner.check(QuestManager.status("q19_sun_devourer") == "locked", "Q18 alone does not open Q19")
	await _cleanup()


func test_s4_glass_remembers() -> void:
	await _begin()
	_force({"q15_salt_road": "done"})
	runner.check(QuestManager.npc_topics("mirelle").has({"quest": SIDE, "role": "offer"}), "Mirelle offers S4")
	var lines := str(QuestManager.reward_lines(SIDE))
	runner.check(lines.contains("Support gem: Cinder Infusion") and lines.contains("Rare Bone Amulet") and lines.contains("Shard"),
		"S4 lists shards, a support gem and a rare amulet %s" % lines)
	GameState.set_flag("glass_dunes_cache")  # opened before the quest: still counts
	QuestManager.accept(SIDE)
	GameState.set_flag("brass_graveyard_cache")
	runner.check(QuestManager.status(SIDE) == "active", "two caches are not all three")
	GameState.set_flag("underforge_cache")
	runner.check(QuestManager.status(SIDE) == "ready", "three caches complete S4")
	var gems := GameState.inventory.count_of("support_cinder_infusion")
	runner.check(QuestManager.turn_in(SIDE), "S4 handed in to Mirelle")
	runner.check(GameState.inventory.count_of("support_cinder_infusion") == gems + 1, "S4 grants the Cinder Infusion gem")
	var rare := false
	for it in GameState.inventory.all_items():
		var ii := it as ItemInstance
		rare = rare or (ii.base_id == "bone_amulet" and ii.rarity == ItemInstance.Rarity.RARE and not ii.affixes.is_empty())
	runner.check(rare, "S4 grants a rare amulet with properties")
	runner.check(GameState.inventory.count_of("shard_fortune") >= 3, "S4 pays shards (the plan's gold)")
	await _cleanup()


func test_q18_teaches_sunforge() -> void:
	await _begin()
	var r := DB.recipe("smith_sunforge")
	runner.check(r != null and r.locked and r.operation == "improve" and r.min_rarity == 2, "Sunforge is a locked recipe")
	if r == null:
		await _cleanup()
		return
	runner.check(not CraftingService.recipes("smithy").has(r), "the smithy does not offer it yet")
	_force({"q15_salt_road": "done", "q16_red_wind": "done", "q18_heart_ingot": "ready"})
	runner.check(QuestManager.reward_lines("q18_heart_ingot").has("Smithy recipe: Sunforge"), "Q18 lists the recipe")
	runner.check(QuestManager.turn_in("q18_heart_ingot"), "Q18 handed in")
	runner.check(CraftingService.recipes("smithy").has(r), "Q18 teaches Sunforge")
	var it := ItemInstance.create("iron_cap", 5, ItemInstance.Rarity.RARE)
	var lvl := it.item_level
	var frag := ItemInstance.create("primal_fragment", 1)
	frag.quantity = 2
	GameState.inventory.add(frag)
	var core := ItemInstance.create("elemental_core", 1)
	core.quantity = 2
	GameState.inventory.add(core)
	runner.check(CraftingService.craft(r, it, GameState.inventory, RandomNumberGenerator.new()) and it.item_level == lvl + 12,
		"Sunforge: +12 item levels")
	await _cleanup()


func test_npc_lines() -> void:
	await _begin()
	var oriel = DB.npc("oriel")
	var idris = DB.npc("idris")
	var mirelle = DB.npc("mirelle")
	runner.check(oriel != null and idris != null and mirelle != null, "the three NPCs")
	if oriel == null or idris == null or mirelle == null:
		await _cleanup()
		return
	var o: Dictionary = oriel.quest_lines.get("q15_salt_road", {})
	runner.check(str(o.get("offer", "")).contains("Emberrest") and str(o.get("done", "")) != "", "Oriel offers Q15 and says farewell")
	for qid in MAIN:
		runner.check(idris.quest_lines.has(qid), "Idris has lines for %s" % qid)
	for qid in MAIN.slice(1):
		var l: Dictionary = idris.quest_lines.get(qid, {})
		for role in ["offer", "accepted", "active", "turn_in", "done"]:
			runner.check(str(l.get(role, "")) != "", "Idris %s: %s line" % [qid, role])
	runner.check(str(idris.quest_lines["q15_salt_road"].get("turn_in", "")) != "", "Idris greets the Ash-born (Q15 hand-in)")
	var m: Dictionary = mirelle.quest_lines.get(SIDE, {})
	for role in ["offer", "accepted", "active", "turn_in", "done"]:
		runner.check(str(m.get(role, "")) != "", "Mirelle's S4 %s line" % role)
	runner.check(not idris.current_greeting().contains("nothing swallowed it"), "Idris's usual greeting before the boss")
	GameState.set_flag("anvilheart_defeated")
	runner.check(idris.current_greeting().contains("crucible is dark"), "Idris after Anvilheart")
	GameState.set_flag("sunswallower_defeated")
	runner.check(idris.current_greeting().contains("nothing swallowed it"), "Idris sees the sun rise after the Sunswallower")
	var planted := false
	for t in idris.current_topics():
		planted = planted or str(t.get("node", "")) == "planted"
	runner.check(planted and idris.dialogue.has("planted"), "Idris's planted-fragment topic after the boss")
	runner.check(mirelle.current_greeting().contains("clear"), "Mirelle after the Sunswallower")
	await _cleanup()


# ----------------------------------------------------------------- the region's uniques
func _arena() -> Player:
	GameState.level = 20
	GameState.inventory.character_level = 20
	_root = Node3D.new()
	runner.add_child(_root)
	var p := Player.new()
	_root.add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	return p


func _enemy(pos: Vector3, id := "cinder_construct") -> Enemy:
	var e := Enemy.create(DB.enemy(id), 16)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _equip(id: String) -> void:
	var it := ItemInstance.create(id, 20)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "equip %s" % id)


func test_region_uniques_data() -> void:
	var want := {"unique_crown_devoured_sun": ["helmet", "devoured_sun"], "unique_dawnbreaker": ["weapon", "dawnbreaker"],
		"unique_tyrant_anvil": ["offhand", "tyrant_anvil"]}
	for id in want:
		var b := DB.item(id)
		runner.check(b != null and b.tags.has("unique") and b.slot == want[id][0] and b.legendary_effects.has(want[id][1]),
			"%s: a %s with %s" % [id, want[id][0], want[id][1]])
		runner.check(ResourceLoader.exists("res://assets/ui/icons/items/%s.png" % id), "%s has an icon" % id)
	var crown := DB.item("unique_crown_devoured_sun")
	runner.check(crown != null and crown.base_stats.get("res_fire", 0.0) > 0.0 and crown.base_stats.get("life", 0.0) > 0.0,
		"the Crown adds fire resistance and life")
	var mace := DB.item("unique_dawnbreaker")
	runner.check(mace != null and mace.tags.has("mace") and mace.tags.has("two_hand") and mace.base_stats.get("added_fire_max", 0.0) > 0.0,
		"Dawnbreaker is a two-handed mace with fire damage")
	runner.check(DB.item("unique_tyrant_anvil").base_stats.get("armor", 0.0) >= 150.0, "the Anvil has high armour")
	runner.check(mace.boss_drop == "sunswallower" and DB.item("unique_tyrant_anvil").boss_drop == "anvilheart",
		"Dawnbreaker is the Sunswallower's rare drop, the Anvil Anvilheart's")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var hits := 0
	for i in 400:
		if LootGenerator.boss_uniques("sunswallower", rng).has("unique_dawnbreaker"):
			hits += 1
	runner.check(hits > 40 and hits < 130, "Dawnbreaker drops rarely (%d/400)" % hits)
	var other := 0
	for i in 50:
		other += LootGenerator.boss_uniques("drowned_emperor", rng).filter(func(x): return x in want).size()
	runner.check(other == 0, "other bosses do not drop them")
	for eid in ["devoured_sun", "dawnbreaker", "tyrant_anvil"]:
		runner.check(LegendaryEffects.EFFECTS.has(eid), "effect %s described" % eid)
	runner.check(DB.status("anvil_heat") != null and not DB.status("anvil_heat").is_debuff, "the anvil_heat buff exists")


func test_crown_of_the_devoured_sun() -> void:
	await _begin()
	var p := _arena()
	var e := _enemy(Vector3(20, 0, 0))
	var e2 := _enemy(Vector3(26, 0, 0))
	await _frames(2)
	var pc := p.combatant
	runner.check(pc.apply_status("sandblind", 0.3, 1.5), "without the Crown the sand blinds")
	pc.status.clear()
	_equip("unique_crown_devoured_sun")
	await _frames(1)
	runner.check(not pc.apply_status("sandblind", 0.3, 1.5) and not pc.has_status("sandblind"), "the Crown's wearer cannot be Sand-Blinded")
	var h := HitData.new()
	h.source = pc
	h.damage = {"physical": 100000.0}
	h.can_be_evaded = false
	pc.life = pc.max_life() * 0.5
	var f0 := LegendaryEffects.sun_feasts
	e.combatant.take_hit(h)
	runner.check(LegendaryEffects.sun_feasts == f0 and is_equal_approx(pc.life, pc.max_life() * 0.5), "a kill while not Burning heals nothing")
	pc.apply_status("burn", 1.0, 5.0)
	var before := pc.life
	e2.combatant.take_hit(h)
	runner.check(LegendaryEffects.sun_feasts == f0 + 1, "a kill while Burning feeds the sun")
	runner.check(pc.life - before >= pc.max_life() * 0.025, "and restores 3%% of maximum life (%.1f → %.1f)" % [before, pc.life])
	GameState.inventory.unequip("helmet")
	await _frames(1)
	runner.check(pc.apply_status("sandblind", 0.3, 1.5), "without it the sand blinds again")
	pc.status.clear()
	await _cleanup()


func test_dawnbreaker_erupts_every_fifth_hit() -> void:
	await _begin()
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	var b := _enemy(Vector3(21.5, 0, 0))
	var far := _enemy(Vector3(30, 0, 0))
	await _frames(2)
	for e in [a, b, far]:
		e.combatant.stats.set_source("test_dawn_tank", {"life": 100000.0})
		e.combatant.life = e.combatant.max_life()
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 20.0}
	h.is_attack = true
	h.can_be_evaded = false
	var e0 := LegendaryEffects.dawn_eruptions
	for i in 5:
		DamageService.apply_hit(h, a.combatant)
	runner.check(LegendaryEffects.dawn_eruptions == e0, "no eruption without Dawnbreaker")
	_equip("unique_dawnbreaker")
	await _frames(1)
	var lb := b.combatant.life
	var lf := far.combatant.life
	for i in 4:
		DamageService.apply_hit(h, a.combatant)
	runner.check(LegendaryEffects.dawn_eruptions == e0 or LegendaryEffects.dawn_hits % 5 != 0, "four hits do not erupt yet")
	var n0 := LegendaryEffects.dawn_eruptions
	var guard := 0
	while LegendaryEffects.dawn_eruptions == n0 and guard < 5:
		DamageService.apply_hit(h, a.combatant)
		guard += 1
	runner.check(LegendaryEffects.dawn_eruptions == n0 + 1, "the fifth hit erupts")
	runner.check(b.combatant.life < lb and b.combatant.has_status("burn"), "the vent burns an enemy beside the target")
	runner.check(is_equal_approx(far.combatant.life, lf), "an enemy beyond 2.5 m is not hit")
	var spell := HitData.new()
	spell.source = p.combatant
	spell.damage = {"fire": 20.0}
	spell.is_spell = true
	spell.can_be_evaded = false
	var hc := LegendaryEffects.dawn_hits
	DamageService.apply_hit(spell, a.combatant)
	runner.check(LegendaryEffects.dawn_hits == hc, "spells do not count")
	GameState.inventory.unequip("weapon")
	await _cleanup()


func test_tyrant_anvil_heats_the_next_attack() -> void:
	await _begin()
	var p := _arena()
	var e := _enemy(Vector3(20, 0, 0))
	await _frames(2)
	var pc := p.combatant
	e.combatant.stats.set_source("test_anvil_tank", {"life": 100000.0, "res_fire": -1000.0})
	e.combatant.life = e.combatant.max_life()
	var blocked := HitData.new()
	blocked.source = e.combatant
	blocked.damage = {"physical": 40.0}
	blocked.is_attack = true
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": pc, "hit": blocked})
	runner.check(not pc.has_status(LegendaryEffects.ANVIL_HEAT_STATUS), "no heat without the Anvil")
	_equip("unique_tyrant_anvil")
	await _frames(1)
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": pc, "hit": blocked})
	runner.check(pc.has_status(LegendaryEffects.ANVIL_HEAT_STATUS), "a block heats the anvil")
	var want := LegendaryEffects.ANVIL_HEAT_BASE + LegendaryEffects.ANVIL_HEAT_PER_LEVEL * float(pc.level)
	runner.check(is_equal_approx(pc.status.magnitude(LegendaryEffects.ANVIL_HEAT_STATUS), want), "heat %.0f = 20 + 4 × level" % want)
	var spell := HitData.new()
	spell.source = pc
	spell.damage = {"cold": 1.0}
	spell.is_spell = true
	spell.can_be_evaded = false
	DamageService.apply_hit(spell, e.combatant)
	runner.check(pc.has_status(LegendaryEffects.ANVIL_HEAT_STATUS), "a spell does not spend the heat")
	var atk := HitData.new()
	atk.source = pc
	atk.damage = {"physical": 1.0}
	atk.is_attack = true
	atk.can_be_evaded = false
	var hot := DamageService.apply_hit(atk, e.combatant)
	runner.check(not pc.has_status(LegendaryEffects.ANVIL_HEAT_STATUS), "the next attack spends the heat")
	var cold := DamageService.apply_hit(atk, e.combatant)
	runner.check(hot > cold + want * 0.9, "the heated attack deals the added fire (%.1f vs %.1f)" % [hot, cold])
	runner.check(atk.damage.size() == 1 and not atk.damage.has("fire"), "the hit itself is not changed")
	GameState.inventory.unequip("offhand")
	await _cleanup()
