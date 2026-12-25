extends RegionComposition
## FP-12d: Lampwick Gate, the hub of Region V (REGION_CITY_OF_ECHOES §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- lampwick --fresh
##
## The city's last lit gatehouse plaza on Ostravel's southern edge, about 40 × 40 m inside marble townhouse
## fronts. Screen directions (north = up):
##   centre     the dry fountain (the shrine; its Recorder holds up a lamp the lamplighters keep lit) in a ring
##              of eight street lamps
##   north      the lamplit gate (Echo_Arch, open) out onto the Hollow Boulevards
##   west       the bookbinder's arcade (a colonnade, marble underfoot): Pell's stall and the archive shelves
##   east       the lamplighters' smithy
##   south-west Old Tamsin's wagon (her caravan came up the north road from Emberrest)
##   south-east the stash among the lamplighters' oil casks and a brazier
##   south      the north road back down to Emberrest (a gap in the houses); the waypoint and Lamplighter Maren
##              on the way in
##   north-east a stopped clock tower; north-west a faceless Recorder statue
##   south-east FP-13d: beyond the south road's gap the lamplit road forks east to Meridian Watch (Region VI), folding
##              back on itself until the Nameless Archivist falls (composed last, so the rest keeps its placements)
## Outside the houses the dusk city goes on: facades, ruins and a broken colonnade, no way through.

const SCENE := "res://scenes/world/lampwick.tscn"
const AREA_SCRIPT := "res://scripts/world/lampwick.gd"
const ROOT_NAME := "Lampwick"
const SEED := 2101

const AREA := Rect2(-24, -30, 48, 56)
const WALL := 20.0
const FOUNTAIN := Vector2(0, 3)
const LAMP_R := 9.5
const GATE := Vector2(0, WALL)
const ROAD := Vector2(0, -WALL)
## Half the width of the north gate's opening in the houses and of the south road's gap.
const GATE_HALF := 4.4
const ROAD_HALF := 4.0
## The lamplighters' flame (warm) against the city's violet memory light.
const FLAME := AreaBase.ECHO_LAMP_WARM


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	# the hub: warmer under the lamps than the dusk outside; a dimmer sun so the lamp pools read
	look.merge({"ambient_energy": 0.46, "ambient_color": Color(0.36, 0.34, 0.42), "sun_energy": 0.62, "fog_density": 0.012}, true)
	look.merge(screen_bounds(AREA, 18.0))
	c.look(look)
	_fountain()
	_gate()
	_arcade()
	_smithy()
	_trader()
	_stash()
	_road()
	_landmarks()
	_houses()
	_outside()
	_dressing()
	_ground()
	_meridian_road()


## Yaw that turns a model's +X (a street lamp's arm) towards `target` from `from`.
static func arm_towards(from: Vector3, target: Vector3) -> float:
	var d := target - from
	return rad_to_deg(atan2(-d.z, d.x))


## A street lamp at `p` with its arm over `towards`; `lit` adds a warm light at its glass.
func lamp(p: Vector3, towards: Vector3, lit: bool, scl: float = 1.0) -> void:
	var yaw := arm_towards(p, towards)
	c.prop("Echo_Street_Lamp", p, yaw, scl)
	if lit:
		c.light(p + Vector3(0, 3.2 * scl, 0) + (towards - p).normalized() * 0.62 * scl, 2.3, 9.0, FLAME, true)


# ----------------------------------------------------------------- centre: the fountain shrine and the lamp ring
func _fountain() -> void:
	c.begin("Fountain")
	var f := S(FOUNTAIN.x, FOUNTAIN.y)
	c.point(LayoutPoint.Kind.SHRINE, f, DOWN, {"model": "Echo_Fountain"})
	c.occupy(f, 4.0)
	for k in 8:
		var a := 22.5 + 45.0 * float(k)
		var p := P(a, LAMP_R, FOUNTAIN)
		lamp(p, f, k % 2 == 0)
		c.occupy(p, 1.0)
	# a few stone benches of fallen drums, pages blown against the basin
	c.prop("Echo_Rubble", P(250.0, 3.8, FOUNTAIN), 30.0, 0.55, {"none": true}, 0.0)
	c.prop("Echo_Column_Broken", P(160.0, 6.4, FOUNTAIN), 70.0, 0.6)


