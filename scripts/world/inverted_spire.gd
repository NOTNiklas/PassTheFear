extends RiftArea
## The Inverted Spire (FP-13f): the Meridian Stair's tower, hanging head-down under the Shattered Approach's north isle,
## level 28. The stair from the isle turns over in the air and goes on down into the tower: five floors of broken void
## rock and old flagstone, one under the other, joined by stairwells. Crumbling slabs open holes in the floors (a fall
## drops the player back on the floor's solid side, towards its middle), gravity wells hang in the stairwells. Shard
## sentinels, void seers and rift weavers keep it. A crumbling side passage off the Upturned Nave leads to the hidden
## ledge (S6) with a chest. At the bottom (north) the orrery stair goes on down to the Bound Orbit.
## Authored in scenes/world/inverted_spire.tscn, composed by tools/layout/areas/inverted_spire.gd.
## documentation/gameplay/REGION_THE_RIFT.md §4.4

## The rooms (screen centre, size), shared with the layout: the stair foot (entry), the Upturned Nave, the hidden
## ledge, the Stairwell Hall, the Orrery Stair.
const ROOMS: Array = [
	[Vector2(0, 0), Vector2(22, 16)],
	[Vector2(0, 30), Vector2(34, 26)],
	[Vector2(-31, 30), Vector2(12, 12)],
	[Vector2(0, 66), Vector2(32, 28)],
	[Vector2(0, 99), Vector2(26, 20)],
]
enum { FOOT, NAVE, LEDGE, STAIRWELL, ORRERY_STAIR }

## FP-13h: the hidden ledge's chest holds one of Corwen's anchor links (S6); opening it sets this flag.
const LINK_FLAG := "inverted_spire_link"
const LINK_CHEST := Vector2(-33.5, 31.5)


func _init() -> void:
	area_id = "inverted_spire"


static func room_centres() -> Array:
	var out: Array = []
	for r in ROOMS:
		out.append(r[0])
	return out


func populate() -> void:
	steady_falls(room_centres())
	link_chest(LINK_FLAG, LINK_CHEST)
