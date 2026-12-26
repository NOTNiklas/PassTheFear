extends HeartArea
## The Marrow Vaults (FP-14f): halls hollowed out of a fossil spine under the Ribwall Descent's great skull, level 33.
## Strata walls with fossil bone caught in them, heart veins in the floors and across the stairs between the halls,
## inversions in the junction. Rib wardens, ash clots and inverted cantors keep it, with marrow crawlers and hounds.
## Five halls, one under the other (screen north = deeper): the skull stair's foot (waypoint, shrine), the Spine Hall
## (four veins under a fossil spine, a side passage west through a fold to the hidden ledge (S7) and its chest), the
## Junction (three inversions round a vein), and the Marrow Stair down to the Cradle of Ash.
## Authored in scenes/world/marrow_vaults.tscn, composed by tools/layout/areas/marrow_vaults.gd.
## documentation/gameplay/REGION_HEART_BENEATH.md §4.4, §14

## The halls (screen centre, size), shared with the layout: the skull stair's foot (entry), the Spine Hall, the hidden
## ledge, the Junction, the Marrow Stair.
const ROOMS: Array = [
	[Vector2(0, 0), Vector2(22, 16)],
	[Vector2(0, 30), Vector2(34, 26)],
	[Vector2(-31, 30), Vector2(12, 12)],
	[Vector2(0, 66), Vector2(32, 28)],
	[Vector2(0, 99), Vector2(26, 20)],
]
enum { FOOT, SPINE_HALL, LEDGE, JUNCTION, MARROW_STAIR }
## Road points (screen) the layout's veins throw the player along: the corridors' axis between the halls, and the
## halls' middles. A beat never throws the player into a wall.
const ROADS: Array[Vector2] = [Vector2(0, -4), Vector2(0, 8), Vector2(0, 14), Vector2(0, 30), Vector2(0, 46),
	Vector2(0, 52), Vector2(0, 66), Vector2(0, 82), Vector2(0, 89), Vector2(0, 99)]

## FP-14h: the hidden ledge's chest (S7) is at this screen point.
const LEDGE_CHEST := Vector2(-33.5, 31.5)


func _init() -> void:
	area_id = "marrow_vaults"


func populate() -> void:
	aim_beats(ROADS)
