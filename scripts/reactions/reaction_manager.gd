extends Node
## Elemental reaction engine (Master Plan §20, Day 7). Listens to CombatEvents "hit" and
## "status_applied", picks the highest-priority matching ReactionData for the target, enforces a
## per-target cooldown and a chain-depth limit, then applies the effect and emits
## "elemental_reaction". Loop safety: CombatEvents.MAX_DEPTH + ReactionData.max_chain_depth +
## per-target cooldown (R-09).

const LEVEL_GROWTH := 0.15

## Reactions by trigger event, sorted by priority (desc).
var _by_trigger: Dictionary = {}
var _loaded := false
## target instance id -> {reaction_id: msec when ready again}
var _cooldowns: Dictionary = {}
## Counters for tests / debugging.
var fired: Dictionary = {}
var blocked_by_cooldown := 0
var blocked_by_depth := 0
## Last zone created (tests drive it manually).
var last_zone: ReactionZone


func _ready() -> void:
	CombatEvents.subscribe("hit", _on_hit, -10)
	CombatEvents.subscribe("status_applied", _on_status_applied, -10)
	CombatEvents.subscribe("critical_hit", _on_crit, -10)


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for id in DB.reactions:
		register(DB.reactions[id])


## Adds (or replaces) a reaction definition at runtime.
func register(r: ReactionData) -> void:
	unregister(r.reaction_id)
	var list: Array = _by_trigger.get(r.trigger, [])
	list.append(r)
	list.sort_custom(func(a, b): return a.priority > b.priority)
	_by_trigger[r.trigger] = list


func unregister(reaction_id: String) -> void:
	for t in _by_trigger:
		var list: Array = _by_trigger[t]
		for i in range(list.size() - 1, -1, -1):
			if list[i].reaction_id == reaction_id:
				list.remove_at(i)


func reactions_for(trigger: String) -> Array:
	_ensure_loaded()
	return _by_trigger.get(trigger, [])


func reset_state() -> void:
	_cooldowns.clear()
	fired.clear()
	blocked_by_cooldown = 0
	blocked_by_depth = 0


# ----------------------------------------------------------------- matching
func _on_hit(ctx: Dictionary) -> void:
	var dealt: Dictionary = ctx.get("dealt", {})
	var total := 0.0
	for v in dealt.values():
		total += float(v)
	_evaluate("hit", ctx, total)


## VS-02 (Phantom Burst): reactions can trigger on a critical hit (base = the crit's dealt damage).
func _on_crit(ctx: Dictionary) -> void:
	var dealt: Dictionary = ctx.get("dealt", {})
	var total := 0.0
	for v in dealt.values():
		total += float(v)
	_evaluate("critical_hit", ctx, total)


func _on_status_applied(ctx: Dictionary) -> void:
	_evaluate("status_applied", ctx, -1.0)


func _matches_trigger(r: ReactionData, ctx: Dictionary) -> bool:
	if r.trigger == "hit" or r.trigger == "critical_hit":
		var dealt: Dictionary = ctx.get("dealt", {})
		if r.trigger == "critical_hit" and r.trigger_damage_types.is_empty():
			return true
		for t in r.trigger_damage_types:
			if float(dealt.get(t, 0.0)) > 0.0:
				return true
		return false
	return r.trigger_statuses.has(str(ctx.get("status", "")))


func _evaluate(trigger: String, ctx: Dictionary, hit_base: float) -> void:
	var target: Combatant = ctx.get("target")
	if target == null or not is_instance_valid(target) or target.dead:
		return
	var depth: int = ctx.get("depth", 1)
	for r: ReactionData in reactions_for(trigger):
		if not _matches_trigger(r, ctx):
			continue
		if not _has_all(target, r.required_statuses):
			continue
		if depth > r.max_chain_depth:
			blocked_by_depth += 1
			continue
		if _on_cooldown(target, r):
			blocked_by_cooldown += 1
			continue
		var base := hit_base if hit_base >= 0.0 else _status_base(target, r)
		fire(r, ctx.get("source"), target, base)
		return  # one reaction per event and target


func _has_all(target: Combatant, ids: PackedStringArray) -> bool:
	for id in ids:
		if not target.has_status(id):
			return false
	return true


