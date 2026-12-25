extends RiftArea
## The Bound Orbit (FP-13f): the Meridian observatory's orrery hall at the foot of the Inverted Spire, level 29. Brass
## rings still turn round a crystal sun; a ring of broken void-rock walls holds the hall. Vharos, the Bound Orbit
## (mini-boss, 2 phases: cleave, slam, leap; then gravity wells under the player, three voidspawn and a 7-shard
## volley) waits in the middle. Engaging seals the hall; the defeat sets `vharos_defeated`, leaves the Star-Chart
## (`star_chart`, the Rift Gate's second key) and opens the portal home to Meridian Watch.
## Authored in scenes/world/bound_orbit.tscn, composed by tools/layout/areas/bound_orbit.gd.
## documentation/gameplay/REGION_THE_RIFT.md §4.5

const DEFEAT_FLAG := "vharos_defeated"
const ITEM := "star_chart"


func _init() -> void:
	area_id = "bound_orbit"


func populate() -> void:
	EventBus.world_flag_changed.connect(_on_flag)


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The brass rings grind to a stop for the first time in an age. In Vharos's fall a sheet of star-map unrolls by itself: the Star-Chart.",
		Color(0.6, 0.75, 1.0))
