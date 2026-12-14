class_name SkillVfx
extends RefCounted
## Bespoke skill visuals (SkillDefinition.vfx_style) on top of the shared Vfx shapes. SkillExecutor
## still draws the generic shape of each behaviour; a style adds the signature look of one skill
## (VFX_AND_AUDIO.md §8 "per-skill bespoke VFX"). Everything is cosmetic: Vfx caps and quality tiers
## apply, unique meshes free themselves with their tween.

const SOUL := Color(0.35, 0.9, 0.8)
const BONE := Color(0.9, 0.86, 0.72)
const HUNT := Color(0.95, 0.88, 0.6)
const VENOM := Color(0.45, 0.95, 0.35)
const EMBER := Color(1.0, 0.5, 0.15)
const RUNE := Color(1.0, 0.8, 0.45)
const STORM := Color(0.6, 0.75, 1.0)
const WARD := Color(0.5, 1.0, 0.75)
const ELEMENT_COLORS := {"fire": Color(1.0, 0.45, 0.12), "cold": Color(0.55, 0.88, 1.0),
	"lightning": Color(0.78, 0.68, 1.0), "chaos": Color(0.5, 0.95, 0.3), "physical": Color(0.9, 0.85, 0.75)}
const SHADOW := Color(0.45, 0.15, 0.7)
const BLOOD := Color(0.75, 0.05, 0.1)
const PLAGUE := Color(0.5, 0.8, 0.2)
const PACT := Color(0.7, 0.05, 0.3)

## Styles known to the executor (data integrity checks SkillDefinition.vfx_style against it).
const STYLES := ["", "arcane_missiles", "flame_rift", "frost_prison", "arcane_overload", "shadow_thrust",
	"blood_blade", "phantom_step", "deadly_mark", "umbral_cascade", "tempest_sigil",
	"skeleton_warden", "soul_drain", "bone_explosion", "army_of_the_dead",
	"piercing_shot", "explosive_arrow", "poison_trap", "arrow_volley",
	"rune_strike", "lightning_blade", "arcane_shield", "rune_circle",
	"blood_rite", "plague_wave", "life_theft", "sacrificial_pact"]

static var played: Dictionary = {}  # style -> count (tests)


