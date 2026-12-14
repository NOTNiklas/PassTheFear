extends RefCounted
## FP-05: the Runeknight – Rune Resonance, Rune Strike, Lightning Blade, Arcane Shield, Rune Circle and the three
## masteries (Runebreaker, Aegis, Stormblade). documentation/gameplay/classes/RUNEKNIGHT.md

var runner

const STRIKE := 0
const BLADE := 1
const SHIELD := 2
const CIRCLE := 3


func _hurt(e: Enemy) -> bool:
	return e.combatant.life < e.combatant.max_life()


func test_class_data_and_tree() -> void:
	var c := DB.class_def("runeknight")
	runner.check(c != null and c.roster == "core" and c.class_mechanic == "rune_resonance",
		"Runeknight is a core class with Rune Resonance")
	runner.check(Array(c.starting_skills) == ["rune_strike", "lightning_blade", "arcane_shield", "rune_circle", "rift_step"],
		"four class skills and Rift Step")
	runner.check(Array(c.masteries) == ["Runebreaker", "Aegis", "Stormblade"], "three masteries")
	runner.check(DB.class_order().find("runeknight") == 5, "listed after the Ranger with the core classes")
	runner.check(Array(c.learnable_skills) == ["cleave", "tempest_flurry"], "learnable melee skills")
	var t := DB.passive_tree
	runner.check(t.node("start_runeknight") != null, "own passive start")
	for id in ["runeknight_mastery", "runeknight_aegis", "runeknight_stormblade"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "runeknight", "%s is a Runeknight mastery" % id)
	var spine := ["start_runeknight", "runeknight_c0", "runeknight_c1"]
	var aegis := spine + ["runeknight_a0", "runeknight_aegis"]
	runner.check(t.can_allocate("runeknight_a0", spine), "the Aegis way leaves the spine")
	runner.check(t.can_allocate("runeknight_aegis_cap", aegis), "Aegis' capstone follows it")
	runner.check(not t.can_allocate("runeknight_stormblade", aegis + ["runeknight_s0"]), "one mastery only")
	runner.check(not t.can_allocate("runeknight_mastery", aegis), "Runebreaker is closed after Aegis")
	GameState.new_character("runeknight", "Tip")
	runner.check(not TooltipText.passive("runeknight_aegis").contains("+1 Aegis"), "mechanic switch not printed")
	runner.check(TooltipText.passive("runeknight_mastery").contains("Runes"), "rune_add has a name")


func test_runes_etch_link_and_cap() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("runeknight")
	await a.frames(3)
	var rr: RuneResonance = p.class_resource
	runner.check(rr != null and rr.display_name() == "Rune Resonance", "Rune Resonance mechanic")
	runner.check(await a.activate(p, STRIKE, Vector3(0, 0, 6.0)) >= 0.0, "Rune Strike used")
	var runes := rr.runes()
	runner.check(runes.size() == 1 and runes[0].kind == "force", "a Force rune is etched")
	runner.check(runes[0].global_position.distance_to(Vector3(0, 0, RuneResonance.STRIKE_REACH)) < 0.1,
		"where the blade lands")
	runner.expect_near(rr.value, RuneResonance.GAIN_ETCH, 0.01, "a new rune +6")
	runner.check(rr.empowered_strikes == 0, "the first strike had no rune under it")
	await a.activate(p, STRIKE, Vector3(0, 0, 6.0))
	runner.check(rr.empowered_strikes == 1, "the second strike lands on the first rune: empowered")
	runner.check(rr.links == 1, "the second rune links to the first")
	runner.expect_near(rr.value, 2.0 * RuneResonance.GAIN_ETCH + RuneResonance.GAIN_LINK, 0.01, "a linked rune +4 more")
	for i in 5:
		rr.etch("force", Vector3(20.0 + 3.0 * i, 0, 0))
	runner.check(rr.runes().size() == RuneResonance.RUNE_CAP, "at most five runes burn (%d)" % rr.runes().size())
	p.combatant.stats.set_source("test_rune_add", {"rune_add": 1.0})
	rr.etch("force", Vector3(40.0, 0, 0))
	runner.check(rr.runes().size() == RuneResonance.RUNE_CAP + 1, "rune_add raises the cap")
	p.combatant.stats.remove_source("test_rune_add")
	# hits on an enemy standing in a rune resonate
	var e := a.enemy(Vector3(40.0, 0, 0.5))
	await a.frames(2)
	var v0 := rr.value
	ClassArena.crit_hit(p.combatant, e.combatant, 1.0)
	runner.expect_near(rr.value - v0, RuneResonance.GAIN_RUNE_HIT, 0.01, "a hit on an enemy in a rune +3")
	var e2 := a.enemy(Vector3(60.0, 0, 0))
	await a.frames(2)
	v0 = rr.value
	ClassArena.crit_hit(p.combatant, e2.combatant, 1.0)
	runner.check(is_equal_approx(rr.value, v0), "outside a rune nothing")
	rr.value = 0.0
	p.combatant.stats.set_source("test_gain", {"resonance_gain": 50.0})
	rr.etch("ward", Vector3(80.0, 0, 0))
	runner.expect_near(rr.value, RuneResonance.GAIN_ETCH * 1.5, 0.01, "resonance_gain scales every gain")
	p.combatant.stats.remove_source("test_gain")
	runner.check(rr.hud_text().contains("runes"), "the HUD counts runes")
	await a.cleanup()


