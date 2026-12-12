class_name IsoCameraRig
extends Node3D
## Isometric-looking perspective camera: fixed yaw, smooth follow, clamped zoom,
## fades occluders between camera and player (group "occluder").

@export var pitch_deg := -55.0
@export var yaw_deg := 45.0
@export var distance := 17.0
@export var min_distance := 10.0
@export var max_distance := 24.0
@export var follow_speed := 8.0

var target: Node3D
var camera: Camera3D
var _faded: Dictionary = {}
var _occl_timer := 0.0
var shake := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.5
	camera.far = 200.0
	add_child(camera)
	camera.current = true
	_apply()


func _apply() -> void:
	var dir := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(pitch_deg)).rotated(Vector3.UP, deg_to_rad(yaw_deg))
	camera.position = dir * distance
	camera.look_at(global_position, Vector3.UP)


func snap() -> void:
	if target != null:
		global_position = target.global_position + Vector3(0, 1.0, 0)
	_apply()


## Zoom step per mouse-wheel notch.
const ZOOM_STEP := 1.2


## Sets the camera distance (clamped); used by mouse wheel and the settings menu (Day 17).
func set_distance(d: float) -> void:
	distance = clampf(d, min_distance, max_distance)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_distance(distance - ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_distance(distance + ZOOM_STEP)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var goal := target.global_position + Vector3(0, 1.0, 0)
	global_position = global_position.lerp(goal, clamp(follow_speed * delta, 0.0, 1.0))
	_apply()
	if shake > 0.0:
		shake = max(0.0, shake - delta * 2.5)
		camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.25
	_occl_timer -= delta
	if _occl_timer <= 0.0:
		_occl_timer = 0.12
		_update_occlusion()


func add_shake(amount: float) -> void:
	shake = min(1.5, shake + amount * Settings.shake_scale())


## Movement basis projected on the ground plane.
func ground_basis() -> Array:
	var fwd := -camera.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := camera.global_transform.basis.x
	right.y = 0.0
	return [fwd, right.normalized()]


func mouse_ground_point(height: float = 0.0) -> Vector3:
	var vp := get_viewport()
	var mp := vp.get_mouse_position()
	var from := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	var plane := Plane(Vector3.UP, height)
	var hit = plane.intersects_ray(from, dir)
	return hit if hit != null else global_position


const OCCLUSION_HEIGHTS := [0.15, 1.2, 2.1]


func _update_occlusion() -> void:
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var now := {}
	# VS-01f: rays to the feet, the chest and the head – a tall wall right in front of the player hides
	# the body while a single chest-high ray already clears its top.
	for h in OCCLUSION_HEIGHTS:
		var to := target.global_position + Vector3(0, h, 0)
		var exclude: Array[RID] = []
		for i in 4:
			var q := PhysicsRayQueryParameters3D.create(from, to, 1)
			q.exclude = exclude
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				break
			var col: Object = hit["collider"]
			exclude.append(hit["rid"])
			var holder: Node = col
			while holder != null and not holder.is_in_group("occluder"):
				holder = holder.get_parent()
			if holder != null:
				now[holder] = true
	for n in now:
		if not _faded.has(n):
			_set_alpha(n, 0.25)
	for n in _faded.keys():
		if not now.has(n) and is_instance_valid(n):
			_set_alpha(n, 0.0)
	_faded = now


## Fades an occluder to `opacity` (0 = back to normal). The Compatibility renderer ignores
## GeometryInstance3D.transparency, so (VS-01f) each surface gets a cached alpha-blended copy of its
## material instead; restoring clears the surface overrides again.
func _set_alpha(n: Node, opacity: float) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, faded_material(mi.mesh.surface_get_material(i), opacity)
				if opacity > 0.0 else null)


static var _fade_cache := {}


## An alpha-blended copy of `m` at `opacity` (cached per material and opacity; null for non-standard materials).
static func faded_material(m: Material, opacity: float) -> Material:
	var base := m as BaseMaterial3D
	if base == null:
		return null
	var key := [base.get_instance_id(), snappedf(opacity, 0.01)]
	if not _fade_cache.has(key):
		var f := base.duplicate() as BaseMaterial3D
		f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		f.albedo_color.a = opacity
		f.shadow_to_opacity = false
		_fade_cache[key] = f
	return _fade_cache[key]
