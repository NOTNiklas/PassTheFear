extends RiftArea
## The Void Heart (FP-13g): the crater where the fragment struck, level 30, the end of Region VI. From the Drifting
## Isles' ring a short way of two islands (the waypoint; two packs; the beacon shrine) leads over a bridge to the
## Rift Gate (FP-13c RIFT on Rift_Portal), which opens only to the Lodestone (Kessra's) and the Star-Chart
## (Vharos's) together. Beyond it, on the great platform under the Architect's frame of anchors and broken bridges,
## waits the Void Architect (3 phases: shard volleys; rift stalkers and gravity wells under the player; the Unmaking,
## a ring of crumbling ground that falls open in turns, the floor dropping out under the player, voidspawn and the
## frame's nova). Engaging seals the gate; the defeat sets `void_architect_defeated` and opens the portal home to
## Meridian Watch.
## Authored in scenes/world/void_heart.tscn, composed by tools/layout/areas/void_heart.gd.
## documentation/gameplay/REGION_THE_RIFT.md §4.6

const GATE_ITEMS: Array[String] = ["lodestone", "star_chart"]
const DEFEAT_FLAG := "void_architect_defeated"
## Island centres (screen metres), shared with the layout: the entry, the approach, the heart (the arena).
const ISLES: Array[Vector2] = [Vector2(0, -48), Vector2(0, -22), Vector2(0, 16)]
const RADII: Array[float] = [10.0, 11.0, 21.0]


func _init() -> void:
	area_id = "void_heart"


func populate() -> void:
	steady_falls(ISLES)
	EventBus.world_flag_changed.connect(_on_flag)


## True when the Rift Gate will open: both keys are in the quest bag.
static func gate_ready() -> bool:
	for item in GATE_ITEMS:
		if not GameState.has_quest_item(item):
			return false
	return true


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The frame overhead goes slack, anchor by anchor. The tear in the crater's heart closes like an eye, and for the first time the isles fall still.",
		Color(0.9, 0.55, 1.0))
