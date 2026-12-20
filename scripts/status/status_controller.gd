class_name StatusController
extends RefCounted
## Runtime status effects of one Combatant. Rules come from StatusEffectData (stack rule,
## max stacks, magnitude meaning, DoT type). Ticked by the Combatant (StatusService, 10 Hz).
## Emits CombatEvents "status_applied" / "status_expired".

signal applied(status_id: String)
signal expired(status_id: String)

var owner: Combatant
## status id -> Array of instances {"mag": float, "time": float, "stacks": int, "source": Combatant}
var _active: Dictionary = {}


func _init(p_owner: Combatant) -> void:
	owner = p_owner


## Applies a status. magnitude < 0 / duration < 0 use the definition's defaults.
## Returns false when the status is unknown, the owner is dead or immune.
func apply(status_id: String, magnitude: float = -1.0, duration: float = -1.0, source: Combatant = null) -> bool:
	var def := DB.status(status_id)
	if def == null or owner.dead or owner.immune_statuses.has(status_id):
		return false
	if LegendaryEffects.blocks_status(owner, status_id):  # FP-11h Crown of the Devoured Sun: no Sand-Blinded
		return false
	var mag := magnitude if magnitude >= 0.0 else def.default_magnitude
	var t := duration if duration >= 0.0 else def.default_duration
	if def.is_debuff and source != null and is_instance_valid(source) and source != owner:
		# Day 13 affix "status_duration": longer statuses inflicted by the source
		t *= 1.0 + maxf(-90.0, source.stats.get_stat("status_duration")
				+ source.stats.get_stat(status_id + "_duration")) / 100.0
	if def.is_debuff:
		# Willpower (AttributeRules): shorter harmful statuses
		t *= 1.0 - clampf(owner.stats.get_stat("status_duration_reduction"), 0.0, AttributeRules.MAX_STATUS_REDUCTION) / 100.0
	if def.disables_actions:
		if owner.stun_immune or owner.stats.get_stat("stun_immune") > 0.0:
			return false
		if owner.is_boss:
			t *= def.boss_duration_mult
	var list: Array = _active.get(status_id, [])
	match def.stack_rule:
		"independent":
			list.append({"mag": mag, "time": t, "stacks": 1, "source": source})
			while list.size() > def.max_stacks:
				list.pop_front()
		"stacks":
			if list.is_empty():
				list.append({"mag": mag, "time": t, "stacks": 1, "source": source, "dur": t})
			else:
				var inst: Dictionary = list[0]
				inst["stacks"] = mini(def.max_stacks, int(inst["stacks"]) + 1)
				inst["time"] = maxf(float(inst["time"]), t)
				inst["mag"] = maxf(float(inst["mag"]), mag)
				inst["dur"] = t
		_:
			if list.is_empty() or mag >= float(list[0]["mag"]):
				list = [{"mag": mag, "time": t, "stacks": 1, "source": source}]
			else:
				list[0]["time"] = maxf(float(list[0]["time"]), t)
	_active[status_id] = list
	applied.emit(status_id)
	CombatEvents.emit_event("status_applied", {"target": owner, "source": source, "status": status_id,
		"magnitude": mag, "duration": t})
	return true


## Advances timers; returns DoT damage dealt this tick by damage type (after resistances).
func tick(dt: float) -> Dictionary:
	var dmg := {}
	var dot_mult := dot_taken_mult()
	for id in _active.keys():
		var def := DB.status(id)
		var list: Array = _active[id]
		for i in range(list.size() - 1, -1, -1):
			var inst: Dictionary = list[i]
			inst["time"] = float(inst["time"]) - dt
			if def.dot_type != "" and def.magnitude_kind == "dps":
				var amount := float(inst["mag"]) * int(inst["stacks"]) * dt * dot_mult
				if def.dot_type != "physical":
					amount *= DamageService.resist_mult(owner.stats.get_stat("res_" + def.dot_type))
				if def.tags.has("poison"):
					# FP-09h: poison resistance applies on top of the DoT type's own resistance
					amount *= DamageService.resist_mult(owner.stats.get_stat("res_poison"))
				dmg[def.dot_type] = float(dmg.get(def.dot_type, 0.0)) + amount
			if float(inst["time"]) <= 0.0:
				if def.decay_one_stack and int(inst["stacks"]) > 1:
					# FP-09c Blight: shed one stack, keep the rest
					inst["stacks"] = int(inst["stacks"]) - 1
					inst["time"] = float(inst.get("dur", def.default_duration))
				else:
					list.remove_at(i)
		if list.is_empty():
			_active.erase(id)
			expired.emit(id)
			CombatEvents.emit_event("status_expired", {"target": owner, "status": id})
	return dmg


