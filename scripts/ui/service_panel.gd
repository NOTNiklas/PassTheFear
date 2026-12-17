class_name ServicePanel
extends Control
## Hub services: the stash grid and the trader (Day 13), the smithy (Day 14). Opened by the hub's stash / trader
## interactables (EventBus.service_opened); the inventory panel opens beside it and switches its
## right click to "store" (stash) or "sell" (trader). Item moves use Trade (atomic).

const CELL := 34.0
const GRID_POS := Vector2(20, 56)

var mode := ""  # "stash" | "trader" | "smithy"
## Smithy: the item being worked on (picked with a right click in the inventory or equipment).
var selected: ItemInstance = null
var _item_info: RichTextLabel
var _buy_box: VBoxContainer
var _status: Label
var sort_button: Button


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 128–512 px icons drawn at 34–42 px cells
	custom_minimum_size = Vector2(GRID_POS.x * 2 + CELL * Inventory.WIDTH, 320)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_buy_box = VBoxContainer.new()
	_buy_box.position = Vector2(20, 56)
	_buy_box.add_theme_constant_override("separation", 6)
	add_child(_buy_box)
	_status = UIKit.label("", 14, UIKit.DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.position = Vector2(20, size.y - 64)
	_status.size = Vector2(size.x - 40, 52)
	add_child(_status)
	EventBus.inventory_changed.connect(_refresh)
	sort_button = UIKit.button("Sort", func():
		if _stash().sort():
			Sfx.play("ui", null, -8.0)
			queue_redraw(), 14)  # QA-05
	sort_button.position = Vector2(GRID_POS.x + CELL * Inventory.WIDTH - 64, 14)
	sort_button.custom_minimum_size = Vector2(64, 0)
	add_child(sort_button)


func open(p_mode: String) -> void:
	mode = p_mode
	if mode != "smithy":
		selected = null
	size = Vector2(540, 600) if mode == "smithy" else custom_minimum_size
	_status.position = Vector2(20, size.y - 64)
	visible = true
	_refresh()


## Smithy: picks the item to craft on.
func select(it: ItemInstance) -> void:
	selected = it
	_refresh()


func _stash() -> Inventory:
	return GameState.stash


func _refresh() -> void:
	for c in _buy_box.get_children():
		c.queue_free()
	_buy_box.visible = mode in ["trader", "smithy"]
	sort_button.visible = mode == "stash"
	if mode == "smithy":
		_refresh_smithy()
		return
	if mode == "trader":
		for bid in Trade.PRICES:
			var b := DB.item(bid)
			var price: Array = Trade.PRICES[bid]
			var cost := DB.item(price[0])
			var txt := "Buy %s  –  %d × %s" % [b.display_name, int(price[1]), cost.display_name]
			var btn := UIKit.button(txt, func(): buy(bid), 15)
			btn.icon = IconLibrary.item(b)
			btn.add_theme_constant_override("icon_max_width", 26)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_buy_box.add_child(btn)
		_status.text = "Right click items in your inventory to sell them.   Shards: %s" % _shard_text()
	else:
		_status.text = "Right click a stashed item to take it. Right click an inventory item to store it."
	queue_redraw()


func _refresh_smithy() -> void:
	_item_info = RichTextLabel.new()
	_item_info.bbcode_enabled = true
	_item_info.fit_content = true
	_item_info.scroll_active = false
	_item_info.custom_minimum_size = Vector2(size.x - 40, 0)
	_buy_box.add_child(_item_info)
	if selected == null or (GameState.inventory.find_entry(selected).is_empty() and
			not GameState.inventory.equipment.values().has(selected)):
		selected = null
		_item_info.text = "[color=#8a857c]Right click an item in your inventory or equipment to work on it.[/color]"
	else:
		var lines := selected.affix_lines()
		_item_info.text = "[color=#%s]%s[/color]  [color=#8a857c]%s, ilvl %d[/color]\n[color=#8fb0ff]%s[/color]" % [
			selected.color().to_html(false), selected.display_name(), selected.rarity_name(), selected.item_level,
			"\n".join(lines) if not lines.is_empty() else "(no properties)"]
	for r in CraftingService.recipes("smithy"):
		var cost: PackedStringArray = []
		for mid in r.inputs:
			cost.append("%d %s" % [int(r.inputs[mid]), DB.item(mid).display_name])
		var rid: String = r.recipe_id
		var btn := UIKit.button("%s  –  %s" % [r.display_name, ", ".join(cost)], func(): craft(rid), 14)
		var why := CraftingService.check(r, selected, GameState.inventory)
		btn.disabled = why != ""
		UIKit.tip(btn, r.description + ("" if why == "" else "\n[color=#ff6655]" + why + "[/color]"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_buy_box.add_child(btn)
	var sal := UIKit.button("Salvage selected item", ask_salvage, 14)
	sal.disabled = selected == null or GameState.inventory.find_entry(selected).is_empty()
	UIKit.tip(sal, "Destroys the item for materials (inventory items only).")
	_buy_box.add_child(sal)
	_status.text = "Materials: " + _material_text()
	_fit_smithy.call_deferred()
	queue_redraw()


## QA-05: the smithy grows with the selected item's affix lines, so the material line never covers the
## salvage button.
func _fit_smithy() -> void:
	if mode != "smithy":
		return
	var h := maxf(600.0, _buy_box.position.y + _buy_box.get_combined_minimum_size().y + 76.0)
	size = Vector2(540, h)
	_status.position = Vector2(20, h - 64)
	queue_redraw()


func _material_text() -> String:
	var parts: PackedStringArray = []
	for mid in ["ash_shard", "rune_dust", "soul_essence", "elemental_core", "lost_memory", "primal_fragment"]:
		parts.append("%s %d" % [DB.item(mid).display_name, GameState.inventory.count_of(mid)])
	return ", ".join(parts)


## Smithy: applies a recipe to the selected item.
func craft(recipe_id: String) -> bool:
	var r := DB.recipe(recipe_id)
	var ok := CraftingService.craft(r, selected, GameState.inventory, GameState.rng)
	EventBus.message.emit(CraftingService.last_result, UIKit.GOLD if ok else Color(1, 0.5, 0.4))
	if ok:
		Sfx.play("levelup", null, -8.0)
		GameState.rebuild_stats()
	_refresh()
	return ok


## QA-05: rare and better items ask before they are broken down.
func ask_salvage() -> void:
	if selected != null and selected.rarity >= ItemInstance.Rarity.RARE:
		ConfirmDialog.ask(get_tree(), "Salvage %s?" % selected.rarity_name().to_lower(),
			"%s will be broken down into materials." % selected.display_name(), "Salvage", salvage_selected)
	else:
		salvage_selected()


func salvage_selected() -> bool:
	if selected == null:
		return false
	var ok := CraftingService.salvage(GameState.inventory, selected)
	EventBus.message.emit(CraftingService.last_result, UIKit.GOLD if ok else Color(1, 0.5, 0.4))
	if ok:
		selected = null
		Sfx.play("pickup", null, -6.0)
	_refresh()
	return ok


func _shard_text() -> String:
	var parts: PackedStringArray = []
	for sid in ["shard_ascension", "shard_renewal", "shard_fortune"]:
		parts.append("%s %d" % [DB.item(sid).display_name.trim_prefix("Shard of "), GameState.inventory.count_of(sid)])
	return ", ".join(parts)


func buy(base_id: String) -> bool:
	if Trade.buy(GameState.inventory, base_id):
		Sfx.play("pickup", null, -6.0)
		EventBus.inventory_changed.emit()
		return true
	EventBus.message.emit("Not enough shards or no room.", Color(1, 0.5, 0.4))
	return false


## Stash → inventory (right click in the stash grid).
func take(it: ItemInstance) -> bool:
	if Trade.transfer(_stash(), GameState.inventory, it):
		Sfx.play("ui", null, -8.0)
		EventBus.inventory_changed.emit()
		return true
	EventBus.message.emit("Inventory full", Color(1, 0.4, 0.3))
	return false


func _cell_at(p: Vector2) -> Vector2i:
	var g := (p - GRID_POS) / CELL
	if g.x < 0 or g.y < 0 or g.x >= Inventory.WIDTH or g.y >= Inventory.HEIGHT:
		return Vector2i(-1, -1)
	return Vector2i(int(g.x), int(g.y))


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		Tooltips.hide_tip(self)


func _gui_input(event: InputEvent) -> void:
	if mode != "stash":
		return
	if event is InputEventMouseMotion:
		var c := _cell_at(event.position)
		var it := _stash().item_at(c) if c.x >= 0 else null
		if it != null:
			Tooltips.show_text(TooltipText.item(it, GameState.inventory.compare_target(it)),
				get_global_transform() * (event.position as Vector2), Rect2(), self)
		else:
			Tooltips.hide_tip(self)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var c2 := _cell_at(event.position)
		if c2.x >= 0:
			var it2 := _stash().item_at(c2)
			if it2 != null:
				take(it2)
				Tooltips.hide_tip(self)
		accept_event()


func _draw() -> void:
	draw_style_box(UIKit.panel_style(), Rect2(Vector2.ZERO, size))
	var f := get_theme_default_font()
	var title: String = {"stash": "Stash", "trader": "Trader", "smithy": "Smithy"}.get(mode, "")
	UIKit.draw_title(self, title, Vector2(40, 36))
	if mode != "stash":
		return
	for x in Inventory.WIDTH:
		for y in Inventory.HEIGHT:
			var r := Rect2(GRID_POS + Vector2(x, y) * CELL, Vector2(CELL, CELL))
			draw_style_box(UITheme.box("slot"), r.grow(-1))
	for e in _stash().entries:
		var it: ItemInstance = e["item"]
		IconLibrary.draw_item_tile(self, it, Rect2(GRID_POS + Vector2(e["pos"]) * CELL, Vector2(it.footprint()) * CELL))
