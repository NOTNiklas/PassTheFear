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
## FP-13a (the Rift): `kind` "gravity_well" is a knot of torn space that pulls the player and every ordinary
## enemy towards its eye like a whirlpool, harder the nearer they come (WELL_EDGE × flow at the rim up to
## WELL_EYE × flow near the eye); the player in its crushing core (CORE of the radius) takes chaos damage each
## tick, and projectiles flying through it bend towards the eye (`bend`, read by Projectile). Bosses stand
## fast. "crumble" is unstable ground: solid for `period` s, then its cracks glow for CRUMBLE_WARN s (the
## telegraph), then it falls into the void for `open_time` s and reforms. The player standing on it (or
## stepping onto the open void) falls: FALL_DAMAGE of their life and back up at the nearest rim (or the rim
## towards `return_point`). Enemies drift over the void and are never moved (safe for the AI). A rift anchor
## (`off_flag`) stabilises it for good.
## FP-14a (the Heart Beneath the World): `kind` "heart_vein" is a vein of the sleeping god's ash-blood in the
## ground. It beats every `period` s (offset by `phase`): for VEIN_WARN s it swells and glows (the telegraph),
## then it beats, hitting the player standing on it for BEAT_MULT × dps fire damage and throwing them VEIN_THROW m
## off the vein (away from its centre, or towards `return_point` when set; walls stop them). Between beats the
## vein mends: the player and every ordinary enemy on it heal VEIN_MEND of their life each tick (bosses take
## nothing from it). "inversion" is a pocket of turned-out reality: every `period` s, after FOLD_WARN s of
## telegraph, it folds through its centre: the player inside comes out at the mirror point (2 × centre − where
## they stood; a wall on the way stops them short), and every projectile inside is mirrored too and flies back the
## way it came. Enemies are never moved (safe for the AI). A vein clamp (`off_flag`) stills a vein, or sets an
## inversion right for good.

const TICK := 0.5

