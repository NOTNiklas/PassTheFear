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
## Masteries (FP-02, mutually exclusive passive notables):
##   Pyromancer   resonance_fire_energy: resonant fire spells grant more Energy.
##   Cryomancer   shatter: a frozen or chilled enemy you kill shatters – cold damage SHATTER_FLAT (+10 % per level)
##                + SHATTER_LIFE of its maximum life to every enemy within SHATTER_RADIUS, which are chilled.
##                Shatter kills can shatter again, at most SHATTER_CHAIN deep. resonance_cold_energy.
##   Stormcaller  storm_bolt: every resonant cast calls a bolt onto the nearest enemy within STORM_RANGE of
##                the caster – lightning STORM_FLAT (+12 % per level) per resonating element, STORM_SHOCK %
##                shock chance. resonance_lightning_energy.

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
const SHATTER_RADIUS := 3.0
const SHATTER_FLAT := 8.0
const SHATTER_LIFE := 0.15
const SHATTER_CHAIN := 3
const STORM_RANGE := 12.0
const STORM_FLAT := 5.0
const STORM_SHOCK := 50.0

## Elements of the current resonance chain, oldest first (no duplicates, at most 3).
var chain: Array[String] = []
var last_element := ""
var resonant_casts := 0
var discharges := 0
## Elements discharged by the last Overload (tests, HUD flash).
var last_discharge: Array[String] = []
var shatters := 0
var storm_bolts := 0
var _shatter_depth := 0


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func _ready() -> void:
	CombatEvents.subscribe("enemy_killed", _on_kill)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("enemy_killed", _on_kill)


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
		if stat("storm_bolt") > 0.0:
			_storm_bolt(chain.size())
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


func _mine(ctx: Dictionary) -> bool:
	return owner_combatant != null and not owner_combatant.dead and ctx.get("source") == owner_combatant


func _on_kill(ctx: Dictionary) -> void:
	if not _mine(ctx) or stat("shatter") <= 0.0 or _shatter_depth >= SHATTER_CHAIN:
		return
	var tgt: Combatant = ctx.get("target")
	if tgt != null and is_instance_valid(tgt) and (tgt.has_status("freeze") or tgt.has_status("chill")):
		_shatter(tgt)


## Cryomancer: the frozen corpse bursts into shards that cut and chill its neighbours.
func _shatter(dead: Combatant) -> void:
	var a := dead.actor()
	if a == null or not a.is_inside_tree():
		return
	var at := a.global_position
	var lvl := owner_combatant.level
	var dmg := SHATTER_FLAT * (1.0 + 0.1 * (lvl - 1)) + SHATTER_LIFE * dead.max_life()
	shatters += 1
	_shatter_depth += 1
	var col := Color(0.6, 0.9, 1.0)
	Vfx.ring(a, at, SHATTER_RADIUS, col, 0.4, 0.25)
	Vfx.sparks(a, at + Vector3(0, 0.8, 0), col, 30, 5.0, 0.5, 2.0)
	Sfx.play(Sfx.element_sound("cold"), at, -4.0)
	for hb in HitQuery.hurtboxes_in_radius(a, at, SHATTER_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c == dead or c.dead:
			continue
		var hit := _hit("shatter", {"cold": dmg}, at)
		c.take_hit(hit)
		if not c.dead:
			c.apply_status("chill", -1.0, -1.0, owner_combatant)
	_shatter_depth -= 1


## Stormcaller: a resonant cast calls lightning onto the nearest enemy.
func _storm_bolt(resonance_level: int) -> void:
	var a := owner_combatant.actor() if owner_combatant != null else null
	if a == null or not a.is_inside_tree():
		return
	var from := a.global_position
	var best: Combatant = null
	var best_d := INF
	for hb in HitQuery.hurtboxes_in_radius(a, from, STORM_RANGE, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c.dead:
			continue
		var d := from.distance_to((hb.actor as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = c
	if best == null:
		return
	var at := (best.actor() as Node3D).global_position
	var lvl := owner_combatant.level
	var hit := _hit("storm_bolt", {"lightning": STORM_FLAT * (1.0 + 0.12 * (lvl - 1)) * maxi(resonance_level, 1)}, at)
	hit.status_effect = "shock"
	hit.status_chance = STORM_SHOCK
	storm_bolts += 1
	var col := Color(0.75, 0.8, 1.0)
	Vfx.lightning(a, at + Vector3(0, 9.0, 0), at + Vector3(0, 0.3, 0), col)
	Vfx.flash(a, at + Vector3(0, 0.5, 0), 1.4, col, 0.2)
	Vfx.ring(a, at, 1.6, col, 0.3, 0.1)
	Sfx.play(Sfx.element_sound("lightning"), at, -5.0)
	best.take_hit(hit)


func _hit(skill_id: String, damage: Dictionary, at: Vector3) -> HitData:
	var hit := HitData.new()
	hit.source = owner_combatant
	hit.skill_id = skill_id
	hit.damage = damage
	hit.tags = PackedStringArray([skill_id, str(damage.keys()[0])])
	hit.can_be_evaded = false
	hit.attacker_level = owner_combatant.level
	hit.origin = at
	return hit
