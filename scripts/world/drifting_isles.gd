extends RiftArea
## The Drifting Isles (FP-13e): small islands drifting in a slow ring round a central isle, levels 27–28. Stone bridges
## and causeways of crumbling slabs (on alternating beats) join the ring; a bridge from the entry isle crosses to the
## centre. Three rift anchors (switches, FP-13c anchor style) stand on three ring isles
## (`drifting_isles_anchor_east/north/west`): each collapses the gravity well on its own isle and steadies the causeway
## beside it. With all three driven the isles are chained still (`drifting_isles_anchored`) and the three crushing wells
## round the central isle collapse. On the central isle waits Kessra the Unmoored (a named rare Rift Stalker with more
## life who leaves a gravity well wherever her leaps land); she drops the Lodestone.
## Exits: the Shattered Approach (south), the hanging ring on to the Void Heart (north; FP-13g).
## Authored in scenes/world/drifting_isles.tscn, composed by tools/layout/areas/drifting_isles.gd.
## documentation/gameplay/REGION_THE_RIFT.md §4.3

const ANCHORS: Array[String] = ["drifting_isles_anchor_east", "drifting_isles_anchor_north", "drifting_isles_anchor_west"]
const ANCHORED := "drifting_isles_anchored"
const KESSRA := "kessra"
const KESSRA_DEFEATED := "drifting_isles_kessra_defeated"
## Kessra: more life on top of her rarity; the well each leap leaves (diameter, seconds, pull).
const KESSRA_LIFE_MORE := 80.0
const LEAP_WELL := 5.0
const LEAP_WELL_TIME := 5.0
const LEAP_WELL_FLOW := 2.2
## Island centres (screen metres), shared with the layout: the centre, then the ring from the south (entry)
## counter-clockwise, then the hidden ledge.
const RING_R := 40.0
const RING_ANGLES: Array[float] = [270.0, 330.0, 30.0, 90.0, 150.0, 210.0]
const LEDGE := Vector2(-52.0, 30.0)

var kessra: Enemy
var leap_wells := 0
var _was_leaping := false

## FP-13h: the hidden ledge's chest holds one of Corwen's anchor links (S6); opening it sets this flag.
const LINK_FLAG := "drifting_isles_link"
const LINK_CHEST := Vector2(-53.0, 31.0)


func _init() -> void:
	area_id = "drifting_isles"


static func isle_centres() -> Array:
	var out: Array = [Vector2.ZERO]
	for a in RING_ANGLES:
		out.append(Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * RING_R)
	out.append(LEDGE)
	return out


func populate() -> void:
	steady_falls(isle_centres())
	link_chest(LINK_FLAG, LINK_CHEST)
	if driven_anchors() == ANCHORS.size() and not GameState.has_flag(ANCHORED):
		GameState.set_flag(ANCHORED)
	var list: Array = layout_result.get("encounters", {}).get(KESSRA, [])
	if not list.is_empty():
		arm_kessra(list[0] as Enemy)
	EventBus.world_flag_changed.connect(_on_flag)


static func driven_anchors() -> int:
	var n := 0
	for f in ANCHORS:
		if GameState.has_flag(f):
			n += 1
	return n


## Kessra's extra life, and her leaps watched so that each landing leaves a gravity well.
func arm_kessra(e: Enemy) -> void:
	if e == null or e.combatant == null:
		return
	kessra = e
	e.combatant.stats.set_more("kessra", {"life": KESSRA_LIFE_MORE})
	e.combatant.reset_full()


func _physics_process(_delta: float) -> void:
	if kessra == null or not is_instance_valid(kessra) or kessra.combatant == null or kessra.combatant.dead:
		return
	var b := kessra.brain as KnightBrain
	var leaping := b != null and b.mode == "charging"
	if _was_leaping and not leaping:
		leap_landed()
	_was_leaping = leaping


## Where Kessra lands, space folds in: a short-lived gravity well at her feet.
func leap_landed() -> Hazard:
	if kessra == null or not is_instance_valid(kessra):
		return null
	var h := hazard(to_local(kessra.global_position), Vector2.ONE * LEAP_WELL, true, "", 0.0, "gravity_well", LEAP_WELL_FLOW)
	h.name = "KessraWell"
	h.lifetime = LEAP_WELL_TIME
	leap_wells += 1
	Vfx.flash(self, kessra.global_position + Vector3(0, 0.8, 0), LEAP_WELL * 0.5, Color(0.8, 0.3, 1.0, 0.7), 0.4)
	return h


func _on_flag(flag: String, on: bool) -> void:
	if not on or not ANCHORS.has(flag) or not is_inside_tree():
		return
	var n := driven_anchors()
	if n == ANCHORS.size():
		if not GameState.has_flag(ANCHORED):
			GameState.set_flag(ANCHORED)
		EventBus.message.emit("The third anchor bites. The isles shudder to a stop in their ring, and round the central isle the wells fold shut.",
			Color(0.6, 0.8, 1.0))
	else:
		EventBus.message.emit("Rift anchors driven: %d / %d" % [n, ANCHORS.size()], Color(0.6, 0.8, 1.0))
