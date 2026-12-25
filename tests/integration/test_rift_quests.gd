extends RefCounted
## FP-13h: the Rift chain Q25–Q29 and the side quest S6 (REGION_THE_RIFT.md §6, ids per §13–§14).
## - Q25 from Lamplighter Maren after the Archivist, handed in to Wayfinder Sabeth at Meridian Watch;
## - Q26–Q29 from Sabeth through the region's objectives (enter, event, interact, item, kill_boss); Q27 and Q28
##   both follow Q26 and Q29 waits for both (the Rift Gate needs the Lodestone and the Star-Chart);
## - rewards: Q25 flasks, Q26 ash shards, Q27 a passive point, Q28 the Starcast recipe, Q29 a passive point and the
##   Architect's Plumb; S6 (Corwen) shards, the Wandering Rift support gem and a rare belt;
## - S6's three anchor links: the hidden ledges' chests set `shattered_approach_link`, `drifting_isles_link` and
##   `inverted_spire_link` (RiftArea.link_chest);
## - the NPC lines (Maren's hand-off, Sabeth's chain, Corwen's S6) and greetings;
## - the region's uniques: the Architect's Plumb (architects_plumb), Meridian (meridian, the Architect's rare drop)
##   and Bound Orbit (orbit_shards, Vharos's rare drop).

const SLOT := 97
const FLAGS := ["shattered_approach_unmooring", "shattered_approach_anchor", "drifting_isles_anchor_east",
	"drifting_isles_anchor_north", "drifting_isles_anchor_west", "drifting_isles_anchored",
	"drifting_isles_kessra_defeated", "vharos_defeated", "void_architect_defeated", "shattered_approach_link",
	"drifting_isles_link", "inverted_spire_link", "nameless_archivist_defeated"]
const MAIN := ["q25_where_the_sky_broke", "q26_the_unmooring", "q27_chain_the_isles", "q28_the_upside_down_stair",
	"q29_the_architect"]
const SIDE := "s6_broken_links"
const APPROACH := preload("res://scripts/world/shattered_approach.gd")
const ISLES := preload("res://scripts/world/drifting_isles.gd")
const SPIRE := preload("res://scripts/world/inverted_spire.gd")
const ORBIT := preload("res://scripts/world/bound_orbit.gd")
const HEART := preload("res://scripts/world/void_heart.gd")
const R5 := ["q20_remembering_city", "q21_last_parade", "q22_stopped_hours", "q23_through_the_glass", "q24_the_nameless"]

var runner
var _prev_slot := 0
var _root: Node3D
var _nodes: Array = []


