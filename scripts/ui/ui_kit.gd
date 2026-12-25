class_name UIKit
extends RefCounted
## Shared look for all code-built UI: soot panels in cast-bronze frames, warm gold accents.
## Colours come from UIPalette, chrome and fonts from UITheme (documentation/art/STYLE_GUIDE.md).

const GOLD := UIPalette.GOLD_200
const TEXT := UIPalette.BONE_200
const DIM := UIPalette.ASH_300
const BG := Color(0.0784, 0.0667, 0.0549, 0.94)  # soot_800
const EDGE := UIPalette.BRONZE_500

const STAT_NAMES := {
	"life": "Maximum Life", "mana": "Maximum Mana", "armor": "Armour", "evasion": "Evasion",
	"life_regen": "Life Regeneration per second", "mana_regen": "Mana Regeneration per second",
	"life_regen_pct": "% of maximum Life Regenerated per second", "healing_received": "% increased Healing received",
	"area": "% increased Area of Effect", "stun_chance": "% Chance to Stun",
	"str": "Strength", "dex": "Dexterity", "int": "Intelligence", "vit": "Vitality", "will": "Willpower",
	"status_duration_reduction": "% shorter Statuses on you", "damage_melee": "% increased Melee Damage",
	"damage_projectile": "% increased Projectile Damage", "damage_spell": "% increased Spell Damage",
	"evasion_inc": "% increased Evasion", "heal": "Recovers % of Life",
	"mana_restore": "Recovers % of Mana", "block": "% Chance to Block", "res_fire": "% Fire Resistance",
	"res_cold": "% Cold Resistance", "res_lightning": "% Lightning Resistance", "res_chaos": "% Chaos Resistance",
	"res_poison": "% Poison Resistance",
	"move_speed": "% increased Movement Speed", "crit_chance": "% increased Critical Strike Chance",
	"crit_multi": "% Critical Strike Multiplier", "attack_speed": "% increased Attack Speed",
	"cast_speed": "% increased Cast Speed", "damage": "% increased Damage",
	"res_all": "% to all Elemental Resistances", "minion_life": "% increased Minion Life",
	"status_duration": "% increased Duration of inflicted Statuses", "cooldown_recovery": "% increased Cooldown Recovery",
	"damage_minion": "% increased Minion Damage", "damage_elemental": "% increased Elemental Damage",
	"armor_inc": "% increased Armour", "life_leech": "% of Damage Leeched as Life",
	# VS-02 class mechanic stats (passive class areas and masteries)
	"focus_gain_inc": "% increased Combat Focus gained", "focus_on_block": "Combat Focus gained on Block",
	"resonance_more": "% more Spell Damage per Resonance", "resonance_fire_energy": "Arcane Energy per resonant Fire spell",
	"shadow_copy_damage": "% increased Shadow Copy Damage", "shadow_copy_add": "Shadow Copy on a full Blood Blade spend",
	"added_fire_min": "Adds minimum Fire Damage to Attacks", "added_fire_max": "Adds maximum Fire Damage to Attacks",
	"damage_fire": "% increased Fire Damage", "damage_chaos": "% increased Chaos Damage",
	"burn_chance": "% Chance to Burn", "poison_chance": "% Chance to Poison",
	# FP-01/FP-02 mastery stats
	"damage_cold": "% increased Cold Damage", "damage_lightning": "% increased Lightning Damage",
	"dot_damage": "% increased Damage over Time", "chill_chance": "% Chance to Chill",
	"freeze_chance": "% Chance to Freeze", "shock_chance": "% Chance to Shock",
	"resonance_cold_energy": "Arcane Energy per resonant Cold spell",
	"resonance_lightning_energy": "Arcane Energy per resonant Lightning spell",
	"soul_gain": "% increased Soul Energy gained", "minion_add": "to maximum Skeleton Wardens",
	"army_duration": "% increased Army of the Dead duration", "bleed_chance": "% Chance to Bleed",
	"instinct_gain": "% increased Hunter's Instinct gained", "trap_add": "to maximum Traps",
	"projectile_speed": "% increased Projectile Speed",
	"resonance_gain": "% increased Rune Resonance gained", "rune_add": "to maximum Runes",
	"barrier_inc": "% increased Barrier strength",
	"vitae_gain": "% increased Vitae gained", "curse_effect": "% increased Curse effect",
}

## Mechanic switches of mastery notables (value 1 = on). The node's description explains them, so stat lists
## leave them out instead of printing "+1 Venom Burst".
const FLAG_STATS := ["step_marks", "marked_kill_resets_step", "venom_burst", "shatter", "storm_bolt",
	"soul_siphon", "soul_ward", "bone_chain", "deadeye", "trap_snare", "elemental_arrows",
	"rune_break", "aegis", "stormblade", "blood_mage", "contagion", "pact_burst", "warmaster", "earthbreaker"]


## Default arguments give the framed panel chrome; explicit colours give a flat box (legacy callers).
static func panel_style(bg: Color = BG, edge: Color = EDGE, radius: int = 4, border: int = 2) -> StyleBox:
	if bg == BG and edge == EDGE:
		return UITheme.box("panel")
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


## Display face (Grenze 650) for window and section titles drawn with draw_string.
static func display_font() -> Font:
	return UITheme.font("display")


## Panel title drawn in a custom _draw(): crimson header plate on the top frame plus the display face.
static func draw_title(ci: CanvasItem, text: String, at: Vector2, size: int = 22) -> void:
	var f := display_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_style_box(UITheme.box("header", "header"), Rect2(at + Vector2(-18, -size - 5), Vector2(w + 36, size + 14)))
	ci.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(UIPalette.SOOT_900, 0.8))
	ci.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, UIPalette.GOLD_200)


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
	if size >= 20:
		l.add_theme_font_override("font", display_font())
	return l


