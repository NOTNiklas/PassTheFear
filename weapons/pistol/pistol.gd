extends Node2D
class_name Pistol
## Startwaffe fuer v0.1/v0.2: einfache Mauszielung + Dauerfeuer mit Cooldown.
## Bewusst OHNE Rarity/Evolution/Mods/Synergien (siehe Roadmap.md) - das
## volle datengetriebene Waffensystem (WeaponData-Resource) kommt mit v0.3.

@export var fire_rate: float = 0.18
@export var damage: float = 8.0
@export var muzzle_offset: float = 14.0
@export var bullet_scene: PackedScene = preload("res://weapons/_shared/bullet.tscn")

var _cooldown: float = 0.0

func _ready() -> void:
	ObjectPool.prewarm(bullet_scene, 32)

func _process(delta: float) -> void:
	_cooldown = max(_cooldown - delta, 0.0)
	look_at(get_global_mouse_position())
	if Input.is_action_pressed("fire") and _cooldown <= 0.0:
		_fire()

func _fire() -> void:
	_cooldown = fire_rate
	var direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	var bullet: Bullet = ObjectPool.get_instance(bullet_scene)
	var container: Node = get_tree().get_first_node_in_group("projectile_container")
	if container:
		container.add_child(bullet)
	else:
		get_tree().current_scene.add_child(bullet)
	bullet.launch(global_position + direction * muzzle_offset, direction, damage)