class StubArea extends RiftArea:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Rift")
	QuestManager.reset()
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart", "q10_coast_road", "q11_turning_tide",
			"q12_sluice_and_sigil", "q13_pearl_vaults", "q14_drowned_emperor", "s3_what_the_sea_kept",
			"q15_salt_road", "q16_red_wind", "q17_gears_of_the_concord", "q18_heart_ingot", "q19_sun_devourer",
			"s4_glass_remembers", "s5_what_was_forgotten"] + R5:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func _cleanup() -> void:
	for f in FLAGS:
		GameState.set_flag(f, false)
	for qi in ["lodestone", "star_chart"]:
		GameState.take_quest_item(qi)
	GameState.set_flag(CraftingService.unlock_flag("smith_starcast"), false)
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	QuestManager.reset()
	GameState.save_slot = _prev_slot
	await _frames(2)
	LegendaryEffects.refresh_worn()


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
	if not DB.quests.has("q29_the_architect") or not DB.quests.has(SIDE):
		return
	var q25: QuestDefinition = DB.quests["q25_where_the_sky_broke"]
	runner.check(q25.giver == "maren" and q25.turn_in == "sabeth" and q25.prerequisites == PackedStringArray(["q24_the_nameless"]),
		"Q25: Maren after the Archivist, handed in to Sabeth")
	var targets := {}
	for qid in MAIN + [SIDE]:
		var q: QuestDefinition = DB.quests[qid]
		runner.check(q.kind == ("side" if qid.begins_with("s") else "main"), "%s kind" % qid)
		if qid != "q25_where_the_sky_broke":
			runner.check(q.giver == ("corwen" if qid.begins_with("s") else "sabeth") and q.turn_in == q.giver,
				"%s given and taken back by %s" % [qid, q.giver])
		for o in q.objectives:
			targets["%s:%s" % [o["type"], o["target"]]] = qid
	for want in ["enter:meridian_watch", "talk:sabeth", "enter:shattered_approach", "event:shattered_approach_unmooring",
			"interact:shattered_approach_anchor", "interact:drifting_isles_anchor_east",
			"interact:drifting_isles_anchor_north", "interact:drifting_isles_anchor_west",
			"event:drifting_isles_kessra_defeated", "item:lodestone", "enter:inverted_spire", "event:vharos_defeated",
			"item:star_chart", "enter:void_heart", "kill_boss:void_architect", "interact:shattered_approach_link",
			"interact:drifting_isles_link", "interact:inverted_spire_link"]:
		runner.check(targets.has(want), "an objective %s" % want)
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
	runner.check(APPROACH.EVENT == "shattered_approach_unmooring" and APPROACH.ANCHOR == "shattered_approach_anchor",
		"the Approach's flags as built")
	runner.check(ISLES.ANCHORS == ["drifting_isles_anchor_east", "drifting_isles_anchor_north", "drifting_isles_anchor_west"]
		and ISLES.KESSRA_DEFEATED == "drifting_isles_kessra_defeated", "the Isles' flags as built")
	runner.check(ORBIT.DEFEAT_FLAG == "vharos_defeated" and ORBIT.ITEM == "star_chart" and HEART.DEFEAT_FLAG == "void_architect_defeated"
		and HEART.GATE_ITEMS == ["lodestone", "star_chart"], "Vharos's, the Architect's and the gate's ids as built")
	runner.check(APPROACH.LINK_FLAG == "shattered_approach_link" and ISLES.LINK_FLAG == "drifting_isles_link"
		and SPIRE.LINK_FLAG == "inverted_spire_link", "S6's link flags on the three areas")
	runner.check(DB.quests["q27_chain_the_isles"].prerequisites == PackedStringArray(["q26_the_unmooring"])
		and DB.quests["q28_the_upside_down_stair"].prerequisites == PackedStringArray(["q26_the_unmooring"]), "Q27 and Q28 follow Q26")
	runner.check(DB.quests["q29_the_architect"].prerequisites == PackedStringArray(["q27_chain_the_isles", "q28_the_upside_down_stair"]),
		"Q29 needs the Lodestone's and the Star-Chart's quests")
	runner.check(DB.quests[SIDE].prerequisites == PackedStringArray(["q25_where_the_sky_broke"]), "S6 opens at Meridian Watch")
	# rewards per §6 (the plan's gold is paid in shards)
	runner.check(Array(q25.reward_items).has("life_flask") and q25.reward_xp > 0.0, "Q25: xp and a flask")
	runner.check(DB.quests["q26_the_unmooring"].reward_items.has("ash_shard"), "Q26: ash shards")
	runner.check(DB.quests["q27_chain_the_isles"].reward_passive_points == 1, "Q27: a passive point")
	runner.check(DB.quests["q28_the_upside_down_stair"].reward_recipes == PackedStringArray(["smith_starcast"]), "Q28: a recipe")
	var q29: QuestDefinition = DB.quests["q29_the_architect"]
	runner.check(q29.reward_passive_points == 1 and q29.reward_items == PackedStringArray(["unique_architects_plumb"]),
		"Q29: a passive point and the Architect's Plumb")
	var s6: QuestDefinition = DB.quests[SIDE]
	runner.check(not s6.reward_items.is_empty() and s6.reward_gems == PackedStringArray(["wandering_rift"])
		and s6.reward_rare_items == PackedStringArray(["leather_belt"]), "S6: shards, a support gem, a rare belt")
	# XP: 1.15 × Region V's progression
	for i in MAIN.size():
		var x: float = DB.quests[MAIN[i]].reward_xp
		var r5: float = DB.quests[R5[i]].reward_xp
		runner.check(x >= r5 * 1.1 and x <= r5 * 1.2, "%s xp %.0f ≈ 1.15 × %.0f" % [MAIN[i], x, r5])
	var s5x: float = DB.quests["s5_what_was_forgotten"].reward_xp
	runner.check(s6.reward_xp >= s5x * 1.1 and s6.reward_xp <= s5x * 1.2, "S6 xp ≈ 1.15 × S5")


