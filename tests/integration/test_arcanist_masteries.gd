extends RefCounted
## FP-02: the Arcanist fully built – skills learned with level (Rime Shards, Tempest Sigil), the three mutually
## exclusive masteries (Pyromancer, Cryomancer, Stormcaller) with their capstones, and the Cryomancer /
## Stormcaller mechanics in ArcaneEnergy. documentation/gameplay/classes/ARCANIST.md

var runner


func _kill(p: Node, c: Combatant) -> void:
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 1.0e6}
	h.can_be_evaded = false
	c.take_hit(h)


func test_learnable_skills_unlock_with_level() -> void:
	GameState.new_character("arcanist", "Learner")
	var c := DB.class_def("arcanist")
	runner.check(Array(c.learnable_skills) == ["rime_shards", "tempest_sigil"], "two learnable skills")
	runner.check(DB.skill("rime_shards").unlock_level == 4 and DB.skill("tempest_sigil").unlock_level == 8,
		"unlock levels 4 and 8")
	runner.check(ArcaneEnergy.element_of(DB.skill("rime_shards")) == "cold"
		and ArcaneEnergy.element_of(DB.skill("tempest_sigil")) == "lightning", "both are resonance spells")
	runner.check(not GameState.class_skills().has("rime_shards"), "level 1: Rime Shards not yet")
	while GameState.level < 8:
		GameState.add_xp(GameState.xp_needed() - GameState.xp + 0.5)
	runner.check(GameState.class_skills().has("rime_shards") and GameState.class_skills().has("tempest_sigil"),
		"level 8: both learned")


func test_masteries_are_exclusive() -> void:
	var t := DB.passive_tree
	for id in ["arcanist_mastery", "arcanist_cryomancer", "arcanist_stormcaller"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "arcanist" and t.node(id).kind == "notable",
			"%s is an Arcanist mastery" % id)
	for cap in ["arcanist_pyro_cap", "arcanist_cryo_cap", "arcanist_storm_cap"]:
		runner.check(t.node(cap) != null and t.node(cap).mastery == "", "%s exists and is not a mastery" % cap)
	var base := ["start_arcanist", "arcanist_c0", "arcanist_c1"]
	runner.check(t.can_allocate("arcanist_k0", base) and t.can_allocate("arcanist_s0", base)
		and t.can_allocate("arcanist_mastery", base), "all three branches start at the spine")
	var cryo := base + ["arcanist_k0", "arcanist_cryomancer"]
	runner.check(t.can_allocate("arcanist_cryo_cap", cryo), "Cryomancer's capstone follows Cryomancer")
	runner.check(not t.can_allocate("arcanist_mastery", cryo), "Pyromancer refused while Cryomancer is held")
	runner.check(t.mastery_conflict("arcanist_stormcaller", cryo + ["arcanist_s0"]) == "arcanist_cryomancer",
		"the conflict names Cryomancer")
	# Shadowblade masteries do not block Arcanist ones (the rule is per class)
	runner.check(t.mastery_conflict("arcanist_cryomancer", ["shadowblade_mastery"]) == "", "masteries are per class")
	GameState.new_character("arcanist", "Tip")
	GameState.allocated = cryo.duplicate()
	var tip := TooltipText.passive("arcanist_cryomancer")
	runner.check(not tip.contains("Shatter"), "the mechanic switch is not printed as a stat line")
	runner.check(TooltipText.passive("arcanist_stormcaller").contains("You follow Cryomancer"), "tooltip names the chosen mastery")


