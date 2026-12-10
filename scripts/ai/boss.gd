class_name Boss
extends Enemy
## Generic data-driven boss controller (Day 12). Behaviour comes from BossData (engage range,
## immunities, rewards) and BossPhaseData (thresholds, pattern lists, speed, summons, rifts, cracks).
## Pattern library: "cleave" (wide cone), "slam" (long line), "rifts" (circles around the target).
## documentation/gameplay/BOSSES_AND_ELITES.md

var boss_data: BossData
var phases: Array = []  # BossPhaseData sorted by index
var phase := 1
var engaged := false
var _pattern := 0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	boss_data = DB.boss(def.enemy_id)
	phases = DB.phases_of(def.enemy_id)
	if boss_data != null:
		combatant.immune_statuses = boss_data.immune_statuses
	combatant.health_changed.connect(_on_health)


func current_phase() -> BossPhaseData:
	for ph in phases:
		if ph.phase_index == phase:
			return ph
	return null


func _engage_range() -> float:
	return boss_data.engage_range if boss_data != null else 15.0


func _physics_process(delta: float) -> void:
	if not engaged and state != "dead":
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null and p.global_position.distance_to(global_position) < _engage_range():
			engaged = true
			_aggro(p)
			EventBus.boss_engaged.emit(def.display_name, combatant)
			CombatEvents.emit_event("boss_engaged", {"boss": self, "boss_id": def.enemy_id})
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
	for ph in phases:
		if ph.phase_index > 1 and r < ph.life_threshold:
			np = maxi(np, ph.phase_index)
	if np > phase and not combatant.dead:
		phase = np
		_enter_phase(current_phase())


func _enter_phase(ph: BossPhaseData) -> void:
	EventBus.boss_phase_changed.emit(phase)
	CombatEvents.emit_event("boss_phase_changed", {"boss": self, "boss_id": def.enemy_id, "phase": phase})
	if ph == null:
		return
	if ph.message != "":
		EventBus.message.emit(ph.message, Color(1, 0.5, 0.3))
	if is_inside_tree():
		Sfx.play("boss_roar", global_position)
		Vfx.ring(self, global_position, 6.0, Color(0.6, 0.2, 1.0), 0.8, 0.6)
		var rig = get_tree().get_first_node_in_group("camera_rig")
		if rig != null:
			rig.add_shake(0.6)
		if ph.summon_count > 0 and ph.summon_enemy_id != "":
			_summon(ph)


func _summon(ph: BossPhaseData) -> void:
	var scene := get_tree().current_scene
	if not scene.has_method("spawn_enemy"):
		return
	for i in ph.summon_count:
		var ang := TAU * i / float(ph.summon_count)
		var pos := global_position + Vector3(cos(ang), 0, sin(ang)) * ph.summon_radius
		Vfx.ring(self, pos, 1.2, Color(0.6, 0.2, 1.0), 0.6)
		scene.spawn_enemy(ph.summon_enemy_id, pos, area_level, 0)


func _wants_attack(dist: float, reach: float) -> bool:
	var ph := current_phase()
	if dist <= reach:
		return true
	return ph != null and ph.gap_close_chance > 0.0 and dist < ph.gap_close_range and randf() < ph.gap_close_chance


func _speed_mult() -> float:
	var ph := current_phase()
	return ph.speed_mult if ph != null else 1.0


func _begin_attack() -> void:
	var ph := current_phase()
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	_attack_dir = to.normalized() if dist > 0.01 else visual.forward()
	visual.face(_attack_dir, true)
	var choice := "cleave"
	if dist > def.attack_range + 1.5 and ph != null and ph.ranged_pattern != "":
		choice = ph.ranged_pattern
	else:
		_pattern += 1
		var opts: PackedStringArray = ph.patterns if ph != null else PackedStringArray(["cleave"])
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
			if ph != null and ph.followup_slam:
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
			var n := ph.rift_count if ph != null else 3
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
			var ph := current_phase()
			if ph != null and ph.cracks_on_slam:
				_spawn_crack(global_position.lerp(end, 0.6))
		"rift":
			Vfx.flash(self, at + Vector3(0, 0.5, 0), 1.6, Color(0.6, 0.2, 1.0, 0.7), 0.3)
			Vfx.sparks(self, at + Vector3(0, 0.3, 0), Color(0.7, 0.3, 1.0), 16, 5.0, 0.5)
			Sfx.play("chaos", at, -4.0)


## Burning ground left by slams (cracks_on_slam): damages the player team standing in it.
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
	CombatEvents.emit_event("boss_defeated", {"boss": self, "boss_id": def.enemy_id})
	if boss_data != null and boss_data.defeat_message != "":
		EventBus.message.emit(boss_data.defeat_message, Color(1, 0.85, 0.4))
