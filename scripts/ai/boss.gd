class_name Boss
extends Enemy
## Generic data-driven boss controller (Day 12). Behaviour comes from BossData (engage range,
## immunities, rewards) and BossPhaseData (thresholds, pattern lists, speed, summons, rifts, cracks).
## Pattern library: "cleave" (wide cone), "slam" (long line), "rifts" (circles around the target),
## "leap" (VS-01g: jumps onto the target's telegraphed spot), "volley" (FP-09g: a fan of projectiles). Phases
## may add a timed nova and a burning arena edge (BossPhaseData "Arena"), spreading blight pools and a blight
## edge (BossPhaseData "Bloodwood"), (FP-10) whirlpool pools (`pool_kind`) and the maelstrom edge, and
## (FP-11a) heat-vent pools and the sandstorm edge that drives the player in towards the boss, and (FP-12a)
## stilled-time pools, the still-margin edge and echo summons, and (FP-13a) gravity-well and crumbling pools
## and the Unmaking edge (the arena's rim crumbles into the void in turns), and (FP-14a) heart-vein and
## inversion pools and the Heartwall edge (a ring of veins that beat in turns and throw the player inward).
## documentation/gameplay/BOSSES_AND_ELITES.md

var boss_data: BossData
var phases: Array = []  # BossPhaseData sorted by index
var phase := 1
var engaged := false
var _pattern := 0
## Where the fight began (set on engage); the burning edge is measured from here.
var arena_center := Vector3.INF
var novas_cast := 0
var _nova_t := 0.0
var _edge_decals: Array = []
## FP-14g: counts the arena edges a fight has raised. A later phase with its own edge (Kaerunis: the Heartwall in
## phase 3, the Unbeing in phase 4) replaces the earlier one: the old edge is cleared and its loop stops.
var edge_generation := 0
var _pool_t := 0.0
var pools_spread := 0
## FP-10g: the hazards the timed pools left (tests; freed hazards stay in the list until they are gone).
var pools: Array = []
## FP-10g: the pull of a whirlpool pool in m/s (REGION_SUNKEN_CROWN §4.6).
const WHIRLPOOL_PULL := 2.6
## FP-11a: the beat of a heat-vent pool (s between eruptions) and the inward push of the sandstorm edge (m/s).
const VENT_PERIOD := 3.0
const STORM_PUSH := 2.4
## FP-13a: the pull of a gravity-well pool (m/s); the Unmaking edge's beat (each piece is solid this many
## seconds, then falls open for UNMAKING_OPEN s; neighbours take turns in EDGE_TURNS groups).
const WELL_PULL := 2.2
const UNMAKING_PERIOD := 6.0
const UNMAKING_OPEN := 2.5
const EDGE_TURNS := 3
## FP-14a: the beat of a heart-vein pool and of the Heartwall's veins (s), and of an inversion pool's folds (s).
const VEIN_PERIOD := 3.0
const HEARTWALL_PERIOD := 4.5
const FOLD_PERIOD := 4.0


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
			arena_center = global_position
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
	_tick_nova(delta)
	_tick_pools(delta)
	super._physics_process(delta)


func accent() -> Color:
	return boss_data.accent_color if boss_data != null else Color(0.6, 0.2, 1.0)


func _tick_nova(delta: float) -> void:
	var ph := current_phase()
	if ph == null or ph.nova_interval <= 0.0 or state == "dead":
		return
	_nova_t -= delta
	if _nova_t > 0.0 or state != "chase":
		return
	_nova_t = ph.nova_interval
	cast_nova(ph.nova_radius)


func _tick_pools(delta: float) -> void:
	var ph := current_phase()
	if ph == null or ph.pool_interval <= 0.0 or state == "dead" or not _valid_target():
		return
	_pool_t -= delta
	if _pool_t > 0.0:
		return
	_pool_t = ph.pool_interval
	spread_pool(target.global_position, ph)


