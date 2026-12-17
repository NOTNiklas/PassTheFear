class_name Tutorial
extends Node
## QA-04: the guided first minutes and the contextual first-occurrence hints.
## - Content is data (data/tutorial/tutorial.tres, TutorialData). Every step and hint is completed by a
##   real gameplay event: EventBus signals (player_action, item_picked, level_up, boss_engaged, ...) and a
##   few polled states (walked distance, life, equipment, allocated passives) all funnel into `notify`.
## - Steps may be completed in any order (a player who already rolled is never asked to roll); the card
##   shows the first open step whose area and condition fit right now.
## - Progress lives in the character's save: GameState.world["tutorial"] = {done, seen, skipped}.
##   "Skip tutorial" sets `skipped` for this character; the "Tutorial and hints" setting turns the
##   whole system off for every character. The Help page (CodexPanel) lists everything regardless.
## One instance per area scene, owned by GameUI (TutorialPanel shows what it emits).

## The step to show now ({} = none).
signal step_changed(step: Dictionary)
## A first-occurrence hint to show once.
signal hint_shown(hint: Dictionary)
## A step was completed (for the panel's tick animation).
signal step_completed(step_id: String)

const DATA_PATH := "res://data/tutorial/tutorial.tres"
const MOVE_DISTANCE := 6.0
const WOUNDED := 0.75
const LOW_LIFE := 0.3
const POLL := 0.2

static var _data: TutorialData

var current: Dictionary = {}
var _walked := 0.0
var _last_pos := Vector3.INF
var _equip_key := ""
var _poll_t := 0.0


static func data() -> TutorialData:
	if _data == null:
		_data = load(DATA_PATH) as TutorialData
		if _data == null:
			_data = TutorialData.new()
	return _data


static func new_state() -> Dictionary:
	return {"done": [], "seen": [], "skipped": false}


## A clean tutorial state from save data (unknown ids dropped). `legacy_skipped`: used when the save has
## no tutorial state at all (a character from before QA-04).
static func sanitize(v: Variant, legacy_skipped: bool) -> Dictionary:
	var s := new_state()
	if not v is Dictionary:
		s["skipped"] = legacy_skipped
		return s
	var d: Dictionary = v
	var step_ids := ids(data().steps)
	var hint_ids := ids(data().hints)
	for id in d.get("done", []):
		if step_ids.has(str(id)) and not (s["done"] as Array).has(str(id)):
			(s["done"] as Array).append(str(id))
	for id in d.get("seen", []):
		if hint_ids.has(str(id)) and not (s["seen"] as Array).has(str(id)):
			(s["seen"] as Array).append(str(id))
	s["skipped"] = bool(d.get("skipped", false))
	return s


static func ids(list: Array[Dictionary]) -> Array:
	return list.map(func(e: Dictionary) -> String: return str(e.get("id", "")))


## The character's tutorial state (created on demand).
static func state() -> Dictionary:
	if not GameState.world.get("tutorial") is Dictionary:
		GameState.world["tutorial"] = new_state()
	return GameState.world["tutorial"]


static func enabled() -> bool:
	return bool(Settings.get_value("tutorial_hints")) and not bool(state().get("skipped", false))


static func is_done(step_id: String) -> bool:
	return (state()["done"] as Array).has(step_id)


static func is_seen(hint_id: String) -> bool:
	return (state()["seen"] as Array).has(hint_id)


static func entry(id: String) -> Dictionary:
	for e in data().steps + data().hints:
		if str(e.get("id", "")) == id:
			return e
	return {}


## Text with its {action} tokens replaced by the active device's button: "[LMB]" / "(A)", wrapped as
## BBCode chips when `bbcode`. {move}, {click} and {rclick} name the movement keys and mouse buttons
## (on the gamepad: left stick, A and X, the virtual cursor's buttons).
static func format(text: String, bbcode: bool = true, pad: Variant = null) -> String:
	var on_pad: bool = InputDevice.pad if pad == null else bool(pad)
	var out := text
	var guard := 0
	while out.find("{") >= 0 and guard < 32:
		guard += 1
		var a := out.find("{")
		var b := out.find("}", a)
		if b < 0:
			break
		var token := out.substr(a + 1, b - a - 1)
		out = out.substr(0, a) + glyph(token, on_pad, bbcode) + out.substr(b + 1)
	return out


static func glyph(token: String, on_pad: bool, bbcode: bool = true) -> String:
	var l := ""
	match token:
		"move":
			l = "Left stick" if on_pad else "".join(["move_forward", "move_left", "move_back", "move_right"].map(
				func(a: String) -> String: return InputDevice.label(a, false)))
		"click":
			l = "A" if on_pad else "LMB"
		"rclick":
			l = "X" if on_pad else "RMB"
		_:
			l = InputDevice.label(token, on_pad)
	var chip := ("(%s)" if on_pad else "[%s]") % l
	if not bbcode:
		return chip
	return "[color=#%s][b]%s[/b][/color]" % [UIPalette.GOLD_200.to_html(false), chip.replace("[", "[lb]")]


