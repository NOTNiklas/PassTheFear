class_name DamageService
extends RefCounted
## The single place where damage is calculated. Order (see docs/Combat.md):
## 1 base (skill base scaled by level + weapon share for attacks + added flats)
## 2 increased (sum of matching % stats)  3 more (product)  4 crit
## 5 defender: evade -> block -> armour / resistances -> shock  6 apply + ailments + leech

const ELEMENTS := ["fire", "cold", "lightning"]
const TYPES := ["physical", "fire", "cold", "lightning", "chaos"]
const RES_CAP := 75.0
const ARMOR_FACTOR := 8.0
const ARMOR_CAP := 0.8
const LEVEL_SCALING := 0.12

static var debug_last: Dictionary = {}


static func skill_level_mult(level: int) -> float:
	return 1.0 + LEVEL_SCALING * float(max(level, 1) - 1)


static func armor_reduction(armor: float, amount: float) -> float:
	if armor <= 0.0 or amount <= 0.0:
		return 0.0
	return min(armor / (armor + ARMOR_FACTOR * amount), ARMOR_CAP)


static func resist_mult(res: float) -> float:
	return 1.0 - clamp(res, -100.0, RES_CAP) / 100.0


static func evade_chance(evasion: float, attacker_level: int) -> float:
	if evasion <= 0.0:
		return 0.0
	return clamp(evasion / (evasion + 150.0 + 12.0 * attacker_level), 0.0, 0.6)


## Sum of "increased" percentages that apply to one damage type of one skill.
static func increased_pct(stats: Stats, dtype: String, tags: PackedStringArray, is_attack: bool,
		is_minion: bool) -> float:
	var inc := stats.get_stat("damage") + stats.get_stat("damage_" + dtype)
	if dtype in ELEMENTS:
		inc += stats.get_stat("damage_elemental")
	inc += stats.get_stat("damage_attack") if is_attack else stats.get_stat("damage_spell")
	for t in ["projectile", "area", "melee"]:
		if tags.has(t):
			inc += stats.get_stat("damage_" + t)
	if is_minion:
		inc += stats.get_stat("damage_minion")
	return inc


static func roll_skill_hit(src: Combatant, skill: SkillDefinition, mods: Dictionary,
		rng: RandomNumberGenerator) -> HitData:
	var hit := HitData.new()
	hit.source = src
	hit.skill_id = skill.skill_id
	hit.tags = skill.tags
	hit.is_attack = skill.is_attack()
	hit.is_spell = skill.has_tag("spell")
	hit.attacker_level = src.level
	var stats := src.stats
	# skill level comes from the activation (GameState.skill_level); fallback: character level
	var lvl := skill.level_damage_mult(int(mods.get("skill_level", src.level)))
	var base := {}
	if skill.base_damage_max > 0.0:
		base[skill.damage_type] = rng.randf_range(skill.base_damage_min, skill.base_damage_max) * lvl
	if hit.is_attack:
		var w: Dictionary = src.weapon
		var share := skill.weapon_damage_mult
		if share > 0.0:
			var phys: float = rng.randf_range(w.get("phys_min", 1.0), w.get("phys_max", 2.0))
			phys += rng.randf_range(stats.get_stat("added_phys_min"), stats.get_stat("added_phys_max"))
			base["physical"] = base.get("physical", 0.0) + phys * share
			for e in ELEMENTS:
				var lo := stats.get_stat("added_%s_min" % e)
				var hi := stats.get_stat("added_%s_max" % e)
				if hi > 0.0:
					base[e] = base.get(e, 0.0) + rng.randf_range(lo, hi) * share
	_convert(base, str(mods.get("convert_to", "")), float(mods.get("convert_fraction", 0.0)))
	_split(base, mods.get("split_types", []))
	var more := _more_mult(stats, mods)
	for dtype in base:
		hit.damage[dtype] = _scaled(base[dtype], dtype, stats, skill, mods, hit.is_attack, src.is_minion, more)
	var crit_base: float = src.weapon.get("crit", 5.0) if hit.is_attack else skill.base_crit
	var crit_chance: float = clamp(crit_base * (1.0 + stats.get_stat("crit_chance") / 100.0), 0.0, 95.0)
	if rng.randf() * 100.0 < crit_chance:
		hit.is_crit = true
		var multi := 1.5 + stats.get_stat("crit_multi") / 100.0
		for dtype in hit.damage:
			hit.damage[dtype] *= multi
	hit.status_effect = str(mods.get("status_override", skill.status_effect))
	hit.status_chance = skill.status_chance + float(mods.get("status_chance_add", 0.0))
	if hit.status_effect != "":
		hit.status_chance += stats.get_stat(hit.status_effect + "_chance")
	hit.status_duration = skill.status_duration
	# an Element modifier's extra status wins over the skill's own second status
	hit.extra_status = str(mods.get("extra_status", skill.extra_status))
	hit.extra_status_chance = float(mods.get("extra_status_chance", skill.extra_status_chance))
	if hit.extra_status != "" and not mods.has("extra_status"):
		hit.extra_status_chance += stats.get_stat(hit.extra_status + "_chance")
	hit.dot_more = (1.0 + float(mods.get("dot_more", 0.0)) / 100.0) * (1.0 + stats.get_stat("dot_damage") / 100.0)
	hit.can_be_evaded = hit.is_attack
	debug_last = {"skill": skill.skill_id, "base": base, "more": more, "crit": hit.is_crit,
		"result": hit.damage.duplicate()}
	return hit


