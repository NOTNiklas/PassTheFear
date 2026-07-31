extends Area2D
class_name HurtboxComponent
## Repraesentiert die "kann Schaden empfangen"-Seite einer Kollision.
## Erwartet einen Sibling-HealthComponent auf dem Elternknoten.

@export var health_component_path: NodePath

var _health_component: HealthComponent

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if health_component_path != NodePath(""):
		_health_component = get_node(health_component_path)

func _on_area_entered(area: Area2D) -> void:
	if area is HitboxComponent and _health_component:
		_health_component.take_damage(area.damage)
