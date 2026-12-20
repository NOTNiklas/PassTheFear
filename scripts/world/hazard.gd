class_name Hazard
extends Node3D
## VS-01s: burning ground (the ember pit in the mines, the keep's arena edge). A glowing disc or
## rectangle; the player standing in it burns (status "burn", refreshed every tick while inside).
## Damage per second grows with the area level. `off_flag` puts it out for good (a lever that floods
## the pit). Only the player is hurt: enemies are made for the place.
## FP-09c: `kind` "blight" is the Bloodwood's spore ground – a green-black stain with drifting spores
## that poisons (chaos damage over time) and adds a Blight stack every second; a cleansing lantern
## (`off_flag`) withers it.
## FP-10 (the Sunken Crown): `kind` "current" is flowing water that does no damage but carries the player
## and ordinary enemies along its forward axis (local −Z, turned by the node's Y rotation) at `flow` m/s;
## "whirlpool" drags them towards its centre at `flow` m/s instead (a negative `flow` throws them out).
## Bodies move with `move_and_collide`, so walls stop them; bosses stand fast. A closed sluice
## (`off_flag`) stills the water. Bodies in moving water are Wet (refreshed every tick).
## FP-11a (the Ember Waste): `kind` "sandstorm" is a wall of driven sand. Like a current it pushes the
## player and ordinary enemies along its forward axis (−Z) at `flow` m/s (walls stop them, bosses stand
## fast) and does no damage; everyone inside is Sand-Blinded (status `sandblind`: attacks miss 30 % of the
## time), and the dense dust hides what lies beyond. "heat_vent" is a forge vent in the ground: it
## smoulders, then every `period` s its ring glows bright for `WARN` s (the telegraph) and it erupts in a
## column of fire that hits the player standing on it for `ERUPT_MULT` × dps fire damage and ignites them.
## A closed forge valve (`off_flag`) seals a vent or stills a storm.
## FP-12a (the City of Echoes): `kind` "time_slow" is stilled time. It does no damage; the player and every
## ordinary enemy inside are Time-Slowed (status `timeslow`, TIMESLOW, refreshed every tick), and projectiles
## flying through it crawl at PROJECTILE_TIME of their speed (`time_scale_at`, read by Projectile). Bosses
## are not slowed. A restarted clock (`off_flag`) lets time run on.

const TICK := 0.5

