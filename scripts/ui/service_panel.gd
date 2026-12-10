class_name ServicePanel
extends Control
## Hub services (Day 13): the stash grid and the trader. Opened by the hub's stash / trader
## interactables (EventBus.service_opened); the inventory panel opens beside it and switches its
## right click to "store" (stash) or "sell" (trader). Item moves use Trade (atomic).

const CELL := 34.0
const GRID_POS := Vector2(20, 56)

var mode := ""  # "stash" | "trader"
var tooltip: PanelContainer
var tip_text: RichTextLabel
var _buy_box: VBoxContainer
var _status: Label


func _ready() -> void:
	custom_minimum_size = Vector2(GRID_POS.x * 2 + CELL * Inventory.WIDTH, 320)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip = PanelContainer.new()
	tooltip.add_theme_stylebox_override("panel", UIKit.panel_style(Color(0.03, 0.03, 0.035, 0.97)))
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.top_level = true
	tooltip.z_index = 50
	tip_text = RichTextLabel.new()
	tip_text.bbcode_enabled = true
	tip_text.fit_content = true
	tip_text.custom_minimum_size = Vector2(320, 0)
	tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_text.scroll_active = false
	tooltip.add_child(tip_text)
	add_child(tooltip)
	tooltip.visible = false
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


func open(p_mode: String) -> void:
	mode = p_mode
	visible = true
	_refresh()


func _stash() -> Inventory:
	return GameState.stash


func _refresh() -> void:
	for c in _buy_box.get_children():
		c.queue_free()
	_buy_box.visible = mode == "trader"
	if mode == "trader":
		for bid in Trade.PRICES:
			var b := DB.item(bid)
			var price: Array = Trade.PRICES[bid]
			var cost := DB.item(price[0])
			var txt := "Buy %s  –  %d × %s" % [b.display_name, int(price[1]), cost.display_name]
			_buy_box.add_child(UIKit.button(txt, func(): buy(bid), 15))
		_status.text = "Right click items in your inventory to sell them.   Shards: %s" % _shard_text()
	else:
		_status.text = "Right click a stashed item to take it. Right click an inventory item to store it."
	queue_redraw()


func _shard_text() -> String:
	var parts: PackedStringArray = []
	for sid in ["shard_ascension", "shard_renewal", "shard_fortune"]:
		parts.append("%s %d" % [DB.item(sid).icon_glyph, GameState.inventory.count_of(sid)])
	return "  ".join(parts)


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


func _gui_input(event: InputEvent) -> void:
	if mode != "stash":
		return
	if event is InputEventMouseMotion:
		var c := _cell_at(event.position)
		var it := _stash().item_at(c) if c.x >= 0 else null
		tooltip.visible = it != null
		if it != null:
			tip_text.text = UIKit.item_bbcode(it, GameState.inventory.compare_target(it))
			tooltip.reset_size()
			tooltip.global_position = get_global_mouse_position() + Vector2(18, 12)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var c2 := _cell_at(event.position)
		if c2.x >= 0:
			var it2 := _stash().item_at(c2)
			if it2 != null:
				take(it2)
				tooltip.visible = false
		accept_event()


func _draw() -> void:
	draw_style_box(UIKit.panel_style(), Rect2(Vector2.ZERO, size))
	var f := get_theme_default_font()
	draw_string(f, Vector2(20, 32), "Stash" if mode == "stash" else "Trader", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UIKit.GOLD)
	if mode != "stash":
		return
	for x in Inventory.WIDTH:
		for y in Inventory.HEIGHT:
			var r := Rect2(GRID_POS + Vector2(x, y) * CELL, Vector2(CELL, CELL))
			draw_rect(r.grow(-1), Color(0.07, 0.065, 0.06))
			draw_rect(r.grow(-1), Color(0.22, 0.18, 0.13), false, 1.0)
	for e in _stash().entries:
		var it: ItemInstance = e["item"]
		var r2 := Rect2(GRID_POS + Vector2(e["pos"]) * CELL, Vector2(it.footprint()) * CELL).grow(-2)
		draw_rect(r2, Color(0.1, 0.09, 0.08))
		draw_rect(r2, Color(it.color(), 0.85), false, 1.5)
		var b := it.base()
		var g := b.icon_glyph if b != null else "?"
		draw_string(f, r2.get_center() + Vector2(-6, 6), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, b.icon_color.lightened(0.4))
		if it.quantity > 1:
			draw_string(f, r2.position + Vector2(3, 12), str(it.quantity), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
