class_name HuntersInstinct
extends ClassMechanic
## Ranger class mechanic (documentation/gameplay/classes/RANGER.md).
##
## Hunter's Instinct 0–100, every gain scaled by the "instinct_gain" stat (% increased). Master Plan §13:
## precise hits, marks and tactical positioning build it.
##  * every hit of the Ranger +GAIN_HIT; a hit loosed from FAR_SHOT m or farther (the shooter's position
##    when the shot left) +GAIN_FAR instead – keeping distance is the positioning half of the class;
##  * a critical hit +GAIN_CRIT more; a hit on an enemy carrying a Hunter's Mark (Piercing Shot) +GAIN_MARKED more;
##  * a marked quarry the Ranger kills +GAIN_QUARRY;
##  * a trap that springs (CombatEvents "trap_triggered") +GAIN_TRAP;
##  * after IDLE_DELAY s without a gain it decays by DECAY_PER_SEC.
## Volley (class_resource_spend) pays up to 100 for up to five more arrows and 40 % more damage (spend_bonus).
## Masteries (FP-04, mutually exclusive passive notables):
##   Sharpshooter      deadeye: a Piercing Shot loosed with DEADEYE_MIN or more Instinct pays DEADEYE_COST of it
##                     for DEADEYE_MORE % more damage and DEADEYE_PIERCE more pierce.
##   Trapper           trap_add (one more trap may wait), trap_snare: a sprung trap chills every enemy in its cloud
##                     (SNARE_TIME s) and feeds GAIN_SNARE more.
##   Elemental Hunter  elemental_arrows: Volley and Explosive Arrow split their damage evenly into fire, cold and
##                     lightning; each cast carries the next ailment of burn → chill → shock (+ELEMENT_CHANCE %).

const MAX := 100.0
const GAIN_HIT := 1.0
const GAIN_FAR := 3.0
const FAR_SHOT := 9.0
const GAIN_CRIT := 4.0
const GAIN_MARKED := 2.0
const GAIN_QUARRY := 10.0
const GAIN_TRAP := 6.0
const GAIN_SNARE := 6.0
const IDLE_DELAY := 4.0
const DECAY_PER_SEC := 8.0
const DEADEYE_MIN := 40.0
const DEADEYE_COST := 30.0
const DEADEYE_MORE := 80.0
const DEADEYE_PIERCE := 2
const SNARE_TIME := 2.5
const ELEMENTS := ["fire", "cold", "lightning"]
const AILMENTS := ["burn", "chill", "shock"]
const ELEMENT_CHANCE := 20.0
const RESOURCE_NAME := "Hunter's Instinct"

var far_hits := 0
var quarries := 0
var traps_sprung := 0
var deadeye_shots := 0
var _element := 0


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.62, 0.82, 0.32)


func resource_key() -> String:
	return "hunters_instinct"


func hud_text() -> String:
	var s := "%s  %d" % [RESOURCE_NAME, int(value)]
	var extra := int(floor(minf(value, MAX) / 20.0 + 0.001))
	if extra > 0:
		s += "   volley +%d" % extra
	if stat("deadeye") > 0.0 and value >= DEADEYE_MIN:
		s += "   deadeye ready"
	return s


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("enemy_killed", _on_kill)
	CombatEvents.subscribe("trap_triggered", _on_trap)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("enemy_killed", _on_kill)
	CombatEvents.unsubscribe("trap_triggered", _on_trap)


## A gain scaled by "instinct_gain".
func hunt(amount: float) -> void:
	gain(amount * (1.0 + stat("instinct_gain") / 100.0))


func _alive() -> bool:
	return owner_combatant != null and not owner_combatant.dead


func _on_hit(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	var hit: HitData = ctx.get("hit")
	var tgt: Combatant = ctx.get("target")
	if hit == null or tgt == null or not is_instance_valid(tgt):
		return
	var amount := GAIN_HIT
	var a := tgt.actor()
	if a != null and a.is_inside_tree():
		var d := Vector2(hit.origin.x, hit.origin.z).distance_to(Vector2(a.global_position.x, a.global_position.z))
		if d >= FAR_SHOT:
			amount = GAIN_FAR
			far_hits += 1
	if hit.is_crit:
		amount += GAIN_CRIT
	if tgt.has_status("mark_quarry"):
		amount += GAIN_MARKED
	hunt(amount)


func _on_kill(ctx: Dictionary) -> void:
	var tgt: Combatant = ctx.get("target")
	if ctx.get("source") != owner_combatant or not _alive() or tgt == null or not is_instance_valid(tgt):
		return
	if not tgt.has_status("mark_quarry"):
		return
	quarries += 1
	hunt(GAIN_QUARRY)
	var a := tgt.actor()
	if a != null and a.is_inside_tree():
		Vfx.sparks(a, a.global_position + Vector3(0, 1.0, 0), bar_color(), 10, 3.0, 0.5, -2.0)


func _on_trap(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	traps_sprung += 1
	var amount := GAIN_TRAP
	if stat("trap_snare") > 0.0:
		amount += GAIN_SNARE
		var caster := owner_combatant.actor()
		var at: Vector3 = ctx.get("position", Vector3.ZERO)
		var r := float(ctx.get("radius", 3.0))
		if caster != null and caster.is_inside_tree():
			for t in HitQuery.actors_in_radius(caster, at, r):
				var tc: Combatant = t.get("combatant")
				if tc != null and not tc.dead:
					tc.apply_status("chill", -1.0, SNARE_TIME, owner_combatant)
	hunt(amount)


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if skill.skill_id == "piercing_shot" and stat("deadeye") > 0.0 and value >= DEADEYE_MIN:
		spend(DEADEYE_COST)
		add_mod(mods, "damage_more", DEADEYE_MORE)
		add_mod(mods, "pierce_add", DEADEYE_PIERCE)
		mods["deadeye"] = true
		deadeye_shots += 1
	if skill.skill_id in ["arrow_volley", "explosive_arrow"] and stat("elemental_arrows") > 0.0:
		mods["split_types"] = ELEMENTS.duplicate()
		mods["status_override"] = AILMENTS[_element]
		add_mod(mods, "status_chance_add", ELEMENT_CHANCE)
		_element = (_element + 1) % AILMENTS.size()
