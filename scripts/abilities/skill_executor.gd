class_name SkillExecutor
extends RefCounted
## Performs a skill's effect. All damage goes through DamageService; this class only
## decides WHO is hit and WHEN, and draws the feedback.

## FP-08 variant counters (tests and diagnostics).
static var ground_bursts := 0
static var dash_bursts := 0

static func hostile_group(caster: Node) -> String:
	return HitQuery.hostile_group(caster)


static func area_mult(skill: SkillDefinition, mods: Dictionary, c: Combatant) -> float:
	var inc := float(mods.get("area_inc", 0.0)) + c.stats.get_stat("area")
	if skill != null and skill.damage_type == "fire" and skill.has_tag("spell"):
		inc += c.stats.get_stat("fire_spell_area")  # FP-07 Volcanic Heart
	return sqrt(max(0.1, 1.0 + inc / 100.0))


static func range_mult(mods: Dictionary) -> float:
	return 1.0 + float(mods.get("range_inc", 0.0)) / 100.0


static func body_r(a: Node) -> float:
	var r = a.get("body_radius")
	return r if r != null else 0.4


static func hit(caster: Node3D, target: Node3D, skill: SkillDefinition, mods: Dictionary, mult: float = 1.0) -> float:
	# projectiles and delayed effects can outlive their caster (death, scene change)
	if caster == null or not is_instance_valid(caster) or target == null or not is_instance_valid(target):
		return 0.0
	var c: Combatant = caster.get("combatant")
	var tc: Combatant = target.get("combatant")
	if c == null or tc == null or tc.dead:
		return 0.0
	var h := DamageService.roll_skill_hit(c, skill, mods, c.rng)
	if mult != 1.0:
		h = h.scaled(mult)
	h.origin = caster.global_position
	var dealt := tc.take_hit(h)
	if target.has_method("on_hit_feedback"):
		target.on_hit_feedback(h, dealt)
	return dealt