## Cast/impact flourish of a style. `a`/`b`: origin and impact point (a segment for lines).
static func play(style: String, from: Node3D, a: Vector3, b: Vector3, radius: float, ctx: Dictionary = {}) -> void:
	if style == "" or from == null or not from.is_inside_tree():
		return
	played[style] = int(played.get(style, 0)) + 1
	match style:
		"arcane_missiles":
			var hand := a + Vector3(0, 1.3, 0) + (b - a).normalized() * 0.5
			Vfx.flash(from, hand, 0.45, Color(0.75, 0.6, 1.0, 0.7), 0.18)
			Vfx.sparks(from, hand, Color(0.8, 0.7, 1.0), 8, 3.0, 0.3, 0.0)
		"flame_rift":
			_flame_rift(from, a, b, radius, float(ctx.get("duration", 3.0)))
		"tempest_sigil":  # FP-02: a storm sigil – two rune rings and a pale glow that lasts the duration
			var col: Color = ELEMENT_COLORS["lightning"]
			Vfx.ring(from, b, radius, Color(col, 0.9), 0.5, 0.12)
			Vfx.ring(from, b, radius * 0.62, Color(0.55, 0.45, 1.0, 0.8), 0.5, 0.08)
			Vfx.ground_decal(from, b, radius, Color(0.5, 0.55, 1.0, 0.22), float(ctx.get("duration", 4.0))
				+ float(ctx.get("delay", 0.4)))
			Vfx.lightning(from, b + Vector3(0, 8.0, 0), b + Vector3(0, 0.2, 0), col)
		"tempest_sigil_tick":  # internal: a lash of lightning on a random point of the sigil every second
			var col: Color = ELEMENT_COLORS["lightning"]
			var ang := randf() * TAU
			var p := a + Vector3(cos(ang), 0, sin(ang)) * radius * randf() * 0.8
			Vfx.lightning(from, p + Vector3(0, 7.0, 0), p + Vector3(0, 0.2, 0), col)
			Vfx.sparks(from, p + Vector3(0, 0.2, 0), col, 8, 4.0, 0.35, 1.0)
		"flame_rift_tick":  # internal: flames flicker along a burning rift every second
			var n := clampi(int(a.distance_to(b) / 2.0), 2, 5)
			for i in n:
				var p := a.lerp(b, randf())
				Vfx.sparks(from, p + Vector3(0, 0.2, 0), ELEMENT_COLORS["fire"], 6, 3.5, 0.5, 2.0)
		"frost_prison":
			_frost_prison(from, b, radius, float(ctx.get("delay", 0.4)))
		"arcane_overload":
			_overload(from, a, radius, ctx.get("elements", ["lightning"]))
		"shadow_thrust":
			var tip := a + (b - a).normalized() * maxf(radius, 1.0)
			Vfx.beam(from, a + Vector3(0, 1.0, 0), tip + Vector3(0, 1.0, 0), Color(SHADOW, 0.7), 0.16, 0.16)
			Vfx.sparks(from, tip + Vector3(0, 1.0, 0), Color(0.6, 0.3, 0.9), 6, 3.0, 0.25, 0.0)
		"blood_blade":
			var fwd := b - a
			fwd.y = 0.0
			Vfx.arc(from, a, fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD, radius * 1.05, 150.0,
				Color(BLOOD, 0.45), 0.28)
			Vfx.sparks(from, a + fwd.normalized() * radius * 0.6 + Vector3(0, 1.0, 0), Color(0.8, 0.05, 0.1), 14,
				4.0, 0.45)
			if int(ctx.get("copies", 0)) > 0:
				Vfx.ring(from, a, 2.2, Color(SHADOW, 0.8), 0.35, 0.2)
		"phantom_step":
			Vfx.streak(from, a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), Color(SHADOW, 0.6), 0.7, 0.4)
			Vfx.sparks(from, a + Vector3(0, 0.6, 0), Color(0.2, 0.1, 0.3, 0.8), 18, 2.0, 0.7, 1.0)
			Vfx.flash(from, b + Vector3(0, 1.0, 0), 1.0, Color(SHADOW, 0.5), 0.2)
		"deadly_mark":
			Vfx.ring(from, b, radius, Color(0.65, 0.3, 0.95), 0.45, 0.12)
			Vfx.ring(from, b, radius * 0.55, Color(0.9, 0.2, 0.3), 0.45, 0.1)
			Vfx.beam(from, b, b + Vector3(0, 6.0, 0), Color(0.6, 0.25, 0.9, 0.6), 0.25, 0.5)
			Vfx.sparks(from, b + Vector3(0, 0.3, 0), Color(0.5, 0.2, 0.8), 18, 3.0, 0.6, 2.0)
		"skeleton_warden":  # FP-03: bones claw up out of a pale grave-ring where the warden rises
			Vfx.ring(from, b, radius, Color(SOUL, 0.85), 0.5, 0.12)
			Vfx.ground_decal(from, b, radius * 0.9, Color(0.1, 0.12, 0.1, 0.6), 0.9)
			Vfx.sparks(from, b + Vector3(0, 0.2, 0), BONE, 22, 3.5, 0.6, 2.5)
			Vfx.pillar(from, b, 2.4, Color(SOUL, 0.5), 0.6)
		"soul_drain":  # FP-03: a teal wisp leaves the Summoner's hand
			var hand := a + Vector3(0, 1.3, 0) + (b - a).normalized() * 0.5
			Vfx.flash(from, hand, 0.5, Color(SOUL, 0.7), 0.2)
			Vfx.sparks(from, hand, SOUL, 10, 2.5, 0.45, -1.0)
		"bone_explosion":  # FP-03: bone splinters burst from the ground; on remains a bigger, bloodier blast
			var big := bool(ctx.get("remains", false))
			Vfx.flash(from, b + Vector3(0, 0.5, 0), radius * (0.7 if big else 0.45), Color(BONE, 0.7), 0.25)
			Vfx.sparks(from, b + Vector3(0, 0.3, 0), BONE, 40 if big else 18, 7.0 if big else 4.5, 0.6, 3.0)
			if big:
				Vfx.sparks(from, b + Vector3(0, 0.4, 0), Color(0.6, 0.05, 0.05), 18, 5.0, 0.5, 2.0)
				Vfx.ring(from, b, radius, Color(SOUL, 0.7), 0.4, 0.15)
		"army_of_the_dead":  # FP-03: a soul-wave rolls outward, pale pillars where the soldiers rise
			Vfx.ring(from, a, radius, Color(SOUL, 0.9), 0.55, 0.25)
			Vfx.ring(from, a, radius * 0.5, Color(0.1, 0.25, 0.22), 0.45, 0.3)
			Vfx.flash(from, a + Vector3(0, 0.8, 0), radius * 0.5, Color(SOUL, 0.5), 0.35)
			Vfx.sparks(from, a + Vector3(0, 0.3, 0), SOUL, 40, 5.0, 0.8, -1.5)
		"piercing_shot":  # FP-04: a hard release – a bright flash at the bow and a streak along the shot
			var dir := (b - a)
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
			var bow := a + Vector3(0, 1.25, 0) + dir * 0.6
			Vfx.flash(from, bow, 0.4, Color(HUNT, 0.85), 0.14)
			Vfx.sparks(from, bow, HUNT, 10, 4.0, 0.25, 0.0)
			Vfx.streak(from, bow, bow + dir * 7.0, Color(HUNT, 0.55), 0.12, 0.18)
		"explosive_arrow":  # FP-04: the fuse catches at the bow
			var bow := a + Vector3(0, 1.25, 0) + (b - a).normalized() * 0.5
			Vfx.flash(from, bow, 0.35, Color(EMBER, 0.8), 0.15)
			Vfx.sparks(from, bow, EMBER, 8, 2.5, 0.3, -1.0)
		"explosive_arrow_impact":  # internal: the burst where the arrow struck (split arrows tint it)
			var els: Array = ctx.get("elements", [])
			var col: Color = EMBER if els.is_empty() else ELEMENT_COLORS.get(els[randi() % els.size()], EMBER)
			Vfx.sparks(from, a + Vector3(0, 0.6, 0), col, 30, 7.0, 0.5, 3.0)
			Vfx.sparks(from, a + Vector3(0, 0.5, 0), Color(0.2, 0.18, 0.16), 14, 3.0, 0.9, -1.5)
			Vfx.ground_decal(from, a, radius * 0.7, Color(0.08, 0.05, 0.03, 0.55), 2.5)
		"poison_trap":  # FP-04: a hiss of venom as the trap leaves the hand
			Vfx.sparks(from, a + Vector3(0, 1.1, 0), VENOM, 6, 2.0, 0.35, -1.0)
		"poison_trap_burst":  # internal: the jaws snap and a venom cloud boils up
			Vfx.flash(from, a + Vector3(0, 0.4, 0), radius * 0.5, Color(VENOM, 0.6), 0.25)
			Vfx.sparks(from, a + Vector3(0, 0.3, 0), VENOM, 36, 3.5, 1.2, -2.0)
			Vfx.sparks(from, a + Vector3(0, 0.2, 0), Color(0.3, 0.3, 0.3), 10, 5.0, 0.3, 3.0)
			Vfx.ring(from, a, radius, Color(VENOM, 0.8), 0.45, 0.15)
		"arrow_volley":  # FP-04: a fan of streaks leaves the bow
			var dir := (b - a)
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
			var bow := a + Vector3(0, 1.25, 0) + dir * 0.6
			Vfx.flash(from, bow, 0.5, Color(HUNT, 0.7), 0.16)
			for k in 5:
				var d := dir.rotated(Vector3.UP, deg_to_rad(-24.0 + 12.0 * k))
				Vfx.streak(from, bow, bow + d * 4.0, Color(HUNT, 0.4), 0.1, 0.15)
		"rune_strike":  # FP-05: the blade's edge glows gold, script sparks where it lands
			var dir := (b - a)
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
			var land := a + dir * minf(radius, 1.8)
			Vfx.streak(from, a + Vector3(0, 1.3, 0) - dir.cross(Vector3.UP) * 0.6,
				land + Vector3(0, 0.3, 0) + dir.cross(Vector3.UP) * 0.6, Color(RUNE, 0.6), 0.14, 0.18)
			Vfx.sparks(from, land + Vector3(0, 0.2, 0), RUNE, 14, 3.5, 0.4, 1.0)
		"lightning_blade":  # FP-05: forks of lightning run along the sweep
			var dir := (b - a)
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
			var top := a + Vector3(0, 1.2, 0)
			for k in 3:
				var d := dir.rotated(Vector3.UP, deg_to_rad(-50.0 + 50.0 * k))
				Vfx.lightning(from, top, top + d * radius - Vector3(0, 0.6, 0), STORM)
			Vfx.flash(from, top + dir * 0.8, 0.6, Color(STORM, 0.7), 0.15)
		"arcane_shield":  # FP-05: a pale-green dome flares and settles
			Vfx.flash(from, a + Vector3(0, 1.0, 0), 1.3, Color(WARD, 0.45), 0.4)
			Vfx.ring(from, a, 1.6, Color(WARD, 0.9), 0.5, 0.2)
			Vfx.pillar(from, a, 2.2, Color(WARD, 0.5), 0.6)
		"rune_circle":  # FP-05: a ring of script burns outward, violet flash at the heart
			Vfx.ring(from, a, radius, Color(0.75, 0.7, 1.0), 0.45, 0.25)
			Vfx.ring(from, a, radius * 0.6, Color(RUNE, 0.8), 0.35, 0.15)
			Vfx.flash(from, a + Vector3(0, 0.6, 0), radius * 0.5, Color(0.6, 0.55, 1.0, 0.6), 0.3)
			Vfx.sparks(from, a + Vector3(0, 0.3, 0), RUNE, 30, 5.0, 0.6, 1.5)
		"blood_rite":  # FP-06: blood spills from the Bloodbinder in a dark ring, a red mist rising
			Vfx.ring(from, a, radius, Color(0.35, 0.0, 0.03, 0.95), 0.5, 0.35)
			Vfx.ring(from, a, radius * 0.7, Color(BLOOD, 0.9), 0.4, 0.15)
			Vfx.ground_decal(from, a, radius * 0.9, Color(0.4, 0.0, 0.02, 0.45), 1.6)
			Vfx.flash(from, a + Vector3(0, 0.9, 0), radius * 0.4, Color(0.9, 0.1, 0.12, 0.55), 0.3)
			Vfx.sparks(from, a + Vector3(0, 1.0, 0), BLOOD, 34, 4.5, 0.7, 4.0)
		"plague_wave":  # FP-06: a green-black swell rolls along the line, spores bursting along it
			_plague_wave(from, a, b, radius)
		"life_theft":  # FP-06: the stolen blood streams back into the Bloodbinder
			Vfx.beam(from, b + Vector3(0, 1.1, 0), a + Vector3(0, 1.2, 0), Color(0.95, 0.15, 0.25, 0.8), 0.07, 0.3)
			Vfx.sparks(from, a + Vector3(0, 1.1, 0), Color(0.95, 0.15, 0.25), 8, 2.0, 0.35, 0.0)
		"sacrificial_pact":  # FP-06: a binding circle closes over the cursed ground, chains of light rise
			Vfx.ring(from, b, radius, Color(PACT, 0.95), 0.6, 0.1)
			Vfx.ring(from, b, radius * 0.55, Color(0.25, 0.0, 0.08, 0.9), 0.6, 0.06)
			Vfx.ground_decal(from, b, radius, Color(0.45, 0.0, 0.15, 0.3), 1.2)
			for i in 5:
				var ang := TAU * float(i) / 5.0
				var p := b + Vector3(cos(ang), 0, sin(ang)) * radius * 0.85
				Vfx.pillar(from, p, 1.8, Color(PACT, 0.6), 0.7)
			Vfx.flash(from, b + Vector3(0, 0.5, 0), radius * 0.5, Color(PACT, 0.5), 0.35)
		"umbral_cascade":  # FP-01: a dark ring cut around the Shadowblade, violet edge, smoke rising
			Vfx.ring(from, a, radius, Color(0.12, 0.04, 0.18), 0.5, 0.4)
			Vfx.ring(from, a, radius * 1.05, Color(0.7, 0.35, 1.0), 0.35, 0.12)
			Vfx.flash(from, a + Vector3(0, 0.8, 0), radius * 0.6, Color(0.35, 0.1, 0.55, 0.55), 0.3)
			Vfx.sparks(from, a + Vector3(0, 0.4, 0), Color(0.45, 0.15, 0.7), 34, 5.0, 0.7, 1.5)


