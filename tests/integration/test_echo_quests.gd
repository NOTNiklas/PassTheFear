extends RefCounted
## FP-12h: the City of Echoes chain Q20–Q24 and the side quest S5 (REGION_CITY_OF_ECHOES.md §6, ids per §12–§14).
## - Q20 from Forge-Speaker Idris after the Sunswallower, handed in to Lamplighter Maren at Lampwick Gate;
## - Q21–Q24 from Maren through the region's objectives (enter, event, interact, item, kill_boss); Q22 and Q23
##   both follow Q21 and Q24 waits for both (the Archive Gate needs the Hour Key and the Silvered Eye);
## - rewards: Q20 flasks, Q21 ash shards, Q22 a passive point, Q23 the Mirrorcast recipe, Q24 a passive point and
##   the Unwritten Name; S5 (Pell) shards, the Twin Echo support gem and a rare ring;
## - the NPC lines (Idris's hand-off, Maren's chain, Pell's S5) and greetings;
## - the region's uniques: the Unwritten Name (unwritten_name), Last Page (last_page, the Archivist's rare drop) and
##   the Duke's Reflection (dukes_reflection, Selvane's rare drop).

const SLOT := 97
const FLAGS := ["hollow_boulevards_last_parade", "hollow_boulevards_parade_lamp", "stopped_quarter_hand_west",
	"stopped_quarter_hand_south", "stopped_quarter_hand_east", "stopped_quarter_ossory_defeated",
	"mirror_galleries_lock_portrait", "mirror_galleries_lock_glass", "selvane_defeated", "nameless_archivist_defeated",
	"hollow_boulevards_alcove", "stopped_quarter_alcove", "mirror_galleries_alcove", "sunswallower_defeated"]
const MAIN := ["q20_remembering_city", "q21_last_parade", "q22_stopped_hours", "q23_through_the_glass", "q24_the_nameless"]
const SIDE := "s5_what_was_forgotten"
const BOULEVARDS := preload("res://scripts/world/hollow_boulevards.gd")
const QUARTER := preload("res://scripts/world/stopped_quarter.gd")
const GALLERIES := preload("res://scripts/world/mirror_galleries.gd")
const R4 := ["q15_salt_road", "q16_red_wind", "q17_gears_of_the_concord", "q18_heart_ingot", "q19_sun_devourer"]

