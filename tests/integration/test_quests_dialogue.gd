extends RefCounted
## VS-03 quests, NPCs and dialogue:
## - the Ashmark main chain Q1–Q4 through its givers and turn-ins, with every objective type the region
##   uses (enter, interact, event, kill_boss, item) and the rewards (passive points, the unique);
## - world progress made before a quest is accepted still counts (no soft lock when the player runs
##   ahead of the story);
## - the S1 decision: both choices, their flags, rewards, Brother Caddoc's fate (absent from the camp)
##   and the greetings that follow;
## - the dialogue panel: flag greetings, topics, dialogue nodes, options that set flags, choices on
##   the hand-in.

const SLOT := 95
const FLAGS := ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
	"ramparts_captain_1", "ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit", "ash_king_defeated",
	"s1_relic_returned", "s1_relic_kept", "vs03_test_flag"]

var runner
var _nodes: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Questing")
	QuestManager.reset()


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for f in FLAGS:
		GameState.set_flag(f, false)
	QuestManager.reset()
	GameState.save_slot = _prev_slot
	for i in 2:
		await runner.get_tree().physics_frame


func _panel(npc_id: String) -> DialoguePanel:
	var dlg := DialoguePanel.new()
	runner.add_child(dlg)
	_nodes.append(dlg)
	dlg.open(npc_id)
	return dlg


func _has_item(base_id: String) -> bool:
	for it in GameState.inventory.all_items():
		if (it as ItemInstance).base_id == base_id:
			return true
	return false


func test_ashmark_main_chain_q1_to_q4() -> void:
	await _begin()
	runner.check(QuestManager.status("q1_smoke") == "available", "Q1 offered from the start")
	runner.check(QuestManager.status("q2_deep") == "locked" and QuestManager.status("q4_ash_king") == "locked",
		"Q2 and Q4 locked at first")
	var marr := _panel("captain_marr")
	runner.check(marr.show_home().has("[!] Smoke over Hollowbrook"), "Marr offers Q1")
	marr.show_offer("q1_smoke")
	marr.accept("q1_smoke")
	runner.check(QuestManager.status("q1_smoke") == "active", "Q1 accepted through the dialogue")
	EventBus.area_entered.emit("fields")
	GameState.set_flag("fields_bell_rung")
	runner.check(QuestManager.status("q1_smoke") == "active", "Q1 still needs the waves")
	GameState.set_flag("warning_bell")
	runner.check(QuestManager.status("q1_smoke") == "ready", "enter + interact + event complete Q1")
	runner.check(marr.show_home().has("[?] Smoke over Hollowbrook"), "Marr takes Q1 back")
	marr.complete("q1_smoke")
	runner.check(QuestManager.is_done("q1_smoke"), "Q1 handed in")
	runner.check(QuestManager.status("q2_deep") == "available" and QuestManager.status("q3_ramparts") == "available",
		"Q1 opens Q2 (Hesk) and Q3 (Marr)")
	runner.check(QuestManager.npc_topics("hesk").has({"quest": "q2_deep", "role": "offer"}), "Hesk offers Q2")
	runner.check(QuestManager.accept("q2_deep") and QuestManager.accept("q3_ramparts"), "Q2 and Q3 accepted")
	EventBus.area_entered.emit("mines")
	GameState.set_flag("mines_lever_a")
	GameState.set_flag("mines_lever_b")
	EventBus.boss_defeated.emit("slag_overseer")
	runner.check(QuestManager.status("q2_deep") == "active", "Q2 still needs the Sigil")
	GameState.give_quest_item("keep_sigil")
	runner.check(QuestManager.status("q2_deep") == "ready", "levers, boss and Sigil complete Q2")
	for i in 3:
		GameState.set_flag("ramparts_captain_%d" % (i + 1))
	GameState.set_flag("ramparts_beacon_lit")
	runner.check(QuestManager.status("q3_ramparts") == "ready", "three captains and the beacon complete Q3")
	# a level-up grants a point too: count the quest's points apart from the levels the XP buys
	var points := GameState.passive_points - GameState.level
	runner.check(QuestManager.turn_in("q2_deep") and QuestManager.turn_in("q3_ramparts"), "Q2 and Q3 handed in")
	runner.check(GameState.passive_points - GameState.level == points + 1, "Q3 grants a passive point")
	runner.check(GameState.has_quest_item("keep_sigil"), "the Sigil stays in the quest bag (it opens the gate)")
	runner.check(QuestManager.status("q4_ash_king") == "available", "Q2 + Q3 open Q4")
	QuestManager.accept("q4_ash_king")
	EventBus.area_entered.emit("keep")
	EventBus.boss_defeated.emit("ash_king")
	runner.check(QuestManager.status("q4_ash_king") == "ready", "the keep and the Ash King complete Q4")
	runner.check(QuestManager.turn_in("q4_ash_king"), "Q4 handed in")
	runner.check(GameState.passive_points - GameState.level == points + 2, "Q4 grants a passive point")
	runner.check(_has_item("unique_ember_heart"), "Q4 rewards Emberheart")
	# the chain survives a save round trip
	var saved := QuestManager.to_dict()
	QuestManager.load_dict(JSON.parse_string(JSON.stringify(saved)))
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king"]:
		runner.check(QuestManager.is_done(q), "%s done after a save round trip" % q)
	await _cleanup()