func test_rift_chain_q25_to_q29() -> void:
	await _begin()
	GameState.set_flag("nameless_archivist_defeated")
	runner.check(QuestManager.status("q25_where_the_sky_broke") == "available", "Q25 offered after the Archivist")
	runner.check(QuestManager.npc_topics("maren").has({"quest": "q25_where_the_sky_broke", "role": "offer"}), "Maren offers Q25")
	QuestManager.accept("q25_where_the_sky_broke")
	EventBus.area_entered.emit("meridian_watch")
	runner.check(QuestManager.status("q25_where_the_sky_broke") == "active", "Sabeth still to meet")
	QuestManager.notify_talk("sabeth")
	runner.check(QuestManager.status("q25_where_the_sky_broke") == "ready", "Meridian Watch and Sabeth complete Q25")
	runner.check(QuestManager.npc_topics("sabeth").has({"quest": "q25_where_the_sky_broke", "role": "turn_in"}), "Sabeth takes Q25")
	var flasks := GameState.inventory.count_of("life_flask")
	QuestManager.turn_in("q25_where_the_sky_broke")
	runner.check(GameState.inventory.count_of("life_flask") == flasks + 1, "Q25 pays a flask")
	runner.check(QuestManager.status("q26_the_unmooring") == "available" and QuestManager.status(SIDE) == "available",
		"Q25 opens Q26 (Sabeth) and S6 (Corwen)")
	# Q26: the Unmooring
	QuestManager.accept("q26_the_unmooring")
	EventBus.area_entered.emit("shattered_approach")
	GameState.set_flag("shattered_approach_unmooring")
	runner.check(QuestManager.status("q26_the_unmooring") == "active", "the anchor still undriven")
	GameState.set_flag("shattered_approach_anchor")
	runner.check(QuestManager.status("q26_the_unmooring") == "ready", "the Unmooring survived and the anchor driven")
	var shards := GameState.inventory.count_of("ash_shard")
	QuestManager.turn_in("q26_the_unmooring")
	runner.check(GameState.inventory.count_of("ash_shard") >= shards + 4, "Q26 pays ash shards")
	runner.check(QuestManager.status("q27_chain_the_isles") == "available" and QuestManager.status("q28_the_upside_down_stair") == "available",
		"Q26 opens Q27 and Q28")
	runner.check(QuestManager.status("q29_the_architect") == "locked", "Q29 waits for both")
	# Q27: an anchor driven before the quest still counts
	GameState.set_flag("drifting_isles_anchor_east")
	QuestManager.accept("q27_chain_the_isles")
	QuestManager.accept("q28_the_upside_down_stair")
	GameState.set_flag("drifting_isles_anchor_north")
	GameState.set_flag("drifting_isles_anchor_west")
	GameState.set_flag("drifting_isles_kessra_defeated")
	runner.check(QuestManager.status("q27_chain_the_isles") == "active", "Q27 still needs the Lodestone")
	GameState.give_quest_item("lodestone")
	runner.check(QuestManager.status("q27_chain_the_isles") == "ready", "three anchors, Kessra and the Lodestone complete Q27")
	var points := GameState.passive_points - GameState.level
	QuestManager.turn_in("q27_chain_the_isles")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q27 grants a passive point")
	runner.check(QuestManager.status("q29_the_architect") == "locked", "Q29 still waits for the Star-Chart")
	# Q28: the Inverted Spire and the Bound Orbit
	EventBus.area_entered.emit("inverted_spire")
	GameState.set_flag("vharos_defeated")
	runner.check(QuestManager.status("q28_the_upside_down_stair") == "active", "Q28 still needs the Star-Chart")
	GameState.give_quest_item("star_chart")
	runner.check(QuestManager.status("q28_the_upside_down_stair") == "ready", "the Spire, Vharos and the Star-Chart complete Q28")
	runner.check(QuestManager.turn_in("q28_the_upside_down_stair"), "Q28 handed in")
	runner.check(QuestManager.status("q29_the_architect") == "available", "Q27 + Q28 open Q29")
	# Q29: the Architect
	QuestManager.accept("q29_the_architect")
	EventBus.area_entered.emit("void_heart")
	runner.check(QuestManager.status("q29_the_architect") == "active", "the Architect still builds")
	EventBus.boss_defeated.emit("void_architect")
	runner.check(QuestManager.status("q29_the_architect") == "ready", "the Architect's defeat completes Q29")
	runner.check(QuestManager.reward_lines("q29_the_architect").has("The Architect's Plumb"), "Q29 lists the Architect's Plumb")
	QuestManager.turn_in("q29_the_architect")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q29 grants a passive point")
	runner.check(_has_item("unique_architects_plumb"), "Q29 rewards the Architect's Plumb")
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in MAIN:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_gating() -> void:
	await _begin()
	_force({"q24_the_nameless": "active", "q25_where_the_sky_broke": "locked"})
	runner.check(QuestManager.status("q25_where_the_sky_broke") == "locked", "no Q25 before the Archivist falls")
	_force({"q24_the_nameless": "done", "q25_where_the_sky_broke": "done", "q26_the_unmooring": "done", "q27_chain_the_isles": "done"})
	runner.check(QuestManager.status("q29_the_architect") == "locked", "Q27 alone does not open Q29")
	_force({"q27_chain_the_isles": "active", "q28_the_upside_down_stair": "done", "q29_the_architect": "locked"})
	runner.check(QuestManager.status("q29_the_architect") == "locked", "Q28 alone does not open Q29")
	await _cleanup()