var size := Vector2(4, 4)  # x/z extent; a circle when `circle` is set (size.x = diameter)
var circle := true
var dps := 6.0
var off_flag := ""
var kind := "burn"  # burn | blight | current | whirlpool | sandstorm | heat_vent | time_slow | gravity_well | crumble
#   | heart_vein | inversion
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
	"gravity_well": {"glow": Color(0.42, 0.12, 0.62, 0.3), "light": Color(0.85, 0.3, 1.0), "energy": 0.8,
		"mote": Color(0.95, 0.6, 1.0), "rise": 0.0, "blend_add": true},
	"crumble": {"glow": Color(0.0, 0.0, 0.01, 0.97), "light": Color(0.95, 0.25, 0.85), "energy": 0.0,
		"mote": Color(0.75, 0.55, 1.0), "rise": -1.5, "blend_add": false},
	"heart_vein": {"glow": Color(0.5, 0.07, 0.03, 0.34), "light": Color(1.0, 0.32, 0.12), "energy": 0.55,
		"mote": Color(1.0, 0.5, 0.25), "rise": 0.45, "blend_add": true},
	"inversion": {"glow": Color(0.62, 0.58, 0.46, 0.16), "light": Color(0.95, 0.9, 0.74), "energy": 0.45,
		"mote": Color(0.06, 0.05, 0.05), "rise": 0.35, "blend_add": false},
}
const WATER_KINDS := ["current", "whirlpool"]
## FP-11a: kinds that move bodies (the water kinds and the sandstorm).
## FP-13a: and the gravity well.
const PUSH_KINDS := ["current", "whirlpool", "sandstorm", "gravity_well"]
## Speeds a pushing hazard gets when none is given (`AreaBase.hazard` with flow NAN).
const DEFAULT_FLOW := {"current": 3.0, "whirlpool": 2.4, "sandstorm": 2.0, "gravity_well": 2.0}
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
## FP-13a gravity well: the pull at the rim and near the eye (× flow), the crushing core (part of the radius,
## chaos damage × dps per second to the player) and how hard projectiles bend inside (m/s² per m/s of flow).
const WELL_EDGE := 0.5
const WELL_EYE := 1.5
const CORE := 0.3
const PROJECTILE_BEND := 4.5
## FP-13a crumbling ground: the telegraph (s), the fall's damage (part of max life), how far beyond the rim
## a fallen player comes back up (m), and the default seconds open.
const CRUMBLE_WARN := 1.4
const FALL_DAMAGE := 0.12
const RIM_MARGIN := 0.8
const OPEN_TIME := 3.0
## Live gravity wells and crumbling tiles (Projectile and the walk check ask every frame: no group scan).
static var _wells: Array[Hazard] = []
static var _crumbles: Array[Hazard] = []
## FP-13a crumbling ground: seconds open per cycle; "solid" | "warn" | "open"; where a fallen player comes
## back up (global; INF = the rim nearest to where they fell); falls so far (tests, region drivers).
var open_time := OPEN_TIME
var crumble_state := "solid"
var return_point := Vector3.INF
var falls := 0
var _crumble_t := 0.0
var _slab: MeshInstance3D
## FP-14a heart vein: the swell before a beat (s), the beat's hit (× dps, fire), how far it throws the player (m),
## the mending between beats (part of max life per tick) and the veins' resting glow.
const VEIN_WARN := 0.8
const BEAT_MULT := 2.2
const VEIN_THROW := 3.0
const VEIN_MEND := 0.02
const VEIN_REST := 0.22
## FP-14a inversion: the telegraph before a fold (s) and how far short of a wall a folded player stops (m).
const FOLD_WARN := 1.0
const FOLD_CLEAR := 0.6
## FP-14a: beats so far, the player hits they made, the life they mended (tests, region drivers); folds so far
## and the times they turned the player over.
var beats := 0
var beat_hits := 0
var mended := 0.0
var folds := 0
var player_folds := 0
var _beat_t := 0.0
var _fold_t := 0.0
var _veins: MeshInstance3D
var _cracks: MeshInstance3D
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
	elif kind == "gravity_well":  # motes spiral in towards the eye
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 1.1, 14.0, 70.0)))
		_embers.lifetime = 1.8
		_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_embers.emission_ring_axis = Vector3.UP
		_embers.emission_ring_radius = size.x * 0.48
		_embers.emission_ring_inner_radius = size.x * 0.3
		_embers.emission_ring_height = 0.6
		_embers.position.y = 0.5
		_embers.spread = 0.0
		_embers.initial_velocity_min = 0.0
		_embers.initial_velocity_max = 0.1
		_embers.radial_accel_min = -flow * 1.4
		_embers.radial_accel_max = -flow * 0.9
		_embers.tangential_accel_min = flow * 1.2
		_embers.tangential_accel_max = flow * 1.8
		mote = 0.16
	elif kind == "crumble":  # grit falls into the open void
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 0.7, 8.0, 40.0)))
		_embers.lifetime = 1.2
		_embers.emitting = false
		_embers.position.y = 0.2
		_embers.spread = 30.0
		_embers.initial_velocity_min = 0.1
		_embers.initial_velocity_max = 0.4
		mote = 0.12
	elif kind == "heart_vein":  # ash-sparks rise off the vein
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 0.6, 8.0, 40.0)))
		_embers.lifetime = 1.8
		_embers.emission_box_extents = Vector3(size.x * 0.36, 0.05, (size.x if circle else size.y) * 0.36)
		_embers.initial_velocity_min = 0.2
		_embers.initial_velocity_max = 0.6
		mote = 0.08
	elif kind == "inversion":  # dark motes fall upwards
		_embers.amount = Vfx.amount(int(clampf(size.x * size.y * 0.7, 10.0, 50.0)))
		_embers.lifetime = 2.6
		_embers.emission_box_extents = Vector3(size.x * 0.4, 0.05, (size.x if circle else size.y) * 0.4)
		_embers.spread = 5.0
		_embers.initial_velocity_min = 0.1
		_embers.initial_velocity_max = 0.3
		mote = 0.1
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
	if kind == "gravity_well":
		_build_swirl()
		_wells.append(self)
		tree_exiting.connect(func(): _wells.erase(self))
	if kind == "crumble":
		_build_crumble()
		_crumble_t = period - fposmod(phase, period)
		_crumbles.append(self)
		tree_exiting.connect(func(): _crumbles.erase(self))
	if kind == "heart_vein":
		_build_veins()
		_beat_t = period - fposmod(phase, period)
	if kind == "inversion":
		_build_mirror()
		_fold_t = period - fposmod(phase, period)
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
	if kind == "crumble":
		if active:
			crumble_step(delta)
		return
	if kind == "heart_vein":
		if active and area != null:
			vein_step(delta)
		return
	if kind == "inversion":
		if active and area != null:
			fold_step(delta)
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
	if kind == "gravity_well":  # FP-13a: the pull grows towards the eye
		return inward.normalized() * flow * well_strength(inward.length())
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
		elif b == area.player and kind == "gravity_well" and LegendaryEffects.well_fast(area.player.combatant):
			moved = flow_at(b.global_position)  # FP-13h Architect's Plumb: in the well, but not pulled
		else:
			moved = carry(b, delta)
		if kind == "gravity_well":
			if soak and b == area.player:
				crush(area.player)
			continue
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


