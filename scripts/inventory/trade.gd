class_name Trade
extends RefCounted
## Hub services: moving items between inventory and stash, and the trader
## (sell items for shards, buy flasks with shards). All operations are atomic.

const PRICES := {
	"life_flask": ["shard_renewal", 1],
	"mana_flask": ["shard_renewal", 1],
	"shard_ascension": ["shard_renewal", 3],
}


## What the trader pays for an item: Array of [base_id, quantity].
static func sell_value(it: ItemInstance) -> Array:
	if it == null or it.base() == null:
		return []
	var cls := it.base().item_class
	if cls == "currency" or cls == "potion":
		return []
	if it.base_id.begins_with("support_"):
		return [["shard_ascension", 1]]
	match it.rarity:
		ItemInstance.Rarity.MAGIC:
			return [["shard_renewal", 1]]
		ItemInstance.Rarity.RARE:
			return [["shard_ascension", 1], ["shard_renewal", 1]]
		ItemInstance.Rarity.EPIC:
			return [["shard_ascension", 2], ["shard_renewal", 1]]
		ItemInstance.Rarity.LEGENDARY:
			return [["shard_fortune", 1]]
		ItemInstance.Rarity.MYTHIC:
			return [["shard_fortune", 3]]
	return []


static func sell(inv: Inventory, it: ItemInstance) -> bool:
	var pay := sell_value(it)
	if pay.is_empty() or inv.find_entry(it).is_empty():
		return false
	var snap := inv.snapshot()
	inv.remove(it)
	for p in pay:
		var shard := ItemInstance.create(p[0], 1)
		shard.quantity = int(p[1])
		if not inv.add(shard):
			inv.restore(snap)
			return false
	return true


static func buy(inv: Inventory, base_id: String) -> bool:
	if not PRICES.has(base_id):
		return false
	var cost_id: String = PRICES[base_id][0]
	var cost_n: int = PRICES[base_id][1]
	if inv.count_of(cost_id) < cost_n:
		return false
	var snap := inv.snapshot()
	if not inv.consume(cost_id, cost_n) or not inv.add(ItemInstance.create(base_id, 1)):
		inv.restore(snap)
		return false
	return true


## Moves an item between two grids (inventory <-> stash). Fails without side effects.
static func transfer(from: Inventory, to: Inventory, it: ItemInstance) -> bool:
	if from.find_entry(it).is_empty():
		return false
	var snap_from := from.snapshot()
	var snap_to := to.snapshot()
	if not from.remove(it):
		return false
	if not to.add(it):
		from.restore(snap_from)
		to.restore(snap_to)
		return false
	return true