var runner
var _prev_slot := 0
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Echo")
	QuestManager.reset()
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart", "q10_coast_road", "q11_turning_tide",
			"q12_sluice_and_sigil", "q13_pearl_vaults", "q14_drowned_emperor", "s3_what_the_sea_kept",
			"s4_glass_remembers"] + R4:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func _cleanup() -> void:
	for f in FLAGS:
		GameState.set_flag(f, false)
	for qi in ["hour_key", "silvered_eye"]:
		GameState.take_quest_item(qi)
	GameState.set_flag(CraftingService.unlock_flag("smith_mirrorcast"), false)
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
	if not DB.quests.has("q24_the_nameless"):
		return
	var q20: QuestDefinition = DB.quests["q20_remembering_city"]
	runner.check(q20.giver == "idris" and q20.turn_in == "maren" and q20.prerequisites == PackedStringArray(["q19_sun_devourer"]),
		"Q20: Idris after the Sunswallower, handed in to Maren")
	var targets := {}
	for qid in MAIN + [SIDE]:
		var q: QuestDefinition = DB.quests[qid]
		runner.check(q.kind == ("side" if qid.begins_with("s") else "main"), "%s kind" % qid)
		if qid != "q20_remembering_city":
			runner.check(q.giver == ("pell" if qid.begins_with("s") else "maren") and q.turn_in == q.giver,
				"%s given and taken back by %s" % [qid, q.giver])
		for o in q.objectives:
			targets["%s:%s" % [o["type"], o["target"]]] = qid
	for want in ["enter:lampwick", "talk:maren", "enter:hollow_boulevards", "event:hollow_boulevards_last_parade",
			"interact:hollow_boulevards_parade_lamp", "interact:stopped_quarter_hand_west",
			"interact:stopped_quarter_hand_south", "interact:stopped_quarter_hand_east",
			"event:stopped_quarter_ossory_defeated", "item:hour_key", "enter:mirror_galleries",
			"interact:mirror_galleries_lock_portrait", "interact:mirror_galleries_lock_glass", "event:selvane_defeated",
			"item:silvered_eye", "enter:great_archive", "kill_boss:nameless_archivist", "interact:hollow_boulevards_alcove",
			"interact:stopped_quarter_alcove", "interact:mirror_galleries_alcove"]:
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
	# the flags are the ones the area scripts set (as built, not renamed)
	runner.check(BOULEVARDS.PARADE_LAMP == "hollow_boulevards_parade_lamp", "the parade lamp flag as built")
	runner.check(QUARTER.HANDS == ["stopped_quarter_hand_west", "stopped_quarter_hand_south", "stopped_quarter_hand_east"]
		and QUARTER.OSSORY_DEFEATED == "stopped_quarter_ossory_defeated", "the quarter's flags as built")
	runner.check(GALLERIES.LOCKS.has("mirror_galleries_lock_portrait") and GALLERIES.LOCKS.has("mirror_galleries_lock_glass")
		and GALLERIES.ALCOVE_FLAG == "mirror_galleries_alcove", "the galleries' flags as built")
	runner.check(DB.quests["q22_stopped_hours"].prerequisites == PackedStringArray(["q21_last_parade"])
		and DB.quests["q23_through_the_glass"].prerequisites == PackedStringArray(["q21_last_parade"]), "Q22 and Q23 follow Q21")
	runner.check(DB.quests["q24_the_nameless"].prerequisites == PackedStringArray(["q22_stopped_hours", "q23_through_the_glass"]),
		"Q24 needs the Hour Key's and the Silvered Eye's quests")
	runner.check(DB.quests[SIDE].prerequisites == PackedStringArray(["q20_remembering_city"]), "S5 opens at Lampwick Gate")
	# rewards per §6 (the plan's gold is paid in shards)
	runner.check(Array(q20.reward_items).has("life_flask") and q20.reward_xp > 0.0, "Q20: xp and a flask")
	runner.check(DB.quests["q21_last_parade"].reward_items.has("ash_shard"), "Q21: ash shards")
	runner.check(DB.quests["q22_stopped_hours"].reward_passive_points == 1, "Q22: a passive point")
	runner.check(DB.quests["q23_through_the_glass"].reward_recipes == PackedStringArray(["smith_mirrorcast"]), "Q23: a recipe")
	var q24: QuestDefinition = DB.quests["q24_the_nameless"]
	runner.check(q24.reward_passive_points == 1 and q24.reward_items == PackedStringArray(["unique_unwritten_name"]),
		"Q24: a passive point and the Unwritten Name")
	var s5: QuestDefinition = DB.quests[SIDE]
	runner.check(not s5.reward_items.is_empty() and s5.reward_gems == PackedStringArray(["twin_echo"])
		and s5.reward_rare_items == PackedStringArray(["iron_ring"]), "S5: shards, a support gem, a rare ring")
	# XP: 1.15 × Region IV's progression
	for i in MAIN.size():
		var x: float = DB.quests[MAIN[i]].reward_xp
		var r4: float = DB.quests[R4[i]].reward_xp
		runner.check(x >= r4 * 1.1 and x <= r4 * 1.2, "%s xp %.0f ≈ 1.15 × %.0f" % [MAIN[i], x, r4])
	var s4x: float = DB.quests["s4_glass_remembers"].reward_xp
	runner.check(s5.reward_xp >= s4x * 1.1 and s5.reward_xp <= s4x * 1.2, "S5 xp ≈ 1.15 × S4")