# ----------------------------------------------------------------- FP-13a gravity wells
## The pull's factor (× flow) at `dist` m from the eye: WELL_EDGE at the rim, rising to WELL_EYE at the eye.
func well_strength(dist: float) -> float:
	var r := maxf(size.x * 0.5, 0.01)
	return lerpf(WELL_EYE, WELL_EDGE, clampf(dist / r, 0.0, 1.0))


## The crushing core: the player inside CORE of the radius takes dps × TICK chaos damage (less their chaos
## resistance). Returns true when it bit.
func crush(p: Node3D) -> bool:
	var c: Combatant = p.get("combatant")
	if c == null or c.dead or c.invulnerable:
		return false
	var d := p.global_position - global_position
	d.y = 0.0
	if d.length() > size.x * 0.5 * CORE:
		return false
	c.apply_damage(dps * TICK * DamageService.resist_mult(c.stats.get_stat("res_chaos")) * c.damage_taken_mult("chaos"),
		"chaos", null)
	return true


## A projectile's new direction after `delta` s at `pos` (global) flying `dir` at `speed`: every active gravity
## well it is inside bends it towards that well's eye (PROJECTILE_BEND × flow m/s², stronger near the eye).
static func bend(pos: Vector3, dir: Vector3, speed: float, delta: float) -> Vector3:
	if _wells.is_empty() or speed <= 0.0:
		return dir
	var v := dir * speed
	var bent := false
	for h in _wells:
		if not is_instance_valid(h) or not h.active or not h.is_inside_tree() or not h.covers(pos):
			continue
		var inward := h.global_position - pos
		inward.y = 0.0
		if inward.length() < 0.2:
			continue
		v += inward.normalized() * PROJECTILE_BEND * h.flow * h.well_strength(inward.length()) * delta
		bent = true
	if not bent or v.length() < 0.001:
		return dir
	return v.normalized()


## The gravity well's swirl: two rings of streaks round the eye that turn fast, the inner one faster.
func _build_swirl() -> void:
	_dial = Node3D.new()
	_dial.name = "Swirl"
	_dial.position.y = 0.06
	add_child(_dial)
	var r := size.x * 0.5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.9, 0.45, 1.0, 0.55)
	for ring in 2:
		var holder := Node3D.new()
		_dial.add_child(holder)
		var rr := r * (0.78 if ring == 0 else 0.42)
		var streak := BoxMesh.new()
		streak.size = Vector3(0.07, 0.01, minf(1.2, rr * 0.7))
		streak.material = m
		for k in 6:
			var mi := MeshInstance3D.new()
			mi.mesh = streak
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := TAU * k / 6.0 + ring * 0.5
			mi.position = Vector3(cos(a), 0, sin(a)) * rr
			mi.rotation.y = -a + 0.35  # leaning in: a spiral, not a ring
			holder.add_child(mi)
		var tw := holder.create_tween().set_loops()
		tw.tween_property(holder, "rotation:y", TAU, 5.0 if ring == 0 else 2.6).from(0.0)
	var eye := MeshInstance3D.new()
	eye.name = "Eye"
	var sm := SphereMesh.new()
	sm.radius = clampf(r * 0.12, 0.15, 0.4)
	sm.height = sm.radius * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	eye.mesh = sm
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(0.02, 0.0, 0.04)
	eye.material_override = em
	eye.position.y = 0.9
	eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dial.add_child(eye)


