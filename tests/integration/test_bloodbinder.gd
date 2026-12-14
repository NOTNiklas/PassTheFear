extends RefCounted
## FP-06: the Bloodbinder – Crimson Pact (blood exchange, Vitae), Blood Rite, Plague Wave, Life Theft, Sacrificial
## Pact and the three masteries (Blood Mage, Plaguelord, Pactbreaker). documentation/gameplay/classes/BLOODBINDER.md

var runner

const THEFT := 0
const WAVE := 1
const RITE := 2
const PACT := 3


func _hurt(e: Enemy) -> bool:
	return e.combatant.life < e.combatant.max_life()


func test_class_data_and_tree() -> void:
	var c := DB.class_def("bloodbinder")
	runner.check(c != null and c.roster == "core" and c.class_mechanic == "crimson_pact",
		"Bloodbinder is a core class with Crimson Pact")
	runner.check(Array(c.starting_skills) == ["life_theft", "plague_wave", "blood_rite", "sacrificial_pact",
		"rift_step"], "four class skills and Rift Step")
	runner.check(Array(c.masteries) == ["Blood Mage", "Plaguelord", "Pactbreaker"], "three masteries")
	runner.check(DB.class_order().find("bloodbinder") == 6, "listed after the Runeknight with the core classes")
	runner.check(DB.skill("blood_rite").life_cost_pct == 8.0 and DB.skill("blood_rite").mana_cost == 0.0,
		"Blood Rite costs life, not mana")
	runner.check(DB.status("pact_bound").magnitude_kind == "dot_taken", "Pact-Bound raises damage over time taken")
	var t := DB.passive_tree
	runner.check(t.node("start_bloodbinder") != null, "own passive start")
	for id in ["bloodbinder_mastery", "bloodbinder_plaguelord", "bloodbinder_pactbreaker"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "bloodbinder", "%s is a Bloodbinder mastery" % id)
	var spine := ["start_bloodbinder", "bloodbinder_c0", "bloodbinder_c1"]
	var plague := spine + ["bloodbinder_p0", "bloodbinder_plaguelord"]
	runner.check(t.can_allocate("bloodbinder_p0", spine), "the Plaguelord way leaves the spine")
	runner.check(t.can_allocate("bloodbinder_plague_cap", plague), "Plaguelord's capstone follows it")
	runner.check(not t.can_allocate("bloodbinder_pactbreaker", plague + ["bloodbinder_k0"]), "one mastery only")
	runner.check(not t.can_allocate("bloodbinder_mastery", plague), "Blood Mage is closed after Plaguelord")
	GameState.new_character("bloodbinder", "Tip")
	runner.check(not TooltipText.passive("bloodbinder_pactbreaker").contains("+1 Pact"), "mechanic switch not printed")
	runner.check(TooltipText.passive("bloodbinder_c1").contains("Vitae"), "vitae_gain has a name")


func test_blood_rite_life_to_mana_and_vitae() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	runner.check(cp != null and cp.display_name() == "Vitae", "Crimson Pact mechanic, resource Vitae")
	var c := p.combatant
	var e := a.enemy(Vector3(0, 0, 2.5))
	await a.frames(2)
	c.mana = 0.0
	var life0 := c.life
	var ut := p.runner.activate(RITE, Vector3(0, 0, 3.0))
	runner.check(ut >= 0.0, "Blood Rite needs no mana")
	await a.wait(ut + 0.05)
	var paid := c.max_life() * 0.08
	runner.expect_near(cp.life_spent, paid, 0.01, "8% of maximum life spilled")
	runner.expect_near(life0 - c.life, paid, 1.0, "life went down by it (regeneration aside)")
	runner.expect_near(cp.mana_returned, paid * CrimsonPact.RITE_MANA, 0.01, "60% of it back as mana")
	runner.check(c.mana >= paid * CrimsonPact.RITE_MANA - 0.01, "the mana pool got it")
	runner.expect_near(cp.value, 8.0 * CrimsonPact.GAIN_PER_LIFE_PCT, 0.05, "spent life became Vitae (+16)")
	runner.check(_hurt(e), "the ring of blood strikes")
	runner.check(cp.rites == 1, "rite counted")
	# not enough life: refused
	c.life = c.max_life() * 0.05
	runner.check(p.runner.activate(RITE, Vector3(0, 0, 3.0)) < 0.0, "no rite without the life to spill")
	c.life = c.max_life()
	# Blood Mage: a wider ring, a cheaper exchange
	var far := a.enemy(Vector3(4.6, 0, 0))
	await a.frames(2)
	await a.activate(p, RITE, Vector3(0, 0, 3.0))
	runner.check(not _hurt(far), "4.6 m is outside the ring")
	c.stats.set_source("test_mage", {"blood_mage": 1.0})
	await a.activate(p, RITE, Vector3(0, 0, 3.0))
	runner.check(_hurt(far), "Blood Mage widens the ring")
	runner.expect_near(cp.exchange_rate(), CrimsonPact.MAGE_EXCHANGE, 0.001, "Blood Mage: cheaper exchange")
	c.stats.remove_source("test_mage")
	await a.cleanup()