func test_progress_before_accepting_counts() -> void:
	await _begin()
	# the player runs ahead of the story: the whole region done before talking to anyone
	for f in ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "ramparts_captain_1",
			"ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit"]:
		GameState.set_flag(f)
	for a in ["fields", "mines", "keep"]:
		EventBus.area_entered.emit(a)
	EventBus.boss_defeated.emit("slag_overseer")
	EventBus.boss_defeated.emit("ash_king")
	GameState.give_quest_item("keep_sigil")
	runner.check(QuestManager.status("q1_smoke") == "available", "nothing starts without its giver")
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king"]:
		QuestManager.accept(q)
		runner.check(QuestManager.status(q) == "ready", "%s is ready the moment it is accepted" % q)
		QuestManager.turn_in(q)
	runner.check(QuestManager.is_done("q4_ash_king"), "the chain finishes without a soft lock")
	await _cleanup()


func test_s1_decision_return_the_relic() -> void:
	await _begin()
	var cad := _panel("caddoc")
	runner.check(cad.show_home().has("[!] Echoes in the Pines"), "Caddoc offers S1")
	QuestManager.accept("q_mist")
	for i in 20:
		EventBus.enemy_killed.emit("skeleton", Vector3.ZERO, 1.0, false)
	QuestManager.notify_reach("forest_shrine")
	runner.check(QuestManager.status("q_mist") == "ready", "S1 ready after the dead and the shrine")
	runner.check(not QuestManager.turn_in("q_mist"), "a quest with choices needs one")
	runner.check(not QuestManager.turn_in("q_mist", "nonsense"), "an unknown choice is refused")
	cad.show_turn_in("q_mist")
	var buttons: Array = []
	for b in cad._options.get_children():
		buttons.append((b as Button).text)
	runner.check(buttons.size() == 3 and buttons[0].begins_with("Give the pilgrims' relic"), "both choices offered %s" % [buttons])
	cad.complete("q_mist", "return_relic")
	runner.check(QuestManager.is_done("q_mist") and QuestManager.choice_made("q_mist") == "return_relic",
		"S1 done with the relic returned")
	runner.check(GameState.has_flag("s1_relic_returned") and not GameState.has_flag("s1_relic_kept"), "choice flag set")
	runner.check(cad._text.text.contains("first light"), "Caddoc answers the decision")
	runner.check(_has_item("shard_ascension"), "the returned relic's reward")
	runner.check(not DB.npc("caddoc").is_absent(), "Caddoc stays in the camp")
	runner.check(DB.npc("caddoc").current_greeting().contains("slept through the night"), "his greeting changes")
	await _cleanup()


func test_s1_decision_keep_the_relic_sends_caddoc_away() -> void:
	await _begin()
	QuestManager.accept("q_mist")
	for i in 20:
		EventBus.enemy_killed.emit("skeleton", Vector3.ZERO, 1.0, false)
	QuestManager.notify_reach("forest_shrine")
	runner.check(QuestManager.turn_in("q_mist", "keep_relic"), "S1 handed in keeping the relic")
	runner.check(_has_item("unique_mistwalker"), "the kept relic's reward: Mistwalker Treads")
	runner.check(DB.npc("caddoc").is_absent(), "Caddoc leaves the camp")
	runner.check(DB.npc("tamsin").current_greeting().contains("monk walked off"), "Tamsin remarks on it")
	var a := StubArea.new()
	a.area_id = "hub"
	runner.add_child(a)
	_nodes.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	runner.check(a.npc("caddoc", Vector3.ZERO) == null, "the camp no longer builds Caddoc")
	runner.check(a.npc("hesk", Vector3.ZERO) != null, "the others are still there")
	await _cleanup()


func test_dialogue_topics_nodes_and_flag_greetings() -> void:
	await _begin()
	var marr := _panel("captain_marr")
	var labels := marr.show_home()
	runner.check(labels.has("Ask: Ashfall Camp") and not labels.has("Ask: The Ash King"),
		"topics follow their flags %s" % [labels])
	var opts := marr.show_node("camp")
	runner.check(marr._text.text.contains("living banner") and opts == ["Why stay?", "Back"], "a dialogue node with its options")
	marr.choose_option({"text": "Why stay?", "next": "camp_stay"})
	runner.check(marr._text.text.contains("short straw"), "an option leads to the next node")
	marr.choose_option({"text": "Back"})
	runner.check(marr._text.text == DB.npc("captain_marr").greeting, "Back returns to the first page")
	marr.choose_option({"text": "Remember", "set_flag": "vs03_test_flag"})
	runner.check(GameState.has_flag("vs03_test_flag"), "an option can set a world flag")
	GameState.set_flag("fields_bell_rung")
	runner.check(marr.show_home().has("Ask: The Ash King"), "a topic appears once its flag is set")
	GameState.set_flag("warning_bell")
	runner.check(marr.show_home() != [] and marr._text.text.contains("heard the bell"), "the greeting follows the story")
	GameState.set_flag("ash_king_defeated")
	marr.show_home()
	runner.check(marr._text.text.contains("stopped falling"), "the latest flag's greeting wins")
	runner.check(DB.npc("hesk").current_topics().size() == 2, "Hesk: two topics before the mines")
	GameState.set_flag("slag_overseer_defeated")
	runner.check(DB.npc("hesk").current_topics().size() == 1, "a topic hides once its story is over")
	marr.choose_option({"text": "Farewell", "close": true})
	runner.check(not marr.visible, "an option can close the dialogue")
	await _cleanup()
