class_name Enemy
extends CharacterBody3D
## Generic monster: chase via NavigationAgent3D, telegraphed attacks, stagger, death, loot.
## Minions (summoned by the player) reuse this with team "player_team".

signal defeated(enemy: Enemy)

enum Rarity { NORMAL, MAGIC, RARE }

var def: EnemyDefinition
var combatant: Combatant
var visual: CharacterVisual
var agent: NavigationAgent3D
var hurtbox: Hurtbox
var body_radius := 0.45
var rarity: int = Rarity.NORMAL
var is_minion := false
var summoner: Node3D = null
var lifetime := -1.0
var area_level := 1
var target: Node3D = null
var state := "idle"
var home := Vector3.ZERO

var _state_t := 0.0
var _cooldown := 0.0
var _repath := 0.0
var _telegraph: Telegraph = null
var _attack_dir := Vector3.FORWARD
var _bar_root: Node3D
var _bar_fill: MeshInstance3D
var _bar_bg: MeshInstance3D
var _bar_timer := 0.0
## Status pips above the life bar (pooled quads, recoloured on status_changed).
const MAX_PIPS := 6
var _pips: Array[MeshInstance3D] = []
var _strafe := 1.0
var _aggro_shared := false
var _knock := Vector3.ZERO  # knockback velocity, decays quickly

## Knockback tuning (m/s): base, cap, decay (m/s²). Bosses and staggered-immune targets ignore it.
const KNOCK_MIN := 1.5
const KNOCK_MAX := 6.0
const KNOCK_DECAY := 40.0


static func create(p_def: EnemyDefinition, p_level: int, p_rarity: int = 0) -> Enemy:
	var e := Enemy.new()
	e.def = p_def
	e.area_level = p_level
	e.rarity = p_rarity
	return e


func _ready() -> void:
	add_to_group("player_team" if is_minion else "enemy")
	collision_layer = 1 << 1 if is_minion else 1 << 2
	collision_mask = 1 | (1 << 2) if not is_minion else 1
	body_radius = def.body_radius * (1.15 if rarity == Rarity.RARE else 1.0)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = body_radius * 0.85
	cap.height = max(1.6, body_radius * 3.0)
	shape.shape = cap
	shape.position.y = cap.height * 0.5
	add_child(shape)
	hurtbox = Hurtbox.attach(self, "player_team" if is_minion else "enemy", body_radius, cap.height)

	combatant = Combatant.new()
	combatant.name = "Combatant"
	combatant.team = "player" if is_minion else "enemy"
	combatant.level = area_level
	combatant.is_boss = def.archetype == "boss"
	combatant.is_minion = is_minion
	combatant.stagger_threshold = def.stagger_threshold
	combatant.stun_immune = combatant.is_boss
	add_child(combatant)
	_setup_stats()
	combatant.reset_full()
	combatant.died.connect(_on_died)
	combatant.damaged.connect(_on_damaged)
	combatant.stunned.connect(_on_stunned)
	combatant.status_applied.connect(_on_status_applied)

	visual = CharacterVisual.new()
	visual.name = "Visual"
	add_child(visual)
	var sc := def.model_scale * (1.12 if rarity == Rarity.RARE else 1.0)
	visual.load_model(def.model_path, sc)
	if rarity == Rarity.MAGIC:
		visual.set_tint(Color(0.35, 0.5, 1.0))
	elif rarity == Rarity.RARE:
		visual.set_tint(Color(1.0, 0.8, 0.2))
	elif is_minion:
		visual.set_tint(Color(0.5, 1.0, 0.7))

	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.5
	agent.radius = body_radius
	agent.avoidance_enabled = false
	add_child(agent)

	home = global_position
	_cooldown = randf_range(0.2, def.attack_cooldown)
	_strafe = 1.0 if randf() < 0.5 else -1.0
	if not combatant.is_boss:
		_build_bar()