func test_echo_chain_q20_to_q24() -> void:
	await _begin()
	GameState.set_flag("sunswallower_defeated")
	runner.check(QuestManager.status("q20_remembering_city") == "available", "Q20 offered after the Sunswallower")
	runner.check(QuestManager.npc_topics("idris").has({"quest": "q20_remembering_city", "role": "offer"}), "Idris offers Q20")
	QuestManager.accept("q20_remembering_city")
	EventBus.area_entered.emit("lampwick")
	runner.check(QuestManager.status("q20_remembering_city") == "active", "Maren still to meet")
	QuestManager.notify_talk("maren")
	runner.check(QuestManager.status("q20_remembering_city") == "ready", "Lampwick and Maren complete Q20")
	runner.check(QuestManager.npc_topics("maren").has({"quest": "q20_remembering_city", "role": "turn_in"}), "Maren takes Q20")
	var flasks := GameState.inventory.count_of("life_flask")
	QuestManager.turn_in("q20_remembering_city")
	runner.check(GameState.inventory.count_of("life_flask") == flasks + 1, "Q20 pays a flask")
	runner.check(QuestManager.status("q21_last_parade") == "available" and QuestManager.status(SIDE) == "available",
		"Q20 opens Q21 (Maren) and S5 (Pell)")
	# Q21: the Last Parade
	QuestManager.accept("q21_last_parade")
	EventBus.area_entered.emit("hollow_boulevards")
	GameState.set_flag("hollow_boulevards_last_parade")
	runner.check(QuestManager.status("q21_last_parade") == "active", "the parade lamp still dark")
	GameState.set_flag("hollow_boulevards_parade_lamp")
	runner.check(QuestManager.status("q21_last_parade") == "ready", "the parade broken and its lamp lit")
	var shards := GameState.inventory.count_of("ash_shard")
	QuestManager.turn_in("q21_last_parade")
	runner.check(GameState.inventory.count_of("ash_shard") >= shards + 4, "Q21 pays ash shards")
	runner.check(QuestManager.status("q22_stopped_hours") == "available" and QuestManager.status("q23_through_the_glass") == "available",
		"Q21 opens Q22 and Q23")
	runner.check(QuestManager.status("q24_the_nameless") == "locked", "Q24 waits for both")
	# Q22: a clock restarted before the quest still counts
	GameState.set_flag("stopped_quarter_hand_west")
	QuestManager.accept("q22_stopped_hours")
	QuestManager.accept("q23_through_the_glass")
	GameState.set_flag("stopped_quarter_hand_south")
	GameState.set_flag("stopped_quarter_hand_east")
	GameState.set_flag("stopped_quarter_ossory_defeated")
	runner.check(QuestManager.status("q22_stopped_hours") == "active", "Q22 still needs the Hour Key")
	GameState.give_quest_item("hour_key")
	runner.check(QuestManager.status("q22_stopped_hours") == "ready", "three clocks, Ossory and the Key complete Q22")
	var points := GameState.passive_points - GameState.level
	QuestManager.turn_in("q22_stopped_hours")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q22 grants a passive point")
	runner.check(QuestManager.status("q24_the_nameless") == "locked", "Q24 still waits for the Silvered Eye")
	# Q23: the Mirror Galleries and the Hall of Reflections
	EventBus.area_entered.emit("mirror_galleries")
	GameState.set_flag("mirror_galleries_lock_portrait")
	GameState.set_flag("mirror_galleries_lock_glass")
	GameState.set_flag("selvane_defeated")
	runner.check(QuestManager.status("q23_through_the_glass") == "active", "Q23 still needs the Eye")
	GameState.give_quest_item("silvered_eye")
	runner.check(QuestManager.status("q23_through_the_glass") == "ready", "locks, Selvane and the Eye complete Q23")
	runner.check(QuestManager.turn_in("q23_through_the_glass"), "Q23 handed in")
	runner.check(QuestManager.status("q24_the_nameless") == "available", "Q22 + Q23 open Q24")
	# Q24: the Nameless
	QuestManager.accept("q24_the_nameless")
	EventBus.area_entered.emit("great_archive")
	runner.check(QuestManager.status("q24_the_nameless") == "active", "the Archivist still keeps the Archive")
	EventBus.boss_defeated.emit("nameless_archivist")
	runner.check(QuestManager.status("q24_the_nameless") == "ready", "the Archivist's defeat completes Q24")
	runner.check(QuestManager.reward_lines("q24_the_nameless").has("The Unwritten Name"), "Q24 lists the Unwritten Name")
	QuestManager.turn_in("q24_the_nameless")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q24 grants a passive point")
	runner.check(_has_item("unique_unwritten_name"), "Q24 rewards the Unwritten Name")
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in MAIN:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_gating() -> void:
	await _begin()
	_force({"q19_sun_devourer": "active", "q20_remembering_city": "locked"})
	runner.check(QuestManager.status("q20_remembering_city") == "locked", "no Q20 before the Sunswallower falls")
	_force({"q19_sun_devourer": "done", "q20_remembering_city": "done", "q21_last_parade": "done", "q22_stopped_hours": "done"})
	runner.check(QuestManager.status("q24_the_nameless") == "locked", "Q22 alone does not open Q24")
	_force({"q22_stopped_hours": "active", "q23_through_the_glass": "done", "q24_the_nameless": "locked"})
	runner.check(QuestManager.status("q24_the_nameless") == "locked", "Q23 alone does not open Q24")
	await _cleanup()