# ----------------------------------------------------------------- FP-13a crumbling ground
## The tile: a slab of void rock over the ground with crack lines (lit during the telegraph); the generic
## glow disc is the void under it, shown while the tile is open.
func _build_crumble() -> void:
	_glow.visible = false
	var tile_w := size.x
	var tile_d := size.x if circle else size.y
	_slab = MeshInstance3D.new()
	_slab.name = "Slab"
	if circle:
		var cyl := CylinderMesh.new()
		cyl.top_radius = tile_w * 0.5
		cyl.bottom_radius = tile_w * 0.5 * 0.96
		cyl.height = 0.08
		cyl.radial_segments = 20
		cyl.rings = 1
		_slab.mesh = cyl
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(tile_w, 0.08, tile_d)
		_slab.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.1, 0.085, 0.13)
	sm.roughness = 0.85
	_slab.material_override = sm
	_slab.position.y = 0.04
	add_child(_slab)
	_cracks = MeshInstance3D.new()
	_cracks.name = "Cracks"
	var im := ImmediateMesh.new()
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cm.albedo_color = Color(1.0, 0.3, 0.9, 0.18)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, cm)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(tile_w, tile_d)) + 13
	for k in 7:  # crack lines from near the centre out to the rim, a little jagged
		var a := TAU * k / 7.0 + rng.randf_range(-0.3, 0.3)
		var p := Vector3(cos(a), 0, sin(a)) * 0.15
		for seg in 3:
			a += rng.randf_range(-0.45, 0.45)
			var q := p + Vector3(cos(a), 0, sin(a)) * minf(tile_w, tile_d) * 0.16
			var side := Vector3(-sin(a), 0, cos(a)) * 0.045
			for v: Vector3 in [p - side, p + side, q + side, p - side, q + side, q - side]:
				im.surface_add_vertex(v + Vector3(0, 0.09, 0))
			p = q
	im.surface_end()
	_cracks.mesh = im
	_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cracks)
	_light.light_energy = 0.0


## True while the tile's collapse is telegraphed (its cracks glow).
func crumble_warning() -> bool:
	return kind == "crumble" and crumble_state == "warn"


## True while the tile is open over the void.
func is_open() -> bool:
	return kind == "crumble" and active and crumble_state == "open"


## True when `pos` (global) is over open void (an open crumbling tile): a walk check for brains and tools.
static func void_at(pos: Vector3) -> bool:
	for h in _crumbles:
		if is_instance_valid(h) and h.is_inside_tree() and h.is_open() and h.covers(pos):
			return true
	return false


