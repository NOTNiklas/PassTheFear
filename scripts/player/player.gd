class_name Player
extends CharacterBody3D
## Player controller: camera-relative WASD movement, mouse aim, dodge roll with
## i-frames, skill use through AbilityRunner, flasks, interaction, death.

const DODGE_TIME := 0.5
const DODGE_DIST := 5.2
const DODGE_COOLDOWN := 0.85
const IFRAME_START := 0.04
const IFRAME_END := 0.38
const FLASK_COOLDOWN := 1.0

var combatant: Combatant
var visual: CharacterVisual
var runner: AbilityRunner
var rig: IsoCameraRig
var body_radius := 0.45
var move_speed := 5.0

var _busy := 0.0  # seconds the current action locks movement
var _busy_slow := 0.0  # movement multiplier while busy (0 = rooted)
var _dodge_t := -1.0
var _dodge_dir := Vector3.ZERO
var _dodge_cd := 0.0
var _dash_from := Vector3.ZERO
var _dash_to := Vector3.ZERO
var _dash_t := -1.0
var _dash_time := 0.2
var _flask_cd := {"life": 0.0, "mana": 0.0}
var _held_slot := -1
var _queued_slot := -1
var _queued_t := 0.0
var _interact_target: Node = null
var _dead := false


func _ready() -> void:
	add_to_group("player_team")
	add_to_group("player")
	collision_layer = 1 << 1
	collision_mask = 1  # world
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	combatant = Combatant.new()
	combatant.name = "Combatant"
	combatant.stats = GameState.stats
	combatant.team = "player"
	combatant.level = GameState.level
	combatant.stun_immune = false
	combatant.stagger_threshold = 0.3
	add_child(combatant)
	combatant.weapon = GameState.weapon_profile()
	combatant.reset_full()
	combatant.died.connect(_on_died)
	combatant.damaged.connect(_on_damaged)

	visual = CharacterVisual.new()
	visual.name = "Visual"
	add_child(visual)
	var cdef := GameState.class_def()
	if cdef != null:
		visual.load_model(cdef.model_path)
		move_speed = cdef.move_speed

	runner = AbilityRunner.new()
	runner.name = "Abilities"
	runner.actor = self
	runner.combatant = combatant
	add_child(runner)
	runner.skill_used.connect(_on_skill_used)

	EventBus.player_stats_changed.connect(_on_stats_changed)
	EventBus.level_up.connect(_on_level_up)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.equipment_changed.connect(func(): combatant.weapon = GameState.weapon_profile())
	EventBus.player_spawned.emit(self)


func facing() -> Vector3:
	return visual.forward()


func _on_stats_changed() -> void:
	combatant.weapon = GameState.weapon_profile()
	combatant.level = GameState.level
	combatant.life = min(combatant.life, combatant.max_life())
	combatant.mana = min(combatant.mana, combatant.max_mana())
	combatant.health_changed.emit(combatant.life, combatant.max_life())
	combatant.mana_changed.emit(combatant.mana, combatant.max_mana())


func _on_level_up(_lv: int) -> void:
	combatant.level = GameState.level
	combatant.reset_full()
	Vfx.ring(self, global_position, 2.5, Color(1.0, 0.85, 0.3), 0.8, 0.6)
	Vfx.sparks(self, global_position + Vector3(0, 1, 0), Color(1.0, 0.85, 0.3), 40, 4.0, 1.0)
	Sfx.play("levelup")


func _on_enemy_killed(_id: String, _pos: Vector3, xp: float, _boss: bool) -> void:
	if not _dead:
		GameState.add_xp(xp)
		var leech := combatant.stats.get_stat("life_on_kill")
		if leech > 0.0:
			combatant.heal(leech)


func _on_damaged(amount: float, _type: String, _crit: bool) -> void:
	visual.flash(Color(1, 0.15, 0.1), 0.5)
	if rig != null:
		rig.add_shake(clamp(amount / combatant.max_life(), 0.05, 0.4))


func on_hit_feedback(_hit: HitData, _dealt: float) -> void:
	pass


