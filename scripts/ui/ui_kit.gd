class_name UIKit
extends RefCounted
## Shared look for all code-built UI: dark iron panels, warm gold accents.

const GOLD := Color(0.86, 0.7, 0.42)
const TEXT := Color(0.88, 0.85, 0.78)
const DIM := Color(0.6, 0.58, 0.54)
const BG := Color(0.06, 0.055, 0.06, 0.94)
const EDGE := Color(0.42, 0.33, 0.22)

const STAT_NAMES := {
	"life": "Maximum Life", "mana": "Maximum Mana", "armor": "Armour", "evasion": "Evasion",
	"life_regen": "Life Regeneration per second", "mana_regen": "Mana Regeneration per second",
	"str": "Strength", "dex": "Dexterity", "int": "Intelligence", "vit": "Vitality", "will": "Willpower",
	"status_duration_reduction": "% shorter Statuses on you", "damage_melee": "% increased Melee Damage",
	"damage_projectile": "% increased Projectile Damage", "damage_spell": "% increased Spell Damage",
	"evasion_inc": "% increased Evasion", "heal": "Recovers % of Life",
	"mana_restore": "Recovers % of Mana", "block": "% Chance to Block", "res_fire": "% Fire Resistance",
	"res_cold": "% Cold Resistance", "res_lightning": "% Lightning Resistance", "res_chaos": "% Chaos Resistance",
	"move_speed": "% increased Movement Speed", "crit_chance": "% increased Critical Strike Chance",
	"crit_multi": "% Critical Strike Multiplier", "attack_speed": "% increased Attack Speed",
	"cast_speed": "% increased Cast Speed", "damage": "% increased Damage",
}


static func panel_style(bg: Color = BG, edge: Color = EDGE, radius: int = 4, border: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 6
	return s


static func panel(title: String = "", size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style())
	if size != Vector2.ZERO:
		p.custom_minimum_size = size
	if title != "":
		var v := VBoxContainer.new()
		v.name = "Body"
		p.add_child(v)
		var t := label(title, 22, GOLD)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		v.add_child(HSeparator.new())
	return p


static func body(p: PanelContainer) -> VBoxContainer:
	return p.get_node("Body") as VBoxContainer


static func label(text: String, size: int = 16, col: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l


static func button(text: String, cb: Callable, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_stylebox_override("normal", panel_style(Color(0.1, 0.09, 0.09), EDGE, 3, 1))
	b.add_theme_stylebox_override("hover", panel_style(Color(0.16, 0.13, 0.11), GOLD, 3, 1))
	b.add_theme_stylebox_override("pressed", panel_style(Color(0.2, 0.15, 0.1), GOLD, 3, 2))
	b.add_theme_stylebox_override("disabled", panel_style(Color(0.07, 0.07, 0.07), Color(0.2, 0.2, 0.2), 3, 1))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


static func stat_name(key: String) -> String:
	if STAT_NAMES.has(key):
		return STAT_NAMES[key]
	return key.replace("_", " ").capitalize()


static func item_bbcode(it: ItemInstance, compare: ItemInstance = null) -> String:
	var b := it.base()
	if b == null:
		return "Unknown"
	var col := it.color().to_html(false)
	var s := "[center][color=#%s][font_size=20]%s[/font_size][/color]" % [col, it.display_name()]
	if it.rarity == ItemInstance.Rarity.RARE:
		s += "\n[color=#%s]%s[/color]" % [col, b.display_name]
	s += "[/center]\n[color=#8a857c]%s%s[/color]" % [b.item_class.replace("_", " ").capitalize(),
		("   ilvl %d" % it.item_level) if it.is_equippable() else ""]
	if b.phys_max > 0.0:
		var phys_inc := 0.0
		for a in it.affixes:
			if a["stat"] == "damage_physical":
				phys_inc += float(a["v"])
		s += "\nPhysical Damage: [color=#ffffff]%d-%d[/color]" % [int(b.phys_min * (1 + phys_inc / 200.0)),
			int(b.phys_max * (1 + phys_inc / 200.0))]
		s += "\nAttacks per Second: %.2f   Crit: %.1f%%" % [b.attack_speed, b.crit_chance]
	for k in b.base_stats:
		var v := float(b.base_stats[k])
		if k in ["heal", "mana_restore"]:
			s += "\n%s: [color=#ffffff]%d%%[/color]" % [stat_name(k), int(v * 100)]
		else:
			s += "\n%s: [color=#ffffff]%s[/color]" % [stat_name(k), str(int(v)) if v == floor(v) else "%.1f" % v]
	if b.required_level > 1:
		var ok := GameState.level >= b.required_level
		s += "\n[color=#%s]Requires Level %d[/color]" % ["8a857c" if ok else "ff5544", b.required_level]
	var lines := it.affix_lines()
	if not lines.is_empty():
		s += "\n[color=#5a5550]────────────[/color]"
		for l in lines:
			s += "\n[color=#8fb0ff]%s[/color]" % l
	if b.flavor != "":
		s += "\n[color=#b08a50][i]%s[/i][/color]" % b.flavor
	if it.quantity > 1:
		s += "\nStack: %d/%d" % [it.quantity, b.stack_size]
	if compare != null and compare != it:
		s += "\n[color=#5a5550]────────────[/color]\n[color=#8a857c]Equipped: %s[/color]" % compare.display_name()
	return s
