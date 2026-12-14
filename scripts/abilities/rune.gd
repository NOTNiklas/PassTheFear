class_name Rune
extends Node3D
## FP-05: a rune burning in the ground (Runeknight; documentation/gameplay/classes/RUNEKNIGHT.md).
##
## Runes are etched by the Runeknight's skills through RuneResonance: Rune Strike a Force rune, Lightning Blade
## a Storm rune, Arcane Shield a Ward rune. A rune holds RADIUS m of ground for LIFETIME s and does nothing on its
## own: the mechanic reads it (enemies standing in a rune, the Runeknight standing in a Ward rune, Lightning Blade
## conducting through it, Stormblade pulses) and Rune Circle detonates it (detonate()).
## At most `cap` runes burn per owner (RuneResonance.RUNE_CAP + the "rune_add" stat); etching one more
## removes the oldest.

const RADIUS := 2.2
const LIFETIME := 10.0
const GROUP := "runes"
const KINDS := ["force", "storm", "ward"]
## Glow colours per kind.
const COLORS := {"force": Color(1.0, 0.78, 0.4), "storm": Color(0.55, 0.7, 1.0), "ward": Color(0.45, 1.0, 0.7)}

var kind := "force"
var owner_actor: WeakRef
var spent := false
## Seconds until the next Stormblade pulse (RuneResonance).
var pulse_in := 0.0
var _age := 0.0
var _glow: StandardMaterial3D


## Etches a rune of `rune_kind` for `caster` at `at`. Returns it (null if the caster is not in a tree).
static func etch(caster: Node3D, rune_kind: String, at: Vector3, cap: int) -> Rune:
	if caster == null or not caster.is_inside_tree() or caster.get_parent() == null:
		return null
	if cap > 0:
		var mine := owned(caster)
		while mine.size() >= cap:
			var old: Rune = mine.pop_front()
			old.fade()
	var r := Rune.new()
	r.kind = rune_kind if KINDS.has(rune_kind) else "force"
	r.owner_actor = weakref(caster)
	r.name = "Rune"
	caster.get_parent().add_child(r)
	r.global_position = Vector3(at.x, caster.global_position.y, at.z)
	return r


## The runes still burning for `caster`, oldest first (only `rune_kind` when given).
static func owned(caster: Node3D, rune_kind: String = "") -> Array:
	var out: Array = []
	if caster == null or not caster.is_inside_tree():
		return out
	for n in caster.get_tree().get_nodes_in_group(GROUP):
		var r := n as Rune
		if r == null or r.spent or r.is_queued_for_deletion():
			continue
		if r.owner_actor.get_ref() == caster and (rune_kind == "" or r.kind == rune_kind):
			out.append(r)
	return out


## The runes of `caster` whose ground holds `p` (flat distance ≤ RADIUS).
static func under(caster: Node3D, p: Vector3) -> Array:
	var out: Array = []
	for r in owned(caster):
		if r.covers(p):
			out.append(r)
	return out


func covers(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(global_position.x, global_position.z)) <= RADIUS


func color() -> Color:
	return COLORS.get(kind, Color.WHITE)


func time_left() -> float:
	return maxf(0.0, LIFETIME - _age)


func _ready() -> void:
	add_to_group(GROUP)
	var col := color()
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(col, 0.7)
	_glow.emission_enabled = true
	_glow.emission = col
	_glow.emission_energy_multiplier = 0.9
	# outer ring at the rune's reach, a smaller inner ring, and the script strokes between them
	for spec in [[RADIUS - 0.1, RADIUS, 48], [RADIUS - 0.42, RADIUS - 0.36, 48], [0.58, 0.64, 24]]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = spec[0]
		torus.outer_radius = spec[1]
		torus.rings = spec[2]
		torus.ring_segments = 4
		ring.mesh = torus
		ring.material_override = _glow
		ring.scale = Vector3(1.0, 0.15, 1.0)
		ring.position.y = 0.04
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	var strokes := 3 if kind == "force" else (4 if kind == "ward" else 5)
	for i in strokes:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		var length := RADIUS - 0.85
		box.size = Vector3(0.08, 0.02, length)
		bar.mesh = box
		bar.material_override = _glow
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ang := TAU * float(i) / float(strokes)
		var mid := 0.7 + length / 2.0
		bar.position = Vector3(sin(ang) * mid, 0.05, cos(ang) * mid)
		bar.rotation.y = ang
		# storm runes zig-zag: every stroke leans a little
		if kind == "storm":
			bar.rotation.y += 0.35 if i % 2 == 0 else -0.35
		add_child(bar)
	# script marks between the two outer rings: short glyph strokes at irregular angles and lengths
	for i in 14:
		var glyph := MeshInstance3D.new()
		var gb := BoxMesh.new()
		var g_len := 0.1 + 0.08 * float((i * 7) % 3)
		gb.size = Vector3(0.05, 0.02, g_len)
		glyph.mesh = gb
		glyph.material_override = _glow
		glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ga := TAU * (float(i) + 0.3 * float(i % 2)) / 14.0
		var gr := RADIUS - 0.23
		glyph.position = Vector3(sin(ga) * gr, 0.05, cos(ga) * gr)
		glyph.rotation.y = ga + (0.0 if i % 3 == 0 else PI / 2.0)
		add_child(glyph)
	if Vfx.quality > 0:  # Low FX quality: no rune lights (the glow material still reads)
		var light := OmniLight3D.new()
		light.light_color = col
		light.light_energy = 0.6
		light.omni_range = RADIUS + 0.6
		light.position.y = 0.4
		light.shadow_enabled = false
		add_child(light)
	pulse_in = 0.4


func _process(delta: float) -> void:
	if spent:
		return
	var caster: Node3D = owner_actor.get_ref() if owner_actor != null else null
	if caster == null or not is_instance_valid(caster) or not caster.is_inside_tree():
		queue_free()
		return
	_age += delta
	var fade_in := minf(1.0, _age / 0.25)
	var tail := clampf((LIFETIME - _age) / 1.0, 0.0, 1.0)
	_glow.albedo_color.a = (0.45 + 0.25 * sin(_age * 4.0)) * fade_in * tail
	rotation.y += delta * (0.6 if kind == "storm" else 0.25)
	if _age >= LIFETIME:
		fade()


## Rune Circle breaks the rune: a flash of its colour; the burst damage is the mechanic's.
func detonate() -> void:
	if spent:
		return
	spent = true
	var caster: Node3D = owner_actor.get_ref() if owner_actor != null else null
	if caster != null and is_instance_valid(caster) and caster.is_inside_tree():
		var at := global_position
		Vfx.ring(caster, at, RADIUS, color(), 0.35, 0.3)
		Vfx.flash(caster, at + Vector3(0, 0.5, 0), RADIUS * 0.7, Color(color(), 0.8), 0.25)
		Vfx.sparks(caster, at + Vector3(0, 0.3, 0), color(), 18, 4.0, 0.5)
	queue_free()


## Removes the rune without effect (time out, cap).
func fade() -> void:
	spent = true
	queue_free()
