class_name CrimsonPact
extends ClassMechanic
## Bloodbinder class mechanic (documentation/gameplay/classes/BLOODBINDER.md). Master Plan §15: "Blutpakt" – the
## player trades life and resources against each other.
##
## Blood exchange (life → mana): a skill the Bloodbinder cannot pay in mana is paid with life instead –
## EXCHANGE_RATE life for every missing point of mana (Blood Mage: MAGE_EXCHANGE). Blood Rite's own life cost
## (SkillDefinition.life_cost_pct) returns RITE_MANA of the life as mana.
## Vitae 0–100 (life → Vitae), every gain scaled by the "vitae_gain" stat (% increased):
##  * every point of life the Bloodbinder spends (exchange, Blood Rite, sacrifice supports, Blood Magic) gives
##    GAIN_PER_LIFE_PCT Vitae per 1 % of maximum life;
##  * life Life Theft drinks past the maximum turns into Vitae at the same rate;
##  * a Pact-Bound enemy that dies gives PACT_VITAE and heals PACT_HEAL × maximum life (Vitae → life comes back);
##  * after IDLE_DELAY s without a gain Vitae decays by DECAY_PER_SEC.
## Vitae spenders (class_resource_spend): Plague Wave (up to 25: up to 60 % more damage over time) and Sacrificial
## Pact (up to 50: the curse is up to PACT_MAG_SPEND stronger and PACT_TIME_SPEND s longer).
## Skills:
##  * Blood Rite – nova paid with 8 % of maximum life; mana back (above).
##  * Life Theft – chain; each hit heals THEFT_HEAL of the damage dealt.
##  * Sacrificial Pact – binds every enemy in the area: status "pact_bound" (PACT_MAG increased damage over time
##    taken, × "curse_effect") for PACT_TIME s.
## Masteries (FP-06, mutually exclusive passive notables):
##   Blood Mage   blood_mage: skills paid with life deal MAGE_MORE % more damage; the exchange costs less life;
##                Blood Rite's ring is MAGE_RITE_AREA % wider.
##   Plaguelord   contagion (count): a poisoned enemy of yours that dies passes CONTAGION_SHARE of its poison to
##                the `contagion` nearest enemies within CONTAGION_REACH m; Plague Wave always poisons.
##   Pactbreaker  pact_burst: a Pact-Bound enemy bursts on death for BURST_PCT of its maximum life as physical
##                damage within BURST_REACH m and makes what it strikes bleed; spending Vitae heals
##                SPEND_HEAL × maximum life per point.

const MAX := 100.0
const IDLE_DELAY := 6.0
const DECAY_PER_SEC := 5.0
const GAIN_PER_LIFE_PCT := 2.0
const EXCHANGE_RATE := 1.0
const MAGE_EXCHANGE := 0.7
const MAGE_MORE := 30.0
const MAGE_RITE_AREA := 40.0
const RITE_MANA := 0.6
const THEFT_HEAL := 0.25
const PACT_MAG := 0.2
const PACT_MAG_SPEND := 0.3
const PACT_TIME := 6.0
const PACT_TIME_SPEND := 4.0
const PACT_HEAL := 0.03
const PACT_VITAE := 8.0
const CONTAGION_REACH := 5.0
const CONTAGION_SHARE := 0.6
const CONTAGION_TIME := 3.0
const BURST_PCT := 0.15
const BURST_REACH := 3.5
const SPEND_HEAL := 0.002
const RESOURCE_NAME := "Vitae"

var life_spent := 0.0
var exchanges := 0
var rites := 0
var mana_returned := 0.0
var theft_heal := 0.0
var overheal_vitae := 0.0
var pacts_bound := 0
var pact_kills := 0
var contagions := 0
var bursts := 0
var spend_heal := 0.0
## Set while one activation is paid with life (Blood Mage).
var _paid_life := false
## Effects waiting for their skill's impact moment: [{"t": seconds left, "f": Callable}].
var _pending: Array[Dictionary] = []


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.8, 0.08, 0.15)


func resource_key() -> String:
	return "crimson_pact"


func hud_text() -> String:
	var s := "%s  %d" % [RESOURCE_NAME, int(value)]
	var n := bound_count()
	if n > 0:
		s += "   %d bound" % n
	return s


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("enemy_killed", _on_kill)
	CombatEvents.subscribe("resource_consumed", _on_consumed)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("enemy_killed", _on_kill)
	CombatEvents.unsubscribe("resource_consumed", _on_consumed)


func _alive() -> bool:
	return owner_combatant != null and not owner_combatant.dead


func _caster() -> Node3D:
	if owner_combatant == null:
		return null
	var a := owner_combatant.actor()
	return a if a != null and a.is_inside_tree() else null


## A gain scaled by "vitae_gain".
func vitae(amount: float) -> void:
	gain(amount * (1.0 + stat("vitae_gain") / 100.0))


## Vitae for `life` points of life spent or overflowing.
func vitae_for_life(life: float) -> float:
	if owner_combatant == null or owner_combatant.max_life() <= 0.0:
		return 0.0
	return life / owner_combatant.max_life() * 100.0 * GAIN_PER_LIFE_PCT


