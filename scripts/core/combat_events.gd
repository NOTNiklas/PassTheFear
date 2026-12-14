extends Node
## Gameplay event dispatcher (Master Plan §50). Synchronous and ordered (priority, then
## subscription order). Every dispatch carries its nesting depth; dispatches deeper than
## MAX_DEPTH are dropped and counted, so listener chains (reaction → status → reaction …) can
## never recurse without bound. UI keeps listening to EventBus; this is for gameplay systems.
##
## Events and context keys:
##   skill_activated   {source, skill, slot}
##   hit               {source, target, hit, dealt}
##   critical_hit      {source, target, hit, dealt}
##   status_applied    {source, target, status, magnitude, duration}
##   status_expired    {target, status}
##   enemy_killed      {source, target, enemy_id}
##   area_entered      {area_id}        area_exited {area_id}
##   elemental_reaction {source, target, reaction}
##   resource_consumed {source, resource, amount}
##   hit_blocked       {source, target, hit}   (VS-02f: a block, for Combat Focus and counters)
##   trap_triggered    {source, position, radius, skill_id}   (FP-04: a trap sprang, Hunter's Instinct)
##   low_life          {source, target}   (FP-08: a hit took the target below Combatant.LOW_LIFE; Last Stand)

const MAX_DEPTH := 4
const EVENTS := ["skill_activated", "hit", "critical_hit", "status_applied", "status_expired", "enemy_killed",
	"area_entered", "area_exited", "elemental_reaction", "resource_consumed", "hit_blocked",
	"boss_engaged", "boss_phase_changed", "boss_defeated", "trap_triggered", "low_life", "status_burst"]

var depth := 0
var dropped := 0
var counts: Dictionary = {}
var _listeners: Dictionary = {}  # event -> Array of {"p": int, "cb": Callable}


func subscribe(event: String, cb: Callable, priority: int = 0) -> void:
	if not event in EVENTS:
		Log.error("combat", "subscribe to unknown event '%s'" % event)
		return
	var list: Array = _listeners.get(event, [])
	list.append({"p": priority, "cb": cb})
	list.sort_custom(func(a, b): return a["p"] > b["p"])  # stable enough for equal priorities
	_listeners[event] = list


func unsubscribe(event: String, cb: Callable) -> void:
	var list: Array = _listeners.get(event, [])
	for i in range(list.size() - 1, -1, -1):
		if list[i]["cb"] == cb:
			list.remove_at(i)


## Dispatches an event; returns false if it was dropped by the depth guard.
func emit_event(event: String, ctx: Dictionary) -> bool:
	if depth >= MAX_DEPTH:
		dropped += 1
		Log.warn("combat", "event '%s' dropped at depth %d (recursion guard)" % [event, depth])
		return false
	counts[event] = int(counts.get(event, 0)) + 1
	var list: Array = _listeners.get(event, [])
	if list.is_empty():
		return true
	depth += 1
	ctx["depth"] = depth
	ctx["event"] = event
	for l in list.duplicate():
		var cb: Callable = l["cb"]
		if cb.is_valid():
			cb.call(ctx)
	depth -= 1
	return true


func reset_stats() -> void:
	dropped = 0
	counts.clear()
