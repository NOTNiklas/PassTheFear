extends HeartArea
## The Cradle of Ash (FP-14f): the Marrow Vaults' deepest hall, where the god's first creatures were born, level 34.
## Sinew pods split by glowing slits stand along a ring of strata walls; a great primeval skull lies over the north of
## the floor. Hesk the Ribkeeper (mini-boss, 2 phases: cleave, slam, leap; then heart-vein pools under the player,
## three marrow crawlers and a 7-shard volley of bone) keeps the Hearthbound's Marrow Seal in the middle. Engaging
## seals the hall; the defeat sets `hesk_defeated`, leaves the Marrow Seal (`marrow_seal`, the Heart Gate's second key)
## and opens the portal home to Hearthdeep.
## Authored in scenes/world/cradle_of_ash.tscn, composed by tools/layout/areas/cradle_of_ash.gd.
## documentation/gameplay/REGION_HEART_BENEATH.md §4.5, §14

const DEFEAT_FLAG := "hesk_defeated"
const ITEM := "marrow_seal"
## The hall (screen metres), shared with the layout.
const HALL := Vector2(0, 38)
const RING_R := 18.0


func _init() -> void:
	area_id = "cradle_of_ash"


func populate() -> void:
	EventBus.world_flag_changed.connect(_on_flag)


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The pods along the walls go dark one by one. Whatever was growing in them will not be born now. In the ash where Hesk fell lies a disc of gilt bone: the Marrow Seal.",
		Color(1.0, 0.88, 0.65))
