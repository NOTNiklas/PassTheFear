extends AreaBase
## The Great Archive (FP-12g): the Recorders' domed archive under the broken roof, level 25, the end of Region V.
## The archive road climbs from the Stopped Quarter between ring after ring of shelves to the Archive Gate
## (FP-12c ARCHIVE on Echo_Arch), which opens only to the Hour Key (Bellwarden Ossory's) and the Silvered Eye
## (Selvane's) together. On the reading floor under the dome waits the Nameless Archivist (3 phases: torn-page
## volleys; echoes of the Archive's wardens and stilled time under the player; Mirror Shade echoes, "the Archive
## forgets" nova and the still margin, a ring of stilled time at the floor's edge). Engaging seals the floor; the
## defeat sets `nameless_archivist_defeated` and opens the portal home to Lampwick Gate.
## Authored in scenes/world/great_archive.tscn, composed by tools/layout/areas/great_archive.gd.
## documentation/gameplay/REGION_CITY_OF_ECHOES.md §4.6

const GATE_ITEMS: Array[String] = ["hour_key", "silvered_eye"]
const DEFEAT_FLAG := "nameless_archivist_defeated"
## The Archivist's look: pale violet ink, half there – a memory of a person who wrote themselves out.
const INK := Color(0.72, 0.6, 1.0)
const INK_ALPHA := 0.7


func _init() -> void:
	area_id = "great_archive"


func populate() -> void:
	for b in layout_result.get("bosses", []):
		var e := b as Enemy
		if e != null and e.visual != null:
			e.visual.set_ghost(INK, INK_ALPHA)
	EventBus.world_flag_changed.connect(_on_flag)


## True when the Archive Gate will open: both keys are in the quest bag.
static func gate_ready() -> bool:
	for item in GATE_ITEMS:
		if not GameState.has_quest_item(item):
			return false
	return true


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The dome's dust falls at last. Somewhere in the stacks a book closes, and the city outside is quiet.",
		Color(0.85, 0.78, 1.0))
