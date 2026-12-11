class_name SkillsPanel
extends PanelContainer
## Skill bar configuration: reorder skills, socket support gems from the inventory.

const KEYS := ["LMB", "RMB", "Q", "E", "R"]
var box: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UIKit.panel_style())
	custom_minimum_size = Vector2(720, 560)
	var v := VBoxContainer.new()
	add_child(v)
	var t := UIKit.label("Skills & Support Gems", 22, UIKit.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UIKit.label("Each skill holds up to %d support gems. Supports only link to skills with matching tags." %
		GameState.MAX_SUPPORTS, 14, UIKit.DIM))
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	v.add_child(box)
	EventBus.skills_changed.connect(refresh)
	EventBus.inventory_changed.connect(refresh)
	visibility_changed.connect(refresh)
	refresh()


func refresh() -> void:
	if box == null or not is_visible_in_tree():
		return
	for c in box.get_children():
		c.queue_free()
	for i in GameState.BAR_SIZE:
		box.add_child(_row(i))


func _row(i: int) -> Control:
	var sk := GameState.skill_in_slot(i)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.panel_style(Color(0.08, 0.075, 0.07), Color(0.3, 0.25, 0.18), 3, 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var key := UIKit.label(KEYS[i], 18, UIKit.GOLD)
	key.custom_minimum_size = Vector2(44, 0)
	h.add_child(key)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	if sk == null:
		info.add_child(UIKit.label("(empty)", 16, UIKit.DIM))
		return p
	var mods := GameState.activation_mods(i)
	var lv := int(mods["skill_level"])
	var name_l := UIKit.label("%s   Lv %d" % [sk.display_name, lv], 17, sk.vfx_color.lightened(0.3))
	UIKit.tip(name_l, func(): return TooltipText.skill(i))
	info.add_child(name_l)
	var desc := UIKit.label(sk.description, 13, UIKit.DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(320, 0)
	info.add_child(desc)
	var cost := sk.mana_cost_at(lv) * float(mods.get("mana_mult", 1.0))
	info.add_child(UIKit.label("Cost %d mana   Cooldown %.1fs   Tags: %s" % [int(cost), sk.cooldown,
		", ".join(Array(sk.tags))], 12, UIKit.DIM))
	var socks := VBoxContainer.new()
	h.add_child(socks)
	for sid in GameState.supports[i]:
		var sp: SupportDefinition = DB.supports.get(sid)
		var nm: String = sp.display_name if sp != null else sid
		var fam: String = sp.family.capitalize() if sp != null and sp.family != "amplify" else ""
		var b := UIKit.button("+ " + nm + ("  [%s]" % fam if fam != "" else "") + "  x",
			func(): GameState.unsocket_support(i, sid), 13)
		UIKit.tip(b, TooltipText.support(sid) + "\n[color=#8a857c]Click / A to remove.[/color]")
		socks.add_child(b)
	if GameState.supports[i].size() < GameState.modifier_capacity(i):
		var mb := MenuButton.new()
		mb.text = "+ Socket support"
		mb.add_theme_font_size_override("font_size", 13)
		var pop := mb.get_popup()
		var options: Array = []
		for e in GameState.inventory.entries:
			var it: ItemInstance = e["item"]
			if it.base_id.begins_with("support_"):
				var sp2: SupportDefinition = DB.supports.get(it.base_id.trim_prefix("support_"))
				if sp2 == null or GameState.supports[i].has(sp2.support_id):
					continue
				var why := GameState.socket_problem(i, sp2.support_id)
				if why == "":
					options.append(it)
					pop.add_item(sp2.display_name, options.size() - 1)
				else:
					# shown greyed out with the reason, never selectable
					pop.add_item("%s – %s" % [sp2.display_name, why], 1000 + pop.item_count)
					pop.set_item_disabled(pop.item_count - 1, true)
		if pop.item_count == 0:
			pop.add_item("(no modifier gems in inventory)")
			pop.set_item_disabled(0, true)
		pop.id_pressed.connect(func(idx: int):
			if idx < options.size():
				GameState.socket_support(i, options[idx]))
		socks.add_child(mb)
	var swap := OptionButton.new()
	swap.add_theme_font_size_override("font_size", 13)
	var ids := GameState.class_skills()
	for sid2 in ids:
		var s2 := DB.skill(sid2)
		swap.add_item(s2.display_name if s2 != null else sid2)
	swap.selected = ids.find(sk.skill_id)
	swap.item_selected.connect(func(idx: int): GameState.swap_bar(i, ids[idx]))
	UIKit.tip(swap, "Swap which key uses which skill")
	h.add_child(swap)
	return p
