class_name CombatFocus
extends ClassMechanic
## Warden class mechanic (documentation/gameplay/classes/WARDEN.md). A 0–100 resource:
##   +GAIN_MELEE_HIT     per melee attack hit that deals damage
##   +GAIN_TAKEN         per hit taken (+GAIN_HEAVY_TAKEN instead for a hit of ≥ 10 % maximum life)
##   +GAIN_BLOCK         per blocked hit (+ "focus_on_block" stat); a block opens the Counter window
##   +GAIN_TAUNT         per enemy taunted (Challenging Shout)
##   decays by DECAY_PER_SEC after IDLE_DELAY seconds without any of the above.
## Skills with `class_resource_spend` consume up to that much (AbilityRunner) and scale their
## `spend_bonus` by the fraction actually paid.
## Counter (VS-02f): the first melee attack within COUNTER_WINDOW seconds after a block is a Counter:
## COUNTER_MORE % more damage and +COUNTER_FOCUS Focus.

const MAX := 100.0
const GAIN_MELEE_HIT := 5.0
const GAIN_TAKEN := 2.0
const GAIN_HEAVY_TAKEN := 6.0
const HEAVY_HIT_RATIO := 0.10
const GAIN_BLOCK := 6.0
const GAIN_TAUNT := 8.0
const IDLE_DELAY := 4.0
const DECAY_PER_SEC := 12.0
const COUNTER_WINDOW := 2.5
const COUNTER_MORE := 50.0
const COUNTER_FOCUS := 10.0
const RESOURCE_NAME := "Combat Focus"

## Seconds left in which the next melee attack is a Counter (0 = closed).
var counter_window := 0.0
var counters := 0


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.95, 0.55, 0.15)


func resource_key() -> String:
	return "focus"


func hud_text() -> String:
	return "%s  %d%s" % [RESOURCE_NAME, int(value), "   COUNTER!" if counter_window > 0.0 else ""]


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("hit_blocked", _on_blocked)
	CombatEvents.subscribe("status_applied", _on_status)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("hit_blocked", _on_blocked)
	CombatEvents.unsubscribe("status_applied", _on_status)


func _tick(delta: float) -> void:
	counter_window = maxf(0.0, counter_window - delta)


## Passive "focus_gain_inc" scales every gain.
func gain_scaled(amount: float) -> void:
	gain(amount * (1.0 + stat("focus_gain_inc") / 100.0))


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if counter_window > 0.0 and skill.is_attack() and skill.has_tag("melee"):
		counter_window = 0.0
		counters += 1
		add_mod(mods, "damage_more", COUNTER_MORE)
		mods["counter"] = true
		gain_scaled(COUNTER_FOCUS)
		if owner_combatant != null and owner_combatant.actor() != null and owner_combatant.actor().is_inside_tree():
			var a := owner_combatant.actor()
			EventBus.reaction_triggered.emit(a.global_position + Vector3(0, 2.6, 0), "Counter", Color(1.0, 0.75, 0.35))
			Vfx.ring(a, a.global_position, 1.8, Color(1.0, 0.75, 0.35), 0.3)


func _on_hit(ctx: Dictionary) -> void:
	if owner_combatant == null or owner_combatant.dead:
		return
	var hit: HitData = ctx.get("hit")
	if ctx.get("target") == owner_combatant:
		var dealt := _total(ctx)
		gain_scaled(GAIN_HEAVY_TAKEN if dealt >= owner_combatant.max_life() * HEAVY_HIT_RATIO else GAIN_TAKEN)
	elif ctx.get("source") == owner_combatant and hit != null and hit.is_attack and hit.tags.has("melee"):
		if _total(ctx) > 0.0:
			gain_scaled(GAIN_MELEE_HIT)


func _on_blocked(ctx: Dictionary) -> void:
	if owner_combatant == null or owner_combatant.dead or ctx.get("target") != owner_combatant:
		return
	gain_scaled(GAIN_BLOCK + stat("focus_on_block"))
	counter_window = COUNTER_WINDOW


func _on_status(ctx: Dictionary) -> void:
	if ctx.get("source") == owner_combatant and ctx.get("status") == "taunted":
		gain_scaled(GAIN_TAUNT)


static func _total(ctx: Dictionary) -> float:
	var dealt := 0.0
	for v in ctx.get("dealt", {}).values():
		dealt += float(v)
	return dealt
