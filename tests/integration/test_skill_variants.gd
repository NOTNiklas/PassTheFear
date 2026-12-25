extends RefCounted
## FP-08 (Master Plan §77 "Alle Skillvarianten", §16–§20): every player skill has working variants. The tests
## cover the coverage audit, §20's five Flame Rift variants, and the new generic variant kinds against real
## actors: melee and slam morphs, ground eruption, block and low-life triggers, buff duration and sacrifice,
## dash afterimage, summon and trap variants.

var runner
var _root: Node3D

const FAMILIES := ["amplify", "morph", "element", "trigger", "echo", "sacrifice"]
const HIT := ["melee_arc", "projectile", "nova", "ground_target", "chain", "leap_slam"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena(cid: String) -> Player:
	GameState.new_character(cid, "Variants")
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
	p.combatant.stats.remove_source("test")
	return p


func _enemy(pos: Vector3, life := 20000.0) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 1)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.combatant.stats.set_source("test", {"evasion": -100000.0, "life": life})
	e.combatant.reset_full()
	return e


## Damage taken by `e` from now on (array so lambdas can write it).
func _taken(e: Enemy) -> Array:
	var t := [0.0, 0, 0.0]  # total damage, hits, biggest single hit
	e.combatant.damaged.connect(func(a, _ty, _c): t[0] += a; t[1] += 1; t[2] = maxf(t[2], a))
	return t


func _mods(slot: int, sids: Array) -> Dictionary:
	GameState.supports[slot] = sids
	return GameState.activation_mods(slot)


func _cleanup() -> void:
	GameState.supports = [[], [], [], [], []]
	if _root != null:
		_root.queue_free()
		_root = null
	await _frames(2)


func _player_skills() -> Array:
	var out: Array = []
	for cid in DB.classes:
		var c: ClassDefinition = DB.classes[cid]
		for sid in Array(c.starting_skills) + Array(c.learnable_skills):
			if not out.has(sid):
				out.append(sid)
	return out


func test_every_skill_has_variants() -> void:
	var weak: Array = []
	var signature := 0
	for sid in _player_skills():
		var sk := DB.skill(sid)
		var fams := {}
		var n := 0
		for spid in DB.supports:
			var sp: SupportDefinition = DB.supports[spid]
			if sp.incompatibility(sk) == "":
				fams[sp.family] = true
				n += 1
		if n < 3:
			weak.append(sid)
		if sk.behavior in HIT and not sk.has_tag("minion"):
			for f in FAMILIES:
				runner.check(fams.has(f), "%s (%s) has a %s variant" % [sid, sk.behavior, f])
		if sk.behavior in ["buff", "summon"]:
			runner.check(fams.has("trigger") and fams.has("sacrifice"), "%s has trigger and sacrifice variants" % sid)
		if sk.behavior == "trap":
			runner.check(fams.has("element") and fams.has("sacrifice"), "%s converts and sacrifices" % sid)
	runner.check(weak.is_empty(), "every player skill has at least three variants: weak %s" % str(weak))
	for spid in DB.supports:
		if not (DB.supports[spid] as SupportDefinition).required_skills.is_empty():
			signature += 1
	runner.check(signature >= 19, "at least 19 signature variants (%d)" % signature)
	runner.check(DB.supports.size() >= 50, "at least 50 modifiers (%d)" % DB.supports.size())
	# a signature variant names the skill it belongs to
	GameState.new_character("arcanist", "Sig")
	runner.check(GameState.socket_problem(1, "volcanic_rift") == "", "Volcanic Rift fits Flame Rift")
	runner.check(GameState.socket_problem(2, "volcanic_rift") == "only for Flame Rift",
		"Volcanic Rift refused elsewhere: '%s'" % GameState.socket_problem(2, "volcanic_rift"))
	GameState.supports[1] = ["volcanic_rift"]
	runner.check(GameState.socket_problem(1, "burning_ground") == "", "two amplify signatures combine")
	GameState.supports[1] = ["wandering_rift"]
	runner.check(GameState.socket_problem(1, "lingering_miasma") != "", "a Bloodbinder signature stays off Flame Rift")
	GameState.supports = [[], [], [], [], []]


