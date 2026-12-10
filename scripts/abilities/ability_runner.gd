class_name AbilityRunner
extends Node
## Skill activation for the player: costs, cooldowns, use time from attack/cast speed,
## buff lifetimes. The effect itself is delegated to SkillExecutor.

signal skill_used(slot: int, skill: SkillDefinition, use_time: float)
signal activation_failed(reason: String)

var actor: Node3D
var combatant: Combatant
var cooldowns: Dictionary = {}  # skill_id -> remaining seconds
var buffs: Dictionary = {}  # buff id -> remaining seconds


func _process(delta: float) -> void:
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


func cooldown_left(skill_id: String) -> float:
	return float(cooldowns.get(skill_id, 0.0))


func cost_of(skill: SkillDefinition, mods: Dictionary) -> float:
	return skill.mana_cost * float(mods.get("mana_mult", 1.0))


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
	var mods := GameState.support_mods(slot)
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
	skill_used.emit(slot, skill, t)
	_resolve_later(skill, mods, point, t * 0.55)
	return t


func _resolve_later(skill: SkillDefinition, mods: Dictionary, point: Vector3, delay: float) -> void:
	if delay > 0.01:
		await get_tree().create_timer(delay).timeout
	if not is_instance_valid(actor) or combatant.dead:
		return
	if combatant.is_disabled() and skill.behavior != "dash":
		return
	SkillExecutor.execute(skill, mods, actor, point)


func apply_buff(id: String, stats: Dictionary, duration: float) -> void:
	buffs[id] = duration
	combatant.stats.set_source("buff:" + id, stats)
	EventBus.player_stats_changed.emit()
