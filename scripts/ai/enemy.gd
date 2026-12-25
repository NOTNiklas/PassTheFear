class_name Enemy
extends CharacterBody3D
## Generic monster (composition root): shared state machine idle → chase → windup → recover,
## stagger, dead; telegraphed attacks, death, loot. Components (Day 11):
##   EnemyBrain (scripts/ai/brains/) – archetype decisions in "chase" (+ support actions)
##   EnemyMotor – navigation, separation, knockback, body movement
##   EnemyLifeBar – life bar and status pips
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
var _strafe := 1.0
var _aggro_shared := false
var brain: EnemyBrain
var motor: EnemyMotor
var life_bar: EnemyLifeBar
## Elite modifiers (Day 12): rolled for magic (1) / rare (2) monsters from data/elite_modifiers.
## `forced_modifiers` (set before _ready) overrides the roll – used by tests and scripted encounters.
var elite_mods: Array[EliteModifierData] = []
var forced_modifiers: PackedStringArray = []
## VS-01f named monsters (Knight-Captains): a fixed name and extra elite modifiers (set before _ready).
var unique_name := ""
var extra_modifiers := 0
const ELITE_MOD_COUNT := {1: 1, 2: 2}
## FP-09c Regrowth: the damage type of the last blow taken, whether the one regrowth is spent, the
## sprout's countdown and its visual.
var last_damage_type := ""
var regrown := false
var _sprout_t := 0.0
var _sprout: Node3D = null
## FP-12a echoes (REGION_CITY_OF_ECHOES.md §3.1): an echo is a short-lived translucent copy that rose from a
## dying enemy (EnemyDefinition.death_echo) or was summoned as one (BossPhaseData.summon_echo_time). It has
## ECHO_LIFE of the life, ECHO_DAMAGE % less damage, fades after `echo_t` s and gives nothing when it falls.
var is_echo := false
var echo_t := 0.0
## The echo this enemy left when it died (tests, region drivers).
var echo: Enemy = null
const ECHO_LIFE := 0.3
const ECHO_DAMAGE := 40.0
const ECHO_TIME := 5.0
const ECHO_COLOR := Color(0.62, 0.58, 1.0)
const ECHO_ALPHA := 0.45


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
	_roll_elite_mods()
	combatant.reset_full()
	combatant.died.connect(_on_died)
	combatant.damaged.connect(_on_damaged)
	combatant.stunned.connect(_on_stunned)
	combatant.status_applied.connect(_on_status_applied)

	visual = CharacterVisual.new()
	visual.name = "Visual"
	add_child(visual)
	var sc := def.model_scale * (1.12 if rarity == Rarity.RARE else 1.0)
	visual.load_model(def.model_path, sc, "enemy:" + def.enemy_id)
	if def.model_tint != Color(1, 1, 1):
		visual.set_albedo_mult(def.model_tint)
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
	brain = EnemyBrain.for_archetype(def.archetype).attach(self)
	motor = EnemyMotor.new(self)
	if not combatant.is_boss:
		life_bar = EnemyLifeBar.new()
		add_child(life_bar)
		life_bar.build(self)


## Picks distinct elite modifiers (seeded combatant rng) and applies their stats as source "elite".
func _roll_elite_mods() -> void:
	elite_mods.clear()
	if is_minion or combatant.is_boss:
		return
	if not forced_modifiers.is_empty():
		for mid in forced_modifiers:
			var fm := DB.elite_modifier(mid)
			if fm != null:
				elite_mods.append(fm)
	else:
		var want: int = ELITE_MOD_COUNT.get(rarity, 0) + extra_modifiers
		var pool: Array = DB.elite_modifiers.keys()
		pool.sort()
		while elite_mods.size() < want and not pool.is_empty():
			var i := combatant.rng.randi_range(0, pool.size() - 1)
			elite_mods.append(DB.elite_modifiers[pool[i]])
			pool.remove_at(i)
	if elite_mods.is_empty():
		combatant.stats.remove_source("elite")
		return
	var total := {}
	for m in elite_mods:
		for k in m.stats:
			total[k] = float(total.get(k, 0.0)) + float(m.stats[k])
	combatant.stats.set_source("elite", total)


