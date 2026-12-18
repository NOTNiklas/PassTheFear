class_name CharacterPanel
extends PanelContainer
## Character sheet: attribute overview (value + what it grants now), resources, defence,
## resistances, offence. Every row has a tooltip with its sources (TooltipText).

var box: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(400, 560)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	EventBus.player_stats_changed.connect(refresh)
	visibility_changed.connect(refresh)
	refresh()


func _row(k: String, v: String, col: Color = UIKit.TEXT, tip: Variant = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var a := UIKit.label(k, 15, UIKit.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(UIKit.label(v, 15, col))
	if tip != null:
		UIKit.tip(h, tip)
	box.add_child(h)
	return h


func _stat_row(k: String, key: String, v: String, col: Color = UIKit.TEXT) -> HBoxContainer:
	return _row(k, v, col, func(): return TooltipText.stat(key))


func _head(t: String) -> void:
	var l := UIKit.label(t, 18, UIKit.GOLD)
	box.add_child(l)


func refresh() -> void:
	if box == null or not is_visible_in_tree():
		return
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var s := GameState.stats
	var cdef := GameState.class_def()
	var title := UIKit.label("%s — Level %d %s" % [GameState.char_name, GameState.level,
		cdef.display_name if cdef != null else ""], 20, UIKit.GOLD)
	box.add_child(title)
	_row("Experience", "%d / %d" % [int(GameState.xp), int(GameState.xp_needed())])
	var pts := GameState.passive_points
	_row("Unspent passive points", str(pts), UIKit.GOLD if pts > 0 else UIKit.TEXT,
		"Passive points come from levelling up. Spend them in the passive tree (P / LB).")
	# attribute overview: value + what it gives right now (AttributeRules is the formula)
	_head("Attributes")
	for a in AttributeRules.ATTRIBUTES:
		var v := s.get_stat(a)
		var line := AttributeRules.describe(a, v)
		var r := _row(AttributeRules.NAMES[a], str(int(v)), UIKit.TEXT, func(): return TooltipText.attribute(a))
		r.name = "attr_" + a
		var d := UIKit.label(line.substr(line.find(":") + 2), 12, Color(0.55, 0.65, 0.85))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(340, 0)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 14)
		m.add_child(d)
		box.add_child(m)
	_head("Resources")
	_stat_row("Life", "life", str(int(s.get_stat("life"))), Color(1, 0.5, 0.45))
	_stat_row("Mana", "mana", str(int(s.get_stat("mana"))), Color(0.5, 0.65, 1))
	var lr := s.get_stat("life_regen") + s.get_stat("life") * s.get_stat("life_regen_pct") / 100.0
	_stat_row("Life Regen / s", "life_regen", "%.1f" % lr)
	if absf(s.raw("healing_received")) > 0.0 or s.more("healing_received") != 1.0:
		var hm := (1.0 + s.raw("healing_received") / 100.0) * s.more("healing_received")
		_stat_row("Healing received", "healing_received", "%d%%" % int(round(hm * 100.0)),
			Color(1, 0.5, 0.5) if hm < 1.0 else UIKit.TEXT)
	_stat_row("Mana Regen / s", "mana_regen", "%.1f" % s.get_stat("mana_regen"))
	_head("Defence")
	_stat_row("Armour", "armor", str(int(s.get_stat("armor"))))
	_stat_row("Evasion", "evasion", str(int(s.get_stat("evasion"))))
	_stat_row("Block chance", "block", "%d%%" % int(s.get_stat("block")))
	_stat_row("Shorter statuses on you", "status_duration_reduction", "%d%%" % int(s.get_stat("status_duration_reduction")))
	_head("Resistances")
	for r2 in ["fire", "cold", "lightning", "chaos"]:
		var v := s.get_stat("res_" + r2)
		_stat_row(r2.capitalize(), "res_" + r2, "%d%%%s" % [int(min(v, 75.0)), " (capped)" if v >= 75.0 else ""],
			Color(1, 0.5, 0.5) if v < 0 else UIKit.TEXT)
	var pv := s.get_stat("res_poison")  # FP-09h: shown only when gear grants it
	if pv != 0.0:
		_stat_row("Poison", "res_poison", "%d%%%s" % [int(min(pv, 75.0)), " (capped)" if pv >= 75.0 else ""],
			Color(1, 0.5, 0.5) if pv < 0 else UIKit.TEXT)
	_head("Offence")
	var w := GameState.weapon_profile()
	_row("Weapon damage", "%d - %d" % [int(w["phys_min"]), int(w["phys_max"])], UIKit.TEXT,
		"Physical damage of the equipped weapon (with its local % physical damage).")
	_stat_row("Attacks per second", "attack_speed", "%.2f" % float(w["attack_speed"]))
	_stat_row("Critical chance (weapon)", "crit_chance", "%.1f%% (+%d%% inc)" % [float(w["crit"]), int(s.get_stat("crit_chance"))])
	_stat_row("Critical multiplier", "crit_multi", "%d%%" % int(150 + s.get_stat("crit_multi")))
	_stat_row("Cast speed", "cast_speed", "+%d%%" % int(s.get_stat("cast_speed")))
	_stat_row("Movement speed", "move_speed", "+%d%%" % int(s.get_stat("move_speed")))
	for k in ["damage", "damage_physical", "damage_fire", "damage_cold", "damage_lightning", "damage_chaos",
			"damage_melee", "damage_projectile", "damage_spell", "damage_minion"]:
		var v2 := s.get_stat(k)
		if v2 != 0.0:
			_stat_row(UIKit.stat_name(k).replace("Damage ", "").trim_prefix("% increased ") + " (increased)", k, "%d%%" % int(v2))
