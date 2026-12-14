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
## FP-07 masteries (mutually exclusive notables, stats from the passive tree):
##   warmaster:    a melee attack used at RHYTHM_FOCUS+ Focus deals RHYTHM_MORE % more damage (War Rhythm);
##                 melee hits grant WARMASTER_GAIN more Focus; a Counter readies Challenging Shout.
##   earthbreaker: the first hit of Ground Breaker or Shattering Blow sends an aftershock AFTERSHOCK_DELAY s
##                 later: AFTERSHOCK_PCT of that hit as physical damage within AFTERSHOCK_REACH m, and Brittle.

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
const RHYTHM_FOCUS := 50.0
const RHYTHM_MORE := 25.0
const WARMASTER_GAIN := 3.0
const EARTH_SKILLS := ["ground_breaker", "shattering_blow"]
const AFTERSHOCK_DELAY := 0.5
const AFTERSHOCK_PCT := 0.5
const AFTERSHOCK_REACH := 3.5

## Seconds left in which the next melee attack is a Counter (0 = closed).
var counter_window := 0.0
var counters := 0
var rhythms := 0
var shout_resets := 0
var aftershocks := 0
var aftershock_damage := 0.0
## Earthbreaker: armed by an earth skill's activation, spent by its first hit.
var _armed := false
var _pending: Array[Dictionary] = []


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
	if owner_combatant == null or owner_combatant.dead:
		_pending.clear()
		return
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i]["t"] = float(_pending[i]["t"]) - delta
		if float(_pending[i]["t"]) <= 0.0:
			var job: Dictionary = _pending[i]
			_pending.remove_at(i)
			_aftershock(job["at"], float(job["dmg"]))


## Passive "focus_gain_inc" scales every gain.
func gain_scaled(amount: float) -> void:
	gain(amount * (1.0 + stat("focus_gain_inc") / 100.0))


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if stat("earthbreaker") > 0.0 and skill.skill_id in EARTH_SKILLS:
		_armed = true
	# War Rhythm reads Focus as it was before the skill's own spend (AbilityRunner spends before this hook)
	var before := value + float(mods.get("resource_ratio", 0.0)) * skill.class_resource_spend
	if stat("warmaster") > 0.0 and skill.is_attack() and skill.has_tag("melee") and before >= RHYTHM_FOCUS:
		rhythms += 1
		add_mod(mods, "damage_more", RHYTHM_MORE)
		mods["war_rhythm"] = true
	if counter_window > 0.0 and skill.is_attack() and skill.has_tag("melee"):
		counter_window = 0.0
		counters += 1
		add_mod(mods, "damage_more", COUNTER_MORE)
		mods["counter"] = true
		gain_scaled(COUNTER_FOCUS)
		if stat("warmaster") > 0.0:
			var runner = _runner()
			if runner != null and runner.cooldown_left("challenging_shout") > 0.0:
				runner.reset_cooldown("challenging_shout")
				shout_resets += 1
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
			gain_scaled(GAIN_MELEE_HIT + (WARMASTER_GAIN if stat("warmaster") > 0.0 else 0.0))
	if _armed and ctx.get("source") == owner_combatant and hit != null and hit.skill_id in EARTH_SKILLS:
		var tgt: Combatant = ctx.get("target")
		var ta: Node3D = tgt.actor() if tgt != null and is_instance_valid(tgt) else null
		if ta != null and ta.is_inside_tree() and _total(ctx) > 0.0:
			_armed = false
			_pending.append({"t": AFTERSHOCK_DELAY, "at": ta.global_position, "dmg": _total(ctx) * AFTERSHOCK_PCT})


func _on_blocked(ctx: Dictionary) -> void:
	if owner_combatant == null or owner_combatant.dead or ctx.get("target") != owner_combatant:
		return
	gain_scaled(GAIN_BLOCK + stat("focus_on_block"))
	counter_window = COUNTER_WINDOW


func _on_status(ctx: Dictionary) -> void:
	if ctx.get("source") == owner_combatant and ctx.get("status") == "taunted":
		gain_scaled(GAIN_TAUNT)


func _runner():
	var a := owner_combatant.actor() if owner_combatant != null else null
	return a.get("runner") if a != null else null


## Earthbreaker: the ground answers the blow a moment later.
func _aftershock(at: Vector3, dmg: float) -> void:
	var a := owner_combatant.actor()
	if a == null or not a.is_inside_tree():
		return
	aftershocks += 1
	Vfx.ring(a, at, AFTERSHOCK_REACH, Color(0.85, 0.6, 0.3), 0.4, 0.3)
	Vfx.sparks(a, at + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.3), 24, 4.0, 0.5, 4.0)
	Sfx.play("slam", at, -5.0)
	for hb in HitQuery.hurtboxes_in_radius(a, at, AFTERSHOCK_REACH, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c.dead:
			continue
		var hit := HitData.new()
		hit.source = owner_combatant
		hit.skill_id = "aftershock"
		hit.damage = {"physical": dmg}
		hit.tags = PackedStringArray(["aftershock", "physical", "area"])
		hit.can_be_evaded = false
		hit.attacker_level = owner_combatant.level
		hit.origin = at
		aftershock_damage += c.take_hit(hit)
		if not c.dead:
			c.apply_status("brittle", -1.0, -1.0, owner_combatant)


static func _total(ctx: Dictionary) -> float:
	var dealt := 0.0
	for v in ctx.get("dealt", {}).values():
		dealt += float(v)
	return dealt
