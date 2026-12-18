class_name GameUI
extends CanvasLayer
## Owns the HUD and all in-game panels; routes the panel hotkeys, pause and death screen.

var hud: HUD
var inventory: InventoryPanel
var character: CharacterPanel
var passives: PassiveTreeUI
var skills: SkillsPanel
var quests: PanelContainer
var service: ServicePanel
var waypoints: WaypointPanel
var dialogue: DialoguePanel
var pause_menu: Control
var pause_box: Control
## B-05: shown instead of leaving when "Save & quit" / "Save & exit" could not save.
var quit_confirm: PanelContainer
var quit_error: Label
var _quit_action := Callable()
var settings: SettingsPanel
## QA-04: guided steps + hints (logic), their card on the HUD, and the Help page of the pause menu.
var tutorial: Tutorial
var tutorial_panel: TutorialPanel
var codex: CodexPanel
## QA-05: "Are you sure?" for selling / salvaging rare and better items.
var confirm: ConfirmDialog
## QA-05: the full-screen area map (Tab / L3).
var area_map: AreaMap
var death: Control
var death_checkpoint: Button
var death_camp: Button
var cursor: GamepadCursor
## QA-05: the ground item whose label is under the mouse (highlighted, tooltip, click picks it up).
var hovered_loot: WorldItem
var _view := Vector2.ZERO


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = HUD.new()
	add_child(hud)
	area_map = AreaMap.new()
	add_child(area_map)
	inventory = InventoryPanel.new()
	_place(inventory, Vector2(716, 170))
	character = CharacterPanel.new()
	_place(character, Vector2(20, 130))
	skills = SkillsPanel.new()
	_place(skills, Vector2(440, 120))
	passives = PassiveTreeUI.new()
	add_child(passives)
	passives.visible = false
	quests = _build_quests()
	_place(quests, Vector2(20, 170))
	service = ServicePanel.new()
	_place(service, Vector2(150, 170))
	EventBus.service_opened.connect(open_service)
	waypoints = WaypointPanel.new()
	_place(waypoints, Vector2(610, 220))
	dialogue = DialoguePanel.new()
	_place(dialogue, Vector2(540, 420))
	EventBus.dialogue_opened.connect(open_dialogue)
	inventory.item_selected.connect(service.select)
	pause_menu = _build_pause()
	death = _build_death()
	tutorial = Tutorial.new()
	add_child(tutorial)
	tutorial_panel = TutorialPanel.new()
	UILayout.pin(tutorial_panel, Vector2(20, 290), Vector2(0, 0))
	add_child(tutorial_panel)
	tutorial_panel.bind(tutorial)
	confirm = ConfirmDialog.new()
	add_child(confirm)
	UIKit.focusable(pause_menu)
	UIKit.focusable(death)
	cursor = GamepadCursor.new()
	# VS-04: dialogue and waypoint travel are button lists – focus navigation on the pad, not the cursor
	cursor.panels = [inventory, character, passives, skills, quests, service]
	cursor.close_requested.connect(func():
		_close_all()
		Sfx.play("ui", null, -10.0))
	add_child(cursor)
	Settings.changed.connect(func(k, _v):
		if k == "ui_scale":
			_view = Vector2.ZERO)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		hud.bind_player(p)


## Panels are designed in the 1600x900 layout and pinned (UILayout) so they stay on screen at
## every interface scale and aspect ratio.
func _place(c: Control, pos: Vector2) -> void:
	c.visible = false
	add_child(c)
	UILayout.pin(c, pos)


func _process(_d: float) -> void:
	var v := get_viewport().get_visible_rect().size
	if v != _view:
		_view = v
		relayout()
	_update_menu_focus()
	if pause_menu.visible and area_map.visible:
		area_map.visible = false
	tutorial_panel.quiet = death.visible
	tutorial_panel.visible = not pause_menu.visible and not area_map.visible and not (character.visible or quests.visible or skills.visible
		or passives.visible or service.visible or waypoints.visible)
	inventory.marked = service.selected if service.visible else null
	_update_loot_hover()


## QA-05: highlights the ground label under the mouse and shows the item's tooltip, compared with the
## gear worn. Off on the gamepad, under an open panel and while paused.
func _update_loot_hover() -> void:
	var w: WorldItem = null
	var cam := get_viewport().get_camera_3d()
	if cam != null and not InputDevice.pad and not pause_menu.visible and not death.visible and not _mouse_over_gui():
		w = WorldItem.label_at(get_tree(), cam, get_viewport().get_mouse_position())
	if w == hovered_loot:
		return
	if hovered_loot != null and is_instance_valid(hovered_loot):
		hovered_loot.hovered = false
		Tooltips.hide_tip(hovered_loot)
	hovered_loot = w
	if w != null:
		w.hovered = true
		var cmp: ItemInstance = GameState.inventory.compare_target(w.item) if w.item.is_equippable() else null
		var r := w.screen_rect(cam)  # beside the label, so the highlighted name stays readable
		Tooltips.show_text(TooltipText.item(w.item, cmp) + "\n[color=#8a857c]Click to pick up[/color]", r.position,
			r.grow(6.0), w)


