class_name HUD
extends Control
## In-game overlay: orbs, skill bar, XP, boss bar, radar, quest tracker, messages, prompts.

const KEYS := ["LMB", "RMB", "Q", "E", "R"]

var player: Player
var life_orb: Orb
var mana_orb: Orb
var slots: Array[SkillSlot] = []
var flask_slots: Array[SkillSlot] = []
var xp_bar: ProgressBar
var xp_label: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var boss_name: Label
var boss_c: Combatant
var feed: VBoxContainer
var prompt: Label
var quest_box: VBoxContainer
var points_label: Label
var status_label: Label
var radar: Radar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	EventBus.message.connect(show_message)
	EventBus.boss_engaged.connect(_on_boss)
	EventBus.boss_defeated.connect(func(_id): boss_box.visible = false)
	EventBus.interact_prompt.connect(func(t: String):
		prompt.text = ("[F] " + t) if t != "" else ""
		prompt.visible = t != "")
	EventBus.quest_updated.connect(func(_q): _refresh_quests())
	EventBus.xp_changed.connect(func(_a, _b, _c): _refresh_xp())
	EventBus.level_up.connect(func(lv: int):
		show_message("Level %d reached! (+1 passive point)" % lv, UIKit.GOLD)
		_refresh_xp())
	EventBus.player_stats_changed.connect(_refresh_xp)
	_refresh_quests()
	_refresh_xp()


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
	bar_bg.add_theme_stylebox_override("panel", UIKit.panel_style(Color(0.05, 0.045, 0.045, 0.85)))
	bar_bg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar_bg.position = Vector2(-330, -96)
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
		slots.append(s)
		row.add_child(s)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(26, 10)
	row.add_child(gap)
	for i in 2:
		var f := SkillSlot.new()
		f.key_text = str(i + 1)
		f.empty = false
		f.glyph = "♥" if i == 0 else "♦"
		f.color = Color(0.85, 0.15, 0.15) if i == 0 else Color(0.2, 0.35, 0.95)
		f.custom_minimum_size = Vector2(52, 64)
		flask_slots.append(f)
		row.add_child(f)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size = Vector2(636, 8)
	xp_bar.position = Vector2(12, 4)
	xp_bar.size = Vector2(636, 8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.75, 0.6, 0.25)
	var bgs := StyleBoxFlat.new()
	bgs.bg_color = Color(0.1, 0.09, 0.08)
	xp_bar.add_theme_stylebox_override("fill", fill)
	xp_bar.add_theme_stylebox_override("background", bgs)
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(xp_bar)
	xp_label = UIKit.label("", 13, UIKit.DIM)
	xp_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	xp_label.position = Vector2(-200, -118)
	xp_label.size = Vector2(400, 20)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(xp_label)

	life_orb = Orb.new()
	life_orb.color = Color(0.78, 0.07, 0.07)
	life_orb.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	life_orb.position = Vector2(24, -160)
	life_orb.size = Vector2(140, 140)
	life_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(life_orb)
	mana_orb = Orb.new()
	mana_orb.color = Color(0.12, 0.25, 0.85)
	mana_orb.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mana_orb.position = Vector2(-164, -160)
	mana_orb.size = Vector2(140, 140)
	mana_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mana_orb)
	status_label = UIKit.label("", 14, Color(1, 0.7, 0.5))
	status_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_label.position = Vector2(180, -60)
	add_child(status_label)

	boss_box = VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.position = Vector2(-320, 18)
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
	var bf := StyleBoxFlat.new()
	bf.bg_color = Color(0.65, 0.08, 0.1)
	var bb := UIKit.panel_style(Color(0.08, 0.05, 0.05), UIKit.EDGE, 2, 2)
	bb.content_margin_top = 0
	bb.content_margin_bottom = 0
	boss_bar.add_theme_stylebox_override("fill", bf)
	boss_bar.add_theme_stylebox_override("background", bb)
	boss_box.add_child(boss_bar)

	feed = VBoxContainer.new()
	feed.set_anchors_preset(Control.PRESET_CENTER_TOP)
	feed.position = Vector2(-300, 110)
	feed.size = Vector2(600, 200)
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feed)

	prompt = UIKit.label("", 18, UIKit.GOLD)
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.position = Vector2(-250, -140)
	prompt.size = Vector2(500, 24)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.visible = false
	add_child(prompt)

	radar = Radar.new()
	radar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	radar.position = Vector2(-206, 16)
	radar.size = Vector2(190, 190)
	add_child(radar)
	quest_box = VBoxContainer.new()
	quest_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_box.position = Vector2(-330, 220)
	quest_box.size = Vector2(314, 200)
	quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_box)
	points_label = UIKit.label("", 16, UIKit.GOLD)
	points_label.position = Vector2(20, 16)
	add_child(points_label)
	var help := UIKit.label("I Inventory  C Character  P Passives  K Skills  J Quests  Esc Menu", 13, UIKit.DIM)
	help.set_anchors_preset(Control.PRESET_TOP_LEFT)
	help.position = Vector2(20, 42)
	add_child(help)


func _process(_d: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	for i in slots.size():
		var s := slots[i]
		var sk := GameState.skill_in_slot(i)
		s.empty = sk == null
		if sk != null:
			s.glyph = sk.icon_glyph
			s.color = sk.vfx_color
			var cd := player.runner.cooldown_left(sk.skill_id)
			var full := sk.cooldown * float(GameState.support_mods(i).get("cooldown_mult", 1.0))
			s.cd_left = cd
			s.cd_ratio = cd / full if full > 0.0 else 0.0
			s.no_mana = not player.combatant.can_pay(player.runner.cost_of(sk, GameState.support_mods(i)))
		s.queue_redraw()
	flask_slots[0].count = GameState.inventory.count_of("life_flask")
	flask_slots[1].count = GameState.inventory.count_of("mana_flask")
	for f in flask_slots:
		f.queue_redraw()
	if boss_c != null and is_instance_valid(boss_c):
		boss_bar.value = boss_c.life_ratio() * 100.0
	var st: Array = player.combatant.status_list()
	status_label.text = ", ".join(st.map(func(x): return str(x).capitalize()))
	points_label.text = ("%d unspent passive point(s) — press P" % GameState.passive_points) \
		if GameState.passive_points > 0 else ""


func _refresh_xp() -> void:
	var need := GameState.xp_needed()
	xp_bar.value = GameState.xp / max(need, 1.0) * 100.0
	xp_label.text = "Level %d   %d / %d XP" % [GameState.level, int(GameState.xp), int(need)]


func _refresh_quests() -> void:
	for c in quest_box.get_children():
		c.queue_free()
	for qid in QuestManager.active_quests():
		var q: QuestDefinition = DB.quests.get(qid)
		if q == null:
			continue
		quest_box.add_child(UIKit.label(q.display_name, 17, UIKit.GOLD))
		for line in QuestManager.objective_text(qid):
			quest_box.add_child(UIKit.label("  " + str(line), 14, UIKit.TEXT))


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
