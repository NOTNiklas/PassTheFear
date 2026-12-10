extends RefCounted
## Skill modifier families (Day 8): socket rules, and distinct working variants of three sorcerer
## skills (Ember Lance, Glacial Burst, Storm Arc) against real Enemy actors.

var runner
var _root: Node3D

const LANCE := 0  # ember_lance  – projectile, fire
const ARC := 1    # storm_arc    – chain, lightning
const BURST := 2  # glacial_burst – nova, cold


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("sorcerer", "Modifiers")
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


func _enemy(pos: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 1)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.combatant.stats.set_source("test", {"evasion": -100000.0, "life": 20000.0})
	e.combatant.reset_full()
	return e


func _hits(e: Enemy) -> Array:
	var count := [0]
	e.combatant.damaged.connect(func(_a, _t, _c): count[0] += 1)
	return count


func _cast(p: Player, slot: int, point: Vector3) -> void:
	SkillExecutor.execute(GameState.skill_in_slot(slot), GameState.activation_mods(slot), p, point)


func _cleanup() -> void:
	GameState.supports = [[], [], [], [], []]
	if ReactionManager.last_zone != null and is_instance_valid(ReactionManager.last_zone):
		ReactionManager.last_zone.queue_free()
	_root.queue_free()
	await _frames(2)


func test_socket_rules_and_reasons() -> void:
	GameState.new_character("sorcerer", "Rules")
	runner.check(GameState.socket_problem(LANCE, "nova_conversion") == "", "morph fits a projectile skill")
	runner.check(GameState.socket_problem(LANCE, "focused_bolt").begins_with("needs a nova"),
		"bolt morph refused on a projectile skill: '%s'" % GameState.socket_problem(LANCE, "focused_bolt"))
	GameState.supports[LANCE] = ["cinder_infusion"]
	runner.check(GameState.socket_problem(LANCE, "storm_infusion") == "only one element modifier per skill",
		"second element refused")
	runner.check(GameState.socket_problem(LANCE, "volley") == "", "amplify modifiers combine with families")
	GameState.supports[LANCE] = ["cinder_infusion", "volley"]
	runner.check(GameState.socket_problem(LANCE, "twin_echo") == "no free modifier slot", "slot capacity")
	runner.check(GameState.socket_problem(4, "twin_echo") != "", "echo refused on a movement skill (rift_step)")
	GameState.supports[LANCE] = []
	var mods := GameState.support_mods(LANCE)
	runner.check(not mods.has("behavior"), "no family keys without modifiers")


func test_element_conversion_and_wet() -> void:
	GameState.new_character("sorcerer", "Element")
	GameState.supports[LANCE] = ["storm_infusion"]
	var c := Combatant.new()
	c.stats.set_source("base", {"life": 100.0})
	runner.add_child(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var hit := DamageService.roll_skill_hit(c, GameState.skill_in_slot(LANCE), GameState.activation_mods(LANCE), rng)
	runner.expect_near(float(hit.damage.get("fire", 0.0)), float(hit.damage.get("lightning", 0.0)), 0.001)
	runner.check(hit.extra_status == "shock" and hit.extra_status_chance == 20.0, "storm infusion adds shock")
	GameState.supports[LANCE] = []
	c.queue_free()


func test_ember_lance_variants_morph_and_sacrifice() -> void:
	var p := _arena()
	var behind := _enemy(Vector3(0, 0, -2.5))
	await _frames(3)
	var n := _hits(behind)
	_cast(p, LANCE, Vector3(0, 0, 10))
	await _frames(10)
	runner.check(n[0] == 0, "plain Ember Lance flies forward and misses the enemy behind")
	GameState.supports[LANCE] = ["nova_conversion"]
	_cast(p, LANCE, Vector3(0, 0, 10))
	runner.check(n[0] == 1, "Nova Conversion: Ember Lance bursts around the caster")
	# sacrifice variant
	GameState.supports[LANCE] = ["blood_tithe"]
	p.combatant.reset_full()
	var before := p.combatant.life
	var t := p.runner.activate(LANCE, Vector3(0, 0, 10))
	runner.check(t > 0.0, "Blood Tithe cast accepted")
	runner.expect_near(before - p.combatant.life, p.combatant.max_life() * 0.06, 0.01)
	runner.check(GameState.activation_mods(LANCE).get("damage_more", 0.0) == 40.0, "Blood Tithe adds 40% more damage")
	p.runner.cancel_action()
	p.runner.cooldowns.clear()
	p.combatant.life = 2.0
	runner.check(p.runner.activate(LANCE, Vector3(0, 0, 10)) < 0.0, "sacrifice refused when it would kill")
	await _cleanup()


func test_glacial_burst_variants_bolt_and_echo() -> void:
	var p := _arena()
	var far := _enemy(Vector3(0, 0, 8))
	var near := _enemy(Vector3(1.5, 0, 0))
	await _frames(3)
	var nf := _hits(far)
	var nn := _hits(near)
	_cast(p, BURST, Vector3(0, 0, 8))
	runner.check(nn[0] == 1 and nf[0] == 0, "plain Glacial Burst: nova hits near, not 8 m away")
	GameState.supports[BURST] = ["focused_bolt"]
	_cast(p, BURST, Vector3(0, 0, 8))
	await _frames(40)
	runner.check(nf[0] >= 1, "Focused Bolt: the burst travels 8 m as a bolt (%d)" % nf[0])
	runner.check(nn[0] == 1, "Focused Bolt no longer hits around the caster")
	GameState.supports[BURST] = ["twin_echo"]
	var before: int = nn[0]
	_cast(p, BURST, Vector3(0, 0, 8))
	runner.check(nn[0] == before + 1, "echo: first burst immediately")
	await runner.get_tree().create_timer(0.6).timeout
	runner.check(nn[0] == before + 2, "Twin Echo: the burst repeats once (%d)" % (nn[0] - before))
	await _cleanup()


func test_storm_arc_trigger_and_reaction_combo() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 3))
	await _frames(3)
	var n := _hits(e)
	# trigger variant: Glacial Burst cast on crit via Opportunist
	GameState.supports[BURST] = ["opportunist"]
	CombatEvents.emit_event("critical_hit", {"source": p.combatant, "target": e.combatant})
	CombatEvents.emit_event("critical_hit", {"source": p.combatant, "target": e.combatant})
	await _frames(2)
	runner.check(p.runner.triggered_count == 1, "Opportunist triggered once (cooldown blocks the second)")
	runner.check(n[0] >= 1, "triggered Glacial Burst hit the enemy")
	runner.check(e.combatant.has_status("freeze") or e.combatant.has_status("chill"), "triggered burst chilled")
	# element → reaction combo: Tidal Glacial Burst soaks, Storm Arc electrifies the ground
	GameState.supports[BURST] = ["tidal_infusion"]
	_cast(p, BURST, e.global_position)
	runner.check(e.combatant.has_status("wet"), "Tidal Infusion soaked the enemy")
	ReactionManager.reset_state()
	_cast(p, ARC, e.global_position)
	await _frames(5)
	runner.check(int(ReactionManager.fired.get("electrified_ground", 0)) == 1,
		"Storm Arc on a soaked enemy → Electrified Ground")
	await _cleanup()
