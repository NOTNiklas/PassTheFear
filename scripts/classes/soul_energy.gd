class_name SoulEnergy
extends ClassMechanic
## Summoner class mechanic (documentation/gameplay/classes/SUMMONER.md).
##
## Soul Energy 0–100, every gain scaled by the "soul_gain" stat (% increased):
##  * an enemy killed by the Summoner +GAIN_KILL, by one of her minions +GAIN_MINION_KILL;
##    a Soul-Marked enemy (Soul Drain) gives GAIN_MARKED more;
##  * each Soul Drain hit +GAIN_DRAIN;
##  * after IDLE_DELAY s without a gain it decays by DECAY_PER_SEC.
## Remains: every enemy that dies (whoever killed it) leaves remains for REMAINS_TIME s (at most MAX_REMAINS).
## Bone Explosion aimed within REMAINS_REACH m of remains consumes the nearest: the blast centres on them,
## deals REMAINS_MORE % more damage over a REMAINS_AREA % larger area and feeds GAIN_REMAINS.
## Army of the Dead (class_resource_spend) pays up to 100 Energy: one risen soldier per ARMY_COST Energy,
## for ARMY_TIME s (+ "army_duration" %), uncapped and not counted against the Skeleton Wardens.
## Masteries (FP-03, mutually exclusive passive notables):
##   Necromancer  minion_add (one more Skeleton Warden), minion damage/life, army_duration (capstone).
##   Soulweaver   soul_siphon: a Soul Drain hit heals SIPHON_HEAL of max life and feeds SIPHON_GAIN more;
##                soul_ward: a spend of Soul Energy wards the Summoner (Warded, WARD_TIME s).
##   Bonecaller   bone_chain N: a Bone Explosion on remains sets off up to N more remains within CHAIN_REACH m
##                of them, CHAIN_DELAY s apart, each a full remains blast.

const MAX := 100.0
const GAIN_KILL := 10.0
const GAIN_MINION_KILL := 6.0
const GAIN_MARKED := 10.0
const GAIN_DRAIN := 3.0
const GAIN_REMAINS := 4.0
const IDLE_DELAY := 5.0
const DECAY_PER_SEC := 6.0
const REMAINS_TIME := 10.0
const MAX_REMAINS := 16
const REMAINS_REACH := 3.0
const REMAINS_MORE := 80.0
const REMAINS_AREA := 50.0
const ARMY_COST := 20.0
const ARMY_TIME := 10.0
const SIPHON_HEAL := 0.02
const SIPHON_GAIN := 2.0
const WARD_TIME := 6.0
const CHAIN_REACH := 5.0
const CHAIN_DELAY := 0.18
const RESOURCE_NAME := "Soul Energy"

## Remains of the dead: [{"pos": Vector3, "t": seconds left}], oldest first.
var remains: Array[Dictionary] = []
var souls := 0
var remains_used := 0
var soldiers_raised := 0
var chained_blasts := 0


func _init() -> void:
	maximum = MAX
	idle_delay = IDLE_DELAY
	decay_per_sec = DECAY_PER_SEC


func display_name() -> String:
	return RESOURCE_NAME


func bar_color() -> Color:
	return Color(0.3, 0.85, 0.78)


func resource_key() -> String:
	return "soul_energy"


func hud_text() -> String:
	var n := int(floor(minf(value, MAX) / ARMY_COST + 0.001))
	var s := "%s  %d" % [RESOURCE_NAME, int(value)]
	if n > 0:
		s += "   army of %d" % n
	if not remains.is_empty():
		s += "   %d remains" % remains.size()
	return s


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("enemy_killed", _on_kill)


func _exit_tree() -> void:
	CombatEvents.unsubscribe("hit", _on_hit)
	CombatEvents.unsubscribe("enemy_killed", _on_kill)


func _tick(delta: float) -> void:
	for i in range(remains.size() - 1, -1, -1):
		remains[i]["t"] = float(remains[i]["t"]) - delta
		if float(remains[i]["t"]) <= 0.0:
			remains.remove_at(i)


## A gain scaled by "soul_gain".
func harvest(amount: float) -> void:
	gain(amount * (1.0 + stat("soul_gain") / 100.0))


func _alive() -> bool:
	return owner_combatant != null and not owner_combatant.dead


## True when `src` is the Summoner or one of her minions.
func _ours(src: Combatant, minion_too: bool) -> bool:
	if src == null or not is_instance_valid(src) or not _alive():
		return false
	if src == owner_combatant:
		return true
	if not minion_too or not src.is_minion:
		return false
	var a := src.actor()
	return a != null and a.get("summoner") == owner_combatant.actor()


func _on_hit(ctx: Dictionary) -> void:
	if ctx.get("source") != owner_combatant or not _alive():
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or hit.skill_id != "soul_drain":
		return
	harvest(GAIN_DRAIN)
	if stat("soul_siphon") > 0.0:
		harvest(SIPHON_GAIN)
		owner_combatant.heal(owner_combatant.max_life() * SIPHON_HEAL)