static func _more_mult(stats: Stats, mods: Dictionary) -> float:
	var more := 1.0 + float(mods.get("damage_more", 0.0)) / 100.0
	more *= float(mods.get("hit_mult", 1.0))
	return more * stats.more("damage")


static func _scaled(amount: float, dtype: String, stats: Stats, skill: SkillDefinition, _mods: Dictionary,
		is_attack: bool, is_minion: bool, more: float) -> float:
	var inc := increased_pct(stats, dtype, skill.tags, is_attack, is_minion) + skill.attribute_bonus(stats)
	# per-type "more" (keystones such as Cold Perfection: more cold, less fire)
	return max(amount * (1.0 + inc / 100.0) * more * stats.more("damage_" + dtype), 0.0)


## Non-crit damage range per type for a skill hit (tooltips): the same steps as roll_skill_hit
## with every roll at its minimum and maximum. {dtype: Vector2(min, max)}
static func skill_damage_range(src: Combatant, skill: SkillDefinition, mods: Dictionary) -> Dictionary:
	var stats := src.stats
	var lvl := skill.level_damage_mult(int(mods.get("skill_level", src.level)))
	var out := {}
	for end in [0, 1]:
		var base := {}
		if skill.base_damage_max > 0.0:
			base[skill.damage_type] = (skill.base_damage_min if end == 0 else skill.base_damage_max) * lvl
		if skill.is_attack() and skill.weapon_damage_mult > 0.0:
			var w: Dictionary = src.weapon
			var share := skill.weapon_damage_mult
			var phys: float = float(w.get("phys_min", 1.0) if end == 0 else w.get("phys_max", 2.0))
			phys += stats.get_stat("added_phys_min" if end == 0 else "added_phys_max")
			base["physical"] = base.get("physical", 0.0) + phys * share
			for e in ELEMENTS:
				if stats.get_stat("added_%s_max" % e) > 0.0:
					base[e] = base.get(e, 0.0) + stats.get_stat("added_%s_%s" % [e, "min" if end == 0 else "max"]) * share
		_convert(base, str(mods.get("convert_to", "")), float(mods.get("convert_fraction", 0.0)))
		_split(base, mods.get("split_types", []))
		var more := _more_mult(stats, mods)
		for dtype in base:
			var v := _scaled(base[dtype], dtype, stats, skill, mods, skill.is_attack(), src.is_minion, more)
			var r: Vector2 = out.get(dtype, Vector2.ZERO)
			if end == 0:
				r.x = v
			else:
				r.y = v
			out[dtype] = r
	return out