## `active_time` is the length of the action's ACTIVE window (seconds) for skills that use a
## Hitbox (melee arcs); 0 resolves them on the impact frame only.
static func execute(skill: SkillDefinition, mods: Dictionary, caster: Node3D, point: Vector3,
		active_time: float = 0.0) -> void:
	var c: Combatant = caster.get("combatant")
	var origin := caster.global_position
	var fwd := point - origin
	fwd.y = 0.0
	if fwd.length() < 0.05:
		fwd = caster.call("facing") if caster.has_method("facing") else Vector3.FORWARD
	fwd = fwd.normalized()
	var col := skill.vfx_color
	# morph modifier: deliver the skill through another behaviour
	var behavior: String = str(mods.get("behavior", ""))
	var morphed := behavior != "" and behavior != skill.behavior
	if not morphed:
		behavior = skill.behavior
	_schedule_echoes(skill, mods, caster, point, active_time)
	match behavior:
		"melee_arc":
			_melee_arc(skill, mods, caster, c, fwd, active_time)
		"projectile":
			var count := maxi(1, skill.projectile_count) + int(mods.get("projectile_add", 0))
			var speed := float(mods.get("morph_speed", 0.0)) if morphed else skill.projectile_speed
			var reach := float(mods.get("morph_range", 0.0)) if morphed else skill.skill_range
			var spread := skill.arc_degrees if count > 1 and skill.arc_degrees < 180.0 else 0.0
			if count > 1 and spread <= 0.0:
				spread = 8.0 * count
			for i in count:
				var ang := 0.0 if count == 1 else -spread / 2.0 + spread * i / (count - 1)
				var d := fwd.rotated(Vector3.UP, deg_to_rad(ang))
				var start := origin + Vector3(0, 1.2, 0) + d * 0.6
				Projectile.spawn(caster.get_tree().current_scene, start, d, speed * (1.0 +
					c.stats.get_stat("projectile_speed") / 100.0), reach * range_mult(mods),
					hostile_group(caster), col, _hit_cb(caster, skill, mods),
					{"pierce": skill.pierce + int(mods.get("pierce_add", 0)), "fork": bool(mods.get("fork", false)),
					"chain": int(mods.get("chain_add", 0)) if skill.has_tag("projectile") else 0,
					"size": 1.4 if skill.has_tag("spell") else 0.8, "homing": skill.projectile_homing})
			Sfx.play("arrow" if skill.is_attack() else Sfx.element_sound(skill.damage_type), origin)
			SkillVfx.play(skill.vfx_style, caster, origin, point, 0.0)
		"nova":
			var r := (float(mods.get("morph_radius", 0.0)) if morphed else skill.area_radius) * area_mult(skill, mods, c)
			for t in HitQuery.actors_in_radius(caster, origin, r):
				hit(caster, t, skill, mods)
			Vfx.ring(caster, origin, r, col, 0.4, 0.35)
			Vfx.flash(caster, origin + Vector3(0, 0.5, 0), r * 0.5, Color(col, 0.5), 0.3)
			Sfx.play(Sfx.element_sound(skill.damage_type), origin)
			SkillVfx.play(skill.vfx_style, caster, origin, point, r, {"elements": mods.get("split_types", [])})
			if skill.vfx_style == "arcane_overload":
				Sfx.play("arcane", origin, -2.0, 0.05, 2)
			_shake(caster, 0.3)
		"ground_target":
			_ground_target(skill, mods, caster, c, point)
		"chain":
			_chain(skill, mods, caster, c, point, fwd)
		"dash":
			_dash(skill, mods, caster, c, fwd)
		"leap_slam":
			_slam(skill, mods, caster, c, fwd)
		"summon":
			var pos := origin + fwd * 1.8
			var cap := skill.summon_cap
			if cap > 0 and c != null:
				cap += int(c.stats.get_stat("minion_add")) + int(mods.get("summon_cap_add", 0))
			var life_t := skill.duration * (1.0 + float(mods.get("duration_inc", 0.0)) / 100.0)
			var m := Minions.raise(caster, skill.summon_enemy_id, pos, life_t, cap)
			if m != null and float(mods.get("minion_more", 0.0)) != 0.0 and m.combatant != null:
				m.combatant.stats.set_more("support", {"damage": float(mods.get("minion_more", 0.0))})
			if m != null:
				Vfx.ring(caster, pos, 1.5, col, 0.5)
				Vfx.sparks(caster, pos + Vector3(0, 0.5, 0), col, 24, 4.0, 0.6)
				SkillVfx.play(skill.vfx_style, caster, origin, pos, 1.5)
			Sfx.play("cast", origin)
		"trap":
			_throw_trap(skill, mods, caster, c, point)
		"buff":
			if caster.has_method("apply_buff"):
				var scale := 1.0 + float(mods.get("buff_scale", 0.0))
				var st := {}
				for k in skill.buff_stats:
					st[k] = float(skill.buff_stats[k]) * scale
				caster.apply_buff(skill.skill_id, st, skill.duration * (1.0 + float(mods.get("duration_inc", 0.0)) / 100.0))
			Vfx.ring(caster, origin, 2.5, col, 0.5)
			Vfx.sparks(caster, origin + Vector3(0, 1.0, 0), col, 30, 3.0, 0.8)
			Sfx.play("cast", origin)
	# Shadow Resonance: shadow copies repeat the strike around its target area (never for echoes)
	if int(mods.get("shadow_copies", 0)) > 0 and not mods.has("_echo"):
		var copy_at := origin if behavior == "nova" else origin + fwd * minf(skill.skill_range, 2.0)
		ShadowCopy.strike(caster, skill, mods, copy_at)