## One physics step of crumbling ground: solid → warn (CRUMBLE_WARN s) → open (`open_time` s) → solid. While
## open, the player standing on it falls.
func crumble_step(delta: float) -> void:
	_crumble_t -= delta
	if crumble_state == "solid" and _crumble_t <= CRUMBLE_WARN:
		_set_crumble("warn")
	if crumble_state == "warn":
		var k := clampf(1.0 - _crumble_t / CRUMBLE_WARN, 0.0, 1.0)
		(_cracks.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.18 + 0.8 * k
		_light.light_energy = 2.2 * k
		_slab.position.x = sin(_crumble_t * 70.0) * 0.03 * k  # it shudders
		if _crumble_t <= 0.0:
			_set_crumble("open")
			_crumble_t = open_time
	elif crumble_state == "open":
		if _crumble_t <= 0.0:
			_set_crumble("solid")
			_crumble_t = period
	if crumble_state == "open" and area != null and area.player != null:
		fall_check(area.player)


func _set_crumble(st: String) -> void:
	crumble_state = st
	if _slab == null:
		return
	var cm := _cracks.mesh.surface_get_material(0) as StandardMaterial3D
	_slab.position.x = 0.0
	match st:
		"solid":
			_slab.visible = true
			_cracks.visible = true
			_glow.visible = false
			_embers.emitting = false
			cm.albedo_color.a = 0.18
			_light.light_energy = 0.0
			if is_inside_tree():
				_slab.scale = Vector3(0.6, 1, 0.6)
				_slab.create_tween().tween_property(_slab, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)
		"warn":
			if is_inside_tree():
				Sfx.play("telegraph", global_position, -8.0)
		"open":
			_slab.visible = false
			_cracks.visible = false
			_glow.visible = true
			_embers.emitting = true
			_light.light_energy = 1.2
			if is_inside_tree():
				Sfx.play("slam", global_position, -6.0)
				Vfx.flash(get_parent(), global_position + Vector3(0, 0.3, 0), maxf(size.x, size.y) * 0.45,
					Color(0.8, 0.3, 1.0, 0.5), 0.35)


## The player on the open void falls: FALL_DAMAGE of their life (physical; not while invulnerable) and they
## come back up just beyond the rim. Returns true when they fell.
func fall_check(p: Node3D) -> bool:
	if not is_open() or not covers(p.global_position):
		return false
	var c: Combatant = p.get("combatant")
	if c == null or c.dead:
		return false
	falls += 1
	var to := rim_point(p.global_position)
	if not c.invulnerable:
		c.apply_damage(c.max_life() * FALL_DAMAGE, "physical", null)
	p.global_position = to
	if p is CharacterBody3D:
		(p as CharacterBody3D).velocity = Vector3.ZERO
	if is_inside_tree():
		Vfx.ring(get_parent(), to + Vector3(0, 0.1, 0), 1.2, Color(0.8, 0.35, 1.0), 0.4)
		EventBus.message.emit("You fall through the void.", Color(0.85, 0.6, 1.0))
	return true


## Where a body that fell at `pos` comes back up (global): RIM_MARGIN beyond the tile's rim, on the side
## towards `return_point` when one is set, else the side nearest to `pos`.
func rim_point(pos: Vector3) -> Vector3:
	var l := to_local(return_point if return_point != Vector3.INF else pos)
	l.y = 0.0
	var out := Vector3.ZERO
	if circle:
		var d := l.normalized() if l.length() > 0.05 else Vector3(0, 0, 1)
		out = d * (size.x * 0.5 + RIM_MARGIN)
	else:
		var hx := size.x * 0.5
		var hz := size.y * 0.5
		if return_point != Vector3.INF:  # leave on the side the point lies beyond, level with where they fell
			var lp := to_local(pos)
			if absf(l.x) / hx >= absf(l.z) / hz:
				out = Vector3((1.0 if l.x >= 0.0 else -1.0) * (hx + RIM_MARGIN), 0, clampf(lp.z, -hz, hz))
			else:
				out = Vector3(clampf(lp.x, -hx, hx), 0, (1.0 if l.z >= 0.0 else -1.0) * (hz + RIM_MARGIN))
		elif hx - absf(l.x) <= hz - absf(l.z):  # the nearest side
			out = Vector3((1.0 if l.x >= 0.0 else -1.0) * (hx + RIM_MARGIN), 0, l.z)
		else:
			out = Vector3(l.x, 0, (1.0 if l.z >= 0.0 else -1.0) * (hz + RIM_MARGIN))
	var g := to_global(out)
	g.y = global_position.y + 0.05
	return g


# ----------------------------------------------------------------- FP-14a heart veins
## The vein: a branching stain of ash-blood under the ground's skin (an additive line mesh that swells and
## brightens before every beat).
func _build_veins() -> void:
	_veins = MeshInstance3D.new()
	_veins.name = "Veins"
	var im := ImmediateMesh.new()
	var vm := StandardMaterial3D.new()
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	vm.albedo_color = Color(1.0, 0.28, 0.08, VEIN_REST)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, vm)
	var hx := size.x * 0.5
	var hz := (size.x if circle else size.y) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(hx, hz)) + 41
	var branches: Array = []  # [start, angle, width, segments]
	for k in 5:
		branches.append([Vector3.ZERO, TAU * k / 5.0 + rng.randf_range(-0.35, 0.35), 0.16, 4])
	while not branches.is_empty():
		var b: Array = branches.pop_back()
		var p: Vector3 = b[0]
		var a: float = b[1]
		var w: float = b[2]
		for seg in int(b[3]):
			a += rng.randf_range(-0.5, 0.5)
			var q := p + Vector3(cos(a), 0, sin(a)) * minf(hx, hz) * 0.24
			q.x = clampf(q.x, -hx * 0.95, hx * 0.95)
			q.z = clampf(q.z, -hz * 0.95, hz * 0.95)
			var side := Vector3(-sin(a), 0, cos(a)) * w * 0.5
			var side2 := side * 0.7
			for v: Vector3 in [p - side, p + side, q + side2, p - side, q + side2, q - side2]:
				im.surface_add_vertex(v + Vector3(0, 0.05, 0))
			if w > 0.08 and rng.randf() < 0.45:  # a thinner branch splits off
				branches.append([q, a + rng.randf_range(0.6, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0), w * 0.6, 2])
			p = q
			w *= 0.82
	im.surface_end()
	_veins.mesh = im
	_veins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_veins)


