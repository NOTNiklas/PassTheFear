extends Node
## Quest state machine. The quest log UI only displays this data.

var states: Dictionary = {}  # quest_id -> {"status": locked|active|done, "progress": {obj_id: n}}


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func reset() -> void:
	states.clear()
	for id in DB.quests:
		states[id] = {"status": "locked", "progress": {}}
	_unlock_available()


func _unlock_available() -> void:
	for id in DB.quests:
		var q: QuestDefinition = DB.quests[id]
		if states.get(id, {}).get("status", "locked") != "locked":
			continue
		var ok := true
		for p in q.prerequisites:
			if states.get(p, {}).get("status", "") != "done":
				ok = false
		if ok:
			states[id] = {"status": "active", "progress": {}}
			EventBus.message.emit("New quest: " + q.display_name, Color(1, 0.85, 0.4))
			EventBus.quest_updated.emit(id)


func active_quests() -> Array:
	var out := []
	for id in states:
		if states[id]["status"] == "active":
			out.append(id)
	return out


func objective_text(qid: String) -> Array:
	var q: QuestDefinition = DB.quests.get(qid)
	var lines := []
	if q == null:
		return lines
	for o in q.objectives:
		var n := int(states[qid]["progress"].get(o["id"], 0))
		var done := n >= int(o["count"])
		lines.append(("[x] " if done else "[ ] ") + "%s (%d/%d)" % [o["text"], min(n, int(o["count"])), int(o["count"])])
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


func _check_complete(qid: String) -> void:
	var q: QuestDefinition = DB.quests[qid]
	for o in q.objectives:
		if int(states[qid]["progress"].get(o["id"], 0)) < int(o["count"]):
			return
	states[qid]["status"] = "done"
	EventBus.message.emit("Quest complete: " + q.display_name, Color(1, 0.85, 0.4))
	GameState.add_xp(q.reward_xp)
	GameState.passive_points += q.reward_passive_points
	for id in q.reward_items:
		var it := ItemInstance.create(id, GameState.level)
		if not GameState.inventory.add(it):
			EventBus.message.emit("Inventory full – reward lost: " + it.display_name(), Color(1, 0.3, 0.3))
	Sfx.play("levelup")
	EventBus.quest_updated.emit(qid)
	_unlock_available()


func notify_reach(target: String) -> void:
	_progress("reach", target)


func _on_enemy_killed(enemy_id: String, _pos: Vector3, _xp: float, _boss: bool) -> void:
	_progress("kill", enemy_id)


func _on_boss_defeated(enemy_id: String) -> void:
	_progress("kill_boss", enemy_id)


func is_done(qid: String) -> bool:
	return states.get(qid, {}).get("status", "") == "done"


func to_dict() -> Dictionary:
	return states.duplicate(true)


## Restores quest states; unknown quests are dropped, statuses/progress are checked, and quests
## added to the game since the save unlock normally. Returns notes for the save log.
func load_dict(d: Dictionary) -> Array:
	var notes: Array = []
	reset()
	for id in d:
		if not states.has(id):
			notes.append("unknown quest %s dropped" % id)
			continue
		var q = d[id]
		if not (q is Dictionary) or not (str(q.get("status", "")) in ["locked", "active", "done"]):
			notes.append("quest %s has a bad state, reset" % id)
			continue
		var prog := {}
		if q.get("progress") is Dictionary:
			for k in q["progress"]:
				prog[str(k)] = maxi(0, int(q["progress"][k]))  # JSON numbers come back as floats
		states[id] = {"status": str(q["status"]), "progress": prog}
	_unlock_available()
	return notes