## FP-06: Plague Wave – a sickly strip along a→b that fades, with spore bursts rolling outward.
static func _plague_wave(from: Node3D, a: Vector3, b: Vector3, half_width: float) -> void:
	var length := a.distance_to(b)
	if length < 0.1:
		return
	var mid := (a + b) * 0.5
	var murk := _strip(from, mid, b - a, length, half_width * 0.9, Color(0.08, 0.12, 0.02, 0.7), false)
	var glow := _strip(from, mid, b - a, length, half_width * 1.2, Color(PLAGUE, 0.3), true)
	for n in [murk, glow]:
		var t := (n as Node3D).create_tween()
		t.tween_interval(0.6)
		t.tween_property((n as MeshInstance3D).material_override, "albedo_color:a", 0.0, 0.5)
		t.tween_callback((n as Node).queue_free)
	var bursts := clampi(int(length / 1.4), 3, 7)
	for i in bursts:
		var p := a.lerp(b, (float(i) + 0.5) / float(bursts))
		Vfx.sparks(from, p + Vector3(0, 0.3, 0), PLAGUE, 10, 3.0, 0.7, 1.5)
	Vfx.flash(from, b + Vector3(0, 0.4, 0), half_width * 1.5, Color(PLAGUE, 0.4), 0.3)