## §20 Flame Rift: Volcanic Rift (eruption), Burning Ground (longer), Wandering Rift (moves), Black Flame
## (chaos + poison), Sacrificial Flame (life for damage).
func test_flame_rift_variants() -> void:
	var p := _arena("arcanist")
	var near := _enemy(Vector3(0, 0, 4))
	var far := _enemy(Vector3(0, 0, 12.5))
	await _frames(3)
	var rift := DB.skill("flame_rift")
	var t_near := _taken(near)
	var t_far := _taken(far)
	SkillExecutor.execute(rift, _mods(1, []), p, Vector3(0, 0, 10))
	await runner.get_tree().create_timer(3.6).timeout
	var plain_hits: int = t_near[1]
	var plain_dmg: float = t_near[0]
	var plain_peak: float = t_near[2]
	runner.check(plain_hits >= 5, "plain rift ticks (%d)" % plain_hits)
	runner.check(t_far[1] == 0, "plain rift never reaches 12.5 m")
	# Burning Ground: 80 % longer → more ticks
	t_near[0] = 0.0
	t_near[1] = 0
	SkillExecutor.execute(rift, _mods(1, ["burning_ground"]), p, Vector3(0, 0, 10))
	await runner.get_tree().create_timer(5.8).timeout
	runner.check(t_near[1] >= plain_hits + 3, "Burning Ground burns longer (%d vs %d ticks)" % [t_near[1], plain_hits])
	# Volcanic Rift: the closing eruption
	t_near[0] = 0.0
	t_near[1] = 0
	t_near[2] = 0.0
	var bursts := SkillExecutor.ground_bursts
	SkillExecutor.execute(rift, _mods(1, ["volcanic_rift"]), p, Vector3(0, 0, 10))
	await runner.get_tree().create_timer(3.8).timeout
	runner.check(SkillExecutor.ground_bursts == bursts + 1, "Volcanic Rift erupts once")
	# tick counts follow frame timing and hit rolls vary, so judge the eruption by its own hit: one blow far
	# bigger than any burn tick
	# compare against the average tick: a single crit tick can make the peak as big as the eruption
	var plain_avg: float = plain_dmg / maxf(plain_hits, 1)
	runner.check(t_near[2] > plain_avg * 2.0, "the eruption lands one big hit (%.0f vs average tick %.1f, peak %.0f)" % [t_near[2], plain_avg, plain_peak])
	# Wandering Rift: walks out to the far enemy
	t_far[1] = 0
	SkillExecutor.execute(rift, _mods(1, ["wandering_rift"]), p, Vector3(0, 0, 10))
	await runner.get_tree().create_timer(3.6).timeout
	runner.check(t_far[1] >= 1, "Wandering Rift reaches the enemy at 12.5 m (%d hits)" % t_far[1])
	# Black Flame: chaos share and poison on the hit
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var h := DamageService.roll_skill_hit(p.combatant, rift, _mods(1, ["black_flame"]), rng)
	runner.check(float(h.damage.get("chaos", 0.0)) > 0.0 and float(h.damage.get("fire", 0.0)) > 0.0,
		"Black Flame: fire and chaos")
	runner.check(h.extra_status == "poison" and h.extra_status_chance >= 40.0, "Black Flame poisons")
	# Sacrificial Flame: pays 8 % life on use, 60 % more damage
	p.combatant.reset_full()
	_mods(1, ["sacrificial_flame"])
	runner.expect_near(float(GameState.activation_mods(1).get("damage_more", 0.0)), 60.0, 0.001, "60% more")
	var life0 := p.combatant.life
	p.runner.cooldowns.clear()
	var ut: float = p.runner.activate(1, Vector3(0, 0, 10))
	runner.check(ut > 0.0, "Flame Rift used with Sacrificial Flame")
	runner.expect_near(life0 - p.combatant.life, p.combatant.max_life() * 0.08, 0.5, "8% life paid")
	await runner.get_tree().create_timer(ut + 0.2).timeout
	await _cleanup()


