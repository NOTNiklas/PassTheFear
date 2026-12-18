extends RefCounted
## FP-09d: the Bloodwood's enemies.
## - data: thornling, briar_spitter, blood_ravager, sporebloat and rootbound_druid exist with the
##   region's resistances (plants −25 fire / 40 chaos, sporebloats 75 chaos) and Bloodwood traits
##   (regrowth, death burst, blight, bleed);
## - models: the three Meshy models resolve through the asset registry with all their clips; reused
##   models (Briar Spitter, Rootbound Druid) carry their own tint;
## - RavagerBrain: no shield guard, a telegraphed leap at 6–10 m that makes the target bleed.

var runner
var _root: Node3D

const PLANTS := ["thornling", "briar_spitter", "rootbound_druid"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Bloodwood")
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
	p.set_physics_process(false)
	p.set_process(false)
	p.combatant.stats.set_source("test", {"evasion": -100000.0, "block": -1000.0, "life": 5000.0})
	p.combatant.reset_full()
	return p


func _enemy(id: String, pos: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 1)
	_root.add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_bloodwood_enemy_data() -> void:
	for id in ["thornling", "briar_spitter", "blood_ravager", "sporebloat", "rootbound_druid"]:
		runner.check(DB.enemy(id) != null, "%s exists" % id)
	for id in PLANTS:
		var d := DB.enemy(id)
		runner.check(float(d.resistances.get("fire", 0.0)) == -25.0 and float(d.resistances.get("chaos", 0.0)) == 40.0,
			"%s: plant resistances (fire −25, chaos 40)" % id)
		runner.check(d.regrow, "%s regrows" % id)
	var t := DB.enemy("thornling")
	runner.check(t.archetype == "melee" and t.status_effect == "bleed" and t.status_chance > 0.0, "thornling: melee, bleeds")
	var b := DB.enemy("briar_spitter")
	runner.check(b.archetype == "ranged" and b.attack_shape == "projectile" and b.status_effect == "blight",
		"briar spitter: ranged spit that blights")
	var r := DB.enemy("blood_ravager")
	runner.check(r.archetype == "ravager" and r.status_effect == "bleed" and r.move_speed > t.move_speed,
		"ravager: fast bleeding beast")
	runner.check(r.armor >= 50.0 and float(r.resistances.get("chaos", 0.0)) == 20.0, "ravager: beast armour, chaos 20")
	var s := DB.enemy("sporebloat")
	runner.check(float(s.resistances.get("chaos", 0.0)) == 75.0, "sporebloat: chaos 75")
	runner.check(s.death_hazard == "blight" and is_equal_approx(s.death_hazard_time, 3.0), "sporebloat bursts into a 3 s spore cloud")
	runner.check(s.move_speed < t.move_speed, "sporebloat is slow")
	var d := DB.enemy("rootbound_druid")
	runner.check(d.archetype == "support" and d.support_heal_pct > 0.0 and d.support_status == "warded",
		"druid heals and wards")


func test_meshy_models_resolve_with_clips() -> void:
	var expect := {
		"thornling": ["ENM_Thornling_HQ", ["Idle", "Run", "Walk", "Attack", "Hit", "Death"]],
		"briar_spitter": ["ENM_Thornling_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"blood_ravager": ["ENM_BloodRavager_HQ", ["Idle", "Run", "Walk", "Attack", "Charge", "Hit", "Death"]],
		"sporebloat": ["ENM_Sporebloat_HQ", ["Idle", "Run", "Walk", "Attack", "Hit", "Death"]],
		"gnarlmaw": ["ENM_Gnarlmaw_HQ", ["Idle", "Run", "Attack", "Attack2", "Cast", "Charge", "Hit", "Death"]],
	}
	for id in expect:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(expect[id][0]), "%s → %s (%s)" % [id, expect[id][0], path])
	var p := _arena()
	var x := 0.0
	for id in expect:
		var e := _enemy(id, Vector3(x, 0, 30))
		x += 4.0
		await _frames(1)
		for clip in expect[id][1]:
			runner.check(e.visual.has(clip), "%s has %s" % [id, clip])
	# reused models get their own look
	var spit := _enemy("briar_spitter", Vector3(-6, 0, 30))
	var druid := _enemy("rootbound_druid", Vector3(-10, 0, 30))
	var thorn := _enemy("thornling", Vector3(-14, 0, 30))
	await _frames(1)
	runner.check(spit.visual.albedo_mult == DB.enemy("briar_spitter").model_tint and spit.visual.albedo_mult != Color(1, 1, 1),
		"briar spitter tinted")
	runner.check(druid.visual.albedo_mult.g > druid.visual.albedo_mult.r, "druid tinted moss green")
	runner.check(thorn.visual.albedo_mult == Color(1, 1, 1), "thornling keeps its colours")
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_ravager_leaps_and_bleeds_without_guard() -> void:
	var p := _arena()
	var r := _enemy("blood_ravager", Vector3(0, 0, 8.0))
	await _frames(1)
	runner.check(r.brain is RavagerBrain, "ravager → RavagerBrain")
	var rb := r.brain as RavagerBrain
	runner.check(not rb.can_guard and rb.charge_min == RavagerBrain.LEAP_MIN and rb.charge_max == RavagerBrain.LEAP_MAX,
		"no guard; leap at %.0f–%.0f m" % [rb.charge_min, rb.charge_max])
	rb._charge_cd = 0.0
	rb._guard_cd = 0.0
	r._cooldown = 99.0
	r._aggro(p)
	var life0 := p.combatant.life
	await _frames(2)
	runner.check(rb.mode == "charge_windup" and rb.charges_done == 1, "leap wound up (mode %s)" % rb.mode)
	var t := 0
	while rb.charge_hits == 0 and t < 120:
		await _frames(1)
		t += 1
	runner.check(rb.charge_hits == 1, "leap hit the target (after %d frames)" % t)
	runner.check(p.combatant.life < life0, "leap dealt damage")
	runner.check(p.combatant.has_status("bleed"), "the target bleeds")
	runner.check(not p.combatant.has_status("stun"), "no stun from a leap")
	runner.check(rb.guards_done == 0, "never raised a guard")
	await _cleanup()


func test_ravager_does_not_leap_from_too_close() -> void:
	var p := _arena()
	var r := _enemy("blood_ravager", Vector3(0, 0, 4.0))
	await _frames(1)
	var rb := r.brain as RavagerBrain
	rb._charge_cd = 0.0
	r._aggro(p)
	await _frames(3)
	runner.check(rb.charges_done == 0, "no leap inside 6 m")
	runner.check(rb.mode == "", "no guard either (mode '%s')" % rb.mode)
	await _cleanup()


func test_gnarlmaw_boss_data() -> void:
	var d := DB.enemy("gnarlmaw")
	runner.check(d != null and d.archetype == "boss" and d.model_scale > 2.5, "gnarlmaw is a large boss")
	runner.check(DB.boss("gnarlmaw") != null, "boss data")
	var ph := DB.phases_of("gnarlmaw")
	runner.check(ph.size() == 2, "two phases (%d)" % ph.size())
	if ph.size() == 2:
		var p1 := ph[0] as BossPhaseData
		var p2 := ph[1] as BossPhaseData
		runner.check(p1.cracks_on_slam and p1.patterns.has("slam"), "phase 1: root slam with cracks")
		runner.check(is_equal_approx(p2.life_threshold, 0.5) and p2.summon_enemy_id == "blood_ravager"
			and p2.summon_count == 2, "phase 2 at 50 %: two blood ravagers")
		runner.check(p2.patterns.has("leap"), "phase 2: burrow leap")


func test_thorn_mother_boss_data() -> void:
	var d := DB.enemy("thorn_mother")
	runner.check(d != null and d.archetype == "boss" and d.model_scale > 2.5, "thorn mother is a large boss")
	runner.check(DB.boss("thorn_mother") != null, "boss data")
	var ph := DB.phases_of("thorn_mother")
	runner.check(ph.size() == 3, "three phases (%d)" % ph.size())
	if ph.size() == 3:
		var p1 := ph[0] as BossPhaseData
		var p2 := ph[1] as BossPhaseData
		var p3 := ph[2] as BossPhaseData
		runner.check(p1.patterns.has("volley") and p1.ranged_pattern == "volley", "phase 1: thorn volley")
		runner.check(p2.summon_enemy_id != "" and p2.pool_interval > 0.0, "phase 2: thornlings and blight pools")
		runner.check(p3.edge_kind == "blight" and p3.edge_radius > 0.0 and p3.nova_interval > 0.0,
			"phase 3: blight edge closes in, nova")
		runner.check(p3.volley_count > p2.volley_count and p2.volley_count > p1.volley_count, "volleys widen")
