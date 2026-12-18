class_name TooltipText
extends RefCounted
## BBCode for every tooltip in the game (items, skills, supports, passives, attributes, stats).
## Panels never format tooltip text themselves; they ask here and show it through `Tooltips`.
## Numbers come from the systems that use them (DamageService, AttributeRules, Stats), so a
## tooltip can never disagree with combat.

const SEP := "\n[color=#5a5550]————————[/color]"
const TYPE_COLORS := {"physical": "d8cfc0", "fire": "ff8a4a", "cold": "7fc8ff", "lightning": "ffe066",
	"chaos": "c07aff"}
const SOURCE_NAMES := {"class": "Class base", "passives": "Passive tree", "attributes": "Attributes",
	"keystone_more": "Keystones"}

## Short explanations for the character sheet's stat rows (what the number does).
const STAT_HELP := {
	"life": "You die when Life reaches 0.",
	"mana": "Spent to use skills.",
	"life_regen": "Life recovered every second.",
	"mana_regen": "Mana recovered every second.",
	"armor": "Reduces physical hit damage. Works better against many small hits than against one big hit.",
	"evasion": "Chance to avoid attack hits entirely. Spells cannot be evaded.",
	"block": "Chance to block a hit completely (needs a shield or a block source).",
	"res_fire": "Reduces fire damage taken. Capped at 75 %.",
	"res_cold": "Reduces cold damage taken. Capped at 75 %.",
	"res_lightning": "Reduces lightning damage taken. Capped at 75 %.",
	"res_chaos": "Reduces chaos damage taken. Capped at 75 %.",
	"res_poison": "Reduces the damage of Poison and other poison effects, after chaos resistance. Capped at 75 %.",
	"crit_chance": "Increases the critical strike chance of weapons (attacks) and skills (spells).",
	"crit_multi": "Critical strikes deal 150 % damage plus this.",
	"cast_speed": "Spells are cast faster.",
	"attack_speed": "Attacks are performed faster.",
	"move_speed": "You move faster.",
	"status_duration_reduction": "Statuses on you last shorter (from Willpower, max 50 %).",
}


static func item(it: ItemInstance, compare: ItemInstance = null) -> String:
	return UIKit.item_bbcode(it, compare)


## Skill on a bar slot as the player would cast it now: level, cost, cooldown, cast time,
## damage per type (min–max, before crits), crit chance, status, tags and linked supports.
static func skill(slot: int) -> String:
	var sk := GameState.skill_in_slot(slot)
	if sk == null:
		return "[color=#8a857c]Empty skill slot[/color]"
	var mods := GameState.activation_mods(slot)
	var lv := int(mods["skill_level"])
	var s := IconLibrary.bbcode(IconLibrary.skill(sk), 44)
	s += (" " if s != "" else "") + "[color=#%s][font_size=21][b]%s[/b][/font_size][/color]   Level %d" % [
		sk.vfx_color.lightened(0.3).to_html(false), sk.display_name, lv]
	s += "\n[color=#8a857c]%s[/color]" % ", ".join(Array(sk.tags)).capitalize()
	s += "\n" + sk.description
	s += SEP
	var cost := sk.mana_cost_at(lv) * float(mods.get("mana_mult", 1.0))
	s += "\nCost: [color=#7f9fff]%d Mana[/color]" % int(round(cost))
	if sk.cooldown > 0.0:
		s += "   Cooldown: %.1f s" % sk.cooldown
	s += "\nCast time: %.2f s" % sk.cast_time
	var src := _player_combatant()
	var ranges := DamageService.skill_damage_range(src, sk, mods)
	for dtype in DamageService.TYPES:
		if ranges.has(dtype):
			var r: Vector2 = ranges[dtype]
			if r.y > 0.0:
				s += "\n[color=#%s]%s damage: %d – %d[/color]" % [TYPE_COLORS.get(dtype, "ffffff"),
					dtype.capitalize(), int(round(r.x)), int(round(r.y))]
	if not ranges.is_empty():
		s += "\nCritical chance: %.1f %%" % DamageService.skill_crit_chance(src, sk)
	if sk.status_effect != "":
		var sd: StatusEffectData = DB.status_effects.get(sk.status_effect)
		var sname: String = sd.display_name if sd != null else sk.status_effect.capitalize()
		s += "\n%d %% chance to inflict %s" % [int(sk.status_chance + float(mods.get("status_chance_add", 0.0))), sname]
	src.free()
	var sup: Array = GameState.supports[slot] if slot < GameState.supports.size() else []
	if not sup.is_empty():
		s += SEP + "\n[color=#8a857c]Linked supports:[/color]"
		for sid in sup:
			var sp: SupportDefinition = DB.supports.get(sid)
			s += "\n[color=#8fb0ff]+ %s[/color]" % (sp.display_name if sp != null else sid)
	return s


static func support(sid: String) -> String:
	var sp: SupportDefinition = DB.supports.get(sid)
	if sp == null:
		return sid
	var s := IconLibrary.bbcode(IconLibrary.support(sp), 40)
	s += (" " if s != "" else "") + "[color=#8fb0ff][font_size=20][b]%s[/b][/font_size][/color]" % sp.display_name
	if sp.family != "amplify":
		s += "   [color=#8a857c]%s modifier[/color]" % sp.family.capitalize()
	s += "\n" + sp.description
	if not sp.required_tags.is_empty():
		s += "\n[color=#8a857c]Needs: %s[/color]" % ", ".join(Array(sp.required_tags))
	return s