## A telegraphed pool at `at` that lingers for the phase's `pool_time`: blight mire (FP-09g) or, with
## `pool_kind` "whirlpool" (FP-10g, the Drowned Emperor), a whirlpool pulling at WHIRLPOOL_PULL m/s.
func spread_pool(at: Vector3, ph: BossPhaseData) -> void:
	pools_spread += 1
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	var col := Color(0.45, 0.85, 0.25, 0.5)
	if ph.pool_kind == "whirlpool":
		col = Color(0.3, 0.85, 0.95, 0.5)
	elif ph.pool_kind == "heat_vent":
		col = Color(1.0, 0.5, 0.12, 0.5)
	elif ph.pool_kind == "time_slow":
		col = Color(0.6, 0.55, 1.0, 0.5)
	elif ph.pool_kind == "gravity_well" or ph.pool_kind == "crumble":
		col = Color(0.85, 0.3, 1.0, 0.5)
	elif ph.pool_kind == "heart_vein":
		col = Color(1.0, 0.3, 0.1, 0.5)
	elif ph.pool_kind == "inversion":
		col = Color(1.0, 0.92, 0.7, 0.5)
	var t := Telegraph.spawn(scene, at, Vector3.FORWARD, "circle", 1.0, {"radius": ph.pool_radius, "color": col})
	t.resolved.connect(func(ts: Array):
		_hit_all(ts, 0.6, "rift", at)
		if state != "dead" and is_inside_tree():
			spawn_pool(scene, at, ph))


## The hazard a resolved pool leaves at `at` (global) in `scene` (an AreaBase); null if the scene builds none.
func spawn_pool(scene: Node, at: Vector3, ph: BossPhaseData) -> Hazard:
	if scene == null or not scene.has_method("hazard"):
		return null
	var d := Vector2(ph.pool_radius * 2.0, ph.pool_radius * 2.0)
	var h: Hazard
	if ph.pool_kind == "whirlpool":
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "whirlpool", WHIRLPOOL_PULL)
	elif ph.pool_kind == "heat_vent":
		# FP-11a: the vent opens hot – it erupts VENT_PERIOD s after it opens, then keeps that beat
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "heat_vent")
		h.period = VENT_PERIOD
		h._vent_t = VENT_PERIOD
	elif ph.pool_kind == "time_slow":  # FP-12a: a pool of stilled time
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "time_slow")
	elif ph.pool_kind == "gravity_well":  # FP-13a: a knot of torn space that pulls and bends bolts
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "gravity_well", WELL_PULL)
	elif ph.pool_kind == "crumble":
		# FP-13a: the ground under the player cracks: it falls open after the crumble telegraph, then keeps a beat
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "crumble")
		h.period = UNMAKING_PERIOD
		h.open_time = UNMAKING_OPEN
		h._crumble_t = Hazard.CRUMBLE_WARN
		if arena_center != Vector3.INF:
			h.return_point = arena_center
	elif ph.pool_kind == "heart_vein":
		# FP-14a: a vein of ash-blood opens under the player: it beats right after its swell, then keeps a beat
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "heart_vein")
		h.period = VEIN_PERIOD
		h._beat_t = Hazard.VEIN_WARN
	elif ph.pool_kind == "inversion":
		# FP-14a: reality turns inside out under the player: it folds right after its telegraph, then keeps a beat
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "inversion")
		h.period = FOLD_PERIOD
		h._fold_t = Hazard.FOLD_WARN
	else:
		h = scene.hazard(scene.to_local(at), d, true, "", 0.0, "blight")
	h.lifetime = ph.pool_time
	pools = pools.filter(func(x): return is_instance_valid(x))
	pools.append(h)
	return h


## A telegraphed burst round the boss (phase nova).
func cast_nova(radius: float) -> void:
	novas_cast += 1
	if not is_inside_tree():
		return
	var wind := 1.1
	state = "windup"
	_state_t = wind + 0.1
	visual.play_timed("Cast", wind + 0.3)
	var t := Telegraph.spawn(get_tree().current_scene, global_position, Vector3.FORWARD, "circle", wind,
		{"radius": radius, "damage_type": def.damage_type})
	t.resolved.connect(func(ts: Array): _hit_all(ts, 1.3, "nova", global_position))
	Sfx.play("telegraph", global_position, -2.0)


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
		Vfx.ring(self, global_position, 6.0, accent(), 0.8, 0.6)
		var rig = get_tree().get_first_node_in_group("camera_rig")
		if rig != null:
			rig.add_shake(0.6)
		if ph.summon_count > 0 and ph.summon_enemy_id != "":
			_summon(ph)
	if ph.nova_interval > 0.0:
		_nova_t = minf(_nova_t, 3.0) if _nova_t > 0.0 else 3.0
	if ph.edge_radius > 0.0:
		_burning_edge(ph)