static func button(text: String, cb: Callable, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_stylebox_override("normal", UITheme.box("button_normal", "button"))
	b.add_theme_stylebox_override("hover", UITheme.box("button_hover", "button"))
	b.add_theme_stylebox_override("pressed", UITheme.box("button_pressed", "button"))
	b.add_theme_stylebox_override("disabled", UITheme.box("button_disabled", "button"))
	b.add_theme_stylebox_override("focus", UITheme.box("focus"))
	b.focus_mode = Control.FOCUS_NONE  # in-game panels: no focus, so Space (dodge) never presses a button
	b.pressed.connect(cb)
	return b


## Menus navigated by keyboard/gamepad focus (title, pause, settings, death): makes every button
## under `root` focusable. Call after the menu is built.
static func focusable(root: Node) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		(b as Control).focus_mode = Control.FOCUS_ALL


## Hover + focus tooltip through the shared `Tooltips` layer. `content` is BBCode or a Callable
## returning BBCode (evaluated when the tooltip opens).
static func tip(c: Control, content: Variant) -> void:
	var provider: Callable = content if content is Callable else func(): return str(content)
	Tooltips.attach(c, provider)


static func stat_name(key: String) -> String:
	if STAT_NAMES.has(key):
		return STAT_NAMES[key]
	return key.replace("_", " ").capitalize()


static func item_bbcode(it: ItemInstance, compare: ItemInstance = null) -> String:
	var b := it.base()
	if b == null:
		return "Unknown"
	var col := it.color().to_html(false)
	var s := "[center]"
	var img := IconLibrary.bbcode(IconLibrary.item(b), 56 if b.footprint.y <= 1 else 72)
	if img != "":
		s += img + "\n"
	s += "[color=#%s][font_size=22][b]%s[/b][/font_size][/color]" % [col, it.display_name()]
	if it.rarity in [ItemInstance.Rarity.RARE, ItemInstance.Rarity.EPIC]:
		s += "\n[color=#%s]%s[/color]" % [col, b.display_name]
	var rn := (it.rarity_name() + " ") if it.is_equippable() else ""
	s += "[/center]\n[color=#8a857c]%s%s%s[/color]" % [rn, b.item_class.replace("_", " ").capitalize(),
		("   ilvl %d" % it.item_level) if it.is_equippable() else ""]
	if b.phys_max > 0.0:
		var phys_inc := 0.0
		for a in it.affixes:
			if a["stat"] == "damage_physical":
				phys_inc += float(a["v"])
		s += "\nPhysical Damage: [color=#ffffff]%d-%d[/color]" % [int(b.phys_min * (1 + phys_inc / 200.0)),
			int(b.phys_max * (1 + phys_inc / 200.0))]
		s += "\nAttacks per Second: %.2f   Crit: %.1f%%" % [b.attack_speed, b.crit_chance]
	var bm := ItemInstance.MYTHIC_MULT if it.rarity == ItemInstance.Rarity.MYTHIC else 1.0
	for k in b.base_stats:
		var v := float(b.base_stats[k]) * (bm if not k in ["heal", "mana_restore"] else 1.0)
		if k in ["heal", "mana_restore"]:
			s += "\n%s: [color=#ffffff]%d%%[/color]" % [stat_name(k), int(v * 100)]
		else:
			s += "\n%s: [color=#ffffff]%s[/color]" % [stat_name(k), str(int(v)) if v == floor(v) else "%.1f" % v]
	if b.required_level > 1:
		var ok := GameState.level >= b.required_level
		s += "\n[color=#%s]Requires Level %d[/color]" % ["8a857c" if ok else "ff5544", b.required_level]
	var lines := it.affix_lines()
	if not lines.is_empty():
		s += "\n[color=#5a5550]————————[/color]"
		for l in lines:
			s += "\n[color=#8fb0ff]%s[/color]" % l
	for eid in b.legendary_effects:
		s += "\n[color=#%s]%s[/color]" % [ItemInstance.RARITY_COLORS[ItemInstance.Rarity.LEGENDARY].to_html(false),
			LegendaryEffects.describe(eid)]
	if b.flavor != "":
		s += "\n[color=#b08a50][i]%s[/i][/color]" % b.flavor
	if it.quantity > 1:
		s += "\nStack: %d/%d" % [it.quantity, b.stack_size]
	if compare != null and compare != it:
		s += "\n[color=#5a5550]————————[/color]\n[color=#8a857c]Compared to equipped %s:[/color]" % compare.display_name()
		s += compare_bbcode(ItemCompare.delta(it, compare))
	return s


## Green/red stat delta lines for the item tooltip.
static func compare_bbcode(d: Dictionary) -> String:
	var s := ""
	if d.is_empty():
		return "\n[color=#8a857c]No stat difference[/color]"
	var keys: Array = d.keys()
	keys.sort()
	for k in keys:
		var v := float(d[k])
		var name := "Average weapon damage" if k == "weapon_avg" else ("Attacks per second" if k == "weapon_aps" else stat_name(k))
		var num := ("%+.2f" % v) if k == "weapon_aps" else (("%+d" % int(round(v))) if absf(v - roundf(v)) < 0.05 else "%+.1f" % v)
		s += "\n[color=#%s]%s %s[/color]" % ["66dd66" if v > 0.0 else "ff6655", num, name]
	return s