func has_elite_mod(mid: String) -> bool:
	for m in elite_mods:
		if m.modifier_id == mid:
			return true
	return false


func elite_windup_mult() -> float:
	var w := 1.0
	for m in elite_mods:
		w *= m.windup_mult
	return w


## "Hasted Volatile Ghoul" – shown above magic/rare monsters.
func elite_name() -> String:
	if unique_name != "":
		return unique_name
	var parts: PackedStringArray = []
	for m in elite_mods:
		parts.append(m.display_name)
	parts.append(def.display_name)
	return " ".join(parts)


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
# ----------------------------------------------------------------- feedback
func on_hit_feedback(_hit: HitData, dealt: float) -> void:
	if dealt > 0.0 and not combatant.is_boss and not combatant.dead:
		apply_knockback(_hit.origin, dealt, _hit.is_crit)
		if _hit.is_crit:
			visual.hit_pause(0.06)
	if dealt > 0.0:
		if target == null and not is_minion:
			_aggro(_hit.source.actor() if _hit.source != null else null)


## Pushes the enemy away from `origin` (EnemyMotor).
func apply_knockback(origin: Vector3, dealt: float, crit: bool) -> void:
	motor.apply_knockback(origin, dealt, crit)


func _on_damaged(_amount: float, type: String, _crit: bool) -> void:
	last_damage_type = type
	visual.flash(Color(1, 1, 1), 0.55)


func _on_stunned(duration: float) -> void:
	if combatant.dead:
		return
	_cancel_telegraph()
	state = "stagger"
	_state_t = duration
	visual.play_timed("Hit", min(duration, 0.6))


func _cancel_telegraph() -> void:
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.cancel()
	_telegraph = null


func _on_died(killer: Combatant) -> void:
	_cancel_telegraph()
	if _can_regrow():
		_become_sprout()
		return
	if _sprout != null:
		_sprout.queue_free()
		_sprout = null
	state = "dead"
	collision_layer = 0
	collision_mask = 1
	hurtbox.disable()
	remove_from_group("enemy")
	remove_from_group("player_team")
	visual.play("Death", 1.0, 0.08, true)
	Sfx.play("death", global_position, -3.0)
	if life_bar != null:
		life_bar.visible = false
	if is_echo:  # FP-12a: an echo leaves nothing behind; it fades where it stood
		defeated.emit(self)
		_fade_echo()
		return
	for m in elite_mods:
		if m.death_explosion_radius > 0.0:
			_death_explosion(m)
	if def.death_hazard != "":
		_death_hazard()
	if _can_echo():
		echo = _rise_echo(killer)
	if not is_minion:
		var xp := def.xp * (1.0 + 0.12 * (area_level - 1))
		if rarity == Rarity.MAGIC:
			xp *= 2.0
		elif rarity == Rarity.RARE:
			xp *= 4.0
		EventBus.enemy_killed.emit(def.enemy_id, global_position, xp, combatant.is_boss)
		_drop_loot()
		_drop_collectible()
	defeated.emit(self)
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(self, "position:y", position.y - 1.5, 1.5)
	tw.tween_callback(queue_free)


# ----------------------------------------------------------------- FP-09c Regrowth and death bursts
func _can_regrow() -> bool:
	return def.regrow and not regrown and not is_minion and not combatant.is_boss and state != "sprout" \
		and last_damage_type != "fire"