func _mouse_over_gui() -> bool:
	var c := get_viewport().gui_get_hovered_control()
	return c != null and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.is_visible_in_tree()


## Picks up the hovered ground item if the player is close enough. Returns true when the click was used.
func click_loot() -> bool:
	if hovered_loot == null or not is_instance_valid(hovered_loot) or hovered_loot.is_queued_for_deletion():
		return false
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.is_dead():
		return false
	if p.global_position.distance_to(hovered_loot.global_position) > WorldItem.PICKUP_REACH:
		hud.show_message("Too far away", UIKit.DIM)
		return true
	Tooltips.hide_tip(hovered_loot)
	hovered_loot.interact(p)
	hovered_loot = null
	return true


## The open button-list panel (dialogue or waypoint travel), or null.
func focus_menu() -> Control:
	if dialogue.visible:
		return dialogue
	if waypoints.visible:
		return waypoints
	return null


## VS-04: on the gamepad a dialogue or waypoint menu works by focus: its buttons become focusable and
## the first one takes focus whenever none has it (a dialogue page rebuilds its buttons). With mouse
## and keyboard nothing changes (in-game buttons stay unfocusable so Space never presses one).
func _update_menu_focus() -> void:
	var fm := focus_menu()
	var on := fm != null and InputDevice.pad and not pause_menu.visible and not death.visible
	GamepadCursor.menu_focus = on
	if not on:
		return
	var owner_focus := get_viewport().gui_get_focus_owner()
	if owner_focus != null and fm.is_ancestor_of(owner_focus) and owner_focus.is_visible_in_tree():
		return
	UIKit.focusable(fm)
	for b in fm.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree() and not (b as Control).is_queued_for_deletion():
			(b as Control).grab_focus()
			return


## Re-places HUD elements and panels for the current visible canvas.
func relayout() -> void:
	UILayout.relayout(self, get_viewport().get_visible_rect().size)


func _input(event: InputEvent) -> void:
	if GamepadCursor.menu_focus and event is InputEventJoypadButton and event.pressed \
			and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		_close_all()  # VS-04: B leaves a dialogue / waypoint menu (it is also "interact")
		Sfx.play("ui", null, -10.0)
		get_viewport().set_input_as_handled()
		return
	if cursor != null and not pause_menu.visible and not death.visible and cursor.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not pause_menu.visible and not death.visible and not _mouse_over_gui() and click_loot():
		get_viewport().set_input_as_handled()  # the click took an item; it must not also swing the weapon


func _unhandled_input(event: InputEvent) -> void:
	if death.visible:
		return
	if event.is_action_pressed("pause"):
		if settings.visible:
			settings.close()
		elif codex.visible:
			codex.close()
		elif _close_all():
			pass
		else:
			_toggle_pause(not pause_menu.visible)
		get_viewport().set_input_as_handled()
		return
	if pause_menu.visible:
		return
	if GamepadCursor.menu_focus and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return  # VS-04: D-pad at the end of a focus menu must not open the character sheet / skills
	if event.is_action_pressed("area_map"):
		area_map.toggle()
		Sfx.play("ui", null, -12.0)
		get_viewport().set_input_as_handled()
		return
	var map := {"inventory": inventory, "character": character, "passives": passives, "skills_menu": skills,
		"quest_log": quests}
	for a in map:
		if event.is_action_pressed(a):
			var c: Control = map[a]
			c.visible = not c.visible
			if a == "passives" and c.visible:
				for o in [inventory, character, skills, quests]:
					o.visible = false
			if a == "quest_log" and c.visible:
				_refresh_quests()
				character.visible = false
			if a == "character" and c.visible:
				quests.visible = false
			# B-04: the skills panel (720 px) is too wide to share the screen with another panel
			if a == "skills_menu" and c.visible:
				for o in [inventory, character, quests]:
					o.visible = false
			if a in ["inventory", "character", "quest_log"] and c.visible:
				skills.visible = false
			Sfx.play("ui", null, -10.0)
			EventBus.ui_panel_toggled.emit(a, c.visible)
			_view = Vector2.ZERO  # re-place on the next frame (panel sizes are known now)
			get_viewport().set_input_as_handled()
			return


