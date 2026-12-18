extends RefCounted
## FP-03: the Summoner – Soul Energy, Skeleton Warden, Soul Drain, Bone Explosion on remains, Army of the Dead,
## and the three masteries (Necromancer, Soulweaver, Bonecaller). documentation/gameplay/classes/SUMMONER.md

var runner

const WARDEN := 0
const DRAIN := 1
const BONES := 2
const ARMY := 3


func _kill(src: Combatant, c: Combatant) -> void:
	var h := HitData.new()
	h.source = src
	h.damage = {"physical": 1.0e6}
	h.can_be_evaded = false
	c.take_hit(h)


func test_class_data_and_tree() -> void:
	var c := DB.class_def("summoner")
	runner.check(c != null and c.roster == "core" and c.class_mechanic == "soul_energy", "Summoner is a core class with Soul Energy")
	runner.check(Array(c.starting_skills) == ["skeleton_warden", "soul_drain", "bone_explosion", "army_of_the_dead", "rift_step"],
		"four class skills and Rift Step")
	runner.check(Array(c.masteries) == ["Necromancer", "Soulweaver", "Bonecaller"], "three masteries")
	runner.check(DB.class_order().has("summoner"), "listed on the class screen")
	var t := DB.passive_tree
	runner.check(t.node("start_summoner") != null and t.node("start_summoner").class_id == "summoner", "own start node")
	for id in ["summoner_mastery", "summoner_soulweaver", "summoner_bonecaller"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "summoner", "%s is a Summoner mastery" % id)
	var base := ["start_summoner", "summoner_c0", "summoner_c1"]
	var necro := base + ["summoner_mastery"]
	runner.check(t.can_allocate("summoner_necro_cap", necro), "Necromancer's capstone follows it")
	runner.check(not t.can_allocate("summoner_bonecaller", necro + ["summoner_b0"]), "one mastery only")
	GameState.new_character("summoner", "Tip")
	runner.check(not TooltipText.passive("summoner_bonecaller").contains("Bone Chain"), "mechanic switch not printed")


func test_soul_energy_gains() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("summoner")
	await a.frames(3)
	var se: SoulEnergy = p.class_resource
	runner.check(se != null and se.display_name() == "Soul Energy", "Soul Energy mechanic")
	var e1 := a.enemy(Vector3(0, 0, 4.0), 50.0)
	await a.frames(2)
	_kill(p.combatant, e1.combatant)
	runner.expect_near(se.value, SoulEnergy.GAIN_KILL, 0.01, "own kill +10")
	runner.check(se.remains.size() == 1, "the dead leave remains")
	var e2 := a.enemy(Vector3(2, 0, 4.0), 50.0)
	await a.frames(2)
	e2.combatant.apply_status("mark_soul", -1.0, 8.0, p.combatant)
	_kill(p.combatant, e2.combatant)
	runner.expect_near(se.value, 2.0 * SoulEnergy.GAIN_KILL + SoulEnergy.GAIN_MARKED, 0.01, "a Soul-Marked kill +20")
	var m := Minions.raise(p, "skeleton_warden", Vector3(1, 0, 1), 0.0)
	var e3 := a.enemy(Vector3(-2, 0, 4.0), 50.0)
	await a.frames(2)
	var v0 := se.value
	_kill(m.combatant, e3.combatant)
	runner.expect_near(se.value - v0, SoulEnergy.GAIN_MINION_KILL, 0.01, "a minion's kill +6")
	var foreign := Combatant.new()
	var e4 := a.enemy(Vector3(-4, 0, 4.0), 50.0)
	await a.frames(2)
	v0 = se.value
	_kill(foreign, e4.combatant)
	runner.check(is_equal_approx(se.value, v0) and se.remains.size() == 4, "someone else's kill: remains, no soul")
	foreign.free()
	se.value = 0.0
	p.combatant.stats.set_source("test_soul", {"soul_gain": 50.0})
	var e5 := a.enemy(Vector3(0, 0, 6.0), 50.0)
	await a.frames(2)
	_kill(p.combatant, e5.combatant)
	runner.expect_near(se.value, SoulEnergy.GAIN_KILL * 1.5, 0.01, "soul_gain scales every gain")
	p.combatant.stats.remove_source("test_soul")
	await a.cleanup()


func test_skeleton_wardens_cap_and_stay() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("summoner")
	await a.frames(3)
	for i in 4:
		runner.check(await a.activate(p, WARDEN, Vector3(0, 0, 3)) >= 0.0, "warden %d raised" % (i + 1))
		await a.frames(2)
	await a.wait(0.3)
	runner.check(Minions.owned(p, "skeleton_warden").size() == 3, "three wardens at most (%d)" % Minions.owned(p, "skeleton_warden").size())
	p.combatant.stats.set_source("test_necro", {"minion_add": 1.0})
	await a.activate(p, WARDEN, Vector3(0, 0, 3))
	await a.wait(0.3)
	runner.check(Minions.owned(p, "skeleton_warden").size() == 4, "Necromancer: a fourth warden")
	await a.wait(1.0)
	runner.check(Minions.owned(p, "skeleton_warden").size() == 4, "wardens stay (no lifetime)")
	runner.check(int(SkillVfx.played.get("skeleton_warden", 0)) > 0, "the rising effect played")
	p.combatant.stats.remove_source("test_necro")
	await a.cleanup()


