class_name ShadowCopy
extends Node3D
## A Shadowblade shadow copy (ShadowResonance): a translucent dark double of the player that appears
## beside an enemy, repeats the strike that summoned it and fades. The hit is the player's own skill
## hit (source = the player) at `shadow_copy_mult` damage, so it crits, applies the skill's statuses,
## triggers reactions and builds Shadow Energy like any other hit, but it never summons copies itself.

const LIFETIME := 0.75
const STRIKE_AT := 0.22
const SEARCH_RADIUS := 5.0
## Umbral Cascade (a "nova" spender): copies seek enemies this far from the player.
const CASCADE_RADIUS := 8.0
const OFFSET := 1.15
const COLOR := Color(0.32, 0.12, 0.5, 0.55)
const EDGE := Color(0.75, 0.35, 1.0, 0.35)

## Copies spawned / strikes landed since start (tests, smoke).
static var spawned := 0
static var struck := 0

var visual: CharacterVisual


## Spawns `mods.shadow_copies` copies around the enemies near `center` (the strike) for `skill`.
## Returns the copies (already in the tree).
static func strike(caster: Node3D, skill: SkillDefinition, mods: Dictionary, center: Vector3) -> Array:
	var out: Array = []
	var n := int(mods.get("shadow_copies", 0))
	if n <= 0 or caster == null or not caster.is_inside_tree():
		return out
	var radius := CASCADE_RADIUS if skill.behavior == "nova" else SEARCH_RADIUS
	var targets: Array = HitQuery.actors_in_radius(caster, center, radius)
	targets.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_to(center) < b.global_position.distance_to(center))
	var copy_mods := mods.duplicate()
	copy_mods.erase("shadow_copies")
	copy_mods.erase("echo_count")  # a copy repeats the strike once; it never echoes
	copy_mods["_echo"] = true
	var mult := float(mods.get("shadow_copy_mult", 0.5))
	for i in n:
		var tgt: Node3D = targets[i % targets.size()] if not targets.is_empty() else null
		var c := ShadowCopy.new()
		Vfx._world(caster).add_child(c)
		c._begin(caster, tgt, skill, copy_mods, mult, i, n)
		out.append(c)
	return out


func _begin(caster: Node3D, tgt: Node3D, skill: SkillDefinition, mods: Dictionary, mult: float, idx: int,
		total: int) -> void:
	spawned += 1
	var anchor: Vector3 = tgt.global_position if tgt != null else caster.global_position
	var from_dir := caster.global_position - anchor
	from_dir.y = 0.0
	if from_dir.length() < 0.05:
		from_dir = Vector3.BACK
	# spread the copies around the target, away from the player's side
	var ang := PI * (0.55 + 0.9 * float(idx) / float(maxi(total - 1, 1))) if total > 1 else PI * 0.75
	var dir := from_dir.normalized().rotated(Vector3.UP, ang)
	global_position = anchor + dir * (OFFSET if tgt != null else 0.0) + (Vector3.ZERO if tgt != null else \
		dir * 1.2)
	visual = CharacterVisual.new()
	add_child(visual)
	var cdef := GameState.class_def()
	if cdef != null:
		visual.load_model(cdef.model_path, 1.0, "class:" + cdef.class_id)
	_shade()
	var face := (anchor - global_position) if tgt != null else -dir
	visual.face(face, true)
	var clip := "Attack2" if visual.has("Attack2") and idx % 2 == 1 else "Attack"
	visual.play_state(AnimStateMachine.State.ACTION, clip, LIFETIME)
	Vfx.flash(self, global_position + Vector3(0, 1.0, 0), 0.9, EDGE, 0.25)
	Vfx.sparks(self, global_position + Vector3(0, 0.8, 0), Color(0.45, 0.15, 0.7), 14, 2.5, 0.5, 1.5)
	Sfx.play("shadow", global_position, -6.0, 0.12, 2)
	var tree := get_tree()
	await tree.create_timer(STRIKE_AT + 0.08 * idx, false).timeout
	if not is_instance_valid(self):
		return
	if tgt != null and is_instance_valid(tgt) and is_instance_valid(caster) and caster.is_inside_tree():
		var tc: Combatant = tgt.get("combatant")
		if tc != null and not tc.dead:
			SkillExecutor.hit(caster, tgt, skill, mods, mult)
			struck += 1
			var to := tgt.global_position - global_position
			to.y = 0.0
			Vfx.arc(self, global_position, to.normalized() if to.length() > 0.01 else Vector3.FORWARD, 2.0, 110.0,
				Color(0.6, 0.25, 0.95, 0.45), 0.2)
			Vfx.sparks(self, tgt.global_position + Vector3(0, 1.0, 0), Color(0.7, 0.2, 0.3), 10, 4.0, 0.35)
	var fade := create_tween()
	fade.tween_interval(maxf(0.05, LIFETIME - STRIKE_AT - 0.3))
	fade.tween_method(_set_alpha, COLOR.a, 0.0, 0.3)
	fade.tween_callback(queue_free)


var _mat: StandardMaterial3D


## Dark translucent look: an unshaded violet body with an additive rim overlay.
func _shade() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = COLOR
	_mat.cull_mode = BaseMaterial3D.CULL_BACK
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rim.albedo_color = EDGE
	if visual.model == null:
		return
	for m in visual.model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.material_override = _mat
		mi.material_overlay = rim
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _set_alpha(a: float) -> void:
	if _mat != null:
		_mat.albedo_color.a = a
