extends RefCounted
## VS-02b: Arcanist – data, Arcane Energy resonance rules, every skill, the Overload discharge and a
## combat loop through the real AbilityRunner. documentation/gameplay/classes/ARCANIST.md

var runner

const MISSILES := 0
const RIFT := 1
const PRISON := 2
const OVERLOAD := 3
const STEP := 4


func test_arcanist_data() -> void:
	var c := DB.class_def("arcanist")
	runner.check(c != null and c.roster == "core", "Arcanist is a core-roster class")
	runner.check(c.class_mechanic == "arcane_energy", "Arcanist uses Arcane Energy")
	runner.check(DB.class_order().has("arcanist") and DB.class_order().find("arcanist") < DB.class_order().find("warrior"),
		"Arcanist listed with the core roster")
	runner.check(Array(c.starting_skills) == ["arcane_missiles", "flame_rift", "frost_prison", "arcane_overload",
		"rift_step"], "Arcanist bar")
	runner.check(c.masteries.has("Pyromancer"), "masteries listed")
	runner.check(DB.passive_tree.start_for_class("arcanist") == "start_arcanist", "Arcanist start node")
	runner.check(DB.passive_tree.can_allocate("arcanist_c0", ["start_arcanist"]), "class area next to the start")
	runner.check(DB.passive_tree.can_allocate("sorcerer_in", ["start_arcanist"]), "start links into the tree")
	runner.check(not DB.passive_tree.can_allocate("start_arcanist", ["sorcerer_in"]), "foreign start never allocatable")
	var m := DB.passive_tree.node("arcanist_mastery")
	runner.check(m != null and m.kind == "notable" and m.stats.has("resonance_fire_energy"), "Pyromancer mastery hook")
	for e in ["arcane_missiles", "flame_rift", "frost_prison"]:
		runner.check(ArcaneEnergy.element_of(DB.skill(e)) != "", "%s is an element spell" % e)
	runner.check(ArcaneEnergy.element_of(DB.skill("rift_step")) == "", "Rift Step builds nothing")
	runner.check(DB.skill("arcane_overload").class_resource_spend == 100.0, "Overload spends Energy")
	runner.check(DB.item("resonant_rod") != null, "starting weapon exists")


func test_resonance_rules() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	await a.frames(2)
	var en: ArcaneEnergy = p.class_resource
	runner.check(en != null, "Arcanist player has Arcane Energy")
	p.combatant.mana = 0.0
	runner.check(not en.register_cast("fire"), "first cast is not resonant")
	runner.expect_near(en.value, ArcaneEnergy.GAIN_REPEAT, 0.001)
	runner.check(not en.register_cast("fire"), "same element is not resonant")
	runner.expect_near(en.value, ArcaneEnergy.GAIN_REPEAT * 2.0, 0.001)
	runner.check(en.register_cast("cold"), "fire -> cold is resonant")
	runner.check(Array(en.chain) == ["fire", "cold"], "chain fire, cold (%s)" % [en.chain])
	runner.expect_near(p.combatant.mana, ArcaneEnergy.MANA_ON_RESONANT, 0.001, "resonant cast restores mana")
	runner.check(en.register_cast("lightning"), "cold -> lightning is resonant")
	runner.check(en.resonance() == 3, "full resonance")
	runner.check(en.register_cast("fire"), "lightning -> fire is resonant again")
	runner.check(Array(en.chain) == ["cold", "lightning", "fire"], "fire moves to the end (%s)" % [en.chain])
	runner.expect_near(en.value, ArcaneEnergy.GAIN_REPEAT * 2.0 + ArcaneEnergy.GAIN_RESONANT * 3.0, 0.001)
	runner.expect_near(en.resonance_more(3), ArcaneEnergy.RESONANCE_MORE * 2.0, 0.001)
	runner.expect_near(en.resonance_more(1), 0.0, 0.001)
	en.register_cast("fire")
	runner.check(Array(en.chain) == ["fire"], "repeating collapses the chain")
	# idle: the chain fades and Energy decays
	en.register_cast("cold")
	var v := en.value
	en._process(ArcaneEnergy.IDLE_DELAY + 0.1)
	runner.check(en.chain.is_empty(), "chain fades after the idle delay")
	runner.check(en.value < v, "Energy decays when idle")
	# mastery stat: resonant fire spells grant more
	en.value = 0.0
	en.register_cast("cold")
	p.combatant.stats.set_source("test_mastery", {"resonance_fire_energy": 10.0})
	var before := en.value
	en.register_cast("fire")
	runner.expect_near(en.value - before, ArcaneEnergy.GAIN_RESONANT + 10.0, 0.001, "Pyromancer bonus")
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func test_resonance_bonus_reaches_the_hit() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	await a.frames(2)
	var en: ArcaneEnergy = p.class_resource
	var mods := {}
	en.register_cast("fire")
	en.modify_activation(DB.skill("frost_prison"), mods)  # fire -> cold: resonant, resonance 2
	runner.check(bool(mods.get("resonant", false)), "activation marked resonant")
	runner.expect_near(float(mods.get("damage_more", 0.0)), ArcaneEnergy.RESONANCE_MORE, 0.001)
	var mods2 := {}
	en.modify_activation(DB.skill("rift_step"), mods2)
	runner.check(mods2.is_empty(), "non-element skills are untouched")
	await a.cleanup()