var size := Vector2(4, 4)  # x/z extent; a circle when `circle` is set (size.x = diameter)
var circle := true
var dps := 6.0
var off_flag := ""
var kind := "burn"  # burn | blight | current | whirlpool | sandstorm | heat_vent | time_slow
## FP-10: speed (m/s) a current carries bodies at, or a whirlpool pulls them in at.
var flow := 3.0
var active := true
## FP-11a heat vent: seconds between eruptions; `phase` offsets the first one (vents in a row take turns).
var period := 4.0
var phase := 0.0
## FP-11a heat vent: eruptions so far, and the player hits they made (tests, region drivers).
var eruptions := 0
var vent_hits := 0
var _vent_t := 0.0
var _ring: MeshInstance3D
## FP-09c: > 0 = a temporary hazard (a sporebloat's death cloud) that withers after this many seconds.
var lifetime := -1.0
## FP-12e: a pushing or stilling hazard that acts on the player alone (Bellwarden Ossory's slowing aura walks
## with him and must not slow him or his wardens).
var player_only := false
var area: AreaBase
var _t := 0.0
var _blight_t := 0.0
const BLIGHT_EVERY := 1.0
const LOOKS := {
	"burn": {"glow": Color(1.0, 0.35, 0.08, 0.32), "light": Color(1.0, 0.45, 0.15), "energy": 1.2,
		"mote": Color(1.0, 0.55, 0.15), "rise": 0.6, "blend_add": true},
	"blight": {"glow": Color(0.16, 0.3, 0.05, 0.55), "light": Color(0.45, 0.85, 0.3), "energy": 0.7,
		"mote": Color(0.55, 0.85, 0.3), "rise": 0.25, "blend_add": false},
	"current": {"glow": Color(0.12, 0.42, 0.5, 0.34), "light": Color(0.35, 0.8, 0.9), "energy": 0.45,
		"mote": Color(0.7, 0.95, 1.0), "rise": 0.05, "blend_add": true},
	"whirlpool": {"glow": Color(0.08, 0.3, 0.42, 0.45), "light": Color(0.3, 0.7, 0.95), "energy": 0.6,
		"mote": Color(0.75, 0.95, 1.0), "rise": 0.05, "blend_add": true},
	"sandstorm": {"glow": Color(0.42, 0.3, 0.16, 0.22), "light": Color(1.0, 0.72, 0.42), "energy": 0.25,
		"mote": Color(0.78, 0.6, 0.38), "rise": 0.15, "blend_add": false},
	"heat_vent": {"glow": Color(0.9, 0.28, 0.05, 0.18), "light": Color(1.0, 0.42, 0.12), "energy": 0.35,
		"mote": Color(0.32, 0.28, 0.26), "rise": 0.9, "blend_add": true},
	"time_slow": {"glow": Color(0.34, 0.3, 0.62, 0.26), "light": Color(0.6, 0.55, 1.0), "energy": 0.5,
		"mote": Color(0.78, 0.76, 1.0), "rise": 0.03, "blend_add": true},
}
const WATER_KINDS := ["current", "whirlpool"]
## FP-11a: kinds that move bodies (the water kinds and the sandstorm).
const PUSH_KINDS := ["current", "whirlpool", "sandstorm"]
## Speeds a pushing hazard gets when none is given (`AreaBase.hazard` with flow NAN).
const DEFAULT_FLOW := {"current": 3.0, "whirlpool": 2.4, "sandstorm": 2.0}
## FP-11a heat vent: the telegraph before an eruption (s) and the eruption's hit (× dps, fire).
const WARN := 1.2
const ERUPT_MULT := 2.5
## FP-11a sandstorm: the miss chance of the Sand-Blinded (status `sandblind`, default magnitude).
const SANDBLIND := 0.3
## FP-12a stilled time: the kinds, the slow of the Time-Slowed (status `timeslow`) and the speed factor of
## projectiles inside.
const TIME_KINDS := ["time_slow"]
const TIMESLOW := 0.4
const PROJECTILE_TIME := 0.35
## Live stilled-time hazards (Projectile asks `time_scale_at` every frame: no group scan).
static var _time_fields: Array[Hazard] = []
var _dial: Node3D
var _glow: MeshInstance3D
var _light: OmniLight3D
var _embers: CPUParticles3D


static var _puff: GradientTexture2D


## A round, soft sprite for dust and smoke (FP-11e: the sandstorm's big motes drew as hard squares).
static func puff() -> GradientTexture2D:
	if _puff == null:
		_puff = GradientTexture2D.new()
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_puff.gradient = g
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(0.5, 0.0)
		_puff.width = 32
		_puff.height = 32
	return _puff


## dps for an area level: about 4 % of a same-level character's life per second.
static func dps_for_level(level: int) -> float:
	return 4.0 + 2.5 * level


