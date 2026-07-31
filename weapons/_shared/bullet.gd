extends HitboxComponent
class_name Bullet
## Generisches, gepooltes Projektil. Wird von Waffen (z.B. Pistol) aus dem
## ObjectPool geholt, mit Richtung/Schaden konfiguriert und selbststaendig
## wieder zurueckgegeben - entweder nach Ablauf der Lebenszeit, beim Treffer
## einer Wand oder beim Treffer eines Hurtbox-Ziels.

@export var speed: float = 420.0
@export var lifetime: float = 1.2

var direction: Vector2 = Vector2.RIGHT
var _time_alive: float = 0.0
var _returning: bool = false

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

func launch(from_position: Vector2, launch_direction: Vector2, launch_damage: float) -> void:
	global_position = from_position
	direction = launch_direction.normalized()
	rotation = direction.angle()
	damage = launch_damage
	_time_alive = 0.0
	_returning = false

func _physics_process(delta: float) -> void:
	if _returning:
		return
	global_position += direction * speed * delta
	_time_alive += delta
	if _time_alive >= lifetime:
		_despawn()

func _on_area_entered(_area: Area2D) -> void:
	_despawn()

func _on_body_entered(_body: Node) -> void:
	_despawn()

func _despawn() -> void:
	if _returning:
		return
	_returning = true
	ObjectPool.return_instance(self)
