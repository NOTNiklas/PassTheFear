extends AreaBase
## The Crucible Deep (FP-11f): the Concord's great casting pit below the Underforge. Anvilheart, the Forge Tyrant
## (2 phases: cleave, slam, leap; then heat vents under the player and two Cinder Constructs) waits by the great
## anvil. Its defeat sets `anvilheart_defeated`, leaves the Heart Ingot (`heart_ingot`, the Sun Gate's second
## key) and opens the portal home to Emberrest.
## Authored in scenes/world/crucible_deep.tscn, composed by tools/layout/areas/crucible_deep.gd.
## documentation/gameplay/REGION_EMBER_WASTE.md §4.5

const DEFEAT_FLAG := "anvilheart_defeated"
const ITEM := "heart_ingot"


func _init() -> void:
	area_id = "crucible_deep"


func populate() -> void:
	EventBus.world_flag_changed.connect(_on_flag)


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The crucible's roar sinks to a mutter. In the slag where the Tyrant fell, the Heart Ingot glows white.",
		Color(1.0, 0.88, 0.65))
