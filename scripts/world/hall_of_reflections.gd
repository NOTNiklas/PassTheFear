extends AreaBase
## The Hall of Reflections (FP-12f): a round hall of tall mirrors below the Mirror Galleries, level 24. Selvane,
## the Mirrored Duke (2 phases: cleave, slam, leap; then three Mirror Shade echoes and stilled time under the
## player) waits in the middle. Engaging seals the hall; the defeat sets `selvane_defeated`, leaves the Silvered Eye
## (`silvered_eye`, the Archive Gate's second key) and opens the portal home to Lampwick Gate.
## Authored in scenes/world/hall_of_reflections.tscn, composed by tools/layout/areas/hall_of_reflections.gd.
## documentation/gameplay/REGION_CITY_OF_ECHOES.md §4.5

const DEFEAT_FLAG := "selvane_defeated"
const ITEM := "silvered_eye"
## Selvane's look: silvered and a little see-through, like a reflection that stepped out of its glass.
const SILVER := Color(1.2, 1.28, 1.45)
const SILVER_ALPHA := 0.72


func _init() -> void:
	area_id = "hall_of_reflections"


func populate() -> void:
	for b in layout_result.get("bosses", []):
		var e := b as Enemy
		if e != null and e.visual != null:
			e.visual.set_ghost(SILVER, SILVER_ALPHA)
	EventBus.world_flag_changed.connect(_on_flag)


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("Every mirror in the hall cracks at once. In the Duke's shards one lens still looks back at you: the Silvered Eye.",
		Color(0.85, 0.9, 1.0))
