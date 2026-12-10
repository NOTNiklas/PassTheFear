class_name AbilityRunner
extends Node
## Skill activation for the player: costs, cooldowns, use time from attack/cast speed,
## action phases, buff lifetimes. The effect itself is delegated to SkillExecutor.
##
## Action phases of one use (fractions from SkillDefinition):
##   STARTUP  [0, impact)            – cancelable by dodge: the effect never happens
##   ACTIVE   [impact, impact+active) – effect resolves at impact; melee hitboxes stay live
##   RECOVERY [.., use_time)          – cancelable by dodge (only the animation/lock ends)

enum Phase { NONE, STARTUP, ACTIVE, RECOVERY }

signal skill_used(slot: int, skill: SkillDefinition, use_time: float)
signal activation_failed(reason: String)

var actor: Node3D
var combatant: Combatant
var cooldowns: Dictionary = {}  # skill_id -> remaining seconds
var buffs: Dictionary = {}  # buff id -> remaining seconds
var _action_seq := 0  # increments per activation; a pending effect only resolves if still current
var _action_skill: SkillDefinition = null
var _action_t := 0.0
var _action_time := 0.0


func _process(delta: float) -> void:
	if _action_skill != null:
		_action_t += delta
		if _action_t >= _action_time:
			_action_skill = null
	for k in cooldowns.keys():
		cooldowns[k] = float(cooldowns[k]) - delta
		if cooldowns[k] <= 0.0:
			cooldowns.erase(k)
	for b in buffs.keys():
		buffs[b] = float(buffs[b]) - delta
		if buffs[b] <= 0.0:
			buffs.erase(b)
			combatant.stats.remove_source("buff:" + b)
			EventBus.player_stats_changed.emit()


## Current phase of the running action.
func phase() -> int:
	if _action_skill == null:
		return Phase.NONE
	var impact := _action_time * _action_skill.impact_fraction
	if _action_t < impact:
		return Phase.STARTUP
	if _action_t < impact + _action_time * _action_skill.active_fraction:
		return Phase.ACTIVE
	return Phase.RECOVERY


## Cancels the running action. During STARTUP the pending effect is dropped (costs are not
## refunded). Returns the phase that was cancelled.
func cancel_action() -> int:
	var ph := phase()
	if ph == Phase.STARTUP:
		_action_seq += 1  # invalidates the pending effect
	if is_instance_valid(actor):
		for child in actor.get_children():
			if child is Hitbox:
				child.queue_free()  # the active window ends with the action
	_action_skill = null
	return ph


func cooldown_left(skill_id: String) -> float:
	return float(cooldowns.get(skill_id, 0.0))


func cost_of(skill: SkillDefinition, mods: Dictionary) -> float:
	return skill.mana_cost_at(int(mods.get("skill_level", 1))) * float(mods.get("mana_mult", 1.0))


func use_time(skill: SkillDefinition, mods: Dictionary) -> float:
	var speed := 1.0
	if skill.is_attack():
		speed = float(combatant.weapon.get("attack_speed", 1.3)) / 1.3
	else:
		speed = 1.0 + combatant.stats.get_stat("cast_speed") / 100.0
	speed *= 1.0 + float(mods.get("cast_speed_inc", 0.0)) / 100.0
	return skill.cast_time / max(speed, 0.1)


## Returns the use time (seconds) when the skill started, or -1 when it could not be used.
func activate(slot: int, point: Vector3) -> float:
	var skill := GameState.skill_in_slot(slot)
	if skill == null:
		return -1.0
	var mods := GameState.activation_mods(slot)
	if cooldown_left(skill.skill_id) > 0.0:
		activation_failed.emit("cooldown")
		return -1.0
	var cost := cost_of(skill, mods)
	if not combatant.pay(cost):
		activation_failed.emit("mana")
		EventBus.message.emit("Not enough mana", Color(0.4, 0.6, 1.0))
		return -1.0
	if skill.cooldown > 0.0:
		cooldowns[skill.skill_id] = skill.cooldown * float(mods.get("cooldown_mult", 1.0)) / \
			(1.0 + combatant.stats.get_stat("cooldown_recovery") / 100.0)
	var t := use_time(skill, mods)
	_action_seq += 1
	_action_skill = skill
	_action_t = 0.0
	_action_time = t
	skill_used.emit(slot, skill, t)
	CombatEvents.emit_event("skill_activated", {"source": combatant, "skill": skill, "slot": slot})
	if cost > 0.0:
		CombatEvents.emit_event("resource_consumed", {"source": combatant, "resource": "mana", "amount": cost})
	_resolve_later(skill, mods, point, t * skill.impact_fraction, t * skill.active_fraction, _action_seq)
	return t


func _resolve_later(skill: SkillDefinition, mods: Dictionary, point: Vector3, delay: float, active: float,
		seq: int) -> void:
	if delay > 0.01:
		await get_tree().create_timer(delay).timeout
	if not is_instance_valid(actor) or combatant.dead or seq != _action_seq:
		return
	if combatant.is_disabled() and skill.behavior != "dash":
		return
	SkillExecutor.execute(skill, mods, actor, point, active)


func apply_buff(id: String, stats: Dictionary, duration: float) -> void:
	buffs[id] = duration
	combatant.stats.set_source("buff:" + id, stats)
	EventBus.player_stats_changed.emit()