func test_s6_broken_links() -> void:
	await _begin()
	_force({"q25_where_the_sky_broke": "done"})
	runner.check(QuestManager.npc_topics("corwen").has({"quest": SIDE, "role": "offer"}), "Corwen offers S6")
	var lines := str(QuestManager.reward_lines(SIDE))
	runner.check(lines.contains("Support gem: Wandering Rift") and lines.contains("Rare Leather Belt") and lines.contains("Shard"),
		"S6 lists shards, a support gem and a rare belt %s" % lines)
	GameState.set_flag("shattered_approach_link")  # found before the quest: still counts
	QuestManager.accept(SIDE)
	GameState.set_flag("drifting_isles_link")
	runner.check(QuestManager.status(SIDE) == "active", "two links are not all three")
	GameState.set_flag("inverted_spire_link")
	runner.check(QuestManager.status(SIDE) == "ready", "three links complete S6")
	var gems := GameState.inventory.count_of("support_wandering_rift")
	runner.check(QuestManager.turn_in(SIDE), "S6 handed in to Corwen")
	runner.check(GameState.inventory.count_of("support_wandering_rift") == gems + 1, "S6 grants the Wandering Rift gem")
	var rare := false
	for it in GameState.inventory.all_items():
		var ii := it as ItemInstance
		rare = rare or (ii.base_id == "leather_belt" and ii.rarity == ItemInstance.Rarity.RARE and not ii.affixes.is_empty())
	runner.check(rare, "S6 grants a rare belt with properties")
	runner.check(GameState.inventory.count_of("shard_fortune") >= 3, "S6 pays shards (the plan's gold)")
	await _cleanup()


## RiftArea.link_chest: the ledge's chest (and only it) sets the link flag when opened.
func test_link_chest_sets_flag() -> void:
	await _begin()
	var a := StubArea.new()
	a.area_id = "inverted_spire"
	a.area_level = 28
	runner.add_child(a)
	_nodes.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	var ledge := a.chest(RiftArea.screen(SPIRE.LINK_CHEST) + Vector3(0.6, 0, 0.3))
	var other := a.chest(RiftArea.screen(SPIRE.LINK_CHEST + Vector2(12, 0)))
	a.layout_result = {"points": [other, ledge]}
	runner.check(a.link_chest(SPIRE.LINK_FLAG, SPIRE.LINK_CHEST) == ledge, "the chest on the ledge holds the link")
	runner.check(a.link_chest(SPIRE.LINK_FLAG, Vector2(200, 200)) == null, "no chest far from the point")
	var p := Node3D.new()
	other.interact(p)
	runner.check(not GameState.has_flag(SPIRE.LINK_FLAG), "another chest holds no link")
	ledge.interact(p)
	runner.check(GameState.has_flag(SPIRE.LINK_FLAG), "opening the ledge's chest recovers the link")
	p.free()
	await _cleanup()