func _on_died(_killer: Combatant) -> void:
	_dead = true
	velocity = Vector3.ZERO
	visual.play("Death", 1.0, 0.1, true)
	Sfx.play("death", global_position)
	EventBus.player_died.emit()


func revive() -> void:
	_dead = false
	combatant.reset_full()
	visual.play("Idle", 1.0, 0.1, true)


func is_dead() -> bool:
	return _dead


# ----------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if _dead or get_tree().paused:
		return
	if event.is_action_pressed("dodge"):
		_try_dodge()
	elif event.is_action_pressed("potion_life"):
		_use_flask("life")
	elif event.is_action_pressed("potion_mana"):
		_use_flask("mana")
	elif event.is_action_pressed("interact"):
		_interact()
	for i in GameState.BAR_SIZE:
		var action := "attack" if i == 0 else "skill_%d" % i
		if event.is_action_pressed(action):
			_held_slot = i
			_request_skill(i)
		elif event.is_action_released(action) and _held_slot == i:
			_held_slot = -1


func _request_skill(slot: int) -> void:
	if _busy > 0.08 or _dodge_t >= 0.0 or _dash_t >= 0.0:
		_queued_slot = slot  # input buffer
		_queued_t = 0.35
		return
	_use_skill(slot)


func _use_skill(slot: int) -> void:
	if combatant.is_disabled():
		return
	var aim := _aim_point()
	var dir := aim - global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		visual.face(dir, true)
	runner.activate(slot, aim)


func _aim_point() -> Vector3:
	if rig == null:
		return global_position + facing() * 3.0
	var p := rig.mouse_ground_point(global_position.y)
	# snap aim to the enemy under the cursor for comfort
	var best: Node3D = null
	var bd := 1.2
	for e in get_tree().get_nodes_in_group("enemy"):
		var d: float = Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
		if d < bd:
			bd = d
			best = e
	return best.global_position if best != null else p


func _on_skill_used(_slot: int, skill: SkillDefinition, use_time: float) -> void:
	var anim_name := skill.animation if skill.animation != "" else ("Attack" if skill.is_attack() else "Cast")
	if not visual.has(anim_name):
		anim_name = "Attack"
	visual.play_timed(anim_name, use_time)
	_busy = use_time
	_busy_slow = 0.0 if skill.behavior != "projectile" else 0.25
	if skill.is_attack():
		Sfx.play("swing", global_position, -4.0)
	else:
		Sfx.play("cast", global_position, -6.0)


func _try_dodge() -> void:
	if _dodge_cd > 0.0 or _dodge_t >= 0.0 or combatant.is_disabled():
		return
	var mv := _move_input()
	_dodge_dir = mv if mv.length() > 0.1 else facing()
	_dodge_dir = _dodge_dir.normalized()
	_dodge_t = 0.0
	_dodge_cd = DODGE_COOLDOWN
	_busy = 0.0
	visual.face(_dodge_dir, true)
	visual.play_timed("Dodge", DODGE_TIME)
	Sfx.play("dodge", global_position)


func start_dash(dest: Vector3, duration: float, anim_name: String) -> void:
	_dash_from = global_position
	_dash_to = dest
	_dash_time = max(0.08, duration)
	_dash_t = 0.0
	combatant.invulnerable = true
	visual.face(dest - global_position, true)
	if anim_name != "" and visual.has(anim_name):
		visual.play_timed(anim_name, _dash_time)


func apply_buff(id: String, stats: Dictionary, duration: float) -> void:
	runner.apply_buff(id, stats, duration)


func _use_flask(kind: String) -> void:
	if _flask_cd[kind] > 0.0:
		return
	var base_id := "life_flask" if kind == "life" else "mana_flask"
	if GameState.inventory.count_of(base_id) <= 0:
		EventBus.message.emit("No %s flask" % kind, Color(0.8, 0.8, 0.8))
		return
	if kind == "life" and combatant.life >= combatant.max_life():
		return
	if kind == "mana" and combatant.mana >= combatant.max_mana():
		return
	GameState.inventory.consume(base_id, 1)
	_flask_cd[kind] = FLASK_COOLDOWN
	var eff := 1.0 + combatant.stats.get_stat("flask_effect") / 100.0
	if kind == "life":
		_heal_over(combatant.max_life() * 0.45 * eff, 1.2, true)
		Vfx.sparks(self, global_position + Vector3(0, 1, 0), Color(1, 0.2, 0.2), 20, 2.0, 0.8)
	else:
		_heal_over(combatant.max_mana() * 0.5 * eff, 1.2, false)
		Vfx.sparks(self, global_position + Vector3(0, 1, 0), Color(0.3, 0.5, 1), 20, 2.0, 0.8)
	Sfx.play("potion")