func build() -> void:
	_glow = MeshInstance3D.new()
	_glow.name = "Glow"
	if circle:
		var cyl := CylinderMesh.new()
		cyl.top_radius = size.x * 0.5
		cyl.bottom_radius = size.x * 0.5
		cyl.height = 0.02
		cyl.radial_segments = 24
		cyl.rings = 1
		_glow.mesh = cyl
	else:
		var pm := PlaneMesh.new()
		pm.size = size
		_glow.mesh = pm
	var look: Dictionary = LOOKS.get(kind, LOOKS["burn"])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if look["blend_add"]:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = look["glow"]
	_glow.material_override = m
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position.y = 0.03
	add_child(_glow)
	var tw := _glow.create_tween().set_loops()
	var a: float = look["glow"].a
	tw.tween_property(m, "albedo_color:a", a * 0.62, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m, "albedo_color:a", a * 1.12, 1.1).set_trans(Tween.TRANS_SINE)
	_light = OmniLight3D.new()
	_light.light_color = look["light"]
	_light.light_energy = look["energy"]
	_light.omni_range = maxf(size.x, size.y) * 0.8 + 2.0
	_light.position.y = 1.0
	add_child(_light)
	_embers = CPUParticles3D.new()
	_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 0.8, 8.0, 60.0)))
	_embers.lifetime = 1.6
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_embers.emission_box_extents = Vector3(size.x * 0.45, 0.05, (size.x if circle else size.y) * 0.45)
	_embers.direction = Vector3.UP
	_embers.spread = 15.0
	_embers.gravity = Vector3(0, look["rise"], 0)
	if kind == "current":  # foam drifts downstream (particles are local: forward is −Z)
		_embers.local_coords = true
		_embers.direction = Vector3(0, 0.05, -1)
		_embers.spread = 8.0
		_embers.gravity = Vector3(0, 0, -flow * 0.5)
	_embers.initial_velocity_min = 0.4
	_embers.initial_velocity_max = 1.2
	var mote := 0.09
	if kind == "sandstorm":  # a wall of driven dust up to 3 m: big soft motes blown downstream
		_embers.local_coords = true
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 1.6, 24.0, 140.0)))
		_embers.lifetime = 2.4
		_embers.emission_box_extents = Vector3(size.x * 0.48, 1.5, (size.x if circle else size.y) * 0.48)
		_embers.position.y = 1.4
		_embers.direction = Vector3(0, 0.08, -1)
		_embers.spread = 12.0
		_embers.gravity = Vector3(0, -0.2, -flow * 1.2)
		_embers.initial_velocity_min = flow * 0.8
		_embers.initial_velocity_max = flow * 1.6
		mote = 1.3  # soft puffs (PUFF): the visible core is about half the quad
	elif kind == "time_slow":  # dust hangs in the air, barely drifting
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 0.9, 12.0, 70.0)))
		_embers.lifetime = 4.5
		_embers.emission_box_extents = Vector3(size.x * 0.42, 1.0, (size.x if circle else size.y) * 0.42)
		_embers.position.y = 1.1
		_embers.spread = 180.0
		_embers.initial_velocity_min = 0.02
		_embers.initial_velocity_max = 0.12
		mote = 0.45
	elif kind == "heat_vent":  # smoke curls up from the vent between eruptions
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 1.2, 10.0, 40.0)))
		_embers.lifetime = 2.2
		_embers.emission_box_extents = Vector3(size.x * 0.25, 0.05, (size.x if circle else size.y) * 0.25)
		_embers.spread = 10.0
		_embers.initial_velocity_min = 0.6
		_embers.initial_velocity_max = 1.4
		mote = 0.55
	# Small quads and a scale near 1: the Compatibility renderer does not apply the particle scale to
	# billboards reliably, so the size lives in the mesh (VS-01d fix: embers drew as 1 m squares).
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(mote, mote)
	var em := Vfx.mat(look["mote"], look["blend_add"] or kind != "sandstorm").duplicate() as StandardMaterial3D
	if kind == "sandstorm":
		em.albedo_color.a = 0.4
	if kind == "sandstorm" or kind == "heat_vent" or kind == "time_slow":  # FP-11e review: flat quads read as hard squares
		em.albedo_texture = puff()
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = em
	_embers.mesh = qm
	add_child(_embers)
	if kind == "heat_vent":
		_build_vent_ring()
		_vent_t = period - fposmod(phase, period)
	if kind in TIME_KINDS:
		_build_dial()
		_time_fields.append(self)
		tree_exiting.connect(func(): _time_fields.erase(self))
	if off_flag != "" and GameState.has_flag(off_flag):
		extinguish(true)
	EventBus.world_flag_changed.connect(_on_world_changed)


## True when `pos` (global) stands on the burning ground.
func covers(pos: Vector3) -> bool:
	var l := to_local(pos)
	if circle:
		return Vector2(l.x, l.z).length() <= size.x * 0.5
	return absf(l.x) <= size.x * 0.5 and absf(l.z) <= size.y * 0.5


func _physics_process(delta: float) -> void:
	if lifetime > 0.0 and active:
		lifetime -= delta
		if lifetime <= 0.0:
			extinguish()
			get_tree().create_timer(1.5).timeout.connect(queue_free)
			return
	if kind in PUSH_KINDS:
		if active and area != null:
			carry_all(delta)
		return
	if kind in TIME_KINDS:
		if active and area != null:
			still_all(delta)
		return
	if kind == "heat_vent":
		if active and area != null:
			vent_step(delta)
		return
	if not active or area == null or area.player == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	var p := area.player
	if p.combatant != null and not p.combatant.dead and covers(p.global_position):
		if kind == "blight":
			p.combatant.add_status("poison", {"dps": dps * 0.6, "time": TICK * 2.0})
			_blight_t -= TICK
			if _blight_t <= 0.0:
				_blight_t = BLIGHT_EVERY
				p.combatant.apply_status("blight")
		else:
			p.combatant.add_status("burn", {"dps": dps, "time": TICK * 2.0})
	else:
		_blight_t = 0.0  # stepping in applies a stack at once


