class_name ClassMechanic
extends Node
## Base of every class mechanic resource node on the player (Combat Focus, Arcane Energy,
## Shadow Resonance). A 0..MAX resource with an idle decay, plus two hooks the AbilityRunner calls:
##   spend(amount)                  – class resource spenders (SkillDefinition.class_resource_spend)
##   modify_activation(skill, mods) – every successful activation, after mana and the spend were paid;
##                                    a mechanic may change the activation mods (bonuses, conversions)
## HUD reads display_name(), bar_color(), hud_text() and ratio(); docs: documentation/gameplay/classes/.

signal changed(value: float, maximum: float)

## Mechanic ids used by ClassDefinition.class_mechanic.
const IDS := ["combat_focus", "arcane_energy", "shadow_resonance", "soul_energy", "hunters_instinct", "rune_resonance",
	"crimson_pact"]

var owner_combatant: Combatant
var value := 0.0
var maximum := 100.0
## Seconds without a gain before the resource decays, and the decay per second.
var idle_delay := 4.0
var decay_per_sec := 12.0
var _idle := 0.0


## Creates the mechanic node for `id` ("" or an unknown id returns null).
static func create(id: String, c: Combatant) -> ClassMechanic:
	var m: ClassMechanic = null
	match id:
		"combat_focus":
			m = CombatFocus.new()
		"arcane_energy":
			m = ArcaneEnergy.new()
		"shadow_resonance":
			m = ShadowResonance.new()
		"soul_energy":
			m = SoulEnergy.new()
		"hunters_instinct":
			m = HuntersInstinct.new()
		"rune_resonance":
			m = RuneResonance.new()
		"crimson_pact":
			m = CrimsonPact.new()
	if m != null:
		m.name = m.display_name().replace(" ", "")
		m.setup(c)
	return m


func setup(c: Combatant) -> void:
	owner_combatant = c


func display_name() -> String:
	return "Class resource"


func bar_color() -> Color:
	return Color(0.95, 0.55, 0.15)


## One HUD line: name, value and mechanic state.
func hud_text() -> String:
	return "%s  %d" % [display_name(), int(value)]


func _process(delta: float) -> void:
	_idle += delta
	if _idle > idle_delay and value > 0.0:
		_set_value(value - decay_per_sec * delta)
	_tick(delta)


## Per-frame hook for subclasses (timers, windows).
func _tick(_delta: float) -> void:
	pass


func gain(amount: float) -> void:
	if amount <= 0.0:
		return
	_idle = 0.0
	_set_value(value + amount)


## Consumes up to `amount`; returns what was actually spent.
func spend(amount: float) -> float:
	var paid := minf(value, amount)
	if paid > 0.0:
		_set_value(value - paid)
		CombatEvents.emit_event("resource_consumed", {"source": owner_combatant, "resource": resource_key(),
			"amount": paid})
	return paid


## Id used in "resource_consumed" events.
func resource_key() -> String:
	return "class"


func ratio() -> float:
	return value / maximum


## FP-06: AbilityRunner.activate asks when the mana `cost` cannot be paid. A mechanic that trades another
## resource for mana (Crimson Pact: life) pays the whole cost and returns true; `reserved_life` is life the
## activation still has to pay (a sacrifice), which must stay untouched.
func pay_shortfall(_cost: float, _reserved_life: float) -> bool:
	return false


## Whether pay_shortfall could cover `cost` right now (HUD: greys out unaffordable skills).
func can_cover(_cost: float, _reserved_life: float) -> bool:
	return false


## Called by AbilityRunner.activate for every successful activation (see class comment).
func modify_activation(_skill: SkillDefinition, _mods: Dictionary) -> void:
	pass


## Stat of the owner (passives, mastery hooks); 0 without an owner.
func stat(key: String) -> float:
	return owner_combatant.stats.get_stat(key) if owner_combatant != null else 0.0


## Adds `amount` to a numeric activation mod.
static func add_mod(mods: Dictionary, key: String, amount: float) -> void:
	mods[key] = float(mods.get(key, 0.0)) + amount


func _set_value(v: float) -> void:
	var nv := clampf(v, 0.0, maximum)
	if not is_equal_approx(nv, value):
		value = nv
		changed.emit(value, maximum)
