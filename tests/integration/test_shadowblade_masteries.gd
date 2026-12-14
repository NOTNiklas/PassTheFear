extends RefCounted
## FP-01: the Shadowblade fully built – skills learned with level (Venom Fan, Umbral Cascade), the three
## mutually exclusive masteries (Phantom, Nightstalker, Venom Master) with their capstones, and the
## Nightstalker / Venom Master mechanics in ShadowResonance. documentation/gameplay/classes/SHADOWBLADE.md

var runner

const STEP := 2


func test_learnable_skills_unlock_with_level() -> void:
	GameState.new_character("shadowblade", "Learner")
	var c := DB.class_def("shadowblade")
	runner.check(Array(c.learnable_skills) == ["venom_fan", "umbral_cascade"], "two learnable skills")
	runner.check(DB.skill("venom_fan").unlock_level == 4 and DB.skill("umbral_cascade").unlock_level == 8,
		"unlock levels 4 and 8")
	runner.check(not GameState.class_skills().has("venom_fan"), "level 1: Venom Fan not yet")
	var msgs: Array = []
	var on_msg := func(t: String, _c: Color): msgs.append(t)
	EventBus.message.connect(on_msg)
	while GameState.level < 4:
		GameState.add_xp(GameState.xp_needed() - GameState.xp + 0.5)
	EventBus.message.disconnect(on_msg)
	runner.check(GameState.class_skills().has("venom_fan") and not GameState.class_skills().has("umbral_cascade"),
		"level 4: Venom Fan, not Umbral Cascade")
	runner.check(msgs.any(func(m: String) -> bool: return m.contains("Venom Fan")), "level-up names the new skill %s" % [msgs])
	runner.check(GameState.skills_learned_at(8) == ["umbral_cascade"], "Umbral Cascade arrives at level 8")
	GameState.swap_bar(3, "venom_fan")
	runner.check(GameState.skill_bar[3] == "venom_fan", "a learned skill goes on the bar")
	var d := GameState.to_dict()
	GameState.new_character("shadowblade", "Other")
	var notes := GameState.load_dict(d)
	runner.check(notes.is_empty() and GameState.skill_bar[3] == "venom_fan", "the bar keeps it through a save %s" % [notes])


func test_masteries_are_exclusive() -> void:
	var t := DB.passive_tree
	var ids := ["shadowblade_mastery", "shadowblade_nightstalker", "shadowblade_venom"]
	for id in ids:
		runner.check(t.node(id) != null and t.node(id).mastery == "shadowblade" and t.node(id).kind == "notable",
			"%s is a Shadowblade mastery" % id)
	for cap in ["shadowblade_phantom_cap", "shadowblade_nightstalker_cap", "shadowblade_venom_cap"]:
		runner.check(t.node(cap) != null and t.node(cap).mastery == "", "%s exists and is not a mastery" % cap)
	var base := ["start_shadowblade", "shadowblade_c0", "shadowblade_c1"]
	runner.check(t.can_allocate("shadowblade_mastery", base), "Phantom reachable from the spine")
	runner.check(t.can_allocate("shadowblade_n0", base) and t.can_allocate("shadowblade_v0", base),
		"both new branches start at the spine")
	var phantom := base + ["shadowblade_mastery"]
	runner.check(t.can_allocate("shadowblade_n0", phantom), "a rival branch's minor node stays open")
	runner.check(not t.can_allocate("shadowblade_nightstalker", phantom + ["shadowblade_n0"]),
		"Nightstalker refused while Phantom is held")
	runner.check(t.mastery_conflict("shadowblade_venom", phantom + ["shadowblade_v0"]) == "shadowblade_mastery",
		"the conflict names Phantom")
	runner.check(t.can_allocate("shadowblade_phantom_cap", phantom), "Phantom's capstone follows Phantom")
	runner.check(not t.can_allocate("shadowblade_venom_cap", phantom + ["shadowblade_v0"]),
		"a capstone needs its own mastery")
	var night := base + ["shadowblade_n0", "shadowblade_nightstalker"]
	runner.check(t.can_allocate("shadowblade_nightstalker_cap", night) and not t.can_allocate("shadowblade_mastery", night),
		"Nightstalker held: its capstone open, Phantom closed")
	# the tooltip explains the refusal
	GameState.new_character("shadowblade", "Tip")
	GameState.allocated = phantom.duplicate()
	GameState.passive_points = 3
	var tip := TooltipText.passive("shadowblade_nightstalker")
	runner.check(tip.contains("Mastery") and tip.contains("You follow Phantom"), "tooltip names the chosen mastery")