# ----------------------------------------------------------------- north: the lamplit gate out onto the Hollow Boulevards
func _gate() -> void:
	c.begin("LamplitGate")
	var g := S(GATE.x, GATE.y)
	c.prop("Echo_Arch", g, DOWN, 1.0, {"fade": true})
	c.point(LayoutPoint.Kind.PORTAL, S(GATE.x, GATE.y + 4.0), UP, {"target_area": "hollow_boulevards",
		"target_spawn": "from_lampwick", "label": "The Hollow Boulevards (the lamplit gate)", "model": "none"})
	for s in [-1.0, 1.0]:
		lamp(S(GATE.x + s * 6.2, GATE.y - 2.2), S(GATE.x, GATE.y - 2.2), true)
	c.spawn("from_boulevards", S(GATE.x, GATE.y - 4.5), DOWN)
	c.point(LayoutPoint.Kind.SIGN, S(GATE.x - 3.0, GATE.y - 3.6), DOWN, {"label": "Read the lamplighters' board",
		"text": "LAMPS LIT: ALL. LAMPS OUT: NONE. – chalked fresh under eleven years of the same two lines. Below, smaller: Ilse's lamps on the parade route, still dark. Someone keep trying."})
	c.occupy(S(GATE.x, GATE.y - 1.0), 5.5)


# ----------------------------------------------------------------- west: the bookbinder's arcade and Pell
func _arcade() -> void:
	c.begin("Arcade")
	var x := -14.0
	for y in [-6.0, 1.2, 8.4]:
		var p := S(x, y)
		c.prop("Echo_Colonnade", p, RIGHT, 1.0, {"fade": true})
		c.occupy(p, 3.0)
	var stall := S(-18.0, 2.5)
	c.prop("Village_Stall", stall, RIGHT, 0.9, {"none": true})
	c.npc("pell", S(-16.2, 2.5), RIGHT)
	c.prop("Echo_Lectern", S(-16.6, -1.6), RIGHT + 20.0)
	c.prop("Echo_Archive_Shelf", S(-19.0, -6.0), RIGHT)
	c.prop("Echo_Archive_Shelf", S(-19.0, 8.4), RIGHT)
	c.prop("Echo_Rubble", S(-17.0, 11.5), 60.0, 0.45, {"none": true}, 0.0)
	c.light(S(-16.8, 2.5) + Vector3(0, 2.6, 0), 1.2, 6.0, FLAME, false)


# ----------------------------------------------------------------- east: the lamplighters' smithy
func _smithy() -> void:
	c.begin("Smithy")
	var pos := S(15.0, 3.0)
	var yaw := 0.0  # open front towards the plaza and the camera (screen down-left)
	c.prop("Village_Smithy", pos, yaw)
	c.point(LayoutPoint.Kind.SMITHY, LayoutComposer.at(pos, yaw, Vector3(0.25, 0, 2.75)), yaw, {"model": "none"})
	c.light(LayoutComposer.at(pos, yaw, Vector3(1.45, 1.25, -1.0)), 2.2, 7.0)
	c.occupy(pos, 4.6)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.2, 0, 1.4)), 20.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-4.4, 0, 1.0)), yaw + 8.0)


# ----------------------------------------------------------------- south-west: Old Tamsin's wagon
func _trader() -> void:
	c.begin("Trader")
	var pos := S(-12.0, -11.0)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.2, 5.5, LANTERN, false)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.3, 0, 0.6)), yaw + 5.0)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-2.6, 0, -1.6)), 40.0)
	c.occupy(pos, 3.6)