func test_s5_what_was_forgotten() -> void:
	await _begin()
	_force({"q20_remembering_city": "done"})
	runner.check(QuestManager.npc_topics("pell").has({"quest": SIDE, "role": "offer"}), "Pell offers S5")
	var lines := str(QuestManager.reward_lines(SIDE))
	runner.check(lines.contains("Support gem: Twin Echo") and lines.contains("Rare Iron Ring") and lines.contains("Shard"),
		"S5 lists shards, a support gem and a rare ring %s" % lines)
	GameState.set_flag("hollow_boulevards_alcove")  # opened before the quest: still counts
	QuestManager.accept(SIDE)
	GameState.set_flag("stopped_quarter_alcove")
	runner.check(QuestManager.status(SIDE) == "active", "two memories are not all three")
	GameState.set_flag("mirror_galleries_alcove")
	runner.check(QuestManager.status(SIDE) == "ready", "three memories complete S5")
	var gems := GameState.inventory.count_of("support_twin_echo")
	runner.check(QuestManager.turn_in(SIDE), "S5 handed in to Pell")
	runner.check(GameState.inventory.count_of("support_twin_echo") == gems + 1, "S5 grants the Twin Echo gem")
	var rare := false
	for it in GameState.inventory.all_items():
		var ii := it as ItemInstance
		rare = rare or (ii.base_id == "iron_ring" and ii.rarity == ItemInstance.Rarity.RARE and not ii.affixes.is_empty())
	runner.check(rare, "S5 grants a rare ring with properties")
	runner.check(GameState.inventory.count_of("shard_fortune") >= 3, "S5 pays shards (the plan's gold)")
	await _cleanup()


func test_q23_teaches_mirrorcast() -> void:
	await _begin()
	var r := DB.recipe("smith_mirrorcast")
	runner.check(r != null and r.locked and r.operation == "improve" and r.min_rarity == 2 and r.level_step == 15,
		"Mirrorcast is a locked +15 recipe")
	if r == null:
		await _cleanup()
		return
	runner.check(not CraftingService.recipes("smithy").has(r), "the smithy does not offer it yet")
	_force({"q20_remembering_city": "done", "q21_last_parade": "done", "q23_through_the_glass": "ready"})
	runner.check(QuestManager.reward_lines("q23_through_the_glass").has("Smithy recipe: Mirrorcast"), "Q23 lists the recipe")
	runner.check(QuestManager.turn_in("q23_through_the_glass"), "Q23 handed in")
	runner.check(CraftingService.recipes("smithy").has(r), "Q23 teaches Mirrorcast")
	var it := ItemInstance.create("iron_cap", 5, ItemInstance.Rarity.RARE)
	var lvl := it.item_level
	var frag := ItemInstance.create("primal_fragment", 1)
	frag.quantity = 2
	GameState.inventory.add(frag)
	var core := ItemInstance.create("elemental_core", 1)
	core.quantity = 3
	GameState.inventory.add(core)
	runner.check(CraftingService.craft(r, it, GameState.inventory, RandomNumberGenerator.new()) and it.item_level == lvl + 15,
		"Mirrorcast: +15 item levels")
	await _cleanup()


func test_npc_lines() -> void:
	await _begin()
	var idris = DB.npc("idris")
	var maren = DB.npc("maren")
	var pell = DB.npc("pell")
	runner.check(idris != null and maren != null and pell != null, "the three NPCs")
	if idris == null or maren == null or pell == null:
		await _cleanup()
		return
	var o: Dictionary = idris.quest_lines.get("q20_remembering_city", {})
	runner.check(str(o.get("offer", "")).contains("Ostravel") and str(o.get("done", "")) != "", "Idris offers Q20 and says farewell")
	for qid in MAIN:
		runner.check(maren.quest_lines.has(qid), "Maren has lines for %s" % qid)
	for qid in MAIN.slice(1):
		var l: Dictionary = maren.quest_lines.get(qid, {})
		for role in ["offer", "accepted", "active", "turn_in", "done"]:
			runner.check(str(l.get(role, "")) != "", "Maren %s: %s line" % [qid, role])
	runner.check(str(maren.quest_lines["q20_remembering_city"].get("turn_in", "")) != "", "Maren greets the traveller (Q20 hand-in)")
	var m: Dictionary = pell.quest_lines.get(SIDE, {})
	for role in ["offer", "accepted", "active", "turn_in", "done"]:
		runner.check(str(m.get(role, "")) != "", "Pell's S5 %s line" % role)
	runner.check(not maren.current_greeting().contains("clocks are striking"), "Maren's usual greeting before the boss")
	GameState.set_flag("selvane_defeated")
	runner.check(maren.current_greeting().contains("Selvane"), "Maren after Selvane")
	GameState.set_flag("nameless_archivist_defeated")
	runner.check(maren.current_greeting().contains("clocks are striking"), "Maren hears the clocks after the Archivist")
	runner.check(pell.current_greeting().contains("ink stayed"), "Pell after the Archivist")
	await _cleanup()


