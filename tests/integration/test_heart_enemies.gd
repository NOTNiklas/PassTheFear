extends RefCounted
## FP-14a: the Heart Beneath the World's primeval creatures (REGION_HEART_BENEATH.md §5).
## - data: marrow_crawler, vein_hound, ashen_augur, rib_warden, ash_clot and inverted_cantor exist with the
##   region's resistances (things of the first fire shrug off fire, cold stills them) and traits (the crawler's
##   speed and bleed, the hound's leap and burn, the augur's burning fire bolts, the warden's armour, the clot's
##   death vein, the cantor's mending and wards), a step above the Rift;
## - models: every one reuses a rigged model through the asset registry (no new Meshy models in FP-14a), plays at
##   its model_scale and carries its own warm tint; the registry notes that each wants its own model
##   ("placeholder, own Meshy model pending");
## - the hound leaps (RavagerBrain), the warden guards (KnightBrain), the cantor mends (SupportBrain), and an Ash
##   Clot's death leaves a heart vein that beats soon and throws the player off.

var runner
var _root: Node3D

const IDS := ["marrow_crawler", "vein_hound", "ashen_augur", "rib_warden", "ash_clot", "inverted_cantor"]
## Each id and the rigged model it plays on.
const MODELS := {
	"marrow_crawler": "ENM_Thornling_HQ",
	"vein_hound": "ENM_BloodRavager_HQ",
	"ashen_augur": "ENM_Tidecaller_HQ",
	"rib_warden": "ENM_AshboundKnight_HQ",
	"ash_clot": "ENM_Sporebloat_HQ",
	"inverted_cantor": "ENM_DrownedCourtier_HQ",
}
## Each id and its Rift counterpart (the step above).
const RIFT := {
	"marrow_crawler": "voidspawn",
	"vein_hound": "rift_stalker",
	"ashen_augur": "void_seer",
	"rib_warden": "shard_sentinel",
	"ash_clot": "collapsar",
	"inverted_cantor": "rift_weaver",
}


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Heart")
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
	var e := Enemy.create(DB.enemy(id), 32)
	(parent if parent != null else _root).add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_heart_enemy_data() -> void:
	for id in IDS:
		var d := DB.enemy(id)
		runner.check(d != null, "%s exists" % id)
		if d == null:
			continue
		runner.check(float(d.resistances.get("fire", 0.0)) >= 40.0, "%s: born of the first fire, it shrugs fire off" % id)
		runner.check(float(d.resistances.get("cold", 0.0)) <= -20.0, "%s: cold stills it" % id)
		runner.check(float(d.resistances.get("chaos", 0.0)) >= 30.0, "%s: and the turned-out reality does not unmake it" % id)
		runner.check(d.archetype != "boss" and d.death_echo == 0.0, "%s: a regular enemy, no echo" % id)
		var r := DB.enemy(RIFT[id])
		runner.check(d.base_life > r.base_life and d.base_damage > r.base_damage and d.life_per_level >= r.life_per_level,
			"%s: sturdier and harder-hitting than the %s" % [id, RIFT[id]])
	var c := DB.enemy("marrow_crawler")
	runner.check(c.archetype == "melee" and c.move_speed > 4.5 and c.status_effect == "bleed", "marrow crawler: a quick swarmer that bleeds")
	var h := DB.enemy("vein_hound")
	runner.check(h.archetype == "ravager" and h.status_effect == "burn" and h.move_speed > 6.0, "vein hound: a fast leaper that burns")
	var a := DB.enemy("ashen_augur")
	runner.check(a.archetype == "ranged" and a.attack_shape == "projectile" and a.damage_type == "fire" and a.status_effect == "burn",
		"ashen augur: fire bolts that set alight (and turn back in an inversion)")
	var w := DB.enemy("rib_warden")
	runner.check(w.archetype == "knight" and w.armor >= 240.0, "rib warden: the fossil-armoured guard")
	var k := DB.enemy("ash_clot")
	runner.check(k.archetype == "melee" and k.death_hazard == "heart_vein" and k.death_hazard_time > 0.0 and k.move_speed < 3.0,
		"ash clot: slow, and bursts into a heart vein")
	var t := DB.enemy("inverted_cantor")
	runner.check(t.archetype == "support" and t.support_heal_pct > DB.enemy("rift_weaver").support_heal_pct and t.support_status == "warded",
		"inverted cantor: mends more and wards")


