class_name PassiveTreeData
extends Resource
## Graph data for the passive tree. Pure data; PassiveTreeUI draws it.
## node: {id, name, type (small|notable|keystone|start), pos: Vector2, stats: {}, more_stats: {} (keystones),
##        links: [ids], class_id (start nodes only), desc}. Typed access: node(id) → PassiveNodeData.

@export var nodes: Array = []

var _index: Dictionary = {}
var _adj: Dictionary = {}
var _typed: Dictionary = {}


## Typed node (cached). Null for unknown ids.
func node(id: String) -> PassiveNodeData:
	if not _typed.has(id):
		var d := get_node_data(id)
		if d.is_empty():
			return null
		_typed[id] = PassiveNodeData.from_dict(d)
	return _typed[id]


## Node ids reachable from `from_id` through links (both directions).
func reachable_from(from_id: String) -> Dictionary:
	var seen := {from_id: true}
	var stack := [from_id]
	while not stack.is_empty():
		var cur: String = stack.pop_back()
		for nb in neighbours(cur):
			if not seen.has(nb):
				seen[nb] = true
				stack.append(nb)
	return seen


func get_node_data(id: String) -> Dictionary:
	if _index.is_empty():
		for n in nodes:
			_index[n["id"]] = n
	return _index.get(id, {})


## FP-07: links are stored one way; the two-way adjacency is built once (the tree is static data), so
## neighbour lookups stay O(degree) as the tree grows (§28: a large tree must stay fast).
func neighbours(id: String) -> Array:
	if _adj.is_empty():
		# same order as before the cache: own links first, then the nodes linking here in tree order
		for n in nodes:
			_adj[n["id"]] = (n["links"] as Array).duplicate()
		for n in nodes:
			for l in n["links"]:
				var b: Array = _adj.get(l, [])
				if not b.has(n["id"]):
					b.append(n["id"])
				_adj[l] = b
	return _adj.get(id, []).duplicate()


func start_for_class(class_id: String) -> String:
	for n in nodes:
		if n.get("type", "") == "start" and n.get("class_id", "") == class_id:
			return n["id"]
	return ""


## A node can be allocated if it is adjacent to an allocated node. Class starts are never allocated
## (a character owns only its own start), which also keeps the class areas behind them class-locked (VS-02).
func can_allocate(id: String, allocated: Array) -> bool:
	if allocated.has(id) or get_node_data(id).is_empty():
		return false
	if str(get_node_data(id).get("type", "")) == "start":
		return false
	if mastery_conflict(id, allocated) != "":
		return false
	for nb in neighbours(id):
		if allocated.has(nb):
			return true
	return false


## FP-01: the mastery notable already chosen that rules out `id` (a different mastery of the same class),
## or "" when there is none.
func mastery_conflict(id: String, allocated: Array) -> String:
	var n := node(id)
	if n == null or n.mastery == "":
		return ""
	for a in allocated:
		var o := node(str(a))
		if o != null and o.node_id != id and o.mastery == n.mastery:
			return o.node_id
	return ""


## A node can be refunded only if every other allocated node stays connected to the start.
func can_refund(id: String, allocated: Array, start_id: String) -> bool:
	if id == start_id or not allocated.has(id):
		return false
	var rest: Array = allocated.duplicate()
	rest.erase(id)
	var seen := {start_id: true}
	var stack := [start_id]
	while not stack.is_empty():
		var cur: String = stack.pop_back()
		for nb in neighbours(cur):
			if rest.has(nb) and not seen.has(nb):
				seen[nb] = true
				stack.append(nb)
	for a in rest:
		if not seen.has(a):
			return false
	return true
