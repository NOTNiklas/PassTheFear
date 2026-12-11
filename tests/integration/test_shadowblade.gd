extends RefCounted
## VS-02c: Shadowblade – data, Shadow Resonance (gains, decay, spend), shadow copies, every skill,
## the Phantom Burst / Blood Blaze reactions and a combat loop through the real AbilityRunner.
## documentation/gameplay/classes/SHADOWBLADE.md

var runner

const THRUST := 0
const BLADE := 1
const STEP := 2
const MARK := 3


func test_shadowblade_data() -> void:
	var c := DB.class_def("shadowblade")
	runner.check(c != null and c.roster == "core", "Shadowblade is a core-roster class")
	runner.check(c.class_mechanic == "shadow_resonance", "Shadowblade uses Shadow Resonance")
	runner.check(DB.class_order().has("shadowblade"), "Shadowblade is selectable")
	runner.check(Array(c.starting_skills).slice(0, 4) == ["shadow_thrust", "blood_blade", "phantom_step",
		"deadly_mark"], "Shadowblade bar")
	runner.check(c.masteries.has("Phantom") and c.mechanic_description != "", "masteries and mechanic text")
	runner.check(DB.passive_tree.start_for_class("shadowblade") == "start_shadowblade", "Shadowblade start node")
	runner.check(DB.passive_tree.can_allocate("shadowblade_c0", ["start_shadowblade"]), "class area next to the start")
	runner.check(DB.passive_tree.can_allocate("ranger_in", ["start_shadowblade"]), "start links into the tree")
	var m := DB.passive_tree.node("shadowblade_mastery")
	runner.check(m != null and m.kind == "notable" and m.stats.has("shadow_copy_add"), "Phantom mastery hook")
	runner.check(DB.skill("blood_blade").class_resource_spend == 40.0, "Blood Blade spends Shadow Energy")
	runner.check(DB.skill("shadow_thrust").status_effect == "poison", "Shadow Thrust poisons")
	runner.check(DB.skill("deadly_mark").extra_status == "poison", "Deadly Mark also poisons")
	runner.check(DB.reaction("phantom_burst") != null and DB.reaction("blood_blaze") != null, "class reactions")
	runner.check(DB.item("shade_dagger") != null, "starting dagger exists")
	runner.check(c.base_dexterity > c.base_strength and c.base_dexterity > c.base_intelligence, "Dexterity class")


func test_resonance_gains_and_decay() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 2))
	await a.frames(2)
	var sr: ShadowResonance = p.class_resource
	runner.check(sr != null, "Shadowblade player has Shadow Resonance")
	ClassArena.crit_hit(p.combatant, e.combatant, 5.0)
	runner.expect_near(sr.value, ShadowResonance.GAIN_CRIT, 0.001, "critical hit")
	e.combatant.apply_status("mark_shadow", -1.0, 5.0, p.combatant)
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 3.0}
	h.can_be_evaded = false
	e.combatant.take_hit(h)
	runner.expect_near(sr.value, ShadowResonance.GAIN_CRIT + ShadowResonance.GAIN_MARKED, 0.001, "hit on a marked enemy")
	# enemies' hits never feed it
	var eh := HitData.new()
	eh.source = e.combatant
	eh.damage = {"physical": 1.0}
	eh.is_crit = true
	eh.can_be_evaded = false
	p.combatant.take_hit(eh)
	runner.expect_near(sr.value, ShadowResonance.GAIN_CRIT + ShadowResonance.GAIN_MARKED, 0.001, "only own hits")
	var weak := a.enemy(Vector3(2, 0, 2), 1.0)
	await a.frames(1)
	var before := sr.value
	var kh := HitData.new()
	kh.source = p.combatant
	kh.damage = {"physical": 500.0}
	kh.can_be_evaded = false
	weak.combatant.take_hit(kh)
	runner.check(weak.combatant.dead, "weak enemy died")
	runner.expect_near(sr.value - before, ShadowResonance.GAIN_KILL, 0.001, "kill")
	var v := sr.value
	sr._process(ShadowResonance.IDLE_DELAY + 1.0)
	runner.check(sr.value < v, "decays when idle")
	await a.cleanup()


func test_copies_rules() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	await a.frames(2)
	var sr: ShadowResonance = p.class_resource
	runner.check(sr.copies_for(40.0, 40.0) == 2, "full spend: two copies")
	runner.check(sr.copies_for(25.0, 40.0) == 1, "partial spend: one copy")
	runner.check(sr.copies_for(10.0, 40.0) == 0, "too little: none")
	runner.expect_near(sr.copy_mult(), ShadowResonance.COPY_MULT, 0.001)
	p.combatant.stats.set_source("test_mastery", {"shadow_copy_add": 1.0, "shadow_copy_damage": 25.0})
	runner.check(sr.copies_for(40.0, 40.0) == 3, "Phantom: one more copy at a full spend")
	runner.check(sr.copies_for(25.0, 40.0) == 1, "Phantom bonus needs a full spend")
	runner.expect_near(sr.copy_mult(), ShadowResonance.COPY_MULT * 1.25, 0.001)
	p.combatant.stats.remove_source("test_mastery")
	await a.cleanup()


