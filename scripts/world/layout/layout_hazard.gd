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
@export_enum("burn", "blight", "current", "whirlpool") var kind := "burn":
	set(v):
		kind = v
		refresh_preview()
## FP-10: m/s for the water kinds (current: downstream speed; whirlpool: pull, negative throws out).
@export var flow := 3.0:
	set(v):
		flow = v
		refresh_preview()


func apply(area: AreaBase) -> Hazard:
	return area.hazard(area.to_local(global_position), size, circle, off_flag, rotation.y, kind,
		flow if kind in Hazard.WATER_KINDS else NAN)


func _build_preview(root: Node3D) -> void:
	var col := Color(0.4, 0.75, 0.2, 0.4) if kind == "blight" else Color(1.0, 0.35, 0.1, 0.4)
	if kind in Hazard.WATER_KINDS:
		col = Color(0.25, 0.65, 0.95, 0.4)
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
	if kind == "current":  # an arrow downstream (forward, −Z)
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
	var names := {"blight": "spore ground", "current": "current %.1f m/s" % flow, "whirlpool": "whirlpool %.1f m/s" % flow}
	LayoutNode.preview_label(root, str(names.get(kind, "burning ground")) + (" (off: %s)" % off_flag if off_flag != "" else ""),
		Color(1.0, 0.5, 0.2), 1.2)