## Spawns the phase's summons round the boss in `scene` (default the current scene); returns them.
func _summon(ph: BossPhaseData, scene: Node = null) -> Array:
	var out: Array = []
	if scene == null:
		scene = get_tree().current_scene
	if scene == null or not scene.has_method("spawn_enemy"):
		return out
	for i in ph.summon_count:
		var ang := TAU * i / float(ph.summon_count)
		var pos := global_position + Vector3(cos(ang), 0, sin(ang)) * ph.summon_radius
		Vfx.ring(self, pos, 1.2, accent(), 0.6)
		var e: Enemy = scene.spawn_enemy(ph.summon_enemy_id, pos, area_level, 0)
		if e != null and ph.summon_echo_time > 0.0:  # FP-12a: the boss calls up echoes, not bodies
			e.become_echo(ph.summon_echo_time)
		if e != null:
			out.append(e)
	return out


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
				{"radius": def.attack_radius + 0.5, "degrees": 140.0, "damage_type": def.damage_type})
			t.resolved.connect(func(ts: Array): _hit_all(ts, 1.0, "cleave"))
			if ph != null and ph.followup_slam:
				_followup_slam(wind + 0.25)
		"slam":
			wind *= 1.25
			_state_t = wind
			visual.play_timed("Attack2", wind + 0.4)
			var t2 := Telegraph.spawn(scene, global_position, _attack_dir, "line", wind,
				{"length": 10.0, "width": 2.4, "damage_type": def.damage_type})
			t2.resolved.connect(func(ts: Array): _hit_all(ts, 1.5, "slam"))
		"rifts":
			_state_t = wind
			visual.play_timed("Cast", wind + 0.3)
			var n := ph.rift_count if ph != null else 3
			for i in n:
				var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
				var tr := Telegraph.spawn(scene, target.global_position + off, Vector3.FORWARD, "circle",
					wind + 0.35 + 0.12 * i, {"radius": 2.0, "damage_type": def.damage_type})
				tr.resolved.connect(func(ts: Array): _hit_all(ts, 0.9, "rift", tr.global_position))
		"leap":
			_leap(wind * 1.1)
		"volley":
			_state_t = wind
			visual.play_timed("Cast", wind + 0.3)
			var vt := Telegraph.spawn(scene, global_position, _attack_dir, "cone", wind,
				{"radius": 6.0, "degrees": (ph.volley_spread if ph != null else 50.0) + 10.0,
				"color": Color(0.45, 0.85, 0.25, 0.4)})
			vt.resolved.connect(func(_ts: Array): _volley(ph))
	Sfx.play("telegraph", global_position, -4.0)


## Fires the phase's fan of projectiles (FP-09g "volley"); hits roll the boss's own damage and status.
func _volley(ph: BossPhaseData) -> void:
	if state == "dead" or not is_inside_tree():
		return
	var n := ph.volley_count if ph != null else 5
	var spread := deg_to_rad(ph.volley_spread if ph != null else 50.0)
	for i in n:
		var a := -spread * 0.5 + spread * (float(i) / float(maxi(1, n - 1)))
		var dir := _attack_dir.rotated(Vector3.UP, a)
		Projectile.spawn(get_tree().current_scene, global_position + Vector3(0, 1.6, 0) + dir * 0.8, dir,
			def.projectile_speed, 18.0, "player_team", def.projectile_color, func(t: Node3D): _deal(t, 0.55),
			{"size": 0.6})
	Sfx.play("arrow", global_position, -2.0)


