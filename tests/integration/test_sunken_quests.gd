extends RefCounted
## FP-10h: the Sunken Crown chain Q10–Q14 and the side quest S3 (REGION_SUNKEN_CROWN.md §6).
## - Q10 from Grovekeeper Seren after the Mother, handed in to Tide-Reader Oriel at Saltmere;
## - Q11–Q14 from Oriel through the region's objectives (event, interact, item, kill_boss, enter); Q12 and Q13
##   both follow Q11 and Q14 waits for both;
## - rewards: Q10 flasks, Q11 shards, Q12 a passive point, Q13 the Pearlforge recipe, Q14 a passive point and
##   the Tidebound Diadem; S3 (Old Tamsin) shards, the Tidal Infusion support gem and a rare ring;
## - the NPC lines (Seren's offer and farewell, Oriel's chain, Tamsin's S3) and greetings;
## - the region's uniques: the Diadem (tidebound), Undertow (undertow, the Emperor's rare drop) and
##   Vaultwarden's Bulwark (coral_ward, Corallith's rare drop).
## The Pearl Seal and the Tide Archive are built by the parallel FP-10f block: asserts that need them are
## skipped while they do not exist on this branch.

const SLOT := 97
const FLAGS := ["causeway_turning_tide", "causeway_culverts_sealed", "coral_sluice_west", "coral_sluice_north",
	"coral_sluice_east", "coral_thessane_defeated", "archive_obelisk_a", "archive_obelisk_b", "corallith_defeated",
	"causeway_vault", "coral_vault", "archive_vault", "thornheart_defeated", "drowned_emperor_defeated"]
const MAIN := ["q10_coast_road", "q11_turning_tide", "q12_sluice_and_sigil", "q13_pearl_vaults", "q14_drowned_emperor"]

var runner
var _prev_slot := 0
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _seal_exists() -> bool:
	return DB.quest_items.has("pearl_seal")


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Sunken")
	QuestManager.reset()
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"]:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func _cleanup() -> void:
	for f in FLAGS:
		GameState.set_flag(f, false)
	GameState.take_quest_item("tide_sigil")
	if _seal_exists():
		GameState.take_quest_item("pearl_seal")
	GameState.set_flag(CraftingService.unlock_flag("smith_pearlforge"), false)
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
	for qid in MAIN + ["s3_what_the_sea_kept"]:
		runner.check(DB.quests.has(qid), "quest %s exists" % qid)
	if not DB.quests.has("q14_drowned_emperor"):
		return
	var q10: QuestDefinition = DB.quests["q10_coast_road"]
	runner.check(q10.giver == "seren" and q10.turn_in == "oriel" and q10.prerequisites == PackedStringArray(["q9_thornheart"]),
		"Q10: Seren after the Mother, handed in to Oriel")
	var targets := {}
	for qid in MAIN + ["s3_what_the_sea_kept"]:
		var q: QuestDefinition = DB.quests[qid]
		runner.check(q.kind == ("side" if qid.begins_with("s") else "main"), "%s kind" % qid)
		if qid != "q10_coast_road":
			runner.check(q.giver == ("tamsin" if qid.begins_with("s") else "oriel") and q.turn_in == q.giver,
				"%s given and taken back by %s" % [qid, q.giver])
		for o in q.objectives:
			targets["%s:%s" % [o["type"], o["target"]]] = qid
	for want in ["enter:saltmere", "talk:oriel", "enter:causeway", "event:causeway_turning_tide",
			"interact:causeway_culverts_sealed", "interact:coral_sluice_west", "interact:coral_sluice_north",
			"interact:coral_sluice_east", "event:coral_thessane_defeated", "item:tide_sigil", "enter:tide_archive",
			"interact:archive_obelisk_a", "interact:archive_obelisk_b", "event:corallith_defeated", "item:pearl_seal",
			"enter:crown_sanctum", "kill_boss:drowned_emperor", "interact:causeway_vault", "interact:coral_vault",
			"interact:archive_vault"]:
		runner.check(targets.has(want), "an objective %s" % want)
	runner.check(DB.quests["q12_sluice_and_sigil"].prerequisites == PackedStringArray(["q11_turning_tide"])
		and DB.quests["q13_pearl_vaults"].prerequisites == PackedStringArray(["q11_turning_tide"]), "Q12 and Q13 follow Q11")
	runner.check(DB.quests["q14_drowned_emperor"].prerequisites == PackedStringArray(["q12_sluice_and_sigil", "q13_pearl_vaults"]),
		"Q14 needs both keys")
	runner.check(DB.quests["s3_what_the_sea_kept"].prerequisites == PackedStringArray(["q10_coast_road"]), "S3 opens at Saltmere")
	# rewards per §6
	runner.check(Array(q10.reward_items).has("life_flask") and q10.reward_xp > 0.0, "Q10: xp and a flask")
	runner.check(DB.quests["q11_turning_tide"].reward_items.has("ash_shard"), "Q11: ash shards")
	runner.check(DB.quests["q12_sluice_and_sigil"].reward_passive_points == 1, "Q12: a passive point")
	runner.check(DB.quests["q13_pearl_vaults"].reward_recipes == PackedStringArray(["smith_pearlforge"]), "Q13: a recipe")
	var q14: QuestDefinition = DB.quests["q14_drowned_emperor"]
	runner.check(q14.reward_passive_points == 1 and q14.reward_items == PackedStringArray(["unique_tidebound_diadem"]),
		"Q14: a passive point and the Tidebound Diadem")
	var s3: QuestDefinition = DB.quests["s3_what_the_sea_kept"]
	runner.check(not s3.reward_items.is_empty() and s3.reward_gems.size() == 1 and s3.reward_rare_items == PackedStringArray(["gold_ring"]),
		"S3: shards, a support gem, a rare ring")