func test_cryomancer_shatter() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var victim := a.enemy(Vector3(0, 0, 4.0), 100.0)
	var near := a.enemy(Vector3(1.5, 0, 4.5))
	var far := a.enemy(Vector3(9.0, 0, 4.0))
	await a.frames(3)
	var ae: ArcaneEnergy = p.class_resource
	victim.combatant.apply_status("freeze", -1.0, 2.0, p.combatant)
	_kill(p, victim.combatant)
	runner.check(ae.shatters == 0 and is_equal_approx(near.combatant.life, near.combatant.max_life()), "no shatter without Cryomancer")
	p.combatant.stats.set_source("test_mastery", {"shatter": 1.0})
	var v2 := a.enemy(Vector3(0, 0, 4.0), 100.0)
	await a.frames(2)
	_kill(p, v2.combatant)
	runner.check(ae.shatters == 0, "a kill that is neither frozen nor chilled does not shatter")
	var v3 := a.enemy(Vector3(0, 0, 4.0), 100.0)
	await a.frames(2)
	v3.combatant.apply_status("chill", -1.0, 3.0, p.combatant)
	_kill(p, v3.combatant)
	runner.check(ae.shatters == 1, "a chilled kill shatters")
	runner.check(near.combatant.life < near.combatant.max_life() and near.combatant.has_status("chill"),
		"the neighbour takes cold damage and is chilled")
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()) and not far.combatant.has_status("chill"),
		"enemies beyond 3 m are spared")
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func test_stormcaller_bolt() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var close := a.enemy(Vector3(0, 0, 5.0))
	var farther := a.enemy(Vector3(0, 0, 9.0))
	var out := a.enemy(Vector3(14.0, 0, 0))
	await a.frames(3)
	var ae: ArcaneEnergy = p.class_resource
	ae.register_cast("lightning")
	ae.register_cast("fire")
	runner.check(ae.storm_bolts == 0 and is_equal_approx(close.combatant.life, close.combatant.max_life()),
		"no bolt without Stormcaller")
	p.combatant.stats.set_source("test_mastery", {"storm_bolt": 1.0})
	ae.register_cast("fire")  # repeat: not resonant
	runner.check(ae.storm_bolts == 0, "a repeated element calls no bolt")
	var e0 := ae.value
	ae.register_cast("cold")
	runner.check(ae.storm_bolts == 1, "a resonant cast calls a bolt")
	runner.check(close.combatant.life < close.combatant.max_life(), "the bolt strikes the nearest enemy")
	runner.check(is_equal_approx(farther.combatant.life, farther.combatant.max_life())
		and is_equal_approx(out.combatant.life, out.combatant.max_life()), "only the nearest is struck")
	runner.check(ae.value > e0, "the cast still gains Energy")
	# a bolt scales with resonance: chain fire > cold > lightning (3) hits harder than one at resonance 2
	var l0 := farther.combatant.life
	close.combatant.take_hit(_big(p))
	ae.register_cast("lightning")
	runner.check(ae.storm_bolts == 2 and farther.combatant.life < l0, "with the nearest dead the next one is struck")
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func _big(p: Node) -> HitData:
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 1.0e6}
	h.can_be_evaded = false
	return h


func test_new_skills_in_combat() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	GameState.level = 8
	GameState.swap_bar(3, "rime_shards")
	GameState.swap_bar(4, "tempest_sigil")
	p.combatant.stats.set_source("test_chill", {"chill_chance": 100.0})
	var target := a.enemy(Vector3(0, 0, 10.0))
	await a.frames(3)
	var t0 := target.combatant.life
	await a.activate(p, 3, target.global_position)
	await a.wait(0.8)
	runner.check(target.combatant.life < t0 and target.combatant.has_status("chill"), "Rime Shards reach 10 m and chill")
	var sigil := a.enemy(Vector3(4.0, 0, 6.0), 400.0)
	await a.frames(2)
	var s0 := sigil.combatant.life
	runner.check(await a.activate(p, 4, sigil.global_position) >= 0.0, "Tempest Sigil used")
	await a.wait(1.2)
	var s1 := sigil.combatant.life
	await a.wait(1.6)
	var s2 := sigil.combatant.life
	runner.check(s1 < s0 and s2 < s1, "the sigil keeps striking (%.0f > %.0f > %.0f)" % [s0, s1, s2])
	runner.check(int(SkillVfx.played.get("tempest_sigil", 0)) > 0 and int(SkillVfx.played.get("tempest_sigil_tick", 0)) > 0,
		"the sigil's effects played")
	p.combatant.stats.remove_source("test_chill")
	await a.cleanup()
