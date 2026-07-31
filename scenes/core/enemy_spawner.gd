extends Node2D
class_name EnemySpawner
## Minimaler Spawner fuer v0.2: haelt eine feste Anzahl Chaser am Leben,
## respawnt mit Verzoegerung. Kein Wave-System - das kommt frueshestens
## mit der Progression (v0.9). Nutzt ObjectPool statt instantiate()/queue_free().
##
## Hinweis: reagiert aktuell auf JEDES EventBus.enemy_died-Signal, nicht nur
## auf eigene Spawns. Fuer v0.2 (ein Spawner, ein Gegnertyp) unproblematisch;
## sobald mehrere Spawner/Gegnertypen existieren (v0.4), braucht es eine
## spawner-eigene Zaehlung statt des globalen Signals.

@export var chaser_scene: PackedScene = preload("res://enemies/chaser/chaser.tscn")
@export var max_alive: int = 6
@export var respawn_delay: float = 2.0

var _spawn_points: Array[Marker2D] = []
var _alive_count: int = 0
var _respawn_timer: float = 0.0

func _ready() -> void:
	for child in get_children():
		if child is Marker2D:
			_spawn_points.append(child)
	ObjectPool.prewarm(chaser_scene, max_alive)
	EventBus.enemy_died.connect(_on_enemy_died)
	for i in range(max_alive):
		_spawn_one()

func _process(delta: float) -> void:
	if _alive_count < max_alive:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_spawn_one()
			_respawn_timer = respawn_delay

func _spawn_one() -> void:
	if _spawn_points.is_empty():
		return
	var point: Marker2D = _spawn_points[randi() % _spawn_points.size()]
	var enemy: Node = ObjectPool.get_instance(chaser_scene)
	add_child(enemy)
	enemy.activate(point.global_position)
	_alive_count += 1

func _on_enemy_died(_enemy: Node2D) -> void:
	_alive_count = max(_alive_count - 1, 0)
