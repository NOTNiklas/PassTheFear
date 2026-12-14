extends RefCounted
## FP-09c: the Bloodwood's regional systems.
## - Blight: stacking (+4 % chaos damage taken and −2 % maximum life per stack), one stack shed per
##   6 s, fire dealt burns a stack away, ten stacks burst into Overgrown (rooted);
## - spore ground (Hazard kind "blight") that poisons and blights, withered by a cleansing lantern;
## - the heart-sac switch and the organic sphincter gate;
## - Regrowth (a non-fire death leaves a sprout that rises at half life; a struck sprout dies for good;
##   fire kills at once) and death bursts (a sporebloat's lingering spore cloud).

const SLOT := 95

var runner
var _nodes: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin() -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", "Bloodwood")


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	for f in ["bw_lantern", "bw_sac_a", "bw_sac_b"]:
		GameState.set_flag(f, false)
	GameState.save_slot = _prev_slot
	await _frames(2)


func _stub() -> StubArea:
	var a := StubArea.new()
	a.area_id = "crucible"
	a.area_level = 8
	runner.add_child(a)
	_nodes.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	a.add_child(floor)
	return a


func _player(a: StubArea) -> Player:
	var p := Player.new()
	a.actors.add_child(p)
	a.player = p
	p.set_physics_process(false)
	p.set_process(false)
	return p


func _enemy(a: StubArea, base: String, setup: Callable) -> Enemy:
	var d := (DB.enemy(base).duplicate() as EnemyDefinition)
	setup.call(d)
	var e := Enemy.create(d, 5)
	a.actors.add_child(e)
	e.global_position = a.to_global(Vector3(3, 0, 0))
	e.set_physics_process(false)
	return e


func test_blight_data() -> void:
	var b := DB.status("blight")
	var o := DB.status("overgrown")
	runner.check(b != null and o != null, "blight and overgrown exist")
	runner.check(b.stack_rule == "stacks" and b.max_stacks == 10 and b.decay_one_stack and b.cleansed_by_fire,
		"blight stacks to 10, decays a stack at a time, fire cleanses it")
	runner.check(b.on_max_status == "overgrown" and is_equal_approx(b.max_life_loss_per_stack, 0.02),
		"bursts into overgrown, 2 % life per stack")
	runner.check(o.magnitude_kind == "slow" and o.default_magnitude >= 0.9 and is_equal_approx(o.default_duration, 1.2),
		"overgrown roots for 1.2 s")


func test_blight_stacks_decay_cleanse_and_burst() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a)
	await _frames(2)
	var c := p.combatant
	var life0 := c.max_life()
	for i in 3:
		c.apply_status("blight")
	runner.check(c.status_stacks("blight") == 3, "three stacks (%d)" % c.status_stacks("blight"))
	runner.check(is_equal_approx(c.damage_taken_mult("chaos"), 1.12), "+12 %% chaos damage taken (%.3f)" % c.damage_taken_mult("chaos"))
	runner.check(is_equal_approx(c.damage_taken_mult("fire"), 1.0), "other damage types unaffected")
	runner.check(is_equal_approx(c.max_life(), life0 * 0.94), "−6 %% maximum life (%.1f of %.1f)" % [c.max_life(), life0])
	runner.check(c.life <= c.max_life() + 0.01, "life clamped to the lowered maximum")
	c.tick(6.05)
	runner.check(c.status_stacks("blight") == 2, "one stack shed after 6 s (%d)" % c.status_stacks("blight"))
	c.tick(6.05)
	c.tick(6.05)
	runner.check(not c.has_status("blight"), "all stacks shed in time")
	runner.check(is_equal_approx(c.max_life(), life0), "maximum life restored")
	# fire dealt burns a stack away (through the damage service), at most every 0.5 s
	for i in 4:
		c.apply_status("blight")
	var foe := _enemy(a, "skeleton", func(_d): pass)
	await _frames(1)
	var h := HitData.new()
	h.source = c
	h.damage = {"fire": 5.0}
	h.can_be_evaded = false
	foe.combatant.take_hit(h)
	runner.check(c.status_stacks("blight") == 3, "a fire hit burns a stack (%d)" % c.status_stacks("blight"))
	foe.combatant.take_hit(h)
	runner.check(c.status_stacks("blight") == 3, "not twice within 0.5 s")
	c.tick(0.6)
	var cold := HitData.new()
	cold.source = c
	cold.damage = {"cold": 5.0}
	cold.can_be_evaded = false
	foe.combatant.take_hit(cold)
	runner.check(c.status_stacks("blight") == 3, "cold hits do not cleanse")
	foe.combatant.take_hit(h)
	runner.check(c.status_stacks("blight") == 2, "fire again after the cooldown")
	# ten stacks: the blight bursts, the player is rooted
	var bursts: Array = []
	var cb := func(ev: Dictionary): bursts.append(ev["status"])
	CombatEvents.subscribe("status_burst", cb)
	for i in 8:
		c.apply_status("blight")
	runner.check(not c.has_status("blight") and c.has_status("overgrown"), "ten stacks burst into Overgrown")
	runner.check(c.slow_factor() <= 0.11, "rooted (move factor %.2f)" % c.slow_factor())
	runner.check(bursts == ["blight"], "status_burst event fired %s" % str(bursts))
	runner.check(is_equal_approx(c.max_life(), life0), "the burst clears the life loss")
	c.tick(1.3)
	runner.check(not c.has_status("overgrown"), "Overgrown ends after 1.2 s")
	CombatEvents.unsubscribe("status_burst", cb)
	await _cleanup()


