extends Node
## Balance probe: each class fights in the forest for a fixed time using every ready skill.
## Prints kills, damage dealt per second and damage taken. Run with BALANCE=1.

const FIGHT_TIME := 20.0


func _ready() -> void:
	await get_tree().process_frame
	for cid in DB.class_order():
		await _probe(cid)
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _probe(cid: String) -> void:
	# fixed seeds: world generation (global RNG) and every combatant's RNG
	seed(4242)
	Combatant.seed_base = 4242
	Combatant._seed_seq = 0
	GameState.new_character(cid, "Probe")
	QuestManager.reset()
	GameState.spawn_point = "default"
	get_tree().change_scene_to_file("res://scenes/world/forest.tscn")
	await _wait(0.5)
	var p: Player = get_tree().current_scene.get("player")
	p.global_position = Vector3(0, 0.1, 44)
	var kills := [0]
	var dealt := [0.0]
	var taken := [0.0]
	var cb := func(_a, _b, _c, _d): kills[0] += 1
	EventBus.enemy_killed.connect(cb)
	var cb2 := func(_pos, amount: float, _crit, _type, to_player: bool):
		if amount > 0.0:
			if to_player:
				taken[0] += amount
			else:
				dealt[0] += amount
	EventBus.damage_number.connect(cb2)
	var t := 0.0
	var deaths := 0
	while t < FIGHT_TIME:
		if p.is_dead():
			deaths += 1
			p.revive()
		var near: Node3D = null
		for e in get_tree().get_nodes_in_group("enemy"):
			if near == null or (e as Node3D).global_position.distance_to(p.global_position) < \
					near.global_position.distance_to(p.global_position):
				near = e
		if near != null:
			var d := near.global_position.distance_to(p.global_position)
			if d > 9.0:
				p.global_position = p.global_position.move_toward(near.global_position, 4.0)
			if p.combatant.life < p.combatant.max_life() * 0.35:
				p._use_flask("life")
			for slot in [3, 2, 1, 0]:
				var sk := GameState.skill_in_slot(slot)
				if sk == null or sk.behavior in ["dash", "buff"] and slot != 0:
					continue
				if p.runner.cooldown_left(sk.skill_id) <= 0.0 and p.combatant.can_pay(sk.mana_cost):
					var ut := p.runner.activate(slot, near.global_position)
					if ut > 0.0:
						await _wait(ut)
						t += ut
						break
		await _wait(0.1)
		t += 0.1
	EventBus.enemy_killed.disconnect(cb)
	EventBus.damage_number.disconnect(cb2)
	var res = p.class_resource
	if res != null:
		print("BAL %-10s focus at end %d" % [cid, int(res.value)])
	print("BAL %-10s kills %2d  dps %5.1f  taken %5.0f  deaths %d  lvl %d" % [cid, kills[0],
		dealt[0] / FIGHT_TIME, taken[0], deaths, GameState.level])
