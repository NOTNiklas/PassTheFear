class_name SkillExecutor
extends RefCounted
## Performs a skill's effect. All damage goes through DamageService; this class only
## decides WHO is hit and WHEN, and draws the feedback.

static func hostile_group(caster: Node) -> String:
	return "enemy" if caster.is_in_group("player_team") else "player_team"


static func area_mult(skill: SkillDefinition, mods: Dictionary, c: Combatant) -> float:
	return sqrt(max(0.1, 1.0 + (float(mods.get("area_inc", 0.0)) + c.stats.get_stat("area")) / 100.0))


static func range_mult(mods: Dictionary) -> float:
	return 1.0 + float(mods.get("range_inc", 0.0)) / 100.0


static func alive_targets(caster: Node) -> Array:
	var out := []
	for n in caster.get_tree().get_nodes_in_group(hostile_group(caster)):
		var c = n.get("combatant")
		if c != null and not c.dead:
			out.append(n)
	return out


static func body_r(a: Node) -> float:
	var r = a.get("body_radius")
	return r if r != null else 0.4


static func hit(caster: Node3D, target: Node3D, skill: SkillDefinition, mods: Dictionary, mult: float = 1.0) -> float:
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


static func execute(skill: SkillDefinition, mods: Dictionary, caster: Node3D, point: Vector3) -> void:
	var c: Combatant = caster.get("combatant")
	var origin := caster.global_position
	var fwd := point - origin
	fwd.y = 0.0
	if fwd.length() < 0.05:
		fwd = caster.call("facing") if caster.has_method("facing") else Vector3.FORWARD
	fwd = fwd.normalized()
	var col := skill.vfx_color
	match skill.behavior:
		"melee_arc":
			_melee_arc(skill, mods, caster, c, fwd)
		"projectile":
			var count := skill.projectile_count + int(mods.get("projectile_add", 0))
			var spread := skill.arc_degrees if count > 1 and skill.arc_degrees < 180.0 else 0.0
			if count > 1 and spread <= 0.0:
				spread = 8.0 * count
			for i in count:
				var ang := 0.0 if count == 1 else -spread / 2.0 + spread * i / (count - 1)
				var d := fwd.rotated(Vector3.UP, deg_to_rad(ang))
				var start := origin + Vector3(0, 1.2, 0) + d * 0.6
				Projectile.spawn(caster.get_tree().current_scene, start, d, skill.projectile_speed * (1.0 +
					c.stats.get_stat("projectile_speed") / 100.0), skill.skill_range * range_mult(mods),
					hostile_group(caster), col, func(t: Node3D): hit(caster, t, skill, mods),
					{"pierce": skill.pierce + int(mods.get("pierce_add", 0)), "fork": bool(mods.get("fork", false)),
					"chain": int(mods.get("chain_add", 0)) if skill.has_tag("projectile") else 0,
					"size": 1.4 if skill.has_tag("spell") else 0.8})
			Sfx.play("arrow" if skill.is_attack() else Sfx.element_sound(skill.damage_type), origin)
		"nova":
			var r := skill.area_radius * area_mult(skill, mods, c)
			for t in alive_targets(caster):
				if (t.global_position - origin).length() <= r + body_r(t):
					hit(caster, t, skill, mods)
			Vfx.ring(caster, origin, r, col, 0.4, 0.35)
			Vfx.flash(caster, origin + Vector3(0, 0.5, 0), r * 0.5, Color(col, 0.5), 0.3)
			Sfx.play(Sfx.element_sound(skill.damage_type), origin)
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
			var scene := caster.get_tree().current_scene
			if scene.has_method("spawn_minion"):
				var pos := origin + fwd * 1.8
				scene.spawn_minion(skill.summon_enemy_id, pos, caster, skill.duration)
				Vfx.ring(caster, pos, 1.5, col, 0.5)
				Vfx.sparks(caster, pos + Vector3(0, 0.5, 0), col, 24, 4.0, 0.6)
			Sfx.play("cast", origin)
		"buff":
			if caster.has_method("apply_buff"):
				caster.apply_buff(skill.skill_id, skill.buff_stats, skill.duration)
			Vfx.ring(caster, origin, 2.5, col, 0.5)
			Vfx.sparks(caster, origin + Vector3(0, 1.0, 0), col, 30, 3.0, 0.8)
			Sfx.play("cast", origin)


static func _shake(caster: Node, amount: float) -> void:
	var rig = caster.get_tree().get_first_node_in_group("camera_rig")
	if rig != null:
		rig.add_shake(amount)


