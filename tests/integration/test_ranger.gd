extends RefCounted
## FP-04: the Ranger – Hunter's Instinct, Piercing Shot, Explosive Arrow, Poison Trap, Volley and the three
## masteries (Sharpshooter, Trapper, Elemental Hunter). documentation/gameplay/classes/RANGER.md

var runner

const PIERCE := 0
const EXPLOSIVE := 1
const TRAP := 2
const VOLLEY := 3


## A hit from `src` onto `tgt` loosed at `from` through the real damage pipeline.
func _hit(src: Combatant, tgt: Combatant, from: Vector3, crit: bool = false, amount: float = 1.0) -> void:
	var h := HitData.new()
	h.source = src
	h.damage = {"physical": amount}
	h.is_crit = crit
	h.is_attack = true
	h.origin = from
	h.can_be_evaded = false
	tgt.take_hit(h)


func _arrows(p: Node) -> int:
	var n := 0
	for ch in p.get_tree().current_scene.get_children():
		if ch is Projectile and not ch.is_queued_for_deletion():
			n += 1
	return n


func test_class_data_and_tree() -> void:
	var c := DB.class_def("ranger")
	runner.check(c != null and c.roster == "core" and c.class_mechanic == "hunters_instinct",
		"Ranger is a core class with Hunter's Instinct")
	runner.check(Array(c.starting_skills) == ["piercing_shot", "explosive_arrow", "poison_trap", "arrow_volley", "rift_step"],
		"four class skills and Rift Step")
	runner.check(Array(c.masteries) == ["Sharpshooter", "Trapper", "Elemental Hunter"], "three masteries")
	runner.check(DB.class_order().find("ranger") == 4, "listed with the core classes")
	runner.check(DB.skill("venom_arrow").unlock_level == 4 and DB.skill("arrow_rain").unlock_level == 8,
		"the old bow skills are learnable")
	var t := DB.passive_tree
	for id in ["ranger_sharpshooter", "ranger_trapper", "ranger_elemental"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "ranger", "%s is a Ranger mastery" % id)
	var spine := ["start_ranger", "ranger_s0", "ranger_s1", "ranger_s2", "ranger_s3"]
	var trap := spine + ["ranger_t0", "ranger_trapper"]
	runner.check(t.can_allocate("ranger_trap_cap", trap), "Trapper's capstone follows it")
	runner.check(t.can_allocate("ranger_e0", trap), "the Elemental Hunter's way stays open")
	runner.check(not t.can_allocate("ranger_elemental", trap + ["ranger_e0"]), "one mastery only")
	GameState.new_character("ranger", "Tip")
	runner.check(not TooltipText.passive("ranger_trapper").contains("Trap Snare"), "mechanic switch not printed")
	runner.check(TooltipText.passive("ranger_trapper").contains("Traps"), "trap_add has a name")


func test_instinct_gains() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("ranger")
	var e := a.enemy(Vector3(0, 0, 12.0))
	await a.frames(3)
	var hi: HuntersInstinct = p.class_resource
	runner.check(hi != null and hi.display_name() == "Hunter's Instinct", "Hunter's Instinct mechanic")
	_hit(p.combatant, e.combatant, e.global_position + Vector3(0, 0, -3.0))
	runner.expect_near(hi.value, HuntersInstinct.GAIN_HIT, 0.01, "a close hit +1")
	_hit(p.combatant, e.combatant, Vector3.ZERO)
	runner.expect_near(hi.value, HuntersInstinct.GAIN_HIT + HuntersInstinct.GAIN_FAR, 0.01, "a hit from 12 m +3")
	runner.check(hi.far_hits == 1, "counted as a long shot")
	var v0 := hi.value
	_hit(p.combatant, e.combatant, Vector3.ZERO, true)
	runner.expect_near(hi.value - v0, HuntersInstinct.GAIN_FAR + HuntersInstinct.GAIN_CRIT, 0.01, "a critical hit +4 more")
	e.combatant.apply_status("mark_quarry", -1.0, 8.0, p.combatant)
	v0 = hi.value
	_hit(p.combatant, e.combatant, Vector3.ZERO)
	runner.expect_near(hi.value - v0, HuntersInstinct.GAIN_FAR + HuntersInstinct.GAIN_MARKED, 0.01, "a marked target +2 more")
	v0 = hi.value
	_hit(p.combatant, e.combatant, Vector3.ZERO, false, 1.0e7)
	runner.check(e.combatant.dead and hi.quarries == 1, "the quarry dies")
	runner.expect_near(hi.value - v0, HuntersInstinct.GAIN_FAR + HuntersInstinct.GAIN_MARKED + HuntersInstinct.GAIN_QUARRY,
		0.01, "a marked kill +10")
	var foreign := Combatant.new()
	var e2 := a.enemy(Vector3(3, 0, 12.0))
	await a.frames(2)
	v0 = hi.value
	_hit(foreign, e2.combatant, Vector3.ZERO)
	runner.check(is_equal_approx(hi.value, v0), "someone else's hit gives nothing")
	foreign.free()
	hi.value = 0.0
	p.combatant.stats.set_source("test_gain", {"instinct_gain": 50.0})
	_hit(p.combatant, e2.combatant, Vector3.ZERO)
	runner.expect_near(hi.value, HuntersInstinct.GAIN_FAR * 1.5, 0.01, "instinct_gain scales every gain")
	p.combatant.stats.remove_source("test_gain")
	await a.cleanup()