func test_blood_blade_spend_summons_shadow_copies() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e1 := a.enemy(Vector3(0, 0, 1.8))
	var e2 := a.enemy(Vector3(2.4, 0, 3.2))
	await a.frames(3)
	var sr: ShadowResonance = p.class_resource
	sr.value = 100.0
	var spawned0 := ShadowCopy.spawned
	var struck0 := ShadowCopy.struck
	p.combatant.restore_mana(1000.0)
	runner.check(p.runner.activate(BLADE, e1.global_position) > 0.0, "Blood Blade used")
	runner.expect_near(sr.value, 60.0, 0.001, "Blood Blade spends 40")
	await a.wait(0.6)
	runner.check(ShadowCopy.spawned - spawned0 == 2, "two shadow copies (%d)" % (ShadowCopy.spawned - spawned0))
	var e2_before := e2.combatant.life
	await a.wait(0.8)
	runner.check(ShadowCopy.struck - struck0 >= 2, "copies struck (%d)" % (ShadowCopy.struck - struck0))
	runner.check(e2.combatant.life < e2_before or e2.combatant.life < e2.combatant.max_life(),
		"the enemy beyond the arc is struck by a copy")
	# no Energy: no copies, no bonus
	sr.value = 0.0
	var s1 := ShadowCopy.spawned
	await a.activate(p, BLADE, e1.global_position)
	await a.wait(0.4)
	runner.check(ShadowCopy.spawned == s1, "no Energy: no copies")
	await a.cleanup()


func test_copies_do_not_echo_themselves() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 1.8))
	await a.frames(3)
	var s0 := ShadowCopy.spawned
	a.cast(p, BLADE, e.global_position, {"shadow_copies": 1, "shadow_copy_mult": 0.5})
	await a.wait(1.0)
	runner.check(ShadowCopy.spawned - s0 == 1, "one copy, and it does not spawn more")
	await a.cleanup()


func test_shadow_thrust_and_blood_blade_hit() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 1.8))
	await a.frames(3)
	a.cast(p, THRUST, e.global_position)
	var after_thrust := e.combatant.life
	runner.check(after_thrust < e.combatant.max_life(), "Shadow Thrust hits")
	a.cast(p, BLADE, e.global_position, {"status_chance_add": 100.0})
	runner.check(e.combatant.life < after_thrust, "Blood Blade hits")
	runner.check(e.combatant.has_status("bleed"), "Blood Blade bleeds")
	a.cast(p, THRUST, e.global_position, {"status_chance_add": 100.0})
	runner.check(e.combatant.has_status("poison"), "Shadow Thrust poisons")
	await a.cleanup()


func test_phantom_step_dashes_through_and_feeds_energy() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 3))
	await a.frames(3)
	var sr: ShadowResonance = p.class_resource
	await a.activate(p, STEP, Vector3(0, 0, 8))
	await a.wait(0.3)
	runner.check(p.global_position.z > 4.0, "Phantom Step moved the Shadowblade (z %.1f)" % p.global_position.z)
	runner.check(e.combatant.life < e.combatant.max_life(), "the enemy on the path is struck")
	runner.check(sr.value >= ShadowResonance.GAIN_STEP - 0.001, "struck enemies feed Shadow Energy (%.1f)" % sr.value)
	await a.cleanup()


func test_deadly_mark_and_phantom_burst() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 6))
	var near := a.enemy(Vector3(1.5, 0, 6.5))
	var outside := a.enemy(Vector3(6, 0, 6))
	await a.frames(3)
	ReactionManager.reset_state()
	a.cast(p, MARK, e.global_position)
	await a.wait(0.5)
	runner.check(e.combatant.has_status("mark_shadow") and near.combatant.has_status("mark_shadow"), "area marked")
	runner.check(e.combatant.has_status("poison"), "Deadly Mark poisons")
	runner.check(not outside.combatant.has_status("mark_shadow"), "outside unmarked")
	runner.expect_near(e.combatant.damage_taken_mult("physical"), 1.1, 0.001, "marked enemies take 10 % more")
	var near_life := near.combatant.life
	ClassArena.crit_hit(p.combatant, e.combatant, 10.0)
	runner.check(int(ReactionManager.fired.get("phantom_burst", 0)) == 1, "a crit detonates the mark")
	runner.check(not e.combatant.has_status("mark_shadow"), "Phantom Burst consumes the mark")
	runner.check(near.combatant.life < near_life, "the burst hits nearby foes")
	await a.cleanup()


func test_blood_blaze() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 3))
	await a.frames(3)
	ReactionManager.reset_state()
	e.combatant.apply_status("bleed", 3.0, 4.0, p.combatant)
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"fire": 6.0}
	h.can_be_evaded = false
	e.combatant.take_hit(h)
	runner.check(int(ReactionManager.fired.get("blood_blaze", 0)) == 1, "fire on a bleeding enemy: Blood Blaze")
	runner.check(not e.combatant.has_status("bleed"), "the bleed is consumed")
	runner.check(e.combatant.has_status("burn"), "and turns into a burn")
	await a.cleanup()


func test_shadowblade_combat_loop() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("shadowblade")
	var e := a.enemy(Vector3(0, 0, 1.8), 300.0)
	await a.frames(3)
	var sr: ShadowResonance = p.class_resource
	var s0 := ShadowCopy.spawned
	var order := [MARK, THRUST, THRUST, THRUST, BLADE]
	for i in 40:
		if e.combatant.dead:
			break
		await a.activate(p, order[i % order.size()], e.global_position)
		await a.wait(0.15)
	runner.check(e.combatant.dead, "Shadowblade killed the enemy")
	runner.check(sr.copies_summoned > 0 or ShadowCopy.spawned > s0 or sr.value > 0.0, "Shadow Energy was built")
	await a.cleanup()