func test_spore_ground_and_cleansing_lantern() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a)
	var h := a.hazard(Vector3(0, 0, 0), Vector2(6, 6), true, "bw_lantern", 0.0, "blight")
	runner.check(h.kind == "blight", "spore ground built")
	var lantern := a.switch("lantern", "bw_lantern", Vector3(5, 0, 0))
	runner.check(lantern.prompt_text == "Light the lantern" and lantern.get_node_or_null("Model") != null, "lantern switch with its model")
	p.global_position = a.to_global(Vector3(1, 0.02, 0))
	await _frames(2)
	h._t = 0.0
	h._physics_process(0.1)
	runner.check(p.combatant.has_status("poison"), "spore ground poisons")
	runner.check(p.combatant.status_stacks("blight") == 1, "stepping in blights at once")
	for i in 4:
		h._t = 0.0
		h._physics_process(0.1)
	runner.check(p.combatant.status_stacks("blight") == 3, "a stack every second (%d after 2.5 s)" % p.combatant.status_stacks("blight"))
	runner.check(not p.combatant.has_status("burn"), "spore ground does not burn")
	p.combatant.remove_status("blight")
	p.combatant.remove_status("poison")
	lantern.interact(null)
	runner.check(GameState.has_flag("bw_lantern"), "lantern lit sets its flag")
	runner.check(lantern.get_node_or_null("LanternLight") != null and lantern.get_node_or_null("Flame") != null, "flame and light added")
	runner.check(not h.active, "the lantern withers the spore ground")
	h._t = 0.0
	h._physics_process(0.1)
	runner.check(not p.combatant.has_status("blight") and not p.combatant.has_status("poison"), "withered ground is harmless")
	# rebuilt with the flag set: lantern lit, ground withered
	var b := _stub()
	var l2 := b.switch("lantern", "bw_lantern", Vector3.ZERO)
	var h2 := b.hazard(Vector3(0, 0, 4), Vector2(4, 4), true, "bw_lantern", 0.0, "blight")
	runner.check(l2.get_node_or_null("LanternLight") != null and not l2.is_in_group("interactable"), "lantern built lit")
	runner.check(not h2.active, "ground built withered")
	await _cleanup()


