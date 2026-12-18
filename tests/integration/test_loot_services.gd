extends RefCounted
## Day 13: legendary effects in a live arena (Heart of the Last King, The Bone Pact), DoT kill
## events, FP-09h Thornmother's Embrace (thorns after a kill, poison resistance) and Rootsplitter (more
## damage to rooted or poisoned enemies), and the hub services (stash store/take, trader buy/sell) through the UI panels.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("witch", "Legend")
	GameState.level = 20
	GameState.inventory.character_level = 20
	_root = Node3D.new()
	runner.add_child(_root)
	var p := Player.new()
	_root.add_child(p)
	p.set_physics_process(false)
	p.set_process(false)
	return p


func _enemy(pos: Vector3) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 3)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _equip(id: String) -> void:
	var it := ItemInstance.create(id, 10)
	runner.check(GameState.inventory.add(it) and GameState.inventory.equip(it), "equip %s" % id)


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func _kill(e: Enemy, src: Combatant) -> void:
	var h := HitData.new()
	h.source = src
	h.damage = {"physical": 100000.0}
	h.can_be_evaded = false
	e.combatant.take_hit(h)


func test_ember_heart_spreads_burn_and_leaves_ground() -> void:
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	var b := _enemy(Vector3(22, 0, 0))
	var far := _enemy(Vector3(40, 0, 0))
	await _frames(2)
	a.combatant.apply_status("burn", 2.0, -1.0, p.combatant)
	_kill(a, p.combatant)
	runner.check(not b.combatant.has_status("burn"), "no spread without the legendary")
	_equip("unique_last_king_heart")
	runner.check(LegendaryEffects.active("ember_heart"), "effect active while equipped")
	var c := _enemy(Vector3(21, 0, 1))
	await _frames(2)
	var spread0 := LegendaryEffects.spread_count
	var zones0 := LegendaryEffects.zones_spawned
	c.combatant.apply_status("burn", 2.0, -1.0, p.combatant)
	_kill(c, p.combatant)
	runner.check(b.combatant.has_status("burn"), "burn spreads to a neighbour within 4 m")
	runner.check(not far.combatant.has_status("burn"), "no spread beyond 4 m")
	runner.check(LegendaryEffects.spread_count > spread0 and LegendaryEffects.zones_spawned == zones0 + 1,
		"spread counted, one burning-ground zone")
	await _cleanup()


func test_dot_kill_emits_enemy_killed() -> void:
	var p := _arena()
	var e := _enemy(Vector3(30, 0, 0))
	await _frames(2)
	var seen: Array = []
	var cb := func(ctx: Dictionary): seen.append(ctx)
	CombatEvents.subscribe("enemy_killed", cb)
	e.combatant.life = 1.0
	e.combatant.apply_status("burn", 50.0, -1.0, p.combatant)
	for i in 10:
		e.combatant.tick(0.1)
	CombatEvents.unsubscribe("enemy_killed", cb)
	runner.check(e.combatant.dead, "burn killed the enemy")
	runner.check(seen.size() == 1 and seen[0].get("dot") == true and seen[0].get("source") == p.combatant,
		"DoT kill reported with its source")
	await _cleanup()


func test_bone_pact_heals_from_minion_hits() -> void:
	var p := _arena()
	await _frames(1)
	var minion := Combatant.new()
	minion.team = "player"
	minion.is_minion = true
	_root.add_child(minion)
	p.combatant.life = p.combatant.max_life() * 0.5
	var before := p.combatant.life
	CombatEvents.emit_event("hit", {"source": minion, "target": null, "dealt": {"physical": 100.0}})
	runner.expect_near(p.combatant.life, before, 0.001)
	_equip("unique_bone_pact")
	CombatEvents.emit_event("hit", {"source": minion, "target": null, "dealt": {"physical": 100.0}})
	runner.expect_near(p.combatant.life - before, 100.0 * LegendaryEffects.BONE_PACT_LEECH, 0.01)
	CombatEvents.emit_event("hit", {"source": p.combatant, "target": null, "dealt": {"physical": 100.0}})
	runner.expect_near(p.combatant.life - before, 100.0 * LegendaryEffects.BONE_PACT_LEECH, 0.01)
	await _cleanup()


func test_thornmother_thorns_after_a_kill() -> void:
	var p := _arena()
	var a := _enemy(Vector3(20, 0, 0))
	var b := _enemy(Vector3(2, 0, 0))
	await _frames(2)
	_kill(a, p.combatant)
	runner.check(not p.combatant.has_status("thorns"), "no thorns without the Embrace")
	_equip("unique_thornmother_embrace")
	await _frames(1)
	runner.check(LegendaryEffects.active("thorn_bloom"), "thorn_bloom active while equipped")
	var c := _enemy(Vector3(24, 0, 0))
	await _frames(2)
	_kill(c, p.combatant)
	runner.check(p.combatant.has_status("thorns"), "a kill grows a thorn")
	runner.expect_near(p.combatant.status.remaining("thorns"), LegendaryEffects.THORNS_TIME, 0.05)
	p.combatant.invulnerable = false
	p.combatant.life = p.combatant.max_life()
	var rng := RandomNumberGenerator.new()
	var melee := DamageService.roll_enemy_hit(b.combatant, b.def, 3.0, rng)
	melee.can_be_evaded = false
	runner.check(melee.tags.has("melee"), "a skeleton's blow is a melee hit")
	var before := b.combatant.life
	var reflected0 := LegendaryEffects.thorns_reflected
	var dealt := p.combatant.take_hit(melee)
	var back := LegendaryEffects.thorns_reflected - reflected0
	runner.check(dealt > 0.0 and back > 0.0 and b.combatant.life < before, "the thorn returns damage to the attacker")
	runner.check(back <= dealt * LegendaryEffects.THORNS_REFLECT + 0.01, "at most 40%% of the damage taken (%.2f of %.2f)" % [back, dealt])
	var shot := DamageService.roll_enemy_hit(b.combatant, b.def, 1.0, rng)
	shot.tags = PackedStringArray(["projectile"])
	shot.can_be_evaded = false
	var r1 := LegendaryEffects.thorns_reflected
	p.combatant.take_hit(shot)
	runner.check(LegendaryEffects.thorns_reflected == r1, "projectiles are not answered")
	for i in 35:
		p.combatant.status.tick(0.1)
	runner.check(not p.combatant.has_status("thorns"), "the thorn withers after 3 s")
	var r2 := LegendaryEffects.thorns_reflected
	p.combatant.take_hit(DamageService.roll_enemy_hit(b.combatant, b.def, 1.0, rng))
	runner.check(LegendaryEffects.thorns_reflected == r2, "no thorns, no return")
	await _cleanup()