## A burning crack along the line a→b: a dark fissure, a glowing strip and flame bursts that
## flicker for the rift's lifetime.
static func _flame_rift(from: Node3D, a: Vector3, b: Vector3, half_width: float, duration: float) -> void:
	var col: Color = ELEMENT_COLORS["fire"]
	var length := a.distance_to(b)
	var mid := (a + b) * 0.5
	var crack := _strip(from, mid, b - a, length, half_width * 0.35, Color(0.15, 0.03, 0.0, 0.85), false)
	var glow := _strip(from, mid, b - a, length, half_width * 1.1, Color(col, 0.35), true)
	for n in [crack, glow]:
		var t := (n as Node3D).create_tween()
		t.tween_interval(maxf(0.1, duration - 0.4))
		t.tween_property((n as MeshInstance3D).material_override, "albedo_color:a", 0.0, 0.4)
		t.tween_callback((n as Node).queue_free)
	var bursts := clampi(int(length / 1.3), 3, 8)
	for i in bursts:
		var p := a.lerp(b, (float(i) + 0.5) / float(bursts))
		Vfx.sparks(from, p + Vector3(0, 0.2, 0), col, 10, 4.5, 0.6, 2.5)
	Vfx.flash(from, mid + Vector3(0, 0.4, 0), length * 0.35, Color(col, 0.4), 0.3)


