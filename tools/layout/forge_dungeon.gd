extends RegionComposition
## FP-11f/g: shared helpers for the Ember Waste's walled interiors (the Underforge, the Crucible Deep, the Sun
## Temple). Rooms and corridors are screen rectangles walled with `Waste_Temple_Wall` pieces (6 m) whose
## sun-glyph frieze faces inward (+Z), as sunken_dungeon.gd walls the Sunken Crown's vaults. Cool basalt
## columns hide the wall joints at the corners; forge fire (vents, lava, furnaces) gives the warm light.

const WALL_STEP := 6.0  # the Waste_Temple_Wall collider width
const WALL_DEPTH := 0.6  # half its depth: walls stand just outside the room's edge
const DOOR := 7.0  # corridor and doorway width (the sun gate's passage is 5 m between 7.2 m pylons)
## The vent hazard's diameter: the Waste_Heat_Vent collar is 2.4 m across.
const VENT_SIZE := 2.5
## White-hot forge light (the crucible, the furnace mouths) against the orange FORGEFIRE.
const WHITEHOT := Color(1.0, 0.78, 0.5)
## Cool fill: the blue-grey glow of cooling basalt and the deep shafts (the contrast to the fire).
const COOLGLOW := Color(0.45, 0.6, 0.85)

var wall_piece := "Waste_Temple_Wall"
var corner_piece := "Waste_Basalt_Columns"


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


## Wall pieces along the screen segment a → b, their frieze facing the screen direction `inward`.
func wall(a: Vector2, b: Vector2, inward: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var n := maxi(1, int(ceil(length / WALL_STEP - 0.05)))
	var d := S(b.x - a.x, b.y - a.y).normalized()
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var inw := S(inward.x, inward.y).normalized()
	var front := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	if front.dot(inw) < 0.0:
		yaw += 180.0
	var scl := length / (float(n) * WALL_STEP)
	for i in n:
		var p := a.lerp(b, (float(i) + 0.5) / float(n)) - inward.normalized() * WALL_DEPTH
		c.prop(wall_piece, S(p.x, p.y), yaw, maxf(scl, 0.9) * 1.02, {"fade": true})


## A walled room: `r` = [centre, size] in screen metres. `gaps`: side ("S", "N", "W", "E") → offsets of
## DOOR-wide openings along that side from its middle. `skip`: sides left unwalled.
func room(r: Array, gaps: Dictionary = {}, skip: Array = []) -> void:
	var cen: Vector2 = r[0]
	var half: Vector2 = r[1] * 0.5
	var sides := {
		"S": [Vector2(cen.x - half.x, cen.y - half.y), Vector2(cen.x + half.x, cen.y - half.y), Vector2(0, 1)],
		"N": [Vector2(cen.x - half.x, cen.y + half.y), Vector2(cen.x + half.x, cen.y + half.y), Vector2(0, -1)],
		"W": [Vector2(cen.x - half.x, cen.y - half.y), Vector2(cen.x - half.x, cen.y + half.y), Vector2(1, 0)],
		"E": [Vector2(cen.x + half.x, cen.y - half.y), Vector2(cen.x + half.x, cen.y + half.y), Vector2(-1, 0)],
	}
	for side: String in sides:
		if skip.has(side):
			continue
		var a: Vector2 = sides[side][0]
		var b: Vector2 = sides[side][1]
		var inward: Vector2 = sides[side][2]
		var along := (b - a).normalized()
		var cuts: Array = []
		for off in gaps.get(side, []):
			var mid := (a + b) * 0.5 + along * float(off)
			cuts.append([mid - along * DOOR * 0.5, mid + along * DOOR * 0.5])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] - a).length() < (q[0] - a).length())
		var from := a
		for cut in cuts:
			wall(from, cut[0], inward)
			from = cut[1]
		wall(from, b, inward)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := S(cen.x + sx * (half.x + 0.3), cen.y + sy * (half.y + 0.3))
			c.prop(corner_piece, corner, c.rng.randf() * 360.0, 0.9, {"fade": true})


## A straight corridor, DOOR wide, walled on both sides; keeps its floor free of dressing.
func corridor(a: Vector2, b: Vector2) -> void:
	var along := (b - a).normalized()
	var side := Vector2(-along.y, along.x)
	var h := DOOR * 0.5
	wall(a + side * h, b + side * h, -side)
	wall(a - side * h, b - side * h, side)
	for k in 6:
		var q := a.lerp(b, float(k) / 5.0)
		c.occupy(S(q.x, q.y), 2.6)


## A heat vent: the Waste_Heat_Vent grate with its hazard (`period` s beat, `phase` offset, `off_flag`).
func vent(at: Vector2, period: float, phase: float, off_flag: String = "") -> void:
	var p := S(at.x, at.y)
	c.prop("Waste_Heat_Vent", p, c.rng.randf() * 360.0, 1.0, {"none": true})
	c.marker(LayoutHazard.new(), "Hazard_Vent", p, 0.0, {"circle": true, "size": Vector2(VENT_SIZE, VENT_SIZE),
		"kind": "heat_vent", "period": period, "phase": phase, "off_flag": off_flag})
	c.occupy(p, 1.6)


## A lava channel (6 m per piece along the screen segment a → b) with a burn hazard over its length, crust
## ground under it and, if `lit`, one forge light at its middle.
func lava(a: Vector2, b: Vector2, lit: bool = true) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, int(round(length / 6.0)))
	var d := S(b.x - a.x, b.y - a.y).normalized()
	var yaw := rad_to_deg(atan2(-d.z, d.x))  # the channel runs along its +X
	var scl := length / (float(n) * 6.0)
	for i in n:
		var p := a.lerp(b, (float(i) + 0.5) / float(n))
		c.prop("Waste_Lava_Channel", S(p.x, p.y), yaw, scl, {"none": true})
	var mid := (a + b) * 0.5
	c.marker(LayoutHazard.new(), "Hazard_Lava", S(mid.x, mid.y), yaw, {"circle": false,
		"size": Vector2(length, 2.0), "kind": "burn"})
	c.path("lava_crust", S(a.x, a.y), S(b.x, b.y), 4.2, 3, 0.8)
	if lit:
		c.light(S(mid.x, mid.y) + Vector3(0, 1.2, 0), 1.6, maxf(8.0, length * 0.6), FORGEFIRE)
	for k in n + 1:
		var q := a.lerp(b, float(k) / float(n))
		c.occupy(S(q.x, q.y), 2.2)


## A furnace against a wall (the Concord's forges, still burning), optionally with its light.
func furnace(at: Vector2, yaw: float, lit: bool = true) -> void:
	c.prop("Waste_Forge_Furnace", S(at.x, at.y), yaw, 1.0)
	if lit:
		c.light(S(at.x, at.y) + Vector3(0, 1.4, 0), 2.0, 8.0, FORGEFIRE)
	c.occupy(S(at.x, at.y), 2.0)


## Wall-free dressing inside a screen rectangle.
func scatter_in(names: Array, count: int, r: Rect2, min_d: float, col: Dictionary = {"none": true}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(names[c.rng.randi() % names.size()], p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.15), col, 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


## The inner rectangle of a room (screen), `inset` metres in from its walls.
static func inner(r: Array, inset: float = 2.0) -> Rect2:
	var cen: Vector2 = r[0]
	var size: Vector2 = r[1]
	return Rect2(cen - size * 0.5 + Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
