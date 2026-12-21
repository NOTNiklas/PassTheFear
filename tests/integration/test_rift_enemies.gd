extends RefCounted
## FP-13a: the Rift's dimension creatures (REGION_THE_RIFT.md §5).
## - data: voidspawn, rift_stalker, void_seer, shard_sentinel, collapsar and rift_weaver exist with the
##   region's resistances (void-things shrug off chaos, fire unmakes them) and traits (the stalker's leap and
##   bleed, the seer's poisoning chaos bolts, the sentinel's armour, the collapsar's death well, the weaver's
##   mending and wards), a step above the City of Echoes;
## - models: every one reuses a rigged model through the asset registry (no new Meshy models in FP-13a), plays
##   at its model_scale and carries its own void tint; the three that want an own model say so in the registry
##   ("placeholder, own Meshy model pending");
## - the stalker leaps (RavagerBrain), the sentinel guards (KnightBrain), and a Collapsar's death leaves a
##   gravity well that pulls the player in.

var runner
var _root: Node3D

const IDS := ["voidspawn", "rift_stalker", "void_seer", "shard_sentinel", "collapsar", "rift_weaver"]
const PENDING := ["voidspawn", "void_seer", "shard_sentinel"]


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Rift")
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


func _enemy(id: String, pos: Vector3, parent: Node = null) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 27)
	(parent if parent != null else _root).add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_rift_enemy_data() -> void:
	for id in IDS:
		var d := DB.enemy(id)
		runner.check(d != null, "%s exists" % id)
		if d == null:
			continue
		runner.check(float(d.resistances.get("chaos", 0.0)) >= 35.0, "%s: void-things shrug off chaos" % id)
		runner.check(float(d.resistances.get("fire", 0.0)) <= -25.0, "%s: fire unmakes them" % id)
		runner.check(d.archetype != "boss" and d.death_echo == 0.0, "%s: a regular enemy, no echo" % id)
	var v := DB.enemy("voidspawn")
	runner.check(v.archetype == "melee" and v.move_speed > 4.0 and v.base_life < DB.enemy("shard_sentinel").base_life,
		"voidspawn: a quick, frail swarmer")
	var r := DB.enemy("rift_stalker")
	runner.check(r.archetype == "ravager" and r.status_effect == "bleed" and r.move_speed > 5.5, "rift stalker: a fast leaper that bleeds")
	var s := DB.enemy("void_seer")
	runner.check(s.archetype == "ranged" and s.attack_shape == "projectile" and s.damage_type == "chaos" and s.status_effect == "poison",
		"void seer: chaos bolts that poison (and bend in the wells)")
	var k := DB.enemy("shard_sentinel")
	runner.check(k.archetype == "knight" and k.armor >= 200.0, "shard sentinel: the crystal-armoured guard")
	var c := DB.enemy("collapsar")
	runner.check(c.archetype == "melee" and c.death_hazard == "gravity_well" and c.death_hazard_time > 0.0 and c.move_speed < 3.0,
		"collapsar: slow, and falls in on itself as a gravity well")
	var w := DB.enemy("rift_weaver")
	runner.check(w.archetype == "support" and w.support_heal_pct > 0.0 and w.support_status == "warded", "rift weaver: mends and wards")
	# a step above the City of Echoes (Region V ends at level 25)
	runner.check(k.base_life > DB.enemy("archive_warden").base_life and r.base_life > DB.enemy("clockwork_hound").base_life
		and s.base_life > DB.enemy("memory_weaver").base_life and w.base_life > DB.enemy("echo_scribe").base_life
		and c.base_life > DB.enemy("hollow_citizen").base_life, "sturdier than their City of Echoes counterparts")
	runner.check(k.base_damage > DB.enemy("archive_warden").base_damage and r.base_damage > DB.enemy("clockwork_hound").base_damage
		and s.base_damage > DB.enemy("memory_weaver").base_damage, "and hit harder")


