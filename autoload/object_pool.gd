extends Node
## Generischer Objekt-Pool. Vermeidet instantiate()/queue_free()-Overhead bei
## Systemen mit vielen kurzlebigen Instanzen (Projektile, Gegner, Pickups).
## In v0.1 noch ungenutzt (kein Combat), aber startklar fuer v0.2+.

var _pools: Dictionary = {}

func get_instance(scene: PackedScene) -> Node:
	var key: String = scene.resource_path
	if not _pools.has(key):
		_pools[key] = []
	var pool: Array = _pools[key]
	if pool.is_empty():
		var instance: Node = scene.instantiate()
		instance.set_meta("pool_scene", scene)
		return instance
	return pool.pop_back()

func return_instance(instance: Node) -> void:
	var scene: PackedScene = instance.get_meta("pool_scene", null)
	if scene == null:
		instance.queue_free()
		return
	var key: String = scene.resource_path
	if instance.get_parent():
		instance.get_parent().remove_child(instance)
	_pools[key].append(instance)

func prewarm(scene: PackedScene, count: int) -> void:
	var key: String = scene.resource_path
	if not _pools.has(key):
		_pools[key] = []
	for i in range(count):
		var instance: Node = scene.instantiate()
		instance.set_meta("pool_scene", scene)
		_pools[key].append(instance)