func test_melee_and_slam_morphs() -> void:
	var p := _arena("warden")
	var far := _enemy(Vector3(0, 0, 7))
	var behind := _enemy(Vector3(0, 0, -2))
	await _frames(3)
	var t_far := _taken(far)
	var t_back := _taken(behind)
	# Sundering Wave: Heavy Strike reaches 7 m as a travelling wave
	SkillExecutor.execute(DB.skill("heavy_strike"), _mods(0, []), p, Vector3(0, 0, 7))
	await runner.get_tree().create_timer(0.6).timeout
	runner.check(t_far[1] == 0, "a plain Heavy Strike does not reach 7 m")
	SkillExecutor.execute(DB.skill("heavy_strike"), _mods(0, ["sundering_wave"]), p, Vector3(0, 0, 7))
	await runner.get_tree().create_timer(1.0).timeout
	runner.check(t_far[1] >= 1, "Sundering Wave strikes at 7 m")
	# Grounded Slam: Ground Breaker hits all around, the enemy behind too
	SkillExecutor.execute(DB.skill("ground_breaker"), _mods(2, ["grounded_slam"]), p, Vector3(0, 0, 4))
	await runner.get_tree().create_timer(0.3).timeout
	runner.check(t_back[1] >= 1, "Grounded Slam strikes the enemy behind you")
	await _cleanup()


func test_close_eruption_and_infusions() -> void:
	var p := _arena("arcanist")
	var beside := _enemy(Vector3(1.5, 0, 0))
	await _frames(3)
	var t := _taken(beside)
	SkillExecutor.execute(DB.skill("frost_prison"), _mods(2, ["close_eruption"]), p, Vector3(0, 0, 9))
	await runner.get_tree().create_timer(0.3).timeout
	runner.check(t[1] >= 1, "Close Eruption bursts around the caster")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var h := DamageService.roll_skill_hit(p.combatant, DB.skill("arcane_missiles"), _mods(0, ["frost_infusion"]), rng)
	runner.check(float(h.damage.get("cold", 0.0)) > 0.0 and h.extra_status == "chill", "Frost Infusion: cold + chill")
	h = DamageService.roll_skill_hit(p.combatant, DB.skill("arcane_missiles"), _mods(0, ["umbral_infusion"]), rng)
	runner.check(float(h.damage.get("chaos", 0.0)) > 0.0 and h.extra_status == "poison", "Umbral Infusion: chaos + poison")
	await _cleanup()


## Riposte (block trigger), Last Stand (low-life trigger), Lasting Resolve and Blood Oath on Ironskin.
func test_defensive_triggers_and_buff_variants() -> void:
	var p := _arena("warden")
	var e := _enemy(Vector3(0, 0, 1.6))
	await _frames(3)
	var t := _taken(e)
	_mods(0, ["riposte"])
	var before := p.runner.triggered_count
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": p.combatant})
	await _frames(3)
	runner.check(p.runner.triggered_count == before + 1, "Riposte fired on the block")
	await runner.get_tree().create_timer(0.3).timeout
	runner.check(t[1] >= 1, "the riposte struck the attacker")
	CombatEvents.emit_event("hit_blocked", {"source": e.combatant, "target": p.combatant})
	await _frames(2)
	runner.check(p.runner.triggered_count == before + 1, "Riposte respects its cooldown")
	# someone else's block does not count
	CombatEvents.emit_event("hit_blocked", {"source": p.combatant, "target": e.combatant})
	await _frames(2)
	runner.check(p.runner.triggered_count == before + 1, "an enemy's block triggers nothing")
	# Last Stand on Ironskin
	GameState.supports[0] = []
	_mods(4, ["last_stand"])
	p.combatant.reset_full()
	p.runner.buffs.clear()
	p.combatant.apply_damage(p.combatant.max_life() * 0.5, "physical", e.combatant)
	await _frames(3)
	runner.check(not p.runner.buffs.has("ironskin"), "no Last Stand above 35% life")
	p.combatant.apply_damage(p.combatant.max_life() * 0.2, "physical", e.combatant)
	await _frames(3)
	runner.check(p.runner.buffs.has("ironskin"), "Last Stand cast Ironskin below 35% life")
	# Lasting Resolve: 50 % longer
	p.runner.buffs.clear()
	SkillExecutor.execute(DB.skill("ironskin"), _mods(4, ["lasting_resolve"]), p, Vector3.ZERO)
	runner.expect_near(float(p.runner.buffs.get("ironskin", 0.0)), 9.0, 0.1, "Ironskin lasts 9 s")
	# Blood Oath: 50 % stronger, paid with life
	p.runner.buffs.clear()
	p.combatant.stats.remove_source("buff:ironskin")
	var m := _mods(4, ["blood_oath"])
	runner.expect_near(float(m.get("sacrifice_life_pct", 0.0)), 8.0, 0.001, "Blood Oath costs 8% life")
	SkillExecutor.execute(DB.skill("ironskin"), m, p, Vector3.ZERO)
	var src: Dictionary = p.combatant.stats.sources().get("buff:ironskin", {})
	runner.expect_near(float(src.get("armor_inc", 0.0)), 90.0, 0.1, "Blood Oath: +90% armour instead of +60%")
	await _cleanup()


