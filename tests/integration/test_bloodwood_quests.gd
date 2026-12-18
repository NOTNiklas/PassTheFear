extends RefCounted
## FP-09h: the Bloodwood chain Q5–Q9 and the side quest S2.
## - Q5 from Captain Marr after the Ash King, handed in to Grovekeeper Seren at Thornwatch;
## - Q6–Q9 from Seren through every Region II objective (event, interact, item, kill_boss, enter);
## - Q9 grants a passive point and Thornmother's Embrace; S2 (Old Tamsin) counts sporebloat kills;
## - the whole chain survives a save round trip; the region's uniques exist.

const SLOT := 96
const FLAGS := ["glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north",
	"rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b"]

var runner
var _prev_slot := 0


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Bloodwood")
	QuestManager.reset()
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king"]:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func _cleanup() -> void:
	for f in FLAGS:
		GameState.set_flag(f, false)
	for id in ["heartwood_ember", "thornheart_seed"]:
		GameState.take_quest_item(id)
	QuestManager.reset()
	GameState.save_slot = _prev_slot
	for i in 2:
		await runner.get_tree().physics_frame


func _has_item(base_id: String) -> bool:
	for it in GameState.inventory.all_items():
		if (it as ItemInstance).base_id == base_id:
			return true
	return false


func test_bloodwood_chain_q5_to_q9() -> void:
	await _begin()
	runner.check(QuestManager.status("q5_east_road") == "available", "Q5 offered after the Ash King")
	runner.check(QuestManager.npc_topics("captain_marr").has({"quest": "q5_east_road", "role": "offer"}), "Marr offers Q5")
	QuestManager.accept("q5_east_road")
	EventBus.area_entered.emit("thornwatch")
	QuestManager.notify_talk("seren")
	runner.check(QuestManager.status("q5_east_road") == "ready", "reaching Thornwatch and Seren completes Q5")
	runner.check(QuestManager.npc_topics("seren").has({"quest": "q5_east_road", "role": "turn_in"}), "Seren takes Q5")
	QuestManager.turn_in("q5_east_road")
	runner.check(QuestManager.status("q6_bleeding_glade") == "available" and QuestManager.status("s2_sap_caravan") == "available",
		"Q5 opens Q6 (Seren) and S2 (Tamsin)")
	QuestManager.accept("q6_bleeding_glade")
	EventBus.area_entered.emit("glade")
	GameState.set_flag("glade_bloodbloom_burned")
	runner.check(QuestManager.status("q6_bleeding_glade") == "ready", "the burned Bloodbloom completes Q6")
	QuestManager.turn_in("q6_bleeding_glade")
	runner.check(QuestManager.status("q7_rot_and_lantern") == "available" and QuestManager.status("q8_hollow_root") == "available",
		"Q6 opens Q7 and Q8")
	# world progress before accepting still counts
	GameState.set_flag("rotmire_lantern_west")
	QuestManager.accept("q7_rot_and_lantern")
	QuestManager.accept("q8_hollow_root")
	GameState.set_flag("rotmire_lantern_east")
	GameState.set_flag("rotmire_lantern_north")
	GameState.set_flag("rotmire_matron_defeated")
	runner.check(QuestManager.status("q7_rot_and_lantern") == "active", "Q7 still needs the ember")
	GameState.give_quest_item("heartwood_ember")
	runner.check(QuestManager.status("q7_rot_and_lantern") == "ready", "lanterns, Matron and Ember complete Q7")
	EventBus.area_entered.emit("hollow_root")
	GameState.set_flag("hollow_sac_a")
	GameState.set_flag("hollow_sac_b")
	EventBus.boss_defeated.emit("gnarlmaw")
	GameState.give_quest_item("thornheart_seed")
	runner.check(QuestManager.status("q8_hollow_root") == "ready", "sacs, Gnarlmaw and the Seed complete Q8")
	runner.check(QuestManager.status("q9_thornheart") == "locked", "Q9 waits for both hand-ins")
	var points := GameState.passive_points - GameState.level
	QuestManager.turn_in("q7_rot_and_lantern")
	QuestManager.turn_in("q8_hollow_root")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q7 grants a passive point")
	runner.check(QuestManager.status("q9_thornheart") == "available", "Q7 + Q8 open Q9")
	QuestManager.accept("q9_thornheart")
	EventBus.area_entered.emit("thornheart")
	EventBus.boss_defeated.emit("thorn_mother")
	runner.check(QuestManager.status("q9_thornheart") == "ready", "the Mother's death completes Q9")
	QuestManager.turn_in("q9_thornheart")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q9 grants a passive point")
	runner.check(_has_item("unique_thornmother_embrace"), "Q9 rewards Thornmother's Embrace")
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in ["q5_east_road", "q6_bleeding_glade", "q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"]:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_s2_sap_for_the_caravan() -> void:
	await _begin()
	var done := QuestManager.to_dict()
	done["q5_east_road"] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	runner.check(QuestManager.npc_topics("tamsin").has({"quest": "s2_sap_caravan", "role": "offer"}), "Tamsin offers S2")
	QuestManager.accept("s2_sap_caravan")
	for i in 4:
		EventBus.enemy_killed.emit("sporebloat", Vector3.ZERO, 10.0, false)
	EventBus.enemy_killed.emit("thornling", Vector3.ZERO, 10.0, false)
	runner.check(QuestManager.status("s2_sap_caravan") == "active", "four sporebloats are not enough")
	EventBus.enemy_killed.emit("sporebloat", Vector3.ZERO, 10.0, false)
	runner.check(QuestManager.status("s2_sap_caravan") == "ready", "five sporebloats complete S2")
	runner.check(QuestManager.turn_in("s2_sap_caravan"), "S2 handed in to Tamsin")
	await _cleanup()


func test_region_uniques() -> void:
	var embrace := DB.item("unique_thornmother_embrace")
	var axe := DB.item("unique_rootsplitter")
	runner.check(embrace != null and embrace.slot == "body" and embrace.tags.has("unique"), "Thornmother's Embrace")
	runner.check(axe != null and axe.tags.has("two_hand") and axe.tags.has("unique") and axe.drop_level <= 10,
		"Rootsplitter drops in the Bloodwood")
	for npc in ["captain_marr", "seren", "tamsin"]:
		var n = DB.npc(npc)
		runner.check(n != null, "npc " + npc)