func test_thornmother_poison_resistance() -> void:
	var p := _arena()
	await _frames(1)
	var pc := p.combatant
	pc.apply_status("poison", 10.0, 5.0, null)
	var plain: float = pc.status.tick(1.0).get("chaos", 0.0)
	pc.status.clear()
	_equip("unique_thornmother_embrace")
	await _frames(1)
	runner.check(pc.stats.get_stat("res_poison") >= 50.0, "the Embrace grants poison resistance")
	pc.apply_status("poison", 10.0, 5.0, null)
	var resisted: float = pc.status.tick(1.0).get("chaos", 0.0)
	var expect := 10.0 * DamageService.resist_mult(pc.stats.get_stat("res_chaos")) * DamageService.resist_mult(pc.stats.get_stat("res_poison"))
	runner.expect_near(resisted, expect, 0.01)
	runner.check(resisted < plain * 0.6, "poison hurts much less (%.2f vs %.2f)" % [resisted, plain])
	pc.status.clear()
	pc.apply_status("burn", 10.0, 5.0, null)
	var burn: float = pc.status.tick(1.0).get("fire", 0.0)
	runner.expect_near(burn, 10.0 * DamageService.resist_mult(pc.stats.get_stat("res_fire")), 0.01)
	pc.status.clear()
	await _cleanup()


func test_rootsplitter_more_damage_to_rooted_or_poisoned() -> void:
	var p := _arena()
	var e := _enemy(Vector3(20, 0, 0))
	await _frames(2)
	e.combatant.apply_status("poison", 1.0, 30.0, null)
	runner.expect_near(LegendaryEffects.hit_more(p.combatant, e.combatant), 1.0, 0.001)
	_equip("unique_rootsplitter")
	await _frames(1)
	runner.expect_near(LegendaryEffects.hit_more(p.combatant, e.combatant), 1.0 + LegendaryEffects.ROOTSPLITTER_MORE, 0.001)
	e.combatant.status.clear()
	runner.expect_near(LegendaryEffects.hit_more(p.combatant, e.combatant), 1.0, 0.001)
	e.combatant.apply_status("overgrown", -1.0, 30.0, null)
	runner.expect_near(LegendaryEffects.hit_more(p.combatant, e.combatant), 1.0 + LegendaryEffects.ROOTSPLITTER_MORE, 0.001)
	runner.expect_near(LegendaryEffects.hit_more(e.combatant, p.combatant), 1.0, 0.001)
	# the bonus reaches the damage actually dealt
	e.combatant.status.clear()
	e.combatant.life = e.combatant.max_life()
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"fire": 5.0}
	h.can_be_evaded = false
	var plain := DamageService.apply_hit(h, e.combatant)
	e.combatant.apply_status("blight", -1.0, 30.0, null)
	var dmg_taken_mult := e.combatant.damage_taken_mult("fire")
	var bonus := DamageService.apply_hit(h, e.combatant)
	runner.expect_near(bonus, plain * dmg_taken_mult * (1.0 + LegendaryEffects.ROOTSPLITTER_MORE), 0.01)
	await _cleanup()


func test_stash_and_trader_panels() -> void:
	GameState.new_character("warden", "Hub")
	var inv := GameState.inventory
	var panel := InventoryPanel.new()
	var service := ServicePanel.new()
	runner.add_child(panel)
	runner.add_child(service)
	var ring := ItemInstance.create("iron_ring", 3, ItemInstance.Rarity.RARE)
	inv.add(ring)
	panel.service_mode = "stash"
	runner.check(panel.service_action(ring), "store into the stash")
	runner.check(inv.find_entry(ring).is_empty() and not GameState.stash.find_entry(ring).is_empty(), "item moved")
	service.open("stash")
	runner.check(service.take(ring) and not inv.find_entry(ring).is_empty(), "take back from the stash")
	panel.service_mode = "trader"
	var renew0 := inv.count_of("shard_renewal")
	var asc0 := inv.count_of("shard_ascension")
	runner.check(panel.service_action(ring), "sell the rare")
	runner.check(inv.count_of("shard_renewal") == renew0 + 1 and inv.count_of("shard_ascension") == asc0 + 1, "paid in shards")
	service.open("trader")
	var flasks0 := inv.count_of("life_flask")
	runner.check(service.buy("life_flask") and inv.count_of("life_flask") == flasks0 + 1, "buy a flask")
	while inv.count_of("shard_renewal") > 0:
		inv.consume("shard_renewal", 1)
	runner.check(not service.buy("life_flask"), "cannot buy without shards")
	panel.queue_free()
	service.queue_free()
	await _frames(1)
