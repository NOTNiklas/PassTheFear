extends CanvasLayer
class_name HUD

@onready var _health_bar: ProgressBar = $HealthBar

func _ready() -> void:
	EventBus.player_health_changed.connect(_on_player_health_changed)

func _on_player_health_changed(current: float, max_hp: float) -> void:
	_health_bar.max_value = max_hp
	_health_bar.value = current
