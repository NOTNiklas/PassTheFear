extends Node
## Quest state machine. The quest log, the HUD tracker and the dialogue panel only display this data.
##
## Status flow (VS-01s):
##   locked → available → active → ready → done
## - locked → available: every prerequisite is done.
## - available → active: the player accepts it from its giver NPC. A quest without a giver skips
##   "available" and starts by itself.
## - active → ready: every objective is done.
## - ready → done: the player hands it in to its turn-in NPC, and the rewards are paid. A quest without
##   a turn-in NPC skips "ready" and pays out at once.
##
## Objective types: kill, kill_boss, reach, collect, talk, interact, event, item, enter (QuestDefinition).
## interact / event objectives read world flags, item objectives the quest bag, enter objectives the
## areas visited and kill_boss objectives the bosses defeated, so a lever pulled, a sigil found or a
## boss slain before the quest started still counts (_sync_world).
## VS-03: a quest with `choices` is handed in with one of them (turn_in(qid, choice_id)).

const STATUSES := ["locked", "available", "active", "ready", "done"]
## Quests taken out of the game (VS acceptance: the spike's Hollow King quest). Old saves still carry
## them; they are dropped silently instead of being reported as unknown.
const RETIRED := ["q_hollow_king"]

var states: Dictionary = {}  # quest_id -> {"status": one of STATUSES, "progress": {obj_id: n}}


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.area_entered.connect(func(id: String): _progress("enter", id))
	EventBus.world_flag_changed.connect(func(_id: String, on: bool):
		if on:
			_sync_all())
	EventBus.quest_item_changed.connect(func(_id: String, have: bool):
		if have:
			_sync_all())


func reset() -> void:
	states.clear()
	for id in DB.quests:
		states[id] = {"status": "locked", "progress": {}}
	_unlock_available()


func status(qid: String) -> String:
	return str(states.get(qid, {}).get("status", "locked"))


func _unlock_available() -> void:
	for id in DB.quests:
		var q: QuestDefinition = DB.quests[id]
		if status(id) != "locked":
			continue
		var ok := true
		for p in q.prerequisites:
			if status(p) != "done":
				ok = false
		if not ok:
			continue
		if q.giver != "":
			states[id] = {"status": "available", "progress": {}}
			var npc := DB.npc(q.giver)
			if npc != null:
				EventBus.message.emit("%s has a task for you." % npc.display_name, Color(1, 0.85, 0.4))
			EventBus.quest_updated.emit(id)
		else:
			_start(id)


func _start(qid: String) -> void:
	var q: QuestDefinition = DB.quests[qid]
	states[qid] = {"status": "active", "progress": {}}
	EventBus.message.emit("New quest: " + q.display_name, Color(1, 0.85, 0.4))
	EventBus.quest_updated.emit(qid)
	_sync_world(qid)


## The player accepts an available quest from its giver. Returns false if it is not available.
func accept(qid: String) -> bool:
	if status(qid) != "available":
		return false
	_start(qid)
	return true


## The player hands a ready quest in. A quest with choices needs one of their ids. Returns false if it
## is not ready or the choice is unknown.
func turn_in(qid: String, choice_id: String = "") -> bool:
	if status(qid) != "ready":
		return false
	var q: QuestDefinition = DB.quests[qid]
	var choice := {}
	if not q.choices.is_empty():
		for c in q.choices:
			if str(c.get("id", "")) == choice_id:
				choice = c
		if choice.is_empty():
			return false
	_finish(qid, choice)
	return true


## The choice taken when the quest was handed in ("" = none / not yet). Read from its world flag.
func choice_made(qid: String) -> String:
	var q: QuestDefinition = DB.quests.get(qid)
	if q == null:
		return ""
	for c in q.choices:
		if GameState.has_flag(str(c.get("flag", ""))):
			return str(c.get("id", ""))
	return ""


## Quests whose objectives the player is working on (they take progress).
func active_quests() -> Array:
	var out := []
	for id in states:
		if states[id]["status"] == "active":
			out.append(id)
	return out


## Quests the HUD tracker shows: active ones and ready ones waiting to be handed in.
func tracked_quests() -> Array:
	var out := []
	for id in states:
		if states[id]["status"] in ["active", "ready"]:
			out.append(id)
	return out


## The quests an NPC has something to say about, as [{"quest": id, "role": offer|turn_in|active|done}].
## offer = available from this giver; turn_in = ready and this NPC takes it back; active = running and
## given by or returned to this NPC; done = finished and given by this NPC.
func npc_topics(npc_id: String) -> Array:
	var out := []
	for qid in DB.quests:
		var q: QuestDefinition = DB.quests[qid]
		var st := status(qid)
		var role := ""
		if st == "available" and q.giver == npc_id:
			role = "offer"
		elif st == "ready" and q.turn_in == npc_id:
			role = "turn_in"
		elif st in ["active", "ready"] and (q.giver == npc_id or q.turn_in == npc_id):
			role = "active"
		elif st == "done" and q.giver == npc_id:
			role = "done"
		if role != "":
			out.append({"quest": qid, "role": role})
	return out


func objective_text(qid: String) -> Array:
	var q: QuestDefinition = DB.quests.get(qid)
	var lines := []
	if q == null:
		return lines
	for o in q.objectives:
		var n := int(states[qid]["progress"].get(o["id"], 0))
		var done := n >= int(o["count"])
		if int(o["count"]) > 1:
			lines.append(("[x] " if done else "[ ] ") + "%s (%d/%d)" % [o["text"], min(n, int(o["count"])), int(o["count"])])
		else:
			lines.append(("[x] " if done else "[ ] ") + str(o["text"]))
	if status(qid) == "ready":
		var npc := DB.npc(q.turn_in)
		lines.append("[ ] Return to " + (npc.display_name if npc != null else q.turn_in))
	return lines