func test_q28_teaches_starcast() -> void:
	await _begin()
	var r := DB.recipe("smith_starcast")
	runner.check(r != null and r.locked and r.operation == "improve" and r.min_rarity == 2 and r.level_step == 18,
		"Starcast is a locked +18 recipe")
	if r == null:
		await _cleanup()
		return
	runner.check(not CraftingService.recipes("smithy").has(r), "the smithy does not offer it yet")
	_force({"q25_where_the_sky_broke": "done", "q26_the_unmooring": "done", "q28_the_upside_down_stair": "ready"})
	runner.check(QuestManager.reward_lines("q28_the_upside_down_stair").has("Smithy recipe: Starcast"), "Q28 lists the recipe")
	runner.check(QuestManager.turn_in("q28_the_upside_down_stair"), "Q28 handed in")
	runner.check(CraftingService.recipes("smithy").has(r), "Q28 teaches Starcast")
	var it := ItemInstance.create("iron_cap", 5, ItemInstance.Rarity.RARE)
	var lvl := it.item_level
	var frag := ItemInstance.create("primal_fragment", 1)
	frag.quantity = 3
	GameState.inventory.add(frag)
	var core := ItemInstance.create("elemental_core", 1)
	core.quantity = 3
	GameState.inventory.add(core)
	runner.check(CraftingService.craft(r, it, GameState.inventory, RandomNumberGenerator.new()) and it.item_level == lvl + 18,
		"Starcast: +18 item levels")
	await _cleanup()


func test_npc_lines() -> void:
	await _begin()
	var maren = DB.npc("maren")
	var sabeth = DB.npc("sabeth")
	var corwen = DB.npc("corwen")
	runner.check(maren != null and sabeth != null and corwen != null, "the three NPCs")
	if maren == null or sabeth == null or corwen == null:
		await _cleanup()
		return
	var o: Dictionary = maren.quest_lines.get("q25_where_the_sky_broke", {})
	runner.check(str(o.get("offer", "")).contains("Meridian") and str(o.get("done", "")) != "", "Maren offers Q25 and says farewell")
	for qid in MAIN:
		runner.check(sabeth.quest_lines.has(qid), "Sabeth has lines for %s" % qid)
	for qid in MAIN.slice(1):
		var l: Dictionary = sabeth.quest_lines.get(qid, {})
		for role in ["offer", "accepted", "active", "turn_in", "done"]:
			runner.check(str(l.get(role, "")) != "", "Sabeth %s: %s line" % [qid, role])
	runner.check(str(sabeth.quest_lines["q25_where_the_sky_broke"].get("turn_in", "")) != "", "Sabeth greets the traveller (Q25 hand-in)")
	var m: Dictionary = corwen.quest_lines.get(SIDE, {})
	for role in ["offer", "accepted", "active", "turn_in", "done"]:
		runner.check(str(m.get(role, "")) != "", "Corwen's S6 %s line" % role)
	runner.check(not sabeth.current_greeting().contains("frame is coming down"), "Sabeth's usual greeting before the boss")
	GameState.set_flag("vharos_defeated")
	runner.check(sabeth.current_greeting().contains("orrery"), "Sabeth after Vharos")
	GameState.set_flag("void_architect_defeated")
	runner.check(sabeth.current_greeting().contains("frame is coming down"), "Sabeth after the Architect")
	runner.check(corwen.current_greeting().contains("never ours"), "Corwen after the Architect")
	await _cleanup()


# ----------------------------------------------------------------- the region's uniques
func _arena() -> Player:
	GameState.level = 29
	GameState.inventory.character_level = 29
	_root = Node3D.new()
	runner.add_child(_root)
	var p := Player.new()
	_root.add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	return p


func _enemy(pos: Vector3, id := "voidspawn") -> Enemy:
	var e := Enemy.create(DB.enemy(id), 28)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _equip(id: String) -> void:
	var it := ItemInstance.create(id, 29)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "equip %s" % id)
	LegendaryEffects.refresh_worn()