func has(status_id: String) -> bool:
	return _active.has(status_id)


## Instances for `independent`, stack count for `stacks`, 1 for `strongest`, 0 if absent.
func stacks(status_id: String) -> int:
	var list: Array = _active.get(status_id, [])
	if list.is_empty():
		return 0
	var def := DB.status(status_id)
	if def.stack_rule == "stacks":
		return int(list[0]["stacks"])
	return list.size()


## Strongest single magnitude (strongest/stacks × stacks) or sum (independent).
func magnitude(status_id: String) -> float:
	var list: Array = _active.get(status_id, [])
	if list.is_empty():
		return 0.0
	var def := DB.status(status_id)
	if def.stack_rule == "independent":
		var total := 0.0
		for inst in list:
			total += float(inst["mag"])
		return total
	return float(list[0]["mag"]) * int(list[0]["stacks"])


## FP-09c: removes one stack (or one instance); the status ends when none are left.
func remove_stack(status_id: String) -> void:
	var list: Array = _active.get(status_id, [])
	if list.is_empty():
		return
	var def := DB.status(status_id)
	if def.stack_rule == "stacks" and int(list[0]["stacks"]) > 1:
		list[0]["stacks"] = int(list[0]["stacks"]) - 1
		return
	list.pop_front()
	if list.is_empty():
		remove(status_id)


## FP-09c: 1 − the maximum life lost to statuses like Blight (never below 0.5).
func max_life_mult() -> float:
	var loss := 0.0
	for id in _active:
		var def := DB.status(id)
		if def.max_life_loss_per_stack > 0.0:
			loss += def.max_life_loss_per_stack * stacks(id)
	return 1.0 - clampf(loss, 0.0, 0.5)


func remaining(status_id: String) -> float:
	var best := 0.0
	for inst in _active.get(status_id, []):
		best = maxf(best, float(inst["time"]))
	return best


func remove(status_id: String) -> void:
	if _active.erase(status_id):
		expired.emit(status_id)
		CombatEvents.emit_event("status_expired", {"target": owner, "status": status_id})


func clear() -> void:
	_active.clear()


## First living source of an active status (DoT kill attribution), or null.
func source_of(status_id: String) -> Combatant:
	for inst in _active.get(status_id, []):
		var src = inst.get("source")
		if src != null and is_instance_valid(src):
			return src
	return null


func ids() -> Array:
	return _active.keys()


func slow_factor() -> float:
	var slow := 0.0
	for id in _active:
		var def := DB.status(id)
		if def.magnitude_kind == "slow":
			slow = maxf(slow, magnitude(id))
	return 1.0 - clampf(slow, 0.0, 0.9)


## FP-11a: the chance (0–0.9) that the bearer's attacks miss: the strongest "miss_chance" status (Sand-Blinded).
func miss_chance() -> float:
	var miss := 0.0
	for id in _active:
		if DB.status(id).magnitude_kind == "miss_chance":
			miss = maxf(miss, magnitude(id))
	return clampf(miss, 0.0, 0.9)


func damage_taken_mult(damage_type: String = "") -> float:
	var m := 1.0
	for id in _active:
		var def := DB.status(id)
		if def.magnitude_kind != "damage_taken":
			continue
		if not def.damage_taken_types.is_empty() and not def.damage_taken_types.has(damage_type):
			continue
		m += magnitude(id)
	return m


## FP-06: 1 + the summed magnitudes of "dot_taken" statuses (Pact-Bound): scales damage over time taken.
func dot_taken_mult() -> float:
	var m := 1.0
	for id in _active:
		if DB.status(id).magnitude_kind == "dot_taken":
			m += magnitude(id)
	return m


func disables_actions() -> bool:
	for id in _active:
		if DB.status(id).disables_actions:
			return true
	return false
