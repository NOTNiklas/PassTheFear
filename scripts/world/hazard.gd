class_name Hazard
extends Node3D
## VS-01s: burning ground (the ember pit in the mines, the keep's arena edge). A glowing disc or
## rectangle; the player standing in it burns (status "burn", refreshed every tick while inside).
## Damage per second grows with the area level. `off_flag` puts it out for good (a lever that floods
## the pit). Only the player is hurt: enemies are made for the place.
## FP-09c: `kind` "blight" is the Bloodwood's spore ground – a green-black stain with drifting spores
## that poisons (chaos damage over time) and adds a Blight stack every second; a cleansing lantern
## (`off_flag`) withers it.

const TICK := 0.5

var size := Vector2(4, 4)  # x/z extent; a circle when `circle` is set (size.x = diameter)
var circle := true
var dps := 6.0
var off_flag := ""
var kind := "burn"  # burn | blight
var active := true
## FP-09c: > 0 = a temporary hazard (a sporebloat's death cloud) that withers after this many seconds.
var lifetime := -1.0
var area: AreaBase
var _t := 0.0
var _blight_t := 0.0
const BLIGHT_EVERY := 1.0
const LOOKS := {
	"burn": {"glow": Color(1.0, 0.35, 0.08, 0.32), "light": Color(1.0, 0.45, 0.15), "energy": 1.2,
		"mote": Color(1.0, 0.55, 0.15), "rise": 0.6, "blend_add": true},
	"blight": {"glow": Color(0.16, 0.3, 0.05, 0.55), "light": Color(0.45, 0.85, 0.3), "energy": 0.7,
		"mote": Color(0.55, 0.85, 0.3), "rise": 0.25, "blend_add": false},
}
var _glow: MeshInstance3D
var _light: OmniLight3D
var _embers: CPUParticles3D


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
	_embers.initial_velocity_min = 0.4
	_embers.initial_velocity_max = 1.2
	# Small quads and a scale near 1: the Compatibility renderer does not apply the particle scale to
	# billboards reliably, so the size lives in the mesh (VS-01d fix: embers drew as 1 m squares).
	_embers.scale_amount_min = 0.5
	_embers.scale_amount_max = 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.09)
	var em := Vfx.mat(look["mote"]).duplicate() as StandardMaterial3D
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = em
	_embers.mesh = qm
	add_child(_embers)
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


func extinguish(instant: bool = false) -> void:
	active = false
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
	if kind == "blight":
		Vfx.flash(get_parent(), global_position + Vector3(0, 0.4, 0), maxf(size.x, size.y) * 0.5,
			Color(1.0, 0.85, 0.5, 0.6), 0.5)


func _on_world_changed(f: String, on: bool) -> void:
	if on and f == off_flag and active:
		extinguish()