## The plant falls but is not dead: a 1-life sprout that rises again after regrow_time s. Any hit
## on the sprout ends it for good (the killing blow is then a normal death).
func _become_sprout() -> void:
	regrown = true
	state = "sprout"
	_sprout_t = def.regrow_time
	combatant.dead = false
	combatant.life = 1.0
	combatant.status.clear()
	combatant.health_changed.emit(combatant.life, combatant.max_life())
	visual.play("Death", 1.0, 0.08, true)
	Sfx.play("death", global_position, -8.0)
	_sprout = Node3D.new()
	_sprout.name = "Sprout"
	add_child(_sprout)
	for k in 5:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.07
		cm.height = 0.9
		cm.radial_segments = 5
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = Vfx.mat(Color(0.5, 0.9, 0.3), false)
		var a := k * TAU / 5.0
		mi.position = Vector3(cos(a) * 0.25, 0.45, sin(a) * 0.25)
		mi.rotation = Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35)
		_sprout.add_child(mi)
	_sprout.scale = Vector3.ONE * 0.1
	var tw := _sprout.create_tween()
	tw.tween_property(_sprout, "scale", Vector3.ONE, def.regrow_time).set_trans(Tween.TRANS_SINE)


func _sprout_step(delta: float) -> void:
	_sprout_t -= delta
	if _sprout_t > 0.0:
		return
	# rises again
	if _sprout != null:
		_sprout.queue_free()
		_sprout = null
	combatant.life = combatant.max_life() * def.regrow_life
	combatant.health_changed.emit(combatant.life, combatant.max_life())
	state = "idle"
	visual.play("Idle", 1.0, 0.3, true)
	Vfx.ring(get_tree().current_scene, global_position + Vector3(0, 0.2, 0), 2.0, Color(0.5, 0.9, 0.3), 0.5)
	Sfx.play("chaos", global_position, -4.0)


# ----------------------------------------------------------------- FP-12a echoes
## True when this death leaves an echo: the definition's chance, never for echoes, minions or bosses, and
## never after a lightning killing blow (lightning scatters the memory).
func _can_echo() -> bool:
	return def.death_echo > 0.0 and not is_echo and not is_minion and not combatant.is_boss \
		and last_damage_type != "lightning" and combatant.rng.randf() < def.death_echo


## Turns this (ready) enemy into an echo: ECHO_LIFE of its life, ECHO_DAMAGE % less damage, translucent,
## gone after `time` s. Used for death echoes and for a boss's echo summons.
func become_echo(time: float = ECHO_TIME) -> void:
	is_echo = true
	echo_t = time
	combatant.stats.set_more("echo", {"life": (ECHO_LIFE - 1.0) * 100.0})
	combatant.stats.set_source("echo", {"damage": -ECHO_DAMAGE})
	combatant.reset_full()
	visual.set_ghost(ECHO_COLOR, ECHO_ALPHA)
	_cooldown = 0.0  # it repeats its last blow at once
	if is_inside_tree():
		Vfx.ring(get_parent(), global_position + Vector3(0, 0.15, 0), 1.6, ECHO_COLOR, 0.5)
		Sfx.play("chaos", global_position, -8.0)


## The echo that rises from this enemy's body and turns on its killer.
func _rise_echo(killer: Combatant) -> Enemy:
	var parent := get_parent()
	if parent == null or not is_inside_tree():
		return null
	var e := Enemy.create(def, area_level)
	e.position = position
	parent.add_child(e)
	e.visual.face(visual.forward(), true)
	e.become_echo()
	var who: Node3D = killer.actor() if killer != null and is_instance_valid(killer) else null
	if who == null:
		who = target
	if who != null and is_instance_valid(who):
		e._aggro(who)
	return e


## An echo's end (time out or struck down): it shrinks into a wisp and is gone.
func _fade_echo() -> void:
	if is_inside_tree():
		Vfx.flash(get_parent(), global_position + Vector3(0, 1.0, 0), 1.0, Color(ECHO_COLOR, 0.5), 0.3)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(0.6, 1.3, 0.6), 0.25)
	tw.tween_property(visual, "scale", Vector3(0.05, 0.05, 0.05), 0.35)
	tw.tween_callback(queue_free)


