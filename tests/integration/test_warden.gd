extends RefCounted
## Day 10: Warden class – data, Combat Focus (gain, decay, spend), the four actives, and a short
## combat loop through the real AbilityRunner.

var runner
var _root: Node3D

const STRIKE := 0     # heavy_strike
const SHATTER := 1    # shattering_blow
const BREAKER := 2    # ground_breaker
const SHOUT := 3      # challenging_shout
const IRONSKIN := 4   # ironskin


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Warden")
	_root = Node3D.new()
	runner.add_child(_root)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	_root.add_child(floor)
	var p := Player.new()
	_root.add_child(p)
	p.global_position = Vector3.ZERO
	p.visual.face(Vector3(0, 0, 1), true)
	return p


func _enemy(pos: Vector3, life := 20000.0) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 1)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.combatant.stats.set_source("test", {"evasion": -100000.0, "life": life})
	e.combatant.reset_full()
	return e


func _cast(p: Player, slot: int, point: Vector3, mods := {}) -> void:
	var m := GameState.activation_mods(slot)
	m.merge(mods, true)
	SkillExecutor.execute(GameState.skill_in_slot(slot), m, p, point)


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_warden_data() -> void:
	var c := DB.class_def("warden")
	runner.check(c != null and c.roster == "core", "Warden is a core-roster class")
	runner.check(c.class_mechanic == "combat_focus", "Warden uses Combat Focus")
	runner.check(DB.class_order()[0] == "warden", "Warden listed first")
	for sid in ["shattering_blow", "ironskin", "challenging_shout", "ground_breaker"]:
		runner.check(c.starting_skills.has(sid), "Warden starts with %s" % sid)
	runner.check(DB.passive_tree.start_for_class("warden") == "start_warden", "Warden start node")
	runner.check(DB.passive_tree.can_allocate("warrior_in", ["start_warden"]), "Warden start links into the tree")
	runner.check(DB.status("taunted") != null, "taunted status exists")


func test_focus_gain_decay_and_spend() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.6))
	await _frames(3)
	var f: CombatFocus = p.class_resource
	runner.check(f != null, "Warden player has Combat Focus")
	_cast(p, STRIKE, e.global_position)
	runner.expect_near(f.value, CombatFocus.GAIN_MELEE_HIT, 0.001)
	var h := HitData.new()
	h.source = e.combatant
	h.damage = {"physical": 1.0}
	h.can_be_evaded = false
	p.combatant.take_hit(h)
	runner.expect_near(f.value, CombatFocus.GAIN_MELEE_HIT + CombatFocus.GAIN_TAKEN, 0.001)
	f.gain(50.0)
	var before := f.value
	f._process(CombatFocus.IDLE_DELAY - 0.1)
	runner.expect_near(f.value, before, 0.001)
	f._process(1.0)  # now idle > delay: decays for this frame
	runner.expect_near(f.value, before - CombatFocus.DECAY_PER_SEC, 0.001)
	# spending scales the skill's spend_bonus
	f.value = 20.0
	var mods := {}
	p.runner._spend_class_resource(DB.skill("shattering_blow"), mods)
	runner.expect_near(float(mods["resource_ratio"]), 0.5, 0.001)
	runner.expect_near(float(mods["damage_more"]), 50.0, 0.001)
	runner.expect_near(float(mods["status_chance_add"]), 37.5, 0.001)
	runner.expect_near(f.value, 0.0, 0.001)
	await _cleanup()