## Crit chance (%) a skill hit from `src` would roll with.
static func skill_crit_chance(src: Combatant, skill: SkillDefinition) -> float:
	var crit_base: float = src.weapon.get("crit", 5.0) if skill.is_attack() else skill.base_crit
	return clamp(crit_base * (1.0 + src.stats.get_stat("crit_chance") / 100.0), 0.0, 95.0)


## Element modifier: moves `fraction` of every other damage type into `to_type` (in place).
static func _convert(base: Dictionary, to_type: String, fraction: float) -> void:
	if to_type == "" or fraction <= 0.0:
		return
	var moved := 0.0
	for dtype in base.keys():
		if dtype == to_type:
			continue
		var part: float = base[dtype] * clampf(fraction, 0.0, 1.0)
		base[dtype] -= part
		moved += part
	base[to_type] = float(base.get(to_type, 0.0)) + moved


## Arcane resonance (ArcaneEnergy discharge): moves ALL damage into `types`, split evenly (in place).
static func _split(base: Dictionary, types: Variant) -> void:
	if not types is Array or (types as Array).is_empty():
		return
	var total := 0.0
	for dtype in base:
		total += float(base[dtype])
	base.clear()
	var share := total / float((types as Array).size())
	for t in types:
		base[str(t)] = float(base.get(str(t), 0.0)) + share


## Hit from a monster definition (no skill resource): base * level growth * multiplier.
static func roll_enemy_hit(src: Combatant, def: EnemyDefinition, mult: float,
		rng: RandomNumberGenerator) -> HitData:
	var hit := HitData.new()
	hit.source = src
	hit.skill_id = def.enemy_id
	hit.is_attack = def.attack_shape != "circle"
	hit.is_spell = not hit.is_attack
	hit.attacker_level = src.level
	var dmg := (def.base_damage + def.damage_per_level * (src.level - 1)) * mult
	dmg *= rng.randf_range(0.85, 1.15) * (1.0 + src.stats.get_stat("damage") / 100.0)
	hit.damage[def.damage_type] = dmg
	# FP-09h: how the blow lands (thorns answer melee hits only)
	if def.attack_shape == "projectile":
		hit.tags = PackedStringArray(["projectile"])
	elif def.attack_shape != "circle":
		hit.tags = PackedStringArray(["melee"])
	hit.status_effect = def.status_effect
	hit.status_chance = def.status_chance
	hit.can_be_evaded = hit.is_attack
	return hit


## Mitigates and applies a hit. Returns damage actually dealt (0 when evaded/blocked).
static func apply_hit(hit: HitData, target: Combatant) -> float:
	if target == null or target.dead or target.invulnerable:
		return 0.0
	var rng := target.rng
	var ts := target.stats
	# FP-11a: a Sand-Blinded attacker's attacks miss (status magnitude_kind "miss_chance")
	if hit.is_attack and is_instance_valid(hit.source) and hit.source.status.miss_chance() > 0.0 \
			and rng.randf() < hit.source.status.miss_chance():
		target.notify_avoided("Missed")
		return 0.0
	if hit.can_be_evaded and rng.randf() < evade_chance(ts.get_stat("evasion"), hit.attacker_level):
		target.notify_avoided("Evaded")
		return 0.0
	var block: float = min(ts.get_stat("block"), 60.0)
	if block > 0.0 and (hit.is_attack or hit.tags.has("projectile")) and rng.randf() * 100.0 < block:
		target.notify_avoided("Blocked")
		CombatEvents.emit_event("hit_blocked", {"source": hit.source, "target": target, "hit": hit})
		return 0.0
	var dealt := {}
	var total := 0.0
	# FP-09h legendary effects that scale a hit by the target's state (Rootsplitter)
	var vs_more := LegendaryEffects.hit_more(hit.source, target) if is_instance_valid(hit.source) else 1.0
	# FP-11h The Tyrant's Anvil: the attack after a block carries the anvil's heat as added fire damage
	var damage := hit.damage
	var heat := LegendaryEffects.anvil_heat(hit)
	if heat > 0.0:
		damage = hit.damage.duplicate()
		damage["fire"] = float(damage.get("fire", 0.0)) + heat
	for dtype in damage:
		var amount: float = damage[dtype] * vs_more
		if dtype == "physical":
			amount *= 1.0 - armor_reduction(ts.get_stat("armor") + LegendaryEffects.extra_armor(target), amount)
		else:
			amount *= resist_mult(ts.get_stat("res_" + dtype))
		amount *= target.damage_taken_mult(dtype)
		dealt[dtype] = amount
		total += amount
	target.apply_damage(total, hit.dominant_type(), hit.source, hit.is_crit)
	var ev := {"source": hit.source, "target": target, "hit": hit, "dealt": dealt}
	CombatEvents.emit_event("hit", ev)
	if hit.is_crit:
		CombatEvents.emit_event("critical_hit", ev)
	if target.dead:
		if target.team != "player":
			CombatEvents.emit_event("enemy_killed", {"source": hit.source, "target": target})
		return total
	_apply_ailments(hit, target, dealt)
	if hit.source != null and is_instance_valid(hit.source):
		if float(dealt.get("fire", 0.0)) > 0.0:
			hit.source.fire_cleanse()  # FP-09c: fire burns Blight away
		var leech := hit.source.stats.get_stat("life_leech")
		if leech > 0.0:
			hit.source.heal(total * leech / 100.0)
		# FP-07 "elemental_mana_leech" (Arcane Circulation): elemental damage dealt restores mana
		var mleech := hit.source.stats.get_stat("elemental_mana_leech")
		if mleech > 0.0:
			var elem := 0.0
			for e in ELEMENTS:
				elem += float(dealt.get(e, 0.0))
			if elem > 0.0:
				hit.source.restore_mana(elem * mleech / 100.0)
	return total