func test_heart_sacs_open_the_sphincter() -> void:
	await _begin()
	var a := _stub()
	var flags: Array[String] = ["bw_sac_a", "bw_sac_b"]
	var door := a.door("Root_Sphincter", Vector3(0, 0, -6), 0.0, flags, "", "Flesh seals the passage.")
	runner.check(not door.is_open and door.block != null, "sphincter shut")
	runner.check(door._petals.size() >= 7, "petals found (%d)" % door._petals.size())
	var sac_a := a.switch("sac", "bw_sac_a", Vector3(-4, 0, 0))
	var sac_b := a.switch("sac", "bw_sac_b", Vector3(4, 0, 0))
	runner.check(sac_a.prompt_text == "Burst the heart sac", "heart sac prompt")
	sac_a.interact(null)
	runner.check(GameState.has_flag("bw_sac_a") and not door.is_open, "one sac is not enough")
	sac_b.interact(null)
	runner.check(door.is_open and door.link.enabled, "both sacs open the gate")
	await runner.get_tree().create_timer(1.8).timeout
	var all_gone := true
	for pt in door._petals:
		all_gone = all_gone and not (pt["node"] as Node3D).visible
	runner.check(all_gone, "petals drawn back into the ring")
	var m := sac_a.get_node("Model") as Node3D
	runner.check(m.scale.y < 0.5, "burst sac sagged (%.2f)" % m.scale.y)
	var b := _stub()
	var door2 := b.door("Root_Sphincter", Vector3.ZERO, 0.0, flags)
	runner.check(door2.is_open and door2.block == null, "sphincter built open")
	await _cleanup()


func test_regrowth_and_fire() -> void:
	await _begin()
	var a := _stub()
	_player(a)
	var kills: Array = []
	var cb := func(id: String, _pos: Vector3, _xp: float, _boss: bool): kills.append(id)
	EventBus.enemy_killed.connect(cb)
	var e := _enemy(a, "skeleton", func(d: EnemyDefinition): d.regrow = true)
	await _frames(1)
	var full := e.combatant.max_life()
	e.combatant.apply_damage(full * 2.0, "physical", null)
	runner.check(e.state == "sprout" and not e.combatant.dead, "a non-fire death leaves a sprout")
	runner.check(kills.is_empty(), "the sprout is not a kill")
	runner.check(e.is_in_group("enemy") and e.get_node_or_null("Sprout") != null, "sprout stays targetable, shoots grow")
	for i in 3:
		e._sprout_step(1.5)
	runner.check(e.state == "idle" and is_equal_approx(e.combatant.life, full * 0.5), "rises again at half life (%.0f / %.0f)" % [e.combatant.life, full])
	runner.check(e.get_node_or_null("Sprout") == null or e.get_node("Sprout").is_queued_for_deletion(), "sprout gone")
	e.combatant.apply_damage(full * 2.0, "physical", null)
	runner.check(e.state == "dead" and e.combatant.dead and kills.size() == 1, "regrows only once")
	# struck sprout dies for good
	var s := _enemy(a, "skeleton", func(d: EnemyDefinition): d.regrow = true)
	await _frames(1)
	s.combatant.apply_damage(s.combatant.max_life() * 2.0, "cold", null)
	runner.check(s.state == "sprout", "sprout")
	s.combatant.apply_damage(5.0, "physical", null)
	runner.check(s.state == "dead" and kills.size() == 2, "a struck sprout dies for good")
	# fire kills at once
	var f := _enemy(a, "skeleton", func(d: EnemyDefinition): d.regrow = true)
	await _frames(1)
	f.combatant.apply_damage(f.combatant.max_life() * 2.0, "fire", null)
	runner.check(f.state == "dead" and kills.size() == 3, "fire stops the regrowth")
	EventBus.enemy_killed.disconnect(cb)
	await _cleanup()


func test_death_burst_spore_cloud() -> void:
	await _begin()
	var a := _stub()
	var p := _player(a)
	var e := _enemy(a, "skeleton", func(d: EnemyDefinition):
		d.death_hazard = "blight"
		d.death_hazard_radius = 2.5
		d.death_hazard_time = 0.5)
	await _frames(1)
	var before := a.props.get_children().filter(func(n): return n is Hazard).size()
	e.combatant.apply_damage(e.combatant.max_life() * 2.0, "physical", null)
	var hz: Array = a.props.get_children().filter(func(n): return n is Hazard)
	runner.check(hz.size() == before + 1, "death leaves a spore cloud")
	var h: Hazard = hz[-1]
	runner.check(h.kind == "blight" and is_equal_approx(h.size.x, 5.0), "blight kind, 2.5 m radius")
	p.global_position = e.global_position
	await _frames(1)
	h._t = 0.0
	h._physics_process(0.05)
	runner.check(p.combatant.has_status("blight"), "the cloud blights the player")
	h._physics_process(0.6)
	runner.check(not h.active, "the cloud withers after its lifetime")
	await runner.get_tree().create_timer(1.7).timeout
	runner.check(not is_instance_valid(h), "and is removed")
	await _cleanup()