func test_lightning_blade_conducts_through_runes() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("runeknight")
	var beside := a.enemy(Vector3(6.0, 0, 1.0))
	var second := a.enemy(Vector3(6.5, 0, -1.5))
	await a.frames(3)
	var rr: RuneResonance = p.class_resource
	rr.etch("force", Vector3(6.0, 0, 0))
	runner.check(await a.activate(p, BLADE, Vector3(0, 0, 6.0)) >= 0.0, "Lightning Blade used")
	await a.wait(0.1)
	runner.check(rr.runes().size() == 2 and rr.runes()[1].kind == "storm", "it etched a Storm rune")
	runner.check(rr.arcs == 1, "one bolt from the rune (%d)" % rr.arcs)
	runner.check(_hurt(beside), "the bolt struck the enemy beside the rune, out of the blade's reach")
	runner.check(not _hurt(second), "without Stormblade only the nearest")
	runner.check(int(SkillVfx.played.get("lightning_blade", 0)) > 0, "the sweep effect played")
	# Stormblade: the arcs fork to a second enemy
	p.combatant.stats.set_source("test_storm", {"stormblade": 1.0})
	await a.activate(p, BLADE, Vector3(0, 0, 6.0))
	await a.wait(0.1)
	runner.check(_hurt(second), "Stormblade forks the bolt to a second enemy")
	p.combatant.stats.remove_source("test_storm")
	await a.cleanup()


func test_arcane_shield_barrier_and_ward() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("runeknight")
	await a.frames(3)
	var rr: RuneResonance = p.class_resource
	var c := p.combatant
	var expected := RuneResonance.SHIELD_FLAT + RuneResonance.SHIELD_PCT * c.max_life()
	runner.check(await a.activate(p, SHIELD, Vector3(0, 0, 3.0)) >= 0.0, "Arcane Shield used")
	runner.expect_near(c.barrier, expected, 0.5, "a barrier of 20 + 12% of maximum life")
	runner.check(rr.runes().size() == 1 and rr.runes()[0].kind == "ward", "a Ward rune at the feet")
	await a.frames(3)
	await a.wait(0.3)
	runner.check(c.has_status("warded"), "standing in the Ward rune wards the Runeknight")
	var life0 := c.life
	c.apply_damage(10.0, "physical", null)
	runner.check(is_equal_approx(c.life, life0), "the barrier absorbs the damage")
	runner.expect_near(c.barrier, expected - 10.0, 0.5, "and is worn down")
	c.apply_damage(c.barrier + 5.0, "physical", null)
	runner.expect_near(c.life, life0 - 5.0, 0.01, "the rest passes through")
	runner.check(c.barrier == 0.0, "the barrier is broken")
	c.add_barrier(30.0, 0.2)
	await a.wait(0.4)
	runner.check(c.barrier == 0.0, "an unbroken barrier fades when its time is up")
	c.add_barrier(c.max_life() * 5.0, 5.0)
	runner.expect_near(c.barrier, c.max_life() * Combatant.BARRIER_CAP, 0.01, "the barrier is capped at half of life")
	c.barrier = 0.0
	# Aegis: every rune etched adds barrier; any rune wards
	c.stats.set_source("test_aegis", {"aegis": 1.0})
	rr.etch("force", Vector3(0, 0, 0.5))
	runner.expect_near(c.barrier, c.max_life() * RuneResonance.AEGIS_BARRIER, 0.01, "Aegis: a rune adds 3% barrier")
	c.remove_status("warded")
	for r in rr.runes():
		if r.kind == "ward":
			r.fade()
	await a.wait(0.4)
	runner.check(c.has_status("warded"), "Aegis: a Force rune wards too")
	c.stats.remove_source("test_aegis")
	await a.cleanup()


