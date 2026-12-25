extends RegionComposition
## FP-13d/e: shared helpers for the Rift's floating islands (Meridian Watch, the Shattered Approach, the Drifting
## Isles; FP-13f/g may use them too). An area is a few round islands of void rock on the star-field of the abyss
## (`rift_abyss`, the base ground), joined by stone bridges (`Rift_Bridge`) and causeways of crumbling slabs.
##
## The walkable ground of an area is one flat box, so the void is held off by colliders: every island's rim gets a
## ring of low box colliders dressed with floating debris, void rocks and crystals (`build_rims`), cut open where a
## bridge, causeway or road leaves it (`gap`). A bridge's parapets close its sides; a causeway gets low walls of
## debris along both sides. A rim arc can be a cliff instead (`cliff`): Rift_Wall pieces with camera fade, for the
## mountain side of Meridian Watch.
##
## Islands are drawn as three overlapping squares of ground turned 0°, 30° and 60° with noisy edges (a twelve-sided,
## frayed disc), a shade wider than the rim so the rocks stand on rock.

## Rim colliders: sampled every RIM_STEP metres round the edge, merged into boxes of at most RIM_CHUNK metres,
## RIM_OUT metres outside the radius, RIM_DEPTH deep and RIM_HEIGHT tall; neighbours overlap by RIM_OVERLAP.
const RIM_STEP := 0.5
const RIM_CHUNK := 4.5
const RIM_OUT := 0.35
const RIM_DEPTH := 1.2
const RIM_HEIGHT := 3.0
const RIM_OVERLAP := 0.25
## Half the opening a bridge leaves in a rim (the deck is 2.9 m between parapets at ±1.7, 1.95 outside).
const BRIDGE_GAP := 1.75
## A bridge runs this far onto each island past its rim.
const BRIDGE_LAND := 1.2
const BRIDGE_LEN := 9.0

## Islands: [screen centre (Vector2), radius].
var isles: Array = []
## Openings in the rims: [screen a, screen b, half width] (a corridor from a to b).
var gaps: Array = []
## Causeways that need walls along their sides: [screen a, screen b, half width].
var walled: Array = []
## Cliff arcs: [isle index, from screen degrees, to screen degrees] (counter-clockwise).
var cliffs: Array = []
## How many rim pieces build_rims() placed.
var rim_pieces := 0


## A round island of `ground` at screen `q`, `r` metres across the radius. Returns its index.
func isle(q: Vector2, r: float, ground: String = "rift_rock", layer: int = 1) -> int:
	isles.append([q, r])
	var half := r + 0.7
	for k in 3:
		c.ground(ground, S(q.x, q.y), Vector2(half * 2.0, half * 2.0), DOWN + 30.0 * k, layer, minf(2.5, r * 0.25))
	return isles.size() - 1


func centre(i: int) -> Vector2:
	return isles[i][0]


func radius(i: int) -> float:
	return isles[i][1]


## The point on isle `i`'s rim towards screen point `to`, `inset` metres inside.
func rim_towards(i: int, to: Vector2, inset: float = 0.0) -> Vector2:
	var q: Vector2 = isles[i][0]
	return q + (to - q).normalized() * (float(isles[i][1]) - inset)


## True if screen point `p` lies on some island (`margin` metres inside its rim).
func on_isle(p: Vector2, margin: float = 0.0) -> bool:
	for il in isles:
		if p.distance_to(il[0]) <= float(il[1]) - margin:
			return true
	return false


## An opening in every rim along the corridor a → b, `half` metres either side of it.
func gap(a: Vector2, b: Vector2, half: float) -> void:
	gaps.append([a, b, half])


## Marks isle `i`'s rim between two screen angles as cliff (Rift_Wall) instead of void edge.
func cliff(i: int, from_deg: float, to_deg: float) -> void:
	cliffs.append([i, from_deg, to_deg])


## A stone bridge from isle `i` to isle `j` along the line between their centres (or between screen points `a` and
## `b` when given): Rift_Bridge pieces (or one Rift_Bridge_Broken among them when `broken`, whose fallen middle
## blocks), scaled to fit; the rims open for it. Returns the screen ends [a, b].
func bridge(i: int, j: int, broken_at: int = -1, a_: Variant = null, b_: Variant = null) -> Array:
	var qi: Vector2 = centre(i)
	var qj: Vector2 = centre(j)
	var a: Vector2 = a_ if a_ != null else rim_towards(i, qj, BRIDGE_LAND)
	var b: Vector2 = b_ if b_ != null else rim_towards(j, qi, BRIDGE_LAND)
	var length := a.distance_to(b)
	var n := maxi(1, int(ceil(length / (BRIDGE_LEN * 1.08))))
	var scl := length / float(n) / BRIDGE_LEN
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(d.x, d.z))
	for k in n:
		var p := a.lerp(b, (float(k) + 0.5) / float(n))
		c.prop("Rift_Bridge_Broken" if k == broken_at else "Rift_Bridge", S(p.x, p.y), yaw, scl, {}, 0.0)
	gap(a.lerp(b, -0.05), b.lerp(a, -0.05), BRIDGE_GAP * scl)
	return [a, b]