func test_region_uniques_data() -> void:
	var want := {"unique_architects_plumb": ["amulet", "architects_plumb"], "unique_meridian": ["weapon", "meridian"],
		"unique_bound_orbit": ["ring", "orbit_shards"]}
	for id in want:
		var b := DB.item(id)
		runner.check(b != null and b.tags.has("unique") and b.slot == want[id][0] and b.legendary_effects.has(want[id][1]),
			"%s: a %s with %s" % [id, want[id][0], want[id][1]])
		runner.check(ResourceLoader.exists("res://assets/ui/icons/items/%s.png" % id), "%s has an icon" % id)
	var plumb := DB.item("unique_architects_plumb")
	runner.check(plumb != null and plumb.base_stats.get("res_chaos", 0.0) > 0.0 and plumb.base_stats.get("life", 0.0) > 0.0,
		"the Plumb adds chaos resistance and life")
	var staff := DB.item("unique_meridian")
	runner.check(staff != null and staff.item_class == "staff" and staff.tags.has("caster_weapon")
		and staff.base_stats.get("damage_chaos", 0.0) > 0.0 and staff.base_stats.get("damage_spell", 0.0) > 0.0,
		"Meridian is a caster's staff with chaos spell damage")
	var ring := DB.item("unique_bound_orbit")
	runner.check(ring != null and ring.item_class == "ring" and ring.base_stats.get("attack_speed", 0.0) > 0.0,
		"Bound Orbit adds attack speed")
	runner.check(staff.boss_drop == "void_architect" and ring.boss_drop == "vharos"
		and is_equal_approx(staff.boss_drop_chance, 0.2) and is_equal_approx(ring.boss_drop_chance, 0.2),
		"Meridian is the Architect's rare drop, Bound Orbit Vharos's (20 %)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var hits := 0
	for i in 400:
		if LootGenerator.boss_uniques("vharos", rng).has("unique_bound_orbit"):
			hits += 1
	runner.check(hits > 40 and hits < 130, "Bound Orbit drops rarely (%d/400)" % hits)
	var other := 0
	for i in 50:
		other += LootGenerator.boss_uniques("nameless_archivist", rng).filter(func(x): return x in want).size()
	runner.check(other == 0, "other bosses do not drop them")
	for eid in ["architects_plumb", "meridian", "orbit_shards"]:
		runner.check(LegendaryEffects.EFFECTS.has(eid), "effect %s described" % eid)


func test_architects_plumb() -> void:
	await _begin()
	var p := _arena()
	var foe := _enemy(Vector3(3, 0, 0))
	await _frames(2)
	var pc := p.combatant
	runner.check(not LegendaryEffects.well_fast(pc), "without the Plumb wells pull you")
	var h := HitData.new()
	h.source = foe.combatant
	h.damage = {"physical": 5.0}
	h.can_be_evaded = false  # not an attack: a warden's shield would block it
	var w0 := LegendaryEffects.plumb_wells
	DamageService.apply_hit(h, pc)
	runner.check(LegendaryEffects.plumb_wells == w0, "no well without the Plumb")
	_equip("unique_architects_plumb")
	await _frames(1)
	runner.check(LegendaryEffects.well_fast(pc), "its wearer is not pulled by gravity wells")
	runner.check(not LegendaryEffects.well_fast(foe.combatant), "an enemy still is")
	LegendaryEffects.plumb_ready_at = 0.0
	DamageService.apply_hit(h, pc)
	runner.check(LegendaryEffects.plumb_wells == w0 + 1, "a hit taken opens a void well")
	var zone: ReactionZone = null
	for n in runner.get_tree().root.find_children("*", "ReactionZone", true, false):
		if (n as ReactionZone).reaction != null and (n as ReactionZone).reaction.reaction_id == "architects_plumb_well":
			zone = n
	runner.check(zone != null and zone.global_position.distance_to(foe.global_position) < 0.1
		and zone.reaction.damage_type == "chaos" and zone.source == pc, "at the attacker's feet, chaos, the wearer's")
	if zone != null:
		var life := foe.combatant.life
		zone.step(0.01)
		runner.check(foe.combatant.life < life, "the well hurts the attacker (%.1f → %.1f)" % [life, foe.combatant.life])
		var mine := pc.life
		zone.step(0.6)
		runner.check(pc.life >= mine, "and never the wearer")
	DamageService.apply_hit(h, pc)
	runner.check(LegendaryEffects.plumb_wells == w0 + 1, "the next hit within 8 s opens nothing")
	GameState.inventory.unequip("amulet")
	if zone != null:
		zone.queue_free()
	await _cleanup()


func test_plumb_stands_fast_in_a_well() -> void:
	await _begin()
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 28
	runner.add_child(a)
	_nodes.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var h := a.hazard(Vector3.ZERO, Vector2(10, 10), true, "", 0.0, "gravity_well")
	h.set_physics_process(false)
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = a.to_global(Vector3(4, 0.05, 0))
	await _frames(1)
	GameState.level = 29
	GameState.inventory.character_level = 29
	var it := ItemInstance.create("unique_architects_plumb", 29)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "the Plumb worn")
	LegendaryEffects.refresh_worn()
	var p0 := p.global_position
	for i in 10:
		h.carry_all(0.1)
	runner.check(p.global_position.distance_to(p0) < 0.01, "the Plumb's wearer is not drawn in")
	GameState.inventory.unequip("amulet")
	for i in 10:
		h.carry_all(0.1)
	runner.check(Vector3(p.global_position.x, 0, p.global_position.z).length() < 3.6, "without it the well pulls again")
	await _cleanup()


