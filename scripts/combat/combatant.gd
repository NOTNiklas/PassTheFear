class_name Combatant
extends Node
## Life, mana, defences, ailments and death for any actor. Lives as a child of the actor.

signal health_changed(current: float, maximum: float)
signal mana_changed(current: float, maximum: float)
signal died(killer: Combatant)
signal damaged(amount: float, damage_type: String, is_crit: bool)
signal stunned(duration: float)
signal status_changed
## A status was applied (after rules/immunity). Source may be null.
signal status_applied(status_id: String, source: Combatant)
## FP-05: the absorbing barrier changed (Arcane Shield, Aegis).
signal barrier_changed(current: float)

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
## Data-driven status effects (scripts/status/status_controller.gd). Use the facade below.
var status: StatusController = StatusController.new(self)
var stagger: float = 0.0
var stagger_threshold: float = 0.15
var stun_immune: bool = false
## Status ids this combatant ignores (bosses: e.g. "taunted").
var immune_statuses: PackedStringArray = []
var rng := RandomNumberGenerator.new()
var _avoid_cooldown := 0.0
var _fire_cleanse_cd := 0.0
var _dot_accum := 0.0
## FP-05: a barrier absorbs damage (hits and damage over time) before life; it fades when its time runs out.
## At most BARRIER_CAP × maximum life.
const BARRIER_CAP := 0.5
## FP-08: life fraction under which "low_life" fires (Last Stand trigger).
const LOW_LIFE := 0.35
var barrier: float = 0.0
var barrier_time: float = 0.0


## Balance/regression runs set a seed base; every combatant then gets base + creation index.
static var seed_base: int = 0
static var _seed_seq: int = 0


func _ready() -> void:
	if seed_base != 0:
		rng.seed = seed_base + _seed_seq
		_seed_seq += 1
	else:
		rng.randomize()
	StatusService.register(self)


func _exit_tree() -> void:
	StatusService.unregister(self)


func actor() -> Node3D:
	return get_parent() as Node3D


func max_life() -> float:
	return max(1.0, stats.get_stat("life") * status.max_life_mult())


func max_mana() -> float:
	return max(0.0, stats.get_stat("mana"))


func reset_full() -> void:
	dead = false
	barrier = 0.0
	barrier_time = 0.0
	status.clear()
	_dot_accum = 0.0
	stagger = 0.0
	life = max_life()
	mana = max_mana()
	health_changed.emit(life, max_life())
	mana_changed.emit(mana, max_mana())


func life_ratio() -> float:
	return life / max_life()


## Direct heals (flasks, leech, skills) scale with healing_received (Undying Pact: less);
## regeneration passes is_regen and is never reduced.
func heal(amount: float, is_regen := false) -> void:
	if dead or amount <= 0.0:
		return
	if not is_regen:
		amount *= healing_mult()
		if amount <= 0.0:
			return
	life = min(life + amount, max_life())
	health_changed.emit(life, max_life())


func healing_mult() -> float:
	return maxf(0.0, (1.0 + stats.raw("healing_received") / 100.0) * stats.more("healing_received"))


## Flat life regen plus life_regen_pct of maximum life, per second.
func life_regen_rate() -> float:
	return stats.get_stat("life_regen") + max_life() * stats.get_stat("life_regen_pct") / 100.0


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


func damage_taken_mult(damage_type: String = "") -> float:
	return status.damage_taken_mult(damage_type)


func slow_factor() -> float:
	return status.slow_factor()


func is_disabled() -> bool:
	return status.disables_actions()


func take_hit(hit: HitData) -> float:
	return DamageService.apply_hit(hit, self)


## FP-05: adds `amount` to the barrier (capped) and holds the whole barrier for at least `duration` s.
func add_barrier(amount: float, duration: float) -> void:
	if dead or amount <= 0.0:
		return
	barrier = minf(barrier + amount, max_life() * BARRIER_CAP)
	barrier_time = maxf(barrier_time, duration)
	barrier_changed.emit(barrier)


