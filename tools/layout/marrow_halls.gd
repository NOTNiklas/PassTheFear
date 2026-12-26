extends "res://tools/layout/forge_dungeon.gd"
## FP-14f: shared helpers for the Heart's walled interiors (the Marrow Vaults, the Cradle of Ash), as rift_halls.gd is
## for the Rift's. Rooms and corridors come from forge_dungeon.gd, walled with strata cliffs of primeval stone
## (`Heart_Wall`, 6 m, camera fade, a fossil rib caught in each) and boulders at the joints. The floor is fossil bed
## and ash-veined stone; the god's body is laid over it as in the open hollows (heart_hollow.gd): heart veins on vein
## roots, inversions in their rings of standing stones.

## The Heart_Vein_Root and Heart_Inversion dressing at scale 1 (diameter, metres), as heart_hollow.gd.
const VEIN_ROOT := 5.0
const INVERSION_RING := 4.4


func _init() -> void:
	wall_piece = "Heart_Wall"
	corner_piece = "Heart_Rock"


## A heart vein (FP-14a) on a knot of vein roots at screen `q`: beats every `period` s (`phase` offsets it); `off_flag`
## ("" = never) clamps it dark for good. Keeps dressing off it.
func vein(name: String, q: Vector2, diameter: float, period: float = 4.0, phase: float = 0.0,
		off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Heart_Vein_Root", p, c.rng.randf() * 360.0, diameter / VEIN_ROOT, {"none": true}, 0.0)
	c.occupy(p, diameter * 0.5 + 0.5)
	return c.marker(LayoutHazard.new(), "Hazard_Vein" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "heart_vein", "period": period, "phase": phase, "off_flag": off_flag}) as LayoutHazard


## An inversion (FP-14a) in its ring of standing stones at screen `q`: folds every `period` s (`phase` offsets it);
## `off_flag` closes it for good. Keeps dressing off it.
func inversion(name: String, q: Vector2, diameter: float, period: float = 5.0, phase: float = 0.0,
		off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Heart_Inversion", p, c.rng.randf() * 360.0, diameter / INVERSION_RING, {"none": true}, 0.0)
	c.occupy(p, diameter * 0.5 + 0.5)
	return c.marker(LayoutHazard.new(), "Hazard_Fold" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "inversion", "period": period, "phase": phase, "off_flag": off_flag}) as LayoutHazard


## A clutch of sinew pods (`Heart_Pod`) against a wall at screen `q`, optionally with an ember light.
func pod(q: Vector2, scl: float = 1.0, lit: bool = false) -> void:
	var p := S(q.x, q.y)
	c.prop("Heart_Pod", p, c.rng.randf() * 360.0, scl)
	c.occupy(p, 1.6 * scl)
	if lit:
		c.light(p + Vector3(0, 1.6, 0), 0.9, 6.0, HEARTGLOW, false)