## True while the vein swells towards its next beat.
func vein_warning() -> bool:
	return kind == "heart_vein" and active and _beat_t <= VEIN_WARN


## One physics step of a heart vein: counts down, swells for VEIN_WARN s, beats; between beats it mends every tick.
func vein_step(delta: float) -> void:
	var was_warning := _beat_t <= VEIN_WARN
	_beat_t -= delta
	var k := clampf(1.0 - _beat_t / VEIN_WARN, 0.0, 1.0) if _beat_t <= VEIN_WARN else 0.0
	if _veins != null:
		(_veins.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = VEIN_REST + 0.75 * k
		_veins.scale = Vector3(1.0 + 0.08 * k, 1.0, 1.0 + 0.08 * k)
	if _light != null:
		_light.light_energy = LOOKS["heart_vein"]["energy"] + 2.4 * k
	if not was_warning and _beat_t <= VEIN_WARN and is_inside_tree():
		Sfx.play("telegraph", global_position, -9.0)
	if _beat_t <= 0.0:
		_beat_t += period
		beat()
	_t -= delta
	if _t <= 0.0:
		_t = TICK
		if not vein_warning():
			mend_all()


## Between beats: the player and every ordinary enemy on the vein heal VEIN_MEND of their life. Returns how many
## it mended.
func mend_all() -> int:
	var n := 0
	for b in _bodies():
		if not covers(b.global_position):
			continue
		var c: Combatant = b.get("combatant")
		if c == null or c.life >= c.max_life():
			continue
		var before := c.life
		c.heal(c.max_life() * VEIN_MEND)
		mended += c.life - before
		n += 1
	return n


## The beat: the vein throbs; the player standing on it takes BEAT_MULT × dps fire damage (less their fire
## resistance; nothing while invulnerable) and is thrown off it. Returns true when the player was hit.
func beat() -> bool:
	beats += 1
	if is_inside_tree():
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.3, 0), maxf(size.x, size.y) * 0.45,
			Color(1.0, 0.3, 0.1, 0.55), 0.3)
		Sfx.play("slam", global_position, -8.0)
	if area == null or area.player == null:
		return false
	var p := area.player
	var c := p.combatant
	if c == null or c.dead or not covers(p.global_position):
		return false
	if not c.invulnerable:
		c.apply_damage(dps * BEAT_MULT * DamageService.resist_mult(c.stats.get_stat("res_fire")) * c.damage_taken_mult("fire"),
			"fire", null)
	throw_off(p)
	beat_hits += 1
	return true


