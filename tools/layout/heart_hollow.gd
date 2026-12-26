extends RegionComposition
## FP-14d/e: shared helpers for the hollows of Region VII (Hearthdeep, the Ribwall Descent, the Unmade Shallows;
## FP-14f/g may use them too). An area is a cavern under the world: one flat floor of primeval stone (`heart_fossil`,
## `heart_ashvein`, the base ground), closed by a ring of strata cliffs (`Heart_Wall`, camera fade) with boulders in
## the corners, cut open where a road leaves for a portal. Out beyond the cliffs, more cliffs and ribs stand in the dark
## without colliders, so the walls read deep from the game camera.
##
## The god's body is laid over the floor: heart veins on vein roots (`Heart_Vein_Root`), inversions on their stone
## rings (`Heart_Inversion`), and the Hearthbound's vein clamps (the FP-14c clamp switch) that put them out.

## Cliff pieces every WALL_STEP metres along a cavern edge (Heart_Wall is 6 m long), pushed WALL_OUT metres out.
const WALL_STEP := 5.2
const WALL_OUT := 0.9
## The Heart_Vein_Root and Heart_Inversion dressing at scale 1 (diameter, metres).
const VEIN_ROOT := 5.0
const INVERSION_RING := 4.4

## Openings in the cavern walls: [screen point, radius].
var openings: Array = []
## How many wall pieces cavern() placed.
var wall_pieces := 0


## A road out of the cavern: no wall within `radius` metres of screen point `q`.
func opening(q: Vector2, radius: float) -> void:
	openings.append([q, radius])


func _open(p: Vector2) -> bool:
	for o in openings:
		if p.distance_to(o[0]) < float(o[1]):
			return true
	return false


## The cavern wall round the closed screen polygon `pts` (the walkable edge): Heart_Wall cliffs along every edge,
## pushed outward from the polygon's centre, a boulder (Heart_Rock) on every corner; none inside an opening.
## FP-14g: `pieces` maps an edge index (edge i runs from pts[i] to pts[i + 1]) to another wall piece (the Heart
## Chamber's `Heart_Chamber_Wall`); those edges get no corner boulder.
func cavern(pts: Array, pieces: Dictionary = {}) -> void:
	c.begin("Cavern")
	var ctr := Vector2.ZERO
	for p in pts:
		ctr += p
	ctr /= float(pts.size())
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var nrm := (b - a).normalized().orthogonal()
		if nrm.dot((a + b) * 0.5 - ctr) < 0.0:
			nrm = -nrm
		var n := maxi(1, int(ceil(a.distance_to(b) / WALL_STEP)))
		for k in n:
			var q := a.lerp(b, (float(k) + 0.5) / float(n)) + nrm * (WALL_OUT + c.rng.randf_range(-0.3, 0.3))
			if _open(q):
				continue
			var w := S(b.x - a.x, b.y - a.y)
			var yaw := rad_to_deg(atan2(-w.z, w.x)) + c.rng.randf_range(-6.0, 6.0) + (180.0 if c.rng.randf() < 0.5 else 0.0)
			c.prop(str(pieces.get(i, "Heart_Wall")), S(q.x, q.y), yaw, c.rng.randf_range(0.95, 1.15), {"fade": true}, 0.0)
			wall_pieces += 1
		var corner := a + (a - ctr).normalized() * 1.2
		if not _open(corner) and not pieces.has(i):
			c.prop("Heart_Rock", S(corner.x, corner.y), c.rng.randf() * 360.0, c.rng.randf_range(1.1, 1.4), {}, 0.0)


## A road out through an opening at screen `q` (on the cavern edge) into a short niche that runs `outward`: a cliff on
## each side and one across its far end, so the road ends at the portal and nobody walks off into the dark.
func exit_niche(q: Vector2, outward: Vector2, half: float = 3.4, depth: float = 6.0) -> void:
	c.begin("Niche")
	var o := outward.normalized()
	var t := o.orthogonal()
	for s in [-1.0, 1.0]:
		var p: Vector2 = q + t * s * (half + 0.9) + o * (depth * 0.5)
		var w := S(o.x, o.y)
		c.prop("Heart_Wall", S(p.x, p.y), rad_to_deg(atan2(-w.z, w.x)), depth / 6.0 + 0.1, {"fade": true}, 0.0)
	var back: Vector2 = q + o * (depth + 0.9)
	var w2 := S(t.x, t.y)
	c.prop("Heart_Wall", S(back.x, back.y), rad_to_deg(atan2(-w2.z, w2.x)), (half * 2.0 + 2.0) / 6.0, {"fade": true}, 0.0)


## Visual depth beyond the walls (no colliders): cliffs, ribs and pillars standing in the dark at screen `points`.
func beyond(points: Array) -> void:
	c.begin("Beyond")
	for v in points:
		var p: Vector2 = v
		var piece: String = ["Heart_Wall", "Heart_Wall", "Heart_Rib", "Heart_Vein_Pillar", "Heart_Rock"][c.rng.randi() % 5]
		c.prop(piece, S(p.x, p.y), c.rng.randf() * 360.0, c.rng.randf_range(1.2, 1.7), {"none": true}, 0.0)


## A heart vein (FP-14a) on a knot of vein roots: beats every `period` s (`phase` offsets it); `off_flag` ("" = never)
## clamps it dark for good.
func vein(name: String, q: Vector2, diameter: float, period: float = 4.0, phase: float = 0.0,
		off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Heart_Vein_Root", p, c.rng.randf() * 360.0, diameter / VEIN_ROOT, {"none": true}, 0.0)
	return c.marker(LayoutHazard.new(), "Hazard_Vein" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "heart_vein", "period": period, "phase": phase, "off_flag": off_flag}) as LayoutHazard


## An inversion (FP-14a) in its ring of standing stones: folds every `period` s (`phase` offsets it); `off_flag`
## closes it for good.
func inversion(name: String, q: Vector2, diameter: float, period: float = 5.0, phase: float = 0.0,
		off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Heart_Inversion", p, c.rng.randf() * 360.0, diameter / INVERSION_RING, {"none": true}, 0.0)
	return c.marker(LayoutHazard.new(), "Hazard_Fold" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "inversion", "period": period, "phase": phase, "off_flag": off_flag}) as LayoutHazard


## A Hearthbound vein clamp (the FP-14c clamp switch) at screen `q`, facing screen point `to`.
func clamp_switch(q: Vector2, to: Vector2, flag: String, label: String, text: String, extra: Dictionary = {}) -> LayoutPoint:
	var p := S(q.x, q.y)
	var values := {"style": LayoutPoint.SwitchStyle.CLAMP, "flag": flag, "label": label, "text": text}
	values.merge(extra, true)
	var sw := c.point(LayoutPoint.Kind.SWITCH, p, LayoutComposer.face(p, S(to.x, to.y)), values)
	c.occupy(p, 2.2)
	return sw


## A row of rib-cage passages from screen `a` to `b` (Heart_Ribcage, the path runs through them).
func rib_passage(a: Vector2, b: Vector2, count: int) -> void:
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(d.x, d.z))
	for k in count:
		var q := a.lerp(b, (float(k) + 0.5) / float(count))
		c.prop("Heart_Ribcage", S(q.x, q.y), yaw + c.rng.randf_range(-4.0, 4.0), c.rng.randf_range(1.0, 1.1), {}, 0.0)


## Typed enemy list for LayoutComposer.pack / wave.
static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out
