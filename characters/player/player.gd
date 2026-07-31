extends CharacterBody2D
## Spieler-Controller: 8-Richtungs-Movement + Dash. Combat-Stats (Damage
## etc.) leben in der jeweiligen Waffe (siehe weapons/_shared/ranged_weapon.gd
## + WeaponData), nicht hier - der Player kuemmert sich nur um Bewegung,
## Health-Weiterleitung und das Ausruesten der Startwaffe ueber WeaponSlot.

enum State { IDLE, MOVE, DASH }

@export var move_speed: float = 140.0
@export var dash_speed: float = 480.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.7
@export var starting_weapon: PackedScene = preload("res://weapons/pistol/pistol.tscn")

## 8 Blickrichtungen, im Uhrzeigersinn ab Osten - matcht die Ordnernamen
## der Aster-Animationsframes (assets/sprites/characters/aster/*/<dir>/).
const DIRECTION_KEYS: Array[String] = [
	"east", "south_east", "south", "south_west",
	"west", "north_west", "north", "north_east",
]

@onready var _health: HealthComponent = $HealthComponent
@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _weapon_slot: WeaponSlot = $WeaponSlot

var _state: State = State.IDLE
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector2 = Vector2.ZERO
var _last_move_direction: Vector2 = Vector2.DOWN

func _ready() -> void:
	_health.health_changed.connect(_on_health_changed)
	_health.died.connect(_on_died)
	_on_health_changed(_health.current_health, _health.max_health)
	_weapon_slot.equip(starting_weapon)

func _physics_process(delta: float) -> void:
	_dash_cooldown_timer = max(_dash_cooldown_timer - delta, 0.0)

	match _state:
		State.DASH:
			_process_dash(delta)
		_:
			_process_move(delta)

	move_and_slide()
	_update_animation()

func _process_move(_delta: float) -> void:
	var input_direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if input_direction != Vector2.ZERO:
		_last_move_direction = input_direction.normalized()
		_state = State.MOVE
	else:
		_state = State.IDLE

	velocity = input_direction.normalized() * move_speed

	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0:
		_start_dash(input_direction)

func _start_dash(input_direction: Vector2) -> void:
	_dash_direction = input_direction.normalized() if input_direction != Vector2.ZERO else _last_move_direction
	_state = State.DASH
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	EventBus.dash_performed.emit(_dash_direction)

func _process_dash(delta: float) -> void:
	velocity = _dash_direction * dash_speed
	_dash_timer -= delta
	if _dash_timer <= 0.0:
		_state = State.IDLE

func _update_animation() -> void:
	var direction_key: String = _direction_to_key(_last_move_direction)
	var prefix: String = "idle" if _state == State.IDLE else "walk"
	_sprite.play("%s_%s" % [prefix, direction_key])

func _direction_to_key(direction: Vector2) -> String:
	var angle_deg: float = fmod(rad_to_deg(direction.angle()) + 360.0, 360.0)
	var index: int = int(round(angle_deg / 45.0)) % DIRECTION_KEYS.size()
	return DIRECTION_KEYS[index]

func _on_health_changed(current: float, max_hp: float) -> void:
	EventBus.player_health_changed.emit(current, max_hp)

func _on_died() -> void:
	set_physics_process(false)
	_sprite.play("death_%s" % _direction_to_key(_last_move_direction))
	print("Player down - Game-Over-Flow folgt in einer spaeteren Session.")
