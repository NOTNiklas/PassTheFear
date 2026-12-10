class_name BossHollowKing
extends Enemy
## The Hollow King: three phases.
## P1 cleave cone + overhead line slam. P2 (<66%) adds rift circles around the player,
## summons a skeleton guard once and leaves burning cracks. P3 (<33%) attacks faster,
## chains cleave into slam and spawns more rifts.

var phase := 1
var engaged := false
var _pattern := 0
var _cracks: Array = []


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	combatant.health_changed.connect(_on_health)


func _physics_process(delta: float) -> void:
	if not engaged and state != "dead":
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null and p.global_position.distance_to(global_position) < 15.0:
			engaged = true
			_aggro(p)
			EventBus.boss_engaged.emit(def.display_name, combatant)
			Sfx.play("boss_roar", global_position)
			visual.play_timed("Cast", 1.0)
			_cooldown = 1.2
	if not engaged:
		velocity = Vector3.ZERO
		visual.play("Idle")
		return
	super._physics_process(delta)


func _on_health(cur: float, maxv: float) -> void:
	var r := cur / maxv
	var np := 1
	if r < 0.33:
		np = 3
	elif r < 0.66:
		np = 2
	if np > phase and not combatant.dead:
		phase = np
		EventBus.boss_phase_changed.emit(phase)
		EventBus.message.emit("The Hollow King rages!" if phase == 3 else "The Hollow King calls the dead!",
			Color(1, 0.5, 0.3))
		Sfx.play("boss_roar", global_position)
		Vfx.ring(self, global_position, 6.0, Color(0.6, 0.2, 1.0), 0.8, 0.6)
		var rig = get_tree().get_first_node_in_group("camera_rig")
		if rig != null:
			rig.add_shake(0.6)
		if phase == 2:
			_summon_guard()


func _summon_guard() -> void:
	var scene := get_tree().current_scene
	if not scene.has_method("spawn_enemy"):
		return
	for i in 3:
		var ang := TAU * i / 3.0
		var pos := global_position + Vector3(cos(ang), 0, sin(ang)) * 4.0
		Vfx.ring(self, pos, 1.2, Color(0.6, 0.2, 1.0), 0.6)
		scene.spawn_enemy("skeleton", pos, area_level, 0)


func _wants_attack(dist: float, reach: float) -> bool:
	return dist <= reach or (phase >= 2 and dist < 16.0 and randf() < 0.02)


func _speed_mult() -> float:
	return 0.72 if phase == 3 else 1.0


func _begin_attack() -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_attack_dir = to.normalized() if dist > 0.01 else visual.forward()
	visual.face(_attack_dir, true)
	var choice := "cleave"
	if dist > def.attack_range + 1.5:
		choice = "rifts"
	else:
		_pattern += 1
		var opts := ["cleave", "slam"]
		if phase >= 2:
			opts.append("rifts")
		choice = opts[_pattern % opts.size()]
	var wind := def.attack_windup * _speed_mult()
	state = "windup"
	_cooldown = def.attack_cooldown * _speed_mult()
	var scene := get_tree().current_scene
	match choice:
		"cleave":
			_state_t = wind
			visual.play_timed("Attack", wind + 0.35)
			var t := Telegraph.spawn(scene, global_position, _attack_dir, "cone", wind,
				{"radius": def.attack_radius + 0.5, "degrees": 140.0})
			t.resolved.connect(func(ts: Array): _hit_all(ts, 1.0, "cleave"))
			if phase == 3:
				_followup_slam(wind + 0.25)
		"slam":
			wind *= 1.25
			_state_t = wind
			visual.play_timed("Attack2", wind + 0.4)
			var t2 := Telegraph.spawn(scene, global_position, _attack_dir, "line", wind,
				{"length": 10.0, "width": 2.4})
			t2.resolved.connect(func(ts: Array): _hit_all(ts, 1.5, "slam"))
		"rifts":
			_state_t = wind
			visual.play_timed("Cast", wind + 0.3)
			var n := 3 if phase == 2 else 5
			for i in n:
				var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
				var tr := Telegraph.spawn(scene, target.global_position + off, Vector3.FORWARD, "circle",
					wind + 0.35 + 0.12 * i, {"radius": 2.0, "color": Color(0.6, 0.2, 1.0, 0.5)})
				tr.resolved.connect(func(ts: Array): _hit_all(ts, 0.9, "rift", tr.global_position))
	Sfx.play("telegraph", global_position, -4.0)


func _followup_slam(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if state == "dead" or not is_instance_valid(self) or not _valid_target():
		return
	var t := Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "line", 0.55,
		{"length": 10.0, "width": 2.4})
	t.resolved.connect(func(ts: Array): _hit_all(ts, 1.2, "slam"))
	visual.play_timed("Attack2", 0.9)
	state = "windup"
	_state_t = 0.6


func _hit_all(targets: Array, mult: float, kind: String, at: Vector3 = Vector3.INF) -> void:
	if state == "dead":
		return
	for t in targets:
		_deal(t, mult)
	var rig = get_tree().get_first_node_in_group("camera_rig")
	match kind:
		"cleave":
			Vfx.arc(self, global_position, _attack_dir, def.attack_radius + 0.5, 140.0, Color(0.8, 0.7, 1.0, 0.5))
			Sfx.play("swing", global_position)
		"slam":
			var end := global_position + _attack_dir * 10.0
			for i in 5:
				var p := global_position.lerp(end, (i + 1) / 5.0)
				Vfx.sparks(self, p + Vector3(0, 0.2, 0), Color(0.6, 0.5, 0.4), 10, 5.0, 0.5)
			Vfx.beam(self, global_position + Vector3(0, 0.1, 0), end + Vector3(0, 0.1, 0), Color(0.7, 0.3, 1.0), 1.2, 0.4)
			Sfx.play("slam", global_position)
			if rig != null:
				rig.add_shake(0.5)
			if phase >= 2:
				_spawn_crack(global_position.lerp(end, 0.6))
		"rift":
			Vfx.flash(self, at + Vector3(0, 0.5, 0), 1.6, Color(0.6, 0.2, 1.0, 0.7), 0.3)
			Vfx.sparks(self, at + Vector3(0, 0.3, 0), Color(0.7, 0.3, 1.0), 16, 5.0, 0.5)
			Sfx.play("chaos", at, -4.0)


## Burning ground left by slams in phase 2+: damages the player standing in it.
func _spawn_crack(p: Vector3) -> void:
	var decal := Vfx.ground_decal(self, p, 1.8, Color(0.7, 0.2, 1.0, 0.35), 6.0)
	for i in 12:
		await get_tree().create_timer(0.5).timeout
		if not is_instance_valid(self) or state == "dead":
			break
		for t in get_tree().get_nodes_in_group("player_team"):
			if (t as Node3D).global_position.distance_to(p) < 1.8:
				_deal(t, 0.12)
	if is_instance_valid(decal):
		decal.queue_free()


func _on_died(killer: Combatant) -> void:
	super._on_died(killer)
	EventBus.boss_defeated.emit(def.enemy_id)
	EventBus.message.emit("The Hollow King has fallen.", Color(1, 0.85, 0.4))