# ----------------------------------------------------------------- the region's uniques
func _arena() -> Player:
	GameState.level = 24
	GameState.inventory.character_level = 24
	_root = Node3D.new()
	runner.add_child(_root)
	var p := Player.new()
	_root.add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	return p


func _enemy(pos: Vector3, id := "archive_warden") -> Enemy:
	var e := Enemy.create(DB.enemy(id), 22)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _equip(id: String) -> void:
	var it := ItemInstance.create(id, 24)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "equip %s" % id)


func test_region_uniques_data() -> void:
	var want := {"unique_unwritten_name": ["amulet", "unwritten_name"], "unique_last_page": ["weapon", "last_page"],
		"unique_dukes_reflection": ["offhand", "dukes_reflection"]}
	for id in want:
		var b := DB.item(id)
		runner.check(b != null and b.tags.has("unique") and b.slot == want[id][0] and b.legendary_effects.has(want[id][1]),
			"%s: a %s with %s" % [id, want[id][0], want[id][1]])
		runner.check(ResourceLoader.exists("res://assets/ui/icons/items/%s.png" % id), "%s has an icon" % id)
	var name_b := DB.item("unique_unwritten_name")
	runner.check(name_b != null and name_b.base_stats.get("res_chaos", 0.0) > 0.0 and name_b.base_stats.get("mana", 0.0) > 0.0,
		"the Unwritten Name adds chaos resistance and mana")
	var page := DB.item("unique_last_page")
	runner.check(page != null and page.tags.has("caster_weapon") and page.base_stats.get("damage_cold", 0.0) > 0.0,
		"Last Page is a caster's weapon with cold damage")
	var duke := DB.item("unique_dukes_reflection")
	runner.check(duke != null and duke.item_class == "shield" and duke.base_stats.get("block", 0.0) >= 25.0, "the Duke's Reflection blocks")
	runner.check(page.boss_drop == "nameless_archivist" and duke.boss_drop == "selvane"
		and is_equal_approx(page.boss_drop_chance, 0.2) and is_equal_approx(duke.boss_drop_chance, 0.2),
		"Last Page is the Archivist's rare drop, the Reflection Selvane's (20 %)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var hits := 0
	for i in 400:
		if LootGenerator.boss_uniques("selvane", rng).has("unique_dukes_reflection"):
			hits += 1
	runner.check(hits > 40 and hits < 130, "the Reflection drops rarely (%d/400)" % hits)
	var other := 0
	for i in 50:
		other += LootGenerator.boss_uniques("sunswallower", rng).filter(func(x): return x in want).size()
	runner.check(other == 0, "other bosses do not drop them")
	for eid in ["unwritten_name", "last_page", "dukes_reflection"]:
		runner.check(LegendaryEffects.EFFECTS.has(eid), "effect %s described" % eid)


func test_unwritten_name() -> void:
	await _begin()
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	var b := _enemy(Vector3(24, 0, 0))
	var c := _enemy(Vector3(28, 0, 0))
	await _frames(2)
	var pc := p.combatant
	runner.check(pc.apply_status("timeslow", 0.4, 1.0), "without the amulet time stills you")
	pc.status.clear()
	var h := HitData.new()
	h.source = pc
	h.damage = {"physical": 100000.0}
	h.can_be_evaded = false
	var n0 := LegendaryEffects.name_echoes
	a.combatant.take_hit(h)
	runner.check(LegendaryEffects.name_echoes == n0, "no echo without the Unwritten Name")
	_equip("unique_unwritten_name")
	await _frames(1)
	runner.check(not pc.apply_status("timeslow", 0.4, 1.0) and not pc.has_status("timeslow"), "its wearer cannot be Time-Slowed")
	LegendaryEffects.name_ready_at = 0.0
	b.combatant.take_hit(h)
	runner.check(LegendaryEffects.name_echoes == n0 + 1, "a kill raises the slain as an echo")
	var echoes := Minions.owned(p, "archive_warden", true)
	runner.check(echoes.size() == 1, "one allied echo (%d)" % echoes.size())
	if echoes.size() == 1:
		var e: Enemy = echoes[0]
		runner.check(e.is_echo and e.is_minion and e.combatant.team == "player", "the echo fights for the player")
		runner.check(e.echo_t <= LegendaryEffects.NAME_ECHO_TIME + 0.01, "and fades after 4 s")
	c.combatant.take_hit(h)
	runner.check(LegendaryEffects.name_echoes == n0 + 1, "the next kill within 6 s raises nothing")
	GameState.inventory.unequip("amulet")
	await _frames(1)
	runner.check(pc.apply_status("timeslow", 0.4, 1.0), "without it time stills you again")
	pc.status.clear()
	await _cleanup()


func test_last_page_echoes_every_fourth_spell() -> void:
	await _begin()
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	await _frames(2)
	a.combatant.stats.set_source("test_page_tank", {"life": 100000.0})
	a.combatant.life = a.combatant.max_life()
	var spell := HitData.new()
	spell.source = p.combatant
	spell.damage = {"fire": 20.0}
	spell.is_spell = true
	spell.can_be_evaded = false
	var e0 := LegendaryEffects.page_echoes
	for i in 4:
		DamageService.apply_hit(spell, a.combatant)
	runner.check(LegendaryEffects.page_echoes == e0, "no echo without Last Page")
	_equip("unique_last_page")
	await _frames(1)
	var guard := 0
	while LegendaryEffects.page_hits % LegendaryEffects.PAGE_EVERY != LegendaryEffects.PAGE_EVERY - 1 and guard < 4:
		DamageService.apply_hit(spell, a.combatant)
		guard += 1
	var n0 := LegendaryEffects.page_echoes
	var life := a.combatant.life
	var dealt := DamageService.apply_hit(spell, a.combatant)
	runner.check(LegendaryEffects.page_echoes == n0 + 1, "the fourth spell hit is written again")
	runner.check(life - a.combatant.life > dealt * 1.2, "the echo deals more damage on top (%.1f of %.1f)" % [life - a.combatant.life, dealt])
	var atk := HitData.new()
	atk.source = p.combatant
	atk.damage = {"physical": 20.0}
	atk.is_attack = true
	atk.can_be_evaded = false
	var hc := LegendaryEffects.page_hits
	DamageService.apply_hit(atk, a.combatant)
	runner.check(LegendaryEffects.page_hits == hc, "attacks do not count")
	GameState.inventory.unequip("weapon")
	await _cleanup()


func test_dukes_reflection() -> void:
	await _begin()
	var p := _arena()
	var near := _enemy(Vector3(2, 0, 0))
	var side := _enemy(Vector3(0, 0, 2.5))
	var far := _enemy(Vector3(12, 0, 0))
	await _frames(2)
	var pc := p.combatant
	for e in [near, side, far]:
		e.combatant.stats.set_source("test_duke_tank", {"life": 100000.0})
		e.combatant.life = e.combatant.max_life()
	var blocked := HitData.new()
	blocked.source = near.combatant
	blocked.damage = {"physical": 60.0}
	blocked.is_attack = true
	var r0 := LegendaryEffects.reflections
	CombatEvents.emit_event("hit_blocked", {"source": near.combatant, "target": pc, "hit": blocked})
	runner.check(LegendaryEffects.reflections == r0 and not side.combatant.has_status("taunted"), "nothing without the Reflection")
	_equip("unique_dukes_reflection")
	await _frames(1)
	var life := near.combatant.life
	CombatEvents.emit_event("hit_blocked", {"source": near.combatant, "target": pc, "hit": blocked})
	runner.check(LegendaryEffects.reflections == r0 + 1, "a block shows the attacker its reflection")
	runner.check(near.combatant.life < life, "the attacker takes its blow back (%.1f → %.1f)" % [life, near.combatant.life])
	runner.check(near.combatant.has_status("taunted") and side.combatant.has_status("taunted"), "enemies within 4 m are Taunted")
	runner.check(not far.combatant.has_status("taunted"), "an enemy beyond 4 m is not")
	runner.check(blocked.damage.size() == 1 and is_equal_approx(float(blocked.damage["physical"]), 60.0), "the blocked hit is not changed")
	GameState.inventory.unequip("offhand")
	await _cleanup()
