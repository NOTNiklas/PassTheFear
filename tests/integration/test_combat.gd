extends RefCounted
## Combat integration: skills against real Enemy actors (AI frozen, evasion removed so the
## results are deterministic), enemy death, and the hit detection rules.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warrior", "Combat")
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


func _enemy(pos: Vector3, id: String = "skeleton") -> Enemy:
	var e := Enemy.create(DB.enemy(id), 1)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)  # freeze AI
	e.combatant.stats.set_source("test", {"evasion": -100000.0})
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_melee_arc_hits_front_not_back() -> void:
	var p := _arena()
	var front := _enemy(Vector3(0, 0, 1.8))
	var back := _enemy(Vector3(0, 0, -1.8))
	var far := _enemy(Vector3(0, 0, 9.0))
	await _frames(3)
	SkillExecutor.execute(DB.skill("cleave"), {}, p, Vector3(0, 0, 5))
	await _frames(1)
	runner.check(front.combatant.life < front.combatant.max_life(), "enemy in front is hit")
	runner.check(back.combatant.life == back.combatant.max_life(), "enemy behind is not hit")
	runner.check(far.combatant.life == far.combatant.max_life(), "enemy out of reach is not hit")
	await _cleanup()


func test_nova_hits_all_in_radius() -> void:
	var p := _arena()
	GameState.new_character("sorcerer", "Combat")
	p.combatant.stats = GameState.stats
	var near := [_enemy(Vector3(2, 0, 0)), _enemy(Vector3(-2, 0, 0)), _enemy(Vector3(0, 0, -2))]
	var out := _enemy(Vector3(0, 0, 20))
	await _frames(3)
	SkillExecutor.execute(DB.skill("glacial_burst"), {}, p, Vector3(0, 0, 3))
	await _frames(1)
	var hit := 0
	for e in near:
		if e.combatant.life < e.combatant.max_life():
			hit += 1
	runner.check(hit == 3, "all 3 enemies in radius hit (%d)" % hit)
	runner.check(out.combatant.life == out.combatant.max_life(), "enemy outside radius untouched")
	await _cleanup()


func test_projectile_travels_and_hits() -> void:
	var p := _arena()
	GameState.new_character("sorcerer", "Combat")
	p.combatant.stats = GameState.stats
	var target := _enemy(Vector3(0, 0, 8))
	await _frames(3)
	SkillExecutor.execute(DB.skill("ember_lance"), {}, p, Vector3(0, 0, 8))
	runner.check(target.combatant.life == target.combatant.max_life(), "no instant hit at range")
	await _frames(45)
	runner.check(target.combatant.life < target.combatant.max_life(), "projectile hits the target")
	await _cleanup()


func test_enemy_death_emits_kill_and_disables_hurtbox() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.5))
	await _frames(3)
	var kills: Array = []
	var cb := func(id: String, _pos: Vector3, xp: float, _boss: bool): kills.append([id, xp])
	EventBus.enemy_killed.connect(cb)
	var defeated := [false]
	e.defeated.connect(func(_x): defeated[0] = true)
	e.combatant.apply_damage(e.combatant.max_life() * 2.0, "physical", p.combatant)
	await _frames(1)
	EventBus.enemy_killed.disconnect(cb)
	runner.check(e.combatant.dead and defeated[0], "enemy died")
	runner.check(kills.size() == 1 and kills[0][0] == "skeleton" and float(kills[0][1]) > 0.0, "kill event with xp")
	runner.check(not e.is_in_group("enemy"), "removed from enemy group")
	SkillExecutor.execute(DB.skill("cleave"), {}, p, Vector3(0, 0, 5))
	runner.check(e.combatant.life <= 0.0, "dead enemy is not hit again")
	await _cleanup()


func test_dodge_in_startup_cancels_the_hit() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.8))
	await _frames(3)
	var t := p.runner.activate(0, Vector3(0, 0, 5))  # heavy_strike
	runner.check(t > 0.0 and p.runner.phase() == AbilityRunner.Phase.STARTUP, "action starts in STARTUP")
	p.runner.cancel_action()
	await runner.get_tree().create_timer(t + 0.1).timeout
	runner.check(e.combatant.life == e.combatant.max_life(), "cancelled in startup: no damage")
	await _frames(2)
	t = p.runner.activate(0, Vector3(0, 0, 5))
	await runner.get_tree().create_timer(t * 0.75).timeout
	runner.check(p.runner.phase() != AbilityRunner.Phase.STARTUP, "past impact")
	p.runner.cancel_action()
	runner.check(e.combatant.life < e.combatant.max_life(), "cancel after impact keeps the hit")
	await _cleanup()


