extends RegionComposition
## FP-10f: shared helpers for the Sunken Crown's walled dungeons (the Tide Archive, the Pearl Vaults).
## Rooms and corridors are screen rectangles walled with `Sunk_Wall` pieces (6 m) whose rune frieze faces
## inward (+Z), the way the Hollow Root walls its chambers with `Root_Wall`.

const WALL_STEP := 6.0  # the Sunk_Wall collider width
const WALL_DEPTH := 0.6  # half its depth: walls stand just outside the room's edge
const DOOR := 7.0  # corridor and doorway width (a VAULT door frame is 7.2 m)
## Brazier fire and treasure glints (the warm accents against the sea-cold stone).
const GOLD := Color(1.0, 0.72, 0.32)


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


## Sunk_Wall pieces along the screen segment a → b, their frieze facing the screen direction `inward`.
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
		c.prop("Sunk_Wall", S(p.x, p.y), yaw, maxf(scl, 0.9) * 1.02, {"fade": true})


## A walled room: `r` = [centre, size] in screen metres. `gaps`: side ("S", "N", "W", "E") → offsets of
## DOOR-wide openings along that side from its middle. `skip`: sides left unwalled (shared with a
## neighbour). Columns stand in the corners to hide the wall joints.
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
			var corner := S(cen.x + sx * (half.x + 0.2), cen.y + sy * (half.y + 0.2))
			c.prop("Sunk_Column", corner, c.rng.randf() * 360.0, 0.85, {"fade": true})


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


## A warm brazier with its fire light (`lit` = a dynamic light; keep to the area's twelve).
func brazier(at: Vector2, lit: bool = true) -> void:
	c.prop("Brazier", S(at.x, at.y), c.rng.randf() * 360.0, 1.1, {"r": 0.5, "h": 1.5})
	if lit:
		c.light(S(at.x, at.y) + Vector3(0, 1.7, 0), 2.6, 9.5, GOLD, true)
	c.occupy(S(at.x, at.y), 1.4)


## A treasure heap (`Sunk_Treasure`), optionally with a low gold glint light.
func treasure(at: Vector2, yaw: float, scl: float = 1.0, glint: bool = false) -> void:
	c.prop("Sunk_Treasure", S(at.x, at.y), yaw, scl)
	if glint:
		c.light(S(at.x, at.y) + Vector3(0, 1.2, 0), 2.2, 7.0, GOLD, false)
	c.occupy(S(at.x, at.y), 1.6 * scl)


## Wall-free dressing inside a screen rectangle (coral, kelp, shells, fallen drums).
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