## Projectile hit callback holding only a weak reference to the caster (projectiles may outlive it).
## FP-04: a skill with impact_radius bursts at each struck target.
static func _hit_cb(caster: Node3D, skill: SkillDefinition, mods: Dictionary) -> Callable:
	var wc: WeakRef = weakref(caster)
	return func(t: Node3D):
		var cc = wc.get_ref()
		if cc != null:
			hit(cc, t, skill, mods)
			if skill.impact_radius > 0.0:
				_impact(cc, t, skill, mods)


## FP-04: the burst of an impact projectile (Explosive Arrow) around the enemy it struck: every other
## enemy within impact_radius (× area) takes the skill's hit.
static func _impact(caster: Node3D, struck: Node3D, skill: SkillDefinition, mods: Dictionary) -> void:
	if not is_instance_valid(struck) or not struck.is_inside_tree():
		return
	var c: Combatant = caster.get("combatant")
	if c == null:
		return
	var at := struck.global_position
	var r := skill.impact_radius * area_mult(skill, mods, c)
	for t in HitQuery.actors_in_radius(caster, at, r):
		if t != struck:
			hit(caster, t, skill, mods)
	Vfx.ring(caster, at, r, skill.vfx_color, 0.3, 0.3)
	Vfx.flash(caster, at + Vector3(0, 0.6, 0), r * 0.6, Color(skill.vfx_color, 0.7), 0.25)
	SkillVfx.play(skill.vfx_style + "_impact", caster, at, at, r, {"elements": mods.get("split_types", [])})
	Sfx.play(Sfx.element_sound(skill.damage_type), at)
	_shake(caster, 0.15)


## FP-04: behaviour "trap" – lob a trap to the point (clamped to range); Trap springs it later.
static func _throw_trap(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, point: Vector3) -> void:
	var origin := caster.global_position
	var to := point - origin
	to.y = 0.0
	var reach := skill.skill_range * range_mult(mods)
	if to.length() > reach:
		to = to.normalized() * reach
	var at := origin + to
	at.y = origin.y
	var cap := skill.summon_cap
	var extra := int(mods.get("trap_count_add", 0))  # FP-08 Cluster Trap: a ring of extra traps round the point
	if cap > 0 and c != null:
		cap += int(c.stats.get_stat("trap_add")) + extra
	Trap.place(caster, skill, mods, at, cap)
	for i in extra:
		var off := Vector3(1.6, 0, 0).rotated(Vector3.UP, TAU * i / maxf(1.0, extra) + 0.6)
		Trap.place(caster, skill, mods, at + off, cap)
	_lob(caster, origin + Vector3(0, 1.4, 0), at, 0.3, skill.vfx_color)
	SkillVfx.play(skill.vfx_style, caster, origin, at, 0.6)
	Sfx.play("cast", origin)


## FP-04: a sprung trap bursts as its skill's ground effect at `at` (area_radius, duration ticks, status).
static func spring_trap(skill: SkillDefinition, mods: Dictionary, caster: Node3D, at: Vector3) -> void:
	var m := mods.duplicate()
	m["ground_point"] = at
	_ground_target(skill, m, caster, caster.get("combatant"), at)
	SkillVfx.play(skill.vfx_style + "_burst", caster, at, at, skill.area_radius)


## Echo modifier: repeats the whole skill `echo_count` times, `echo_delay` apart, at `echo_mult`
## damage. Echoes never echo again and stop if the caster died or left the tree.
static func _schedule_echoes(skill: SkillDefinition, mods: Dictionary, caster: Node3D, point: Vector3,
		active_time: float) -> void:
	var n := int(mods.get("echo_count", 0))
	if n <= 0 or mods.has("_echo") or not caster.is_inside_tree():
		return
	var echo_mods := mods.duplicate()
	echo_mods["_echo"] = true
	echo_mods["hit_mult"] = float(mods.get("hit_mult", 1.0)) * float(mods.get("echo_mult", 1.0))
	var delay := float(mods.get("echo_delay", 0.3))
	for i in n:
		caster.get_tree().create_timer(delay * (i + 1), false).timeout.connect(func():
			var cc = caster.get("combatant") if is_instance_valid(caster) else null
			if cc == null or cc.dead or not caster.is_inside_tree():
				return
			Vfx.ring(caster, caster.global_position, 1.4, Color(skill.vfx_color, 0.6), 0.25)
			execute(skill, echo_mods, caster, point, active_time))


