class_name Player
extends CharacterBody3D
## Player composition root: wires Combatant, AbilityRunner, CharacterVisual and the
## controller components PlayerInput (devices, aim) and PlayerMotor (dodge, dash).
## Handles skill requests (input buffer, hold-to-repeat), flasks, interaction and death.

const FLASK_COOLDOWN := 1.0
## A skill press is buffered when it arrives with less than this much action time left.
const BUFFER_WINDOW := 0.35
## Skills can start while this little of the previous action remains (animation tail).
const ACTION_TAIL := 0.08

var combatant: Combatant
var visual: CharacterVisual
var runner: AbilityRunner
## Class mechanic node (ClassMechanic: Combat Focus, Arcane Energy, Shadow Resonance) or null.
var class_resource: ClassMechanic = null
var rig: IsoCameraRig
var hurtbox: Hurtbox
var input := PlayerInput.new()
var motor := PlayerMotor.new()
var body_radius := 0.45
var move_speed := 5.0

var _busy := 0.0  # seconds the current action (skill use) locks movement
var _busy_slow := 0.0  # movement multiplier while busy (0 = rooted)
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
	hurtbox = Hurtbox.attach(self, "player_team", body_radius)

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
		visual.load_model(cdef.model_path, 1.0, "class:" + cdef.class_id)
		move_speed = cdef.move_speed

	runner = AbilityRunner.new()
	runner.name = "Abilities"
	runner.actor = self
	runner.combatant = combatant
	add_child(runner)
	runner.skill_used.connect(_on_skill_used)
	if cdef != null:
		class_resource = ClassMechanic.create(cdef.class_mechanic, combatant)
		if class_resource != null:
			add_child(class_resource)

	EventBus.player_stats_changed.connect(_on_stats_changed)
	EventBus.level_up.connect(_on_level_up)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.equipment_changed.connect(func(): combatant.weapon = GameState.weapon_profile())
	EventBus.player_spawned.emit(self)


func facing() -> Vector3:
	return visual.forward()


## Seconds until the current skill action releases movement (0 when free).
func action_time_left() -> float:
	return _busy


func _can_act() -> bool:
	return _busy <= ACTION_TAIL and motor.is_free()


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
	Feedback.play("level_up", global_position)


func _on_enemy_killed(_id: String, _pos: Vector3, xp: float, _boss: bool) -> void:
	if not _dead:
		GameState.add_xp(xp)
		var leech := combatant.stats.get_stat("life_on_kill")
		if leech > 0.0:
			combatant.heal(leech)


func _on_damaged(amount: float, _type: String, _crit: bool) -> void:
	visual.flash(Color(1, 0.15, 0.1), 0.5)
	if amount >= combatant.max_life() * 0.08 and _can_act():
		visual.play_state(AnimStateMachine.State.HIT, "Hit", 0.3)
	if rig != null:
		rig.add_shake(clamp(amount / combatant.max_life(), 0.05, 0.4))


func on_hit_feedback(_hit: HitData, _dealt: float) -> void:
	pass


func _on_died(_killer: Combatant) -> void:
	_dead = true
	velocity = Vector3.ZERO
	visual.play_state(AnimStateMachine.State.DEAD, "Death", 1.0)
	Sfx.play("death", global_position)
	EventBus.player_died.emit()


func revive() -> void:
	_dead = false
	combatant.reset_full()
	visual.reset_state()


func is_dead() -> bool:
	return _dead


# ----------------------------------------------------------------- input
func _input(event: InputEvent) -> void:
	input.note_event(event)


func _unhandled_input(event: InputEvent) -> void:
	if _dead or get_tree().paused:
		return
	if GamepadCursor.menu_focus and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return  # VS-04: the pad is choosing a dialogue/waypoint option, not fighting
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
	if not _can_act():
		_queued_slot = slot  # input buffer
		_queued_t = BUFFER_WINDOW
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
	var targets: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		targets.append((e as Node3D).global_position)
	if rig == null or input.device == PlayerInput.Device.GAMEPAD:
		# stick direction (or facing) + auto-target the best enemy in front
		var stick := PlayerInput.to_world(input.aim_stick(), _ground_basis())
		var dir := stick if stick != Vector3.ZERO else facing()
		var idx := PlayerInput.pick_target(global_position, dir, targets)
		if idx >= 0:
			return targets[idx]
		return global_position + dir.normalized() * (6.0 if stick != Vector3.ZERO else 3.0)
	var p := rig.mouse_ground_point(global_position.y)
	var snap := PlayerInput.snap_to_cursor(p, targets)  # aim at the enemy under the cursor
	return targets[snap] if snap >= 0 else p