func _on_kill(ctx: Dictionary) -> void:
	var tgt: Combatant = ctx.get("target")
	if tgt == null or not is_instance_valid(tgt) or tgt.is_minion:
		return
	var a := tgt.actor()
	if a != null and a.is_inside_tree():
		add_remains(a.global_position)
	var src: Combatant = ctx.get("source")
	if not _ours(src, true):
		return
	var amount := GAIN_KILL if src == owner_combatant else GAIN_MINION_KILL
	if tgt.has_status("mark_soul"):
		amount += GAIN_MARKED
	souls += 1
	harvest(amount)
	if a != null and a.is_inside_tree():
		var col := bar_color()
		Vfx.sparks(a, a.global_position + Vector3(0, 1.0, 0), col, 8, 2.5, 0.6, -2.0)


func add_remains(pos: Vector3) -> void:
	remains.append({"pos": pos, "t": REMAINS_TIME})
	while remains.size() > MAX_REMAINS:
		remains.pop_front()


## Index of the remains nearest to `p` within `reach`, or -1.
func remains_near(p: Vector3, reach: float, skip: Array = []) -> int:
	var best := -1
	var best_d := reach
	for i in remains.size():
		if skip.has(i):
			continue
		var d := Vector2(p.x, p.z).distance_to(Vector2(remains[i]["pos"].x, remains[i]["pos"].z))
		if d <= best_d:
			best_d = d
			best = i
	return best


func modify_activation(skill: SkillDefinition, mods: Dictionary) -> void:
	if skill.skill_id == "bone_explosion":
		_bone_explosion(skill, mods)
	elif skill.class_resource_spend > 0.0:
		_army(skill, mods)


func _bone_explosion(skill: SkillDefinition, mods: Dictionary) -> void:
	if not mods.has("target_point") or owner_combatant == null:
		return
	var caster := owner_combatant.actor()
	var point: Vector3 = mods["target_point"]
	if caster != null:  # the executor clamps the point to the skill's range: so does the remains search
		var to := point - caster.global_position
		to.y = 0.0
		if to.length() > skill.skill_range:
			point = caster.global_position + to.normalized() * skill.skill_range
	var i := remains_near(point, REMAINS_REACH)
	if i < 0:
		return
	var at: Vector3 = remains[i]["pos"]
	remains.remove_at(i)
	remains_used += 1
	_empower(mods, at)
	harvest(GAIN_REMAINS)
	# Bonecaller: the blast sets off more remains nearby, one after another
	var n := int(stat("bone_chain"))
	if n <= 0 or caster == null or bool(mods.get("chained", false)):
		return
	var from := at
	for k in n:
		var j := remains_near(from, CHAIN_REACH)
		if j < 0:
			break
		var next: Vector3 = remains[j]["pos"]
		remains.remove_at(j)
		remains_used += 1
		var cm := mods.duplicate()
		cm["chained"] = true
		cm["damage_more"] = float(mods.get("damage_more", 0.0))
		cm["ground_point"] = next
		var delay := skill.cast_time + CHAIN_DELAY * float(k + 1)
		caster.get_tree().create_timer(delay).timeout.connect(_chain_blast.bind(skill, cm, caster, next))
		from = next


func _empower(mods: Dictionary, at: Vector3) -> void:
	add_mod(mods, "damage_more", REMAINS_MORE)
	add_mod(mods, "area_inc", REMAINS_AREA)
	mods["ground_point"] = at
	mods["remains"] = true


func _chain_blast(skill: SkillDefinition, cm: Dictionary, caster: Node3D, at: Vector3) -> void:
	if not is_instance_valid(caster) or not caster.is_inside_tree() or not _alive():
		return
	chained_blasts += 1
	SkillExecutor.execute(skill, cm, caster, at)


## Army of the Dead: risen soldiers around the Summoner, one per ARMY_COST Energy paid.
func _army(skill: SkillDefinition, mods: Dictionary) -> void:
	var paid := float(mods.get("resource_ratio", 0.0)) * skill.class_resource_spend
	if paid <= 0.0:
		return
	if stat("soul_ward") > 0.0:
		owner_combatant.apply_status("warded", -1.0, WARD_TIME, owner_combatant)
	var n := int(floor((paid + 0.001) / ARMY_COST))
	mods["army"] = n
	var caster := owner_combatant.actor()
	if n <= 0 or caster == null or not caster.is_inside_tree():
		return
	var life := ARMY_TIME * (1.0 + stat("army_duration") / 100.0)
	for k in n:
		var ang := TAU * float(k) / float(n)
		var pos := caster.global_position + Vector3(cos(ang), 0, sin(ang)) * 2.2
		if Minions.raise(caster, "risen_soldier", pos, life, 0, true) != null:
			soldiers_raised += 1