func test_shattering_blow_hits_harder_with_focus() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.6))
	await _frames(3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var sk := DB.skill("shattering_blow")
	var plain := DamageService.roll_skill_hit(p.combatant, sk, GameState.activation_mods(SHATTER), rng).total()
	rng.seed = 11
	var focused := DamageService.roll_skill_hit(p.combatant, sk, {"damage_more": 100.0, "skill_level": 1}, rng).total()
	runner.check(focused > plain * 1.9, "full Focus doubles Shattering Blow (%.1f vs %.1f)" % [focused, plain])
	await _cleanup()


func test_ironskin_scales_with_focus() -> void:
	var p := _arena()
	await _frames(2)
	_cast(p, IRONSKIN, p.global_position)
	runner.expect_near(float(p.combatant.stats.sources()["buff:ironskin"]["armor_inc"]), 60.0, 0.001)
	_cast(p, IRONSKIN, p.global_position, {"buff_scale": 1.0})
	runner.expect_near(float(p.combatant.stats.sources()["buff:ironskin"]["armor_inc"]), 120.0, 0.001)
	await _cleanup()


func test_challenging_shout_taunts_and_builds_focus() -> void:
	var p := _arena()
	var a := _enemy(Vector3(3, 0, 0))
	var b := _enemy(Vector3(-2, 0, 3))
	var far := _enemy(Vector3(15, 0, 0))
	await _frames(3)
	_cast(p, SHOUT, p.global_position)
	runner.check(a.combatant.has_status("taunted") and b.combatant.has_status("taunted"), "enemies in 6 m taunted")
	runner.check(not far.combatant.has_status("taunted"), "distant enemy not taunted")
	runner.check(a.target == p and b.target == p, "taunted enemies target the Warden")
	runner.expect_near(p.class_resource.value, CombatFocus.GAIN_TAUNT * 2.0, 0.001)
	runner.expect_near(a.combatant.life, a.combatant.max_life(), 0.001)
	# a taunted enemy ignores a different attacker
	var decoy := Node3D.new()
	_root.add_child(decoy)
	a._aggro(decoy)
	runner.check(a.target == p, "taunt holds against other aggro")
	await _cleanup()


func test_ground_breaker_leaves_enemies_brittle() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 4))
	await _frames(3)
	_cast(p, BREAKER, e.global_position)
	await _frames(30)
	runner.check(e.combatant.life < e.combatant.max_life(), "Ground Breaker damaged the enemy")
	runner.check(e.combatant.has_status("brittle"), "Ground Breaker left the enemy brittle")
	await _cleanup()


func test_combat_loop_kills_with_focus_spender() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.6), 120.0)
	await _frames(3)
	var used_spender := false
	for i in 30:
		if e.combatant.dead:
			break
		var slot := SHATTER if p.class_resource.value >= 20.0 else STRIKE
		p.runner.cooldowns.clear()
		var ut := p.runner.activate(slot, e.global_position)
		if ut > 0.0:
			used_spender = used_spender or slot == SHATTER
			await runner.get_tree().create_timer(ut + 0.05).timeout
		else:
			await _frames(2)
		p.combatant.restore_mana(100.0)
	runner.check(e.combatant.dead, "Warden killed the enemy in the loop")
	runner.check(used_spender, "the loop built and spent Combat Focus")
	await _cleanup()


## VS-02f: a block grants Focus and opens the counter window; the next melee attack is a Counter.
func test_block_opens_counter_window() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.6))
	await _frames(3)
	var f: CombatFocus = p.class_resource
	# player stats are GameState.stats: other suites leave a "test" source (block -1000) behind
	p.combatant.stats.remove_source("test")
	p.combatant.stats.set_source("test_block", {"block": 100.0})
	var h := HitData.new()
	h.source = e.combatant
	h.damage = {"physical": 5.0}
	h.is_attack = true
	h.can_be_evaded = false
	# block is capped at 60 %: repeat until one lands (the chance of 40 misses is ~1e-16)
	var blocked := false
	for i in 40:
		f.value = 0.0
		f.counter_window = 0.0
		p.combatant.reset_full()
		p.combatant.stats.set_source("test_block", {"block": 100.0})
		if p.combatant.take_hit(h) == 0.0 and f.counter_window > 0.0:
			blocked = true
			break
	runner.check(blocked, "a hit was blocked (block %.0f, evasion %.0f)" % [p.combatant.stats.get_stat("block"),
		p.combatant.stats.get_stat("evasion")])
	runner.expect_near(f.value, CombatFocus.GAIN_BLOCK, 0.001, "block grants Focus")
	runner.check(f.counter_window > 0.0, "counter window open")
	p.combatant.stats.remove_source("test_block")
	var mods := {}
	f.modify_activation(DB.skill("heavy_strike"), mods)
	runner.check(bool(mods.get("counter", false)), "next melee attack counters")
	runner.expect_near(float(mods.get("damage_more", 0.0)), CombatFocus.COUNTER_MORE, 0.001)
	runner.expect_near(f.value, CombatFocus.GAIN_BLOCK + CombatFocus.COUNTER_FOCUS, 0.001, "counter grants Focus")
	var mods2 := {}
	f.modify_activation(DB.skill("heavy_strike"), mods2)
	runner.check(not mods2.has("counter"), "one counter per block")
	# heavy hits (>= 10 % of maximum life) build more Focus
	f.value = 0.0
	var big := HitData.new()
	big.source = e.combatant
	big.damage = {"physical": p.combatant.max_life() * 0.3}
	big.can_be_evaded = false
	p.combatant.take_hit(big)
	runner.expect_near(f.value, CombatFocus.GAIN_HEAVY_TAKEN, 0.001, "heavy hit taken")
	await _cleanup()