static func _shake(caster: Node, amount: float) -> void:
	var rig = caster.get_tree().get_first_node_in_group("camera_rig")
	if rig != null:
		rig.add_shake(amount)


static func _melee_arc(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, fwd: Vector3,
		active_time: float) -> void:
	var reach := skill.skill_range * range_mult(mods)
	if skill.is_attack():
		reach += float(c.weapon.get("range", 2.4)) - 2.4
	if skill.has_tag("area"):
		reach *= area_mult(skill, mods, c)
	var arc_deg: float = min(360.0, skill.arc_degrees * (1.0 + float(mods.get("area_inc", 0.0)) / 200.0))
	var origin := caster.global_position
	# impact frame + rest of the active window; each target is hit at most once
	var first := Hitbox.spawn_arc(caster, fwd, reach, arc_deg, active_time,
		func(t: Node3D): hit(caster, t, skill, mods))
	var any := not first.is_empty()
	Vfx.arc(caster, origin, fwd, reach, arc_deg, Color(skill.vfx_color, 0.3))
	SkillVfx.play(skill.vfx_style, caster, origin, origin + fwd * reach, reach,
		{"copies": int(mods.get("shadow_copies", 0))})
	Sfx.play("hit" if any else "swing", origin)
	if any:
		_shake(caster, 0.12)


