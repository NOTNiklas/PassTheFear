class_name RuneResonance
extends ClassMechanic
## Runeknight class mechanic (documentation/gameplay/classes/RUNEKNIGHT.md). Master Plan §14: skills leave runes
## that can strengthen each other.
##
## Runes (scripts/abilities/rune.gd): Rune Strike etches a Force rune where it strikes, Lightning Blade a Storm rune,
## Arcane Shield a Ward rune at the Runeknight's feet. At most RUNE_CAP (+ "rune_add") burn at once.
## Rune Resonance 0–100, every gain scaled by the "resonance_gain" stat (% increased):
##  * a new rune +GAIN_ETCH, and +GAIN_LINK for each other rune of yours within LINK_REACH m (at most MAX_LINKS):
##    runes set close together resonate;
##  * a hit of the Runeknight on an enemy standing in one of her runes +GAIN_RUNE_HIT;
##  * each Lightning Blade arc +GAIN_ARC;
##  * after IDLE_DELAY s without a gain it decays by DECAY_PER_SEC.
## Rune interplay (runes combine with the other skills):
##  * Rune Strike deals STRIKE_EMPOWER % more damage for each rune already under the struck ground (at most
##    MAX_EMPOWER runes);
##  * Lightning Blade conducts: from each rune within CONDUCT_REACH m of the Runeknight a bolt leaps to the nearest
##    enemy within ARC_REACH m of that rune, for ARC_MULT of a Lightning Blade hit;
##  * Arcane Shield: a barrier of SHIELD_FLAT + SHIELD_PCT × maximum life (+ "barrier_inc" %) for the skill's
##    duration; standing in a Ward rune wards the Runeknight (status "warded", 25 % less damage taken);
##  * Rune Circle (class_resource_spend: pays up to 100 for up to 60 % more damage) detonates every rune within
##    CIRCLE_REACH m: each bursts over the rune's ground for BURST_MULT of a Rune Circle hit, BURST_PER_RUNE more for
##    every other rune detonated with it. Storm runes shock, Ward runes add a barrier of WARD_BURST × maximum life.
## Masteries (FP-05, mutually exclusive passive notables):
##   Runebreaker  rune_break: the bursts deal BREAK_MORE % more damage and leave what they strike Brittle; rune_add.
##   Aegis        aegis: every rune etched adds a barrier of AEGIS_BARRIER × maximum life; any rune of yours wards
##                you; barrier_inc (Arcane Shield's barrier).
##   Stormblade   stormblade: every rune lashes the nearest enemy within PULSE_REACH m every PULSE_EVERY s for
##                PULSE_MULT of a Lightning Blade hit; Lightning Blade's arcs fork to a second enemy.

const MAX := 100.0
const RUNE_CAP := 5
const LINK_REACH := 6.0
const MAX_LINKS := 3
const GAIN_ETCH := 6.0
const GAIN_LINK := 4.0
const GAIN_RUNE_HIT := 3.0
const GAIN_ARC := 2.0
const IDLE_DELAY := 5.0
const DECAY_PER_SEC := 8.0
const STRIKE_REACH := 1.6
const STRIKE_EMPOWER := 20.0
const MAX_EMPOWER := 3
const CONDUCT_REACH := 8.0
const ARC_REACH := 5.0
const ARC_MULT := 0.4
const SHIELD_FLAT := 20.0
const SHIELD_PCT := 0.12
const WARD_TIME := 0.6
const WARD_POLL := 0.25
const CIRCLE_REACH := 12.0
const BURST_MULT := 0.7
const BURST_PER_RUNE := 0.15
const WARD_BURST := 0.05
const BREAK_MORE := 50.0
const BRITTLE_TIME := 4.0
const AEGIS_BARRIER := 0.03
const AEGIS_TIME := 6.0
const PULSE_REACH := 4.0
const PULSE_EVERY := 1.2
const PULSE_MULT := 0.3
const RESOURCE_NAME := "Rune Resonance"

var runes_etched := 0
var links := 0
var rune_hits := 0
var arcs := 0
var detonations := 0
var pulses := 0
var empowered_strikes := 0
var _ward_poll := 0.0
## Effects waiting for their skill's impact moment: [{"t": seconds left, "f": Callable}].
var _pending: Array[Dictionary] = []


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.5, 0.68, 1.0)


func resource_key() -> String:
	return "rune_resonance"