## Sporebloat & co: the body bursts into a lingering hazard (a spore cloud; FP-10: a Brine Bloat's whirlpool;
## FP-11a: a Cinder Husk's pool of burning slag; FP-13a: a Collapsar's gravity well; FP-14a: an Ash Clot's vein,
## which beats soon after it opens).
func _death_hazard() -> void:
	var area: AreaBase = null
	var n: Node = get_parent()
	while n != null and area == null:
		area = n as AreaBase
		n = n.get_parent()
	if area == null:
		return
	var h := area.hazard(area.to_local(global_position), Vector2.ONE * def.death_hazard_radius * 2.0, true, "",
		0.0, def.death_hazard)
	h.lifetime = def.death_hazard_time
	if h.kind == "heart_vein":
		h._beat_t = minf(h._beat_t, Hazard.VEIN_WARN + 0.6)
	var col := Color(0.5, 0.85, 1.0, 0.6) if def.death_hazard in Hazard.WATER_KINDS else Color(0.45, 0.8, 0.25, 0.6)
	if def.death_hazard == "burn" or def.death_hazard == "heat_vent":  # FP-11a: a Cinder Husk's slag
		col = Color(1.0, 0.5, 0.15, 0.7)
	elif def.death_hazard == "gravity_well":  # FP-13a: a Collapsar falls in on itself
		col = Color(0.8, 0.3, 1.0, 0.7)
	elif def.death_hazard == "heart_vein":  # FP-14a: an Ash Clot bursts into a vein of ash-blood
		col = Color(1.0, 0.32, 0.1, 0.7)
	Vfx.flash(area, global_position + Vector3(0, 0.8, 0), def.death_hazard_radius, col, 0.4)