func _ground_basis() -> Array:
	if rig != null and rig.camera != null:
		return rig.ground_basis()
	return []


func _on_skill_used(slot: int, skill: SkillDefinition, use_time: float) -> void:
	EventBus.player_action.emit("skill_%d" % slot)
	var anim_name := skill.animation if skill.animation != "" else ("Attack" if skill.is_attack() else "Cast")
	if not visual.has(anim_name):
		anim_name = "Attack"
	visual.play_state(AnimStateMachine.State.ACTION, anim_name, use_time)
	_busy = use_time
	_busy_slow = 0.0 if skill.behavior != "projectile" else 0.25
	if skill.is_attack():
		Sfx.play("swing", global_position, -4.0)
	else:
		Sfx.play("cast", global_position, -6.0)


## Cancel rules: a dodge cancels the running skill action – in STARTUP the skill's effect is
## dropped, in ACTIVE/RECOVERY only the remaining lock ends. A dash cannot be cancelled.
func _try_dodge() -> void:
	if combatant.is_disabled():
		return
	var mv := _move_input()
	if not motor.start_dodge(mv if mv.length() > 0.1 else facing()):
		return
	runner.cancel_action()
	_busy = 0.0
	_queued_slot = -1
	visual.face(motor.dodge_direction(), true)
	visual.play_state(AnimStateMachine.State.DODGE, "Dodge", PlayerMotor.DODGE_TIME)
	Feedback.play("dodge", global_position, motor.dodge_direction())
	EventBus.player_action.emit("dodge")


func start_dash(dest: Vector3, duration: float, anim_name: String) -> void:
	motor.start_dash(global_position, dest, duration)
	combatant.invulnerable = true
	visual.face(dest - global_position, true)
	if anim_name != "" and visual.has(anim_name):
		visual.play_state(AnimStateMachine.State.ACTION, anim_name, maxf(PlayerMotor.MIN_DASH_TIME, duration))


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
	EventBus.player_action.emit("flask_" + kind)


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
	if GamepadCursor.captured or GamepadCursor.menu_focus:  # the stick drives the UI while a panel is open
		return Vector3.ZERO
	return PlayerInput.to_world(input.move_vector(), _ground_basis())


func _physics_process(delta: float) -> void:
	for k in _flask_cd:
		_flask_cd[k] = maxf(0.0, float(_flask_cd[k]) - delta)
	_busy = maxf(0.0, _busy - delta)
	if _queued_t > 0.0:
		_queued_t -= delta
		if _can_act() and _queued_slot >= 0:
			var s := _queued_slot
			_queued_slot = -1
			_use_skill(s)
	elif _held_slot >= 0 and _busy <= 0.0 and motor.is_free() and not _dead:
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

	var mv := _move_input()
	var speed := move_speed * (1.0 + combatant.stats.get_stat("move_speed") / 100.0) * combatant.slow_factor()
	if combatant.is_disabled():
		speed = 0.0
	if _busy > 0.0:
		speed *= _busy_slow
	var was_special := not motor.is_free()
	var h := motor.step(delta, global_position, mv * speed)
	velocity.x = h.x
	velocity.z = h.z
	if was_special or not motor.is_free():
		# i-frames come from the motor while rolling/dashing
		combatant.invulnerable = motor.is_invulnerable()
	move_and_slide()
	if motor.is_free() and not combatant.is_disabled():
		if mv.length() > 0.1 and _busy <= 0.0:
			visual.face(mv)
		visual.locomote(mv.length() > 0.1 and speed > 0.0, speed / 5.0 * 1.1)
	_update_interact()