static func _apply_ailments(hit: HitData, target: Combatant, dealt: Dictionary) -> void:
	var rng := target.rng
	var roll := rng.randf() * 100.0  # always drawn: keeps the RNG sequence of earlier versions
	if dealt.get("cold", 0.0) > 0.0:
		target.add_status("chill", {"slow": 0.3, "time": 2.0}, hit.source)
	if hit.status_effect != "":
		_apply_one(hit, target, dealt, hit.status_effect, roll < hit.status_chance)
	if hit.extra_status != "" and not target.dead:
		_apply_one(hit, target, dealt, hit.extra_status, rng.randf() * 100.0 < hit.extra_status_chance)
	# heavy hits stagger anything
	target.add_stagger(hit.total() * (1.0 + hit.stun_bonus))


## One ailment roll. Built-in ailments keep their original magnitude formulas; any other
## data-defined status (marks, wet, brittle …) uses its StatusEffectData defaults.
static func _apply_one(hit: HitData, target: Combatant, dealt: Dictionary, status_id: String, chance_ok: bool) -> void:
	if not chance_ok:
		return
	match status_id:
		"burn":
			var dps: float = (dealt.get("fire", 0.0) + dealt.get("physical", 0.0) * 0.3) * 0.25 * hit.dot_more
			target.add_status("burn", {"dps": dps, "time": 4.0}, hit.source)
		"poison":
			var dps2: float = (dealt.get("chaos", 0.0) + dealt.get("physical", 0.0)) * 0.2 * hit.dot_more
			target.add_status("poison", {"dps": dps2, "time": 3.0}, hit.source)
		"bleed":
			target.add_status("bleed", {"dps": dealt.get("physical", 0.0) * 0.2 * hit.dot_more, "time": 5.0}, hit.source)
		"shock":
			target.add_status("shock", {"inc": 0.2, "time": 4.0}, hit.source)
		"freeze":
			target.add_status("freeze", {"time": hit.status_duration if hit.status_duration > 0.0 and \
				status_id == hit.status_effect else 1.0}, hit.source)
		"chill":
			target.add_status("chill", {"slow": 0.4, "time": 3.0}, hit.source)
		"stun":
			target.add_stagger(target.max_life() * 0.5)
		_:
			var dur := hit.status_duration if hit.status_duration > 0.0 and status_id == hit.status_effect else -1.0
			target.apply_status(status_id, -1.0, dur, hit.source)
