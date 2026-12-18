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
## Trigger modifiers: slot -> msec when the slot may trigger again.
var _trigger_ready: Dictionary = {}
var triggered_count := 0


func _ready() -> void:
	for ev in SupportDefinition.TRIGGER_EVENTS:
		CombatEvents.subscribe(ev, _on_combat_event)


func _exit_tree() -> void:
	for ev in SupportDefinition.TRIGGER_EVENTS:
		CombatEvents.unsubscribe(ev, _on_combat_event)


## Trigger family: a socketed skill casts itself (free, no animation lock) when its event is
## caused by this combatant. Internal cooldown per slot; the cast is deferred one physics frame
## so it never runs inside the damage pipeline that raised the event.
func _on_combat_event(ctx: Dictionary) -> void:
	if combatant == null or combatant.dead:
		return
	var defensive: bool = ctx.get("event", "") in SupportDefinition.DEFENSIVE_EVENTS
	# a block / low life happens TO the player: aim back at whoever caused it
	if (ctx.get("target") if defensive else ctx.get("source")) != combatant:
		return
	var tgt: Combatant = ctx.get("source") if defensive else ctx.get("target")
	var ta: Node3D = tgt.actor() if tgt != null and is_instance_valid(tgt) else null
	var point: Vector3 = ta.global_position if ta != null and ta.is_inside_tree() else actor.global_position
	for slot in GameState.skill_bar.size():
		var mods := GameState.activation_mods(slot)
		if str(mods.get("trigger_event", "")) != ctx.get("event", ""):
			continue
		if Time.get_ticks_msec() < int(_trigger_ready.get(slot, 0)):
			continue
		_trigger_ready[slot] = Time.get_ticks_msec() + int(float(mods.get("trigger_cooldown", 1.0)) * 1000.0)
		_trigger_cast.call_deferred(slot, mods, point)


func _trigger_cast(slot: int, mods: Dictionary, point: Vector3) -> void:
	var skill := GameState.skill_in_slot(slot)
	if skill == null or not is_instance_valid(actor) or combatant.dead or combatant.is_disabled():
		return
	triggered_count += 1
	mods["_triggered"] = true
	SkillExecutor.execute(skill, mods, actor, point, 0.0)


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


## Makes a skill ready at once (FP-01 Nightstalker: a marked kill readies Phantom Step).
func reset_cooldown(skill_id: String) -> void:
	cooldowns.erase(skill_id)


## The player's class mechanic node (ClassMechanic) or null.
func class_mechanic() -> ClassMechanic:
	return actor.get("class_resource") as ClassMechanic if actor != null else null


## Class resource spenders: pays up to `class_resource_spend` and adds `spend_bonus` × paid fraction
## to the activation mods (mods["resource_ratio"] = fraction).
func _spend_class_resource(skill: SkillDefinition, mods: Dictionary) -> void:
	if skill.class_resource_spend <= 0.0:
		return
	var res := class_mechanic()
	if res == null:
		return
	var r: float = res.spend(skill.class_resource_spend) / skill.class_resource_spend
	mods["resource_ratio"] = r
	for k in skill.spend_bonus:
		mods[k] = float(mods.get(k, 0.0)) + float(skill.spend_bonus[k]) * r


## Life paid on use: a sacrifice modifier plus the skill's own life cost (percent of maximum life).
func sacrifice_cost(mods: Dictionary, skill: SkillDefinition = null) -> float:
	var pct := float(mods.get("sacrifice_life_pct", 0.0)) + (skill.life_cost_pct if skill != null else 0.0)
	return combatant.max_life() * pct / 100.0


## Whether the activation can be paid now: mana (or life under Blood Magic), a class mechanic's exchange
## (Crimson Pact pays missing mana with life), and the life cost.
func can_afford(skill: SkillDefinition, mods: Dictionary) -> bool:
	var life_cost := sacrifice_cost(mods, skill)
	if life_cost > 0.0 and combatant.life - life_cost < 1.0:
		return false
	var cost := cost_of(skill, mods)
	if combatant.can_pay(cost):
		return true
	var mech := class_mechanic()
	return mech != null and mech.can_cover(cost, life_cost)


func cost_of(skill: SkillDefinition, mods: Dictionary) -> float:
	if LegendaryEffects.free_casts(combatant):
		return 0.0  # FP-10h: the Tidebound Diadem's tide surge
	var cost := skill.mana_cost_at(int(mods.get("skill_level", 1))) * float(mods.get("mana_mult", 1.0))
	if combatant != null and skill.damage_type == "fire" and skill.has_tag("spell"):
		cost *= 1.0 + combatant.stats.get_stat("fire_spell_cost") / 100.0  # FP-07 Volcanic Heart
	return maxf(0.0, cost)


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
	var life_cost := sacrifice_cost(mods, skill)
	if life_cost > 0.0 and combatant.life - life_cost < 1.0:
		activation_failed.emit("life")
		EventBus.message.emit("Not enough life to sacrifice", Color(0.9, 0.2, 0.2))
		return -1.0
	if not combatant.pay(cost) and (class_mechanic() == null or not class_mechanic().pay_shortfall(cost, life_cost)):
		activation_failed.emit("mana")
		EventBus.message.emit("Not enough mana", Color(0.4, 0.6, 1.0))
		return -1.0
	_spend_class_resource(skill, mods)
	mods["target_point"] = point  # FP-03: mechanics that look at the aim (Bone Explosion's remains)
	var mech := class_mechanic()
	if mech != null:
		mech.modify_activation(skill, mods)  # resonance bonuses, discharges, counters, shadow copies
	if life_cost > 0.0:
		combatant.life -= life_cost
		combatant.health_changed.emit(combatant.life, combatant.max_life())
		CombatEvents.emit_event("resource_consumed", {"source": combatant, "resource": "life", "amount": life_cost})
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
