class_name AnimStateMachine
extends RefCounted
## Decides which animation state a character is in. Higher-priority states lock lower ones
## for their duration; locomotion (idle/run) only shows when nothing is locked.
##   DEAD   – permanent until reset()
##   DODGE  – locks for the roll duration
##   ACTION – attack/cast clips, locks for the use time
##   HIT    – short flinch, only when not in DODGE/ACTION, never interrupts them
##   RUN / IDLE – locomotion

enum State { IDLE, RUN, HIT, ACTION, DODGE, DEAD }

const PRIORITY := {State.IDLE: 0, State.RUN: 0, State.HIT: 1, State.ACTION: 2, State.DODGE: 3, State.DEAD: 4}

var state: int = State.IDLE
var clip: String = "Idle"
var _lock := 0.0


func tick(delta: float) -> void:
	if state != State.DEAD:
		_lock = maxf(0.0, _lock - delta)


func is_locked() -> bool:
	return state == State.DEAD or _lock > 0.0


## Requests a timed state. Returns true if it was entered (the caller then plays `clip_name`).
## A request is refused while a higher-priority state is still locked; equal priority restarts.
func request(new_state: int, clip_name: String, duration: float) -> bool:
	if state == State.DEAD:
		return false
	if is_locked() and PRIORITY[new_state] < PRIORITY[state]:
		return false
	state = new_state
	clip = clip_name
	_lock = duration if new_state != State.DEAD else INF
	return true


## Locomotion update; returns true when the visible clip should change to Idle/Run.
func locomotion(moving: bool) -> bool:
	if is_locked():
		return false
	var s := State.RUN if moving else State.IDLE
	var changed := s != state
	state = s
	clip = "Run" if moving else "Idle"
	return changed


func reset() -> void:
	state = State.IDLE
	clip = "Idle"
	_lock = 0.0