func _status_base(target: Combatant, r: ReactionData) -> float:
	var base := 0.0
	for id in r.required_statuses:
		var sd := DB.status(id)
		if sd != null and sd.magnitude_kind == "dps":
			base += target.status.magnitude(id)
	return base


func _on_cooldown(target: Combatant, r: ReactionData) -> bool:
	var per: Dictionary = _cooldowns.get(target.get_instance_id(), {})
	return Time.get_ticks_msec() < int(per.get(r.reaction_id, 0))


# ----------------------------------------------------------------- effects
## Fires a reaction on `target` (also callable directly). base: see ReactionData.damage_mult.
func fire(r: ReactionData, source: Combatant, target: Combatant, base: float) -> void:
	var tid := target.get_instance_id()
	var per: Dictionary = _cooldowns.get(tid, {})
	per[r.reaction_id] = Time.get_ticks_msec() + int(r.cooldown * 1000.0)
	_cooldowns[tid] = per
	fired[r.reaction_id] = int(fired.get(r.reaction_id, 0)) + 1
	for id in r.consumes:
		target.remove_status(id)
	CombatEvents.emit_event("elemental_reaction", {"source": source, "target": target, "reaction": r.reaction_id})
	var actor := target.actor()
	var in_world := actor != null and actor.is_inside_tree()
	if in_world:
		var pos := actor.global_position
		EventBus.reaction_triggered.emit(pos + Vector3(0, 2.6, 0), r.display_name, r.color)
		Vfx.ring(actor, pos, maxf(r.radius, 1.2), r.color, 0.4)
		Vfx.flash(actor, pos + Vector3(0, 1.0, 0), maxf(r.radius * 0.5, 0.8), r.color)
	match r.effect:
		"zone":
			var zone := ReactionZone.new()
			zone.setup(r, source, target, base, _ally_mask(actor) if in_world else 0)
			last_zone = zone
			if in_world:
				Vfx._world(actor).add_child(zone)
				zone.global_position = actor.global_position
				Vfx.ground_decal(actor, actor.global_position, r.radius, Color(r.color, 0.35), r.zone_duration)
			else:
				add_child(zone)
		_:
			for c in _burst_targets(r, target, actor, in_world):
				deliver(r, source, c, base)


func _burst_targets(r: ReactionData, target: Combatant, actor: Node3D, in_world: bool) -> Array:
	var out := [target]
	if r.radius > 0.0 and in_world:
		for hb in HitQuery.hurtboxes_in_radius(actor, actor.global_position, r.radius, _ally_mask(actor)):
			var c: Combatant = hb.actor.get("combatant")
			if c != null and c != target and not c.dead:
				out.append(c)
	return out


## Hurtbox layer of the reacting target's own team (reactions spread among its allies).
func _ally_mask(actor: Node3D) -> int:
	if actor == null:
		return 0
	return Hurtbox.layer_for("player_team" if actor.is_in_group("player_team") else "enemy")


## Applies one reaction's damage and status to one combatant.
func deliver(r: ReactionData, source: Combatant, c: Combatant, base: float) -> void:
	if c == null or not is_instance_valid(c) or c.dead:
		return
	var level := source.level if source != null and is_instance_valid(source) else 1
	var dmg := r.damage_mult * base + r.flat_damage * (1.0 + LEVEL_GROWTH * (level - 1))
	if source != null and is_instance_valid(source):
		# FP-07 "reaction_damage" (Elemental Dominance): stronger reactions
		dmg *= 1.0 + source.stats.get_stat("reaction_damage") / 100.0
	if dmg > 0.0:
		var hit := HitData.new()
		hit.source = source if source != null and is_instance_valid(source) else null
		hit.skill_id = r.reaction_id
		hit.damage = {r.damage_type: dmg}
		hit.tags = PackedStringArray(["reaction", r.reaction_id])
		hit.can_be_evaded = false
		hit.attacker_level = level
		var a := c.actor()
		if a != null and a.is_inside_tree():
			hit.origin = a.global_position
		var dealt := c.take_hit(hit)
		if a != null and a.has_method("on_hit_feedback") and hit.source != null:
			a.on_hit_feedback(hit, dealt)
	if r.apply_status != "" and not c.dead:
		var mag := base * r.apply_magnitude_mult if r.apply_magnitude_mult > 0.0 else -1.0
		c.apply_status(r.apply_status, mag, r.apply_duration, source)
