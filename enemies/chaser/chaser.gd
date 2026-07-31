extends CharacterBody2D
## Einfachster Testgegner: laeuft direkt auf den Spieler zu, Kontaktschaden
## ueber HitboxComponent. Dient v0.2 nur zum Verifizieren des Combat-Flusses -
## richtige KI-Vielfalt (Fernkampf, Flieger, Panzer, ...) kommt in v0.4.

@export var move_speed: float = 70.0

@onready var _health: HealthComponent = $HealthComponent

var _target: Node2D = null

func _ready() -> void:
	_health.died.connect(_on_died)

func activate(spawn_position: Vector2) -> void:
	global_position = spawn_position
	_health.reset()
	var players: Array = get_tree().get_nodes_in_group("player")
	_target = players[0] if not players.is_empty() else null

func _physics_process(_delta: float) -> void:
	if _target == null or not _health.is_alive():
		velocity = Vector2.ZERO
		return
	velocity = (_target.global_position - global_position).normalized() * move_speed
	move_and_slide()

func _on_died() -> void:
	EventBus.enemy_died.emit(self)
	ObjectPool.return_instance(self)
