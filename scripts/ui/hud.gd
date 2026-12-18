class_name HUD
extends Control
## In-game overlay: orbs, skill bar, XP, boss bar, radar, quest tracker, messages, prompts.

const KEYS := ["LMB", "RMB", "Q", "E", "R"]
## VS-04: the input actions behind the bar slots, the flasks and the help line; their labels follow the
## active device (InputDevice).
const SLOT_ACTIONS := ["attack", "skill_1", "skill_2", "skill_3", "skill_4"]
const FLASK_ACTIONS := ["potion_life", "potion_mana"]
const HELP_ACTIONS := [["inventory", "Inventory"], ["character", "Character"], ["passives", "Passives"],
	["skills_menu", "Skills"], ["quest_log", "Quests"], ["area_map", "Map"], ["pause", "Menu"]]

var player: Player
var life_orb: Orb
var mana_orb: Orb
var slots: Array[SkillSlot] = []
var flask_slots: Array[SkillSlot] = []
var xp_bar: ProgressBar
var xp_label: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
## Class resource bar (Combat Focus); hidden for classes without a mechanic.
var resource_bar: ProgressBar
var resource_label: Label
var boss_name: Label
var boss_c: Combatant
var feed: VBoxContainer
var prompt: Label
var help_label: Label
var _prompt_raw := ""
var quest_box: VBoxContainer
const TRACKED := 3  # quests in the HUD tracker
var points_label: Label
var status_label: Label
var status_icons: HBoxContainer
var _status_key := ""
var radar: Radar
## "Saved" indicator (Day 18): shows briefly whenever SaveManager writes the current slot.
var save_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	EventBus.message.connect(show_message)
	EventBus.boss_engaged.connect(_on_boss)
	EventBus.boss_defeated.connect(func(_id): boss_box.visible = false)
	EventBus.interact_prompt.connect(func(t: String):
		_prompt_raw = t
		prompt.text = InputDevice.prompt("interact", t) if t != "" else ""
		prompt.visible = t != "")
	InputDevice.changed.connect(_on_input_device_changed)
	Settings.changed.connect(func(k: String, _v: Variant):
		if k == "keys":
			relabel())  # QA-05: rebound keys relabel the bar, flasks and help line
	EventBus.quest_updated.connect(func(_q): _refresh_quests())
	EventBus.xp_changed.connect(func(_a, _b, _c): _refresh_xp())
	EventBus.level_up.connect(func(lv: int):
		show_message("Level %d reached! (+1 passive point)" % lv, UIKit.GOLD)
		_refresh_xp())
	EventBus.player_stats_changed.connect(_refresh_xp)
	EventBus.game_saved.connect(func(_slot): show_saved())
	_refresh_quests()
	_refresh_xp()


func show_saved() -> void:
	save_label.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(save_label, "modulate:a", 0.0, 0.6)


func bind_player(p: Player) -> void:
	player = p
	radar.player = p
	p.combatant.health_changed.connect(life_orb.set_values)
	p.combatant.mana_changed.connect(mana_orb.set_values)
	life_orb.set_values(p.combatant.life, p.combatant.max_life())
	mana_orb.set_values(p.combatant.mana, p.combatant.max_mana())