func test_blood_exchange_pays_mana_with_life() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	var c := p.combatant
	var cost := p.runner.cost_of(DB.skill("life_theft"), GameState.activation_mods(THEFT))
	c.mana = 3.0
	var life0 := c.life
	runner.check(p.runner.can_afford(DB.skill("life_theft"), GameState.activation_mods(THEFT)),
		"the HUD sees the skill as affordable")
	var ut := p.runner.activate(THEFT, Vector3(0, 0, 6.0))
	runner.check(ut >= 0.0, "a skill without the mana is paid with life")
	runner.expect_near(c.mana, 0.0, 0.001, "the mana there was is used")
	runner.expect_near(life0 - c.life, (cost - 3.0) * CrimsonPact.EXCHANGE_RATE, 0.01, "life for the rest")
	runner.check(cp.exchanges == 1, "exchange counted")
	runner.expect_near(cp.value, cp.vitae_for_life(cost - 3.0), 0.01, "exchanged life became Vitae")
	# too little life: refused, nothing paid
	c.mana = 0.0
	c.life = 2.0
	runner.check(p.runner.activate(WAVE, Vector3(0, 0, 6.0)) < 0.0, "no exchange that would kill")
	runner.expect_near(c.life, 2.0, 0.001, "nothing was paid")
	runner.check(not p.runner.can_afford(DB.skill("plague_wave"), GameState.activation_mods(WAVE)), "HUD greys it")
	c.life = c.max_life()
	# vitae_gain scales every gain
	cp.value = 0.0
	c.stats.set_source("test_gain", {"vitae_gain": 50.0})
	cp.vitae(10.0)
	runner.expect_near(cp.value, 15.0, 0.01, "vitae_gain +50%")
	c.stats.remove_source("test_gain")
	await a.cleanup()


func test_life_theft_heals_and_overflows_into_vitae() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	var c := p.combatant
	var e1 := a.enemy(Vector3(0, 0, 5.0))
	var e2 := a.enemy(Vector3(2.0, 0, 7.0))
	await a.frames(2)
	c.life = c.max_life() * 0.5
	var life0 := c.life
	await a.activate(p, THEFT, Vector3(0, 0, 5.0))
	runner.check(_hurt(e1) and _hurt(e2), "the thread leaps between enemies")
	runner.check(c.life > life0, "Life Theft heals (%.1f → %.1f)" % [life0, c.life])
	runner.expect_near(cp.theft_heal, c.life - life0, 1.0, "heal tracked (regeneration aside)")
	# at full life the stolen blood becomes Vitae
	c.life = c.max_life()
	cp.value = 0.0
	var over := cp.steal(c.max_life() * 0.05)
	runner.expect_near(over, c.max_life() * 0.05, 0.01, "all of it overflows")
	runner.expect_near(cp.value, 5.0 * CrimsonPact.GAIN_PER_LIFE_PCT, 0.01, "overflow → Vitae (+10)")
	await a.cleanup()


func test_sacrificial_pact_binds_and_feeds_back() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	var c := p.combatant
	var e := a.enemy(Vector3(0, 0, 8.0))
	var e2 := a.enemy(Vector3(1.0, 0, 8.5))
	var out := a.enemy(Vector3(0, 0, 14.0))
	await a.frames(2)
	await a.activate(p, PACT, Vector3(0, 0, 8.0))
	runner.check(e.combatant.has_status("pact_bound") and e2.combatant.has_status("pact_bound"), "the area is bound")
	runner.check(not out.combatant.has_status("pact_bound"), "outside it nothing")
	runner.expect_near(e.combatant.status.magnitude("pact_bound"), CrimsonPact.PACT_MAG, 0.001,
		"20% more damage over time taken (no Vitae spent)")
	runner.check(cp.bound_count() == 2, "HUD counts the bound")
	runner.expect_near(e.combatant.status.dot_taken_mult(), 1.0 + CrimsonPact.PACT_MAG, 0.001, "DoT multiplier")
	# a full Vitae spend: a stronger, longer pact
	cp.value = 100.0
	await a.activate(p, PACT, Vector3(0, 0, 8.0))
	runner.expect_near(cp.value, 50.0, 0.5, "the pact spends 50 Vitae")
	runner.expect_near(e.combatant.status.magnitude("pact_bound"), CrimsonPact.PACT_MAG + CrimsonPact.PACT_MAG_SPEND,
		0.001, "a full spend: +30% more")
	runner.check(e.combatant.status.remaining("pact_bound") > CrimsonPact.PACT_TIME, "and 4 s longer")
	# DoT on a bound enemy hurts more
	var free := a.enemy(Vector3(30.0, 0, 0))
	await a.frames(1)
	var bound_dot: Dictionary = e2.combatant.status.tick(0.0)
	e2.combatant.apply_status("poison", 10.0, 3.0, c)
	free.combatant.apply_status("poison", 10.0, 3.0, c)
	bound_dot = e2.combatant.status.tick(0.5)
	var free_dot: Dictionary = free.combatant.status.tick(0.5)
	runner.check(float(bound_dot.get("chaos", 0.0)) > float(free_dot.get("chaos", 0.0)) * 1.3,
		"bound: poison ticks harder (%.2f vs %.2f)" % [float(bound_dot.get("chaos", 0.0)), float(free_dot.get("chaos", 0.0))])
	# a bound enemy dies: life and Vitae flow back
	c.life = c.max_life() * 0.5
	cp.value = 0.0
	var life0 := c.life
	ClassArena.crit_hit(c, e.combatant, 100000.0)
	runner.check(e.combatant.dead, "the bound enemy dies")
	runner.check(cp.pact_kills == 1, "pact kill counted")
	runner.expect_near(c.life - life0, c.max_life() * CrimsonPact.PACT_HEAL, 0.01, "heals 3% of maximum life")
	runner.expect_near(cp.value, CrimsonPact.PACT_VITAE, 0.01, "+8 Vitae")
	runner.check(cp.bursts == 0, "no burst without Pactbreaker")
	await a.cleanup()


