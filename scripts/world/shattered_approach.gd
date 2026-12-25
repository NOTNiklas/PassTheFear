extends RiftArea
## The Shattered Approach (FP-13e): the Meridian spur in pieces, levels 26–27. Big islands of void rock joined by stone
## bridges, a crumbling causeway in the west, gravity wells on a bridge and among the packs, the first impossible arches.
## The Unmooring (REGION_THE_RIFT §3.4): when the player steps onto the great central island it tears loose (event
## `shattered_approach_unmooring`): two gravity wells open on it, its edge starts to crumble, and three waves of
## voidspawn, rift stalkers and void seers come over the bridges. Once they fall the island's anchor can be driven
## (`shattered_approach_anchor`): the wells collapse, the edge steadies and the reward chest appears.
## Exits: Meridian Watch (south), the Drifting Isles (east), the stair down to the Inverted Spire (north; FP-13f).
## Authored in scenes/world/shattered_approach.tscn, composed by tools/layout/areas/shattered_approach.gd.
## documentation/gameplay/REGION_THE_RIFT.md §4.2

const EVENT := "shattered_approach_unmooring"
const ANCHOR := "shattered_approach_anchor"
## Island centres (screen metres), shared with the layout: entry, west, east, central, west C, ledge, east D, north.
const ISLES: Array[Vector2] = [Vector2(0, -52), Vector2(-30, -30), Vector2(28, -30), Vector2(0, 0), Vector2(-38, 10),
	Vector2(-54, 28), Vector2(40, 16), Vector2(0, 44)]
const CENTRAL := Vector2(0, 0)
const CENTRAL_R := 17.0
## The Unmooring: two wells (screen angle, distance from the centre) and a ring of crumbling tiles inside the rim.
const WELLS: Array[Vector2] = [Vector2(135.0, 8.0), Vector2(315.0, 8.0)]
const WELL_SIZE := 6.0
const EDGE_TILES := 8
const EDGE_IN := 3.2
const EDGE_SIZE := 3.6
const EDGE_PERIOD := 5.0

var event: AreaEvent
var unmoored: Array[Hazard] = []

## FP-13h: the hidden ledge's chest holds one of Corwen's anchor links (S6); opening it sets this flag.
const LINK_FLAG := "shattered_approach_link"
const LINK_CHEST := Vector2(-55.0, 29.5)


func _init() -> void:
	area_id = "shattered_approach"


func populate() -> void:
	steady_falls(ISLES)
	link_chest(LINK_FLAG, LINK_CHEST)
	event = layout_result.get("events", {}).get(EVENT) as AreaEvent
	if event != null:
		event.wave_started.connect(_on_wave)
		if GameState.has_flag(EVENT) and not GameState.has_flag(ANCHOR):
			unmoor(true)  # won but never anchored: the island still tears at its moorings
	EventBus.world_flag_changed.connect(_on_flag)


func _on_wave(index: int) -> void:
	if index == 0:
		unmoor(false)


## The central island tears loose (once): two gravity wells open and its rim starts to crumble on staggered beats.
## Every piece collapses or steadies with the anchor's flag. `instant`: no ripple (rebuilt on entry).
func unmoor(instant: bool) -> void:
	if not unmoored.is_empty() or GameState.has_flag(ANCHOR):
		return
	var ctr := screen(CENTRAL)
	for w in WELLS:
		var a := deg_to_rad(w.x)
		var h := rift_hazard("gravity_well", ctr + screen(Vector2(cos(a), sin(a)) * w.y), WELL_SIZE, ANCHOR)
		h.name = "UnmooringWell"
		unmoored.append(h)
	for k in EDGE_TILES:
		var a2 := TAU * (float(k) + 0.5) / float(EDGE_TILES)
		var p := ctr + screen(Vector2(cos(a2), sin(a2)) * (CENTRAL_R - EDGE_IN))
		var t := rift_hazard("crumble", p, EDGE_SIZE, ANCHOR, ctr)
		t.name = "UnmooringEdge"
		t.period = EDGE_PERIOD
		t.phase = EDGE_PERIOD * float(k % 3) / 3.0
		t._crumble_t = t.period - fposmod(t.phase, t.period) + 1.5
		unmoored.append(t)
	if not instant:
		Sfx.play("slam", to_global(ctr), 0.0, 0.0)
		Vfx.ring(self, to_global(ctr) + Vector3(0, 0.2, 0), CENTRAL_R, AreaBase.RIFT_MAGENTA, 1.2)
		EventBus.message.emit("The island lurches. Its moorings tear, the ground at its edge begins to fall away, and things climb over the bridges.",
			Color(0.9, 0.6, 1.0))


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != ANCHOR or not is_inside_tree() or event == null:
		return
	var ch := chest(to_local(event.global_position) + screen(Vector2(0, -3.0)), event.rotation.y)
	Vfx.pillar(ch, ch.global_position, 3.0, AreaBase.RIFT_BLUE, 0.9)
	EventBus.message.emit("The anchor holds. The wells fold shut, the island's edge stops falling, and the deep gives back what the Rift took.",
		Color(0.6, 0.8, 1.0))