func hud_text() -> String:
	var s := "%s  %d" % [RESOURCE_NAME, int(value)]
	var n := runes().size()
	if n > 0:
		s += "   %d rune%s" % [n, "" if n == 1 else "s"]
	if owner_combatant != null and owner_combatant.barrier > 0.5:
		s += "   barrier %d" % int(owner_combatant.barrier)
	return s


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)


func _alive() -> bool:
	return owner_combatant != null and not owner_combatant.dead


func _caster() -> Node3D:
	if owner_combatant == null:
		return null
	var a := owner_combatant.actor()
	return a if a != null and a.is_inside_tree() else null


## A gain scaled by "resonance_gain".
func resonate(amount: float) -> void:
	gain(amount * (1.0 + stat("resonance_gain") / 100.0))


func rune_cap() -> int:
	return RUNE_CAP + int(stat("rune_add"))


## The Runeknight's burning runes, oldest first.
func runes() -> Array:
	return Rune.owned(_caster())


## Etches a rune of `kind` at `at`; gains Resonance for it and its links (Aegis: a barrier). Returns the rune.
func etch(kind: String, at: Vector3) -> Rune:
	var caster := _caster()
	if caster == null or not _alive():
		return null
	var linked := 0
	for r in runes():
		if Vector2(at.x, at.z).distance_to(Vector2(r.global_position.x, r.global_position.z)) <= LINK_REACH:
			linked += 1
	var rune := Rune.etch(caster, kind, at, rune_cap())
	if rune == null:
		return null
	runes_etched += 1
	linked = mini(linked, MAX_LINKS)
	links += linked
	resonate(GAIN_ETCH + GAIN_LINK * linked)
	if stat("aegis") > 0.0:
		owner_combatant.add_barrier(owner_combatant.max_life() * AEGIS_BARRIER, AEGIS_TIME)
	# links: a thread of light to each resonating neighbour
	for r in runes():
		if r != rune and Vector2(at.x, at.z).distance_to(Vector2(r.global_position.x, r.global_position.z)) <= LINK_REACH:
			Vfx.beam(caster, rune.global_position + Vector3(0, 0.15, 0), r.global_position + Vector3(0, 0.15, 0),
				Color(bar_color(), 0.6), 0.05, 0.35)
	return rune


func _on_hit(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	var tgt: Combatant = ctx.get("target")
	if tgt == null or not is_instance_valid(tgt):
		return
	var a := tgt.actor()
	if a == null or not a.is_inside_tree():
		return
	if not Rune.under(_caster(), a.global_position).is_empty():
		rune_hits += 1
		resonate(GAIN_RUNE_HIT)


func _tick(delta: float) -> void:
	var caster := _caster()
	if caster == null or not _alive():
		_pending.clear()
		return
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i]["t"] = float(_pending[i]["t"]) - delta
		if float(_pending[i]["t"]) <= 0.0:
			var f: Callable = _pending[i]["f"]
			_pending.remove_at(i)
			f.call()
	_ward_poll -= delta
	if _ward_poll <= 0.0:
		_ward_poll = WARD_POLL
		var any := stat("aegis") > 0.0
		for r in Rune.under(caster, caster.global_position):
			if any or r.kind == "ward":
				owner_combatant.apply_status("warded", -1.0, WARD_TIME, owner_combatant)
				break
	if stat("stormblade") > 0.0:
		for r in runes():
			r.pulse_in -= delta
			if r.pulse_in <= 0.0:
				r.pulse_in = PULSE_EVERY
				_pulse(caster, r)


## Stormblade: the rune lashes the nearest enemy within PULSE_REACH m.
func _pulse(caster: Node3D, r: Rune) -> void:
	var skill := DB.skill("lightning_blade")
	var t := _nearest(caster, r.global_position, PULSE_REACH, [])
	if skill == null or t == null:
		return
	pulses += 1
	Vfx.lightning(caster, r.global_position + Vector3(0, 0.3, 0), t.global_position + Vector3(0, 1.0, 0), r.color())
	SkillExecutor.hit(caster, t, skill, {}, PULSE_MULT)


func _nearest(caster: Node3D, at: Vector3, reach: float, skip: Array) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for t in HitQuery.actors_in_radius(caster, at, reach):
		if skip.has(t):
			continue
		var d := Vector2(at.x, at.z).distance_to(Vector2(t.global_position.x, t.global_position.z))
		if d <= best_d:
			best_d = d
			best = t
	return best