## The velocity (m/s, horizontal) the water gives a body standing at `pos` (global); zero outside it.
func flow_at(pos: Vector3) -> Vector3:
	if not active or not (kind in PUSH_KINDS) or not covers(pos):
		return Vector3.ZERO
	if kind == "current" or kind == "sandstorm":
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		return fwd.normalized() * flow
	var inward := global_position - pos
	inward.y = 0.0
	if inward.length() < 0.35:  # the eye: no pull, so bodies do not jitter on the centre
		return Vector3.ZERO
	return inward.normalized() * flow


## The bodies a pushing or stilling hazard acts on: the living player and every living ordinary enemy
## (bosses stand fast).
func _bodies() -> Array:
	var bodies: Array = []
	if area.player != null and area.player.combatant != null and not area.player.combatant.dead:
		bodies.append(area.player)
	if is_inside_tree() and not player_only:
		for e in get_tree().get_nodes_in_group("enemy"):
			var en := e as Enemy
			if en != null and en.combatant != null and not en.combatant.is_boss and not en.combatant.dead:
				bodies.append(en)
	return bodies


## Moves the player and every ordinary enemy standing in the water by one frame of its flow.
func carry_all(delta: float) -> void:
	var bodies := _bodies()
	_t -= delta
	var soak := _t <= 0.0
	if soak:
		_t = TICK
	for b in bodies:
		var moved := Vector3.ZERO
		if b == area.player and LegendaryEffects.stands_fast(area.player.combatant):
			moved = flow_at(b.global_position)  # FP-10h Tidebound Diadem: in the water, but not carried
		else:
			moved = carry(b, delta)
		if moved != Vector3.ZERO and soak:
			var c: Combatant = b.get("combatant")
			if c == null:
				continue
			if kind == "sandstorm":
				# FP-11a: the driven sand blinds – attacks from inside the storm miss (status sandblind)
				c.apply_status("sandblind", SANDBLIND, TICK * 3.0)
			else:
				# standing in the water soaks: Wet conducts lightning (electrified ground) and resists ignition
				c.apply_status("wet", -1.0, TICK * 4.0)


## Moves one body by the flow where it stands (walls stop it). Returns the displacement asked for.
func carry(body: CharacterBody3D, delta: float) -> Vector3:
	var v := flow_at(body.global_position)
	if v == Vector3.ZERO:
		return v
	body.move_and_collide(v * delta)
	return v * delta


## FP-12a: every tick, Time-Slows the player and every ordinary enemy standing in the stilled time.
## Returns how many bodies it slowed (tests).
func still_all(delta: float) -> int:
	_t -= delta
	if _t > 0.0:
		return 0
	_t = TICK
	var n := 0
	for b in _bodies():
		if covers(b.global_position):
			var c: Combatant = b.get("combatant")
			if c != null:
				c.apply_status("timeslow", TIMESLOW, TICK * 3.0)
				n += 1
	return n


## FP-12a: the speed factor of time at `pos` (global): PROJECTILE_TIME inside any active stilled time,
## else 1. Projectiles multiply their step by it.
static func time_scale_at(pos: Vector3) -> float:
	for h in _time_fields:
		if is_instance_valid(h) and h.active and h.is_inside_tree() and h.covers(pos):
			return PROJECTILE_TIME
	return 1.0


## FP-12a: stilled time's dial – a faint ring of twelve hour marks that turns very slowly.
func _build_dial() -> void:
	_dial = Node3D.new()
	_dial.name = "Dial"
	_dial.position.y = 0.06
	add_child(_dial)
	var r := (size.x if circle else minf(size.x, size.y)) * 0.5 * 0.82
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.7, 0.68, 1.0, 0.5)
	var tick := BoxMesh.new()
	tick.size = Vector3(0.08, 0.01, minf(0.6, r * 0.25))
	tick.material = m
	for k in 12:
		var mi := MeshInstance3D.new()
		mi.mesh = tick
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * k / 12.0
		mi.position = Vector3(cos(a), 0, sin(a)) * r
		mi.rotation.y = -a + PI / 2.0
		if k % 3 == 0:
			mi.scale = Vector3(2.0, 1.0, 1.4)
		_dial.add_child(mi)
	var tw := _dial.create_tween().set_loops()
	tw.tween_property(_dial, "rotation:y", -TAU, 60.0).from(0.0)


