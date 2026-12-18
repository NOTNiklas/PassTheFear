class_name InventoryPanel
extends Control
## Equipment + 12x5 grid. Left click picks up / places, right click equips, unequips or
## uses (flasks, currency: right click the shard, then left click the target item).

const CELL := 42.0
const GRID_POS := Vector2(330, 64)
const SLOT_RECTS := {
	"helmet": Rect2(118, 50, 84, 84), "amulet": Rect2(222, 70, 40, 40),
	"weapon": Rect2(20, 100, 84, 168), "body": Rect2(118, 144, 84, 126), "offhand": Rect2(216, 120, 84, 168),
	"ring_l": Rect2(64, 280, 40, 40), "belt": Rect2(118, 280, 84, 42), "ring_r": Rect2(216, 296, 40, 40),
	"gloves": Rect2(20, 332, 84, 84), "boots": Rect2(216, 344, 84, 84),
	"artifact": Rect2(40, 44, 48, 48),
}

const RARITY_BG := [Color(0.09, 0.08, 0.07), Color(0.1, 0.1, 0.14), Color(0.14, 0.12, 0.05),
	Color(0.12, 0.07, 0.16), Color(0.15, 0.08, 0.03), Color(0.17, 0.04, 0.05)]

## Smithy mode: right click picks the item to craft on (GameUI → ServicePanel.select).
signal item_selected(it: ItemInstance)
## B-06: the item chosen for the smithy, outlined in the grid or its equipment slot (GameUI keeps it in
## step with the service panel's selection).
var marked: ItemInstance = null:
	set(v):
		if v != marked:
			marked = v
			queue_redraw()

## "" | "stash" | "trader" | "smithy" (set by GameUI.open_service): right click in the grid stores / sells / selects.
var service_mode := ""
var held: ItemInstance = null
var held_from_slot := ""
var currency_mode: ItemInstance = null
var inv: Inventory


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 128–512 px icons drawn at 34–42 px cells
	inv = GameState.inventory
	custom_minimum_size = Vector2(860, 450)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var close := UIKit.button("Discard held item", _discard, 14)
	close.position = Vector2(330, 290)
	add_child(close)
	# QA-05: repack the grid
	var sort_b := UIKit.button("Sort", sort_items, 14)
	sort_b.name = "Sort"
	sort_b.position = Vector2(GRID_POS.x + CELL * Inventory.WIDTH - 64, 290)
	sort_b.custom_minimum_size = Vector2(64, 0)
	UIKit.tip(sort_b, "Sort the inventory: gear by slot and rarity, then flasks, gems, shards and materials.")
	add_child(sort_b)
	inv.changed.connect(queue_redraw)
	EventBus.inventory_changed.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		held = null
		currency_mode = null
		Tooltips.hide_tip(self)
	elif what == NOTIFICATION_MOUSE_EXIT:
		Tooltips.hide_tip(self)


func _cell_at(p: Vector2) -> Vector2i:
	var g := (p - GRID_POS) / CELL
	if g.x < 0 or g.y < 0 or g.x >= Inventory.WIDTH or g.y >= Inventory.HEIGHT:
		return Vector2i(-1, -1)
	return Vector2i(int(g.x), int(g.y))


func _slot_at(p: Vector2) -> String:
	for s in SLOT_RECTS:
		if (SLOT_RECTS[s] as Rect2).has_point(p):
			return s
	return ""