## Where a melee skill lands: STRIKE_REACH m ahead toward the aim.
func _strike_point(caster: Node3D, mods: Dictionary) -> Vector3:
	var fwd: Vector3 = mods.get("target_point", caster.global_position) - caster.global_position
	fwd.y = 0.0
	if fwd.length() < 0.05:
		fwd = caster.call("facing") if caster.has_method("facing") else Vector3.FORWARD
	return caster.global_position + fwd.normalized() * STRIKE_REACH


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	var caster := _caster()
	if caster == null or not _alive():
		return
	match skill.skill_id:
		"rune_strike":
			var at := _strike_point(caster, mods)
			var n := mini(Rune.under(caster, at).size(), MAX_EMPOWER)
			if n > 0:
				add_mod(mods, "damage_more", STRIKE_EMPOWER * n)
				empowered_strikes += 1
			etch("force", at)
		"lightning_blade":
			etch("storm", _strike_point(caster, mods))
			_later(skill, func(): conduct(skill, mods))
		"arcane_shield":
			var amount := (SHIELD_FLAT + SHIELD_PCT * owner_combatant.max_life()) * (1.0 + stat("barrier_inc") / 100.0)
			owner_combatant.add_barrier(amount, skill.duration)
			etch("ward", caster.global_position)
		"rune_circle":
			var m := mods.duplicate()
			_later(skill, func(): detonate_all(skill, m))


## Runs `f` at the skill's impact moment (the executor resolves the hit then).
func _later(skill: SkillDefinition, f: Callable) -> void:
	var caster := _caster()
	var delay := skill.cast_time * skill.impact_fraction
	var runner = caster.get("runner") if caster != null else null
	if runner != null and runner.has_method("use_time"):
		delay = runner.use_time(skill, {}) * skill.impact_fraction
	if caster == null or delay <= 0.0:
		f.call()
		return
	# queued on the mechanic itself (not a SceneTreeTimer): what is pending dies with the node
	_pending.append({"t": delay, "f": f})


## Lightning Blade's conduction: a bolt from each rune within CONDUCT_REACH m to the nearest enemy beside it
## (Stormblade: and to a second one). Returns the number of arcs.
func conduct(skill: SkillDefinition, mods: Dictionary) -> int:
	var caster := _caster()
	if caster == null:
		return 0
	var n := 0
	var forks := 2 if stat("stormblade") > 0.0 else 1
	for r in runes():
		if Vector2(caster.global_position.x, caster.global_position.z).distance_to(
				Vector2(r.global_position.x, r.global_position.z)) > CONDUCT_REACH:
			continue
		var struck: Array = []
		for k in forks:
			var t := _nearest(caster, r.global_position, ARC_REACH, struck)
			if t == null:
				break
			struck.append(t)
			Vfx.lightning(caster, r.global_position + Vector3(0, 0.3, 0), t.global_position + Vector3(0, 1.0, 0),
				r.color())
			SkillExecutor.hit(caster, t, skill, mods, ARC_MULT)
			n += 1
			arcs += 1
			resonate(GAIN_ARC)
	return n


## Rune Circle: every rune within CIRCLE_REACH m bursts, each stronger for every other rune that goes with it.
## Returns the number of runes detonated.
func detonate_all(skill: SkillDefinition, mods: Dictionary) -> int:
	var caster := _caster()
	if caster == null:
		return 0
	var group: Array = []
	for r in runes():
		if Vector2(caster.global_position.x, caster.global_position.z).distance_to(
				Vector2(r.global_position.x, r.global_position.z)) <= CIRCLE_REACH:
			group.append(r)
	if group.is_empty():
		return 0
	var mult := BURST_MULT * (1.0 + BURST_PER_RUNE * (group.size() - 1))
	var breaker := stat("rune_break") > 0.0
	var m := mods.duplicate()
	if breaker:
		add_mod(m, "damage_more", BREAK_MORE)
	for r in group:
		var at: Vector3 = r.global_position
		var kind: String = r.kind
		r.detonate()
		detonations += 1
		var rm := m.duplicate()
		if kind == "storm":
			rm["status_override"] = "shock"
			add_mod(rm, "status_chance_add", 50.0)
		elif kind == "ward":
			owner_combatant.add_barrier(owner_combatant.max_life() * WARD_BURST, AEGIS_TIME)
		for t in HitQuery.actors_in_radius(caster, at, Rune.RADIUS):
			SkillExecutor.hit(caster, t, skill, rm, mult)
			if breaker:
				var tc: Combatant = t.get("combatant")
				if tc != null and not tc.dead:
					tc.apply_status("brittle", -1.0, BRITTLE_TIME, owner_combatant)
	SkillExecutor._shake(caster, 0.25)
	return group.size()