func _setup_stats() -> void:
	var lv := area_level - 1
	var life := def.base_life + def.life_per_level * lv
	var dmg_more := 0.0
	match rarity:
		Rarity.MAGIC:
			life *= 1.8
			dmg_more = 20.0
		Rarity.RARE:
			life *= 3.2
			dmg_more = 45.0
	var s := {"life": life, "armor": def.armor * (1.0 + 0.08 * lv), "evasion": 10.0 + 4.0 * lv,
		"damage": dmg_more, "move_speed": 10.0 if rarity == Rarity.RARE else 0.0}
	for k in def.resistances:
		s["res_" + str(k)] = float(def.resistances[k])
	if is_minion and summoner != null:
		var ps: Stats = summoner.get("combatant").stats
		s["life"] = life * (1.0 + ps.get_stat("minion_life") / 100.0)
		s["damage"] = ps.get_stat("damage_minion") + float(summoner.get("combatant").level) * 3.0
	combatant.stats.set_source("base", s)


# ----------------------------------------------------------------- health bar
func _build_bar() -> void:
	_bar_root = Node3D.new()
	add_child(_bar_root)
	_bar_root.position.y = max(2.2, body_radius * 4.4) * def.model_scale
	var w := 1.0 if rarity == Rarity.NORMAL else 1.4
	_bar_bg = _bar_quad(Vector2(w + 0.06, 0.14), Color(0, 0, 0, 0.75), 0)
	var col := Color(0.85, 0.15, 0.1)
	if is_minion:
		col = Color(0.3, 0.85, 0.4)
	elif rarity == Rarity.MAGIC:
		col = Color(0.35, 0.5, 1.0)
	elif rarity == Rarity.RARE:
		col = Color(1.0, 0.75, 0.15)
	_bar_fill = _bar_quad(Vector2(w, 0.09), col, 1)
	for i in MAX_PIPS:
		var pip := _bar_quad(Vector2(0.1, 0.1), Color.WHITE, 2)
		pip.position = Vector3(-w * 0.5 + 0.05 + i * 0.13, 0.15, 0.01)
		pip.visible = false
		_pips.append(pip)
	combatant.status_changed.connect(_refresh_pips)
	_bar_root.visible = false


## Shows one coloured pip per active status (colour from StatusEffectData).
func _refresh_pips() -> void:
	var ids: Array = combatant.status_list()
	for i in _pips.size():
		var pip := _pips[i]
		pip.visible = i < ids.size()
		if pip.visible:
			var sd := DB.status(ids[i])
			(pip.material_override as StandardMaterial3D).albedo_color = sd.color if sd != null else Color.WHITE
	if not ids.is_empty():
		_bar_timer = maxf(_bar_timer, 1.0)