## Life paid for each missing point of mana.
func exchange_rate() -> float:
	return MAGE_EXCHANGE if stat("blood_mage") > 0.0 else EXCHANGE_RATE


## Life the exchange takes for a `cost` the mana pool cannot cover (0 when the mana suffices).
func exchange_life(cost: float) -> float:
	if owner_combatant == null:
		return 0.0
	return maxf(0.0, cost - owner_combatant.mana) * exchange_rate()


func can_cover(cost: float, reserved_life: float) -> bool:
	if not _alive() or owner_combatant.stats.get_stat("blood_magic") > 0.0:
		return false
	return owner_combatant.life - reserved_life - exchange_life(cost) >= 1.0


## The blood exchange: the mana there is, and life for the rest.
func pay_shortfall(cost: float, reserved_life: float) -> bool:
	if not can_cover(cost, reserved_life):
		return false
	var life := exchange_life(cost)
	owner_combatant.mana = 0.0
	owner_combatant.mana_changed.emit(owner_combatant.mana, owner_combatant.max_mana())
	owner_combatant.life -= life
	owner_combatant.health_changed.emit(owner_combatant.life, owner_combatant.max_life())
	exchanges += 1
	_paid_life = true
	var caster := _caster()
	if caster != null:
		Vfx.sparks(caster, caster.global_position + Vector3(0, 1.2, 0), Color(0.85, 0.08, 0.12), 12, 2.5, 0.4, 2.0)
	CombatEvents.emit_event("resource_consumed", {"source": owner_combatant, "resource": "life", "amount": life,
		"exchange": true})
	return true