func test_sunken_chain_q10_to_q14() -> void:
	await _begin()
	runner.check(QuestManager.status("q10_coast_road") == "available", "Q10 offered after the Mother")
	runner.check(QuestManager.npc_topics("seren").has({"quest": "q10_coast_road", "role": "offer"}), "Seren offers Q10")
	QuestManager.accept("q10_coast_road")
	EventBus.area_entered.emit("saltmere")
	runner.check(QuestManager.status("q10_coast_road") == "active", "Oriel still to meet")
	QuestManager.notify_talk("oriel")
	runner.check(QuestManager.status("q10_coast_road") == "ready", "Saltmere and Oriel complete Q10")
	runner.check(QuestManager.npc_topics("oriel").has({"quest": "q10_coast_road", "role": "turn_in"}), "Oriel takes Q10")
	var flasks := GameState.inventory.count_of("life_flask")
	QuestManager.turn_in("q10_coast_road")
	runner.check(GameState.inventory.count_of("life_flask") == flasks + 1, "Q10 pays a flask")
	runner.check(QuestManager.status("q11_turning_tide") == "available" and QuestManager.status("s3_what_the_sea_kept") == "available",
		"Q10 opens Q11 (Oriel) and S3 (Tamsin)")
	runner.check(QuestManager.npc_topics("oriel").has({"quest": "q11_turning_tide", "role": "offer"}), "Oriel offers Q11")
	# Q11: the Turning Tide
	QuestManager.accept("q11_turning_tide")
	EventBus.area_entered.emit("causeway")
	GameState.set_flag("causeway_turning_tide")
	runner.check(QuestManager.status("q11_turning_tide") == "active", "the culverts still to seal")
	GameState.set_flag("causeway_culverts_sealed")
	runner.check(QuestManager.status("q11_turning_tide") == "ready", "the tide survived and the culverts sealed")
	var shards := GameState.inventory.count_of("ash_shard")
	QuestManager.turn_in("q11_turning_tide")
	runner.check(GameState.inventory.count_of("ash_shard") >= shards + 3, "Q11 pays ash shards")
	runner.check(QuestManager.status("q12_sluice_and_sigil") == "available" and QuestManager.status("q13_pearl_vaults") == "available",
		"Q11 opens Q12 and Q13")
	runner.check(QuestManager.status("q14_drowned_emperor") == "locked", "Q14 waits for both keys")
	# Q12: a sluice closed before the quest still counts
	GameState.set_flag("coral_sluice_west")
	QuestManager.accept("q12_sluice_and_sigil")
	QuestManager.accept("q13_pearl_vaults")
	GameState.set_flag("coral_sluice_north")
	GameState.set_flag("coral_sluice_east")
	GameState.set_flag("coral_thessane_defeated")
	runner.check(QuestManager.status("q12_sluice_and_sigil") == "active", "Q12 still needs the Sigil")
	GameState.give_quest_item("tide_sigil")
	runner.check(QuestManager.status("q12_sluice_and_sigil") == "ready", "sluices, Thessane and the Sigil complete Q12")
	var points := GameState.passive_points - GameState.level
	QuestManager.turn_in("q12_sluice_and_sigil")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q12 grants a passive point")
	runner.check(QuestManager.status("q14_drowned_emperor") == "locked", "Q14 still waits for the Pearl Seal")
	# Q13: the Pearl Vaults
	EventBus.area_entered.emit("tide_archive")
	GameState.set_flag("archive_obelisk_a")
	GameState.set_flag("archive_obelisk_b")
	GameState.set_flag("corallith_defeated")
	runner.check(QuestManager.status("q13_pearl_vaults") == "active", "Q13 still needs the Seal")
	if _seal_exists():
		GameState.give_quest_item("pearl_seal")
		runner.check(QuestManager.status("q13_pearl_vaults") == "ready", "obelisks, Corallith and the Seal complete Q13")
	else:
		_force({"q13_pearl_vaults": "ready"})  # the Pearl Seal is FP-10f's (vaults block)
	runner.check(QuestManager.turn_in("q13_pearl_vaults"), "Q13 handed in")
	runner.check(QuestManager.status("q14_drowned_emperor") == "available", "Q12 + Q13 open Q14")
	# Q14: the Drowned Emperor
	QuestManager.accept("q14_drowned_emperor")
	EventBus.area_entered.emit("crown_sanctum")
	runner.check(QuestManager.status("q14_drowned_emperor") == "active", "the Emperor still lives")
	EventBus.boss_defeated.emit("drowned_emperor")
	runner.check(QuestManager.status("q14_drowned_emperor") == "ready", "the Emperor's defeat completes Q14")
	runner.check(QuestManager.reward_lines("q14_drowned_emperor").has("The Tidebound Diadem"), "Q14 lists the Diadem")
	QuestManager.turn_in("q14_drowned_emperor")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q14 grants a passive point")
	runner.check(_has_item("unique_tidebound_diadem"), "Q14 rewards the Tidebound Diadem")
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in MAIN:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_gating() -> void:
	await _begin()
	_force({"q9_thornheart": "active", "q10_coast_road": "locked"})
	runner.check(QuestManager.status("q10_coast_road") == "locked", "no Q10 before the Mother falls")
	_force({"q9_thornheart": "done", "q10_coast_road": "done", "q11_turning_tide": "done", "q12_sluice_and_sigil": "done"})
	runner.check(QuestManager.status("q14_drowned_emperor") == "locked", "Q12 alone does not open Q14")
	_force({"q12_sluice_and_sigil": "active", "q13_pearl_vaults": "done", "q14_drowned_emperor": "locked"})
	runner.check(QuestManager.status("q14_drowned_emperor") == "locked", "Q13 alone does not open Q14")
	await _cleanup()


