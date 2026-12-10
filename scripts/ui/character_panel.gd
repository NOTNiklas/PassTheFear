class_name CharacterPanel
extends PanelContainer
## Character sheet: attributes, offence, defence.

var box: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(380, 560)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 540)
	add_child(scroll)
	box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	EventBus.player_stats_changed.connect(refresh)
	visibility_changed.connect(refresh)
	refresh()


func _row(k: String, v: String, col: Color = UIKit.TEXT) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var a := UIKit.label(k, 15, UIKit.DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(UIKit.label(v, 15, col))
	box.add_child(h)
	return h


func _head(t: String) -> void:
	box.add_child(UIKit.label(t, 18, UIKit.GOLD))


func refresh() -> void:
	if box == null or not is_visible_in_tree():
		return
	for c in box.get_children():
		c.queue_free()
	var s := GameState.stats
	var cdef := GameState.class_def()
	var title := UIKit.label("%s — Level %d %s" % [GameState.char_name, GameState.level,
		cdef.display_name if cdef != null else ""], 20, UIKit.GOLD)
	box.add_child(title)
	_row("Experience", "%d / %d" % [int(GameState.xp), int(GameState.xp_needed())])
	_head("Attributes")
	for a in AttributeRules.ATTRIBUTES:
		var v := s.get_stat(a)
		var r := _row(AttributeRules.NAMES[a], str(int(v)))
		if r != null:
			r.tooltip_text = AttributeRules.describe(a, v)
	_row("Shorter statuses on you", "%d%%" % int(s.get_stat("status_duration_reduction")))
	_head("Defence")
	_row("Life", str(int(s.get_stat("life"))), Color(1, 0.5, 0.45))
	_row("Mana", str(int(s.get_stat("mana"))), Color(0.5, 0.65, 1))
	_row("Life Regen / s", "%.1f" % s.get_stat("life_regen"))
	_row("Mana Regen / s", "%.1f" % s.get_stat("mana_regen"))
	_row("Armour", str(int(s.get_stat("armor"))))
	_row("Evasion", str(int(s.get_stat("evasion"))))
	_row("Block chance", "%d%%" % int(s.get_stat("block")))
	for r in ["fire", "cold", "lightning", "chaos"]:
		var v := s.get_stat("res_" + r)
		_row(r.capitalize() + " Resistance", "%d%%%s" % [int(min(v, 75.0)), " (capped)" if v >= 75.0 else ""],
			Color(1, 0.5, 0.5) if v < 0 else UIKit.TEXT)
	_head("Offence")
	var w := GameState.weapon_profile()
	_row("Weapon damage", "%d - %d" % [int(w["phys_min"]), int(w["phys_max"])])
	_row("Attacks per second", "%.2f" % float(w["attack_speed"]))
	_row("Critical chance (weapon)", "%.1f%% (+%d%% inc)" % [float(w["crit"]), int(s.get_stat("crit_chance"))])
	_row("Critical multiplier", "%d%%" % int(150 + s.get_stat("crit_multi")))
	_row("Cast speed", "+%d%%" % int(s.get_stat("cast_speed")))
	_row("Movement speed", "+%d%%" % int(s.get_stat("move_speed")))
	for k in ["damage", "damage_physical", "damage_fire", "damage_cold", "damage_lightning", "damage_chaos",
			"damage_melee", "damage_projectile", "damage_spell", "damage_minion"]:
		var v2 := s.get_stat(k)
		if v2 != 0.0:
			_row(UIKit.stat_name(k).replace("Damage ", "") + " (increased)", "%d%%" % int(v2))
