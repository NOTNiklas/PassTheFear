extends RefCounted
## Day 11: archetype brains (melee / ranged / support), the Ashen Chanter support enemy, and a mixed
## pack fight.

var runner
var _root: Node3D


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena() -> Player:
	GameState.new_character("warden", "Arch")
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


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _cleanup() -> void:
	_root.queue_free()
	await _frames(2)


func test_brain_per_archetype() -> void:
	var p := _arena()
	var m := _enemy("skeleton", Vector3(20, 0, 0))
	var r := _enemy("skeleton_archer", Vector3(22, 0, 0))
	var c := _enemy("cultist", Vector3(24, 0, 0))
	var s := _enemy("ashen_chanter", Vector3(26, 0, 0))
	await _frames(1)
	runner.check(m.brain.get_script() == EnemyBrain, "melee → EnemyBrain")
	runner.check(r.brain is RangedBrain and c.brain is RangedBrain, "ranged/caster → RangedBrain")
	runner.check(s.brain is SupportBrain, "support → SupportBrain")
	runner.check(m.motor != null and m.life_bar != null, "motor and life bar components attached")
	await _cleanup()


func test_support_heals_and_wards_most_hurt_ally() -> void:
	var p := _arena()
	var chanter := _enemy("ashen_chanter", Vector3(0, 0, 9))
	var hurt := _enemy("skeleton", Vector3(3, 0, 9))
	var fine := _enemy("skeleton", Vector3(-3, 0, 9))
	hurt.set_physics_process(false)
	fine.set_physics_process(false)
	await _frames(2)
	chanter._cooldown = 99.0
	chanter._aggro(p)
	hurt.combatant.life = hurt.combatant.max_life() * 0.4
	var before := hurt.combatant.life
	var sb := chanter.brain as SupportBrain
	sb._support_t = 0.0
	await _frames(2)
	runner.check(sb.heals_done == 1, "one heal cast")
	runner.expect_near(hurt.combatant.life - before, hurt.combatant.max_life() * 0.15, 0.01)
	runner.check(hurt.combatant.has_status("warded"), "healed ally is warded")
	runner.check(not fine.combatant.has_status("warded"), "unhurt ally ignored")
	runner.expect_near(hurt.combatant.damage_taken_mult("physical"), 0.75, 0.001)
	await _frames(10)
	runner.check(sb.heals_done == 1, "heal respects its cooldown")
	await _cleanup()


func test_support_flees_from_close_target() -> void:
	var p := _arena()
	var chanter := _enemy("ashen_chanter", Vector3(0, 0, 2))
	await _frames(2)
	chanter._cooldown = 99.0
	chanter._aggro(p)
	var d0 := _flat(chanter.global_position, p.global_position)
	await _frames(40)
	runner.check(_flat(chanter.global_position, p.global_position) > d0 + 1.0, "chanter fled from the player")
	await _cleanup()


func test_mixed_pack_fight() -> void:
	var p := _arena()
	var pack := [_enemy("skeleton", Vector3(0, 0, 8)), _enemy("skeleton_archer", Vector3(2, 0, 10)),
		_enemy("ashen_chanter", Vector3(-2, 0, 11)), _enemy("ghoul", Vector3(1, 0, 7))]
	var life0 := p.combatant.life
	await _frames(240)
	runner.check(p.combatant.life < life0, "the pack damaged the player")
	var states := {}
	for e in pack:
		runner.check(e.target == p, "%s engaged the player" % e.def.enemy_id)
		states[e.def.enemy_id] = _flat(e.global_position, p.global_position)
	runner.check(float(states["skeleton"]) < 3.5 and float(states["ghoul"]) < 3.5, "melee in reach")
	runner.check(float(states["ashen_chanter"]) > 4.0, "support keeps its distance (%.1f m)" % float(states["ashen_chanter"]))
	await _cleanup()


## VS-01f: the Ashbound Knight raises its shield near the target (block source, removed afterwards).
func test_knight_guard_raises_block_then_lowers_it() -> void:
	var p := _arena()
	var k := _enemy("ashbound_knight", Vector3(0, 0, 4.5))
	await _frames(1)
	runner.check(k.brain is KnightBrain, "knight → KnightBrain")
	var kb := k.brain as KnightBrain
	kb._charge_cd = 99.0
	kb._guard_cd = 0.0
	k._cooldown = 99.0
	k._aggro(p)
	await _frames(3)
	runner.check(kb.mode == "guard" and kb.guards_done == 1, "guard raised (mode %s)" % kb.mode)
	runner.check(is_equal_approx(k.combatant.stats.get_stat("block"), KnightBrain.GUARD_BLOCK), "guard adds block")
	kb._mode_t = 0.0
	await _frames(2)
	runner.check(kb.mode != "guard" and k.combatant.stats.get_stat("block") < 1.0, "guard lowered, block removed")
	await _cleanup()


## VS-01f: the knight charges a target at mid range along a telegraphed line and hits on contact.
func test_knight_charge_closes_distance_and_hits() -> void:
	var p := _arena()
	var k := _enemy("ashbound_knight", Vector3(0, 0, 8.0))
	await _frames(1)
	var kb := k.brain as KnightBrain
	kb._guard_cd = 99.0
	kb._charge_cd = 0.0
	k._cooldown = 99.0
	k._aggro(p)
	var life0 := p.combatant.life
	await _frames(2)
	runner.check(kb.mode == "charge_windup" and kb.charges_done == 1, "charge wound up (mode %s)" % kb.mode)
	var t := 0
	while kb.charge_hits == 0 and t < 120:
		await _frames(1)
		t += 1
	runner.check(kb.charge_hits == 1, "charge hit the target (after %d frames)" % t)
	runner.check(_flat(k.global_position, p.global_position) < 2.5, "knight closed the distance")
	runner.check(p.combatant.life < life0, "charge dealt damage")
	runner.check(kb.mode == "", "charge ended on contact")
	await _cleanup()


## VS-01f: no charge through a wall.
func test_knight_does_not_charge_through_walls() -> void:
	var p := _arena()
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 3, 0.5)
	cs.shape = box
	wall.add_child(cs)
	_root.add_child(wall)
	wall.global_position = Vector3(0, 1.5, 4.0)
	var k := _enemy("ashbound_knight", Vector3(0, 0, 8.0))
	await _frames(1)
	var kb := k.brain as KnightBrain
	kb._guard_cd = 99.0
	kb._charge_cd = 0.0
	k._aggro(p)
	await _frames(3)
	runner.check(kb.charges_done == 0, "no charge with a wall in the line")
	await _cleanup()