## A causeway of crumbling slabs (FP-13a `crumble`) from isle `i` to isle `j`, `width` metres wide: `slabs` slabs
## over the void, alternate ones on the other half of the beat, low walls of debris along both sides. `off_flag`
## steadies them for good (an anchor). Returns the LayoutHazards.
func causeway(i: int, j: int, width: float, slabs: int, period: float = 4.4, open_time: float = 2.4,
		off_flag: String = "") -> Array:
	var qi: Vector2 = centre(i)
	var qj: Vector2 = centre(j)
	var a := rim_towards(i, qj, 0.6)
	var b := rim_towards(j, qi, 0.6)
	var length := a.distance_to(b)
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var out: Array = []
	for k in slabs:
		var p := a.lerp(b, (float(k) + 0.5) / float(slabs))
		var h := c.marker(LayoutHazard.new(), "Hazard_Crumble", S(p.x, p.y), yaw, {"circle": false,
			"size": Vector2(width, length / float(slabs) + 0.05), "kind": "crumble", "period": period,
			"phase": period * 0.5 * float(k % 2), "open_time": open_time, "off_flag": off_flag}) as LayoutHazard
		out.append(h)
	gap(a.lerp(b, -0.08), b.lerp(a, -0.08), width * 0.5)
	walled.append([a, b, width * 0.5])
	return out


## A road off the edge of an island (a gap with no bridge): to a portal on the area's border.
func road(a: Vector2, b: Vector2, half: float) -> void:
	gap(a, b, half)
	walled.append([a, b, half])


func _in_gap(p: Vector2) -> bool:
	for g in gaps:
		var a: Vector2 = g[0]
		var b: Vector2 = g[1]
		var d := b - a
		var t := (p - a).dot(d) / maxf(d.length_squared(), 0.0001)
		if t < 0.0 or t > 1.0:
			continue
		if absf((p - a).cross(d)) / d.length() < float(g[2]):
			return true
	return false


func _cliff_at(i: int, deg: float) -> bool:
	for cl in cliffs:
		if int(cl[0]) != i:
			continue
		var from := fposmod(float(cl[1]), 360.0)
		var span := fposmod(float(cl[2]) - float(cl[1]), 360.0)
		if fposmod(deg - from, 360.0) <= span:
			return true
	return false


## Builds every rim and causeway wall (call once, after all isles, bridges, causeways and roads).
func build_rims() -> void:
	c.begin("Rims")
	for i in isles.size():
		_rim(i)
	for w in walled:
		for s in [-1.0, 1.0]:
			_wall_line(w[0], w[1], float(w[2]) + RIM_DEPTH * 0.5, s)


func _rim(i: int) -> void:
	var q: Vector2 = isles[i][0]
	var r: float = isles[i][1]
	var n := maxi(12, int(ceil(TAU * r / RIM_STEP)))
	var blocked: Array[bool] = []
	for k in n:
		var a := TAU * float(k) / float(n)
		var p := q + Vector2(cos(a), sin(a)) * (r + RIM_OUT)
		var free := _in_gap(p)
		if not free:
			for j in isles.size():
				if j != i and p.distance_to(isles[j][0]) < float(isles[j][1]) - 0.2:
					free = true
					break
		blocked.append(not free)
	if not blocked.has(true):
		return
	# runs of blocked samples (circular); start where a run begins, or anywhere if all blocked
	var start := 0
	if blocked.has(false):
		while blocked[start] or not blocked[(start + 1) % n]:
			start = (start + 1) % n
		start = (start + 1) % n
	var run: Array[int] = []
	for m in n + 1:
		var k := (start + m) % n
		if m < n and blocked[k]:
			run.append(k)
			if float(run.size()) * TAU * r / float(n) >= RIM_CHUNK:
				_rim_chunk(i, run, n)
				run = [k]
		else:
			if run.size() >= 2:
				_rim_chunk(i, run, n)
			run = []
			if m >= n:
				break


