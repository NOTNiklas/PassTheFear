class_name CharacterVisual
extends Node3D
## Wraps an imported character GLB: animation playback, facing, hit flash.
## Imported models face +Z; facing uses atan2(dir.x, dir.z).

const LOOPING := ["Idle", "Run"]

var anim: AnimationPlayer
var model: Node3D
var current := ""
var _flash_mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _target_yaw := 0.0
var turn_speed := 14.0


func load_model(path: String, scale_factor: float = 1.0) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("CharacterVisual: cannot load %s" % path)
		return
	model = packed.instantiate() as Node3D
	model.scale = Vector3.ONE * scale_factor
	add_child(model)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		anim = found[0] as AnimationPlayer
		for n in LOOPING:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for m in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m as MeshInstance3D)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = Color(1, 1, 1, 0)
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	play("Idle")


func _process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, clamp(turn_speed * delta, 0.0, 1.0))


func face(dir: Vector3, instant: bool = false) -> void:
	if dir.length_squared() < 0.0001:
		return
	_target_yaw = atan2(dir.x, dir.z)
	if instant:
		rotation.y = _target_yaw


func forward() -> Vector3:
	return Vector3(sin(_target_yaw), 0.0, cos(_target_yaw))


func has(anim_name: String) -> bool:
	return anim != null and anim.has_animation(anim_name)


func play(anim_name: String, speed: float = 1.0, blend: float = 0.15, restart: bool = false) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if anim_name == current and not restart and anim.is_playing():
		anim.speed_scale = speed
		return
	current = anim_name
	anim.speed_scale = speed
	anim.play(anim_name, blend)
	if restart:
		anim.seek(0.0, true)


## Plays a one-shot animation stretched to last `duration` seconds.
func play_timed(anim_name: String, duration: float, blend: float = 0.08) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	var length := anim.get_animation(anim_name).length
	current = anim_name
	anim.play(anim_name, blend)
	anim.seek(0.0, true)
	anim.speed_scale = length / max(duration, 0.05)


func anim_length(anim_name: String) -> float:
	if anim == null or not anim.has_animation(anim_name):
		return 0.5
	return anim.get_animation(anim_name).length


func flash(color: Color = Color(1, 0.25, 0.2), strength: float = 0.6) -> void:
	if _meshes.is_empty():
		return
	_flash_mat.albedo_color = Color(color.r, color.g, color.b, strength)
	for m in _meshes:
		m.material_overlay = _flash_mat
	var t := create_tween()
	t.tween_property(_flash_mat, "albedo_color:a", 0.0, 0.18)
	t.tween_callback(func():
		for m in _meshes:
			if is_instance_valid(m):
				m.material_overlay = null)


func set_tint(color: Color) -> void:
	## Permanent overlay (elites / frozen look).
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	for m in _meshes:
		m.material_overlay = mat
