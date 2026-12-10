class_name Combatant
extends Node
## Life, mana, defences, ailments and death for any actor. Lives as a child of the actor.

signal health_changed(current: float, maximum: float)
signal mana_changed(current: float, maximum: float)
signal died(killer: Combatant)
signal damaged(amount: float, damage_type: String, is_crit: bool)
signal stunned(duration: float)
signal status_changed

@export var team: String = "enemy"

var level: int = 1
var stats := Stats.new()
var life: float = 1.0
var mana: float = 0.0
var dead: bool = false
var invulnerable: bool = false
var is_minion: bool = false
var is_boss: bool = false
var weapon: Dictionary = {"phys_min": 2.0, "phys_max": 4.0, "attack_speed": 1.2, "crit": 5.0, "range": 2.4}
var statuses: Dictionary = {}
var poison: Array = []
var stagger: float = 0.0
var stagger_threshold: float = 0.15
var stun_immune: bool = false
var rng := RandomNumberGenerator.new()
var _avoid_cooldown := 0.0
var _dot_accum := 0.0


func _ready() -> void:
	rng.randomize()
	StatusService.register(self)


func _exit_tree() -> void:
	StatusService.unregister(self)


func actor() -> Node3D:
	return get_parent() as Node3D


func max_life() -> float:
	return max(1.0, stats.get_stat("life"))


func max_mana() -> float:
	return max(0.0, stats.get_stat("mana"))


func reset_full() -> void:
	dead = false
	statuses.clear()
	poison.clear()
	stagger = 0.0
	life = max_life()
	mana = max_mana()
	health_changed.emit(life, max_life())
	mana_changed.emit(mana, max_mana())


func life_ratio() -> float:
	return life / max_life()


func heal(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	life = min(life + amount, max_life())
	health_changed.emit(life, max_life())


func restore_mana(amount: float) -> void:
	if dead:
		return
	mana = clamp(mana + amount, 0.0, max_mana())
	mana_changed.emit(mana, max_mana())


func can_pay(cost: float) -> bool:
	if stats.get_stat("blood_magic") > 0.0:
		return life > cost + 1.0
	return mana >= cost


func pay(cost: float) -> bool:
	if not can_pay(cost):
		return false
	if stats.get_stat("blood_magic") > 0.0:
		life -= cost
		health_changed.emit(life, max_life())
	else:
		mana -= cost
		mana_changed.emit(mana, max_mana())
	return true


func damage_taken_mult() -> float:
	var m := 1.0
	if statuses.has("shock"):
		m += float(statuses["shock"]["inc"])
	return m


func slow_factor() -> float:
	if statuses.has("chill"):
		return 1.0 - float(statuses["chill"]["slow"])
	return 1.0


func is_disabled() -> bool:
	return statuses.has("freeze") or statuses.has("stun")


func take_hit(hit: HitData) -> float:
	return DamageService.apply_hit(hit, self)


func apply_damage(amount: float, damage_type: String, source: Combatant, is_crit := false) -> void:
	if dead or amount <= 0.0:
		return
	life -= amount
	damaged.emit(amount, damage_type, is_crit)
	var a := actor()
	if a != null:
		EventBus.damage_number.emit(a.global_position + Vector3(0, 2.0, 0), amount, is_crit, damage_type,
			team == "player")
	if life <= 0.0:
		life = 0.0
		dead = true
		health_changed.emit(life, max_life())
		died.emit(source)
		return
	health_changed.emit(life, max_life())


func notify_avoided(text: String) -> void:
	if _avoid_cooldown > 0.0:
		return
	_avoid_cooldown = 0.3
	var a := actor()
	if a != null:
		EventBus.damage_number.emit(a.global_position + Vector3(0, 2.2, 0), -1.0, false, text,
			team == "player")


func add_status(status_name: String, data: Dictionary) -> void:
	if dead:
		return
	if status_name == "poison":
		poison.append(data.duplicate())
		if poison.size() > 20:
			poison.pop_front()
		status_changed.emit()
		return
	if status_name in ["freeze", "stun"]:
		if stun_immune or stats.get_stat("stun_immune") > 0.0:
			return
		var t: float = data["time"] * (0.3 if is_boss else 1.0)
		data = {"time": t}
		stunned.emit(t)
	var cur: Dictionary = statuses.get(status_name, {})
	# keep the stronger effect, refresh duration
	if cur.is_empty() or float(data.get("dps", data.get("slow", data.get("inc", 0.0)))) >= \
			float(cur.get("dps", cur.get("slow", cur.get("inc", 0.0)))):
		statuses[status_name] = data.duplicate()
	else:
		cur["time"] = max(float(cur["time"]), float(data["time"]))
	status_changed.emit()


func add_stagger(amount: float) -> void:
	if dead:
		return
	stagger += amount
	if stagger >= max_life() * stagger_threshold:
		stagger = 0.0
		add_status("stun", {"time": 0.5})


## Called by StatusService at a fixed rate.
func tick(dt: float) -> void:
	if dead:
		return
	_avoid_cooldown = max(0.0, _avoid_cooldown - dt)
	var regen := stats.get_stat("life_regen")
	if regen > 0.0 and life < max_life():
		heal(regen * dt)
	var mregen := stats.get_stat("mana_regen")
	if mregen > 0.0 and mana < max_mana():
		restore_mana(mregen * dt)
	stagger = max(0.0, stagger - max_life() * 0.05 * dt)
	var dot := 0.0
	var changed_any := false
	for key in statuses.keys():
		var s: Dictionary = statuses[key]
		s["time"] = float(s["time"]) - dt
		if key == "burn":
			dot += float(s["dps"]) * dt * DamageService.resist_mult(stats.get_stat("res_fire"))
		elif key == "bleed":
			dot += float(s["dps"]) * dt
		if s["time"] <= 0.0:
			statuses.erase(key)
			changed_any = true
	for i in range(poison.size() - 1, -1, -1):
		var p: Dictionary = poison[i]
		p["time"] = float(p["time"]) - dt
		dot += float(p["dps"]) * dt * DamageService.resist_mult(stats.get_stat("res_chaos"))
		if p["time"] <= 0.0:
			poison.remove_at(i)
			changed_any = true
	if dot > 0.0:
		_dot_accum += dot
		if _dot_accum >= 1.0 or life - _dot_accum <= 0.0:
			apply_damage(_dot_accum, "chaos" if not poison.is_empty() else "fire", null)
			_dot_accum = 0.0
	if changed_any:
		status_changed.emit()



func status_list() -> Array:
	var out: Array = statuses.keys()
	if not poison.is_empty():
		out.append("poison")
	return out