func test_dash_summon_and_trap_variants() -> void:
	# Afterimage on Phantom Step
	var p := _arena("shadowblade")
	var left := _enemy(Vector3(0.8, 0, -0.5))
	await _frames(3)
	var t := _taken(left)
	var bursts := SkillExecutor.dash_bursts
	SkillExecutor.execute(DB.skill("phantom_step"), _mods(2, ["afterimage"]), p, Vector3(0, 0, 8))
	await runner.get_tree().create_timer(0.7).timeout
	runner.check(SkillExecutor.dash_bursts == bursts + 1, "Afterimage burst once (echoes add none)")
	runner.check(t[1] >= 1, "the afterimage struck the enemy at the start point")
	await _cleanup()
	# Grave Swarm / Feral Bond on Skeleton Warden
	p = _arena("summoner")
	await _frames(2)
	var sk := DB.skill("skeleton_warden")
	var cap := sk.summon_cap + int(p.combatant.stats.get_stat("minion_add"))
	for i in cap + 2:
		SkillExecutor.execute(sk, _mods(0, ["grave_swarm"]), p, Vector3(0, 0, 3))
		await _frames(2)
	runner.check(Minions.owned(p, "skeleton_warden").size() == cap + 1,
		"Grave Swarm: one more warden (%d of %d)" % [Minions.owned(p, "skeleton_warden").size(), cap + 1])
	SkillExecutor.execute(sk, _mods(0, ["feral_bond"]), p, Vector3(0, 0, 3))
	await _frames(2)
	var newest: Enemy = Minions.owned(p, "skeleton_warden").back()
	runner.expect_near(newest.combatant.stats.more("damage"), 1.35, 0.001, "Feral Bond: 35% more minion damage")
	# Grave Call: kills raise a warden
	_mods(0, ["grave_call"])
	var before := p.runner.triggered_count
	var victim := _enemy(Vector3(3, 0, 3), 10.0)
	await _frames(2)
	CombatEvents.emit_event("enemy_killed", {"source": p.combatant, "target": victim.combatant})
	await _frames(3)
	runner.check(p.runner.triggered_count == before + 1, "Grave Call raised a warden on the kill")
	await _cleanup()
	# Cluster Trap and element conversion through a sprung trap
	p = _arena("ranger")
	await _frames(2)
	var trap := DB.skill("poison_trap")
	SkillExecutor.execute(trap, _mods(2, ["cluster_trap"]), p, Vector3(0, 0, 5))
	await _frames(2)
	runner.check(Trap.owned(p, "poison_trap").size() == 3, "Cluster Trap throws three traps (%d)" % Trap.owned(p, "poison_trap").size())
	runner.check(GameState.socket_problem(2, "frost_infusion") == "", "an infusion fits a trap")
	await _cleanup()