## One rim piece over the samples `run` of isle `i` (n samples round it): a box collider along the chord, dressed
## with debris, a void rock or a crystal (or a cliff wall on a cliff arc).
func _rim_chunk(i: int, run: Array[int], n: int) -> void:
	var q: Vector2 = isles[i][0]
	var r: float = isles[i][1] + RIM_OUT
	var a0 := TAU * float(run[0]) / float(n)
	var a1 := TAU * float(run[run.size() - 1]) / float(n)
	if a1 < a0:
		a1 += TAU
	var p0 := q + Vector2(cos(a0), sin(a0)) * r
	var p1 := q + Vector2(cos(a1), sin(a1)) * r
	var mid_a := (a0 + a1) * 0.5
	var cliff_arc := _cliff_at(i, rad_to_deg(mid_a))
	var outward := Vector2(cos(mid_a), sin(mid_a))
	var mid := (p0 + p1) * 0.5 + outward * (RIM_DEPTH * 0.5 + (1.0 if cliff_arc else 0.0))
	_rim_piece(p0, p1, mid, outward, cliff_arc)


## A straight wall of rim pieces along a causeway's side (`off` metres from its centre line, side `s`), skipping
## the stretches that lie on an island.
func _wall_line(a: Vector2, b: Vector2, off: float, s: float) -> void:
	var d := (b - a).normalized()
	var nrm := d.orthogonal() * s
	var length := a.distance_to(b)
	var steps := maxi(2, int(ceil(length / RIM_STEP)))
	var run: Array[Vector2] = []
	for k in steps + 2:
		var p := a + d * (float(k) * length / float(steps)) + nrm * off
		var keep := k <= steps and not on_isle(p, 0.3)
		if keep:
			run.append(p)
			if run[0].distance_to(p) >= RIM_CHUNK:
				_rim_piece(run[0], p, (run[0] + p) * 0.5, nrm, false)
				run = [p]
		else:
			if run.size() >= 2:
				_rim_piece(run[0], run[run.size() - 1], (run[0] + run[run.size() - 1]) * 0.5, nrm, false)
			run = []


func _rim_piece(p0: Vector2, p1: Vector2, mid: Vector2, outward: Vector2, cliff_arc: bool) -> void:
	var length := p0.distance_to(p1) + RIM_OVERLAP * 2.0
	var d := S(p1.x - p0.x, p1.y - p0.y)
	var yaw := rad_to_deg(atan2(-d.z, d.x))  # the piece's +X along the chord
	var piece := "Rift_Debris"
	var scl := c.rng.randf_range(0.75, 1.0)
	var roll := c.rng.randf()
	if cliff_arc:
		piece = "Rift_Wall"
		scl = clampf(length / 6.0, 0.7, 1.2)
	elif roll < 0.3:
		piece = "Rift_Rock"
		scl = c.rng.randf_range(0.45, 0.65)
	elif roll < 0.4:
		piece = "Rift_Crystal_Cluster"
		scl = c.rng.randf_range(0.6, 0.9)
	# a half turn now and then for variety (the box collider stays along the chord)
	var turn := 180.0 if c.rng.randf() < 0.5 else 0.0
	var box := Vector3(length, RIM_HEIGHT, RIM_DEPTH) / scl
	var col := {"box": box, "y": RIM_HEIGHT * 0.5}
	if cliff_arc:
		col["fade"] = true
	var at := mid if not cliff_arc else mid + outward * 0.4
	c.prop(piece, S(at.x, at.y), yaw + turn, scl, col, 0.0)
	rim_pieces += 1


## Floating islands, debris and far spires out in the void beyond the walkable islands (no colliders).
func drifting(points: Array, scale_range: Vector2 = Vector2(0.9, 1.6)) -> void:
	for v in points:
		var p: Vector2 = v
		var piece: String = ["Rift_Island_Large", "Rift_Island_Small", "Rift_Island_Large", "Rift_Debris"][c.rng.randi() % 4]
		c.prop(piece, S(p.x, p.y), c.rng.randf() * 360.0, c.rng.randf_range(scale_range.x, scale_range.y), {"none": true}, 0.0)


## A gravity well (FP-13a) on a ring of floating stones; `off_flag` ("" = never) collapses it.
func well(name: String, q: Vector2, diameter: float, flow: float = 2.0, off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Rift_Gravity_Well", p, c.rng.randf() * 360.0, minf(diameter / 5.0, 1.6), {"none": true}, 0.0)
	return c.marker(LayoutHazard.new(), "Hazard_" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "gravity_well", "flow": flow, "off_flag": off_flag}) as LayoutHazard


## Typed enemy list for LayoutComposer.pack / wave.
static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out