func _bar_quad(size: Vector2, col: Color, prio: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = prio
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar_root.add_child(mi)
	return mi


func _update_bar(delta: float) -> void:
	if _bar_root == null:
		return
	_bar_timer = max(0.0, _bar_timer - delta)
	_bar_root.visible = (_bar_timer > 0.0 or rarity != Rarity.NORMAL or is_minion) and not combatant.dead
	if not _bar_root.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		# face the camera manually so the fill can be left-aligned in local space
		_bar_root.global_basis = cam.global_basis
	var r := clampf(combatant.life_ratio(), 0.0, 1.0)
	var full := (_bar_fill.mesh as QuadMesh).size.x
	_bar_fill.scale.x = max(0.001, r)
	_bar_fill.position = Vector3(-full * 0.5 * (1.0 - r), 0.0, 0.005)


# ----------------------------------------------------------------- feedback
func on_hit_feedback(_hit: HitData, dealt: float) -> void:
	if dealt > 0.0 and not combatant.is_boss and not combatant.dead:
		apply_knockback(_hit.origin, dealt, _hit.is_crit)
		if _hit.is_crit:
			visual.hit_pause(0.06)
	if dealt > 0.0:
		_bar_timer = 4.0
		if target == null and not is_minion:
			_aggro(_hit.source.actor() if _hit.source != null else null)


## Pushes the enemy away from `origin`; strength grows with the share of life lost.
func apply_knockback(origin: Vector3, dealt: float, crit: bool) -> void:
	var away := global_position - origin
	away.y = 0.0
	if away.length() < 0.01:
		return
	var k := clampf(dealt / maxf(1.0, combatant.max_life()) * 20.0, KNOCK_MIN, KNOCK_MAX)
	if crit:
		k = minf(KNOCK_MAX, k * 1.5)
	_knock = away.normalized() * k


func _on_damaged(_amount: float, _type: String, _crit: bool) -> void:
	visual.flash(Color(1, 1, 1), 0.55)
	_bar_timer = 4.0


func _on_stunned(duration: float) -> void:
	if combatant.dead:
		return
	_cancel_telegraph()
	state = "stagger"
	_state_t = duration
	visual.play_timed("Hit", min(duration, 0.6))


func _cancel_telegraph() -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func _on_died(_killer: Combatant) -> void:
	_cancel_telegraph()
	state = "dead"
	collision_layer = 0
	collision_mask = 1
	hurtbox.disable()
	remove_from_group("enemy")
	remove_from_group("player_team")
	visual.play("Death", 1.0, 0.08, true)
	Sfx.play("death", global_position, -3.0)
	if _bar_root != null:
		_bar_root.visible = false
	if not is_minion:
		var xp := def.xp * (1.0 + 0.12 * (area_level - 1))
		if rarity == Rarity.MAGIC:
			xp *= 2.0
		elif rarity == Rarity.RARE:
			xp *= 4.0
		EventBus.enemy_killed.emit(def.enemy_id, global_position, xp, combatant.is_boss)
		_drop_loot()
	defeated.emit(self)
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(self, "position:y", position.y - 1.5, 1.5)
	tw.tween_callback(queue_free)


func _drop_loot() -> void:
	var scene := get_tree().current_scene
	if not scene.has_method("drop_item"):
		return
	var rng := GameState.rng
	var rolls := 1
	var bonus := 0.0
	if rarity == Rarity.MAGIC:
		rolls = 2
		bonus = 40.0
	elif rarity == Rarity.RARE:
		rolls = 3
		bonus = 120.0
	if combatant.is_boss:
		rolls = 6
		bonus = 300.0
	for i in rolls:
		if rng.randf() < def.loot_chance or i > 0:
			var item := LootGenerator.roll_drop(area_level, rng, bonus + GameState.stats.get_stat("item_rarity"))
			if item != null:
				scene.drop_item(item, global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))


# ----------------------------------------------------------------- AI
## Taunt (status "taunted"): forced onto the taunter.
func _on_status_applied(status_id: String, source: Combatant) -> void:
	if status_id != "taunted" or source == null or not is_instance_valid(source) or is_minion:
		return
	var a := source.actor()
	if a != null and a.is_inside_tree():
		target = a
		if state == "idle":
			state = "chase"


## While taunted, other attackers cannot pull this enemy away.
func is_taunted() -> bool:
	return combatant.has_status("taunted")


func _aggro(t: Node3D) -> void:
	if t == null or not is_instance_valid(t) or (is_taunted() and _valid_target() and t != target):
		return
	target = t
	if state == "idle":
		state = "chase"
	if not _aggro_shared:
		_aggro_shared = true
		for e in get_tree().get_nodes_in_group("enemy"):
			if e != self and e is Enemy and (e as Enemy).target == null and \
					e.global_position.distance_to(global_position) < 7.0:
				(e as Enemy)._aggro(t)