static func _melee_arc(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, fwd: Vector3) -> void:
	var reach := skill.skill_range * range_mult(mods)
	if skill.is_attack():
		reach += float(c.weapon.get("range", 2.4)) - 2.4
	if skill.has_tag("area"):
		reach *= area_mult(skill, mods, c)
	var arc_deg: float = min(360.0, skill.arc_degrees * (1.0 + float(mods.get("area_inc", 0.0)) / 200.0))
	var origin := caster.global_position
	var any := false
	for t in alive_targets(caster):
		var to: Vector3 = t.global_position - origin
		to.y = 0.0
		if to.length() > reach + body_r(t):
			continue
		if arc_deg < 360.0 and to.length() > 0.3 and rad_to_deg(fwd.angle_to(to.normalized())) > arc_deg * 0.5:
			continue
		hit(caster, t, skill, mods)
		any = true
	Vfx.arc(caster, origin, fwd, reach, arc_deg, Color(skill.vfx_color, 0.55))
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
	var r := skill.area_radius * area_mult(skill, mods, c)
	var persistent := skill.duration >= 1.5
	var delay := 0.25 if persistent else skill.duration
	var col := skill.vfx_color
	var tree := caster.get_tree()
	var decal := Vfx.ground_decal(caster, p, r, Color(col, 0.25), delay + 0.2)
	if skill.skill_id == "meteor" or skill.skill_id == "arrow_rain":
		_sky_fall(caster, p, delay, col, skill.skill_id == "arrow_rain")
	elif skill.skill_id.ends_with("grenade"):
		_lob(caster, origin + Vector3(0, 1.4, 0), p, delay, col)
	await tree.create_timer(delay).timeout
	if not is_instance_valid(caster):
		return
	var ticks := int(skill.duration / 0.5) if persistent else 1
	var mult := 0.35 if persistent else 1.0
	if persistent:
		Vfx.ground_decal(caster, p, r, Color(col, 0.3), skill.duration)
	for i in ticks:
		for t in alive_targets(caster):
			var d: Vector3 = t.global_position - p
			d.y = 0.0
			if d.length() <= r + body_r(t):
				hit(caster, t, skill, mods, mult)
		if i == 0:
			Vfx.ring(caster, p, r, col, 0.35, 0.4)
			Vfx.flash(caster, p + Vector3(0, 0.4, 0), r * 0.6, Color(col, 0.6), 0.3)
			Vfx.sparks(caster, p + Vector3(0, 0.3, 0), col, 26, 6.0, 0.6)
			Sfx.play("slam" if not persistent else Sfx.element_sound(skill.damage_type), p)
			_shake(caster, 0.35 if not persistent else 0.1)
		if ticks > 1:
			await tree.create_timer(0.5).timeout
			if not is_instance_valid(caster):
				return
	if bool(mods.get("lingering_ground", false)):
		Vfx.ground_decal(caster, p, r, Color(1.0, 0.35, 0.05, 0.35), 3.0)
		for i in 6:
			for t in alive_targets(caster):
				var d2: Vector3 = t.global_position - p
				d2.y = 0.0
				if d2.length() <= r:
					hit(caster, t, skill, mods, 0.2)
			await tree.create_timer(0.5).timeout
			if not is_instance_valid(caster):
				return
	if is_instance_valid(decal):
		decal.queue_free()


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
	for t in alive_targets(caster):
		var d: float = t.global_position.distance_to(origin)
		if d > rng_max:
			continue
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
		for t in alive_targets(caster):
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
	if skill.base_damage_max > 0.0 or skill.weapon_damage_mult > 0.0:
		var r := skill.area_radius * area_mult(skill, mods, c)
		for t in alive_targets(caster):
			var p: Vector3 = t.global_position
			var seg := Geometry3D.get_closest_point_to_segment(p, origin, dest)
			if p.distance_to(seg) <= r + body_r(t):
				hit(caster, t, skill, mods)
		Vfx.beam(caster, origin + Vector3(0, 1, 0), dest + Vector3(0, 1, 0), skill.vfx_color, 0.5, 0.3)


static func _slam(skill: SkillDefinition, mods: Dictionary, caster: Node3D, c: Combatant, fwd: Vector3) -> void:
	var reach := skill.skill_range * range_mult(mods)
	var r := skill.area_radius * area_mult(skill, mods, c)
	var origin := caster.global_position
	var done := {}
	var tree := caster.get_tree()
	for i in 3:
		var p := origin + fwd * reach * (0.3 + 0.32 * i)
		var rr := r * (0.75 + 0.15 * i)
		for t in alive_targets(caster):
			if done.has(t.get_instance_id()):
				continue
			var d: Vector3 = t.global_position - p
			d.y = 0.0
			if d.length() <= rr + body_r(t):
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
