extends RefCounted
## Skill engine rules: skill level, level scaling, attribute scaling, costs, cooldowns,
## cast speed, modifier capacity.

var runner


func _hit_base(skill: SkillDefinition, mods: Dictionary, stats: Stats) -> float:
	var c := Combatant.new()
	c.stats = stats
	c.level = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var h := DamageService.roll_skill_hit(c, skill, mods, rng)
	c.free()
	var total := 0.0
	for v in DamageService.debug_last["base"].values():
		total += float(v)
	return total if not h.is_crit else total


func _test_skill() -> SkillDefinition:
	var s := SkillDefinition.new()
	s.skill_id = "test_bolt"
	s.display_name = "Test Bolt"
	s.tags = PackedStringArray(["spell", "fire"])
	s.behavior = "nova"
	s.damage_type = "fire"
	s.base_damage_min = 10.0
	s.base_damage_max = 10.0
	s.base_crit = 0.0
	s.mana_cost = 10.0
	return s


func test_skill_level_follows_character_and_bonuses() -> void:
	GameState.new_character("sorcerer", "Lv")
	var sk := DB.skill("ember_lance")
	runner.check(GameState.skill_level(sk) == 1, "level 1 at start")
	GameState.add_xp(GameState.xp_needed(1) + 1.0)
	runner.check(GameState.skill_level(sk) == 2, "follows character level")
	GameState.stats.set_source("test", {"skill_level_all": 1.0, "skill_level_fire": 2.0, "skill_level_cold": 5.0})
	runner.check(GameState.skill_level(sk) == 5, "all + matching tag bonuses (2+1+2)")
	GameState.stats.set_source("test", {"skill_level_all": 99.0})
	runner.check(GameState.skill_level(sk) == sk.max_level, "clamped to max level")
	GameState.stats.remove_source("test")
	var mods := GameState.activation_mods(0)
	runner.check(int(mods["skill_level"]) == GameState.skill_level(GameState.skill_in_slot(0)), "activation mods carry the level")


func test_level_and_attribute_scaling() -> void:
	var sk := _test_skill()
	var st := Stats.new()
	var b1 := _hit_base(sk, {"skill_level": 1}, st)
	var b5 := _hit_base(sk, {"skill_level": 5}, st)
	runner.check(runner.near(b1, 10.0), "base at level 1 (%.2f)" % b1)
	runner.check(runner.near(b5, 10.0 * (1.0 + 0.12 * 4)), "+12%% per level (%.2f)" % b5)
	sk.scaling_attributes = {"int": 0.5}
	var c := Combatant.new()
	c.stats = st
	var rng := RandomNumberGenerator.new()
	var plain: float = DamageService.roll_skill_hit(c, sk, {"skill_level": 1}, rng).damage["fire"]
	st.set_source("attr", {"int": 40.0})
	var scaled: float = DamageService.roll_skill_hit(c, sk, {"skill_level": 1}, rng).damage["fire"]
	c.free()
	runner.check(runner.near(scaled / plain, 1.2, 0.001), "40 Int x 0.5%% = +20%% (%.3f)" % (scaled / plain))


func test_costs_and_modifier_capacity() -> void:
	var sk := _test_skill()
	runner.check(sk.mana_cost_at(10) == 10.0, "no cost growth by default")
	sk.mana_cost_growth = 0.05
	runner.check(runner.near(sk.mana_cost_at(3), 11.0), "+5%% cost per level")
	GameState.new_character("warrior", "Sockets")
	runner.check(GameState.modifier_capacity(0) == mini(GameState.MAX_SUPPORTS, GameState.skill_in_slot(0).modifier_slots), "capacity from skill")
	var ok := 0
	for sid in ["greater_impact", "widened_reach", "quick_channel"]:
		var it := ItemInstance.create("support_" + sid, 1)
		GameState.inventory.add(it)
		if GameState.socket_support(0, it):
			ok += 1
	runner.check(ok <= GameState.modifier_capacity(0), "never more supports than sockets (%d)" % ok)


func test_runner_cost_cooldown_and_cast_speed() -> void:
	GameState.new_character("sorcerer", "Runner")
	var actor := Node3D.new()
	runner.add_child(actor)
	var c := Combatant.new()
	c.stats = GameState.stats
	actor.add_child(c)
	c.reset_full()
	var ar := AbilityRunner.new()
	ar.actor = actor
	ar.combatant = c
	actor.add_child(ar)
	var slot := GameState.skill_bar.find("glacial_burst")
	var sk := DB.skill("glacial_burst")
	var mana0 := c.mana
	var t := ar.activate(slot, Vector3.ZERO)
	runner.check(t > 0.0, "activates")
	runner.check(runner.near(mana0 - c.mana, sk.mana_cost), "mana paid (%.1f)" % (mana0 - c.mana))
	runner.check(runner.near(ar.cooldown_left("glacial_burst"), sk.cooldown), "cooldown started")
	runner.check(ar.activate(slot, Vector3.ZERO) < 0.0, "blocked while on cooldown")
	var mods := GameState.activation_mods(slot)
	var base_t := ar.use_time(sk, mods)
	GameState.stats.set_source("test", {"cast_speed": 25.0, "cooldown_recovery": 100.0})
	runner.check(runner.near(ar.use_time(sk, mods), base_t / 1.25), "cast speed shortens use time")
	ar.cooldowns.clear()
	ar.activate(slot, Vector3.ZERO)
	runner.check(runner.near(ar.cooldown_left("glacial_burst"), sk.cooldown / 2.0), "100%% recovery halves cooldown")
	GameState.stats.remove_source("test")
	c.mana = 0.0
	ar.cooldowns.clear()
	runner.check(ar.activate(slot, Vector3.ZERO) < 0.0, "blocked without mana")
	actor.queue_free()