func _find_target() -> Node3D:
	var group := "enemy" if is_minion else "player_team"
	var best: Node3D = null
	var bd := def.aggro_range if not is_minion else 14.0
	for n in get_tree().get_nodes_in_group(group):
		var c = n.get("combatant")
		if c == null or c.dead:
			continue
		var d: float = (n as Node3D).global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = n
	return best


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	_update_bar(delta)
	if state == "dead":
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	if is_minion:
		lifetime -= delta
		if lifetime <= 0.0 and lifetime > -100.0 or summoner == null or not is_instance_valid(summoner):
			combatant.apply_damage(combatant.life + 1.0, "physical", null)
			return
	_cooldown = max(0.0, _cooldown - delta)
	_state_t -= delta
	if combatant.is_disabled() and state != "stagger":
		_cancel_telegraph()
		state = "stagger"
		_state_t = 0.2
	var spd := def.move_speed * (1.0 + combatant.stats.get_stat("move_speed") / 100.0) * combatant.slow_factor()
	var desired := Vector3.ZERO
	match state:
		"idle":
			_repath -= delta
			if _repath <= 0.0:
				_repath = 0.4
				var t := _find_target()
				if t != null:
					_aggro(t)
				elif is_minion and summoner != null:
					if summoner.global_position.distance_to(global_position) > 3.5:
						desired = _nav_dir(summoner.global_position)
			if is_minion and summoner != null and summoner.global_position.distance_to(global_position) > 3.0:
				desired = _nav_dir(summoner.global_position)
		"chase":
			if not _valid_target():
				target = null
				state = "idle"
			else:
				var to := target.global_position - global_position
				to.y = 0.0
				var dist := to.length()
				var reach := def.attack_range + body_r(target)
				if _wants_attack(dist, reach) and _cooldown <= 0.0 and _has_los(target):
					_begin_attack()
				elif def.archetype in ["ranged", "caster"] and dist < def.attack_range * 0.45:
					desired = -to.normalized()  # kite away
				elif dist > reach * 0.85 or not _has_los(target):
					desired = _nav_dir(target.global_position)
				else:
					desired = to.normalized().cross(Vector3.UP) * _strafe * 0.35
					visual.face(to)
				if is_minion and summoner != null and summoner.global_position.distance_to(global_position) > 16.0:
					target = null
					state = "idle"
		"windup":
			if _valid_target() and def.attack_shape == "projectile":
				var to2 := target.global_position - global_position
				to2.y = 0.0
				_attack_dir = to2.normalized()
				visual.face(_attack_dir)
			if _state_t <= 0.0:
				_resolve_attack()
				state = "recover"
				_state_t = def.attack_recover
		"recover":
			if _state_t <= 0.0:
				state = "chase" if _valid_target() else "idle"
		"stagger":
			if _state_t <= 0.0 and not combatant.is_disabled():
				state = "chase" if _valid_target() else "idle"
	_separate(desired)
	if desired.length() > 0.01 and state in ["chase", "idle"]:
		desired = desired.normalized()
		velocity.x = desired.x * spd
		velocity.z = desired.z * spd
		visual.face(desired)
		visual.play("Run", spd / 4.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		if state in ["chase", "idle"]:
			visual.play("Idle")
	velocity.x += _knock.x
	velocity.z += _knock.z
	move_and_slide()
	velocity.x -= _knock.x
	velocity.z -= _knock.z
	_knock = _knock.move_toward(Vector3.ZERO, KNOCK_DECAY * delta)


func _wants_attack(dist: float, reach: float) -> bool:
	return dist <= reach


func body_r(n: Node) -> float:
	var r = n.get("body_radius")
	return r if r != null else 0.4


func _valid_target() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var c = target.get("combatant")
	return c != null and not c.dead


func _has_los(t: Node3D) -> bool:
	if def.attack_shape != "projectile":
		return true
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.2, 0), t.global_position + Vector3(0, 1.2, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _nav_dir(goal: Vector3) -> Vector3:
	_repath -= get_physics_process_delta_time()
	if _repath <= 0.0:
		_repath = 0.25
		agent.target_position = goal
	var nxt := agent.get_next_path_position()
	var d := nxt - global_position
	d.y = 0.0
	if d.length() < 0.05 or NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		d = goal - global_position
		d.y = 0.0
	return d.normalized()


func _separate(desired: Vector3) -> void:
	# light crowd separation so packs don't stack on one point
	if state == "dead":
		return
	var push := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemy" if not is_minion else "player_team"):
		if e == self or not (e is Node3D):
			continue
		var d: Vector3 = global_position - (e as Node3D).global_position
		d.y = 0.0
		var l := d.length()
		var min_d := body_radius + body_r(e)
		if l > 0.01 and l < min_d:
			push += d / l * (min_d - l)
	if push.length() > 0.0:
		global_position += push * 0.3
	if desired == Vector3.ZERO:
		return


func _begin_attack() -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	_attack_dir = to.normalized() if to.length() > 0.01 else visual.forward()
	visual.face(_attack_dir, true)
	state = "windup"
	var wind := def.attack_windup * (0.85 if rarity == Rarity.RARE else 1.0)
	_state_t = wind
	_cooldown = def.attack_cooldown + randf_range(0.0, 0.4)
	var anim_name := "Cast" if def.archetype == "caster" else "Attack"
	visual.play_timed(anim_name, wind + 0.25)
	var group := "enemy" if is_minion else "player_team"
	match def.attack_shape:
		"cone":
			_telegraph = Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "cone", wind,
				{"radius": def.attack_radius + 0.3, "degrees": 100.0, "target_group": group, "color": _tele_color()})
		"circle":
			var p := target.global_position
			_telegraph = Telegraph.spawn(get_tree().current_scene, p, _attack_dir, "circle", wind,
				{"radius": def.attack_radius, "target_group": group, "color": _tele_color()})
		"line":
			_telegraph = Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "line", wind,
				{"length": def.attack_range + 1.0, "width": def.attack_radius, "target_group": group, "color": _tele_color()})
		"projectile":
			_telegraph = null
	if _telegraph != null:
		_telegraph.resolved.connect(_on_telegraph_resolved)
	if not is_minion:
		Sfx.play("telegraph", global_position, -10.0)