# ----------------------------------------------------------------- south-east: the stash among the lamplighters' oil casks
func _stash() -> void:
	c.begin("Stash")
	var st := S(12.0, -11.0)
	c.point(LayoutPoint.Kind.STASH, st, LayoutComposer.face(st, S(FOUNTAIN.x, FOUNTAIN.y)))
	c.prop("Village_Cart", S(15.5, -13.5), LEFT + 15.0)
	for v in [Vector2(14.2, -9.0), Vector2(15.0, -9.8), Vector2(9.5, -14.0)]:
		c.prop("Village_Barrel", S(v.x, v.y), c.rng.randf() * 360.0)
	c.prop("Village_Crate", S(10.0, -15.2), 20.0)
	var br := S(15.5, -7.0)
	c.prop("Brazier", br, 0.0, 1.0, {"r": 0.5, "h": 1.2})
	c.light(br + Vector3(0, 1.3, 0), 1.6, 6.5, FLAME)
	c.occupy(st, 2.0)


# ----------------------------------------------------------------- south: the north road down to Emberrest, the waypoint and Maren
func _road() -> void:
	c.begin("NorthRoad")
	c.point(LayoutPoint.Kind.PORTAL, S(ROAD.x, ROAD.y - 5.0), DOWN, {"target_area": "emberrest", "target_spawn": "from_lampwick",
		"label": "Emberrest (the north road)", "model": "none"})
	c.spawn("default", S(ROAD.x - 1.5, ROAD.y + 6.0), UP)
	c.spawn("from_emberrest", S(ROAD.x, ROAD.y + 3.0), UP)
	c.prop("Village_Signpost", S(ROAD.x + 3.2, ROAD.y + 1.8), DOWN + 20.0, 0.9)
	for s in [-1.0, 1.0]:
		lamp(S(ROAD.x + s * 5.2, ROAD.y - 1.5), S(ROAD.x, ROAD.y - 1.5), false, 0.9)
	c.occupy(S(ROAD.x, ROAD.y), 4.0)
	var wp := S(-4.5, -8.5)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(FOUNTAIN.x, FOUNTAIN.y)))
	c.occupy(wp, 3.0)
	var maren := S(4.2, -8.0)
	c.npc("maren", maren, LayoutComposer.face(maren, S(ROAD.x, ROAD.y + 2.0)))


# ----------------------------------------------------------------- landmarks: the stopped clock tower, the faceless Recorder
func _landmarks() -> void:
	c.begin("Landmarks")
	c.prop("Echo_Clock_Tower", S(WALL - 2.4, WALL - 2.4), DOWN, 1.0, {"fade": true})
	c.prop("Echo_Statue", S(-WALL + 3.0, WALL - 3.0), LayoutComposer.face(S(-WALL + 3.0, WALL - 3.0), S(0, 0)), 0.9)
	c.prop("Echo_Column_Broken", S(-WALL + 2.2, -WALL + 2.2), 20.0, 0.9)
	c.prop("Echo_Column_Broken", S(WALL - 2.2, -WALL + 2.2), 110.0, 0.8)


# ----------------------------------------------------------------- the houses round the plaza (gaps: the gate north, the road south)
func _houses() -> void:
	c.begin("Houses")
	var w := WALL
	_facade_run(Vector2(-w, w), Vector2(GATE.x - GATE_HALF, w))
	_facade_run(Vector2(GATE.x + GATE_HALF, w), Vector2(w - 4.0, w))
	_facade_run(Vector2(-w, -w), Vector2(ROAD.x - ROAD_HALF, -w))
	_facade_run(Vector2(ROAD.x + ROAD_HALF, -w), Vector2(w, -w))
	_facade_run(Vector2(-w, -w), Vector2(-w, w))
	_facade_run(Vector2(w, -w), Vector2(w, w - 4.0))


## Townhouse fronts (6.2 m) along a screen segment, their windows facing into the plaza; camera fade on.
func _facade_run(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 6.2)))
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for k in n:
		var q := a.lerp(b, (float(k) + 0.5) / float(n))
		var p := S(q.x, q.y)
		var face := yaw if (Vector3.ZERO - p).dot(Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))) > 0.0 else yaw + 180.0
		c.prop("Echo_Facade", p, face, a.distance_to(b) / float(n) / 6.2, {"fade": true})


