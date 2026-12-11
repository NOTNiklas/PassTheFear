class_name HitData
extends RefCounted
## One resolved outgoing hit (before the defender's mitigation).

var source: Combatant
var skill_id: String = ""
var damage: Dictionary = {}  # damage_type -> amount
var is_crit: bool = false
var is_attack: bool = false
var is_spell: bool = false
var tags: PackedStringArray = []
var status_effect: String = ""
var status_chance: float = 0.0
## Duration of status_effect (0 = default); SkillDefinition.status_duration.
var status_duration: float = 0.0
## Second status from an element modifier (applied independently of status_effect).
var extra_status: String = ""
var extra_status_chance: float = 0.0
var dot_more: float = 1.0
var stun_bonus: float = 0.0
var attacker_level: int = 1
var origin: Vector3 = Vector3.ZERO
var can_be_evaded: bool = true


func total() -> float:
	var t := 0.0
	for v in damage.values():
		t += float(v)
	return t


func dominant_type() -> String:
	var best := "physical"
	var amount := -1.0
	for k in damage:
		if damage[k] > amount:
			amount = damage[k]
			best = k
	return best


func scaled(mult: float) -> HitData:
	var h := HitData.new()
	h.source = source
	h.skill_id = skill_id
	for k in damage:
		h.damage[k] = damage[k] * mult
	h.is_crit = is_crit
	h.is_attack = is_attack
	h.is_spell = is_spell
	h.tags = tags
	h.status_effect = status_effect
	h.status_chance = status_chance
	h.status_duration = status_duration
	h.extra_status = extra_status
	h.extra_status_chance = extra_status_chance
	h.dot_more = dot_more
	h.attacker_level = attacker_level
	h.origin = origin
	h.can_be_evaded = can_be_evaded
	return h
