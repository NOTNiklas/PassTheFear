class_name ShadowResonance
extends ClassMechanic
## Shadowblade class mechanic (documentation/gameplay/classes/SHADOWBLADE.md). Shadow Energy 0–100:
##   +GAIN_CRIT     per critical hit you deal
##   +GAIN_MARKED   per hit on an enemy carrying your Shadow Mark (before Phantom Burst consumes it)
##   +GAIN_STEP     per enemy struck by Phantom Step
##   +GAIN_KILL     per enemy you kill
##   decays by DECAY_PER_SEC after IDLE_DELAY seconds without a gain.
## Spender (Blood Blade, class_resource_spend 40): pays up to 40 Energy for up to +60 % more damage
## (spend_bonus) and summons one SHADOW COPY per COPY_COST Energy paid (+ "shadow_copy_add" at a full
## spend). Copies appear beside the enemies around the strike and repeat it at COPY_MULT damage
## (+ "shadow_copy_damage" %). ShadowCopy (scripts/classes/shadow_copy.gd) draws and resolves them.
## Umbral Cascade (FP-01) spends up to 100 the same way; its copies seek enemies within 8 m of the player.
##
## Mastery mechanics (FP-01, passive stats; one mastery per character):
##   Nightstalker  step_marks: Phantom Step brands every enemy it cuts with a Shadow Mark (8 s);
##                 marked_kill_resets_step: killing a marked enemy readies Phantom Step.
##   Venom Master  venom_burst: a poisoned enemy you kill bursts – chaos damage VENOM_FLAT (+10 % per level)
##                 + VENOM_LIFE of its maximum life to every enemy within VENOM_RADIUS, and poisons them.
##                 Burst kills can burst again, at most VENOM_CHAIN deep.
##   Phantom       shadow_copy_add / shadow_copy_damage (above).

const MAX := 100.0
const GAIN_CRIT := 12.0
const GAIN_MARKED := 5.0
const GAIN_STEP := 8.0
const GAIN_KILL := 8.0
const IDLE_DELAY := 4.0
const DECAY_PER_SEC := 10.0
const COPY_COST := 20.0
const COPY_MULT := 0.5
const RESOURCE_NAME := "Shadow Energy"
const MARK_SECONDS := 8.0
const VENOM_RADIUS := 3.0
const VENOM_FLAT := 6.0
const VENOM_LIFE := 0.12
const VENOM_CHAIN := 3

var copies_summoned := 0
var marks_from_steps := 0
var step_resets := 0
var venom_bursts := 0
var _venom_depth := 0


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.55, 0.2, 0.75)


func resource_key() -> String:
	return "shadow_energy"


## Shadow copies a spend of `paid` Energy (of at most `spend`) summons.
func copies_for(paid: float, spend: float) -> int:
	var n := int(floor((paid + 0.001) / COPY_COST))
	if spend > 0.0 and paid >= spend - 0.001:
		n += int(stat("shadow_copy_add"))
	return n


func copy_mult() -> float:
	return COPY_MULT * (1.0 + stat("shadow_copy_damage") / 100.0)


func hud_text() -> String:
	var n := copies_for(minf(value, 40.0), 40.0)
	return "%s  %d%s" % [RESOURCE_NAME, int(value), ("   %d shadow cop%s ready" % [n, "y" if n == 1 else "ies"]) if n > 0 else ""]


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit, 5)  # before ReactionManager (-10) consumes the mark
	CombatEvents.subscribe("critical_hit", _on_crit)
	CombatEvents.subscribe("enemy_killed", _on_kill)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("critical_hit", _on_crit)
	CombatEvents.unsubscribe("enemy_killed", _on_kill)


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if skill.class_resource_spend <= 0.0:
		return
	var paid := float(mods.get("resource_ratio", 0.0)) * skill.class_resource_spend
	var n := copies_for(paid, skill.class_resource_spend)
	if n > 0:
		mods["shadow_copies"] = n
		mods["shadow_copy_mult"] = copy_mult()
		copies_summoned += n


func _mine(ctx: Dictionary) -> bool:
	return owner_combatant != null and not owner_combatant.dead and ctx.get("source") == owner_combatant


func _on_hit(ctx: Dictionary) -> void:
	if not _mine(ctx):
		return
	var tgt: Combatant = ctx.get("target")
	var hit: HitData = ctx.get("hit")
	if hit != null and hit.skill_id == "phantom_step":
		gain(GAIN_STEP)
	if tgt != null and is_instance_valid(tgt) and tgt.has_status("mark_shadow"):
		gain(GAIN_MARKED)
	elif hit != null and hit.skill_id == "phantom_step" and stat("step_marks") > 0.0 and tgt != null \
			and is_instance_valid(tgt) and not tgt.dead:
		# Nightstalker: the step leaves its brand (after the marked-hit gain, so the step itself earns no bonus)
		if tgt.apply_status("mark_shadow", -1.0, MARK_SECONDS, owner_combatant):
			marks_from_steps += 1


func _on_crit(ctx: Dictionary) -> void:
	if _mine(ctx):
		gain(GAIN_CRIT)


func _on_kill(ctx: Dictionary) -> void:
	if not _mine(ctx):
		return
	gain(GAIN_KILL)
	var tgt: Combatant = ctx.get("target")
	if tgt == null or not is_instance_valid(tgt):
		return
	if stat("marked_kill_resets_step") > 0.0 and tgt.has_status("mark_shadow"):
		var a := owner_combatant.actor()
		var runner: AbilityRunner = a.get("runner") if a != null else null
		if runner != null and runner.cooldown_left("phantom_step") > 0.0:
			runner.reset_cooldown("phantom_step")
			step_resets += 1
	if stat("venom_burst") > 0.0 and tgt.has_status("poison") and _venom_depth < VENOM_CHAIN:
		_venom_burst(tgt)


## Venom Master: the poisoned corpse bursts over its neighbours.
func _venom_burst(dead: Combatant) -> void:
	var a := dead.actor()
	if a == null or not a.is_inside_tree():
		return
	var at := a.global_position
	var lvl := owner_combatant.level
	var dmg := VENOM_FLAT * (1.0 + 0.1 * (lvl - 1)) + VENOM_LIFE * dead.max_life()
	venom_bursts += 1
	_venom_depth += 1
	Vfx.ring(a, at, VENOM_RADIUS, Color(0.45, 0.8, 0.25), 0.45, 0.3)
	Vfx.sparks(a, at + Vector3(0, 0.6, 0), Color(0.5, 0.85, 0.3), 26, 3.5, 0.6, 1.2)
	Sfx.play(Sfx.element_sound("chaos"), at, -4.0)
	for hb in HitQuery.hurtboxes_in_radius(a, at, VENOM_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c == dead or c.dead:
			continue
		var hit := HitData.new()
		hit.source = owner_combatant
		hit.skill_id = "venom_burst"
		hit.damage = {"chaos": dmg}
		hit.tags = PackedStringArray(["venom_burst", "chaos"])
		hit.can_be_evaded = false
		hit.attacker_level = lvl
		hit.origin = at
		c.take_hit(hit)
		if not c.dead:
			c.apply_status("poison", dmg * 0.25, 4.0, owner_combatant)
	_venom_depth -= 1