static func passive(id: String) -> String:
	var pn := DB.passive_tree.node(id)
	if pn == null:
		return id
	var head_col := "dcb36b" if pn.kind in ["notable", "keystone"] else "e0d8c8"
	var s := "[color=#%s][font_size=18]%s[/font_size][/color]   [color=#8a857c]%s[/color]" % [head_col,
		pn.display_name, pn.kind.capitalize()]
	for k in pn.stats:
		if k in UIKit.FLAG_STATS:
			continue
		var v := float(pn.stats[k])
		s += "\n[color=#8fb0ff]%s%s %s[/color]" % ["+" if v > 0 else "", _num(v), UIKit.stat_name(k)]
	for k in pn.more_stats:
		var m := float(pn.more_stats[k])
		s += "\n[color=#dcb36b]%d %% %s %s[/color]" % [int(absf(m)), "more" if m > 0 else "less",
			UIKit.stat_name(k).trim_prefix("Maximum ").trim_prefix("% increased ")]
	if pn.description != "":
		s += "\n[i]%s[/i]" % pn.description
	var rival := DB.passive_tree.mastery_conflict(id, GameState.allocated)
	if pn.mastery != "":
		s += "\n[color=#c98fe8]Mastery – a %s follows only one.[/color]" % (DB.class_def(pn.mastery).display_name
			if DB.class_def(pn.mastery) != null else pn.mastery)
	if GameState.allocated.has(id):
		s += "\n[color=#66dd66]Allocated[/color] [color=#8a857c](right click / X to refund)[/color]"
	elif GameState.can_allocate(id):
		s += "\n[color=#8a857c]Left click / A to allocate[/color]"
	elif rival != "":
		s += "\n[color=#e07a5f]You follow %s. Refund it to choose this mastery.[/color]" % DB.passive_tree.node(rival).display_name
	elif GameState.passive_points <= 0:
		s += "\n[color=#8a857c]No passive points left[/color]"
	else:
		s += "\n[color=#8a857c]Not connected to your tree yet[/color]"
	return s


## Attribute: total, where it comes from, and what it grants (AttributeRules is the only formula).
static func attribute(attr: String) -> String:
	var v := GameState.stats.get_stat(attr)
	var s := "[color=#dcb36b][font_size=18]%s %d[/font_size][/color]" % [AttributeRules.NAMES.get(attr, attr), int(v)]
	s += _sources_bbcode(attr)
	s += SEP + "\n[color=#8a857c]Grants:[/color]"
	var dv := AttributeRules.derived({attr: v})
	var any := false
	for k in dv:
		if float(dv[k]) != 0.0:
			s += "\n[color=#8fb0ff]+%s %s[/color]" % [_num(float(dv[k])), UIKit.stat_name(k)]
			any = true
	if not any:
		s += "\nnothing yet"
	s += "\n[color=#8a857c]%s[/color]" % ATTRIBUTE_RULE_TEXT.get(attr, "")
	return s


const ATTRIBUTE_RULE_TEXT := {
	"str": "Per point: +0.5 Life. Per 5: +1 % Melee Damage.",
	"dex": "Per 5: +2 % Evasion, +1 % Projectile Damage.",
	"int": "Per point: +0.5 Mana. Per 5: +1 % Spell Damage.",
	"vit": "Per point: +1 Life. Per 10: +0.2 Life Regeneration/s.",
	"will": "Per 10: +0.2 Mana Regeneration/s. Per 2: 1 % shorter Statuses on you (max 50 %).",
}


## Any stat: value, explanation, sources.
static func stat(key: String) -> String:
	var v := GameState.stats.get_stat(key)
	var s := "[color=#dcb36b][font_size=17]%s[/font_size][/color]: %s" % [UIKit.stat_name(key), _num(v)]
	if STAT_HELP.has(key):
		s += "\n" + STAT_HELP[key]
	s += _sources_bbcode(key)
	return s


static func _sources_bbcode(key: String) -> String:
	var src := GameState.stats.sources()
	var s := ""
	var names: Array = src.keys()
	names.sort()
	for n in names:
		var d: Dictionary = src[n]
		var v := float(d.get(key, 0.0))
		if key in Stats.RESISTS:
			v += float(d.get("res_all", 0.0))
		if v == 0.0:
			continue
		var label: String = SOURCE_NAMES.get(n, n.replace("equip:", "Item: ").replace("_", " ").capitalize()
			if n.begins_with("equip:") else n.capitalize())
		if n.begins_with("equip:"):
			var it: ItemInstance = GameState.inventory.equipment.get(n.trim_prefix("equip:"))
			label = it.display_name() if it != null else label
		s += "\n[color=#8a857c]  %s:[/color] %s%s" % [label, "+" if v > 0 else "", _num(v)]
	var inc := GameState.stats.raw(key + "_inc")
	if inc != 0.0:
		s += "\n[color=#8a857c]  increased:[/color] %+d %%" % int(inc)
	if s != "":
		s = SEP + "\n[color=#8a857c]Sources:[/color]" + s
	return s


static func _num(v: float) -> String:
	return str(int(v)) if absf(v - roundf(v)) < 0.001 else "%.1f" % v


static func _player_combatant() -> Combatant:
	var c := Combatant.new()
	c.stats = GameState.stats
	c.level = GameState.level
	c.weapon = GameState.weapon_profile()
	c.team = "player"
	return c