func test_models_are_tinted_reuses() -> void:
	var expect := {
		"voidspawn": "ENM_Thornling_HQ",
		"rift_stalker": "ENM_ReefStalker_HQ",
		"void_seer": "ENM_Tidecaller_HQ",
		"shard_sentinel": "ENM_AshboundKnight_HQ",
		"collapsar": "ENM_Sporebloat_HQ",
	}
	for id in expect:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(expect[id]), "%s → %s (%s)" % [id, expect[id], path])
		var entry := AssetRegistry.entry_for("enemy:" + id)
		if entry.has("model_scale"):
			runner.check(is_equal_approx(float(entry["model_scale"]), DB.enemy(id).model_scale),
				"%s: registry and data agree on the scale" % id)
	for id in PENDING:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		var notes: Dictionary = entry.get("target_notes", {})
		runner.check(str(notes.get("enemy:" + id, "")).contains("placeholder, own Meshy model pending"),
			"%s: the registry notes its own model is pending" % id)
	runner.check(DB.enemy("rift_weaver").model_path.ends_with("ENM_Cultist.glb"), "rift weaver: the cultist model")
	var p := _arena()
	var x := 0.0
	var made := {}
	for id in IDS:
		made[id] = _enemy(id, Vector3(x, 0, 30))
		x += 4.0
	await _frames(1)
	for id in expect:
		for clip in ["Idle", "Run", "Attack", "Hit", "Death"]:
			runner.check((made[id] as Enemy).visual.has(clip), "%s has %s" % [id, clip])
	for id in IDS:
		var e: Enemy = made[id]
		var tint := DB.enemy(id).model_tint
		runner.check(tint != Color(1, 1, 1) and e.visual.albedo_mult == tint, "%s carries its tint" % id)
		runner.check(tint.b > tint.g, "%s: void-violet, not warm" % id)
		var top := e.visual.model_height()
		runner.check(top > 1.0 and top < 3.4, "%s stands %.2f m" % [id, top])
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_stalker_leaps_and_sentinel_guards() -> void:
	var p := _arena()
	var r := _enemy("rift_stalker", Vector3(0, 0, 8.0))
	var s := _enemy("shard_sentinel", Vector3(12, 0, 0))
	var w := _enemy("rift_weaver", Vector3(-12, 0, 0))
	await _frames(1)
	runner.check(s.brain is KnightBrain, "shard sentinel → KnightBrain")
	runner.check(r.brain is RavagerBrain, "rift stalker → RavagerBrain")
	runner.check(w.brain is SupportBrain, "rift weaver → SupportBrain")
	s.set_physics_process(false)
	w.set_physics_process(false)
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


func test_a_collapsar_falls_into_a_gravity_well() -> void:
	GameState.new_character("warden", "Rift")
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 27
	runner.add_child(a)
	a.env = Environment.new()
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	p.global_position = Vector3(2.5, 0.05, 0)
	var c := _enemy("collapsar", Vector3.ZERO, a.actors)
	c.set_physics_process(false)
	await _frames(1)
	c.combatant.apply_damage(c.combatant.life + 1.0, "physical", p.combatant)
	var wells: Array = a.props.get_children().filter(func(n): return n is Hazard and (n as Hazard).kind == "gravity_well")
	runner.check(wells.size() == 1, "a gravity well where it fell (%d)" % wells.size())
	if wells.size() == 1:
		var h := wells[0] as Hazard
		runner.check(is_equal_approx(h.size.x, DB.enemy("collapsar").death_hazard_radius * 2.0)
			and is_equal_approx(h.lifetime, DB.enemy("collapsar").death_hazard_time), "its size and time")
		var d0 := p.global_position.length()
		h.set_physics_process(false)
		for i in 5:
			h.carry_all(0.1)
		runner.check(p.global_position.length() < d0 - 0.2, "it pulls the player in")
		h.set_physics_process(true)
		for i in 400:
			if not is_instance_valid(h) or not h.active:
				break
			await runner.get_tree().physics_frame
		runner.check(not is_instance_valid(h) or not h.active, "and closes after its time")
	a.queue_free()
	await _frames(2)