func _on_consumed(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	var res: String = str(ctx.get("resource", ""))
	var amount := float(ctx.get("amount", 0.0))
	# under the Blood Magic keystone the "mana" a skill costs is paid from life
	if res == "life" or (res == "mana" and stat("blood_magic") > 0.0):
		life_spent += amount
		vitae(vitae_for_life(amount))
	elif res == resource_key() and stat("pact_burst") > 0.0:
		var h := amount * SPEND_HEAL * owner_combatant.max_life()
		spend_heal += h
		owner_combatant.heal(h)


## Bound enemies of this Bloodbinder alive right now.
func bound_count() -> int:
	var caster := _caster()
	if caster == null:
		return 0
	var n := 0
	for t in HitQuery.actors_in_radius(caster, caster.global_position, 40.0):
		var tc: Combatant = t.get("combatant")
		if tc != null and tc.has_status("pact_bound") and tc.status.source_of("pact_bound") == owner_combatant:
			n += 1
	return n


func _tick(delta: float) -> void:
	if _caster() == null or not _alive():
		_pending.clear()
		return
	for i in range(_pending.size() - 1, -1, -1):
		_pending[i]["t"] = float(_pending[i]["t"]) - delta
		if float(_pending[i]["t"]) <= 0.0:
			var f: Callable = _pending[i]["f"]
			_pending.remove_at(i)
			f.call()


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
	_pending.append({"t": delay, "f": f})


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	var paid_life := _paid_life or skill.life_cost_pct > 0.0 or float(mods.get("sacrifice_life_pct", 0.0)) > 0.0 \
		or stat("blood_magic") > 0.0
	_paid_life = false
	var caster := _caster()
	if caster == null or not _alive():
		return
	if paid_life and stat("blood_mage") > 0.0:
		add_mod(mods, "damage_more", MAGE_MORE)
	match skill.skill_id:
		"blood_rite":
			rites += 1
			var life := owner_combatant.max_life() * skill.life_cost_pct / 100.0
			mana_returned += life * RITE_MANA
			owner_combatant.restore_mana(life * RITE_MANA)
			if stat("blood_mage") > 0.0:
				add_mod(mods, "area_inc", MAGE_RITE_AREA)
		"plague_wave":
			if stat("contagion") > 0.0:
				add_mod(mods, "status_chance_add", 100.0)
		"sacrificial_pact":
			var at := _pact_point(caster, skill, mods)
			var r := skill.area_radius * SkillExecutor.area_mult(skill, mods, owner_combatant)
			var power := clampf(float(mods.get("pact_power", 0.0)), 0.0, 1.0)
			_later(skill, func(): bind(at, r, power))


## Where Sacrificial Pact lands: the aim, at most the skill's range away (as SkillExecutor._ground_target).
func _pact_point(caster: Node3D, skill: SkillDefinition, mods: Dictionary) -> Vector3:
	var origin := caster.global_position
	var to: Vector3 = mods.get("target_point", origin) - origin
	to.y = 0.0
	var rng_max := skill.skill_range * SkillExecutor.range_mult(mods)
	if to.length() > rng_max:
		to = to.normalized() * rng_max
	return origin + to


## Sacrificial Pact: binds every enemy within `radius` of `at`. `power` 0..1 is the Vitae fraction spent.
## Returns the number of enemies bound.
func bind(at: Vector3, radius: float, power: float = 0.0) -> int:
	var caster := _caster()
	if caster == null or not _alive():
		return 0
	var mag := (PACT_MAG + PACT_MAG_SPEND * power) * (1.0 + stat("curse_effect") / 100.0)
	var time := PACT_TIME + PACT_TIME_SPEND * power
	var n := 0
	for t in HitQuery.actors_in_radius(caster, at, radius):
		var tc: Combatant = t.get("combatant")
		if tc == null or tc.dead:
			continue
		# a weaker pact does not replace a stronger one ("strongest" rule); refresh it with ours
		tc.remove_status("pact_bound")
		if tc.apply_status("pact_bound", mag, time, owner_combatant):
			n += 1
			pacts_bound += 1
			Vfx.beam(caster, at + Vector3(0, 0.2, 0), t.global_position + Vector3(0, 1.0, 0),
				Color(0.7, 0.05, 0.3, 0.7), 0.05, 0.4)
	return n


func _on_hit(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or hit.skill_id != "life_theft":
		return
	var dealt := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		dealt += float(v)
	steal(dealt * THEFT_HEAL, ctx.get("target"))


## Life Theft: heals `amount`; what would pass the maximum becomes Vitae. Returns the overflow.
func steal(amount: float, from: Combatant = null) -> float:
	if amount <= 0.0 or not _alive():
		return 0.0
	var room := owner_combatant.max_life() - owner_combatant.life
	var over := maxf(0.0, amount - room)
	theft_heal += amount - over
	owner_combatant.heal(amount)
	if over > 0.0:
		var v := vitae_for_life(over)
		overheal_vitae += v
		vitae(v)
	var caster := _caster()
	if caster != null and from != null and is_instance_valid(from) and from.actor() != null:
		SkillVfx.play("life_theft", caster, caster.global_position, from.actor().global_position, 0.0)
	return over


func _on_kill(ctx: Dictionary) -> void:
	if not _alive():
		return
	var tgt: Combatant = ctx.get("target")
	if tgt == null or not is_instance_valid(tgt):
		return
	if tgt.has_status("pact_bound") and tgt.status.source_of("pact_bound") == owner_combatant:
		pact_kills += 1
		owner_combatant.heal(owner_combatant.max_life() * PACT_HEAL)
		vitae(PACT_VITAE)
		var a := tgt.actor()
		var caster := _caster()
		if a != null and a.is_inside_tree() and caster != null:
			Vfx.beam(caster, a.global_position + Vector3(0, 1.0, 0), caster.global_position + Vector3(0, 1.2, 0),
				Color(0.85, 0.1, 0.2, 0.8), 0.08, 0.4)
		if stat("pact_burst") > 0.0:
			_burst(tgt)
	if stat("contagion") > 0.0 and tgt.has_status("poison") and tgt.status.source_of("poison") == owner_combatant:
		_contagion(tgt)


## Pactbreaker: the bound corpse bursts.
func _burst(dead: Combatant) -> void:
	var a := dead.actor()
	if a == null or not a.is_inside_tree():
		return
	var at := a.global_position
	var dmg := BURST_PCT * dead.max_life()
	bursts += 1
	Vfx.ring(a, at, BURST_REACH, Color(0.75, 0.05, 0.12), 0.45, 0.3)
	Vfx.flash(a, at + Vector3(0, 0.8, 0), 1.4, Color(0.85, 0.1, 0.15, 0.6), 0.25)
	Vfx.sparks(a, at + Vector3(0, 0.8, 0), Color(0.8, 0.05, 0.1), 30, 5.0, 0.6, 5.0)
	Sfx.play("slam", at, -4.0)
	for hb in HitQuery.hurtboxes_in_radius(a, at, BURST_REACH, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c == dead or c.dead:
			continue
		var hit := HitData.new()
		hit.source = owner_combatant
		hit.skill_id = "pact_burst"
		hit.damage = {"physical": dmg}
		hit.tags = PackedStringArray(["pact_burst", "physical"])
		hit.can_be_evaded = false
		hit.attacker_level = owner_combatant.level
		hit.origin = at
		c.take_hit(hit)
		if not c.dead:
			c.apply_status("bleed", dmg * 0.2, 5.0, owner_combatant)


## Plaguelord: the poison of the dead passes to its nearest neighbours.
func _contagion(dead: Combatant) -> int:
	var a := dead.actor()
	if a == null or not a.is_inside_tree():
		return 0
	var dps := dead.status.magnitude("poison") * CONTAGION_SHARE
	if dps <= 0.0:
		return 0
	var at := a.global_position
	var near: Array = []
	for hb in HitQuery.hurtboxes_in_radius(a, at, CONTAGION_REACH, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c == dead or c.dead or near.has(c):
			continue
		near.append(c)
	near.sort_custom(func(x: Combatant, y: Combatant) -> bool:
		return x.actor().global_position.distance_to(at) < y.actor().global_position.distance_to(at))
	var n := 0
	for c in near.slice(0, int(stat("contagion"))):
		if c.apply_status("poison", dps, CONTAGION_TIME, owner_combatant):
			n += 1
			contagions += 1
			Vfx.beam(a, at + Vector3(0, 0.8, 0), c.actor().global_position + Vector3(0, 0.8, 0),
				Color(0.5, 0.85, 0.25, 0.7), 0.05, 0.35)
	return n
