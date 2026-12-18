extends RefCounted
## FP-09h: the Bloodwood chain Q5–Q9 and the side quest S2.
## - Q5 from Captain Marr after the Ash King, handed in to Grovekeeper Seren at Thornwatch;
## - Q6–Q9 from Seren through every Region II objective (event, interact, item, kill_boss, enter);
## - Q9 grants a passive point and Thornmother's Embrace; Q8 teaches the Rootgraft smithy recipe;
## - S2 (Old Tamsin) is a `collect` objective: sporebloats and plants in the Rotmire drop bloodsap clusters
##   while it needs them, picking one up counts it; it pays shards and a support gem (FP-09h systems pass);
## - the whole chain survives a save round trip; the region's uniques exist.

const SLOT := 96
const FLAGS := ["glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north",
	"rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b"]

var runner
var _prev_slot := 0
var _stubs: Array = []


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _stub(area_id: String) -> StubArea:
	var a := StubArea.new()
	a.area_id = area_id
	a.area_level = SceneRouter.area_level(area_id)
	runner.add_child(a)
	_stubs.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	return a


func _collectibles(a: AreaBase) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == "collectible" and not c.is_queued_for_deletion():
			out.append(c)
	return out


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
	GameState.set_flag(CraftingService.unlock_flag("smith_rootgraft"), false)
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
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


func _accept_s2() -> void:
	await _begin()
	var done := QuestManager.to_dict()
	done["q5_east_road"] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)


func test_s2_sap_for_the_caravan() -> void:
	await _accept_s2()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	runner.check(QuestManager.collect_drop("sporebloat", "rotmire", rng) == "", "nothing drops before S2 is accepted")
	runner.check(QuestManager.npc_topics("tamsin").has({"quest": "s2_sap_caravan", "role": "offer"}), "Tamsin offers S2")
	var rewards := QuestManager.reward_lines("s2_sap_caravan")
	runner.check(str(rewards).contains("Support gem: Festering") and str(rewards).contains("Shard"), "S2 lists shards and a support gem %s" % str(rewards))
	QuestManager.accept("s2_sap_caravan")
	for i in 4:
		EventBus.enemy_killed.emit("sporebloat", Vector3.ZERO, 10.0, false)
	runner.check(QuestManager.status("s2_sap_caravan") == "active", "kills alone do not count")
	for i in 4:
		QuestManager.notify_collect("bloodsap_cluster")
	runner.check(QuestManager.status("s2_sap_caravan") == "active", "four clusters are not enough")
	runner.check(QuestManager.collect_progress("bloodsap_cluster") == Vector2i(4, 5), "progress 4/5")
	QuestManager.notify_collect("bloodsap_cluster")
	runner.check(QuestManager.status("s2_sap_caravan") == "ready", "five clusters complete S2")
	runner.check(QuestManager.collect_drop("sporebloat", "rotmire", rng) == "", "nothing drops once S2 has enough")
	var gems_before := GameState.inventory.count_of("support_festering")
	runner.check(QuestManager.turn_in("s2_sap_caravan"), "S2 handed in to Tamsin")
	runner.check(GameState.inventory.count_of("support_festering") == gems_before + 1, "S2 grants the Festering support gem")
	runner.check(GameState.inventory.count_of("shard_ascension") >= 1, "S2 pays shards")
	await _cleanup()