## Marks this character's tutorial as skipped (steps and hints stop; the Help page keeps them).
static func skip() -> void:
	state()["skipped"] = true


## Starts the tutorial over for this character.
static func restart() -> void:
	GameState.world["tutorial"] = new_state()


func _ready() -> void:
	add_to_group("tutorial")
	EventBus.player_action.connect(notify)
	EventBus.item_picked.connect(_on_item)
	EventBus.level_up.connect(func(_lv: int): notify("level_up"))
	EventBus.inventory_full.connect(func(): notify("inventory_full"))
	EventBus.boss_engaged.connect(func(_n: String, _c: Node): notify("boss"))
	EventBus.player_died.connect(func(): notify("death"))
	EventBus.service_opened.connect(func(kind: String):
		notify("service_" + kind)
		if kind == "waypoint":
			notify("waypoint"))
	EventBus.waypoint_discovered.connect(func(_id: String): notify("waypoint"))
	EventBus.ui_panel_toggled.connect(func(panel: String, open: bool):
		if open:
			notify("panel_" + panel))
	EventBus.area_entered.connect(func(id: String):
		if not SceneRouter.is_hub(id):
			notify("area_wild"))
	_equip_key = _equipment_key()
	if GameState.active and not SceneRouter.is_hub(GameState.current_area):
		notify.call_deferred("area_wild")
	refresh.call_deferred()


## A gameplay event: completes every open step that waits for it and shows its first-occurrence hint.
func notify(event: String) -> void:
	if not GameState.active or event == "":
		return
	var st := state()
	for s in data().steps:
		var id := str(s.get("id", ""))
		if (st["done"] as Array).has(id) or not _matches(s, event):
			continue
		(st["done"] as Array).append(id)
		step_completed.emit(id)
	if enabled():
		for h in data().hints:
			var hid := str(h.get("id", ""))
			if not (st["seen"] as Array).has(hid) and _matches(h, event):
				(st["seen"] as Array).append(hid)
				hint_shown.emit(h)
	refresh()


static func _matches(e: Dictionary, event: String) -> bool:
	return str(e.get("event", "")) == event or (e.get("events", []) as Array).has(event)


## The first open step that fits the current area and condition ({} = none, or tutorial off).
func next_step() -> Dictionary:
	if not enabled() or not GameState.active:
		return {}
	var hub := SceneRouter.is_hub(GameState.current_area)
	for s in data().steps:
		if is_done(str(s.get("id", ""))):
			continue
		var area := str(s.get("area", "any"))
		if area == "hub" and not hub or area == "wild" and hub:
			continue
		if not _condition(str(s.get("when", ""))):
			continue
		return s
	return {}


func _condition(when: String) -> bool:
	match when:
		"":
			return true
		"wounded":
			var p := _player()
			return p != null and p.combatant.life < p.combatant.max_life() * WOUNDED
		"has_gear":
			for e in GameState.inventory.entries:
				var it: ItemInstance = e["item"]
				if it.is_equippable() and GameState.inventory.meets_requirements(it):
					return true
			return false
		"has_point":
			return GameState.passive_points > 0
	return false


func refresh() -> void:
	var s := next_step()
	if str(s.get("id", "")) != str(current.get("id", "")):
		current = s
		step_changed.emit(s)


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player if is_inside_tree() else null


func _equipment_key() -> String:
	var parts: Array = []
	for slot in GameState.inventory.equipment:
		parts.append("%s=%d" % [slot, (GameState.inventory.equipment[slot] as Object).get_instance_id()])
	parts.sort()
	return ",".join(parts)


func _on_item(it: ItemInstance) -> void:
	notify("item_picked")
	if it.rarity >= ItemInstance.Rarity.LEGENDARY:
		notify("item_legendary")
	elif it.rarity >= ItemInstance.Rarity.RARE:
		notify("item_rare")
	if it.base() != null and it.base().item_class == "currency":
		notify("item_currency")


func _process(delta: float) -> void:
	if not GameState.active:
		return
	var p := _player()
	if p != null and not is_done("move"):
		var pos := p.global_position
		if _last_pos != Vector3.INF:
			_walked += Vector2(pos.x - _last_pos.x, pos.z - _last_pos.z).length()
		_last_pos = pos
		if _walked >= MOVE_DISTANCE:
			notify("move")
	_poll_t -= delta
	if _poll_t > 0.0:
		return
	_poll_t = POLL
	var key := _equipment_key()
	if key != _equip_key:
		_equip_key = key
		notify("equip")
	if GameState.allocated.size() > 1 and not is_done("passive"):
		notify("passive")
	if p != null and not p.is_dead() and p.combatant.life < p.combatant.max_life() * LOW_LIFE:
		notify("low_life")
	refresh()