func test_rune_circle_detonates_and_spends() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("runeknight")
	var far := [a.enemy(Vector3(8.0, 0, 0)), a.enemy(Vector3(-8.0, 0, 0)), a.enemy(Vector3(0, 0, 9.0))]
	var outside := a.enemy(Vector3(15.0, 0, 0))
	await a.frames(3)
	var rr: RuneResonance = p.class_resource
	for e in far:
		rr.etch("force", e.global_position)
	rr.etch("force", Vector3(15.0, 0, 0))
	rr.value = 80.0
	runner.check(await a.activate(p, CIRCLE, Vector3(0, 0, 3.0)) >= 0.0, "Rune Circle used")
	await a.wait(0.1)
	runner.check(rr.value < 30.0, "it spent the Resonance (%.1f left)" % rr.value)
	runner.check(rr.detonations == 3, "three runes within 12 m detonated (%d)" % rr.detonations)
	var hurt := 0
	for e in far:
		if _hurt(e):
			hurt += 1
	runner.check(hurt == 3, "every burst struck the enemy on its rune (%d)" % hurt)
	runner.check(not _hurt(outside), "the rune 15 m away and its enemy were untouched")
	runner.check(rr.runes().size() == 1, "only the far rune still burns")
	# a lone rune still bursts (BURST_MULT; each extra rune adds BURST_PER_RUNE to every burst)
	var lone := a.enemy(Vector3(0, 0, -8.0))
	await a.frames(2)
	p.global_position = Vector3(0, 0, 0)
	for r in rr.runes():
		r.fade()
	rr.etch("force", lone.global_position)
	var skill := DB.skill("rune_circle")
	rr.detonate_all(skill, {"damage_more": 0.0})
	var one := lone.combatant.max_life() - lone.combatant.life
	runner.check(one > 0.0, "a lone rune bursts")
	# Runebreaker: the bursts leave Brittle
	p.combatant.stats.set_source("test_break", {"rune_break": 1.0})
	rr.etch("storm", lone.global_position)
	runner.check(rr.detonate_all(skill, {}) == 1, "one rune detonated")
	runner.check(lone.combatant.has_status("brittle"), "Runebreaker leaves the struck Brittle")
	p.combatant.stats.remove_source("test_break")
	runner.check(int(SkillVfx.played.get("rune_circle", 0)) > 0, "the ring effect played")
	await a.cleanup()


func test_stormblade_runes_pulse() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("runeknight")
	var e := a.enemy(Vector3(10.0, 0, 2.5))
	await a.frames(3)
	var rr: RuneResonance = p.class_resource
	rr.etch("force", Vector3(10.0, 0, 0))
	await a.wait(1.0)
	runner.check(rr.pulses == 0 and not _hurt(e), "without Stormblade runes stay silent")
	p.combatant.stats.set_source("test_storm", {"stormblade": 1.0})
	await a.wait(1.6)
	runner.check(rr.pulses >= 1, "Stormblade: the rune lashes out (%d)" % rr.pulses)
	runner.check(_hurt(e), "the enemy within 4 m is struck")
	p.combatant.stats.remove_source("test_storm")
	await a.cleanup()