## collect_drop rules: only listed enemies, only in the objective's area, `chance` per kill, and never
## more than the objective still needs counting what already lies in the world.
func test_collect_drop_rules() -> void:
	await _accept_s2()
	QuestManager.accept("s2_sap_caravan")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var hits := 0
	for i in 200:
		if QuestManager.collect_drop("sporebloat", "rotmire", rng) == "bloodsap_cluster":
			hits += 1
	runner.check(hits > 60 and hits < 140, "about half the sporebloats drop sap (%d/200)" % hits)
	var plants := 0
	for i in 40:
		if QuestManager.collect_drop("thornling", "rotmire", rng) != "":
			plants += 1
	runner.check(plants > 0, "plants drop sap too")
	var wrong := 0
	for i in 40:
		if QuestManager.collect_drop("blood_ravager", "rotmire", rng) != "" or QuestManager.collect_drop("sporebloat", "glade", rng) != "":
			wrong += 1
	runner.check(wrong == 0, "no sap from beasts or outside the Rotmire")
	# four collected and one lying in the world: nothing more drops
	for i in 4:
		QuestManager.notify_collect("bloodsap_cluster")
	var a := _stub("rotmire")
	var lying := a.collectible_drop("bloodsap_cluster", Vector3(3, 0, 3))
	runner.check(lying != null and lying.kind == "collectible" and QuestManager.collectibles_in_world("bloodsap_cluster") == 1,
		"a dropped cluster lies in the world")
	var extra := 0
	for i in 40:
		if QuestManager.collect_drop("sporebloat", "rotmire", rng) != "":
			extra += 1
	runner.check(extra == 0, "no surplus drops while the last cluster lies on the ground")
	await _cleanup()


## A sporebloat killed in the Rotmire drops a cluster pickup; using it counts the objective.
func test_collect_pickup_from_a_kill() -> void:
	await _accept_s2()
	QuestManager.accept("s2_sap_caravan")
	var a := _stub("rotmire")
	var o: Dictionary = DB.quests["s2_sap_caravan"].objectives[0]
	var old_chance = o["chance"]
	o["chance"] = 1.0  # deterministic for the test
	var e := Enemy.create(DB.enemy("sporebloat"), 8)
	a.actors.add_child(e)
	e.global_position = Vector3(10, 0, 0)
	e.set_physics_process(false)
	for i in 2:
		await runner.get_tree().physics_frame
	var h := HitData.new()
	h.damage = {"fire": 100000.0}
	h.can_be_evaded = false
	e.combatant.take_hit(h)
	o["chance"] = old_chance
	var drops := _collectibles(a)
	runner.check(drops.size() == 1, "the sporebloat dropped one bloodsap cluster (%d)" % drops.size())
	if drops.size() == 1:
		var c: Interactable = drops[0]
		runner.check(c.item_id == "bloodsap_cluster" and c.get_node_or_null("Float") != null, "it floats like a quest item")
		c.interact(null)
		runner.check(QuestManager.collect_progress("bloodsap_cluster") == Vector2i(1, 5), "picking it up counts 1/5")
		runner.check(not GameState.has_quest_item("bloodsap_cluster"), "a collectible never enters the quest bag")
		runner.check(QuestManager.collectibles_in_world("bloodsap_cluster") == 0, "the pickup is gone")
	await _cleanup()


func test_q8_teaches_rootgraft() -> void:
	await _begin()
	var r := DB.recipe("smith_rootgraft")
	runner.check(r != null and r.locked, "Rootgraft is a locked recipe")
	runner.check(not CraftingService.recipes("smithy").has(r) and CraftingService.recipes("smithy", true).has(r),
		"the smithy does not offer it yet")
	var it := ItemInstance.create("iron_cap", 5, ItemInstance.Rarity.MAGIC)
	runner.check(CraftingService.check(r, it, GameState.inventory) == "Recipe not learned yet", "a locked recipe cannot be used")
	var done := QuestManager.to_dict()
	for q in ["q5_east_road", "q6_bleeding_glade"]:
		done[q] = {"status": "done", "progress": {}}
	done["q8_hollow_root"] = {"status": "ready", "progress": {}}
	QuestManager.load_dict(done)
	runner.check(QuestManager.reward_lines("q8_hollow_root").has("Smithy recipe: Rootgraft"), "Q8 lists the recipe")
	runner.check(QuestManager.turn_in("q8_hollow_root"), "Q8 handed in")
	runner.check(CraftingService.recipes("smithy").has(r), "Q8 teaches Rootgraft")
	var lvl := it.item_level
	GameState.inventory.add(ItemInstance.create("primal_fragment", 1))
	var se := ItemInstance.create("soul_essence", 1)
	se.quantity = 2
	GameState.inventory.add(se)
	var rng := RandomNumberGenerator.new()
	runner.check(CraftingService.craft(r, it, GameState.inventory, rng) and it.item_level == lvl + 6, "Rootgraft: +6 item level")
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
