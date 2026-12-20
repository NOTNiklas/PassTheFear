extends RefCounted
## FP-12a: the City of Echoes' enemies (REGION_CITY_OF_ECHOES.md §5).
## - data: hollow_citizen, archive_warden, memory_weaver, clockwork_hound, mirror_shade and echo_scribe exist
##   with the region's resistances (memory-things shrug off chaos, lightning scatters them) and traits (the
##   citizens' and shades' echoes, the weaver's Time-Slow, the hound's bleed, the scribe's heals);
## - models: every one reuses a rigged model through the asset registry (no new Meshy models in FP-12a),
##   plays at its model_scale and carries its own cool tint; the three that want an own model say so in the
##   registry ("placeholder, own Meshy model pending");
## - the Clockwork Hound leaps (RavagerBrain), the Archive Warden guards (KnightBrain), and a Mirror Shade's
##   echo fights on in a live arena.

var runner
var _root: Node3D

const IDS := ["hollow_citizen", "archive_warden", "memory_weaver", "clockwork_hound", "mirror_shade", "echo_scribe"]
const PENDING := ["archive_warden", "memory_weaver", "mirror_shade"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Echo")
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
	var e := Enemy.create(DB.enemy(id), 22)
	_root.add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_echo_enemy_data() -> void:
	for id in IDS:
		var d := DB.enemy(id)
		runner.check(d != null, "%s exists" % id)
		if d == null:
			continue
		runner.check(float(d.resistances.get("chaos", 0.0)) >= 30.0, "%s: memory-things shrug off chaos" % id)
		runner.check(float(d.resistances.get("lightning", 0.0)) <= -25.0, "%s: lightning scatters them" % id)
		runner.check(d.archetype != "boss", "%s: a regular enemy" % id)
	var c := DB.enemy("hollow_citizen")
	runner.check(c.archetype == "melee" and c.death_echo > 0.3 and c.death_echo < 1.0 and c.status_effect == "chill",
		"hollow citizen: chilling claws, often echoes")
	var w := DB.enemy("archive_warden")
	runner.check(w.archetype == "knight" and w.armor >= 180.0 and w.death_echo == 0.0 and w.base_life > c.base_life,
		"archive warden: the armoured guard, no echo")
	var m := DB.enemy("memory_weaver")
	runner.check(m.archetype == "ranged" and m.attack_shape == "projectile" and m.status_effect == "timeslow",
		"memory weaver: bolts that Time-Slow")
	var h := DB.enemy("clockwork_hound")
	runner.check(h.archetype == "ravager" and h.status_effect == "bleed" and h.move_speed > 5.0
		and float(h.resistances["lightning"]) <= -35.0, "clockwork hound: a fast bronze leaper that conducts")
	var s := DB.enemy("mirror_shade")
	runner.check(s.archetype == "melee" and s.death_echo >= 1.0 and s.move_speed > c.move_speed, "mirror shade: fast, always echoes")
	var sc := DB.enemy("echo_scribe")
	runner.check(sc.archetype == "support" and sc.support_heal_pct > 0.0 and sc.support_status == "warded", "echo scribe: mends and wards")
	# a step above the Ember Waste (Region IV ends at level 20)
	runner.check(w.base_life > DB.enemy("brass_sentinel").base_life and h.base_life > DB.enemy("dune_stalker").base_life
		and m.base_life > DB.enemy("sun_acolyte").base_life and sc.base_life > DB.enemy("forgewright").base_life
		and c.base_life > DB.enemy("cinder_husk").base_life, "sturdier than their Ember Waste counterparts")
	runner.check(w.base_damage > DB.enemy("brass_sentinel").base_damage and h.base_damage > DB.enemy("dune_stalker").base_damage,
		"and hit harder")


func test_models_are_tinted_reuses() -> void:
	var expect := {
		"hollow_citizen": ["ENM_DrownedCourtier_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"archive_warden": ["ENM_AshboundKnight_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"memory_weaver": ["ENM_Tidecaller_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"clockwork_hound": ["ENM_ReefStalker_HQ", ["Idle", "Run", "Attack", "Charge", "Hit", "Death"]],
		"mirror_shade": ["ENM_Skeleton_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
	}
	for id in expect:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(expect[id][0]), "%s → %s (%s)" % [id, expect[id][0], path])
	for id in ["hollow_citizen", "memory_weaver", "clockwork_hound"]:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		runner.check(is_equal_approx(float(entry.get("model_scale", 0.0)), DB.enemy(id).model_scale),
			"%s: registry and data agree on the scale" % id)
	for id in PENDING:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		var notes: Dictionary = entry.get("target_notes", {})
		runner.check(str(notes.get("enemy:" + id, "")).contains("placeholder, own Meshy model pending"),
			"%s: the registry notes its own model is pending" % id)
	runner.check(DB.enemy("echo_scribe").model_path.ends_with("ENM_Cultist.glb"), "echo scribe: the cultist model")
	var p := _arena()
	var x := 0.0
	var made := {}
	for id in IDS:
		var e := _enemy(id, Vector3(x, 0, 30))
		made[id] = e
		x += 4.0
	await _frames(1)
	for id in expect:
		for clip in expect[id][1]:
			runner.check((made[id] as Enemy).visual.has(clip), "%s has %s" % [id, clip])
	for id in IDS:
		var e: Enemy = made[id]
		var tint := DB.enemy(id).model_tint
		runner.check(tint != Color(1, 1, 1) and e.visual.albedo_mult == tint, "%s carries its tint" % id)
		runner.check(tint.b >= tint.r, "%s: cool, not ember-warm" % id)
		var top := e.visual.model_height()
		runner.check(top > 1.2 and top < 3.4, "%s stands %.2f m" % [id, top])
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_hound_leaps_and_warden_guards() -> void:
	var p := _arena()
	var r := _enemy("clockwork_hound", Vector3(0, 0, 8.0))
	var s := _enemy("archive_warden", Vector3(12, 0, 0))
	await _frames(1)
	runner.check(s.brain is KnightBrain, "archive warden → KnightBrain")
	runner.check(r.brain is RavagerBrain, "clockwork hound → RavagerBrain")
	s.set_physics_process(false)
	var rb := r.brain as RavagerBrain
	rb._charge_cd = 0.0
	rb._guard_cd = 0.0
	r._cooldown = 99.0
	r._aggro(p)
	var life0 := p.combatant.life
	var t := 0
	while rb.charge_hits == 0 and t < 150:
		await _frames(1)
		t += 1
	runner.check(rb.charge_hits == 1, "leap hit the target (after %d frames)" % t)
	runner.check(p.combatant.life < life0 and p.combatant.has_status("bleed"), "the target bleeds")
	await _cleanup()


func test_a_shades_echo_fights_on() -> void:
	var p := _arena()
	var s := _enemy("mirror_shade", Vector3(1.6, 0, 0))
	await _frames(1)
	s.combatant.apply_damage(s.combatant.life + 1.0, "physical", p.combatant)
	var echo := s.echo
	runner.check(echo != null and echo.is_echo and echo.target == p, "the shade's echo rises and turns on the player")
	if echo == null:
		await _cleanup()
		return
	var life0 := p.combatant.life
	var t := 0
	while p.combatant.life >= life0 and t < 120 and is_instance_valid(echo) and echo.state != "dead":
		await _frames(1)
		t += 1
	runner.check(p.combatant.life < life0, "the echo repeats its blow (after %d frames)" % t)
	var full: float = DamageService.roll_enemy_hit(s.combatant, s.def, 1.0, s.combatant.rng).damage["physical"]
	var weak: float = DamageService.roll_enemy_hit(echo.combatant, echo.def, 1.0, echo.combatant.rng).damage["physical"]
	runner.check(weak < full * 0.85, "with %.0f%% less damage (%.1f vs %.1f)" % [Enemy.ECHO_DAMAGE, weak, full])
	await _cleanup()
