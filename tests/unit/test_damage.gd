extends RefCounted

var runner


func _combatant(life: float, extra: Dictionary = {}) -> Combatant:
	var c := Combatant.new()
	var s := {"life": life}
	s.merge(extra)
	c.stats.set_source("base", s)
	c.life = c.max_life()
	c.rng.seed = 7
	return c


func test_armor_and_resist_formulas() -> void:
	runner.check(runner.near(DamageService.armor_reduction(80.0, 10.0), 0.5), "armor 80 vs 10 -> 50%")
	runner.check(DamageService.armor_reduction(100000.0, 1.0) <= DamageService.ARMOR_CAP, "armor cap")
	runner.check(runner.near(DamageService.resist_mult(75.0), 0.25), "res 75")
	runner.check(runner.near(DamageService.resist_mult(90.0), 0.25), "res capped at 75")
	runner.check(runner.near(DamageService.resist_mult(-50.0), 1.5), "negative res")


func test_stats_inc_and_more() -> void:
	var s := Stats.new()
	s.set_source("a", {"life": 100.0, "life_inc": 20.0})
	s.set_source("b", {"life": 50.0, "life_inc": 30.0})
	s.set_more("k", {"life": -25.0})
	runner.check(runner.near(s.get_stat("life"), 150.0 * 1.5 * 0.75), "life = flat*inc*more")
	s.remove_source("b")
	runner.check(runner.near(s.get_stat("life"), 100.0 * 1.2 * 0.75), "source removal")
	s.set_source("r", {"res_all": 10.0, "res_fire": 5.0})
	runner.check(runner.near(s.get_stat("res_fire"), 15.0), "res_all adds to elemental")


func test_spell_hit_pipeline() -> void:
	var src := _combatant(100.0, {"damage_fire": 50.0, "damage_spell": 50.0})
	var tgt := _combatant(1000.0, {"res_fire": 50.0})
	var sk := SkillDefinition.new()
	sk.skill_id = "t"
	sk.tags = PackedStringArray(["spell", "fire"])
	sk.damage_type = "fire"
	sk.base_damage_min = 10.0
	sk.base_damage_max = 10.0
	sk.base_crit = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var hit := DamageService.roll_skill_hit(src, sk, {"damage_more": 20.0}, rng)
	runner.check(runner.near(hit.damage["fire"], 10.0 * 2.0 * 1.2), "10 base * (1+100%) * 1.2 more = 24")
	var dealt := DamageService.apply_hit(hit, tgt)
	runner.check(runner.near(dealt, 12.0), "50%% fire res halves it, got %s" % dealt)
	runner.check(runner.near(tgt.life, 988.0), "life reduced")


func test_shock_and_death() -> void:
	var tgt := _combatant(20.0)
	tgt.add_status("shock", {"inc": 0.2, "time": 4.0})
	var hit := HitData.new()
	hit.damage = {"chaos": 10.0}
	hit.can_be_evaded = false
	var dealt := DamageService.apply_hit(hit, tgt)
	runner.check(runner.near(dealt, 12.0), "shock +20%")
	DamageService.apply_hit(hit, tgt)
	runner.check(tgt.dead and tgt.life == 0.0, "dies at 0 life")
	runner.check(DamageService.apply_hit(hit, tgt) == 0.0, "dead targets take no damage")


func test_dot_ticks() -> void:
	var tgt := _combatant(100.0)
	tgt.add_status("burn", {"dps": 10.0, "time": 1.0})
	for i in 10:
		tgt.tick(0.1)
	runner.check(runner.near(tgt.life, 90.0, 0.6), "burn 10 dps for 1s, life %s" % tgt.life)
	tgt.tick(0.1)
	runner.check(not tgt.statuses.has("burn"), "burn expired")
