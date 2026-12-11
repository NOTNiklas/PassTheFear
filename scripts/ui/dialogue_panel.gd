class_name DialoguePanel
extends PanelContainer
## VS-01s: talking to an NPC (EventBus.dialogue_opened). Shows the greeting and one topic per quest
## the NPC offers ("!"), takes back ("?"), is running or has finished; topics lead to the quest line
## with Accept / Complete / Back. Lines come from NpcDefinition.quest_lines[quest_id]:
##   offer, accepted, active, turn_in, done  (a missing line falls back to the quest text).
## VS-03 adds branching dialogue and voice on top. Closes when the player walks away.

const WALK_AWAY := 4.0

var npc_id := ""
var _name: Label
var _title: Label
var _text: Label
var _options: VBoxContainer
var _opened_at := Vector3.INF


func _init() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(520, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.name = "Body"
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	_name = UIKit.label("", 24, UIKit.GOLD)
	v.add_child(_name)
	_title = UIKit.label("", 14, UIKit.DIM)
	v.add_child(_title)
	v.add_child(HSeparator.new())
	_text = UIKit.label("", 17, UIKit.TEXT)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(490, 60)
	v.add_child(_text)
	v.add_child(HSeparator.new())
	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 5)
	v.add_child(_options)


func open(id: String) -> void:
	npc_id = id
	var d := DB.npc(id)
	if d == null:
		return
	_name.text = d.display_name
	_name.add_theme_color_override("font_color", d.plate_color)
	_title.text = d.title
	_title.visible = d.title != ""
	show_home()
	visible = true
	var p := get_tree().get_first_node_in_group("player") as Node3D
	_opened_at = p.global_position if p != null else Vector3.INF


func close() -> void:
	if visible:
		visible = false
		EventBus.ui_panel_toggled.emit("dialogue", false)


func _line(qid: String, key: String, fallback: String) -> String:
	var d := DB.npc(npc_id)
	var lines: Dictionary = d.quest_lines.get(qid, {}) if d != null else {}
	var s := str(lines.get(key, ""))
	return s if s != "" else fallback


func _clear() -> void:
	for c in _options.get_children():
		_options.remove_child(c)
		c.queue_free()


## The NPC's first page: greeting and topics. Returns the topic button labels (for tests).
func show_home() -> Array:
	var d := DB.npc(npc_id)
	_text.text = d.greeting if d != null else ""
	_clear()
	var labels: Array = []
	for t in QuestManager.npc_topics(npc_id):
		var qid: String = t["quest"]
		var q: QuestDefinition = DB.quests[qid]
		var txt := ""
		var cb: Callable
		match t["role"]:
			"turn_in":
				txt = "[?] " + q.display_name
				cb = func(): show_turn_in(qid)
			"offer":
				txt = "[!] " + q.display_name
				cb = func(): show_offer(qid)
			"active":
				txt = q.display_name
				cb = func(): show_line(qid, "active", "Do what you must, then come back.")
			"done":
				txt = q.display_name + "  (done)"
				cb = func(): show_line(qid, "done", "You have my thanks.")
		labels.append(txt)
		_options.add_child(UIKit.button(txt, cb, 16))
	_options.add_child(UIKit.button("Farewell", close, 16))
	return labels


func show_offer(qid: String) -> void:
	var q: QuestDefinition = DB.quests[qid]
	_text.text = _line(qid, "offer", q.description)
	_clear()
	_options.add_child(UIKit.button("Accept: " + q.display_name, func(): accept(qid), 16))
	_options.add_child(UIKit.button("Not now", show_home, 16))


func accept(qid: String) -> void:
	if QuestManager.accept(qid):
		Sfx.play("ui")
		_text.text = _line(qid, "accepted", DB.quests[qid].description)
	_clear()
	_options.add_child(UIKit.button("Back", show_home, 16))
	_options.add_child(UIKit.button("Farewell", close, 16))


func show_turn_in(qid: String) -> void:
	_text.text = _line(qid, "turn_in", "It is done, then.")
	_clear()
	_options.add_child(UIKit.button("Complete: " + DB.quests[qid].display_name, func(): complete(qid), 16))
	_options.add_child(UIKit.button("Back", show_home, 16))


func complete(qid: String) -> void:
	QuestManager.turn_in(qid)
	show_home()


func show_line(qid: String, key: String, fallback: String) -> void:
	_text.text = _line(qid, key, fallback)
	_clear()
	_options.add_child(UIKit.button("Back", show_home, 16))


func _process(_d: float) -> void:
	if not visible or _opened_at == Vector3.INF:
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p != null and p.global_position.distance_to(_opened_at) > WALK_AWAY:
		close()
