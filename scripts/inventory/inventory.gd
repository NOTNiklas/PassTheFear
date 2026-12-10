class_name Inventory
extends RefCounted
## Grid inventory + equipment. All transactions either fully succeed or change nothing,
## so items can never be lost or duplicated (covered by tests/test_inventory.gd).

signal changed

const WIDTH := 12
const HEIGHT := 5
const SLOTS := ["weapon", "offhand", "helmet", "body", "gloves", "boots", "belt", "amulet", "ring_l", "ring_r",
	"artifact"]

var entries: Array = []  # [{"item": ItemInstance, "pos": Vector2i}]
var equipment: Dictionary = {}  # slot -> ItemInstance
var character_level: int = 1


func all_items() -> Array:
	var out := []
	for e in entries:
		out.append(e["item"])
	for s in equipment:
		out.append(equipment[s])
	return out


func find_entry(item: ItemInstance) -> Dictionary:
	for e in entries:
		if e["item"] == item:
			return e
	return {}


func item_at(cell: Vector2i) -> ItemInstance:
	for e in entries:
		var p: Vector2i = e["pos"]
		var f: Vector2i = e["item"].footprint()
		if cell.x >= p.x and cell.x < p.x + f.x and cell.y >= p.y and cell.y < p.y + f.y:
			return e["item"]
	return null


func can_place(item: ItemInstance, pos: Vector2i, ignore: ItemInstance = null) -> bool:
	var f := item.footprint()
	if pos.x < 0 or pos.y < 0 or pos.x + f.x > WIDTH or pos.y + f.y > HEIGHT:
		return false
	for e in entries:
		if e["item"] == ignore or e["item"] == item:
			continue
		var p: Vector2i = e["pos"]
		var g: Vector2i = e["item"].footprint()
		if pos.x < p.x + g.x and pos.x + f.x > p.x and pos.y < p.y + g.y and pos.y + f.y > p.y:
			return false
	return true


func find_free_spot(item: ItemInstance) -> Vector2i:
	for x in WIDTH:
		for y in HEIGHT:
			var p := Vector2i(x, y)
			if can_place(item, p):
				return p
	return Vector2i(-1, -1)


func count_of(base_id: String) -> int:
	var n := 0
	for e in entries:
		if e["item"].base_id == base_id:
			n += e["item"].quantity
	return n


## Pickup. Stacks merge into existing stacks first. Returns false (and changes nothing)
## if the item does not fit completely.
func add(item: ItemInstance) -> bool:
	if item == null or not find_entry(item).is_empty():
		return false
	if item.is_stackable():
		var cap := item.base().stack_size
		var room := 0
		for e in entries:
			if e["item"].base_id == item.base_id:
				room += cap - e["item"].quantity
		if room >= item.quantity:
			var left := item.quantity
			for e in entries:
				if left <= 0:
					break
				var it: ItemInstance = e["item"]
				if it.base_id == item.base_id and it.quantity < cap:
					var moved: int = min(cap - it.quantity, left)
					it.quantity += moved
					left -= moved
			changed.emit()
			return true
	var spot := find_free_spot(item)
	if spot.x < 0:
		return false
	entries.append({"item": item, "pos": spot})
	changed.emit()
	return true


func add_at(item: ItemInstance, pos: Vector2i) -> bool:
	if not find_entry(item).is_empty() or not can_place(item, pos):
		return false
	entries.append({"item": item, "pos": pos})
	changed.emit()
	return true


func remove(item: ItemInstance) -> bool:
	for i in entries.size():
		if entries[i]["item"] == item:
			entries.remove_at(i)
			changed.emit()
			return true
	return false


func move(item: ItemInstance, pos: Vector2i) -> bool:
	var e := find_entry(item)
	if e.is_empty() or not can_place(item, pos, item):
		return false
	e["pos"] = pos
	changed.emit()
	return true


## Consumes `amount` from stacks of base_id. All or nothing.
func consume(base_id: String, amount: int = 1) -> bool:
	if count_of(base_id) < amount:
		return false
	for i in range(entries.size() - 1, -1, -1):
		if amount <= 0:
			break
		var it: ItemInstance = entries[i]["item"]
		if it.base_id != base_id:
			continue
		var take: int = min(it.quantity, amount)
		it.quantity -= take
		amount -= take
		if it.quantity <= 0:
			entries.remove_at(i)
	changed.emit()
	return true


