extends RefCounted
## Day 12: elite modifiers (roll counts, stats, windup, on-hit status, death explosion, name
## label), data-driven boss phases and boss status immunity.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Elite")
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
	p.combatant.stats.set_source("test", {"evasion": -100000.0, "block": -1000.0, "life": 100000.0})
	p.combatant.reset_full()
	return p


func _enemy(id: String, pos: Vector3, rarity: int = 0, mods: Array = []) -> Enemy:
	var e := Enemy.create(DB.enemy(id), 3, rarity)
	e.forced_modifiers = PackedStringArray(mods)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	return e


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_roll_counts_by_rarity() -> void:
	_arena()
	var n := _enemy("skeleton", Vector3(30, 0, 0), Enemy.Rarity.NORMAL)
	var m := _enemy("skeleton", Vector3(32, 0, 0), Enemy.Rarity.MAGIC)
	var r := _enemy("skeleton", Vector3(34, 0, 0), Enemy.Rarity.RARE)
	runner.check(n.elite_mods.is_empty(), "normal monsters have no elite modifiers")
	runner.check(m.elite_mods.size() == 1, "magic → 1 modifier")
	runner.check(r.elite_mods.size() == 2 and r.elite_mods[0] != r.elite_mods[1], "rare → 2 distinct modifiers")
	runner.check(r.elite_name().ends_with(DB.enemy("skeleton").display_name) and r.elite_name().split(" ").size() >= 3,
		"rare name carries both prefixes (%s)" % r.elite_name())
	runner.check(r.life_bar != null and r.life_bar.name_label != null and r.life_bar.name_label.text == r.elite_name(),
		"life bar shows the elite name")
	runner.check(n.life_bar.name_label == null, "normal monster has no name label")
	await _cleanup()


func test_stat_and_windup_modifiers() -> void:
	var p := _arena()
	var plain := _enemy("skeleton", Vector3(3, 0, 0), Enemy.Rarity.MAGIC, ["fortified"])
	var hasted := _enemy("skeleton", Vector3(-3, 0, 0), Enemy.Rarity.MAGIC, ["hasted"])
	runner.expect_near(hasted.combatant.stats.get_stat("move_speed") - plain.combatant.stats.get_stat("move_speed"), 35.0, 0.01)
	runner.check(plain.combatant.stats.get_stat("res_fire") >= hasted.combatant.stats.get_stat("res_fire") + 19.9,
		"fortified adds resistances")
	runner.check(plain.combatant.stats.get_stat("armor") > hasted.combatant.stats.get_stat("armor") * 1.5,
		"fortified increases armour")
	for e in [plain, hasted]:
		e.target = p
		e.call("_begin_attack")
	runner.expect_near(hasted._state_t, plain._state_t * 0.8, 0.001)
	await _cleanup()


func test_hit_status_and_vampiric() -> void:
	var p := _arena()
	var e := _enemy("skeleton", Vector3(1.5, 0, 0), Enemy.Rarity.RARE, ["frostbound", "vampiric"])
	e.combatant.apply_damage(e.combatant.max_life() * 0.5, "physical", null)
	var before := e.combatant.life
	e.call("_deal", p, 1.0)
	runner.check(p.combatant.has_status("chill"), "frostbound hits chill")
	runner.check(e.combatant.life > before, "vampiric leeches life (%.1f → %.1f)" % [before, e.combatant.life])
	await _cleanup()


func test_volatile_death_explosion() -> void:
	var p := _arena()
	var e := _enemy("skeleton", Vector3(1.0, 0, 0), Enemy.Rarity.MAGIC, ["volatile"])
	var life0 := p.combatant.life
	e.combatant.apply_damage(e.combatant.max_life() * 2.0, "physical", null)
	await _frames(5)
	runner.check(is_equal_approx(p.combatant.life, life0), "no damage before the telegraph resolves")
	await runner.get_tree().create_timer(1.2).timeout
	await _frames(2)
	runner.check(p.combatant.life < life0, "volatile explosion hits the player (%.0f → %.0f)" % [life0, p.combatant.life])
	await _cleanup()


func test_boss_immunity_and_minion_exclusion() -> void:
	_arena()
	var b: Enemy = BossHollowKing.new()
	b.def = DB.enemy("hollow_king")
	b.area_level = 3
	b.rarity = Enemy.Rarity.RARE  # bosses never roll elite modifiers
	_root.add_child(b)
	b.global_position = Vector3(40, 0, 0)
	var s := _enemy("skeleton", Vector3(30, 0, 0))
	runner.check(b.elite_mods.is_empty(), "bosses get no elite modifiers")
	runner.check(not b.combatant.apply_status("taunted"), "boss is immune to taunt")
	runner.check(not b.combatant.has_status("taunted"), "no taunt on the boss")
	runner.check(b.combatant.apply_status("chill"), "boss still takes other statuses")
	runner.check(s.combatant.apply_status("taunted"), "regular enemy can be taunted")
	await _cleanup()