## The way a beat throws a body standing at `pos` (global, flat, unit): towards `return_point` when one is set
## (an arena's heartwall throws inward), else straight out from the vein's centre.
func throw_dir(pos: Vector3) -> Vector3:
	var d := (return_point - global_position) if return_point != Vector3.INF else (pos - global_position)
	d.y = 0.0
	if d.length() < 0.05:
		d = -global_transform.basis.z
		d.y = 0.0
	return d.normalized()


## Throws `p` VEIN_THROW m along `throw_dir` (walls stop a body).
func throw_off(p: Node3D) -> void:
	var v := throw_dir(p.global_position) * VEIN_THROW
	if p is CharacterBody3D and p.is_inside_tree():
		(p as CharacterBody3D).move_and_collide(v)
		(p as CharacterBody3D).velocity = Vector3.ZERO
	else:
		p.global_position += v


# ----------------------------------------------------------------- FP-14a inversions
## The inversion: a pale rim, and slivers of stone hanging upside down over it that turn against each other.
func _build_mirror() -> void:
	_dial = Node3D.new()
	_dial.name = "Mirror"
	_dial.position.y = 0.05
	add_child(_dial)
	var r := (size.x if circle else minf(size.x, size.y)) * 0.5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.92, 0.7, 0.35)
	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(r * 0.9 - 0.08, 0.1)
	tm.outer_radius = r * 0.9
	tm.rings = 28
	tm.ring_segments = 4
	rim.mesh = tm
	rim.scale = Vector3(1, 0.05, 1)
	rim.material_override = m
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dial.add_child(rim)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.16, 0.14, 0.13)
	sm.emission_enabled = true
	sm.emission = Color(0.6, 0.55, 0.4)
	sm.emission_energy_multiplier = 0.4
	var sliver := PrismMesh.new()
	sliver.size = Vector3(0.22, 0.6, 0.14)
	sliver.material = sm
	for ring in 2:
		var holder := Node3D.new()
		_dial.add_child(holder)
		var rr := r * (0.62 if ring == 0 else 0.3)
		for k in 6:
			var mi := MeshInstance3D.new()
			mi.mesh = sliver
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var a := TAU * k / 6.0 + ring * 0.5
			mi.position = Vector3(cos(a) * rr, 1.6 + 0.25 * ring + 0.15 * sin(a * 3.0), sin(a) * rr)
			mi.rotation = Vector3(PI, a, 0.2)  # point down: the ground hangs from the sky here
			holder.add_child(mi)
		var tw := holder.create_tween().set_loops()
		tw.tween_property(holder, "rotation:y", TAU if ring == 0 else -TAU, 14.0 if ring == 0 else 9.0).from(0.0)


## True while the inversion gathers to fold.
func fold_warning() -> bool:
	return kind == "inversion" and active and _fold_t <= FOLD_WARN


## One physics step of an inversion: counts down, telegraphs for FOLD_WARN s (the rim tightens and brightens),
## then folds.
func fold_step(delta: float) -> void:
	var was_warning := _fold_t <= FOLD_WARN
	_fold_t -= delta
	var k := clampf(1.0 - _fold_t / FOLD_WARN, 0.0, 1.0) if _fold_t <= FOLD_WARN else 0.0
	if _dial != null:
		var rim := _dial.get_node_or_null("Rim") as MeshInstance3D
		if rim != null:
			(rim.material_override as StandardMaterial3D).albedo_color.a = 0.35 + 0.6 * k
			rim.scale = Vector3(1.0 - 0.2 * k, 0.05, 1.0 - 0.2 * k)
	if _light != null:
		_light.light_energy = LOOKS["inversion"]["energy"] + 2.0 * k
	if not was_warning and _fold_t <= FOLD_WARN and is_inside_tree():
		Sfx.play("telegraph", global_position, -9.0)
	if _fold_t <= 0.0:
		_fold_t += period
		fold()