func test_s3_what_the_sea_kept() -> void:
	await _begin()
	_force({"q10_coast_road": "done"})
	runner.check(QuestManager.npc_topics("tamsin").has({"quest": "s3_what_the_sea_kept", "role": "offer"}), "Tamsin offers S3")
	var lines := str(QuestManager.reward_lines("s3_what_the_sea_kept"))
	runner.check(lines.contains("Support gem: Tidal Infusion") and lines.contains("Rare Gold Ring") and lines.contains("Shard"),
		"S3 lists shards, a support gem and a rare ring %s" % lines)
	GameState.set_flag("causeway_vault")  # found before the quest: still counts
	QuestManager.accept("s3_what_the_sea_kept")
	GameState.set_flag("coral_vault")
	runner.check(QuestManager.status("s3_what_the_sea_kept") == "active", "two vaults are not all three")
	GameState.set_flag("archive_vault")
	runner.check(QuestManager.status("s3_what_the_sea_kept") == "ready", "three vaults complete S3")
	var gems := GameState.inventory.count_of("support_tidal_infusion")
	runner.check(QuestManager.turn_in("s3_what_the_sea_kept"), "S3 handed in to Tamsin")
	runner.check(GameState.inventory.count_of("support_tidal_infusion") == gems + 1, "S3 grants the Tidal Infusion gem")
	var rare_ring := false
	for it in GameState.inventory.all_items():
		var ii := it as ItemInstance
		rare_ring = rare_ring or (ii.base_id == "gold_ring" and ii.rarity == ItemInstance.Rarity.RARE and not ii.affixes.is_empty())
	runner.check(rare_ring, "S3 grants a rare gold ring with properties")
	runner.check(GameState.inventory.count_of("shard_fortune") >= 2, "S3 pays shards")
	await _cleanup()