## Volatile & co: a telegraphed circle that detonates `death_explosion_delay` s after death.
func _death_explosion(m: EliteModifierData) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var at := global_position
	var t := Telegraph.spawn(scene, at, Vector3.FORWARD, "circle", m.death_explosion_delay,
		{"radius": m.death_explosion_radius, "target_group": "player_team", "damage_type": m.death_explosion_type})
	t.resolved.connect(func(ts: Array):
		Vfx.flash(scene, at + Vector3(0, 0.5, 0), m.death_explosion_radius, Color(m.color, 0.8), 0.3)
		Sfx.play("fire", at, -2.0)
		for tg in ts:
			_deal(tg, m.death_explosion_mult, m.death_explosion_type))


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
		var bd := DB.boss(def.enemy_id)
		rolls = bd.loot_rolls if bd != null else 6
		bonus = bd.loot_rarity_bonus if bd != null else 300.0
		if bd != null:
			for bid in bd.guaranteed_items:
				var gi := ItemInstance.create(bid, area_level)
				if gi != null:
					scene.drop_item(gi, global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
			for uid in LootGenerator.boss_uniques(def.enemy_id, rng):  # FP-10h: rare boss uniques
				var ui := LootGenerator.roll_legendary(uid, area_level, false, rng)
				scene.drop_item(ui, global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
			for i in bd.guaranteed_rare:
				var ri := LootGenerator.roll_rare_or_better(area_level, rng, bonus)
				if ri != null:
					scene.drop_item(ri, global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
	for i in rolls:
		if rng.randf() < def.loot_chance or i > 0:
			var item := LootGenerator.roll_drop(area_level, rng, bonus + GameState.stats.get_stat("item_rarity"))
			if item != null:
				scene.drop_item(item, global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))


## FP-09h: a quest collectible for an active `collect` objective (QuestManager.collect_drop).
func _drop_collectible() -> void:
	var scene: Node = get_parent()  # the area the enemy lives in (its actors node's parent)
	while scene != null and not scene.has_method("collectible_drop"):
		scene = scene.get_parent()
	if scene == null:
		return
	var cid := QuestManager.collect_drop(def.enemy_id, str(scene.get("area_id")), GameState.rng)
	if cid != "":
		scene.collectible_drop(cid, global_position + Vector3(GameState.rng.randf_range(-0.8, 0.8), 0.0,
			GameState.rng.randf_range(-0.8, 0.8)))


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


## AI cost probe (perf driver): total microseconds spent in enemy physics steps while enabled.
static var profiling := false
static var profile_usec := 0


func _physics_process(delta: float) -> void:
	if not profiling:
		_physics_step(delta)
		return
	var t0 := Time.get_ticks_usec()
	_physics_step(delta)
	profile_usec += Time.get_ticks_usec() - t0


func _physics_step(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = -0.5
	if life_bar != null:
		life_bar.step(delta)
	if state == "dead" or state == "sprout":
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		if state == "sprout":
			_sprout_step(delta)
		return
	if is_echo:
		echo_t -= delta
		if echo_t <= 0.0:  # FP-12a: the memory runs out
			combatant.apply_damage(combatant.life + 1.0, "physical", null)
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
	var spd := def.move_speed * (1.0 + combatant.stats.get_stat("move_speed") / 100.0) * combatant.slow_factor() * brain.speed_mult()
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
						desired = motor.nav_dir(summoner.global_position)
			if is_minion and summoner != null and summoner.global_position.distance_to(global_position) > 3.0:
				desired = motor.nav_dir(summoner.global_position)
		"chase":
			if not _valid_target():
				target = null
				state = "idle"
			else:
				var to := target.global_position - global_position
				to.y = 0.0
				desired = brain.chase(to, to.length(), def.attack_range + body_r(target))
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
	if state not in ["dead", "stagger"]:
		brain.think(delta)
	motor.separate()
	motor.move(desired, spd, delta)


func _wants_attack(dist: float, reach: float) -> bool:
	return dist <= reach


static func body_r(n: Node) -> float:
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


## Navigation direction toward `goal` (EnemyMotor; kept for subclasses).
func _nav_dir(goal: Vector3) -> Vector3:
	return motor.nav_dir(goal)


func _begin_attack() -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	_attack_dir = to.normalized() if to.length() > 0.01 else visual.forward()
	visual.face(_attack_dir, true)
	state = "windup"
	var wind := def.attack_windup * (0.85 if rarity == Rarity.RARE else 1.0) * elite_windup_mult()
	_state_t = wind
	_cooldown = def.attack_cooldown + randf_range(0.0, 0.4)
	var anim_name := "Cast" if def.archetype == "caster" else "Attack"
	visual.play_timed(anim_name, wind + 0.25)
	var group := "enemy" if is_minion else "player_team"
	match def.attack_shape:
		"cone":
			_telegraph = Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "cone", wind,
				{"radius": def.attack_radius + 0.3, "degrees": 100.0, "target_group": group, "damage_type": def.damage_type, "ally": is_minion})
		"circle":
			var p := target.global_position
			_telegraph = Telegraph.spawn(get_tree().current_scene, p, _attack_dir, "circle", wind,
				{"radius": def.attack_radius, "target_group": group, "damage_type": def.damage_type, "ally": is_minion})
		"line":
			_telegraph = Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "line", wind,
				{"length": def.attack_range + 1.0, "width": def.attack_radius, "target_group": group, "damage_type": def.damage_type, "ally": is_minion})
		"projectile":
			_telegraph = null
	if _telegraph != null:
		_telegraph.resolved.connect(_on_telegraph_resolved)
	if not is_minion:
		Sfx.play("telegraph", global_position, -10.0)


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


func _deal(t: Node3D, mult: float, type_override: String = "") -> void:
	if t == null or not is_instance_valid(t):
		return
	var tc = t.get("combatant")
	if tc == null or tc.dead:
		return
	var h := DamageService.roll_enemy_hit(combatant, def, mult, combatant.rng)
	h.origin = global_position
	if type_override != "":
		var sum := 0.0
		for k in h.damage:
			sum += float(h.damage[k])
		h.damage = {type_override: sum}
		h.can_be_evaded = false
	for m in elite_mods:
		if m.hit_status != "" and h.extra_status == "":
			h.extra_status = m.hit_status
			h.extra_status_chance = m.hit_status_chance
	var dealt: float = tc.take_hit(h)
	if t.has_method("on_hit_feedback"):
		t.on_hit_feedback(h, dealt)
