extends CharacterBody2D
## Spieler-Controller fuer v0.1: 8-Richtungs-Movement + Dash.
## Combat-Stats (Damage, etc.) kommen ab v0.2 ueber Waffen-Resources, nicht hier.

enum State { IDLE, MOVE, DASH }

@export var move_speed: float = 140.0
@export var dash_speed: float = 480.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.7

var _state: State = State.IDLE
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector2 = Vector2.ZERO
var _last_move_direction: Vector2 = Vector2.DOWN

func _physics_process(delta: float) -> void:
	_dash_cooldown_timer = max(_dash_cooldown_timer - delta, 0.0)

	match _state:
		State.DASH:
			_process_dash(delta)
		_:
			_process_move(delta)

	move_and_slide()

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