func _build() -> void:
	# bottom bar background
	var bar_bg := Panel.new()
	bar_bg.add_theme_stylebox_override("panel", UIKit.panel_style())
	UILayout.pin(bar_bg, Vector2(470, 804), Vector2(0.5, 1))
	bar_bg.size = Vector2(660, 92)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar_bg)
	var row := HBoxContainer.new()
	row.position = Vector2(12, 18)
	row.add_theme_constant_override("separation", 8)
	bar_bg.add_child(row)
	for i in 5:
		var s := SkillSlot.new()
		s.key_text = KEYS[i]
		var idx := i
		UIKit.tip(s, func(): return TooltipText.skill(idx))
		slots.append(s)
		row.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(26, 10)
	row.add_child(gap)
	for i in 2:
		var f := SkillSlot.new()
		f.key_text = str(i + 1)
		f.empty = false
		f.glyph = "L" if i == 0 else "M"  # ASCII: the web build has no system font fallback
		f.color = Color(0.85, 0.15, 0.15) if i == 0 else Color(0.2, 0.35, 0.95)
		f.custom_minimum_size = Vector2(52, 64)
		var fid := "life_flask" if i == 0 else "mana_flask"
		f.icon = IconLibrary.item(DB.item(fid))
		UIKit.tip(f, func():
			var d: ItemBase = DB.item(fid)
			if d == null:
				return fid
			return TooltipText.item(ItemInstance.create(fid, maxi(1, GameState.inventory.count_of(fid)))) \
				+ "\n[color=#8a857c]%d in inventory[/color]" % GameState.inventory.count_of(fid))
		flask_slots.append(f)
		row.add_child(f)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(636, 14)
	xp_bar.position = Vector2(12, 3)
	xp_bar.size = Vector2(636, 14)
	xp_bar.add_theme_stylebox_override("fill", UITheme.box("bar_fill", "", Color("#bf9940")))
	xp_bar.add_theme_stylebox_override("background", UITheme.box("bar_frame"))
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(xp_bar)
	xp_label = UIKit.label("", 13, UIKit.DIM)
	UILayout.pin(xp_label, Vector2(600, 780), Vector2(0.5, 1))
	xp_label.size = Vector2(400, 20)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(xp_label)

	life_orb = Orb.new()
	life_orb.color = Color(0.78, 0.07, 0.07)
	UILayout.pin(life_orb, Vector2(24, 744), Vector2(0, 1))
	life_orb.size = Vector2(140, 140)
	life_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(life_orb)
	mana_orb = Orb.new()
	mana_orb.color = Color(0.12, 0.25, 0.85)
	UILayout.pin(mana_orb, Vector2(1436, 744), Vector2(1, 1))
	mana_orb.size = Vector2(140, 140)
	mana_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mana_orb)
	status_label = UIKit.label("", 14, Color(1, 0.7, 0.5))
	UILayout.pin(status_label, Vector2(180, 860), Vector2(0, 1))
	add_child(status_label)
	status_icons = HBoxContainer.new()
	status_icons.add_theme_constant_override("separation", 4)
	status_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UILayout.pin(status_icons, Vector2(180, 822), Vector2(0, 1))
	add_child(status_icons)

	boss_box = VBoxContainer.new()
	UILayout.pin(boss_box, Vector2(480, 18), Vector2(0.5, 0))
	boss_box.size = Vector2(640, 50)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_name = UIKit.label("", 22, Color(1.0, 0.75, 0.5))
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(640, 18)
	boss_bar.add_theme_stylebox_override("fill", UITheme.box("bar_fill", "", Color("#a8141b")))
	boss_bar.add_theme_stylebox_override("background", UITheme.box("bar_frame"))
	boss_box.add_child(boss_bar)

	feed = VBoxContainer.new()
	UILayout.pin(feed, Vector2(500, 110), Vector2(0.5, 0))
	feed.size = Vector2(600, 200)
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feed)

	prompt = UIKit.label("", 18, UIKit.GOLD)
	UILayout.pin(prompt, Vector2(550, 750), Vector2(0.5, 1))
	prompt.size = Vector2(500, 24)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.visible = false
	add_child(prompt)

	radar = Radar.new()
	UILayout.pin(radar, Vector2(1394, 16), Vector2(1, 0))
	radar.size = Vector2(190, 190)
	add_child(radar)
	save_label = UIKit.label("Game saved", 14, UIKit.GOLD)
	save_label.modulate.a = 0.0
	UILayout.pin(save_label, Vector2(1440, 204), Vector2(1, 0))
	add_child(save_label)
	quest_box = VBoxContainer.new()
	UILayout.pin(quest_box, Vector2(1270, 220), Vector2(1, 0))
	quest_box.size = Vector2(314, 200)
	quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_box)
	points_label = UIKit.label("", 16, UIKit.GOLD)
	UILayout.pin(points_label, Vector2(20, 16), Vector2(0, 0))
	add_child(points_label)
	resource_bar = ProgressBar.new()
	resource_bar.show_percentage = false
	resource_bar.position = Vector2(12, -18)
	resource_bar.size = Vector2(636, 14)
	resource_bar.add_theme_stylebox_override("fill", UITheme.box("bar_fill", "", Color("#f28c26")))
	resource_bar.add_theme_stylebox_override("background", UITheme.box("bar_frame"))
	resource_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_bar.visible = false
	bar_bg.add_child(resource_bar)
	resource_label = UIKit.label("", 12, Color(1, 0.75, 0.45))
	resource_label.position = Vector2(14, -34)
	resource_label.visible = false
	bar_bg.add_child(resource_label)
	help_label = UIKit.label("", 13, UIKit.DIM)
	UILayout.pin(help_label, Vector2(20, 42), Vector2(0, 0))
	add_child(help_label)
	relabel()


