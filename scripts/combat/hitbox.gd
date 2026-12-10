class_name Hitbox
extends Node3D
## A short-lived attack volume (an action's ACTIVE window). While active it queries the
## broadphase every physics frame and reports each target at most once. It is parented to the
## attacker, so the volume follows the attacker during the window.
## The first query runs immediately on spawn, so instant attacks resolve on their impact frame.

signal target_hit(actor: Node3D)
signal finished(hit_count: int)

var caster: Node3D
var reach := 2.0
var arc_deg := 360.0
var direction := Vector3.FORWARD
var time_left := 0.0
var _hit: Dictionary = {}


## Spawns an arc hitbox; `on_hit` is called once per target. Returns the targets hit on the
## first (impact) frame.
static func spawn_arc(p_caster: Node3D, dir: Vector3, p_reach: float, p_arc_deg: float, active_time: float,
		on_hit: Callable) -> Array:
	var hb := Hitbox.new()
	hb.caster = p_caster
	hb.direction = dir
	hb.reach = p_reach
	hb.arc_deg = p_arc_deg
	hb.time_left = active_time
	hb.target_hit.connect(func(a: Node3D): on_hit.call(a))
	p_caster.add_child(hb)
	var first := hb.sweep()
	if hb.time_left <= 0.0:
		hb._finish()
	return first


## One detection pass; returns the newly hit actors.
func sweep() -> Array:
	var fresh := []
	if not is_instance_valid(caster):
		return fresh
	for a in HitQuery.actors_in_arc(caster, caster.global_position, direction, reach, arc_deg):
		var id: int = a.get_instance_id()
		if _hit.has(id):
			continue
		_hit[id] = true
		fresh.append(a)
		target_hit.emit(a)
	return fresh


func hit_count() -> int:
	return _hit.size()


func _physics_process(delta: float) -> void:
	time_left -= delta
	sweep()
	if time_left <= 0.0:
		_finish()


func _finish() -> void:
	set_physics_process(false)
	finished.emit(_hit.size())
	queue_free()
