class_name Telegraph
extends Node3D
## Readable ground warning for enemy and boss attacks (QA-03, documentation/art/TELEGRAPHS.md).
## shape: circle (radius) | ring (radius, inner_radius) | cone (radius, degrees) | line / rect (length, width).
## One shader-drawn quad (shaders/fx/telegraph.gdshader): soft anti-aliased edge, bright rim, a fill that
## sweeps out to the edge while the windup runs, a pulse that quickens towards impact and a short flash.
## Colour comes from `damage_type` (PALETTE); `ally` draws a dim green warning for the player's minions.
## When the fill completes (`duration` seconds), `resolved` fires once with every target inside – the
## timing is identical to the old mesh telegraph.

signal resolved(targets: Array)

const SHADER := preload("res://shaders/fx/telegraph.gdshader")
const SHAPES := ["circle", "ring", "cone", "line"]
const SHAPE_IDS := {"circle": 0, "ring": 1, "cone": 2, "line": 3}
## One hue per damage type, tuned for hazards (more saturated than the UI's damage colours).
const PALETTE := {
	"physical": Color(0.95, 0.2, 0.14),
	"fire": Color(1.0, 0.5, 0.1),
	"cold": Color(0.36, 0.76, 1.0),
	"lightning": Color(1.0, 0.9, 0.3),
	"chaos": Color(0.74, 0.36, 1.0),
	"ally": Color(0.38, 0.95, 0.56),
}
const MARGIN := 0.4  # quad border for the outer glow and contrast stroke
const FADE_IN := 0.12
const FLASH_TIME := 0.26

var shape := "circle"
var radius := 2.0
var inner_radius := -1.0  # ring: < 0 = half the radius
var degrees := 90.0
var length := 6.0
var width := 2.0
var duration := 0.8
var damage_type := ""
var ally := false
## Legacy tint (alpha ignored). Used only when no damage_type is given.
var color := Color(1.0, 0.25, 0.1, 0.5)
var target_group := "player_team"
var _t := 0.0
var _done := false
var _quad: MeshInstance3D
var _mat: ShaderMaterial


static func spawn(parent: Node, pos: Vector3, fwd: Vector3, p_shape: String, p_duration: float,
		params: Dictionary) -> Telegraph:
	var t := Telegraph.new()
	t.shape = p_shape
	t.duration = p_duration
	for k in params:
		t.set(k, params[k])
	parent.add_child(t)
	t.global_position = Vector3(pos.x, pos.y + 0.06, pos.z)
	if fwd.length_squared() > 0.001:
		t.rotation.y = atan2(fwd.x, fwd.z)
	return t


## The telegraph colour of a damage type (physical when unknown).
static func color_for(type: String) -> Color:
	return PALETTE.get(type, PALETTE["physical"])


func _ready() -> void:
	if shape == "rect":
		shape = "line"
	if not shape in SHAPES:
		push_warning("Telegraph: unknown shape %s, using circle" % shape)
		shape = "circle"
	if inner_radius < 0.0:
		inner_radius = radius * 0.5
	inner_radius = clampf(inner_radius, 0.0, radius - 0.05)
	_quad = MeshInstance3D.new()
	_quad.mesh = _build_quad()
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.render_priority = 1
	_mat.set_shader_parameter("shape", int(SHAPE_IDS[shape]))
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("inner_radius", inner_radius)
	_mat.set_shader_parameter("half_angle", deg_to_rad(clampf(degrees, 1.0, 359.0) * 0.5))
	_mat.set_shader_parameter("rect_length", length)
	_mat.set_shader_parameter("rect_width", width)
	_mat.set_shader_parameter("tint", tint())
	_mat.set_shader_parameter("intensity", 0.6 if ally else 1.0)
	_mat.set_shader_parameter("detail", Vfx.quality)
	_quad.material_override = _mat
	add_child(_quad)
	_update_material()


## The colour this telegraph draws in.
func tint() -> Color:
	if ally:
		return PALETTE["ally"]
	if damage_type != "":
		return color_for(damage_type)
	return Color(color.r, color.g, color.b, 1.0)


## Windup progress 0..1 (1 = the hit resolves).
func progress() -> float:
	return clampf(_t / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func material() -> ShaderMaterial:
	return _mat


func _process(delta: float) -> void:
	_t += delta
	_update_material()
	if _t >= duration and not _done:
		_done = true
		set_process(false)
		resolved.emit(targets_inside())
		_impact()


func _update_material() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("progress", progress())
	_mat.set_shader_parameter("age", _t)
	_mat.set_shader_parameter("fade", clampf(_t / FADE_IN, 0.0, 1.0) if Vfx.quality > 0 else 1.0)


## Impact: a short flash and swell, then a fade; the node frees itself.
func _impact() -> void:
	var ft := FLASH_TIME if Vfx.quality > 0 else 0.12
	_mat.set_shader_parameter("progress", 1.0)
	_mat.set_shader_parameter("fade", 1.0)
	_mat.set_shader_parameter("flash", 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("flash", v), 1.0, 0.0, ft)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("fade", v), 1.0, 0.0, ft + 0.08) \
		.set_delay(0.04).set_ease(Tween.EASE_IN)
	if Vfx.quality > 0:
		tw.tween_property(_quad, "scale", Vector3(1.05, 1.0, 1.05), ft).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(queue_free)


## Cancels the warning (attacker stunned or killed): a quick fade, no hit, `resolved` never fires.
func cancel() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	var from := float(_mat.get_shader_parameter("fade")) if _mat != null else 1.0
	var tw := create_tween()
	tw.tween_method(func(v: float): _mat.set_shader_parameter("fade", v), from, 0.0, 0.15)
	tw.tween_callback(queue_free)


func contains(p: Vector3, pad: float = 0.0) -> bool:
	var local := global_transform.affine_inverse() * p
	local.y = 0.0
	match shape:
		"circle":
			return local.length() <= radius + pad
		"ring":
			var r := local.length()
			return r <= radius + pad and r >= inner_radius - pad
		"cone":
			if local.length() > radius + pad:
				return false
			var ang := rad_to_deg(atan2(local.x, local.z))
			return abs(ang) <= degrees * 0.5 + 8.0
		"line":
			return local.z >= -pad and local.z <= length + pad and abs(local.x) <= width * 0.5 + pad
	return false


func targets_inside() -> Array:
	var out := []
	var extent := radius if shape != "line" else Vector2(length, width * 0.5).length()
	for hb in HitQuery.hurtboxes_in_radius(self, global_position, extent, Hurtbox.layer_for(target_group)):
		if contains(hb.actor.global_position, hb.radius):
			out.append(hb.actor)
	return out


## The quad that carries the shader: the shape's bounds plus MARGIN, in local XZ (+Z forward).
func _build_quad() -> PlaneMesh:
	var pm := PlaneMesh.new()
	if shape == "line":
		pm.size = Vector2(width + MARGIN * 2.0, length + MARGIN * 2.0)
		pm.center_offset = Vector3(0, 0, length * 0.5)
	elif shape == "cone" and degrees <= 180.0:
		var half := deg_to_rad(degrees * 0.5)
		var w := radius * sin(half) * 2.0
		pm.size = Vector2(w + MARGIN * 2.0, radius + MARGIN * 2.0)
		pm.center_offset = Vector3(0, 0, radius * 0.5)
	else:
		pm.size = Vector2.ONE * (radius + MARGIN) * 2.0
	return pm