## Opens the stash or trader next to the inventory (hub interactables), or the waypoint travel menu.
func open_service(kind: String) -> void:
	for o in [character, skills, quests, passives, dialogue, waypoints]:
		o.visible = false
	if kind == "waypoint":
		service.visible = false
		inventory.visible = false
		waypoints.open()
		Sfx.play("ui", null, -8.0)
		EventBus.ui_panel_toggled.emit(kind, true)
		return
	service.open(kind)
	inventory.service_mode = kind
	inventory.visible = true
	Sfx.play("ui", null, -8.0)
	EventBus.ui_panel_toggled.emit(kind, true)


## VS-01s: the conversation with an NPC.
func open_dialogue(npc_id: String) -> void:
	for o in [character, skills, quests, passives, inventory, service, waypoints]:
		o.visible = false
	inventory.service_mode = ""
	dialogue.open(npc_id)
	Sfx.play("ui", null, -8.0)
	EventBus.ui_panel_toggled.emit("dialogue", true)


func _close_all() -> bool:
	var any := false
	if service.visible:
		service.visible = false
		inventory.service_mode = ""
		any = true
	for c in [inventory, character, passives, skills, quests, waypoints, dialogue]:
		if c.visible:
			c.visible = false
			any = true
	return any


func _toggle_pause(on: bool) -> void:
	pause_menu.visible = on
	get_tree().paused = on
	settings.visible = false
	codex.visible = false
	pause_box.visible = true
	if quit_confirm != null:
		quit_confirm.visible = false
	Tooltips.hide_tip()
	if on:
		_focus_first(pause_box)


