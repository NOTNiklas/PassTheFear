extends RefCounted
## Day 9: the five attributes (AttributeRules), Willpower status reduction, typed passive nodes and
## passive tree structure, keystone "more" stats, save round trip of attribute-granting passives.

var runner

const SLOT := 96


func test_derived_formulas() -> void:
	var d := AttributeRules.derived({"str": 22, "dex": 12, "int": 8, "vit": 14, "will": 8})
	runner.expect_near(float(d["life"]), 11.0 + 14.0, 0.001)
	runner.expect_near(float(d["damage_melee"]), 4.0, 0.001)
	runner.expect_near(float(d["evasion_inc"]), 4.0, 0.001)
	runner.expect_near(float(d["damage_projectile"]), 2.0, 0.001)
	runner.expect_near(float(d["mana"]), 4.0, 0.001)
	runner.expect_near(float(d["damage_spell"]), 1.0, 0.001)
	runner.expect_near(float(d["life_regen"]), 0.2, 0.001)
	runner.expect_near(float(d["mana_regen"]), 0.0, 0.001)
	runner.expect_near(float(d["status_duration_reduction"]), 4.0, 0.001)
	var capped := AttributeRules.derived({"will": 400})
	runner.expect_near(float(capped["status_duration_reduction"]), AttributeRules.MAX_STATUS_REDUCTION, 0.001)
	runner.check(AttributeRules.describe("vit", 14).begins_with("Vitality 14: +14"), AttributeRules.describe("vit", 14))


func test_classes_have_five_attributes_and_unchanged_start_life() -> void:
	for cid in DB.classes:
		var c: ClassDefinition = DB.classes[cid]
		runner.check(c.base_vitality > 0 and c.base_willpower > 0, "class %s has Vitality and Willpower" % cid)
	GameState.new_character("warrior", "Attr")
	var s := GameState.stats
	runner.expect_near(s.get_stat("vit"), 14.0, 0.001)
	runner.expect_near(s.get_stat("will"), 8.0, 0.001)
	var attr_life := float(s.sources()["attributes"]["life"])
	runner.expect_near(attr_life, floor(s.get_stat("str") / 2.0) + 14.0, 0.001)
	# Vitality life is moved out of base life: class base + attribute life = old base 90 + Str/2
	var cdef := GameState.class_def()
	runner.expect_near(cdef.base_life + attr_life, 90.0 + floor(s.get_stat("str") / 2.0), 0.001)


func test_willpower_shortens_harmful_statuses() -> void:
	var c := Combatant.new()
	c.stats.set_source("base", {"life": 100.0})
	c.stats.set_source("attributes", AttributeRules.derived({"will": 40}))
	runner.add_child(c)
	c.reset_full()
	c.apply_status("chill", 0.3, 2.0)
	runner.expect_near(c.status.remaining("chill"), 1.6, 0.001)
	c.apply_status("mark_soul", -1.0, 2.0)  # marks are debuffs too
	runner.expect_near(c.status.remaining("mark_soul"), 1.6, 0.001)
	c.queue_free()


func test_passive_tree_structure() -> void:
	var tree := DB.passive_tree
	var ids := {}
	for n in tree.nodes:
		ids[n["id"]] = true
	var kinds := {}
	for id in ids:
		var pn := tree.node(id)
		runner.check(pn.kind in PassiveNodeData.KINDS, "node %s kind %s" % [id, pn.kind])
		kinds[pn.kind] = true
		for l in pn.links:
			runner.check(ids.has(l), "node %s links to existing %s" % [id, l])
		if pn.kind == "keystone":
			runner.check(pn.description != "", "keystone %s has a description" % id)
		for k in pn.stats:
			runner.check(UIKit.stat_name(k) != k or k in AttributeRules.ATTRIBUTES, "node %s stat %s has a UI name" % [id, k])
	for k in PassiveNodeData.KINDS:
		runner.check(kinds.has(k), "tree has %s nodes" % k)
	var attrs := {}
	for id in ids:
		for k in tree.node(id).stats:
			if k in AttributeRules.ATTRIBUTES:
				attrs[k] = true
	for a in AttributeRules.ATTRIBUTES:
		runner.check(attrs.has(a), "some node grants %s" % a)
	for cid in DB.classes:
		var start := tree.start_for_class(cid)
		runner.check(start != "", "class %s has a start node" % cid)
		runner.check(tree.reachable_from(start).size() == ids.size(), "whole tree reachable from %s" % cid)


func test_keystone_more_stats_apply() -> void:
	GameState.new_character("sorcerer", "Glass")
	var life_before := GameState.stats.get_stat("life")
	GameState.allocated.append("ks_centre_glass")
	GameState.rebuild_stats()
	runner.expect_near(GameState.stats.more("damage"), 1.4, 0.001)
	runner.expect_near(GameState.stats.get_stat("life"), life_before * 0.75, 1.0)
	GameState.allocated.erase("ks_centre_glass")
	GameState.rebuild_stats()
	runner.expect_near(GameState.stats.more("damage"), 1.0, 0.001)


func test_attribute_passives_survive_save() -> void:
	GameState.new_character("warrior", "SaveAttr")
	GameState.allocated.append("warrior_bridge")  # Vitality +10
	GameState.rebuild_stats()
	var vit := GameState.stats.get_stat("vit")
	runner.expect_near(vit, 24.0, 0.001)
	runner.check(SaveManager.save_game(SLOT), "save")
	GameState.new_character("ranger", "Other")
	runner.check(SaveManager.load_game(SLOT), "load")
	runner.expect_near(GameState.stats.get_stat("vit"), vit, 0.001)
	for p in [SaveManager.slot_path(SLOT), SaveManager.slot_path(SLOT) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
