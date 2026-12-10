class_name CombatFocus
extends Node
## Warden class mechanic (documentation/gameplay/classes/WARDEN.md). A 0–100 resource:
##   +GAIN_MELEE_HIT per melee attack hit that deals damage
##   +GAIN_TAKEN     per hit taken
##   +GAIN_TAUNT     per enemy taunted (Challenging Shout)
##   decays by DECAY_PER_SEC after IDLE_DELAY seconds without any of the above.
## Skills with `class_resource_spend` consume up to that much (AbilityRunner) and scale their
## `spend_bonus` by the fraction actually paid.

signal changed(value: float, maximum: float)

const MAX := 100.0
const GAIN_MELEE_HIT := 5.0
const GAIN_TAKEN := 2.0
const GAIN_TAUNT := 8.0
const IDLE_DELAY := 4.0
const DECAY_PER_SEC := 12.0
const RESOURCE_NAME := "Combat Focus"

var owner_combatant: Combatant
var value := 0.0
var _idle := 0.0


func setup(c: Combatant) -> void:
	owner_combatant = c


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("status_applied", _on_status)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("status_applied", _on_status)


func _process(delta: float) -> void:
	_idle += delta
	if _idle > IDLE_DELAY and value > 0.0:
		_set_value(value - DECAY_PER_SEC * delta)


func gain(amount: float) -> void:
	_idle = 0.0
	_set_value(value + amount)


## Consumes up to `amount`; returns what was actually spent.
func spend(amount: float) -> float:
	var paid := minf(value, amount)
	if paid > 0.0:
		_set_value(value - paid)
		CombatEvents.emit_event("resource_consumed", {"source": owner_combatant, "resource": "focus", "amount": paid})
	return paid


func ratio() -> float:
	return value / MAX


func _set_value(v: float) -> void:
	var nv := clampf(v, 0.0, MAX)
	if not is_equal_approx(nv, value):
		value = nv
		changed.emit(value, MAX)


func _on_hit(ctx: Dictionary) -> void:
	if owner_combatant == null or owner_combatant.dead:
		return
	var hit: HitData = ctx.get("hit")
	if ctx.get("target") == owner_combatant:
		gain(GAIN_TAKEN)
	elif ctx.get("source") == owner_combatant and hit != null and hit.is_attack and hit.tags.has("melee"):
		var dealt := 0.0
		for v in ctx.get("dealt", {}).values():
			dealt += float(v)
		if dealt > 0.0:
			gain(GAIN_MELEE_HIT)


func _on_status(ctx: Dictionary) -> void:
	if ctx.get("source") == owner_combatant and ctx.get("status") == "taunted":
		gain(GAIN_TAUNT)