static func _ground_target(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, point: Vector3) -> void:
	var origin := caster.global_position
	var to := point - origin
	to.y = 0.0
	var rng_max := skill.skill_range * range_mult(mods)
	if to.length() > rng_max:
		to = to.normalized() * rng_max
	var p := origin + to
	p.y = origin.y
	if mods.has("ground_point"):  # FP-03: a mechanic re-aimed the blast (Bone Explosion on remains)
		p = mods["ground_point"]
		p.y = origin.y
	var r := skill.area_radius * area_mult(skill, mods, c)
	# FP-08 variants: duration_inc (% longer ground), ground_linger (s: an instant blast lingers as a field),
	# ground_travel (m/s: the field walks toward the aim), ground_explode (× hit: a final burst at the end)
	var dur := skill.duration * (1.0 + float(mods.get("duration_inc", 0.0)) / 100.0)
	dur = maxf(dur, float(mods.get("ground_linger", 0.0)))
	var persistent := dur >= 1.5
	var delay := 0.25 if persistent else skill.duration
	var travel := float(mods.get("ground_travel", 0.0))
	var col := skill.vfx_color
	var tree := caster.get_tree()
	# line shape (rifts): a segment from just in front of the caster toward the point
	var line := skill.ground_shape == "line"
	var la := Vector3.ZERO
	var lb := Vector3.ZERO
	if line:
		var dir: Vector3 = to.normalized() if to.length() > 0.05 else (caster.call("facing") if \
			caster.has_method("facing") else Vector3.FORWARD)
		la = origin + dir * 1.0
		lb = la + dir * skill.line_length * range_mult(mods) * sqrt(area_mult(skill, mods, c))
		p = (la + lb) * 0.5
	var step := Vector3.ZERO
	if travel > 0.0:
		var tdir: Vector3 = to.normalized() if to.length() > 0.05 else (caster.call("facing") if \
			caster.has_method("facing") else Vector3.FORWARD)
		step = tdir * travel * 0.5
	var decal: MeshInstance3D = null
	if not line:
		decal = Vfx.ground_decal(caster, p, r, Color(col, 0.25), delay + 0.2)
	match skill.delivery:
		"sky_fall", "sky_fall_many":
			_sky_fall(caster, p, delay, col, skill.delivery == "sky_fall_many")
		"lob":
			_lob(caster, origin + Vector3(0, 1.4, 0), p, delay, col)
	match skill.vfx_style:
		"flame_rift":
			if travel <= 0.0:
				SkillVfx.play(skill.vfx_style, caster, la, lb, r, {"duration": dur + delay})
		"plague_wave":
			SkillVfx.play(skill.vfx_style, caster, la, lb, r)
		"sacrificial_pact":
			SkillVfx.play(skill.vfx_style, caster, origin, p, r)
		"frost_prison", "tempest_sigil":
			SkillVfx.play(skill.vfx_style, caster, origin, p, r, {"delay": delay, "duration": dur})
	await tree.create_timer(delay).timeout
	if not is_instance_valid(caster):
		return
	var ticks := int(dur / 0.5) if persistent else 1
	var mult := 0.35 if persistent else 1.0
	if persistent and not line and travel <= 0.0:
		Vfx.ground_decal(caster, p, r, Color(col, 0.3), dur)
	for i in ticks:
		if travel > 0.0 and i > 0:
			p += step
			la += step
			lb += step
			if line:
				SkillVfx.play("flame_rift_tick" if skill.vfx_style == "flame_rift" else "plague_wave", caster, la, lb, r)
			else:
				Vfx.ground_decal(caster, p, r, Color(col, 0.3), 0.55)
		var targets: Array = line_targets(caster, la, lb, r) if line else HitQuery.actors_in_radius(caster, p, r)
		for t in targets:
			hit(caster, t, skill, mods, mult)
		if i == 0:
			if not line:
				Vfx.ring(caster, p, r, col, 0.35, 0.4)
				Vfx.flash(caster, p + Vector3(0, 0.4, 0), r * 0.6, Color(col, 0.6), 0.3)
				Vfx.sparks(caster, p + Vector3(0, 0.3, 0), col, 26, 6.0, 0.6)
			if skill.vfx_style in ["deadly_mark", "bone_explosion"]:
				SkillVfx.play(skill.vfx_style, caster, origin, p, r, {"remains": bool(mods.get("remains", false))})
			Sfx.play("slam" if not persistent else Sfx.element_sound(skill.damage_type), p)
			_shake(caster, 0.35 if not persistent else 0.1)
		elif line and i % 2 == 0 and travel <= 0.0:
			SkillVfx.play("flame_rift_tick", caster, la, lb, r)
		elif skill.vfx_style == "tempest_sigil" and i % 2 == 0:
			SkillVfx.play("tempest_sigil_tick", caster, p, p, r)
		if ticks > 1:
			await tree.create_timer(0.5).timeout
			if not is_instance_valid(caster):
				return
	var boom := float(mods.get("ground_explode", 0.0))
	if boom > 0.0:
		_ground_burst(caster, skill, mods, p, la, lb, line, r * 1.35, boom)
	if bool(mods.get("lingering_ground", false)):
		Vfx.ground_decal(caster, p, r, Color(1.0, 0.35, 0.05, 0.35), 3.0)
		for i in 6:
			var lt: Array = line_targets(caster, la, lb, r) if line else HitQuery.actors_in_radius(caster, p, r)
			for t in lt:
				hit(caster, t, skill, mods, 0.2)
			await tree.create_timer(0.5).timeout
			if not is_instance_valid(caster):
				return
	if decal != null and is_instance_valid(decal):
		decal.queue_free()


