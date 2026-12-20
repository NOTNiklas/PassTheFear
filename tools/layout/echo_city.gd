extends RegionComposition
## FP-12e: shared helpers for the City of Echoes' streets (the Hollow Boulevards, the Stopped Quarter; FP-12f/g may
## use them too). The city is laid out as screen-rectangle blocks of hollow townhouses: every exposed edge of a block
## gets marble fronts (`Echo_Facade`, 6.2 m) whose windows face the street, and the streets are the gaps between the
## blocks. The fronts are all that is left – behind them the houses are dust, rubble and glowing memory crystals.
## Stilled time lies on crossroads as round fields over a cracked paving ring (`Echo_Time_Rift`).

const FACADE_STEP := 6.2
const FACADE_DEPTH := 1.2
## The lamplighters' flame (warm) against the city's violet memory light.
const FLAME := AreaBase.ECHO_LAMP_WARM

## Screen rectangles of the blocks (see add_block); build_blocks() faces their exposed edges.
var blocks: Array[Rect2] = []
## The walkable screen rectangle of the area (the layout bounds): edges facing out of it get no fronts.
var city_bounds := Rect2()
## How many fronts build_blocks() placed (and how many were ruins).
var fronts := 0


## Registers a block (screen Rect2: position = its lower-left corner, y up).
func add_block(r: Rect2) -> void:
	blocks.append(r)


## True if screen point `q` lies inside a registered block.
func in_block(q: Vector2) -> bool:
	for b in blocks:
		if b.has_point(q):
			return true
	return false


## Faces every exposed edge of every registered block with townhouse fronts (camera fade, kit colliders): a slot
## is exposed when the ground 3 m in front of it is inside the bounds and not inside another block.
## `ruin_chance`: chance per front of a ruined one (its breach opens into the hollow house behind).
## `fill`: dust, rubble and a few memory crystals inside blocks big enough to be seen over the fronts.
func build_blocks(ruin_chance: float = 0.12, fill: bool = true) -> void:
	c.begin("Blocks")
	for r in blocks:
		# edges: [start, end, outward normal, yaw that faces it]
		var edges := [
			[r.position, Vector2(r.end.x, r.position.y), Vector2(0, -1), DOWN],
			[Vector2(r.position.x, r.end.y), r.end, Vector2(0, 1), UP],
			[r.position, Vector2(r.position.x, r.end.y), Vector2(-1, 0), LEFT],
			[Vector2(r.end.x, r.position.y), r.end, Vector2(1, 0), RIGHT],
		]
		for e in edges:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var out: Vector2 = e[2]
			var n := maxi(1, int(round(a.distance_to(b) / FACADE_STEP)))
			var scl := a.distance_to(b) / float(n) / FACADE_STEP
			for k in n:
				var q := a.lerp(b, (float(k) + 0.5) / float(n))
				var probe := q + out * 3.0
				if not city_bounds.has_point(probe) or in_block(probe):
					continue
				var at := q - out * FACADE_DEPTH * 0.5
				var piece := "Echo_Facade_Ruin" if c.rng.randf() < ruin_chance else "Echo_Facade"
				c.prop(piece, S(at.x, at.y), float(e[3]), scl * c.rng.randf_range(0.97, 1.08), {"fade": true}, 0.0)
				fronts += 1
		if fill and r.get_area() > 160.0:
			_hollow(r)


## Inside a block: grey dust, fallen masonry and, in the bigger ones, a violet memory crystal (no colliders).
func _hollow(r: Rect2) -> void:
	var inner := r.grow(-2.5)
	if inner.size.x < 3.0 or inner.size.y < 3.0:
		return
	var ctr := inner.get_center()
	c.ground("echo_dust", S(ctr.x, ctr.y), inner.size, DOWN, 1, 1.5)
	var n := clampi(int(inner.get_area() / 120.0), 1, 4)
	for i in n:
		var q := Vector2(c.rng.randf_range(inner.position.x, inner.end.x), c.rng.randf_range(inner.position.y, inner.end.y))
		var piece: String = ["Echo_Rubble", "Echo_Column_Broken", "Echo_Rubble", "Echo_Statue_Fallen"][c.rng.randi() % 4]
		c.prop(piece, S(q.x, q.y), c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.2), {"none": true}, 0.0)
	if inner.get_area() > 300.0 and c.rng.randf() < 0.6:
		var q2 := ctr + Vector2(c.rng.randf_range(-2.0, 2.0), c.rng.randf_range(-2.0, 2.0))
		c.prop("Echo_Memory_Crystal", S(q2.x, q2.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.3), {"none": true}, 0.0)


## Yaw that turns a model's +X (a street lamp's arm) towards `target` from `from`.
static func arm_towards(from: Vector3, target: Vector3) -> float:
	var d := target - from
	return rad_to_deg(atan2(-d.z, d.x))


## A street lamp at `p` with its arm over `towards`; `lit` adds a warm light at its glass (the lamplighters still
## reach a few of them).
func lamp(p: Vector3, towards: Vector3, lit: bool = false, scl: float = 1.0) -> void:
	var yaw := arm_towards(p, towards)
	c.prop("Echo_Street_Lamp", p, yaw, scl)
	if lit:
		c.light(p + Vector3(0, 3.2 * scl, 0) + (towards - p).normalized() * 0.62 * scl, 2.0, 8.5, FLAME, true)


## Street lamps along both sides of a screen segment, `side` metres off its centre line, one every `step` metres.
## Every `lit_every`-th lamp (0 = none) burns.
func lamp_row(a: Vector2, b: Vector2, side: float, step: float, lit_every: int = 0) -> void:
	var n := maxi(1, int(a.distance_to(b) / step))
	var nrm := (b - a).normalized().orthogonal()
	var count := 0
	for k in n:
		var q := a.lerp(b, (float(k) + 0.5) / float(n))
		for s in [-1.0, 1.0]:
			var p: Vector2 = q + nrm * side * s
			count += 1
			lamp(S(p.x, p.y), S(q.x, q.y), lit_every > 0 and count % lit_every == 0)
			c.occupy(S(p.x, p.y), 0.8)


## Echo_Balustrade runs (4.4 m) along a screen segment.
func balustrade(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 4.4)))
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for k in n:
		var q := a.lerp(b, (float(k) + 0.5) / float(n))
		c.prop("Echo_Balustrade", S(q.x, q.y), yaw, a.distance_to(b) / float(n) / 4.4, {}, 0.0)


## A round field of stilled time (FP-12a) on a cracked paving ring; `off_flag` ("" = never) lets time run on.
func stilled(name: String, q: Vector2, diameter: float, off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Echo_Time_Rift", p, c.rng.randf() * 360.0, minf(diameter / 4.4, 1.8), {"none": true}, 0.0)
	c.ground("echo_dust", p, Vector2(diameter + 2.0, diameter + 2.0), c.rng.randf() * 90.0, 3, 2.0)
	return c.marker(LayoutHazard.new(), "Hazard_" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "time_slow", "off_flag": off_flag}) as LayoutHazard


## Typed enemy list for LayoutComposer.pack / wave.
static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out