func test_models_are_tinted_reuses() -> void:
	for id in MODELS:
		var path := AssetRegistry.resolve("enemy:" + id, DB.enemy(id).model_path)
		runner.check(path.contains(MODELS[id]), "%s → %s (%s)" % [id, MODELS[id], path])
		var entry := AssetRegistry.entry_for("enemy:" + id)
		if entry.has("model_scale"):
			runner.check(is_equal_approx(float(entry["model_scale"]), DB.enemy(id).model_scale),
				"%s: registry and data agree on the scale" % id)
		var notes: Dictionary = entry.get("target_notes", {})
		runner.check(str(notes.get("enemy:" + id, "")).contains("placeholder, own Meshy model pending"),
			"%s: the registry notes its own model is pending" % id)
	var p := _arena()
	var x := 0.0
	var made := {}
	for id in IDS:
		made[id] = _enemy(id, Vector3(x, 0, 30))
		x += 4.0
	await _frames(1)
	for id in IDS:
		var e: Enemy = made[id]
		for clip in ["Idle", "Run", "Attack", "Hit", "Death"]:
			runner.check(e.visual.has(clip), "%s has %s" % [id, clip])
		var tint := DB.enemy(id).model_tint
		runner.check(tint != Color(1, 1, 1) and e.visual.albedo_mult == tint, "%s carries its tint" % id)
		runner.check(tint.r > tint.b, "%s: ash-warm, not void-violet" % id)
		var top := e.visual.model_height()
		runner.check(top > 1.0 and top < 3.6, "%s stands %.2f m" % [id, top])
	runner.check(p != null, "arena alive")
	await _cleanup()


func test_hound_leaps_warden_guards_cantor_mends() -> void:
	var p := _arena()
	var h := _enemy("vein_hound", Vector3(0, 0, 8.0))
	var w := _enemy("rib_warden", Vector3(12, 0, 0))
	var t := _enemy("inverted_cantor", Vector3(-12, 0, 0))
	await _frames(1)
	runner.check(w.brain is KnightBrain, "rib warden → KnightBrain")
	runner.check(h.brain is RavagerBrain, "vein hound → RavagerBrain")
	runner.check(t.brain is SupportBrain, "inverted cantor → SupportBrain")
	w.set_physics_process(false)
	t.set_physics_process(false)
	var rb := h.brain as RavagerBrain
	rb._charge_cd = 0.0
	rb._guard_cd = 0.0
	h._cooldown = 99.0
	h._aggro(p)
	var life0 := p.combatant.life
	var n := 0
	while rb.charge_hits == 0 and n < 150:
		await _frames(1)
		n += 1
	runner.check(rb.charge_hits == 1, "the leap hit the target (after %d frames)" % n)
	runner.check(p.combatant.life < life0, "and hurt it (%.0f → %.0f)" % [life0, p.combatant.life])
	await _cleanup()


func test_an_ash_clot_bursts_into_a_heart_vein() -> void:
	GameState.new_character("warden", "Heart")
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 32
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
	p.global_position = Vector3(1.0, 0.05, 0)
	var c := _enemy("ash_clot", Vector3.ZERO, a.actors)
	c.set_physics_process(false)
	await _frames(1)
	c.combatant.apply_damage(c.combatant.life + 1.0, "physical", p.combatant)
	var veins: Array = a.props.get_children().filter(func(n): return n is Hazard and (n as Hazard).kind == "heart_vein")
	runner.check(veins.size() == 1, "a heart vein where it burst (%d)" % veins.size())
	if veins.size() == 1:
		var h := veins[0] as Hazard
		runner.check(is_equal_approx(h.size.x, DB.enemy("ash_clot").death_hazard_radius * 2.0)
			and is_equal_approx(h.lifetime, DB.enemy("ash_clot").death_hazard_time), "its size and time")
		runner.check(h._beat_t <= Hazard.VEIN_WARN + 0.61, "it beats soon (%.2f s)" % h._beat_t)
		var life0 := p.combatant.life
		var d0 := p.global_position.length()
		h.set_physics_process(false)
		var t := 0.0
		while h.beats == 0 and t < 5.0:
			h.vein_step(0.1)
			t += 0.1
		runner.check(h.beat_hits == 1 and p.combatant.life < life0 and p.global_position.length() > d0 + 2.0,
			"its beat burns the player and throws them off")
		h.set_physics_process(true)
		for i in 500:
			if not is_instance_valid(h) or not h.active:
				break
			await runner.get_tree().physics_frame
		runner.check(not is_instance_valid(h) or not h.active, "and stills after its time")
	a.queue_free()
	await _frames(2)
