class_name Trap
extends Node3D
## FP-04: a thrown trap (skill behaviour "trap", e.g. Poison Trap; documentation/gameplay/classes/RANGER.md).
##
## It arms after ARM_TIME s, then waits up to LIFETIME s for an enemy of its owner within TRIGGER_RADIUS m.
## Sprung, it bursts as the skill's ground effect on its own spot (SkillExecutor.spring_trap: the skill's
## area_radius, duration and status) and emits CombatEvents "trap_triggered" {source, position, radius,
## skill_id}. An unsprung trap that runs out of time crumbles without effect.
## At most `cap` traps of one skill wait per owner (SkillDefinition.summon_cap + the "trap_add" stat);
## placing one more removes the oldest.

const ARM_TIME := 0.5
const TRIGGER_RADIUS := 1.8
const LIFETIME := 12.0
const POLL := 0.1
const GROUP := "traps"

var skill: SkillDefinition
var mods: Dictionary = {}
var owner_actor: WeakRef
var sprung := false
var _age := 0.0
var _poll := 0.0
var _ring: MeshInstance3D


## Places a trap of `skill` for `caster` at `at`. Returns it (null if the caster is not in a tree).
static func place(caster: Node3D, s: SkillDefinition, m: Dictionary, at: Vector3, cap: int) -> Trap:
	if caster == null or not caster.is_inside_tree() or caster.get_parent() == null:
		return null
	if cap > 0:
		var mine := owned(caster, s.skill_id)
		while mine.size() >= cap:
			var old: Trap = mine.pop_front()
			old.crumble()
	var t := Trap.new()
	t.skill = s
	t.mods = m.duplicate()
	t.owner_actor = weakref(caster)
	t.name = "Trap"
	caster.get_parent().add_child(t)
	t.global_position = at
	return t


## The traps of `skill_id` (all skills when empty) still waiting for `caster`, oldest first.
static func owned(caster: Node3D, skill_id: String = "") -> Array:
	var out: Array = []
	if caster == null or not caster.is_inside_tree():
		return out
	for n in caster.get_tree().get_nodes_in_group(GROUP):
		var t := n as Trap
		if t == null or t.sprung or t.is_queued_for_deletion():
			continue
		if t.owner_actor.get_ref() == caster and (skill_id == "" or t.skill.skill_id == skill_id):
			out.append(t)
	return out


func _ready() -> void:
	add_to_group(GROUP)
	var col: Color = skill.vfx_color if skill != null else Color(0.5, 0.9, 0.4)
	var plate := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.46
	cyl.height = 0.08
	cyl.radial_segments = 16
	plate.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.14, 0.12)
	mat.metallic = 0.6
	mat.roughness = 0.5
	plate.material_override = mat
	plate.position.y = 0.04
	add_child(plate)
	# jaws: a ring of short teeth
	for i in 8:
		var tooth := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.14, 0.06)
		tooth.mesh = box
		tooth.material_override = mat
		var ang := TAU * float(i) / 8.0
		tooth.position = Vector3(cos(ang) * 0.36, 0.13, sin(ang) * 0.36)
		add_child(tooth)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	torus.rings = 16
	torus.ring_segments = 6
	_ring.mesh = torus
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(col, 0.25)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = glow
	_ring.position.y = 0.1
	add_child(_ring)


func _physics_process(delta: float) -> void:
	if sprung:
		return
	var caster: Node3D = owner_actor.get_ref() if owner_actor != null else null
	if caster == null or not is_instance_valid(caster) or not caster.is_inside_tree():
		queue_free()
		return
	_age += delta
	if _age < ARM_TIME:
		return
	var glow := _ring.material_override as StandardMaterial3D
	glow.albedo_color.a = 0.55 + 0.3 * sin(_age * 6.0)
	if _age >= LIFETIME:
		crumble()
		return
	_poll -= delta
	if _poll > 0.0:
		return
	_poll = POLL
	if not HitQuery.actors_in_radius(caster, global_position, TRIGGER_RADIUS).is_empty():
		spring()


## Sets the trap off now: its burst, then "trap_triggered".
func spring() -> void:
	if sprung:
		return
	sprung = true
	var caster: Node3D = owner_actor.get_ref() if owner_actor != null else null
	if caster != null and is_instance_valid(caster) and caster.is_inside_tree():
		var c: Combatant = caster.get("combatant")
		var at := global_position
		SkillExecutor.spring_trap(skill, mods, caster, at)
		var r := skill.area_radius * SkillExecutor.area_mult(skill, mods, c) if c != null else skill.area_radius
		CombatEvents.emit_event("trap_triggered", {"source": c, "position": at, "radius": r,
			"skill_id": skill.skill_id})
	queue_free()


## Removes the trap without effect.
func crumble() -> void:
	sprung = true
	queue_free()