func _heal_over(total: float, time: float, life: bool) -> void:
	var steps := 8
	for i in steps:
		if _dead:
			return
		if life:
			combatant.heal(total / steps)
		else:
			combatant.restore_mana(total / steps)
		await get_tree().create_timer(time / steps).timeout


func _interact() -> void:
	if _interact_target != null and is_instance_valid(_interact_target):
		_interact_target.call("interact", self)


func _update_interact() -> void:
	var best: Node = null
	var bd := 2.6
	for n in get_tree().get_nodes_in_group("interactable"):
		var d: float = (n as Node3D).global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	if best != _interact_target:
		_interact_target = best
		var text := ""
		if best != null:
			text = str(best.get("prompt_text")) if best.get("prompt_text") != null else "Interact"
		EventBus.interact_prompt.emit(text)


# ----------------------------------------------------------------- motion
func _move_input() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	if v.length() < 0.1:
		return Vector3.ZERO
	var fwd := Vector3(-1, 0, -1).normalized()
	var right := Vector3(1, 0, -1).normalized()
	if rig != null and rig.camera != null:
		var b := rig.ground_basis()
		fwd = b[0]
		right = b[1]
	return (fwd * v.y + right * v.x)


func _physics_process(delta: float) -> void:
	_dodge_cd = max(0.0, _dodge_cd - delta)
	for k in _flask_cd:
		_flask_cd[k] = max(0.0, float(_flask_cd[k]) - delta)
	_busy = max(0.0, _busy - delta)
	if _queued_t > 0.0:
		_queued_t -= delta
		if _busy <= 0.08 and _dodge_t < 0.0 and _dash_t < 0.0 and _queued_slot >= 0:
			var s := _queued_slot
			_queued_slot = -1
			_use_skill(s)
	elif _held_slot >= 0 and _busy <= 0.0 and _dodge_t < 0.0 and _dash_t < 0.0 and not _dead:
		_use_skill(_held_slot)  # hold to repeat

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	if _dead:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if _dash_t >= 0.0:
		_dash_t += delta
		var k: float = clamp(_dash_t / _dash_time, 0.0, 1.0)
		var p := _dash_from.lerp(_dash_to, k)
		velocity = Vector3((p.x - global_position.x) / delta, velocity.y, (p.z - global_position.z) / delta)
		move_and_slide()
		if k >= 1.0:
			_dash_t = -1.0
			combatant.invulnerable = false
		return

	if _dodge_t >= 0.0:
		_dodge_t += delta
		combatant.invulnerable = _dodge_t >= IFRAME_START and _dodge_t <= IFRAME_END
		var k2 := _dodge_t / DODGE_TIME
		var spd := DODGE_DIST / DODGE_TIME * (1.6 - 1.2 * k2)
		velocity.x = _dodge_dir.x * spd
		velocity.z = _dodge_dir.z * spd
		move_and_slide()
		if _dodge_t >= DODGE_TIME:
			_dodge_t = -1.0
			combatant.invulnerable = false
		return

	var mv := _move_input()
	var speed := move_speed * (1.0 + combatant.stats.get_stat("move_speed") / 100.0) * combatant.slow_factor()
	if combatant.is_disabled():
		speed = 0.0
	if _busy > 0.0:
		speed *= _busy_slow
	velocity.x = mv.x * speed
	velocity.z = mv.z * speed
	move_and_slide()
	if _busy <= 0.0 and not combatant.is_disabled():
		if mv.length() > 0.1:
			visual.face(mv)
			visual.play("Run", speed / 5.0 * 1.1)
		else:
			visual.play("Idle")
	_update_interact()