func apply_damage(amount: float, damage_type: String, source: Combatant, is_crit := false) -> void:
	if dead or amount <= 0.0:
		return
	if barrier > 0.0:
		var absorbed := minf(barrier, amount)
		barrier -= absorbed
		amount -= absorbed
		if barrier <= 0.0:
			barrier = 0.0
			barrier_time = 0.0
		barrier_changed.emit(barrier)
		if amount <= 0.0:
			notify_avoided("Absorbed")
			return
	var was_high := life >= max_life() * LOW_LIFE
	life -= amount
	damaged.emit(amount, damage_type, is_crit)
	if was_high and life < max_life() * LOW_LIFE and life > 0.0:
		# FP-08: Last Stand (trigger "low_life") – the player is the target; source = whoever struck
		CombatEvents.emit_event("low_life", {"source": source, "target": self})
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


## Legacy facade: data keys dps / slow / inc → magnitude, time → duration.
func add_status(status_name: String, data: Dictionary = {}, source: Combatant = null) -> bool:
	var mag := -1.0
	for key in ["dps", "slow", "inc", "mag"]:
		if data.has(key):
			mag = float(data[key])
			break
	return apply_status(status_name, mag, float(data.get("time", -1.0)), source)


## Applies a status effect by id (see data/status_effects). Negative values use the defaults.
func apply_status(status_id: String, magnitude: float = -1.0, duration: float = -1.0, source: Combatant = null) -> bool:
	if not status.apply(status_id, magnitude, duration, source):
		return false
	var def := DB.status(status_id)
	if def.on_max_status != "" and status.stacks(status_id) >= def.max_stacks:
		# FP-09c: a full Blight bursts into Overgrown and is consumed
		status.remove(status_id)
		status_changed.emit()
		CombatEvents.emit_event("status_burst", {"target": self, "source": source, "status": status_id})
		return apply_status(def.on_max_status, -1.0, -1.0, source)
	if def.max_life_loss_per_stack > 0.0:
		life = minf(life, max_life())
		health_changed.emit(life, max_life())
	if def.disables_actions:
		stunned.emit(status.remaining(status_id))
	status_applied.emit(status_id, source)
	status_changed.emit()
	return true


## FP-09c: fire damage this combatant dealt burns away one stack of each `cleansed_by_fire` status
## (Blight), at most every 0.5 s.
func fire_cleanse() -> void:
	if _fire_cleanse_cd > 0.0:
		return
	var done := false
	for sid in status.ids():
		if DB.status(sid).cleansed_by_fire:
			status.remove_stack(sid)
			done = true
	if done:
		_fire_cleanse_cd = 0.5
		status_changed.emit()


func has_status(status_id: String) -> bool:
	return status.has(status_id)


func remove_status(status_id: String) -> void:
	if status.has(status_id):
		status.remove(status_id)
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
	_fire_cleanse_cd = maxf(0.0, _fire_cleanse_cd - dt)
	if barrier > 0.0:
		barrier_time -= dt
		if barrier_time <= 0.0:
			barrier = 0.0
			barrier_changed.emit(barrier)
	var regen := life_regen_rate()
	if regen > 0.0 and life < max_life():
		heal(regen * dt, true)
	var mregen := stats.get_stat("mana_regen")
	if mregen > 0.0 and mana < max_mana():
		restore_mana(mregen * dt)
	stagger = max(0.0, stagger - max_life() * 0.05 * dt)
	var before := status.ids().size()
	var dots := status.tick(dt)
	var dot := 0.0
	var dot_type := ""
	var best := 0.0
	for t in dots:
		var v: float = dots[t]
		dot += v
		if v > best:
			best = v
			dot_type = t
	if dot > 0.0:
		_dot_accum += dot
		if _dot_accum >= 1.0 or life - _dot_accum <= 0.0:
			var killer: Combatant = null
			if life - _dot_accum <= 0.0:
				for sid in status.ids():
					killer = status.source_of(sid)
					if killer != null:
						break
			apply_damage(_dot_accum, dot_type, killer)
			_dot_accum = 0.0
			if dead and team != "player":
				# Day 13: DoT kills are kill events too (legendary effects, quests via EventBus are unchanged)
				CombatEvents.emit_event("enemy_killed", {"source": killer, "target": self, "dot": true})
	if status.ids().size() != before:
		status_changed.emit()


func status_stacks(status_id: String) -> int:
	return status.stacks(status_id)


func status_list() -> Array:
	return status.ids()
