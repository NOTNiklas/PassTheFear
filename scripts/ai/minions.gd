class_name Minions
extends RefCounted
## Raising player minions (Bone Sentinel, Skeleton Warden, Army of the Dead). FP-03.
##
## `raise` puts the minion into the current area's actor layer (AreaBase.spawn_minion) or, outside an area
## (test arenas), beside the summoner. `cap` > 0: at most `cap` lasting minions of this id per summoner
## stand at once – the oldest falls. `duration` <= 0: it stays until destroyed. `temporary` minions
## (Army of the Dead) never count against a cap.


static func raise(summoner: Node3D, id: String, pos: Vector3, duration: float, cap: int = 3,
		temporary: bool = false) -> Enemy:
	if summoner == null or not summoner.is_inside_tree():
		return null
	var scene := summoner.get_tree().current_scene
	if scene != null and scene.has_method("spawn_minion"):
		return scene.spawn_minion(id, pos, summoner, duration, cap, temporary)
	return spawn(summoner.get_parent(), id, pos, summoner, duration, cap, temporary)


static func spawn(parent: Node, id: String, pos: Vector3, summoner: Node3D, duration: float, cap: int = 3,
		temporary: bool = false) -> Enemy:
	var d := DB.enemy(id)
	if d == null or parent == null:
		return null
	if cap > 0 and not temporary:
		var same := owned(summoner, id)
		while same.size() >= cap:
			var oldest: Enemy = same.pop_front()
			oldest.combatant.apply_damage(oldest.combatant.life + 1.0, "physical", null)
	var e := Enemy.new()
	e.def = d
	e.is_minion = true
	e.summoner = summoner
	e.lifetime = duration if duration > 0.0 else -1000.0
	e.set_meta("temporary", temporary)
	e.area_level = GameState.level
	parent.add_child(e)
	e.add_to_group("minion")
	e.global_position = pos + Vector3(0, 0.1, 0)
	return e


## Living lasting (not temporary) minions of `summoner`, oldest first; `id` "" = any.
static func owned(summoner: Node3D, id: String = "", temporary := false) -> Array:
	var out: Array = []
	if summoner == null or not summoner.is_inside_tree():
		return out
	for m in summoner.get_tree().get_nodes_in_group("minion"):
		var me := m as Enemy
		if me == null or me.combatant == null or me.combatant.dead or me.summoner != summoner:
			continue
		if (id == "" or me.def.enemy_id == id) and bool(me.get_meta("temporary", false)) == temporary:
			out.append(me)
	return out