func slot_accepts(slot: String, item: ItemInstance) -> bool:
	if item == null or not item.is_equippable():
		return false
	var s := item.base().slot
	if s == "ring":
		return slot in ["ring_l", "ring_r"]
	return s == slot


## The equipped item `item` would be compared against (rings: the left ring, else the right one).
func compare_target(item: ItemInstance) -> ItemInstance:
	if item == null or not item.is_equippable():
		return null
	var s := item.base().slot
	if s == "ring":
		return equipment.get("ring_l", equipment.get("ring_r"))
	return equipment.get(s)


func meets_requirements(item: ItemInstance) -> bool:
	return item.base().required_level <= character_level


## Equip from the inventory (or from nowhere, e.g. starting gear when item is not in the grid).
## The previously equipped item goes back into the grid; fails atomically if it cannot.
func equip(item: ItemInstance, slot: String = "") -> bool:
	if item == null or not item.is_equippable() or not meets_requirements(item):
		return false
	if slot == "":
		slot = item.base().slot
		if slot == "ring":
			slot = "ring_l" if not equipment.has("ring_l") else "ring_r"
	if not slot_accepts(slot, item):
		return false
	var from_grid := not find_entry(item).is_empty()
	var displaced: Array = []
	if equipment.has(slot):
		displaced.append(equipment[slot])
	var two_hand := item.base().tags.has("two_hand")
	if slot == "weapon" and two_hand and equipment.has("offhand"):
		displaced.append(equipment["offhand"])
	if slot == "offhand" and equipment.has("weapon") and equipment["weapon"].base().tags.has("two_hand"):
		displaced.append(equipment["weapon"])
	# simulate: remove the new item from the grid, then place every displaced item
	var snapshot := _snapshot()
	if from_grid:
		_remove_silent(item)
	for d in displaced:
		var spot := find_free_spot(d)
		if spot.x < 0:
			_restore(snapshot)
			return false
		entries.append({"item": d, "pos": spot})
	for s in equipment.keys():
		if equipment[s] in displaced:
			equipment.erase(s)
	equipment[slot] = item
	changed.emit()
	return true


func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	var item: ItemInstance = equipment[slot]
	var spot := find_free_spot(item)
	if spot.x < 0:
		return false
	equipment.erase(slot)
	entries.append({"item": item, "pos": spot})
	changed.emit()
	return true


func unequip_to(slot: String, pos: Vector2i) -> bool:
	if not equipment.has(slot):
		return false
	var item: ItemInstance = equipment[slot]
	if not can_place(item, pos):
		return false
	equipment.erase(slot)
	entries.append({"item": item, "pos": pos})
	changed.emit()
	return true


func equipped_stats() -> Dictionary:
	var out := {}
	for slot in equipment:
		out[slot] = equipment[slot].stats()
	return out


func _remove_silent(item: ItemInstance) -> void:
	for i in entries.size():
		if entries[i]["item"] == item:
			entries.remove_at(i)
			return


func _snapshot() -> Dictionary:
	var e := []
	for x in entries:
		e.append({"item": x["item"], "pos": x["pos"], "qty": x["item"].quantity})
	return {"entries": e, "equipment": equipment.duplicate()}


func _restore(s: Dictionary) -> void:
	entries = []
	for x in s["entries"]:
		x["item"].quantity = int(x["qty"])
		entries.append({"item": x["item"], "pos": x["pos"]})
	equipment = s["equipment"]


## Public transaction helpers (object identity and stack sizes are preserved).
func snapshot() -> Dictionary:
	return _snapshot()


func restore(s: Dictionary) -> void:
	_restore(s)
	changed.emit()


func to_dict() -> Dictionary:
	var grid := []
	for e in entries:
		grid.append({"item": e["item"].to_dict(), "x": e["pos"].x, "y": e["pos"].y})
	var eq := {}
	for s in equipment:
		eq[s] = equipment[s].to_dict()
	return {"grid": grid, "equipment": eq}


func load_dict(d: Dictionary) -> void:
	entries.clear()
	equipment.clear()
	for g in d.get("grid", []):
		var it := ItemInstance.from_dict(g["item"])
		if it.base() != null:
			entries.append({"item": it, "pos": Vector2i(int(g["x"]), int(g["y"]))})
	var eq: Dictionary = d.get("equipment", {})
	for s in eq:
		var it2 := ItemInstance.from_dict(eq[s])
		if it2.base() != null:
			equipment[s] = it2
	changed.emit()