func test_q13_teaches_pearlforge() -> void:
	await _begin()
	var r := DB.recipe("smith_pearlforge")
	runner.check(r != null and r.locked and r.operation == "improve", "Pearlforge is a locked recipe")
	if r == null:
		await _cleanup()
		return
	runner.check(not CraftingService.recipes("smithy").has(r), "the smithy does not offer it yet")
	_force({"q10_coast_road": "done", "q11_turning_tide": "done", "q13_pearl_vaults": "ready"})
	runner.check(QuestManager.reward_lines("q13_pearl_vaults").has("Smithy recipe: Pearlforge"), "Q13 lists the recipe")
	runner.check(QuestManager.turn_in("q13_pearl_vaults"), "Q13 handed in")
	runner.check(CraftingService.recipes("smithy").has(r), "Q13 teaches Pearlforge")
	var it := ItemInstance.create("iron_cap", 5, ItemInstance.Rarity.RARE)
	var lvl := it.item_level
	GameState.inventory.add(ItemInstance.create("primal_fragment", 1))
	var core := ItemInstance.create("elemental_core", 1)
	core.quantity = 2
	GameState.inventory.add(core)
	runner.check(CraftingService.craft(r, it, GameState.inventory, RandomNumberGenerator.new()) and it.item_level == lvl + 9,
		"Pearlforge: +9 item levels")
	await _cleanup()


func test_npc_lines() -> void:
	await _begin()
	var oriel = DB.npc("oriel")
	var seren = DB.npc("seren")
	var tamsin = DB.npc("tamsin")
	runner.check(oriel != null and seren != null and tamsin != null, "the three NPCs")
	if oriel == null or seren == null or tamsin == null:
		await _cleanup()
		return
	for qid in MAIN:
		runner.check(oriel.quest_lines.has(qid), "Oriel has lines for %s" % qid)
	for qid in ["q11_turning_tide", "q12_sluice_and_sigil", "q13_pearl_vaults", "q14_drowned_emperor"]:
		var l: Dictionary = oriel.quest_lines.get(qid, {})
		for role in ["offer", "accepted", "active", "turn_in", "done"]:
			runner.check(str(l.get(role, "")) != "", "Oriel %s: %s line" % [qid, role])
	runner.check(str(oriel.quest_lines["q10_coast_road"].get("turn_in", "")) != "", "Oriel greets the Ash-born (Q10 hand-in)")
	var s: Dictionary = seren.quest_lines.get("q10_coast_road", {})
	runner.check(str(s.get("offer", "")).contains("Saltmere") and str(s.get("done", "")) != "", "Seren offers Q10 and says farewell")
	var t: Dictionary = tamsin.quest_lines.get("s3_what_the_sea_kept", {})
	runner.check(str(t.get("offer", "")) != "" and str(t.get("turn_in", "")) != "", "Tamsin's S3 lines")
	runner.check(not seren.current_greeting().contains("road north is open"), "Seren's usual greeting before the Mother falls")
	GameState.set_flag("thornheart_defeated")
	runner.check(seren.current_greeting().contains("road north is open"), "Seren points north after the Mother")
	GameState.set_flag("drowned_emperor_defeated")
	runner.check(oriel.current_greeting().contains("breathing again"), "Oriel hears the sea breathe after the Emperor")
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


