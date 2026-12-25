@tool
class_name LayoutHazard
extends LayoutNode
## VS-01s: burning ground (Hazard). Round (`size.x` = diameter) or a rectangle turned by the node's
## Y rotation. Damage scales with the area level; `off_flag` puts it out for good.

@export var circle := true:
	set(v):
		circle = v
		refresh_preview()
@export var size := Vector2(4, 4):
	set(v):
		size = v
		refresh_preview()
@export var off_flag := ""
## FP-09c: burn (ember ground) | blight (Bloodwood spore ground: poison + Blight stacks)
## FP-10: current (flowing water: carries bodies along the node's forward axis, −Z) | whirlpool (drags
## bodies to its centre). Water does no damage but soaks (Wet); a sluice switch (`off_flag`) stills it.
## FP-11a: sandstorm (driven sand: pushes along −Z at `flow`, Sand-Blinds) | heat_vent (erupts every
## `period` s after a telegraph; `phase` offsets it so a row of vents takes turns).
## FP-12a: time_slow (stilled time: Time-Slows bodies and slows projectiles inside; no damage).
## FP-13a: gravity_well (pulls bodies to its eye at `flow` m/s, harder near it; crushes the player in its
## core; bends projectiles) | crumble (unstable ground: solid `period` s, a telegraph, open over the void for
## `open_time` s; the player on it falls and comes back up at the rim; `phase` offsets it).
## FP-14a: heart_vein (beats every `period` s after a swell: fire and a throw off the vein; mends between beats;
## `phase` offsets it) | inversion (folds every `period` s after a telegraph: the player and projectiles inside come
## out at their mirror point through the centre; `phase` offsets it).
@export_enum("burn", "blight", "current", "whirlpool", "sandstorm", "heat_vent", "time_slow", "gravity_well",
	"crumble", "heart_vein", "inversion") var kind := "burn":
	set(v):
		kind = v
		refresh_preview()
## FP-10: m/s for the water kinds (current: downstream speed; whirlpool: pull, negative throws out).
@export var flow := 3.0:
	set(v):
		flow = v
		refresh_preview()


## FP-11a: heat vent beat (s between eruptions) and offset (s). FP-13a: crumbling ground's solid time (s,
## telegraph included) and offset (s).
@export var period := 4.0
@export var phase := 0.0
## FP-13a: crumbling ground's seconds open over the void.
@export var open_time := Hazard.OPEN_TIME


func apply(area: AreaBase) -> Hazard:
	var h := area.hazard(area.to_local(global_position), size, circle, off_flag, rotation.y, kind,
		flow if kind in Hazard.PUSH_KINDS else NAN)
	if kind == "heat_vent":
		h.period = period
		h.phase = phase
		h._vent_t = period - fposmod(phase, period)
	elif kind == "crumble":
		h.period = period
		h.phase = phase
		h.open_time = open_time
		h._crumble_t = period - fposmod(phase, period)
	elif kind == "heart_vein":
		h.period = period
		h.phase = phase
		h._beat_t = period - fposmod(phase, period)
	elif kind == "inversion":
		h.period = period
		h.phase = phase
		h._fold_t = period - fposmod(phase, period)
	return h


func _build_preview(root: Node3D) -> void:
	var col := Color(0.4, 0.75, 0.2, 0.4) if kind == "blight" else Color(1.0, 0.35, 0.1, 0.4)
	if kind in Hazard.WATER_KINDS:
		col = Color(0.25, 0.65, 0.95, 0.4)
	elif kind == "sandstorm":
		col = Color(0.85, 0.65, 0.35, 0.4)
	elif kind == "time_slow":
		col = Color(0.6, 0.55, 1.0, 0.4)
	elif kind == "gravity_well":
		col = Color(0.75, 0.3, 1.0, 0.4)
	elif kind == "crumble":
		col = Color(0.15, 0.05, 0.25, 0.6)
	elif kind == "heart_vein":
		col = Color(0.9, 0.2, 0.08, 0.45)
	elif kind == "inversion":
		col = Color(0.95, 0.9, 0.7, 0.35)
	if circle:
		LayoutNode.preview_disc(root, size.x * 0.5, col)
	else:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = size
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = col
		mi.material_override = m
		mi.position.y = 0.05
		root.add_child(mi)
	if kind == "current" or kind == "sandstorm":  # an arrow downstream (forward, −Z)
		var arrow := MeshInstance3D.new()
		var pm2 := PrismMesh.new()
		pm2.size = Vector3(1.2, 1.6, 0.1)
		arrow.mesh = pm2
		arrow.rotation.x = -PI / 2.0
		arrow.position = Vector3(0, 0.15, -0.3)
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.albedo_color = Color(0.6, 0.9, 1.0)
		arrow.material_override = am
		root.add_child(arrow)
	var names := {"blight": "spore ground", "current": "current %.1f m/s" % flow, "whirlpool": "whirlpool %.1f m/s" % flow,
		"sandstorm": "sandstorm %.1f m/s" % flow, "heat_vent": "heat vent every %.1f s" % period, "time_slow": "stilled time",
		"gravity_well": "gravity well %.1f m/s" % flow, "crumble": "crumbling ground %.1f s / %.1f s open" % [period, open_time],
		"heart_vein": "heart vein, beats every %.1f s" % period, "inversion": "inversion, folds every %.1f s" % period}
	LayoutNode.preview_label(root, str(names.get(kind, "burning ground")) + (" (off: %s)" % off_flag if off_flag != "" else ""),
		Color(1.0, 0.5, 0.2), 1.2)