## Gives keyboard/gamepad focus to the first button under `root` (menus are focus-navigated).
static func _focus_first(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree():
			(b as Control).grab_focus.call_deferred()
			return


func open_codex() -> void:
	pause_box.visible = false
	codex.visible = true


func open_settings() -> void:
	pause_box.visible = false
	settings.visible = true


func _build_pause() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	var p := UIKit.panel("Paused", Vector2(320, 0))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.position = Vector2(-160, -170)
	dim.add_child(p)
	pause_box = p
	settings = SettingsPanel.new()
	settings.visible = false
	settings.set_anchors_preset(Control.PRESET_CENTER)
	settings.position = Vector2(-260, -220)
	dim.add_child(settings)
	settings.closed.connect(func():
		pause_box.visible = true
		_focus_first(pause_box))
	codex = CodexPanel.new()
	codex.visible = false
	codex.set_anchors_preset(Control.PRESET_CENTER)
	codex.position = Vector2(-370, -285)
	dim.add_child(codex)
	codex.closed.connect(func():
		pause_box.visible = true
		_focus_first(pause_box))
	var b := UIKit.body(p)
	b.add_theme_constant_override("separation", 8)
	b.add_child(UIKit.button("Resume", func(): _toggle_pause(false)))
	b.add_child(UIKit.button("Settings", open_settings))
	b.add_child(UIKit.button("Help", open_codex))
	b.add_child(UIKit.button("Save game", func():
		if not SaveManager.save_game():
			hud.show_message("Saving failed: " + SaveManager.last_error, Color(1, 0.4, 0.3))))
	b.add_child(UIKit.button("Save & quit to menu", func(): save_then(_quit_to_menu)))
	b.add_child(UIKit.button("Save & exit game", func(): save_then(func(): get_tree().quit())))
	_build_quit_confirm(dim)
	return dim


func _quit_to_menu() -> void:
	_toggle_pause(false)
	SceneRouter.go_to(SceneRouter.MAIN_MENU)


## Saves, then runs `action` (leave to the menu, exit the game). If the save fails the player stays and
## is asked: the progress since the last save would be lost (B-05: it used to leave anyway).
func save_then(action: Callable) -> bool:
	if SaveManager.save_game():
		action.call()
		return true
	_quit_action = action
	quit_error.text = "Saving failed: %s\nProgress since the last save will be lost if you leave now." % SaveManager.last_error
	pause_box.visible = false
	quit_confirm.visible = true
	_focus_first(quit_confirm)
	return false


func _build_quit_confirm(dim: Control) -> void:
	var p := UIKit.panel("Could not save", Vector2(440, 0))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.position = Vector2(-220, -110)
	p.visible = false
	dim.add_child(p)
	quit_confirm = p
	var b := UIKit.body(p)
	b.add_theme_constant_override("separation", 8)
	quit_error = UIKit.label("", 16, Color(1, 0.55, 0.45))
	quit_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quit_error.custom_minimum_size = Vector2(400, 0)
	b.add_child(quit_error)
	b.add_child(UIKit.button("Stay and try again later", func():
		quit_confirm.visible = false
		pause_box.visible = true
		_focus_first(pause_box)))
	b.add_child(UIKit.button("Leave without saving", func():
		quit_confirm.visible = false
		_quit_action.call()))


func _build_death() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-200, -80)
	v.custom_minimum_size = Vector2(400, 0)
	dim.add_child(v)
	var t := UIKit.label("You have fallen", 48, Color(0.85, 0.2, 0.15))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UIKit.label("Your experience this level is diminished.", 16, UIKit.DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	# QA-05: rise again where this area was entered (or at its waypoint) – or go back to the camp
	death_checkpoint = UIKit.button("Resurrect at checkpoint", _respawn_checkpoint, 20)
	v.add_child(death_checkpoint)
	death_camp = UIKit.button("Return to Ashfall Camp", _respawn, 20)
	v.add_child(death_camp)
	return dim


func show_death() -> void:
	_close_all()
	area_map.visible = false
	var area_id := GameState.current_area
	death_camp.text = "Return to " + SceneRouter.area_name(SceneRouter.hub_of(area_id))
	death_checkpoint.visible = not SceneRouter.is_hub(area_id)
	death.visible = true
	_focus_first(death)
	GameState.xp = max(0.0, GameState.xp - GameState.xp_needed() * 0.05)


func _respawn_checkpoint() -> void:
	death.visible = false
	var area := get_tree().current_scene
	if area.has_method("respawn_at_checkpoint"):
		area.respawn_at_checkpoint()
	elif area.has_method("respawn_player"):
		area.respawn_player()


func _respawn() -> void:
	death.visible = false
	var area := get_tree().current_scene
	if area.has_method("respawn_player"):
		area.respawn_player()


func _build_quests() -> PanelContainer:
	var p := UIKit.panel("Quest Log", Vector2(380, 400))
	# VS-03: the log scrolls (a full region's chain no longer fits one screen)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(370, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	UIKit.body(p).add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return p


## The quest log's scrolling list (VS-03).
func quest_list() -> VBoxContainer:
	return UIKit.body(quests).get_node("Scroll/List") as VBoxContainer


func _refresh_quests() -> void:
	var b := quest_list()
	for c in b.get_children():
		b.remove_child(c)
		c.queue_free()
	# VS-03: the running main story first, then side quests, offers, and a compact list of finished ones
	var groups := {"main": [], "side": [], "offered": [], "done": []}
	for qid in DB.quests:
		var q: QuestDefinition = DB.quests[qid]
		match QuestManager.status(qid):
			"active", "ready":
				groups["main" if q.kind == "main" else "side"].append(qid)
			"available":
				groups["offered"].append(qid)
			"done":
				groups["done"].append(qid)
	for g in [["main", "Main story"], ["side", "Side quests"]]:
		if groups[g[0]].is_empty():
			continue
		b.add_child(UIKit.label(g[1], 15, UIKit.DIM))
		for qid in groups[g[0]]:
			var q: QuestDefinition = DB.quests[qid]
			b.add_child(UIKit.label(q.display_name, 18, UIKit.GOLD))
			var d := UIKit.label(q.description, 14, UIKit.TEXT)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(340, 0)
			b.add_child(d)
			for line in QuestManager.objective_text(qid):
				b.add_child(UIKit.label("  " + str(line), 14, UIKit.DIM))
			var rewards := QuestManager.reward_lines(qid)  # FP-09h
			if not rewards.is_empty():
				var rl := UIKit.label("  Reward: " + ", ".join(PackedStringArray(rewards)), 13, UIKit.GOLD)
				rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rl.custom_minimum_size = Vector2(340, 0)
				b.add_child(rl)
	if not groups["offered"].is_empty():
		b.add_child(UIKit.label("Offered", 15, UIKit.DIM))
		for qid in groups["offered"]:
			var q: QuestDefinition = DB.quests[qid]
			var giver := DB.npc(q.giver)
			b.add_child(UIKit.label("%s  (speak to %s)" % [q.display_name, giver.display_name if giver != null else q.giver],
				15, UIKit.TEXT))
	if not groups["done"].is_empty():
		b.add_child(UIKit.label("Completed", 15, UIKit.DIM))
		for qid in groups["done"]:
			var q: QuestDefinition = DB.quests[qid]
			var line := "  " + q.display_name
			var choice := QuestManager.choice_made(qid)
			for c in q.choices:
				if str(c.get("id", "")) == choice:
					line += "  – " + str(c.get("text", ""))
			var l := UIKit.label(line, 14, UIKit.DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(340, 0)
			b.add_child(l)
	# VS-01s: the quest bag
	var bag: Array = GameState.world.get("quest_items", [])
	if not bag.is_empty():
		b.add_child(UIKit.label("Quest items", 18, UIKit.GOLD))
		for id in bag:
			var qi := DB.quest_item(str(id))
			if qi == null:
				continue
			b.add_child(UIKit.label("  " + qi.display_name, 15, qi.color))
			var qd := UIKit.label("    " + qi.description, 13, UIKit.DIM)
			qd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			qd.custom_minimum_size = Vector2(340, 0)
			b.add_child(qd)
