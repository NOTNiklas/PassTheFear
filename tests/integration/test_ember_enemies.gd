extends RefCounted
## FP-11a: the Ember Waste's enemies (REGION_EMBER_WASTE.md §5).
## - data: cinder_construct, brass_sentinel, dune_stalker, sun_acolyte, cinder_husk and forgewright exist
##   with the region's resistances (the waste's things resist fire and take more cold; the brass machines
##   also conduct lightning) and traits (burn, bleed, the Husk's slag burst, the Forgewright's heals);
## - models: every one reuses a rigged model through the asset registry (no new Meshy models in FP-11a),
##   plays at its model_scale and carries its own tint; the three that want an own model say so in the
##   registry ("placeholder, own Meshy model pending");
## - the Dune Stalker leaps (RavagerBrain), the Brass Sentinel guards (KnightBrain).

var runner
var _root: Node3D

const IDS := ["cinder_construct", "brass_sentinel", "dune_stalker", "sun_acolyte", "cinder_husk", "forgewright"]
const PENDING := ["cinder_construct", "brass_sentinel", "sun_acolyte"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Ember")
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
	var e := Enemy.create(DB.enemy(id), 17)
	_root.add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_ember_enemy_data() -> void:
	for id in IDS:
		var d := DB.enemy(id)
		runner.check(d != null, "%s exists" % id)
		if d == null:
			continue
		runner.check(float(d.resistances.get("fire", 0.0)) >= 30.0, "%s: the waste's things resist fire" % id)
		runner.check(float(d.resistances.get("cold", 0.0)) <= -20.0, "%s: and take more cold" % id)
		runner.check(d.archetype != "boss", "%s: a regular enemy" % id)
	var c := DB.enemy("cinder_construct")
	runner.check(c.archetype == "melee" and c.damage_type == "fire" and c.status_effect == "burn"
		and float(c.resistances["fire"]) >= 60.0 and float(c.resistances["cold"]) <= -30.0,
		"cinder construct: a fire construct, burns, resists fire most and takes most cold")
	var s := DB.enemy("brass_sentinel")
	runner.check(s.archetype == "knight" and s.armor >= 150.0 and float(s.resistances.get("lightning", 0.0)) < 0.0
		and s.base_life > c.base_life, "brass sentinel: armoured mechanical guardian, conducts lightning")
	var d2 := DB.enemy("dune_stalker")
	runner.check(d2.archetype == "ravager" and d2.status_effect == "bleed" and d2.move_speed > 5.0,
		"dune stalker: a fast leaper that bleeds")
	var a := DB.enemy("sun_acolyte")
	runner.check(a.archetype == "ranged" and a.attack_shape == "projectile" and a.damage_type == "fire"
		and a.status_effect == "burn", "sun acolyte: fire bolts that ignite")
	var h := DB.enemy("cinder_husk")
	runner.check(h.death_hazard == "burn" and h.death_hazard_time > 0.0 and h.move_speed < c.move_speed,
		"cinder husk: slow, bursts into burning slag")
	var f := DB.enemy("forgewright")
	runner.check(f.archetype == "support" and f.support_heal_pct > 0.0 and f.support_status == "warded"
		and float(f.resistances.get("lightning", 0.0)) < 0.0, "forgewright: mends and wards the machines")
	# a step above the Sunken Crown (Region III ends at level 15)
	runner.check(d2.base_life > DB.enemy("reef_stalker").base_life and s.base_life > DB.enemy("crownguard").base_life
		and a.base_life > DB.enemy("tidecaller").base_life and h.base_life > DB.enemy("brine_bloat").base_life,
		"sturdier than their Sunken Crown counterparts")


func test_models_are_tinted_reuses() -> void:
	var expect := {
		"cinder_construct": ["BOS_SlagOverseer_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"brass_sentinel": ["ENM_AshboundKnight_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"dune_stalker": ["ENM_ReefStalker_HQ", ["Idle", "Run", "Attack", "Charge", "Hit", "Death"]],
		"sun_acolyte": ["ENM_Tidecaller_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
		"cinder_husk": ["ENM_Sporebloat_HQ", ["Idle", "Run", "Attack", "Hit", "Death"]],
	}
	for id in expect:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(expect[id][0]), "%s → %s (%s)" % [id, expect[id][0], path])
	for id in ["dune_stalker", "sun_acolyte"]:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		runner.check(is_equal_approx(float(entry.get("model_scale", 0.0)), DB.enemy(id).model_scale),
			"%s: registry and data agree on the scale" % id)
	for id in PENDING:
		var entry := AssetRegistry.entry_for("enemy:" + id)
		var notes: Dictionary = entry.get("target_notes", {})
		runner.check(str(notes.get("enemy:" + id, "")).contains("placeholder, own Meshy model pending"),
			"%s: the registry notes its own model is pending" % id)
	runner.check(DB.enemy("forgewright").model_path.ends_with("ENM_Cultist.glb"), "forgewright: the cultist model")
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
		runner.check(tint.r >= tint.b, "%s: warm, not sea-blue" % id)
		var top := e.visual.model_height()
		runner.check(top > 1.2 and top < 3.4, "%s stands %.2f m" % [id, top])
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_dune_stalker_leaps_and_sentinel_guards() -> void:
	var p := _arena()
	var r := _enemy("dune_stalker", Vector3(0, 0, 8.0))
	var s := _enemy("brass_sentinel", Vector3(12, 0, 0))
	await _frames(1)
	runner.check(s.brain is KnightBrain, "brass sentinel → KnightBrain")
	runner.check(r.brain is RavagerBrain, "dune stalker → RavagerBrain")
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


func test_cinder_husk_bursts_into_burning_slag() -> void:
	GameState.new_character("warden", "Ember")
	# a minimal area to receive the hazard
	var area := StubArea.new()
	area.area_level = 17
	runner.add_child(area)
	area.props = Node3D.new()
	area.add_child(area.props)
	area.actors = Node3D.new()
	area.add_child(area.actors)
	var e := Enemy.create(DB.enemy("cinder_husk"), 17)
	area.actors.add_child(e)
	e.global_position = Vector3(3, 0, 3)
	e.set_physics_process(false)
	await _frames(1)
	e._death_hazard()
	var hz: Array = area.props.get_children().filter(func(n): return n is Hazard)
	runner.check(hz.size() == 1, "a hazard is left behind")
	if hz.size() == 1:
		var h: Hazard = hz[0]
		runner.check(h.kind == "burn" and h.lifetime > 0.0 and h.lifetime <= 4.0, "a short pool of burning slag")
		runner.check(is_equal_approx(h.size.x, DB.enemy("cinder_husk").death_hazard_radius * 2.0), "of the husk's radius")
	area.queue_free()
	await _frames(2)


class StubArea extends AreaBase:
	func _ready() -> void:
		pass