func test_phases_come_from_data() -> void:
	_arena()
	var orig: BossPhaseData = DB.boss_phases["hollow_king_p2"]
	var test_ph: BossPhaseData = orig.duplicate()
	test_ph.life_threshold = 0.9
	test_ph.speed_mult = 0.5
	test_ph.summon_count = 0
	DB.boss_phases["hollow_king_p2"] = test_ph
	var b: Boss = BossHollowKing.new()
	b.def = DB.enemy("hollow_king")
	b.area_level = 3
	_root.add_child(b)
	b.global_position = Vector3(40, 0, 0)
	b.combatant.apply_damage(b.combatant.max_life() * 0.12, "physical", null)  # 88 %
	runner.check(b.phase == 2, "edited threshold 0.9 → phase 2 at 88 %")
	runner.expect_near(b.call("_speed_mult"), 0.5, 0.001)
	b.combatant.apply_damage(b.combatant.max_life() * 0.6, "physical", null)  # 28 %: skips to 3
	runner.check(b.phase == 3, "phase 3 below 33 %")
	DB.boss_phases["hollow_king_p2"] = orig
	runner.check(DB.phases_of("hollow_king").size() == 3, "three Hollow King phases in data")
	await _cleanup()


func test_boss_combat_events_drive_arena() -> void:
	var p := _arena()
	var seen: Array = []
	var cb := func(ctx: Dictionary): seen.append(ctx.get("boss_id"))
	var cbp := func(ctx: Dictionary): seen.append("phase%d" % ctx.get("phase"))
	CombatEvents.subscribe("boss_engaged", cb)
	CombatEvents.subscribe("boss_phase_changed", cbp)
	CombatEvents.subscribe("boss_defeated", cb)
	var b: Boss = BossHollowKing.new()
	b.def = DB.enemy("hollow_king")
	b.area_level = 3
	_root.add_child(b)
	b.global_position = p.global_position + Vector3(0, 0, 8)
	await _frames(3)
	b.combatant.apply_damage(b.combatant.max_life() * 0.5, "physical", null)
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	CombatEvents.unsubscribe("boss_engaged", cb)
	CombatEvents.unsubscribe("boss_phase_changed", cbp)
	CombatEvents.unsubscribe("boss_defeated", cb)
	runner.check(seen == ["hollow_king", "phase2", "hollow_king"], "engage → phase → defeat events (%s)" % str(seen))
	await _cleanup()


