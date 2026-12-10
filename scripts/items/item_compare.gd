class_name ItemCompare
extends RefCounted
## Item comparison (Day 13, Master Plan §66 "Itemvergleich"): stat deltas between a candidate item
## and the item it would replace. Pure functions; the tooltip renders the result.


## Stat → (candidate − equipped) for every stat either item grants; zero deltas are dropped.
## Weapons also compare average hit damage ("weapon_avg") and attacks per second ("weapon_aps").
static func delta(candidate: ItemInstance, equipped: ItemInstance) -> Dictionary:
	var a: Dictionary = candidate.stats() if candidate != null else {}
	var b: Dictionary = equipped.stats() if equipped != null else {}
	var out := {}
	for k in a.keys() + b.keys():
		if out.has(k):
			continue
		var d := float(a.get(k, 0.0)) - float(b.get(k, 0.0))
		if absf(d) > 0.001:
			out[k] = d
	var ca := candidate.base() if candidate != null else null
	var eb := equipped.base() if equipped != null else null
	if ca != null and ca.phys_max > 0.0:
		var avg_a := (ca.phys_min + ca.phys_max) * 0.5
		var avg_b := (eb.phys_min + eb.phys_max) * 0.5 if eb != null else 0.0
		if absf(avg_a - avg_b) > 0.001:
			out["weapon_avg"] = avg_a - avg_b
		var aps_b := eb.attack_speed if eb != null and eb.phys_max > 0.0 else 0.0
		if absf(ca.attack_speed - aps_b) > 0.001 and eb != null:
			out["weapon_aps"] = ca.attack_speed - aps_b
	return out


## Sum of deltas, used only for the "upgrade?" hint arrow; not a real power estimate.
static func is_upgrade(candidate: ItemInstance, equipped: ItemInstance) -> bool:
	var s := 0.0
	for v in delta(candidate, equipped).values():
		s += float(v)
	return s > 0.0