func _enemy(pos: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy("drowned_courtier"), 12)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _equip(id: String) -> void:
	var it := ItemInstance.create(id, 15)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "equip %s" % id)


func test_region_uniques_data() -> void:
	var want := {"unique_tidebound_diadem": ["helmet", "tidebound"], "unique_undertow": ["weapon", "undertow"],
		"unique_vaultwarden_bulwark": ["offhand", "coral_ward"]}
	for id in want:
		var b := DB.item(id)
		runner.check(b != null and b.tags.has("unique") and b.slot == want[id][0] and b.legendary_effects.has(want[id][1]),
			"%s: a %s with %s" % [id, want[id][0], want[id][1]])
		runner.check(ResourceLoader.exists("res://assets/ui/icons/items/%s.png" % id), "%s has an icon" % id)
	var diadem := DB.item("unique_tidebound_diadem")
	runner.check(diadem != null and diadem.base_stats.get("res_cold", 0.0) > 0.0 and diadem.base_stats.get("mana", 0.0) > 0.0,
		"the Diadem adds cold resistance and maximum mana")
	runner.check(DB.item("unique_undertow").boss_drop == "drowned_emperor" and DB.item("unique_vaultwarden_bulwark").boss_drop == "corallith",
		"Undertow is the Emperor's rare drop, the Bulwark Corallith's")
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	var hits := 0
	for i in 400:
		if LootGenerator.boss_uniques("drowned_emperor", rng).has("unique_undertow"):
			hits += 1
	runner.check(hits > 40 and hits < 130, "Undertow drops rarely (%d/400)" % hits)
	var other := 0
	for i in 50:
		other += LootGenerator.boss_uniques("thorn_mother", rng).size()
	runner.check(other == 0, "other bosses do not drop them")
	for eid in ["tidebound", "undertow", "coral_ward"]:
		runner.check(LegendaryEffects.EFFECTS.has(eid), "effect %s described" % eid)


func test_tidebound_diadem() -> void:
	await _begin()
	var p := _arena()
	var e := _enemy(Vector3(20, 0, 0))
	var e2 := _enemy(Vector3(26, 0, 0))
	await _frames(2)
	var pc := p.combatant
	var skill: SkillDefinition = null
	for sid in DB.skills:
		var sk: SkillDefinition = DB.skills[sid]
		if sk.mana_cost_at(1) > 0.0:
			skill = sk
			break
	runner.check(skill != null and p.runner.cost_of(skill, {}) > 0.0, "a skill that costs mana")
	_equip("unique_tidebound_diadem")
	await _frames(1)
	runner.check(LegendaryEffects.stands_fast(pc), "the water cannot carry the wearer")
	var h := HitData.new()
	h.source = pc
	h.damage = {"physical": 100000.0}
	h.can_be_evaded = false
	e.combatant.take_hit(h)
	runner.check(not pc.has_status(LegendaryEffects.TIDE_SURGE_STATUS), "a kill on dry ground: no surge")
	pc.apply_status("wet", -1.0, 2.0)
	e2.combatant.take_hit(h)
	runner.check(pc.has_status(LegendaryEffects.TIDE_SURGE_STATUS), "a kill while standing in water: the tide surges")
	runner.check(skill != null and p.runner.cost_of(skill, {}) == 0.0, "skills cost no mana during the surge")
	pc.status.clear()
	runner.check(skill != null and p.runner.cost_of(skill, {}) > 0.0, "mana costs return")
	await _cleanup()


