extends Node2D
class_name RangedWeapon
## Generische Fernkampf-Waffe (ab v0.3): liest alle Werte aus einer
## WeaponData-Resource statt eigene Stat-@export-Felder zu hardcoden (siehe
## CodingStandards.md, "Content als Daten"). Ersetzt das fest verdrahtete
## v0.1/v0.2-Pistol-Skript - neue Waffen bekommen nur noch eine eigene
## .tres-Instanz statt eines eigenen Skripts.

@export var data: WeaponData

var _cooldown: float = 0.0

func _ready() -> void:
	ObjectPool.prewarm(data.bullet_scene, 32)

func _process(delta: float) -> void:
	_cooldown = max(_cooldown - delta, 0.0)
	look_at(get_global_mouse_position())
	if Input.is_action_pressed("fire") and _cooldown <= 0.0:
		_fire()

func _fire() -> void:
	_cooldown = data.get_fire_rate()
	var base_direction: Vector2 = (get_global_mouse_position() - global_position).normalized()
	if base_direction == Vector2.ZERO:
		base_direction = Vector2.RIGHT
	var container: Node = get_tree().get_first_node_in_group("projectile_container")
	for pellet_index in range(data.pellet_count):
		var direction: Vector2 = _apply_spread(base_direction, pellet_index)
		var bullet: Bullet = ObjectPool.get_instance(data.bullet_scene)
		if container:
			container.add_child(bullet)
		else:
			get_tree().current_scene.add_child(bullet)
		bullet.launch(global_position + direction * data.muzzle_offset, direction, data.get_damage())

func _apply_spread(base_direction: Vector2, pellet_index: int) -> Vector2:
	if data.pellet_count <= 1:
		return base_direction
	var half_spread: float = data.spread_degrees / 2.0
	var step: float = data.spread_degrees / max(data.pellet_count - 1, 1)
	var angle_offset: float = deg_to_rad(-half_spread + step * pellet_index)
	return base_direction.rotated(angle_offset)
