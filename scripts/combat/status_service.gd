extends Node
## Central fixed-rate tick for regeneration and ailments (no per-effect _process loops).

const TICK := 0.1

var _members: Array[Combatant] = []
var _accum := 0.0


func register(c: Combatant) -> void:
	if not _members.has(c):
		_members.append(c)


func unregister(c: Combatant) -> void:
	_members.erase(c)


func _physics_process(delta: float) -> void:
	_accum += delta
	while _accum >= TICK:
		_accum -= TICK
		for c in _members.duplicate():
			if is_instance_valid(c):
				c.tick(TICK)