## FP-08 ground_explode: the field ends in one burst (a whole rift erupts along its line).
static func _ground_burst(caster: Node3D, skill: SkillDefinition, mods: Dictionary, p: Vector3, la: Vector3,
		lb: Vector3, line: bool, r: float, mult: float) -> void:
	var targets: Array = line_targets(caster, la, lb, r) if line else HitQuery.actors_in_radius(caster, p, r)
	for t in targets:
		hit(caster, t, skill, mods, mult)
	var pts: Array = [p]
	if line:
		pts = [la, (la + lb) * 0.5, lb]
	for q in pts:
		Vfx.ring(caster, q, r, skill.vfx_color, 0.4, 0.4)
		Vfx.flash(caster, q + Vector3(0, 0.5, 0), r * 0.7, Color(skill.vfx_color, 0.7), 0.3)
		Vfx.sparks(caster, q + Vector3(0, 0.3, 0), skill.vfx_color, 22, 7.0, 0.6)
	Sfx.play("slam", p)
	_shake(caster, 0.4)
	ground_bursts += 1


## Hostile actors whose body touches the segment a→b widened by `half_width` (rifts).
static func line_targets(caster: Node3D, a: Vector3, b: Vector3, half_width: float) -> Array:
	var out: Array = []
	var mid := (a + b) * 0.5
	for t in HitQuery.actors_in_radius(caster, mid, a.distance_to(b) * 0.5 + half_width):
		var tp: Vector3 = t.global_position
		var flat := Vector3(tp.x, a.y, tp.z)
		var seg := Geometry3D.get_closest_point_to_segment(flat, a, b)
		if flat.distance_to(seg) <= half_width + body_r(t):
			out.append(t)
	return out


static func _sky_fall(caster: Node3D, p: Vector3, delay: float, col: Color, many: bool) -> void:
	var n := 10 if many else 1
	for i in n:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12 if many else 0.6
		sm.height = sm.radius * 2.0
		mi.mesh = sm
		mi.material_override = Vfx.mat(col)
		if many:
			mi.scale = Vector3(0.4, 4.0, 0.4)
		caster.get_tree().current_scene.add_child(mi)
		var off := Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6)) if many else Vector3.ZERO
		mi.global_position = p + off + Vector3(-3, 14, -3)
		var t := mi.create_tween()
		t.tween_interval(randf_range(0.0, 0.25) if many else 0.0)
		t.tween_property(mi, "global_position", p + off, max(0.05, delay - 0.25)).set_ease(Tween.EASE_IN)
		t.tween_callback(mi.queue_free)