func _item_under(p: Vector2) -> ItemInstance:
	var c := _cell_at(p)
	if c.x >= 0:
		return inv.item_at(c)
	var s := _slot_at(p)
	if s != "":
		return inv.equipment.get(s)
	return null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_tooltip(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var p: Vector2 = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			_left_click(p)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_right_click(p)
		accept_event()
		queue_redraw()
		_update_tooltip(p)


func _left_click(p: Vector2) -> void:
	var under := _item_under(p)
	if currency_mode != null:
		if under != null and under != currency_mode and under.is_equippable():
			if LootGenerator.apply_currency(currency_mode.base_id, under, GameState.rng):
				inv.consume(currency_mode.base_id, 1)
				Sfx.play("levelup", null, -8.0)
				GameState.rebuild_stats()
				EventBus.inventory_changed.emit()
			else:
				EventBus.message.emit("That shard has no effect on this item.", UIKit.DIM)
		if inv.count_of(currency_mode.base_id) <= 0 or under == null or Input.is_key_pressed(KEY_SHIFT) == false:
			currency_mode = null
		return
	var cell := _cell_at(p)
	var slot := _slot_at(p)
	if held == null:
		if under != null:
			held = under
			held_from_slot = ""
			for s in inv.equipment:
				if inv.equipment[s] == under:
					held_from_slot = s
			Sfx.play("ui", null, -10.0)
		return
	# place held item
	if cell.x >= 0:
		var fp := held.footprint()
		var target := Vector2i(clamp(cell.x - (fp.x - 1) / 2, 0, Inventory.WIDTH - fp.x),
			clamp(cell.y - (fp.y - 1) / 2, 0, Inventory.HEIGHT - fp.y))
		var ok := false
		if held_from_slot != "":
			ok = inv.unequip_to(held_from_slot, target)
		else:
			ok = inv.move(held, target)
		if ok:
			held = null
			Sfx.play("ui", null, -10.0)
	elif slot != "" and held_from_slot != "":
		held = null  # slot-to-slot moves are not supported; cancel
	elif slot != "":
		if inv.equip(held, slot):
			held = null
			Sfx.play("ui", null, -6.0)
		else:
			EventBus.message.emit("Cannot equip that there.", Color(1, 0.5, 0.4))
	else:
		held = null


func _right_click(p: Vector2) -> void:
	held = null
	var under := _item_under(p)
	if under == null:
		return
	if service_mode == "smithy":
		item_selected.emit(under)
		return
	var slot := _slot_at(p)
	if slot != "":
		if not inv.unequip(slot):
			EventBus.message.emit("Inventory full", Color(1, 0.4, 0.3))
		return
	if service_mode != "":
		if service_mode == "trader" and under.rarity >= ItemInstance.Rarity.RARE:
			# QA-05: a rare or better item asks before it is sold
			ConfirmDialog.ask(get_tree(), "Sell %s?" % under.rarity_name().to_lower(),
				"%s will be gone for good." % under.display_name(), "Sell", func(): service_action(under))
			return
		service_action(under)
		return
	var b := under.base()
	if b.item_class == "currency":
		currency_mode = under
		EventBus.message.emit("Select an item to use %s on." % b.display_name, UIKit.GOLD)
	elif under.is_equippable():
		if not inv.equip(under):
			EventBus.message.emit("Cannot equip (level or slot).", Color(1, 0.5, 0.4))
	elif b.item_class == "potion":
		var pl := get_tree().get_first_node_in_group("player")
		if pl != null:
			pl.call("_use_flask", "life" if under.base_id == "life_flask" else "mana")
	elif under.base_id.begins_with("support_"):
		EventBus.message.emit("Open the Skills panel (K) to socket support gems.", UIKit.GOLD)


## Store (stash open) or sell (trader open) an inventory item. Returns true on success.
func service_action(it: ItemInstance) -> bool:
	if service_mode == "stash":
		if Trade.transfer(inv, GameState.stash, it):
			Sfx.play("ui", null, -8.0)
			EventBus.inventory_changed.emit()
			return true
		EventBus.message.emit("Stash full", Color(1, 0.4, 0.3))
	elif service_mode == "trader":
		if Trade.sell(inv, it):
			Sfx.play("pickup", null, -6.0)
			EventBus.inventory_changed.emit()
			return true
		EventBus.message.emit("The trader does not want that.", UIKit.DIM)
	return false


func sort_items() -> bool:
	held = null
	currency_mode = null
	var ok := inv.sort()
	if ok:
		Sfx.play("ui", null, -8.0)
		EventBus.inventory_changed.emit()
	queue_redraw()
	return ok


func _discard() -> void:
	if held == null:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var scene := get_tree().current_scene
	if held_from_slot != "":
		if not inv.unequip(held_from_slot):
			return
	if inv.remove(held) and pl != null and scene.has_method("drop_item"):
		scene.drop_item(held, pl.global_position + pl.call("facing") * 1.2)
	held = null
	queue_redraw()


func _update_tooltip(p: Vector2) -> void:
	var it := _item_under(p)
	if it == null or held != null:
		Tooltips.hide_tip(self)
		return
	var cmp: ItemInstance = null
	if it.is_equippable() and _slot_at(p) == "":
		cmp = GameState.inventory.compare_target(it)
	var txt := TooltipText.item(it, cmp)
	if service_mode == "trader" and _slot_at(p) == "":
		var pay := Trade.sell_value(it)
		var parts: PackedStringArray = []
		for pp in pay:
			parts.append("%d × %s" % [int(pp[1]), DB.item(pp[0]).display_name])
		txt += "\n[color=#dcb36b]Sells for: %s[/color]" % (", ".join(parts) if not parts.is_empty() else "nothing")
	Tooltips.show_text(txt, get_global_transform() * p, Rect2(), self)


func _draw_item(it: ItemInstance, r: Rect2, alpha: float = 1.0) -> void:
	IconLibrary.draw_item_tile(self, it, r, alpha)
	if it.is_equippable() and not inv.meets_requirements(it):
		draw_rect(r.grow(-2), Color(0.8, 0.1, 0.1, 0.25 * alpha))


func _draw_mark(r: Rect2) -> void:
	var ember := Color(1.0, 0.55, 0.15)
	draw_rect(r.grow(-2), Color(ember, 0.14))
	draw_rect(r.grow(1), ember, false, 3.0)
	# corner brackets so the mark reads apart from the rarity frame
	var k := minf(12.0, r.size.x * 0.3)
	for c in [r.position + Vector2(-3, -3), Vector2(r.end.x + 3, r.position.y - 3), r.end + Vector2(3, 3),
			Vector2(r.position.x - 3, r.end.y + 3)]:
		var sx := 1.0 if c.x < r.get_center().x else -1.0
		var sy := 1.0 if c.y < r.get_center().y else -1.0
		draw_line(c, c + Vector2(k * sx, 0), Color(1, 0.85, 0.5), 3.0)
		draw_line(c, c + Vector2(0, k * sy), Color(1, 0.85, 0.5), 3.0)


func _draw() -> void:
	draw_style_box(UIKit.panel_style(), Rect2(Vector2.ZERO, size))
	var f := get_theme_default_font()
	UIKit.draw_title(self, "Equipment", Vector2(40, 36))
	UIKit.draw_title(self, "Inventory", Vector2(GRID_POS.x + 16, 36))
	var mp := get_local_mouse_position()
	for s in SLOT_RECTS:
		var r: Rect2 = SLOT_RECTS[s]
		var hl := held != null and inv.slot_accepts(s, held)
		draw_style_box(UITheme.box("slot_accept" if hl else ("slot_hover" if r.has_point(mp) else "slot")), r)
		var it: ItemInstance = inv.equipment.get(s)
		if it != null:
			_draw_item(it, r, 0.4 if it == held else 1.0)
			if it == marked:
				_draw_mark(r)
		else:
			draw_string(f, r.position + Vector2(4, 14), s.replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.DIM)
	for x in Inventory.WIDTH:
		for y in Inventory.HEIGHT:
			var r := Rect2(GRID_POS + Vector2(x, y) * CELL, Vector2(CELL, CELL))
			draw_style_box(UITheme.box("slot_hover" if r.has_point(mp) else "slot"), r.grow(-1))
	for e in inv.entries:
		var it: ItemInstance = e["item"]
		var pos: Vector2i = e["pos"]
		var fp := it.footprint()
		_draw_item(it, Rect2(GRID_POS + Vector2(pos) * CELL, Vector2(fp) * CELL), 0.4 if it == held else 1.0)
		if it == marked:
			_draw_mark(Rect2(GRID_POS + Vector2(pos) * CELL, Vector2(fp) * CELL))
	if held != null:
		var fp2 := held.footprint()
		var r2 := Rect2(mp - Vector2(fp2) * CELL * 0.5, Vector2(fp2) * CELL)
		_draw_item(held, r2, 0.85)
	if currency_mode != null:
		draw_string(f, Vector2(GRID_POS.x, 360), "Using %s — left click an item (Shift: keep using)." %
			currency_mode.base().display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UIKit.GOLD)
	var right: String = {"stash": "store in stash", "trader": "sell", "smithy": "select for the smithy"}.get(service_mode,
		"equip, unequip, use")
	draw_string(f, Vector2(GRID_POS.x, 410), "Left: pick up / place   Right: %s   Alt: show loot labels" % right,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.GOLD if service_mode != "" else UIKit.DIM)