func test_pactbreaker_burst_and_spend_heal() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	var c := p.combatant
	c.stats.set_source("test_pact", {"pact_burst": 1.0})
	var e := a.enemy(Vector3(0, 0, 8.0), 400.0)
	var near := a.enemy(Vector3(1.5, 0, 8.0))
	await a.frames(2)
	cp.bind(Vector3(0, 0, 8.0), 0.8)
	runner.check(e.combatant.has_status("pact_bound") and not near.combatant.has_status("pact_bound"), "one bound")
	ClassArena.crit_hit(c, e.combatant, 100000.0)
	runner.check(cp.bursts == 1, "the bound corpse bursts")
	runner.check(_hurt(near) and near.combatant.has_status("bleed"), "the burst strikes and bleeds its neighbour")
	# spending Vitae heals
	c.life = c.max_life() * 0.5
	cp.value = 50.0
	var life0 := c.life
	cp.spend(50.0)
	runner.expect_near(c.life - life0, 50.0 * CrimsonPact.SPEND_HEAL * c.max_life(), 0.01, "50 Vitae spent → 10% life")
	c.stats.remove_source("test_pact")
	await a.cleanup()


func test_plague_wave_spends_vitae_and_contagion() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("bloodbinder")
	await a.frames(3)
	var cp: CrimsonPact = p.class_resource
	var c := p.combatant
	var e := a.enemy(Vector3(0, 0, 5.0))
	await a.frames(2)
	cp.value = 40.0
	await a.activate(p, WAVE, Vector3(0, 0, 6.0))
	await a.wait(0.5)
	runner.check(_hurt(e), "the wave washes over the enemy")
	runner.expect_near(cp.value, 15.0, 0.5, "Plague Wave spends 25 Vitae")
	runner.check(SkillVfx.played.get("plague_wave", 0) > 0, "plague wave VFX played")
	# Plaguelord: the poisoned dead pass their poison on
	c.stats.set_source("test_plague", {"contagion": 2.0})
	var sick := a.enemy(Vector3(20.0, 0, 0), 400.0)
	var n1 := a.enemy(Vector3(21.5, 0, 0))
	var n2 := a.enemy(Vector3(20.0, 0, 2.0))
	var n3 := a.enemy(Vector3(23.5, 0, 0))
	await a.frames(2)
	sick.combatant.apply_status("poison", 20.0, 3.0, c)
	ClassArena.crit_hit(c, sick.combatant, 100000.0)
	runner.check(cp.contagions == 2, "the poison passes to the 2 nearest (%d)" % cp.contagions)
	runner.check(n1.combatant.has_status("poison") and n2.combatant.has_status("poison"), "the nearest two")
	runner.check(not n3.combatant.has_status("poison"), "not the third")
	runner.expect_near(n1.combatant.status.magnitude("poison"), 20.0 * CrimsonPact.CONTAGION_SHARE, 0.01,
		"60% of the poison")
	# Plague Wave always poisons under Plaguelord
	var w := a.enemy(Vector3(-3.0, 0, 5.0))
	await a.frames(2)
	var mods := GameState.activation_mods(WAVE)
	cp.modify_activation(DB.skill("plague_wave"), mods)
	runner.check(float(mods.get("status_chance_add", 0.0)) >= 100.0, "Plaguelord: the wave always poisons")
	runner.check(w != null, "dummy")
	c.stats.remove_source("test_plague")
	await a.cleanup()