func test_piercing_shot_pierces_and_marks() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("ranger")
	var row := []
	for z in [10.0, 12.0, 14.0]:
		row.append(a.enemy(Vector3(0, 0, z)))
	await a.frames(3)
	var hi: HuntersInstinct = p.class_resource
	runner.check(await a.activate(p, PIERCE, Vector3(0, 0, 10.0)) >= 0.0, "Piercing Shot loosed")
	await a.wait(0.8)
	var marked := 0
	for e in row:
		if e.combatant.life < e.combatant.max_life() and e.combatant.has_status("mark_quarry"):
			marked += 1
	runner.check(marked == 3, "the arrow drives through all three and marks them (%d)" % marked)
	runner.check(hi.far_hits >= 3 and hi.value >= 3.0 * HuntersInstinct.GAIN_FAR, "long shots feed Instinct (%.1f)" % hi.value)
	runner.check(int(SkillVfx.played.get("piercing_shot", 0)) > 0, "the release effect played")
	# Sharpshooter: with 40+ Instinct the shot pays 30 for more damage and pierce
	p.combatant.stats.set_source("test_deadeye", {"deadeye": 1.0})
	hi.value = 50.0
	await a.activate(p, PIERCE, Vector3(0, 0, 10.0))
	runner.check(hi.deadeye_shots == 1, "a deadeye shot")
	runner.check(hi.value < 50.0 - HuntersInstinct.DEADEYE_COST + 15.0, "it paid 30 Instinct (%.1f)" % hi.value)
	hi.value = 10.0
	await a.activate(p, PIERCE, Vector3(0, 0, 10.0))
	runner.check(hi.deadeye_shots == 1, "below 40 Instinct no deadeye")
	p.combatant.stats.remove_source("test_deadeye")
	await a.cleanup()


func test_explosive_arrow_bursts() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("ranger")
	var target := a.enemy(Vector3(0, 0, 8.0))
	var near := a.enemy(Vector3(1.6, 0, 8.4))
	var far := a.enemy(Vector3(6.0, 0, 8.0))
	await a.frames(3)
	runner.check(await a.activate(p, EXPLOSIVE, target.global_position) >= 0.0, "Explosive Arrow loosed")
	await a.wait(0.8)
	runner.check(target.combatant.life < target.combatant.max_life(), "the arrow strikes")
	runner.check(near.combatant.life < near.combatant.max_life(), "the burst hits the neighbour")
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()), "nothing beyond 2.5 m")
	runner.check(int(SkillVfx.played.get("explosive_arrow_impact", 0)) > 0, "the burst effect played")
	# Elemental Hunter: the damage splits into fire, cold and lightning
	p.combatant.stats.set_source("test_elem", {"elemental_arrows": 1.0})
	await a.activate(p, EXPLOSIVE, target.global_position)
	await a.wait(0.8)
	var res: Dictionary = DamageService.debug_last.get("result", {})
	runner.check(res.has("fire") and res.has("cold") and res.has("lightning") and not res.has("physical"),
		"split into three elements (%s)" % str(res.keys()))
	p.combatant.stats.remove_source("test_elem")
	await a.cleanup()


func test_poison_trap() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("ranger")
	await a.frames(3)
	var hi: HuntersInstinct = p.class_resource
	for i in 4:
		await a.activate(p, TRAP, Vector3(-6.0 + 3.0 * i, 0, 6.0))
	await a.frames(2)
	runner.check(Trap.owned(p, "poison_trap").size() == 3, "three traps at most (%d)" % Trap.owned(p, "poison_trap").size())
	p.combatant.stats.set_source("test_trapper", {"trap_add": 1.0, "trap_snare": 1.0})
	await a.activate(p, TRAP, Vector3(6.0, 0, 6.0))
	await a.frames(2)
	runner.check(Trap.owned(p, "poison_trap").size() == 4, "Trapper: a fourth trap")
	await a.wait(Trap.ARM_TIME + 0.2)
	runner.check(hi.traps_sprung == 0, "no enemy, no trigger")
	var prey := a.enemy(Vector3(6.0, 0, 6.8))
	await a.wait(0.8)
	runner.check(hi.traps_sprung == 1 and Trap.owned(p, "poison_trap").size() == 3, "the trap springs on the prey (%d, %d, snare %.0f)" % [hi.traps_sprung, Trap.owned(p, "poison_trap").size(), hi.stat("trap_snare")])
	runner.check(prey.combatant.life < prey.combatant.max_life(), "the cloud hurts")
	runner.check(prey.combatant.has_status("chill"), "Trapper: the snare chills")
	runner.check(hi.value >= HuntersInstinct.GAIN_TRAP + HuntersInstinct.GAIN_SNARE, "a sprung trap feeds Instinct (%.1f)" % hi.value)
	runner.check(int(SkillVfx.played.get("poison_trap_burst", 0)) > 0, "the burst effect played")
	p.combatant.stats.remove_source("test_trapper")
	await a.cleanup()


func test_volley_spends_instinct() -> void:
	var a := ClassArena.new(runner)
	var p := a.player("ranger")
	await a.frames(3)
	var hi: HuntersInstinct = p.class_resource
	var before := _arrows(p)
	await a.activate(p, VOLLEY, Vector3(0, 0, 8.0))
	var plain := _arrows(p) - before
	await a.wait(1.0)
	hi.value = 100.0
	before = _arrows(p)
	p.runner.cooldowns.clear()
	p.combatant.restore_mana(1000.0)
	p.runner.activate(VOLLEY, Vector3(0, 0, 8.0))
	await a.wait(DB.skill("arrow_volley").cast_time + 0.05)
	var full := _arrows(p) - before
	runner.check(hi.value < 1.0, "the Instinct is spent")
	runner.check(full >= plain + 4, "more arrows at full Instinct (%d vs %d)" % [full, plain])
	runner.check(int(SkillVfx.played.get("arrow_volley", 0)) >= 2, "the volley effect played")
	await a.cleanup()