## Ice spikes rise in a ring around the prison, then shatter.
static func _frost_prison(from: Node3D, center: Vector3, radius: float, delay: float) -> void:
	var col: Color = ELEMENT_COLORS["cold"]
	var spikes := 10 if Vfx.quality > 0 else 6
	var world := Vfx._world(from)
	for i in spikes:
		var ang := TAU * float(i) / float(spikes)
		var p := center + Vector3(cos(ang), 0, sin(ang)) * radius * 0.92
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.28
		cm.height = 1.6 + 0.5 * float(i % 3)
		cm.radial_segments = 5
		cm.rings = 1
		mi.mesh = cm
		var m := Vfx.mat(Color(col, 0.75), false).duplicate() as StandardMaterial3D
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.global_position = p + Vector3(0, -cm.height * 0.5, 0)
		mi.rotation = Vector3(randf_range(-0.25, 0.25), ang, randf_range(-0.25, 0.25))
		var t := mi.create_tween()
		t.tween_property(mi, "global_position:y", p.y + cm.height * 0.45, maxf(0.08, delay)).set_ease(Tween.EASE_OUT)
		t.tween_interval(1.1)
		t.tween_property(m, "albedo_color:a", 0.0, 0.35)
		t.tween_callback(mi.queue_free)
	Vfx.ground_decal(from, center, radius, Color(col, 0.22), delay + 1.4)
	Vfx.ring(from, center, radius, Color(col, 0.9), delay + 0.1, 0.12)


## Arcane Overload: a violet core flash and one expanding ring per discharged element.
static func _overload(from: Node3D, origin: Vector3, radius: float, elements: Array) -> void:
	Vfx.flash(from, origin + Vector3(0, 1.1, 0), 1.4, Color(0.8, 0.65, 1.0, 0.8), 0.3)
	Vfx.pillar(from, origin, 5.0, Color(0.7, 0.5, 1.0, 0.7), 0.6)
	var i := 0
	for e in elements:
		var col: Color = ELEMENT_COLORS.get(str(e), Color.WHITE)
		Vfx.ring(from, origin, radius * (0.75 + 0.15 * i), col, 0.35 + 0.1 * i, 0.22)
		Vfx.sparks(from, origin + Vector3(0, 0.8, 0), col, 16, 7.0, 0.5, -2.0)
		i += 1


## A flat quad strip on the ground centred at `mid`, along `dir`.
static func _strip(from: Node3D, mid: Vector3, dir: Vector3, length: float, half_width: float, color: Color,
		additive: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(half_width * 2.0, maxf(length, 0.1))
	mi.mesh = pm
	mi.material_override = Vfx.mat(color, additive).duplicate()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Vfx._world(from).add_child(mi)
	mi.global_position = mid + Vector3(0, 0.07 if additive else 0.05, 0)
	var flat := Vector3(dir.x, 0, dir.z)
	if flat.length() > 0.01:
		mi.rotation.y = atan2(flat.x, flat.z)
	return mi