func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	for i in slots.size():
		var s := slots[i]
		var sk := GameState.skill_in_slot(i)
		s.empty = sk == null
		if sk != null:
			s.glyph = sk.icon_glyph
			s.icon = IconLibrary.skill(sk)
			s.color = sk.vfx_color
			var cd := player.runner.cooldown_left(sk.skill_id)
			var full := sk.cooldown * float(GameState.support_mods(i).get("cooldown_mult", 1.0))
			s.cd_left = cd
			s.cd_ratio = cd / full if full > 0.0 else 0.0
			s.no_mana = not player.runner.can_afford(sk, GameState.support_mods(i))
		s.queue_redraw()
	flask_slots[0].count = GameState.inventory.count_of("life_flask")
	flask_slots[1].count = GameState.inventory.count_of("mana_flask")
	for f in flask_slots:
		f.queue_redraw()
	if boss_c != null and is_instance_valid(boss_c):
		boss_bar.value = boss_c.life_ratio() * 100.0
	var res := player.class_resource
	resource_bar.visible = res != null
	resource_label.visible = res != null
	if res != null:
		resource_bar.value = res.ratio() * 100.0
		resource_label.text = res.hud_text()
		var fill := resource_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if fill != null and fill.bg_color != res.bar_color():
			fill.bg_color = res.bar_color()
	var st: Array = player.combatant.status_list()
	status_label.text = ", ".join(st.map(_status_text))
	_refresh_status_icons(st)
	points_label.text = ("%d unspent passive point(s) — press %s" % [GameState.passive_points, InputDevice.label("passives")]) \
		if GameState.passive_points > 0 else ""


## VS-04: every key label for the active device – bar slots, flasks, the help line, the open prompt.
func relabel() -> void:
	for i in mini(slots.size(), SLOT_ACTIONS.size()):
		slots[i].key_text = InputDevice.label(SLOT_ACTIONS[i])
		slots[i].queue_redraw()
	for i in mini(flask_slots.size(), FLASK_ACTIONS.size()):
		flask_slots[i].key_text = InputDevice.label(FLASK_ACTIONS[i])
		flask_slots[i].queue_redraw()
	if help_label != null:
		var parts: Array = []
		for h in HELP_ACTIONS:
			parts.append("%s %s" % [InputDevice.label(h[0]), h[1]])
		help_label.text = "  ".join(parts)
	if prompt != null and _prompt_raw != "":
		prompt.text = InputDevice.prompt("interact", _prompt_raw)


## Player statuses as 32 px medallions above the status names (VS-05c); rebuilt only on change.
func _refresh_status_icons(ids: Array) -> void:
	var key := ",".join(ids)
	if key == _status_key:
		return
	_status_key = key
	for c in status_icons.get_children():
		c.queue_free()
	for id in ids:
		var tex := IconLibrary.status(DB.status(id))
		if tex == null:
			continue
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(32, 32)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_icons.add_child(tr)


func _status_text(id: String) -> String:
	var sd := DB.status(id)
	var n := player.combatant.status_stacks(id)
	var name := sd.display_name if sd != null else id.capitalize()
	return "%s x%d" % [name, n] if n > 1 else name


func _refresh_xp() -> void:
	var need := GameState.xp_needed()
	xp_bar.value = GameState.xp / max(need, 1.0) * 100.0
	xp_label.text = "Level %d   %d / %d XP" % [GameState.level, int(GameState.xp), int(need)]


func _refresh_quests() -> void:
	for c in quest_box.get_children():
		quest_box.remove_child(c)  # a queued child would still count in the box height this frame
		c.queue_free()
	# VS-03: main story first, at most TRACKED quests, only the objectives still open
	var ids: Array = QuestManager.tracked_quests().filter(func(id): return DB.quests.has(id))
	ids.sort_custom(func(a, b): return int(DB.quests[a].kind == "main") > int(DB.quests[b].kind == "main"))
	for qid in ids.slice(0, TRACKED):
		var q: QuestDefinition = DB.quests[qid]
		quest_box.add_child(UIKit.label(q.display_name, 17, UIKit.GOLD if q.kind == "main" else UIKit.TEXT))
		for line in QuestManager.objective_text(qid):
			if not str(line).begins_with("[x]"):
				quest_box.add_child(UIKit.label("  " + str(line).trim_prefix("[ ] "), 14, UIKit.TEXT))


func _on_boss(display_name: String, c: Node) -> void:
	boss_c = c as Combatant
	boss_name.text = display_name
	boss_box.visible = true


func show_message(text: String, col: Color = UIKit.TEXT) -> void:
	var l := UIKit.label(text, 20, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feed.add_child(l)
	if feed.get_child_count() > 5:
		feed.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(2.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


## Bound method (not a lambda), so the connection dies with this node.
func _on_input_device_changed(_pad: bool) -> void:
	relabel()