func test_arcane_missiles_seek_and_hit() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var e := a.enemy(Vector3(2.5, 0, 8))
	await a.frames(3)
	# aimed 17 degrees off the target: homing bends the missiles onto it
	a.cast(p, MISSILES, Vector3(0, 0, 8))
	await a.wait(0.8)
	var lost := e.combatant.max_life() - e.combatant.life
	runner.check(lost > 0.0, "homing missiles hit an off-axis target (%.1f)" % lost)
	await a.cleanup()


func test_flame_rift_burns_along_a_line() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var on_line := a.enemy(Vector3(0.3, 0, 6))
	var beside := a.enemy(Vector3(3.5, 0, 4))
	await a.frames(3)
	a.cast(p, RIFT, Vector3(0, 0, 9))
	await a.wait(0.5)
	var first := on_line.combatant.max_life() - on_line.combatant.life
	runner.check(first > 0.0, "enemy on the rift is hit")
	runner.expect_near(beside.combatant.life, beside.combatant.max_life(), 0.001, "enemy beside the rift is untouched")
	await a.wait(1.2)
	runner.check(on_line.combatant.max_life() - on_line.combatant.life > first, "the rift keeps burning")
	var targets := SkillExecutor.line_targets(p, Vector3(0, 0, 1), Vector3(0, 0, 8), 1.1)
	runner.check(targets.has(on_line) and not targets.has(beside), "line target query")
	runner.check(int(SkillVfx.played.get("flame_rift", 0)) > 0, "rift visual played")
	await a.cleanup()


func test_frost_prison_freezes_the_area() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var e1 := a.enemy(Vector3(1, 0, 8))
	var e2 := a.enemy(Vector3(-1.2, 0, 8.5))
	var far := a.enemy(Vector3(6, 0, 8))
	await a.frames(3)
	a.cast(p, PRISON, Vector3(0, 0, 8))
	await a.wait(0.6)
	runner.check(e1.combatant.has_status("freeze") and e2.combatant.has_status("freeze"), "both inside are frozen")
	runner.check(not far.combatant.has_status("freeze"), "outside is not frozen")
	runner.check(e1.combatant.status.remaining("freeze") > 1.0, "prison holds longer than a normal freeze (%.2f)" %
		e1.combatant.status.remaining("freeze"))
	await a.cleanup()


func test_overload_discharges_the_resonance() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var e := a.enemy(Vector3(0, 0, 2.5))
	await a.frames(3)
	var en: ArcaneEnergy = p.class_resource
	en.register_cast("fire")
	en.register_cast("lightning")
	en.register_cast("cold")
	en.value = 100.0
	ReactionManager.reset_state()
	await a.activate(p, OVERLOAD, e.global_position)
	runner.expect_near(en.value, 0.0, 0.001, "full spend")
	runner.check(en.chain.is_empty(), "the chain is discharged")
	runner.check(en.last_discharge.size() == 3, "three elements discharged")
	var res: Dictionary = DamageService.debug_last.get("result", {})
	runner.check(res.has("fire") and res.has("cold") and res.has("lightning"), "damage split across the chain %s" % [res])
	if res.has("fire") and res.has("cold"):
		runner.expect_near(float(res["fire"]) / float(res["cold"]), 1.0, 0.35, "even split (before resistances)")
	runner.check(e.combatant.has_status("burn") or int(ReactionManager.fired.get("overload", 0)) > 0,
		"burn inflicted (or consumed by the Overload reaction)")
	runner.check(e.combatant.has_status("chill") or e.combatant.has_status("freeze"), "cold share chills")
	# an empty chain is pure lightning
	var mods := {}
	en.modify_activation(DB.skill("arcane_overload"), mods)
	runner.check(mods["split_types"] == ["lightning"], "no resonance: lightning")
	await a.cleanup()


func test_overload_scales_with_energy() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	await a.frames(2)
	var sk := DB.skill("arcane_overload")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var empty := DamageService.roll_skill_hit(p.combatant, sk, {"skill_level": 1, "split_types": ["lightning"]}, rng)
	rng.seed = 5
	var full := DamageService.roll_skill_hit(p.combatant, sk, {"skill_level": 1, "split_types": ["lightning"],
		"damage_more": 150.0}, rng)
	runner.check(not empty.is_crit and full.total() > empty.total() * 2.4, "full Energy: 150 %% more (%.1f vs %.1f)" %
		[full.total(), empty.total()])
	await a.cleanup()


func test_arcanist_combat_loop() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("arcanist")
	var e := a.enemy(Vector3(0, 0, 4), 260.0)
	await a.frames(3)
	var en: ArcaneEnergy = p.class_resource
	var order := [MISSILES, RIFT, PRISON, MISSILES, RIFT, OVERLOAD]
	var discharged := false
	for i in 30:
		if e.combatant.dead:
			break
		var slot: int = order[i % order.size()]
		if slot == OVERLOAD:
			discharged = discharged or en.value > 0.0
		await a.activate(p, slot, e.global_position)
		await a.wait(0.3)
	runner.check(e.combatant.dead, "Arcanist killed the enemy")
	runner.check(en.resonant_casts >= 2, "alternating built resonance (%d)" % en.resonant_casts)
	runner.check(en.discharges >= 1 and discharged, "Overload discharged stored Energy")
	await a.cleanup()
