extends HeartArea
## The Heart Chamber (FP-14g): the hollow round the god's heart, level 35, the end of Region VII and of the campaign.
## From the Unmade Shallows' east road a way of warm, soft stone (the waypoint; two packs; a vigil stone) leads to the
## Heart Gate (FP-14c HEART on Heart_Gate), which parts only to the Ember Caul (Ysolt's) and the Marrow Seal (Hesk's)
## together. Beyond it, in a ring of sinew-grown chamber wall, the god's heart (`Heart_Core`) beats at the north rim,
## and Kaerunis, Firstborn of the Ash, waits in the middle: four phases (REGION_HEART_BENEATH §4.6):
##   1. cleaves and slams, a 7-ember volley at range;
##   2. two vein hounds, heart-vein pools under the player, rifts, a leap at range;
##   3. the Heartwall (`edge_kind` "heart_vein": the rim beats in three turns and throws the player inward), inversion
##      pools, three marrow crawlers, the heart's nova;
##   4. the Unbeing (`edge_kind` "crumble", the Rift's: the floor falls away into the dark under the world in turns),
##      faster vein pools, a 13-ember volley, a faster nova.
## Engaging seals the gate; the defeat sets `kaerunis_defeated` and opens the portal home to Hearthdeep.
##
## EPILOGUE HOOK (FP-15/FP-16): the campaign ends here. `campaign_ended` is emitted once when Kaerunis falls (and again
## on entry while `kaerunis_defeated` is set), and `open_epilogue()` raises a second portal beside the way home, at
## EPILOGUE_POINT. With EPILOGUE_AREA empty (as built) nothing more happens; FP-15/16 set EPILOGUE_AREA to the epilogue
## or endgame entry (an id in SceneRouter.AREAS), or connect to `campaign_ended` and call `open_epilogue()` themselves.
## Authored in scenes/world/heart_chamber.tscn, composed by tools/layout/areas/heart_chamber.gd.
## documentation/gameplay/REGION_HEART_BENEATH.md §4.6, §14

signal campaign_ended

const GATE_ITEMS: Array[String] = ["ember_caul", "marrow_seal"]
const DEFEAT_FLAG := "kaerunis_defeated"
## The entry, the approach and the chamber (screen metres), shared with the layout; the chamber's walkable radius.
const ENTRY := Vector2(0, -48)
const APPROACH := Vector2(0, -24)
const CHAMBER := Vector2(0, 16)
const CHAMBER_R := 22.0
## Road points (screen) the approach's veins throw the player along.
const ROADS: Array[Vector2] = [Vector2(0, -50), Vector2(0, -40), Vector2(0, -30), Vector2(0, -18), Vector2(0, -10)]
## FP-15/16: the epilogue or endgame entry ("" = none yet), its spawn and label, and where its portal opens (screen).
const EPILOGUE_AREA := ""
const EPILOGUE_SPAWN := "default"
const EPILOGUE_LABEL := "Go on, beyond the heart"
const EPILOGUE_POINT := Vector2(6, 7)

var epilogue: Interactable


func _init() -> void:
	area_id = "heart_chamber"


func populate() -> void:
	aim_beats(ROADS)
	EventBus.world_flag_changed.connect(_on_flag)
	if GameState.has_flag(DEFEAT_FLAG):
		_end_campaign.call_deferred()


## True when the Heart Gate will part: both keys are in the quest bag.
static func gate_ready() -> bool:
	for item in GATE_ITEMS:
		if not GameState.has_quest_item(item):
			return false
	return true


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree():
		return
	EventBus.message.emit("The heart's last beat goes out through the stone like a long breath. The veins in the chamber walls go dark one by one, and far above, the world settles, the way a sleeper does who will not wake.",
		Color(1.0, 0.6, 0.4))
	_end_campaign()


## The epilogue hook: tells FP-15/16 the campaign has ended and opens their portal if one is set.
func _end_campaign() -> void:
	if not is_inside_tree():
		return
	campaign_ended.emit()
	if EPILOGUE_AREA != "" and SceneRouter.AREAS.has(EPILOGUE_AREA):
		open_epilogue(EPILOGUE_AREA, EPILOGUE_SPAWN, EPILOGUE_LABEL)


## Raises the portal on to the epilogue or endgame (once) at EPILOGUE_POINT; returns it.
func open_epilogue(target: String, spawn: String = "default", label: String = EPILOGUE_LABEL) -> Interactable:
	if epilogue != null and is_instance_valid(epilogue):
		return epilogue
	epilogue = portal(screen(EPILOGUE_POINT), target, label, spawn)
	return epilogue
