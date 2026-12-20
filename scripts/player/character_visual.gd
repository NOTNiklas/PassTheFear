class_name CharacterVisual
extends Node3D
## Wraps an imported character GLB: animation playback, facing, hit flash.
## Imported models face +Z; facing uses atan2(dir.x, dir.z).
## Two playback APIs: the state API (play_state / locomote, priority + lock rules from
## AnimStateMachine, used by the player) and the direct API (play / play_timed, used by enemies
## until their Day 11 refactor).

const LOOPING := ["Idle", "Run"]

## Last colour passed to set_albedo_mult (white = none).
var albedo_mult := Color(1, 1, 1)

var anim: AnimationPlayer
var model: Node3D
var current := ""
var _flash_mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _target_yaw := 0.0
var turn_speed := 14.0
var machine := AnimStateMachine.new()
var _paused := false


## Path of the model actually loaded (a registered generated asset or the procedural one).
var model_path := ""


## Loads `path`, or the generated asset registered for `target` ("class:warden",
## "enemy:skeleton") in AssetRegistry, falling back to `path` if that one fails to load.
func load_model(path: String, scale_factor: float = 1.0, target: String = "") -> void:
	var chosen := AssetRegistry.resolve(target, path)
	var packed := load(chosen) as PackedScene
	if packed == null and chosen != path:
		push_warning("CharacterVisual: generated asset %s failed, using %s" % [chosen, path])
		chosen = path
		packed = load(path) as PackedScene
	if packed == null:
		push_error("CharacterVisual: cannot load %s" % path)
		return
	model_path = chosen
	model = packed.instantiate() as Node3D
	model.scale = Vector3.ONE * scale_factor
	add_child(model)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if not found.is_empty():
		anim = found[0] as AnimationPlayer
		for n in LOOPING:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	if chosen != path:
		_attach(AssetRegistry.attachments(target))
	for m in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m as MeshInstance3D)
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = Color(1, 1, 1, 0)
	_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	play("Idle")


## Mounts registry attachments (e.g. a weapon GLB on the right-hand bone).
func _attach(list: Array) -> void:
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	var skel := skels[0] as Skeleton3D
	for a in list:
		var spec := a as Dictionary
		var bone := str(spec.get("bone", ""))
		var scene := load(str(spec.get("path", ""))) as PackedScene
		if scene == null or skel.find_bone(bone) < 0:
			push_warning("CharacterVisual: bad attachment %s" % spec)
			continue
		var holder := BoneAttachment3D.new()
		holder.name = "Attach_" + bone
		holder.bone_name = bone
		skel.add_child(holder)
		var item := scene.instantiate() as Node3D
		var p: Array = spec.get("position", [0, 0, 0])
		var r: Array = spec.get("rotation_degrees", [0, 0, 0])
		item.position = Vector3(p[0], p[1], p[2])
		item.rotation_degrees = Vector3(r[0], r[1], r[2])
		item.scale = Vector3.ONE * float(spec.get("scale", 1.0))
		holder.add_child(item)


func _process(delta: float) -> void:
	machine.tick(delta)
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


## Enters a timed state (ACTION/DODGE/HIT/DEAD) if its priority allows; plays the clip
## stretched to `duration`. Returns false if a higher-priority state is still locked.
func play_state(state: int, clip_name: String, duration: float) -> bool:
	if not machine.request(state, clip_name, duration):
		return false
	if state == AnimStateMachine.State.DEAD:
		play(clip_name, 1.0, 0.1, true)
	else:
		play_timed(clip_name, duration)
	return true


## Idle/Run while no timed state is locked. `speed` scales the run cycle.
func locomote(moving: bool, speed: float = 1.0) -> void:
	machine.locomotion(moving)
	if machine.is_locked():
		return
	play("Run" if moving else "Idle", speed if moving else 1.0)


func reset_state() -> void:
	machine.reset()
	play("Idle", 1.0, 0.1, true)


## Freezes the current animation briefly (hit-stop feel on heavy/critical hits). Local to this
## model – the game clock is never changed.
func hit_pause(duration: float = 0.06) -> void:
	if anim == null or _paused:
		return
	_paused = true
	var prev := anim.speed_scale
	anim.speed_scale = 0.0
	await get_tree().create_timer(duration).timeout
	_paused = false
	if is_instance_valid(anim) and anim.speed_scale == 0.0:
		anim.speed_scale = prev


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


## Multiplies every surface's base colour by `color` (per-instance material copies). Used for
## enemy variants that reuse another model (EnemyDefinition.model_tint).
## Height of the model's top above the visual's origin, from its meshes' bounds (0 when no mesh or
## not in the tree yet). Placement of life bars and names follows the model, not a formula.
func model_height() -> float:
	if not is_inside_tree():
		return 0.0
	var top := 0.0
	var inv := global_transform.affine_inverse()
	for m in _meshes:
		if not is_instance_valid(m) or m.mesh == null:
			continue
		var box: AABB = (inv * m.global_transform) * m.get_aabb()
		top = maxf(top, box.end.y)
	return top


func set_albedo_mult(color: Color) -> void:
	albedo_mult = color
	for m in _meshes:
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			if src is BaseMaterial3D:
				m.set_surface_override_material(i, _tinted(src as BaseMaterial3D, color))


## Tinted copies are shared by every model with the same source material and tint: one material per
## kind of enemy, not one per spawn (batching, and no per-instance material churn when packs are freed).
static var _tint_cache := {}


static func _tinted(src: BaseMaterial3D, color: Color) -> BaseMaterial3D:
	var key := "%d|%s" % [src.get_instance_id(), color.to_html()]
	var mat: BaseMaterial3D = _tint_cache.get(key)
	if mat == null:
		mat = src.duplicate() as BaseMaterial3D
		mat.albedo_color = mat.albedo_color * color
		_tint_cache[key] = mat
	return mat


func set_tint(color: Color) -> void:
	## Permanent overlay (elites / frozen look).
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	for m in _meshes:
		m.material_overlay = mat


## FP-12a: an echo's look – every surface turns translucent (`alpha`) and takes a soft additive sheen of
## `color`. The see-through copies are cached per source material like the tints, so a wave of echoes of one
## kind shares its materials.
var ghost := false
static var _ghost_cache := {}


func set_ghost(color: Color, alpha: float = 0.45) -> void:
	ghost = true
	for m in _meshes:
		if m.mesh == null:
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			if src is BaseMaterial3D:
				m.set_surface_override_material(i, _ghosted(src as BaseMaterial3D, color, alpha))
	set_tint(Color(color, 0.22))


static func _ghosted(src: BaseMaterial3D, color: Color, alpha: float) -> BaseMaterial3D:
	var key := "%d|%s|%.2f" % [src.get_instance_id(), color.to_html(), alpha]
	var mat: BaseMaterial3D = _ghost_cache.get(key)
	if mat == null:
		mat = src.duplicate() as BaseMaterial3D
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS  # one layer, no inner faces showing through
		var c := mat.albedo_color.lerp(color, 0.35)
		c.a = alpha
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = color * 0.25
		_ghost_cache[key] = mat
	return mat