func _progress(type: String, target: String, amount: int = 1) -> void:
	for qid in active_quests():
		var q: QuestDefinition = DB.quests[qid]
		var changed := false
		for o in q.objectives:
			if o["type"] == type and (o["target"] == target or o["target"] == "any"):
				var p: Dictionary = states[qid]["progress"]
				var cur := int(p.get(o["id"], 0))
				if cur < int(o["count"]):
					p[o["id"]] = cur + amount
					changed = true
		if changed:
			EventBus.quest_updated.emit(qid)
			_check_complete(qid)


## Raises interact / event / item objectives of an active quest to what the world already holds.
func _sync_world(qid: String) -> void:
	if status(qid) != "active":
		return
	var q: QuestDefinition = DB.quests[qid]
	var changed := false
	for o in q.objectives:
		var met := false
		match str(o["type"]):
			"interact", "event":
				met = GameState.has_flag(str(o["target"]))
			"item":
				met = GameState.has_quest_item(str(o["target"]))
			"enter":
				met = (GameState.world.get("areas_visited", []) as Array).has(str(o["target"]))
			"kill_boss":
				met = GameState.boss_kills(str(o["target"])) > 0
		var p: Dictionary = states[qid]["progress"]
		if met and int(p.get(o["id"], 0)) < int(o["count"]):
			p[o["id"]] = int(o["count"])
			changed = true
	if changed:
		EventBus.quest_updated.emit(qid)
		_check_complete(qid)


func _sync_all() -> void:
	for qid in active_quests():
		_sync_world(qid)


func _check_complete(qid: String) -> void:
	var q: QuestDefinition = DB.quests[qid]
	for o in q.objectives:
		if int(states[qid]["progress"].get(o["id"], 0)) < int(o["count"]):
			return
	if q.turn_in != "":
		states[qid]["status"] = "ready"
		var npc := DB.npc(q.turn_in)
		EventBus.message.emit("%s: return to %s" % [q.display_name, npc.display_name if npc != null else q.turn_in],
			Color(1, 0.85, 0.4))
		EventBus.quest_updated.emit(qid)
		return
	_finish(qid)


func _finish(qid: String, choice: Dictionary = {}) -> void:
	var q: QuestDefinition = DB.quests[qid]
	states[qid]["status"] = "done"
	EventBus.message.emit("Quest complete: " + q.display_name, Color(1, 0.85, 0.4))
	if str(choice.get("flag", "")) != "":
		GameState.set_flag(str(choice["flag"]))
	GameState.add_xp(q.reward_xp + float(choice.get("reward_xp", 0.0)))
	GameState.passive_points += q.reward_passive_points
	if q.reward_passive_points > 0:
		EventBus.message.emit("+%d passive point%s" % [q.reward_passive_points, "s" if q.reward_passive_points > 1 else ""],
			Color(1, 0.85, 0.4))
	var items: Array = Array(q.reward_items) + Array(choice.get("reward_items", []))
	for id in items:
		var it := ItemInstance.create(id, GameState.level)
		if not GameState.inventory.add(it):
			# a full bag never loses a reward: it drops at the player's feet
			var area := Engine.get_main_loop().current_scene as AreaBase if Engine.get_main_loop() is SceneTree else null
			if area != null and area.player != null and area.has_method("drop_item"):
				area.drop_item(it, area.player.global_position)
				EventBus.message.emit("Inventory full – %s dropped at your feet" % it.display_name(), Color(1, 0.6, 0.3))
			elif GameState.stash.add(it):
				EventBus.message.emit("Inventory full – %s sent to your stash" % it.display_name(), Color(1, 0.6, 0.3))
			else:
				EventBus.message.emit("Inventory and stash full – reward lost: " + it.display_name(), Color(1, 0.3, 0.3))
	Sfx.play("levelup")
	EventBus.quest_updated.emit(qid)
	_unlock_available()


func notify_reach(target: String) -> void:
	_progress("reach", target)


## The player talked to an NPC (dialogue opened).
func notify_talk(npc_id: String) -> void:
	_progress("talk", npc_id)


func _on_enemy_killed(enemy_id: String, _pos: Vector3, _xp: float, _boss: bool) -> void:
	_progress("kill", enemy_id)


func _on_boss_defeated(enemy_id: String) -> void:
	_progress("kill_boss", enemy_id)


func is_done(qid: String) -> bool:
	return status(qid) == "done"


func to_dict() -> Dictionary:
	return states.duplicate(true)


## Restores quest states; unknown quests are dropped, statuses/progress are checked, and quests
## added to the game since the save unlock normally. Returns notes for the save log.
## Call after GameState.load_dict: active quests re-read world flags and the quest bag.
func load_dict(d: Dictionary) -> Array:
	var notes: Array = []
	reset()
	for id in d:
		if not states.has(id):
			if not (str(id) in RETIRED):
				notes.append("unknown quest %s dropped" % id)
			continue
		var q = d[id]
		if not (q is Dictionary) or not (str(q.get("status", "")) in STATUSES):
			notes.append("quest %s has a bad state, reset" % id)
			continue
		var prog := {}
		if q.get("progress") is Dictionary:
			for k in q["progress"]:
				prog[str(k)] = maxi(0, int(q["progress"][k]))  # JSON numbers come back as floats
		states[id] = {"status": str(q["status"]), "progress": prog}
	_unlock_available()
	_sync_all()
	return notes