func _tele_color() -> Color:
	return Color(0.3, 1.0, 0.5, 0.25) if is_minion else Color(1.0, 0.25, 0.1, 0.5)


func _on_telegraph_resolved(targets: Array) -> void:
	_telegraph = null
	if state == "dead" or combatant.is_disabled():
		return
	for t in targets:
		_deal(t, 1.0)
	var col := Color(1, 0.4, 0.2) if def.damage_type == "fire" else Color(0.9, 0.85, 0.8)
	if def.attack_shape == "circle":
		Sfx.play("fire" if def.damage_type == "fire" else "slam", global_position, -4.0)
	else:
		Sfx.play("swing", global_position, -6.0)
		Vfx.arc(self, global_position, _attack_dir, def.attack_radius, 100.0, Color(col, 0.35), 0.15)


func _resolve_attack() -> void:
	if def.attack_shape == "projectile" and _valid_target():
		var start := global_position + Vector3(0, 1.3, 0) + _attack_dir * 0.6
		var group := "enemy" if is_minion else "player_team"
		Projectile.spawn(get_tree().current_scene, start, _attack_dir, def.projectile_speed, def.attack_range * 1.6,
			group, def.projectile_color, func(t: Node3D): _deal(t, 1.0), {"size": 0.7})
		Sfx.play("arrow", global_position, -6.0)


func _deal(t: Node3D, mult: float) -> void:
	if t == null or not is_instance_valid(t):
		return
	var tc = t.get("combatant")
	if tc == null or tc.dead:
		return
	var h := DamageService.roll_enemy_hit(combatant, def, mult, combatant.rng)
	h.origin = global_position
	var dealt: float = tc.take_hit(h)
	if t.has_method("on_hit_feedback"):
		t.on_hit_feedback(h, dealt)