func test_tidebound_stands_fast_in_a_current() -> void:
	await _begin()
	GameState.level = 20
	GameState.inventory.character_level = 20
	_root = Node3D.new()
	runner.add_child(_root)
	var area := StubLite.new()
	area.area_level = 12
	_root.add_child(area)
	area.props = Node3D.new()
	area.add_child(area.props)
	area.actors = Node3D.new()
	area.add_child(area.actors)
	var p := Player.new()
	area.actors.add_child(p)
	area.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = Vector3(0, 0.05, 2)
	var w := area.hazard(Vector3.ZERO, Vector2(6, 12), false, "", 0.0, "current", 4.0)
	await _frames(2)
	_equip("unique_tidebound_diadem")
	await _frames(1)
	var p0 := p.global_position
	for i in 5:
		w._physics_process(0.1)
	runner.check(p.global_position.distance_to(p0) < 0.01, "the Diadem's wearer stands fast in the current")
	runner.check(p.combatant.has_status("wet"), "but still stands in water (Wet)")
	GameState.inventory.unequip("helmet")
	await _frames(1)
	for i in 5:
		w._physics_process(0.1)
	runner.check(p.global_position.distance_to(p0) > 1.5, "without it the current carries")
	await _cleanup()


class StubLite extends AreaBase:
	func _ready() -> void:
		pass


func test_undertow_chains_between_wet_enemies() -> void:
	await _begin()
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	var b := _enemy(Vector3(23, 0, 0))
	var far := _enemy(Vector3(40, 0, 0))
	await _frames(2)
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"cold": 5.0}
	h.can_be_evaded = false
	var c0 := LegendaryEffects.undertow_chains
	a.combatant.apply_status("wet", -1.0, 30.0)
	b.combatant.apply_status("wet", -1.0, 30.0)
	far.combatant.apply_status("wet", -1.0, 30.0)
	DamageService.apply_hit(h, a.combatant)
	runner.check(LegendaryEffects.undertow_chains == c0, "no chain without Undertow")
	_equip("unique_undertow")
	await _frames(1)
	var lb := b.combatant.life
	var lf := far.combatant.life
	DamageService.apply_hit(h, a.combatant)
	runner.check(LegendaryEffects.undertow_chains == c0 + 1, "a hit on a Wet enemy chains once")
	runner.check(b.combatant.life < lb, "the Wet neighbour takes lightning damage")
	runner.check(is_equal_approx(far.combatant.life, lf), "an enemy beyond 6 m does not")
	b.combatant.status.clear()
	DamageService.apply_hit(h, a.combatant)
	runner.check(LegendaryEffects.undertow_chains == c0 + 1, "no chain when no other enemy is Wet")
	GameState.inventory.unequip("weapon")
	await _cleanup()


func test_coral_ward_on_block() -> void:
	await _begin()
	var p := _arena()
	var e := _enemy(Vector3(20, 0, 0))
	await _frames(2)
	var pc := p.combatant
	pc.stats.set_source("test_coral_noblock", {"block": -1000.0})  # the measured hits must land in full
	var h := HitData.new()
	h.source = e.combatant
	h.damage = {"physical": 40.0}
	h.can_be_evaded = false
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": pc, "hit": h})
	runner.check(not pc.has_status(LegendaryEffects.CORAL_WARD_STATUS), "no ward without the Bulwark")
	_equip("unique_vaultwarden_bulwark")
	await _frames(1)
	pc.life = pc.max_life()
	var plain := DamageService.apply_hit(h, pc)
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": pc, "hit": h})
	runner.check(pc.has_status(LegendaryEffects.CORAL_WARD_STATUS), "a block grows the coral ward")
	runner.check(is_equal_approx(LegendaryEffects.extra_armor(pc), LegendaryEffects.CORAL_WARD_ARMOR), "+300 armour")
	pc.life = pc.max_life()
	var warded := DamageService.apply_hit(h, pc)
	runner.check(warded < plain, "the ward softens physical hits (%.1f < %.1f)" % [warded, plain])
	pc.status.clear()
	runner.check(LegendaryEffects.extra_armor(pc) == 0.0, "the ward fades")
	GameState.inventory.unequip("offhand")
	pc.stats.remove_source("test_coral_noblock")
	await _cleanup()