## The fold: every projectile inside comes out at its mirror point flying the other way, and the player inside
## comes out at theirs. Returns true when the player was turned over.
func fold() -> bool:
	folds += 1
	if is_inside_tree():
		Vfx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), maxf(size.x, size.y) * 0.5, Color(1.0, 0.92, 0.7), 0.4)
		Sfx.play("cold", global_position, -8.0)
		for n in get_tree().get_nodes_in_group("projectile"):
			var pr := n as Projectile
			if pr == null or not pr.is_inside_tree() or not covers(pr.global_position):
				continue
			pr.global_position = mirror_point(pr.global_position, false)
			pr.direction = -pr.direction
			pr.look_at(pr.global_position + pr.direction, Vector3.UP)
	if area == null or area.player == null:
		return false
	var p := area.player
	if p.combatant == null or p.combatant.dead or not covers(p.global_position):
		return false
	p.global_position = mirror_point(p.global_position)
	p.velocity = Vector3.ZERO
	player_folds += 1
	if is_inside_tree():
		Vfx.ring(get_parent(), p.global_position + Vector3(0, 0.1, 0), 1.0, Color(1.0, 0.92, 0.7), 0.35)
		EventBus.message.emit("The world turns inside out.", Color(1.0, 0.92, 0.72))
	return true


## Where something at `pos` (global) comes out of a fold: its mirror point through the centre, at its own height.
## With `safe`, a wall between the centre and that point stops it FOLD_CLEAR m short of the wall.
func mirror_point(pos: Vector3, safe: bool = true) -> Vector3:
	var c := global_position
	var m := Vector3(2.0 * c.x - pos.x, pos.y, 2.0 * c.z - pos.z)
	if not safe or not is_inside_tree():
		return m
	var from := Vector3(c.x, pos.y + 0.6, c.z)
	var to := Vector3(m.x, pos.y + 0.6, m.z)
	if from.distance_to(to) < 0.05:
		return m
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if hit.is_empty():
		return m
	var hp: Vector3 = hit["position"]
	var back := (to - from).normalized()
	var stop := Vector3(hp.x, pos.y, hp.z) - back * FOLD_CLEAR
	return stop if (stop - from).dot(back) > 0.0 else Vector3(c.x, pos.y, c.z)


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
	if kind == "crumble":  # FP-13a: a rift anchor holds the ground: it stays (or comes back) solid
		if crumble_state != "solid":
			_set_crumble("solid")
		if _cracks != null:
			_cracks.visible = false
		if not instant and is_inside_tree():
			Vfx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), maxf(size.x, size.y) * 0.5,
				Color(0.55, 0.75, 1.0), 0.6)
		return
	if _ring != null:
		_ring.visible = false
	if _dial != null:
		_dial.visible = false
	if _veins != null:  # FP-14a: a clamped vein goes still and dark
		_veins.visible = false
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
	elif kind in TIME_KINDS or kind == "gravity_well" or kind == "inversion":  # time runs on, space mends: a pale ripple
		Vfx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), maxf(size.x, size.y) * 0.5,
			Color(0.75, 0.72, 1.0), 0.6)
	elif kind == "sandstorm" or kind == "heat_vent":
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.4, 0), maxf(size.x, size.y) * 0.35,
			Color(0.9, 0.75, 0.5, 0.4), 0.5)
	elif kind == "heart_vein":  # FP-14a: the vein falls still: a last grey breath of ash
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.3, 0), maxf(size.x, size.y) * 0.4,
			Color(0.7, 0.62, 0.55, 0.4), 0.5)
	elif kind == "blight":
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.4, 0), maxf(size.x, size.y) * 0.5,
			Color(1.0, 0.85, 0.5, 0.6), 0.5)


func _on_world_changed(f: String, on: bool) -> void:
	if on and f == off_flag and active:
		extinguish()