func test_meridian_curves_projectiles() -> void:
	await _begin()
	_arena()
	_enemy(Vector3(0, 0, 5))
	await _frames(2)
	var plain := Projectile.spawn(_root, Vector3(-6, 1.2, 0), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	plain.set_physics_process(false)
	for i in 4:
		plain._physics_process(0.1)
	runner.check(absf(plain.global_position.z) < 0.01, "without Meridian a bolt flies straight")
	plain.queue_free()
	_equip("unique_meridian")
	var bolt := Projectile.spawn(_root, Vector3(-6, 1.2, 0), Vector3.RIGHT, 10.0, 40.0, "enemy", Color.WHITE, Callable())
	var foes := Projectile.spawn(_root, Vector3(-6, 1.2, 0), Vector3.RIGHT, 10.0, 40.0, "player", Color.WHITE, Callable())
	bolt.set_physics_process(false)
	foes.set_physics_process(false)
	var b0 := LegendaryEffects.meridian_bends
	for i in 4:
		bolt._physics_process(0.1)
		foes._physics_process(0.1)
	runner.check(LegendaryEffects.meridian_bends > b0 and bolt.direction.z > 0.05,
		"a bolt curves towards the nearest enemy (%s)" % str(bolt.direction))
	runner.check(bolt.global_position.z > 0.2, "and its path bends (%.2f m)" % bolt.global_position.z)
	runner.check(absf(foes.global_position.z) < 0.01, "enemy projectiles are not bent")
	bolt.queue_free()
	foes.queue_free()
	GameState.inventory.unequip("weapon")
	await _cleanup()


func test_orbit_shards() -> void:
	await _begin()
	var p := _arena()
	var touched := _enemy(Vector3(2.0, 0, 0))
	var far := _enemy(Vector3(9, 0, 0))
	await _frames(2)
	for e in [touched, far]:
		e.combatant.stats.set_source("test_orbit_tank", {"life": 100000.0})
		e.combatant.life = e.combatant.max_life()
	LegendaryEffects.refresh_worn()
	runner.check(not LegendaryEffects.active("orbit_shards"), "no shards without Bound Orbit")
	_equip("unique_bound_orbit")
	var s0 := LegendaryEffects.orbit_strikes
	var life := touched.combatant.life
	LegendaryEffects.orbit_angle = 0.0  # the first shard over the enemy at +x
	LegendaryEffects._orbit_next.clear()
	runner.check(LegendaryEffects.orbit_step(0.0) >= 1, "a shard strikes the enemy it touches")
	runner.check(touched.combatant.life < life and LegendaryEffects.orbit_strikes > s0,
		"for physical damage (%.1f → %.1f)" % [life, touched.combatant.life])
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()), "an enemy beyond the orbit is untouched")
	var mid := touched.combatant.life
	LegendaryEffects.orbit_angle = 0.0
	LegendaryEffects.orbit_step(0.0)
	runner.check(is_equal_approx(touched.combatant.life, mid), "not again within 0.6 s")
	var view := p.get_node_or_null("OrbitShards")
	runner.check(view != null and view.get_child_count() == LegendaryEffects.ORBIT_COUNT, "three shards circle the wearer")
	for slot in ["ring_l", "ring_r"]:
		var worn = GameState.inventory.equipment.get(slot)
		if worn != null and (worn as ItemInstance).base_id == "unique_bound_orbit":
			GameState.inventory.unequip(slot)
	await _cleanup()
