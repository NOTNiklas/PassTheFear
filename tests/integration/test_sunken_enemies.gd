extends RefCounted
## FP-10a: the Sunken Crown's enemies (REGION_SUNKEN_CROWN.md §5).
## - data: drowned_courtier, tidecaller, reef_stalker, crownguard, brine_bloat and pearl_archivist exist
##   with the region's resistances (the drowned resist cold, take more lightning) and traits (Wet, chill,
##   bleed, the Brine Bloat's whirlpool, the Archivist's heals);
## - models: the three Meshy models resolve through the asset registry with all their clips and are
##   played at their model_scale; reused models (Crownguard, Brine Bloat, Pearl Archivist) carry a tint;
## - the Reef Stalker leaps like the Blood Ravager (RavagerBrain).

var runner
var _root: Node3D

const IDS := ["drowned_courtier", "tidecaller", "reef_stalker", "crownguard", "brine_bloat", "pearl_archivist"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Sunken")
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
	var e := Enemy.create(DB.enemy(id), 12)
	_root.add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_sunken_enemy_data() -> void:
	for id in IDS:
		var d := DB.enemy(id)
		runner.check(d != null, "%s exists" % id)
		if d == null:
			continue
		runner.check(float(d.resistances.get("cold", 0.0)) >= 30.0, "%s: the drowned resist cold" % id)
		runner.check(float(d.resistances.get("lightning", 0.0)) <= -20.0, "%s: and take more lightning" % id)
		runner.check(d.archetype != "boss", "%s: a regular enemy" % id)
	var c := DB.enemy("drowned_courtier")
	runner.check(c.archetype == "melee" and c.status_effect == "wet", "courtier: melee, soaks")
	var t := DB.enemy("tidecaller")
	runner.check(t.archetype == "ranged" and t.attack_shape == "projectile" and t.damage_type == "cold"
		and t.status_effect == "chill", "tidecaller: cold bolts that chill")
	var r := DB.enemy("reef_stalker")
	runner.check(r.archetype == "ravager" and r.status_effect == "bleed" and r.move_speed > c.move_speed
		and r.armor >= 50.0, "reef stalker: fast armoured leaper that bleeds")
	var g := DB.enemy("crownguard")
	runner.check(g.archetype == "knight" and g.armor >= 120.0 and g.base_life > c.base_life, "crownguard: shielded heavy")
	var b := DB.enemy("brine_bloat")
	runner.check(b.death_hazard == "whirlpool" and b.death_hazard_time > 0.0 and b.move_speed < c.move_speed,
		"brine bloat: slow, bursts into a whirlpool")
	var a := DB.enemy("pearl_archivist")
	runner.check(a.archetype == "support" and a.support_heal_pct > 0.0 and a.support_status == "warded",
		"archivist heals and wards")
	# a step above the Bloodwood (Region II ends at level 10)
	runner.check(c.base_life > DB.enemy("thornling").base_life and r.base_life > DB.enemy("blood_ravager").base_life,
		"sturdier than their Bloodwood counterparts")


func test_meshy_models_resolve_with_clips() -> void:
	var expect := {
		"drowned_courtier": ["ENM_DrownedCourtier_HQ", ["Idle", "Run", "Walk", "Attack", "Hit", "Death"]],
		"tidecaller": ["ENM_Tidecaller_HQ", ["Idle", "Run", "Walk", "Attack", "Hit", "Death"]],
		"reef_stalker": ["ENM_ReefStalker_HQ", ["Idle", "Run", "Walk", "Attack", "Charge", "Hit", "Death"]],
		"crownguard": ["ENM_AshboundKnight_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"brine_bloat": ["ENM_Sporebloat_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
	}
	for id in expect:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(expect[id][0]), "%s → %s (%s)" % [id, expect[id][0], path])
	for id in ["drowned_courtier", "tidecaller", "reef_stalker"]:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		runner.check(is_equal_approx(float(entry.get("model_scale", 0.0)), DB.enemy(id).model_scale),
			"%s: registry and data agree on the scale" % id)
		runner.check(DB.enemy(id).model_scale * 0.9 > 1.6, "%s stands about man-high" % id)
	var p := _arena()
	var x := 0.0
	for id in expect:
		var e := _enemy(id, Vector3(x, 0, 30))
		x += 4.0
		await _frames(1)
		for clip in expect[id][1]:
			runner.check(e.visual.has(clip), "%s has %s" % [id, clip])
	var guard := _enemy("crownguard", Vector3(-6, 0, 30))
	var bloat := _enemy("brine_bloat", Vector3(-10, 0, 30))
	var arch := _enemy("pearl_archivist", Vector3(-14, 0, 30))
	var court := _enemy("drowned_courtier", Vector3(-18, 0, 30))
	await _frames(1)
	runner.check(guard.visual.albedo_mult == DB.enemy("crownguard").model_tint and guard.visual.albedo_mult != Color(1, 1, 1),
		"crownguard tinted")
	runner.check(bloat.visual.albedo_mult.b > bloat.visual.albedo_mult.r, "brine bloat tinted sea-blue")
	runner.check(arch.visual.albedo_mult.b > arch.visual.albedo_mult.r, "archivist tinted pale blue")
	runner.check(court.visual.albedo_mult == Color(1, 1, 1), "courtier keeps its colours")
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_reef_stalker_leaps() -> void:
	var p := _arena()
	var r := _enemy("reef_stalker", Vector3(0, 0, 8.0))
	await _frames(1)
	runner.check(r.brain is RavagerBrain, "reef stalker → RavagerBrain")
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



## Life bars sit just above the model's head, whatever its model_scale (a size formula put them
## metres above the 2x-scaled Meshy models).
func test_life_bar_follows_the_model() -> void:
	_arena()
	for id in ["drowned_courtier", "tidecaller", "reef_stalker", "crownguard", "brine_bloat"]:
		var e := _enemy(id, Vector3(0, 0, 0))
		await _frames(1)
		var top := e.visual.model_height()
		var bar := e.life_bar.position.y
		print("    %s: model top %.2f bar %.2f" % [id, top, bar])
		runner.check(top > 0.5, "%s: model has bounds" % id)
		runner.check(bar > top and bar < top + 0.6, "%s: bar just above the head (%.2f over %.2f)" % [id, bar, top])
		e.queue_free()
	await _cleanup()
