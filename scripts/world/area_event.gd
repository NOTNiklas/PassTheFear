class_name AreaEvent
extends Node3D
## VS-01s: a timed fight at a spot (the warning bell in Hollowbrook, a defended camp, an ambush).
##
## idle → running → done
## - idle: waits until `start_flag` is set ("" = no flag needed) and the player is within `radius`.
## - running: spawns its waves one after the other; a wave is a LayoutEncounter (spawned through the
##   marker, so packs and rarity work as anywhere else). The next wave comes `wave_delay` seconds
##   after the last enemy of the current one falls.
## - done: sets `flag` (quests read it as an `event` objective), shows `done_text` and drops a reward
##   chest. A finished event stays finished (the flag is saved); one left half-way restarts from wave
##   one when the player comes back, because areas reset on entry.

signal wave_started(index: int)
signal finished

var event_id := "event"
var flag := ""
var start_flag := ""
var radius := 10.0
var wave_delay := 2.0
var reward_chest := true
var start_text := ""
var done_text := ""
var waves: Array = []  # LayoutEncounter markers (or anything with apply(area) -> Array)
var area: AreaBase
var state := "idle"
var wave := -1
var alive: Array = []
var spawned := 0
var _check := 0.0
var _next_wave_at := -1.0


func _ready() -> void:
	if GameState.has_flag(flag):
		state = "done"


func _physics_process(delta: float) -> void:
	if state == "done":
		return
	_check -= delta
	if _check > 0.0:
		return
	_check = 0.25
	if state == "idle":
		if start_flag != "" and not GameState.has_flag(start_flag):
			return
		var p := area.player if area != null else null
		if p != null and p.global_position.distance_to(global_position) <= radius:
			start()
		return
	# running
	alive = alive.filter(func(e): return is_instance_valid(e) and not e.combatant.dead)
	if not alive.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if _next_wave_at < 0.0:
		_next_wave_at = now + (wave_delay if wave >= 0 else 0.0)
	if now >= _next_wave_at:
		_next_wave_at = -1.0
		if wave + 1 < waves.size():
			_spawn_wave(wave + 1)
		else:
			finish()


func start() -> void:
	if state != "idle":
		return
	state = "running"
	wave = -1
	_next_wave_at = -1.0
	if start_text != "":
		EventBus.message.emit(start_text, Color(1.0, 0.6, 0.35))
	Sfx.play("telegraph", global_position)


func _spawn_wave(i: int) -> void:
	wave = i
	var list: Array = waves[i].apply(area)
	for e in list:
		alive.append(e)
		Vfx.ring(e, e.global_position + Vector3(0, 0.1, 0), 1.2, Color(1.0, 0.45, 0.15), 0.5)
	spawned += list.size()
	if waves.size() > 1:
		EventBus.message.emit("Wave %d of %d" % [i + 1, waves.size()], Color(1.0, 0.7, 0.4))
	wave_started.emit(i)


func finish() -> void:
	if state == "done":
		return
	state = "done"
	GameState.set_flag(flag)
	if done_text != "":
		EventBus.message.emit(done_text, Color(1.0, 0.85, 0.4))
	Sfx.play("loot_rare", global_position)
	if reward_chest and area != null:
		var c := area.chest(area.to_local(global_position), rotation.y)
		Vfx.pillar(c, c.global_position, 3.0, Color(1.0, 0.8, 0.4), 0.9)
	SaveManager.save_game()
	finished.emit()