## FP-11a: the vent's telegraph ring (a flat ring that fills with light before each eruption).
func _build_vent_ring() -> void:
	_ring = MeshInstance3D.new()
	_ring.name = "VentRing"
	var tm := TorusMesh.new()
	var r := (size.x if circle else minf(size.x, size.y)) * 0.5
	tm.inner_radius = maxf(r - 0.22, 0.1)
	tm.outer_radius = r
	tm.rings = 24
	tm.ring_segments = 6
	_ring.mesh = tm
	_ring.scale = Vector3(1, 0.05, 1)
	_ring.position.y = 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.45, 0.1, 0.0)
	_ring.material_override = m
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## True while the vent's eruption is telegraphed (its ring glows).
func vent_warning() -> bool:
	return kind == "heat_vent" and active and _vent_t <= WARN


## One physics step of a heat vent: counts down, telegraphs for WARN s, then erupts.
func vent_step(delta: float) -> void:
	var was_warning := _vent_t <= WARN
	_vent_t -= delta
	if _ring != null:
		var m := _ring.material_override as StandardMaterial3D
		m.albedo_color.a = clampf(1.0 - _vent_t / WARN, 0.0, 1.0) * 0.9 if _vent_t <= WARN else 0.0
	if _light != null:
		_light.light_energy = LOOKS["heat_vent"]["energy"] + (clampf(1.0 - _vent_t / WARN, 0.0, 1.0) * 2.0 if _vent_t <= WARN else 0.0)
	if not was_warning and _vent_t <= WARN and is_inside_tree():
		Sfx.play("fire", global_position, -10.0)
	if _vent_t <= 0.0:
		_vent_t += period
		erupt()


## The eruption: a column of fire; the player standing on the vent takes ERUPT_MULT × dps fire damage
## (less their fire resistance) and is ignited. Enemies are made for the place and are not hurt.
## Returns true when the player was hit.
func erupt() -> bool:
	eruptions += 1
	if is_inside_tree():
		var r := (size.x if circle else minf(size.x, size.y)) * 0.5
		Vfx.pillar(get_parent(), global_position, 4.5, Color(1.0, 0.5, 0.12, 0.9), 0.7)
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.6, 0), r, Color(1.0, 0.55, 0.15, 0.7), 0.35)
		Sfx.play("fire", global_position, -3.0)
	if area == null or area.player == null:
		return false
	var c := area.player.combatant
	if c == null or c.dead or c.invulnerable or not covers(area.player.global_position):
		return false
	var dmg := dps * ERUPT_MULT * DamageService.resist_mult(c.stats.get_stat("res_fire")) * c.damage_taken_mult("fire")
	c.apply_damage(dmg, "fire", null)
	c.add_status("burn", {"dps": dps * 0.5, "time": 2.0})
	vent_hits += 1
	return true


func extinguish(instant: bool = false) -> void:
	active = false
	if _ring != null:
		_ring.visible = false
	if _dial != null:
		_dial.visible = false
	if instant:
		_glow.visible = false
		_light.visible = false
		_embers.emitting = false
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_glow, "transparency", 1.0, 1.2)
	tw.tween_property(_light, "light_energy", 0.0, 1.2)
	_embers.emitting = false
	Sfx.play("cold", global_position, -6.0)
	if kind in WATER_KINDS:
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.3, 0), maxf(size.x, size.y) * 0.4,
			Color(0.6, 0.9, 1.0, 0.45), 0.5)
	elif kind in TIME_KINDS:  # time runs on: a pale ripple
		Vfx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), maxf(size.x, size.y) * 0.5,
			Color(0.75, 0.72, 1.0), 0.6)
	elif kind == "sandstorm" or kind == "heat_vent":
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.4, 0), maxf(size.x, size.y) * 0.35,
			Color(0.9, 0.75, 0.5, 0.4), 0.5)
	elif kind == "blight":
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.4, 0), maxf(size.x, size.y) * 0.5,
			Color(1.0, 0.85, 0.5, 0.6), 0.5)


func _on_world_changed(f: String, on: bool) -> void:
	if on and f == off_flag and active:
		extinguish()