static func _lob(caster: Node3D, a: Vector3, b: Vector3, time: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	mi.mesh = sm
	mi.material_override = Vfx.mat(col)
	caster.get_tree().current_scene.add_child(mi)
	mi.global_position = a
	var t := mi.create_tween()
	t.tween_method(func(k: float):
		if is_instance_valid(mi):
			mi.global_position = a.lerp(b, k) + Vector3(0, 4.0 * k * (1.0 - k), 0), 0.0, 1.0, time)
	t.tween_callback(mi.queue_free)


static func _chain(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, point: Vector3,
		fwd: Vector3) -> void:
	var origin := caster.global_position
	var rng_max := skill.skill_range * range_mult(mods)
	var first: Node3D = null
	var best := INF
	for t in HitQuery.actors_in_radius(caster, origin, rng_max):
		var d: float = t.global_position.distance_to(origin)
		var score: float = t.global_position.distance_to(point) + d * 0.2
		if score < best:
			best = score
			first = t
	var hand := origin + Vector3(0, 1.4, 0) + fwd * 0.5
	if first == null:
		Vfx.lightning(caster, hand, hand + fwd * rng_max * 0.6, skill.vfx_color)
		Sfx.play("lightning", origin)
		return
	var hits := {}
	var prev := hand
	var cur: Node3D = first
	var jumps := skill.chain_count + int(mods.get("chain_add", 0))
	for i in jumps + 1:
		if cur == null:
			break
		hits[cur.get_instance_id()] = true
		var to := cur.global_position + Vector3(0, 1.1, 0)
		Vfx.lightning(caster, prev, to, skill.vfx_color)
		hit(caster, cur, skill, mods)
		prev = to
		var nxt: Node3D = null
		var nd := 7.0
		for t in HitQuery.actors_in_radius(caster, cur.global_position, nd):
			if hits.has(t.get_instance_id()):
				continue
			var d2: float = t.global_position.distance_to(cur.global_position)
			if d2 < nd:
				nd = d2
				nxt = t
		cur = nxt
	Sfx.play("lightning", origin)


static func _dash(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, fwd: Vector3) -> void:
	var dist := skill.skill_range * range_mult(mods)
	var dir := fwd if dist >= 0.0 else -fwd
	dist = abs(dist)
	var origin := caster.global_position
	var q := PhysicsRayQueryParameters3D.create(origin + Vector3(0, 0.8, 0), origin + Vector3(0, 0.8, 0) + dir * dist, 1)
	var wall := caster.get_world_3d().direct_space_state.intersect_ray(q)
	if not wall.is_empty():
		dist = max(0.0, origin.distance_to(Vector3(wall["position"].x, origin.y, wall["position"].z)) - 0.6)
	var dest := origin + dir * dist
	if caster.has_method("start_dash"):
		caster.start_dash(dest, skill.duration, skill.animation)
	Vfx.flash(caster, origin + Vector3(0, 1, 0), 1.2, Color(skill.vfx_color, 0.5), 0.25)
	Sfx.play("dodge", origin)
	if skill.vfx_style != "":
		SkillVfx.play(skill.vfx_style, caster, origin, dest, 0.0)
		Sfx.play("shadow", origin, -4.0, 0.1, 2)
	if skill.base_damage_max > 0.0 or skill.weapon_damage_mult > 0.0:
		var r := skill.area_radius * area_mult(skill, mods, c)
		var mid := origin.lerp(dest, 0.5)
		for t in HitQuery.actors_in_radius(caster, mid, dist * 0.5 + r):
			var p: Vector3 = t.global_position
			var seg := Geometry3D.get_closest_point_to_segment(p, origin, dest)
			if p.distance_to(seg) <= r + body_r(t):
				hit(caster, t, skill, mods)
		Vfx.beam(caster, origin + Vector3(0, 1, 0), dest + Vector3(0, 1, 0), skill.vfx_color, 0.5, 0.3)
		# FP-08 Afterimage: the place you left bursts a moment later
		var burst := float(mods.get("dash_burst", 0.0))
		if burst > 0.0 and not mods.has("_echo"):
			caster.get_tree().create_timer(0.3, false).timeout.connect(func():
				if not is_instance_valid(caster) or not caster.is_inside_tree():
					return
				for t in HitQuery.actors_in_radius(caster, origin, 2.5):
					hit(caster, t, skill, mods, burst)
				Vfx.ring(caster, origin, 2.5, skill.vfx_color, 0.35, 0.35)
				Vfx.flash(caster, origin + Vector3(0, 1, 0), 1.4, Color(skill.vfx_color, 0.6), 0.3)
				dash_bursts += 1
				Sfx.play("shadow", origin, -3.0))


static func _slam(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, fwd: Vector3) -> void:
	var reach := skill.skill_range * range_mult(mods)
	var r := skill.area_radius * area_mult(skill, mods, c)
	var origin := caster.global_position
	var done := {}
	var tree := caster.get_tree()
	for i in 3:
		var p := origin + fwd * reach * (0.3 + 0.32 * i)
		var rr := r * (0.75 + 0.15 * i)
		for t in HitQuery.actors_in_radius(caster, p, rr):
			if done.has(t.get_instance_id()):
				continue
			done[t.get_instance_id()] = true
			hit(caster, t, skill, mods)
		Vfx.ring(caster, p, rr, skill.vfx_color, 0.3, 0.5)
		Vfx.sparks(caster, p, Color(0.6, 0.5, 0.4), 14, 5.0, 0.5)
		if i == 0:
			Sfx.play("slam", p)
			_shake(caster, 0.45)
		await tree.create_timer(0.07).timeout
		if not is_instance_valid(caster):
			return