# ----------------------------------------------------------------- outside: the dusk city beyond the houses (no colliders, past the bounds)
func _outside() -> void:
	c.begin("Outside")
	# the boulevard north of the gate: lamps and facades lining it, fading into the haze
	for y in [26.0, 33.0]:
		for s in [-1.0, 1.0]:
			c.prop("Echo_Facade", S(s * 8.5, y), RIGHT if s < 0.0 else LEFT, 1.0, {"none": true}, 0.0)
	c.prop("Echo_Colonnade", S(0, 38.0), DOWN, 1.1, {"none": true}, 0.0)
	# rooftops and ruins round the plaza
	for v in [Vector2(-28, 10), Vector2(-28, -6), Vector2(-27, -22), Vector2(-14, 28), Vector2(14, 28), Vector2(28, 12),
			Vector2(28, -4), Vector2(27, -20), Vector2(-12, -28), Vector2(13, -28)]:
		var piece: String = ["Echo_Facade", "Echo_Facade_Ruin", "Echo_Facade"][c.rng.randi() % 3]
		c.prop(piece, S(v.x, v.y), LayoutComposer.face(S(v.x, v.y), Vector3.ZERO), c.rng.randf_range(1.0, 1.2), {"none": true}, 0.0)
	c.prop("Echo_Clock_Tower", S(-30, 28), DOWN, 1.3, {"none": true}, 0.0)
	c.prop("Echo_Clock_Tower", S(30, -26), DOWN, 1.15, {"none": true}, 0.0)
	# the road down to Emberrest: a lamp-post line leaving the city
	c.prop("Echo_Statue_Fallen", S(-6.0, -27.0), 30.0, 0.9, {"none": true}, 0.0)
	c.prop("Echo_Rubble", S(5.5, -27.0), 0.0, 0.8, {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"none": true}
	c.scatter(["Echo_Rubble"], 4, Vector4(0, 0, 12.0, 17.0), 5.0, {"col": none, "scale": Vector2(0.35, 0.55), "keep": 0.0})
	c.scatter(["Village_Barrel", "Village_Crate"], 3, Vector4(0, 0, 13.0, 17.0), 4.0, {"col": {}})


# ----------------------------------------------------------------- ground: setts in the plaza, flagstones round the fountain, marble under the arcade
func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, -2), Vector2(110, 110), DOWN)
	c.ground("echo_cobble", S(0, 0), Vector2(WALL * 2.0 + 1.0, WALL * 2.0 + 1.0), DOWN, 1, 1.0)
	c.ground("echo_flagstone", S(FOUNTAIN.x, FOUNTAIN.y), Vector2(13.0, 13.0), DOWN + 45.0, 2, 1.5)
	c.ground("echo_marble", S(-17.0, 1.2), Vector2(7.0, 24.0), DOWN, 3, 0.6)
	var sq := S(FOUNTAIN.x, FOUNTAIN.y)
	for t in [S(GATE.x, GATE.y + 2.0), S(ROAD.x, ROAD.y - 2.0), S(12.0, 3.0), S(-11.0, -9.5), S(10.5, -10.0)]:
		c.path("echo_flagstone", sq, t, 3.2, 2, 1.0)
	c.path("echo_cobble", S(GATE.x, GATE.y), S(GATE.x, GATE.y + 14.0), 7.0, 1, 1.0)
	c.path("echo_cobble", S(ROAD.x, ROAD.y), S(ROAD.x, ROAD.y - 10.0), 6.0, 1, 1.5)


# ----------------------------------------------------------------- south-east: the lamplit road east to Meridian Watch (FP-13d)
func _meridian_road() -> void:
	c.begin("MeridianRoad")
	var road := S(9.5, -25.0)
	c.point(LayoutPoint.Kind.PORTAL, road, RIGHT, {"target_area": "meridian_watch", "target_spawn": "from_lampwick",
		"label": "Meridian Watch (the lamplit road east)", "model": "none", "requires_flag": "nameless_archivist_defeated",
		"locked_text": "The road east folds back on itself while the Archivist still writes."})
	lamp(S(6.5, -22.8), S(9.5, -25.0), true, 0.9)
	c.prop("Village_Signpost", S(5.5, -27.0), RIGHT + 20.0, 0.85)
	c.path("echo_cobble", S(ROAD.x + 2.0, ROAD.y - 4.5), S(11.0, -25.5), 4.5, 2, 1.5)
	c.spawn("from_meridian", S(2.5, -23.0), UP)