func test_soul_drain_marks_feeds_and_siphons() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("summoner")
	var e := a.enemy(Vector3(0, 0, 8.0))
	await a.frames(3)
	var se: SoulEnergy = p.class_resource
	await a.activate(p, DRAIN, e.global_position)
	await a.wait(0.6)
	runner.check(e.combatant.life < e.combatant.max_life() and e.combatant.has_status("mark_soul"), "Soul Drain hits and marks")
	runner.expect_near(se.value, SoulEnergy.GAIN_DRAIN, 0.01, "a drain hit feeds 3")
	p.combatant.stats.set_source("test_siphon", {"soul_siphon": 1.0})
	p.combatant.life = p.combatant.max_life() * 0.5
	var l0 := p.combatant.life
	await a.activate(p, DRAIN, e.global_position)
	await a.wait(0.6)
	runner.expect_near(se.value, 2.0 * SoulEnergy.GAIN_DRAIN + SoulEnergy.SIPHON_GAIN, 0.01, "Soulweaver feeds 2 more")
	runner.check(p.combatant.life > l0, "Soulweaver heals on the hit")
	p.combatant.stats.remove_source("test_siphon")
	await a.cleanup()


func test_bone_explosion_on_remains() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("summoner")
	p.combatant.stats.set_source("test_nocrit", {"crit_chance": -1000.0})
	var plain := a.enemy(Vector3(-4, 0, 6.0))
	var boosted := a.enemy(Vector3(4, 0, 6.0))
	await a.frames(3)
	var se: SoulEnergy = p.class_resource
	var d0 := plain.combatant.life
	seed(4242)  # same hit roll for both blasts: the comparison is about the remains, not the roll
	await a.activate(p, BONES, plain.global_position)
	await a.wait(0.3)
	var plain_dmg := d0 - plain.combatant.life
	runner.check(plain_dmg > 0.0 and se.remains_used == 0, "without remains: a plain blast (%.1f)" % plain_dmg)
	se.add_remains(Vector3(5.5, 0, 6.0))
	var b0 := boosted.combatant.life
	seed(4242)
	await a.activate(p, BONES, Vector3(4, 0, 7.0))
	await a.wait(0.3)
	var big := b0 - boosted.combatant.life
	runner.check(se.remains_used == 1 and se.remains.is_empty(), "the remains are consumed")
	runner.check(big > plain_dmg * 1.1, "remains blast hits harder (%.1f > %.1f)" % [big, plain_dmg])
	runner.expect_near(se.value, SoulEnergy.GAIN_REMAINS, 0.01, "remains feed 4")
	runner.check(int(SkillVfx.played.get("bone_explosion", 0)) >= 2, "bone effects played")
	# Bonecaller: a remains blast sets off two more remains in reach, one after another
	p.combatant.stats.set_source("test_bone", {"bone_chain": 2.0})
	for x in [0.0, 4.0, 8.0, 30.0]:
		se.add_remains(Vector3(x - 4.0, 0, 12.0))
	var far := a.enemy(Vector3(26, 0, 12.0))
	await a.frames(2)
	await a.activate(p, BONES, Vector3(-4, 0, 12.0))
	await a.wait(0.8)
	runner.check(se.chained_blasts == 2 and se.remains.size() == 1, "two chained blasts, the far remains left (%d, %d)" % [se.chained_blasts, se.remains.size()])
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()), "nothing beyond the chain is hit")
	p.combatant.stats.remove_source("test_bone")
	p.combatant.stats.remove_source("test_nocrit")
	await a.cleanup()


func test_army_of_the_dead() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("summoner")
	var e := a.enemy(Vector3(0, 0, 2.5))
	await a.frames(3)
	var se: SoulEnergy = p.class_resource
	Minions.raise(p, "skeleton_warden", Vector3(1, 0, -1), 0.0)
	se.value = 100.0
	p.combatant.stats.set_source("test_army", {"soul_ward": 1.0, "army_duration": 50.0})
	var e0 := e.combatant.life
	runner.check(await a.activate(p, ARMY, e.global_position) >= 0.0, "Army of the Dead used")
	await a.frames(3)
	var army := Minions.owned(p, "risen_soldier", true)
	runner.check(army.size() == 5, "five soldiers for 100 Energy (%d)" % army.size())
	runner.check(se.value < 1.0, "the Energy is spent")
	runner.check(Minions.owned(p, "skeleton_warden").size() == 1, "the warden stays: soldiers do not count against the cap")
	runner.check(army.size() > 0 and (army[0] as Enemy).lifetime > 13.5 and (army[0] as Enemy).lifetime <= 15.0,
		"Lord of the Grave: 15 s instead of 10")
	runner.check(e.combatant.life < e0, "the soul-wave hits")
	runner.check(p.combatant.has_status("warded"), "Soulweaver: spending wards the Summoner")
	runner.check(int(SkillVfx.played.get("army_of_the_dead", 0)) > 0, "the soul-wave effect played")
	p.combatant.stats.remove_source("test_army")
	await a.cleanup()
