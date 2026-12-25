extends "res://tools/layout/forge_dungeon.gd"
## FP-13f: shared helpers for the Rift's walled interiors (the Inverted Spire, the Bound Orbit). Rooms and corridors
## come from forge_dungeon.gd, walled with broken cliff faces of void rock (`Rift_Wall`, 6 m, camera fade) and
## ruined columns at the joints. The floor is the Meridian Stair's old flagstone over the star-field of the abyss;
## crumbling slabs (FP-13a `crumble`) open holes in the floors, gravity wells hang in the stairwells.


## The yaw that lines a rectangle's local X up with screen right (S(1, 0) = (0.707, 0, -0.707)).
const SLAB_YAW := 45.0


func _init() -> void:
	wall_piece = "Rift_Wall"
	corner_piece = "Rift_Column_Ruin"


## A gravity well (FP-13a) on a ring of floating stones at screen `q`; `off_flag` ("" = never) collapses it.
func well(name: String, q: Vector2, diameter: float, flow: float = 2.0, off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Rift_Gravity_Well", p, c.rng.randf() * 360.0, minf(diameter / 5.0, 1.6), {"none": true}, 0.0)
	c.occupy(p, diameter * 0.5 + 0.5)
	return c.marker(LayoutHazard.new(), "Hazard_" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "gravity_well", "flow": flow, "off_flag": off_flag}) as LayoutHazard


## A crumbling slab (FP-13a `crumble`) at screen `q`, `size` screen metres (across, up), on a `period` s beat
## starting `phase` s in; dressed with a fractured platform. Keeps dressing off it.
func slab(q: Vector2, size: Vector2, period: float = 5.0, phase: float = 0.0, open_time: float = 2.4) -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Rift_Platform_Fractured", p, c.rng.randf() * 360.0, minf(size.x, size.y) / 4.6, {"none": true}, 0.0)
	c.occupy(p, maxf(size.x, size.y) * 0.75)
	return c.marker(LayoutHazard.new(), "Hazard_Crumble", p, SLAB_YAW, {"circle": false, "size": size,
		"kind": "crumble", "period": period, "phase": phase, "open_time": open_time}) as LayoutHazard


## A crystal cluster or spire with an optional light of `color` over it.
func crystal(q: Vector2, spire: bool = false, scl: float = 1.0, color: Color = Color.BLACK) -> void:
	var p := S(q.x, q.y)
	c.prop("Rift_Crystal_Spire" if spire else "Rift_Crystal_Cluster", p, c.rng.randf() * 360.0, scl)
	c.occupy(p, 1.4)
	if color != Color.BLACK:
		c.light(p + Vector3(0, 2.4, 0), 1.2, 8.0, color, false)