## Day 19: the Cinder Abbot is pure data on the generic controller, and the Ember Crucible's fixed
## encounters reference valid data (the loop driver plays it; this keeps the data honest).
func test_cinder_abbot_and_crucible_data() -> void:
	_arena()
	runner.check(DB.boss("cinder_abbot") != null and DB.phases_of("cinder_abbot").size() == 2, "Abbot: boss data + 2 phases")
	var b := Boss.new()
	b.def = DB.enemy("cinder_abbot")
	b.area_level = 3
	_root.add_child(b)
	b.global_position = Vector3(40, 0, 0)
	runner.check(b.get_script() == Boss and b.combatant.is_boss, "Abbot runs on the generic Boss controller")
	runner.check(not b.combatant.apply_status("taunted"), "Abbot is immune to taunt")
	b.combatant.apply_damage(b.combatant.max_life() * 0.52, "physical", null)
	runner.check(b.phase == 2 and b.call("_speed_mult") < 1.0, "phase 2 below 50 %% (phase %d)" % b.phase)
	# rewards cover one smithy craft from ash shards alone
	var shards := 0
	for id in DB.boss("cinder_abbot").guaranteed_items:
		shards += 1 if id == "ash_shard" else 0
	var cheapest := 99
	for r in CraftingService.recipes("smithy"):
		var rr: CraftingRecipeData = r
		if rr.inputs.size() == 1 and rr.inputs.has("ash_shard"):
			cheapest = mini(cheapest, int(rr.inputs["ash_shard"]))
	runner.check(shards >= cheapest, "boss shards (%d) pay for the cheapest shard recipe (%d)" % [shards, cheapest])
	# crucible: registered area, valid fixed encounters, one guaranteed rare elite
	runner.check(SceneRouter.AREAS.has("crucible") and ResourceLoader.exists(SceneRouter.AREAS["crucible"]["scene"]), "crucible registered")
	# VS-01a: the encounters are authored markers in the crucible scene
	var scene: Node = (load(SceneRouter.AREAS["crucible"]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	var rares := 0
	var bosses := 0
	for m in lay.markers():
		if m is LayoutEncounter:
			for id in m.enemies:
				runner.check(DB.enemy(id) != null, "crucible enemy %s exists" % id)
			if m.rarity == Enemy.Rarity.RARE:
				rares += m.count
		elif m is LayoutBoss:
			bosses += 1
			runner.check(m.enemy_id == "cinder_abbot" and DB.boss(m.enemy_id) != null, "crucible boss is the Abbot")
	runner.check(bosses == 1, "crucible has one boss marker (%d)" % bosses)
	scene.free()
	runner.check(rares == 1, "exactly one guaranteed elite (%d)" % rares)
	await _cleanup()


func _ash_king(at: Vector3) -> Boss:
	var b := Boss.new()
	b.def = DB.enemy("ash_king")
	b.area_level = 6
	_root.add_child(b)
	b.global_position = at
	return b


## VS-01g: the Ash King – three data phases, ember accent, knights in phase 2, nova and burning edge in 3.
func test_ash_king_phases_nova_and_burning_edge() -> void:
	var p := _arena()
	runner.check(DB.phases_of("ash_king").size() == 3, "three Ash King phases in data")
	var b := _ash_king(p.global_position + Vector3(0, 0, 6))
	await _frames(3)
	runner.check(b.engaged and b.arena_center != Vector3.INF, "engaged; the arena centre is set")
	runner.check(b.accent().r > 0.9 and b.accent().b < 0.3, "ember accent colour")
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	runner.check(b.phase == 2 and b.current_phase().summon_enemy_id == "ashbound_knight"
		and b.current_phase().summon_count == 2, "phase 2 calls two Ashbound Knights")
	runner.check(b.current_phase().ranged_pattern == "leap", "phase 2 closes gaps with a leap")
	b.combatant.apply_damage(b.combatant.max_life() * 0.3, "physical", null)
	runner.check(b.phase == 3, "phase 3 below 33 %")
	var ph := b.current_phase()
	runner.check(ph.nova_interval > 0.0 and ph.edge_radius > 0.0, "phase 3 has a nova and a burning edge")
	runner.check(not b.in_burning_edge(b.arena_center + Vector3(3, 0, 0)), "the middle is safe")
	runner.check(b.in_burning_edge(b.arena_center + Vector3(ph.edge_radius + 1.0, 0, 0)), "the edge burns")
	b.set_physics_process(true)
	b.state = "chase"
	b._nova_t = 0.0
	b._cooldown = 99.0
	await _frames(3)
	runner.check(b.novas_cast == 1, "a nova is cast when its timer runs out (%d)" % b.novas_cast)
	p.global_position = b.arena_center + Vector3(0, 0, ph.edge_radius + 2.0)
	var life0 := p.combatant.life
	await runner.get_tree().create_timer(1.2).timeout
	runner.check(p.combatant.life < life0, "standing in the burning edge hurts")
	b.combatant.apply_damage(b.combatant.max_life() * 2.0, "physical", null)
	await _frames(2)
	runner.check(b._edge_decals.is_empty(), "the fire dies with the King")
	await _cleanup()


## VS-01g: the leap closes the distance onto the telegraphed spot.
func test_ash_king_leap_closes_distance() -> void:
	var p := _arena()
	var b := _ash_king(p.global_position + Vector3(0, 0, 10))
	await _frames(3)
	b.combatant.apply_damage(b.combatant.max_life() * 0.4, "physical", null)
	p.global_position = b.global_position + Vector3(0, 0, -10)
	b.target = p
	b.state = "chase"
	b._begin_attack()
	await runner.get_tree().create_timer(1.4).timeout
	var d := Vector2(b.global_position.x - p.global_position.x, b.global_position.z - p.global_position.z).length()
	runner.check(d < 3.0, "the King landed next to the target (%.1f m)" % d)
	await _cleanup()


## VS-01g: boss guarantee – an equipment drop of rare rarity or better.
func test_rare_or_better_guarantee() -> void:
	GameState.new_character("warden", "Loot")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var ok := true
	for i in 30:
		var it := LootGenerator.roll_rare_or_better(6, rng, 0.0)
		ok = ok and it != null and it.rarity >= ItemInstance.Rarity.RARE and DB.item(it.base_id).slot != ""
	runner.check(ok, "30 rolls: all equipment, all rare or better")
	runner.check(DB.boss("ash_king").guaranteed_rare >= 1, "the Ash King guarantees one")
