extends AreaBase
## The Underforge (FP-11f): the Brasswright Concord's forge halls under the Sun Temple. Rows of heat vents fire
## in turns; two forge locks bar the way down (REGION_EMBER_WASTE §3.3). The Ember Gate opens when the smelter's
## and the quench hall's forge valves are closed; the Crucible Gate when the bellows' and the foundry's are. Each
## valve also seals the vents that guard it. When a lock's two valves are closed the area sets the lock's flag
## (`underforge_lock_ember`, `underforge_lock_crucible`: Q18 "open both forge locks"). A glass-sealed cache (S4,
## `underforge_cache`) opens to a cooling valve in the bellows.
## Authored in scenes/world/underforge.tscn, composed by tools/layout/areas/underforge.gd.
## documentation/gameplay/REGION_EMBER_WASTE.md §4.4

## Forge valves: the Ember Gate's two (smelter, quench), then the Crucible Gate's two (bellows, foundry).
const VALVES: Array[String] = ["underforge_valve_smelter", "underforge_valve_quench", "underforge_valve_bellows",
	"underforge_valve_foundry"]
## Lock flag → the valve flags that open it.
const LOCKS := {
	"underforge_lock_ember": ["underforge_valve_smelter", "underforge_valve_quench"],
	"underforge_lock_crucible": ["underforge_valve_bellows", "underforge_valve_foundry"],
}
const CACHE_FLAG := "underforge_cache"
const LOCK_NAMES := {"underforge_lock_ember": "the Ember Gate", "underforge_lock_crucible": "the Crucible Gate"}


func _init() -> void:
	area_id = "underforge"


func populate() -> void:
	for lock: String in LOCKS:
		if lock_ready(lock) and not GameState.has_flag(lock):
			GameState.set_flag(lock)
	EventBus.world_flag_changed.connect(_on_flag)


## True when every valve of `lock` is closed.
static func lock_ready(lock: String) -> bool:
	for f: String in LOCKS.get(lock, []):
		if not GameState.has_flag(f):
			return false
	return true


## Forge locks opened (0–2).
static func open_locks() -> int:
	var n := 0
	for lock: String in LOCKS:
		if GameState.has_flag(lock):
			n += 1
	return n


func _on_flag(flag: String, on: bool) -> void:
	if not on or not VALVES.has(flag) or not is_inside_tree():
		return
	for lock: String in LOCKS:
		if not (LOCKS[lock] as Array).has(flag):
			continue
		if lock_ready(lock):
			if not GameState.has_flag(lock):
				GameState.set_flag(lock)
			EventBus.message.emit("Both valves are shut: %s opens. Forge locks open: %d / 2" % [LOCK_NAMES[lock], open_locks()],
				Color(1.0, 0.75, 0.45))
		else:
			EventBus.message.emit("A forge valve closes. %s still holds one lock." % String(LOCK_NAMES[lock]).capitalize(),
				Color(1.0, 0.75, 0.45))