func test_phases_follow_skill_fractions() -> void:
	var p := _arena()
	await _frames(2)
	var t := p.runner.activate(0, Vector3(0, 0, 5))
	var sk := DB.skill("heavy_strike")
	var seen := {}
	var elapsed := 0.0
	while elapsed < t + 0.1:
		await runner.get_tree().process_frame
		elapsed += runner.get_process_delta_time()
		seen[p.runner.phase()] = true
	runner.check(seen.has(AbilityRunner.Phase.STARTUP) and seen.has(AbilityRunner.Phase.ACTIVE)
		and seen.has(AbilityRunner.Phase.RECOVERY), "all three phases observed")
	runner.check(p.runner.phase() == AbilityRunner.Phase.NONE, "action over")
	runner.check(sk.impact_fraction + sk.active_fraction < 1.0, "phases fit in the use time")
	await _cleanup()


func test_melee_hitbox_catches_target_entering_active_window() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 6.0))  # out of reach at impact
	await _frames(3)
	var hits := [0]
	Hitbox.spawn_arc(p, Vector3(0, 0, 1), 2.5, 120.0, 0.3, func(_a): hits[0] += 1)
	runner.check(hits[0] == 0, "nothing in reach on the impact frame")
	e.global_position = Vector3(0, 0, 1.5)  # walks into the swing
	await _frames(4)
	runner.check(hits[0] == 1, "target entering the active window is hit once (%d)" % hits[0])
	await _frames(20)
	runner.check(hits[0] == 1, "never hit twice by one hitbox")
	await _cleanup()


func test_knockback_pushes_enemy_away() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 2.0))
	e.set_physics_process(true)
	e.state = "stagger"
	e.set("_state_t", 5.0)
	await _frames(3)
	var before := e.global_position
	e.apply_knockback(p.global_position, e.combatant.max_life() * 0.2, true)
	await _frames(10)
	runner.check(e.global_position.z > before.z + 0.1, "pushed away from the attacker (%.2f m)" % (e.global_position.z - before.z))
	await _cleanup()


func _data_skill(id: String, behavior: String, tags: Array) -> SkillDefinition:
	var s := SkillDefinition.new()
	s.skill_id = id
	s.display_name = id.capitalize()
	s.tags = PackedStringArray(tags)
	s.behavior = behavior
	s.damage_type = "fire"
	s.base_damage_min = 20.0
	s.base_damage_max = 25.0
	s.cast_time = 0.3
	s.skill_range = 12.0
	s.area_radius = 3.0
	s.arc_degrees = 120.0
	s.projectile_speed = 30.0
	return s


func test_new_skills_from_data_only() -> void:
	# Acceptance (Day 5): new abilities are created from data and activated – no code per skill.
	var p := _arena()
	var defs := [_data_skill("test_flame_cut", "melee_arc", ["attack", "melee", "fire"]),
		_data_skill("test_fire_dart", "projectile", ["spell", "projectile", "fire"]),
		_data_skill("test_fire_ring", "nova", ["spell", "area", "fire"])]
	defs[0].weapon_damage_mult = 1.0
	defs[0].skill_range = 2.5
	for d in defs:
		DB.skills[d.skill_id] = d
	for i in defs.size():
		var e := _enemy(Vector3(0, 0, 1.6 if i != 1 else 6.0))
		await _frames(3)
		GameState.skill_bar[1] = defs[i].skill_id
		p.runner.cooldowns.clear()
		var t := p.runner.activate(1, e.global_position)
		runner.check(t > 0.0, "%s activates" % defs[i].skill_id)
		await runner.get_tree().create_timer(t + 0.5).timeout
		runner.check(e.combatant.life < e.combatant.max_life(), "%s damages the enemy" % defs[i].skill_id)
		e.queue_free()
		await _frames(2)
	for d in defs:
		DB.skills.erase(d.skill_id)
	await _cleanup()


func test_reaction_burst_spreads_to_nearby_enemies() -> void:
	var p := _arena()
	var a := _enemy(Vector3(0, 0, 3))
	var b := _enemy(Vector3(1.5, 0, 3))
	var far := _enemy(Vector3(12, 0, 3))
	for e in [a, b, far]:
		e.combatant.stats.set_source("tough", {"life": 5000.0})
		e.combatant.reset_full()
	await _frames(3)
	ReactionManager.reset_state()
	a.combatant.apply_status("freeze", -1.0, 2.0)
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 40.0}
	h.can_be_evaded = false
	a.combatant.take_hit(h)
	runner.check(int(ReactionManager.fired.get("shatter", 0)) == 1, "shatter fired in the world")
	runner.check(b.combatant.life < b.combatant.max_life(), "neighbour inside 2.5 m took shatter damage")
	runner.check(b.combatant.has_status("brittle"), "neighbour became brittle")
	runner.check(is_equal_approx(far.combatant.life, far.combatant.max_life()), "distant enemy untouched")
	runner.check(p.combatant.life == p.combatant.max_life(), "reaction never hits the caster's team")
	await _cleanup()