func test_nightstalker_step_marks_and_resets() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 3.0))
	await a.frames(3)
	var sr: ShadowResonance = p.class_resource
	await a.activate(p, STEP, e.global_position)
	runner.check(not e.combatant.has_status("mark_shadow"), "without Nightstalker the step leaves no mark")
	# no crits: a crit on the fresh mark would set off Phantom Burst, which consumes it (correct, but random)
	p.combatant.stats.set_source("test_mastery", {"step_marks": 1.0, "marked_kill_resets_step": 1.0,
		"crit_chance": -1000.0})
	# let the first step finish (the dash moves the body over physics frames; under load that takes longer)
	var t := 0.0
	while p.motor.mode != PlayerMotor.Mode.FREE and t < 3.0:
		await a.wait(0.05)
		t += 0.05
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	await a.wait(0.1)
	p.global_position = Vector3.ZERO
	runner.check(await a.activate(p, STEP, e.global_position) >= 0.0, "second step used")
	runner.check(e.combatant.has_status("mark_shadow") and sr.marks_from_steps >= 1, "Nightstalker: the step brands")
	runner.check(p.runner.cooldown_left("phantom_step") > 0.0, "Phantom Step on cooldown")
	var kh := HitData.new()
	kh.source = p.combatant
	kh.damage = {"physical": 1.0e6}
	kh.can_be_evaded = false
	e.combatant.take_hit(kh)
	runner.check(e.combatant.dead, "the marked enemy dies")
	runner.check(p.runner.cooldown_left("phantom_step") == 0.0 and sr.step_resets == 1, "the marked kill readies the step")
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func test_venom_master_burst() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var victim := a.enemy(Vector3(0, 0, 4.0), 100.0)
	var near := a.enemy(Vector3(1.5, 0, 4.5))
	var far := a.enemy(Vector3(9.0, 0, 4.0))
	await a.frames(3)
	var sr: ShadowResonance = p.class_resource
	var kill := func(c: Combatant):
		var h := HitData.new()
		h.source = p.combatant
		h.damage = {"physical": 1.0e6}
		h.can_be_evaded = false
		c.take_hit(h)
	# without the mastery nothing bursts
	victim.combatant.apply_status("poison", 2.0, 5.0, p.combatant)
	kill.call(victim.combatant)
	runner.check(sr.venom_bursts == 0 and is_equal_approx(near.combatant.life, near.combatant.max_life()), "no burst without Venom Master")
	p.combatant.stats.set_source("test_mastery", {"venom_burst": 1.0})
	var v2 := a.enemy(Vector3(0, 0, 4.0), 100.0)
	await a.frames(2)
	kill.call(v2.combatant)  # not poisoned: no burst
	runner.check(sr.venom_bursts == 0, "an unpoisoned kill does not burst")
	var v3 := a.enemy(Vector3(0, 0, 4.0), 100.0)
	await a.frames(2)
	v3.combatant.apply_status("poison", 2.0, 5.0, p.combatant)
	kill.call(v3.combatant)
	runner.check(sr.venom_bursts == 1, "a poisoned kill bursts")
	runner.check(near.combatant.life < near.combatant.max_life() and near.combatant.has_status("poison"),
		"the neighbour takes chaos damage and is poisoned")
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()) and not far.combatant.has_status("poison"),
		"enemies beyond 3 m are spared")
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func test_new_skills_in_combat() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	GameState.level = 8
	GameState.swap_bar(3, "venom_fan")
	GameState.swap_bar(4, "umbral_cascade")
	var target := a.enemy(Vector3(0, 0, 7.0))
	var close := a.enemy(Vector3(1.0, 0, 1.2))
	var beyond := a.enemy(Vector3(-5.0, 0, 4.0))  # 6.4 m: past the 5 m copy search, inside the cascade's 8 m
	await a.frames(3)
	var t0 := target.combatant.life
	await a.activate(p, 3, target.global_position)
	await a.wait(0.6)
	runner.check(target.combatant.life < t0, "Venom Fan's knives reach 7 m")
	var sr: ShadowResonance = p.class_resource
	sr.value = 100.0
	var s0 := ShadowCopy.spawned
	var c0 := close.combatant.life
	var b0 := beyond.combatant.life
	var spent := [0.0]
	var on_spend := func(ctx: Dictionary): spent[0] = maxf(spent[0], float(ctx.get("amount", 0.0)))  # decay also reports
	CombatEvents.subscribe("resource_consumed", on_spend)
	runner.check(await a.activate(p, 4, close.global_position) >= 0.0, "Umbral Cascade used")
	CombatEvents.unsubscribe("resource_consumed", on_spend)
	runner.expect_near(spent[0], 100.0, 0.01, "Umbral Cascade spends all 100 Energy")
	runner.check(close.combatant.life < c0, "the ring cuts the enemy beside the Shadowblade")
	await a.wait(1.2)
	runner.check(ShadowCopy.spawned - s0 == 5, "five copies for 100 Energy (%d)" % (ShadowCopy.spawned - s0))
	runner.check(beyond.combatant.life < b0, "a copy reaches the enemy 6.4 m away")
	runner.check(int(SkillVfx.played.get("umbral_cascade", 0)) > 0, "the cascade's effect played")
	await a.cleanup()
