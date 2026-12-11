class_name ArcaneEnergy
extends ClassMechanic
## Arcanist class mechanic (documentation/gameplay/classes/ARCANIST.md).
##
## Every Arcanist spell of an element (fire, cold, lightning = the skill's damage_type) is a cast.
##  * A cast whose element differs from the previous cast's is RESONANT: +GAIN_RESONANT Energy,
##    +MANA_ON_RESONANT mana, and the element joins the resonance chain (each element once, newest last).
##  * Repeating the element is a plain cast: +GAIN_REPEAT Energy, the chain collapses to that element.
##  * Resonance = number of elements in the chain (1–3). Spells get RESONANCE_MORE % more damage per
##    resonance above 1 (+ "resonance_more" stat per level), the cast that raises it included.
##  * After IDLE_DELAY s without a cast the chain fades and Energy decays by DECAY_PER_SEC.
##  * The spender (Arcane Overload, class_resource_spend > 0) pays up to its spend in Energy
##    (AbilityRunner) and DISCHARGES the chain: its damage is split evenly across the chained elements
##    and it inflicts up to two ailments (priority burn > shock > freeze; cold damage always chills);
##    then the chain is empty. Without a chain it is pure lightning.

const MAX := 100.0
const ELEMENTS := ["fire", "cold", "lightning"]
const AILMENT := {"fire": "burn", "cold": "freeze", "lightning": "shock"}
const GAIN_RESONANT := 20.0
const GAIN_REPEAT := 6.0
const MANA_ON_RESONANT := 3.0
const RESONANCE_MORE := 8.0
const IDLE_DELAY := 5.0
const DECAY_PER_SEC := 10.0
const RESOURCE_NAME := "Arcane Energy"

## Elements of the current resonance chain, oldest first (no duplicates, at most 3).
var chain: Array[String] = []
var last_element := ""
var resonant_casts := 0
var discharges := 0
## Elements discharged by the last Overload (tests, HUD flash).
var last_discharge: Array[String] = []


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.62, 0.45, 1.0)


func resource_key() -> String:
	return "arcane_energy"


func resonance() -> int:
	return chain.size()


func hud_text() -> String:
	var names: Array[String] = []
	for e in chain:
		names.append(e.capitalize())
	var s := "%s  %d" % [RESOURCE_NAME, int(value)]
	if not names.is_empty():
		s += "   Resonance %d: %s" % [chain.size(), " > ".join(names)]
	return s


## Element of a skill for resonance purposes ("" = not an Arcanist element spell).
static func element_of(skill: SkillDefinition) -> String:
	if skill == null or not skill.has_tag("spell") or not skill.damage_type in ELEMENTS:
		return ""
	if skill.base_damage_max <= 0.0:
		return ""
	return skill.damage_type


func _tick(_delta: float) -> void:
	if _idle > idle_delay and not chain.is_empty():
		chain.clear()
		last_element = ""


## Resonance bonus in % more damage for a chain of `level` elements.
func resonance_more(level: int) -> float:
	return float(maxi(level - 1, 0)) * (RESONANCE_MORE + stat("resonance_more"))


## Registers a cast of `element`; returns true when it was resonant.
func register_cast(element: String) -> bool:
	var resonant := last_element != "" and last_element != element
	if resonant:
		chain.erase(element)
		chain.append(element)
		resonant_casts += 1
		var bonus := stat("resonance_%s_energy" % element)
		gain(GAIN_RESONANT + bonus)
		if owner_combatant != null:
			owner_combatant.restore_mana(MANA_ON_RESONANT)
	else:
		chain.clear()
		chain.append(element)
		gain(GAIN_REPEAT)
	last_element = element
	_idle = 0.0
	return resonant


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if skill.class_resource_spend > 0.0:
		_discharge(skill, mods)
		return
	var e := element_of(skill)
	if e == "":
		return
	var resonant := register_cast(e)
	var more := resonance_more(chain.size())
	if more > 0.0:
		add_mod(mods, "damage_more", more)
	mods["resonant"] = resonant
	if resonant:
		_cast_feedback(e)


## Arcane Overload: split damage across the chain, add each element's ailment, clear the chain.
func _discharge(skill: SkillDefinition, mods: Dictionary) -> void:
	var elems: Array[String] = chain.duplicate()
	if elems.is_empty():
		elems = ["lightning"]
	last_discharge = elems.duplicate()
	discharges += 1
	mods["split_types"] = elems.duplicate()
	var more := resonance_more(chain.size())
	if more > 0.0:
		add_mod(mods, "damage_more", more)
	# ailments in priority order burn > shock > freeze: a full chain inflicts burn + shock (the
	# Overload reaction) and its cold share still chills
	var ailments: Array[String] = []
	for e in ["fire", "lightning", "cold"]:
		if elems.has(e):
			ailments.append(str(AILMENT[e]))
	# primary ailment uses the skill's chance (+ spend bonus), the second one the same chance
	mods["status_override"] = ailments[0]
	if ailments.size() > 1:
		var chance := skill.status_chance + float(mods.get("status_chance_add", 0.0))
		mods["extra_status"] = ailments[1]
		mods["extra_status_chance"] = chance
	chain.clear()
	last_element = ""
	_idle = 0.0


func _cast_feedback(element: String) -> void:
	if owner_combatant == null:
		return
	var a := owner_combatant.actor()
	if a == null or not a.is_inside_tree():
		return
	var col: Color = SkillVfx.ELEMENT_COLORS.get(element, Color.WHITE)
	Vfx.ring(a, a.global_position, 1.2 + 0.4 * chain.size(), Color(col, 0.8), 0.3, 0.15)
	Vfx.sparks(a, a.global_position + Vector3(0, 1.4, 0), col, 6 + 4 * chain.size(), 2.5, 0.4, -1.0)
	Sfx.play("arcane", a.global_position, -10.0, 0.1, 2)