func _followup_slam(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if state == "dead" or not is_instance_valid(self) or not _valid_target():
		return
	var t := Telegraph.spawn(get_tree().current_scene, global_position, _attack_dir, "line", 0.55,
		{"length": 10.0, "width": 2.4, "damage_type": def.damage_type})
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
			InputDevice.rumble(0.25, 0.55, 0.3)  # VS-04: the ground shakes in the hands too
			var ph := current_phase()
			if ph != null and ph.cracks_on_slam:
				_spawn_crack(global_position.lerp(end, 0.6))
		"rift":
			Vfx.flash(self, at + Vector3(0, 0.5, 0), 1.6, Color(accent(), 0.7), 0.3)
			Vfx.sparks(self, at + Vector3(0, 0.3, 0), accent().lightened(0.15), 16, 5.0, 0.5)
			Sfx.play("chaos" if def.damage_type == "chaos" else "fire", at, -4.0)
		"nova", "leap":
			var radius := current_phase().nova_radius if kind == "nova" and current_phase() != null else 3.0
			Vfx.ring(self, at, radius, accent(), 0.45, 0.5)
			Vfx.sparks(self, at + Vector3(0, 0.4, 0), accent().lightened(0.2), 28, 7.0, 0.6)
			Sfx.play("slam", at)
			if rig != null:
				rig.add_shake(0.6)
			InputDevice.rumble(0.3, 0.65, 0.35)


## Burning ground left by slams (cracks_on_slam): damages the player team standing in it.
func _spawn_crack(p: Vector3) -> void:
	var decal := Vfx.ground_decal(self, p, 1.8, Color(accent(), 0.35), 6.0)
	for i in 12:
		await get_tree().create_timer(0.5).timeout
		if not is_instance_valid(self) or state == "dead":
			break
		for t in get_tree().get_nodes_in_group("player_team"):
			if (t as Node3D).global_position.distance_to(p) < 1.8:
				_deal(t, 0.12)
	if is_instance_valid(decal):
		decal.queue_free()


## Gap closer: the boss leaps onto the target's telegraphed spot and lands with a burst.
func _leap(wind: float) -> void:
	var dest := target.global_position
	dest.y = global_position.y
	_state_t = wind + 0.15
	visual.play_timed("Attack2", wind + 0.4)
	var t := Telegraph.spawn(get_tree().current_scene, dest, Vector3.FORWARD, "circle", wind,
		{"radius": 3.0, "damage_type": def.damage_type})
	t.resolved.connect(func(ts: Array): _hit_all(ts, 1.4, "leap", dest))
	var tw := create_tween()
	tw.tween_interval(wind * 0.35)
	tw.tween_property(self, "global_position", dest, wind * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var up := create_tween()
	up.tween_interval(wind * 0.35)
	up.tween_property(visual, "position:y", 2.2, wind * 0.32).set_ease(Tween.EASE_OUT)
	up.tween_property(visual, "position:y", 0.0, wind * 0.33).set_ease(Tween.EASE_IN)


## True when `p` stands in the burning edge of the current phase.
func in_burning_edge(p: Vector3) -> bool:
	var ph := current_phase()
	if ph == null or ph.edge_radius <= 0.0 or arena_center == Vector3.INF:
		return false
	return Vector2(p.x - arena_center.x, p.z - arena_center.z).length() > ph.edge_radius


## The arena edge burns until the boss dies (or a later phase raises its own edge): fire decals on the ring,
## damage outside it.
func _burning_edge(ph: BossPhaseData) -> void:
	if arena_center == Vector3.INF:
		arena_center = global_position
	edge_generation += 1
	var gen := edge_generation
	_clear_edge()
	if is_inside_tree():
		build_edge(get_tree().current_scene, ph)
	while is_instance_valid(self) and state != "dead" and is_inside_tree() and gen == edge_generation:
		await get_tree().create_timer(0.5).timeout
		if not is_instance_valid(self) or state == "dead" or gen != edge_generation:
			break
		for t in get_tree().get_nodes_in_group("player_team"):
			if in_burning_edge((t as Node3D).global_position):
				_deal(t, ph.edge_damage)
	if is_instance_valid(self) and gen == edge_generation:
		_clear_edge()


## Marks the arena edge of `ph` in `scene`: ember decals, or (when the scene builds hazards) a ring of
## blight mire (FP-09g), of current (FP-10, the maelstrom: each piece flows along the ring) or of
## sandstorm (FP-11a: each piece drives inwards, towards the centre).
func build_edge(scene: Node, ph: BossPhaseData) -> void:
	if arena_center == Vector3.INF:
		arena_center = global_position
	var n := 18
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := arena_center + Vector3(cos(a), 0, sin(a)) * (ph.edge_radius + 1.6)
		if ph.edge_kind == "blight" and scene.has_method("hazard"):
			# FP-09g: the arena's edge turns to blight mire (the ring damages through the edge check below)
			var h: Hazard = scene.hazard(scene.to_local(p), Vector2(4.4, 4.4), true, "", 0.0, "blight")
			h.dps = 0.0
			_edge_decals.append(h)
		elif ph.edge_kind == "current" and scene.has_method("hazard"):
			# FP-10: the Drowned Emperor's maelstrom – a ring of current that sweeps the player round the
			# arena; Y rotation π − a turns the piece's forward (−Z) onto the tangent (−sin a, 0, cos a)
			var w: Hazard = scene.hazard(scene.to_local(p), Vector2(4.6, 4.6), true, "", PI - a, "current", 3.2)
			_edge_decals.append(w)
		elif ph.edge_kind == "sandstorm" and scene.has_method("hazard"):
			# FP-11a: the Sun-Devourer's dust wall – a ring of sandstorm that drives the player back in towards
			# the boss; Y rotation π/2 − a turns the piece's forward (−Z) onto the inward radial (−cos a, 0, −sin a)
			var st: Hazard = scene.hazard(scene.to_local(p), Vector2(4.8, 4.8), true, "", PI / 2.0 - a, "sandstorm",
				STORM_PUSH)
			_edge_decals.append(st)
		elif ph.edge_kind == "crumble" and scene.has_method("hazard"):
			# FP-13a: the Void Architect's Unmaking – the rim of the arena crumbles into the void in turns; who
			# falls comes back up on the inner side (towards the centre)
			var cr: Hazard = scene.hazard(scene.to_local(p), Vector2(4.6, 4.6), true, "", 0.0, "crumble")
			cr.period = UNMAKING_PERIOD
			cr.open_time = UNMAKING_OPEN
			cr.phase = UNMAKING_PERIOD * float(i % EDGE_TURNS) / float(EDGE_TURNS)
			cr._crumble_t = UNMAKING_PERIOD - fposmod(cr.phase, UNMAKING_PERIOD)
			cr.return_point = arena_center
			_edge_decals.append(cr)
		elif ph.edge_kind == "heart_vein" and scene.has_method("hazard"):
			# FP-14a: the Heartwall – the arena's rim is a ring of veins that beat in turns; a beat throws the player
			# standing on it back in towards the centre
			var hv: Hazard = scene.hazard(scene.to_local(p), Vector2(4.6, 4.6), true, "", 0.0, "heart_vein")
			hv.period = HEARTWALL_PERIOD
			hv.phase = HEARTWALL_PERIOD * float(i % EDGE_TURNS) / float(EDGE_TURNS)
			hv._beat_t = HEARTWALL_PERIOD - fposmod(hv.phase, HEARTWALL_PERIOD)
			hv.return_point = arena_center
			_edge_decals.append(hv)
		elif ph.edge_kind == "time_slow" and scene.has_method("hazard"):
			# FP-12a: the Archivist's still margin – a ring of stilled time where the player crawls
			var ts: Hazard = scene.hazard(scene.to_local(p), Vector2(4.6, 4.6), true, "", 0.0, "time_slow")
			_edge_decals.append(ts)
		else:
			_edge_decals.append(Vfx.ground_decal(self, p, 2.0, Color(accent(), 0.4), 900.0))


func _clear_edge() -> void:
	for d in _edge_decals:
		if is_instance_valid(d):
			d.queue_free()
	_edge_decals.clear()


func _on_died(killer: Combatant) -> void:
	super._on_died(killer)
	_clear_edge()
	EventBus.boss_defeated.emit(def.enemy_id)
	CombatEvents.emit_event("boss_defeated", {"boss": self, "boss_id": def.enemy_id})
	if boss_data != null and boss_data.defeat_message != "":
		EventBus.message.emit(boss_data.defeat_message, Color(1, 0.85, 0.4))
