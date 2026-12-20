extends "res://tools/layout/echo_city.gd"
## FP-12e: the Hollow Boulevards (REGION_CITY_OF_ECHOES §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- hollow_boulevards --fresh
##
## 124 × 130 m of Ostravel's grand avenues, levels 21–22. Blocks of hollow townhouses (echo_city.gd) leave two
## 14 m avenues crossing at the parade plaza and an 8 m ring road round them. Screen directions (north = up):
##   south       the lamplit gate's road in from Lampwick Gate
##   centre      the parade plaza: a dry fountain in a ring of fallen statues – the Last Parade (three stilled fields,
##               three waves marching in down the avenues, then the parade lamp), its reward chest; the waypoint
##   crossroads  stilled time where the ring road crosses the avenues: south and north for good, west until its
##               street lamp is lit (`hollow_boulevards_west_lamp`)
##   north       the dry river and its stone bridge; beyond, the stair down under a facade to the Mirror Galleries
##               (a sign until FP-12f)
##   east        the avenue's end: the way into the Stopped Quarter
##   north-west  the hidden alcove (S5): an iron gate a turned mirror opens (`hollow_boulevards_alcove`)
## About fifty echo citizens, wardens, weavers, hounds, shades and scribes in twelve packs, plus the parade's waves.

const SCENE := "res://scenes/world/hollow_boulevards.tscn"
const AREA_SCRIPT := "res://scripts/world/hollow_boulevards.gd"
const ROOT_NAME := "HollowBoulevards"
const SEED := 2121
const AREA_SCRIPT_CLASS := preload("res://scripts/world/hollow_boulevards.gd")

const AREA := Rect2(-62, -66, 124, 130)
## Half the avenues' width, the plaza's half side, the ring road's inner and outer offsets, the dry river.
const AV := 7.0
const PLAZA := 17.0
const RING_IN := 33.0
const RING_OUT := 41.0
const RIVER := Vector2(18.0, 26.0)
const ENTRY := Vector2(0, -60)
const QUARTER := Vector2(58, 0)
const GALLERIES := Vector2(0, 58)
const ALCOVE := Vector2(-24, 41)
const WEST_CROSS := Vector2(-37, 0)
const EVENT := "hollow_boulevards_last_parade"
const WEST_LAMP := "hollow_boulevards_west_lamp"
const ALCOVE_FLAG := "hollow_boulevards_alcove"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	look.merge(screen_bounds(AREA, 10.0))
	c.look(look)
	city_bounds = AREA
	_blocks()
	_entry()
	_plaza()
	_crossroads()
	_river()
	_galleries()
	_quarter_road()
	_alcove()
	build_blocks(0.1)
	_streets()
	_packs()
	_outside()
	_ground()


# ----------------------------------------------------------------- the blocks of hollow houses (streets are the gaps)
func _blocks() -> void:
	var e := 70.0  # beyond the bounds
	var ri := RING_IN
	var ro := RING_OUT
	for sx in [-1.0, 1.0]:
		# south of the plaza and the river: an L round the plaza's corner inside the ring, and the outer blocks
		_mirror_block(sx, Vector2(AV, -ri), Vector2(ri, -PLAZA))
		_mirror_block(sx, Vector2(PLAZA, -PLAZA), Vector2(ri, -AV))
		_mirror_block(sx, Vector2(ro, -e), Vector2(e, -AV))
		_mirror_block(sx, Vector2(AV, -e), Vector2(ro, -ro))
		# between the east-west avenue and the river
		_mirror_block(sx, Vector2(PLAZA, AV), Vector2(ri, RIVER.x - 1.0))
		_mirror_block(sx, Vector2(ro, AV), Vector2(e, RIVER.x - 1.0))
		# north of the river (the north-west's are cut round the alcove)
		_mirror_block(sx, Vector2(AV, RIVER.y + 1.0), Vector2(ri, ri))
		_mirror_block(sx, Vector2(ro, RIVER.y + 1.0), Vector2(e, e))
	add_block(Rect2(AV, ro, e - AV, e - ro))
	# the north-west block, split round the alcove court (ALCOVE: its gate on the ring road)
	add_block(Rect2(-ro, ro, ALCOVE.x - 4.0 + ro, e - ro))
	add_block(Rect2(ALCOVE.x + 4.0, ro, -AV - ALCOVE.x - 4.0, e - ro))
	add_block(Rect2(ALCOVE.x - 4.0, ro + 11.0, 8.0, e - ro - 11.0))


## A block given by two screen corners on the east side (x > 0), mirrored to the west for sx = −1.
func _mirror_block(sx: float, a: Vector2, b: Vector2) -> void:
	var x0 := minf(a.x * sx, b.x * sx)
	var x1 := maxf(a.x * sx, b.x * sx)
	add_block(Rect2(x0, minf(a.y, b.y), x1 - x0, absf(b.y - a.y)))


# ----------------------------------------------------------------- south: the road in from Lampwick Gate
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 2.0), UP)
	c.spawn("from_lampwick", S(ENTRY.x, ENTRY.y + 2.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 4.0), DOWN, {"target_area": "lampwick", "target_spawn": "from_boulevards",
		"label": "Lampwick Gate (the lamplit gate)", "model": "none"})
	lamp(S(ENTRY.x - 4.5, ENTRY.y - 1.5), S(ENTRY.x, ENTRY.y - 1.5), true)
	lamp(S(ENTRY.x + 4.5, ENTRY.y - 1.5), S(ENTRY.x, ENTRY.y - 1.5), false)
	c.prop("Village_Signpost", S(ENTRY.x + 3.6, ENTRY.y + 3.0), DOWN + 15.0, 0.9)
	c.occupy(S(ENTRY.x, ENTRY.y), 5.0)


# ----------------------------------------------------------------- centre: the parade plaza and the Last Parade
func _plaza() -> void:
	c.begin("ParadePlaza")
	var ctr := Vector3.ZERO
	c.prop("Echo_Fountain", ctr, DOWN, 1.0)
	# fallen statues in a ring, gaps for the four avenues
	for a in [28.0, 62.0, 118.0, 152.0, 208.0, 242.0, 298.0, 332.0]:
		var p := P(a, 12.5)
		c.prop("Echo_Statue_Fallen", p, LayoutComposer.face(p, ctr) + c.rng.randf_range(-30.0, 30.0), c.rng.randf_range(0.9, 1.1))
		c.occupy(p, 1.6)
	# standing statues watch from the plaza's corners
	for a in [45.0, 135.0, 225.0, 315.0]:
		var p2 := P(a, 20.0)
		c.prop("Echo_Statue", p2, LayoutComposer.face(p2, ctr), 0.95)
		c.occupy(p2, 1.8)
	var ev := c.marker(LayoutEvent.new(), "Event_LastParade", ctr, DOWN, {"event_id": EVENT, "radius": 12.0,
		"wave_delay": 2.5, "reward_chest": false,
		"start_text": "A drum you cannot hear beats in your chest. Down the avenues, the city's last parade begins.",
		"done_text": "The parade falls apart into dust and pale light. Light the parade lamp before it forms again."}) as LayoutEvent
	# the waves march in down the west, north and east avenues
	var waves := [
		[["hollow_citizen", "mirror_shade"], 7, 0],
		[["hollow_citizen", "archive_warden", "memory_weaver"], 8, 0],
		[["archive_warden", "mirror_shade", "hollow_citizen"], 9, 1],
	]
	for i in waves.size():
		var w: Array = waves[i]
		var each := int(w[1]) / 3
		for k in 3:
			var a2: float = [180.0, 90.0, 0.0][k]
			var n := each + (int(w[1]) % 3 if k == 0 else 0)
			c.wave(ev, P(a2, 10.5), {"encounter_id": "last_parade_wave_%d" % (i + 1), "enemies": E(w[0]), "count": n,
				"rarity": int(w[2]) if k == 1 else 0, "spread": Vector2(1.8, 1.8)})
	# the parade lamp on the plaza's south-west, lit once the waves are beaten
	var lp := P(232.0, 15.0)
	c.point(LayoutPoint.Kind.SWITCH, lp, LayoutComposer.face(lp, ctr), {"style": LayoutPoint.SwitchStyle.LAMP,
		"flag": AREA_SCRIPT_CLASS.PARADE_LAMP, "label": "Light the parade lamp", "requires_flag": EVENT,
		"locked_text": "The lamp's wick will not take while the parade still marches. Break it first.",
		"text": "The wick takes. Warm light spills across the plaza, and the stilled air shivers and runs on."})
	c.occupy(lp, 1.5)
	var wp := P(250.0, 14.5)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, ctr))
	c.occupy(wp, 3.0)
	c.point(LayoutPoint.Kind.SIGN, P(300.0, 15.5), UP, {"label": "Read the parade bill",
		"text": "GRAND PARADE OF THE RECORDERS – THE NINTH DAY OF THE LONG EVENING – ALL ARE TO REMEMBER. Pasted on the fountain's rim, the paper is fresh. It has been fresh for eleven years."})
	# unlit lamps round the plaza's edge
	for a3 in [20.0, 70.0, 110.0, 160.0, 200.0, 290.0, 340.0]:
		lamp(P(a3, 16.5), ctr, false)
	c.light(Vector3(0, 4.2, 0), 1.2, 9.0, MEMORY, false)
	c.occupy(ctr, 11.0)


# ----------------------------------------------------------------- stilled crossroads where the ring road meets the avenues
func _crossroads() -> void:
	c.begin("StilledCrossroads")
	var mid := (RING_IN + RING_OUT) * 0.5
	stilled("SouthCross", Vector2(0, -mid), 9.5)
	stilled("NorthCross", Vector2(0, mid), 9.5)
	stilled("WestCross", WEST_CROSS, 9.0, WEST_LAMP)
	# the west crossroads' lamp, dark: lit, its flame drives the stilled time out of the crossing
	var lp := S(WEST_CROSS.x + 5.5, WEST_CROSS.y + 5.5)
	c.point(LayoutPoint.Kind.SWITCH, lp, LayoutComposer.face(lp, S(WEST_CROSS.x, WEST_CROSS.y)), {"style": LayoutPoint.SwitchStyle.LAMP,
		"flag": WEST_LAMP, "label": "Light the crossroads lamp",
		"text": "The lamp catches. In its warm light the hanging dust of the crossroads drops, and time runs on."})
	c.occupy(lp, 1.5)
	c.prop("Echo_Statue", S(mid + 5.5, mid + 5.5), LayoutComposer.face(S(mid + 5.5, mid + 5.5), S(mid, mid)), 0.9)
	c.prop("Echo_Column_Broken", S(-mid - 5.0, -mid - 5.0), 30.0, 1.0)


# ----------------------------------------------------------------- north: the dry river and the bridge
func _river() -> void:
	c.begin("DryRiver")
	var half := 2.35  # the bridge's parapets stand at ±2.05
	for y in [RIVER.x, RIVER.y]:
		balustrade(Vector2(AREA.position.x, y), Vector2(-half, y))
		balustrade(Vector2(half, y), Vector2(AREA.end.x, y))
	var mid := (RIVER.x + RIVER.y) * 0.5
	c.prop("Echo_Bridge", S(0, mid), DOWN, 1.0)
	c.ground("echo_dust", S(0, mid), Vector2(AREA.size.x + 30.0, RIVER.y - RIVER.x - 1.0), DOWN, 2, 1.0)
	c.prop("Echo_Rubble", S(-14.0, mid), 20.0, 1.0, {"none": true}, 0.0)
	c.prop("Echo_Statue_Fallen", S(22.0, mid + 0.5), 60.0, 1.0, {"none": true}, 0.0)
	c.prop("Echo_Mirror_Shards", S(-34.0, mid - 1.0), 0.0, 1.2, {"none": true}, 0.0)
	c.prop("Echo_Rubble", S(40.0, mid), 110.0, 1.1, {"none": true}, 0.0)
	c.light(S(0, mid) + Vector3(0, 3.0, 0), 1.2, 8.0, FLAME)
	c.occupy(S(0, mid), 6.0)


# ----------------------------------------------------------------- north: the stair down to the Mirror Galleries (FP-12f)
func _galleries() -> void:
	c.begin("GalleriesStair")
	var g := S(GALLERIES.x, GALLERIES.y)
	c.prop("Echo_Facade_Ruin", S(GALLERIES.x, GALLERIES.y + 5.0), DOWN, 1.15, {"fade": true}, 0.0)
	c.prop("Echo_Stairs", S(GALLERIES.x, GALLERIES.y + 2.0), UP + 180.0, 0.9, {"none": true}, 0.0)
	for s in [-1.0, 1.0]:
		c.prop("Echo_Mirror_Shards", S(GALLERIES.x + s * 4.5, GALLERIES.y + 1.0), c.rng.randf() * 360.0, 0.9, {"none": true}, 0.0)
	# FP-12f replaces this sign with the portal down into the Mirror Galleries
	c.point(LayoutPoint.Kind.SIGN, S(GALLERIES.x, GALLERIES.y + 0.5), DOWN, {"label": "Look down the stair",
		"text": "The stair runs down under the facade into a hall of mirrors. Every one of them shows you standing here – and in every one, you have already gone down. Not yet."})
	c.spawn("from_galleries", S(GALLERIES.x, GALLERIES.y - 4.0), DOWN)
	c.light(g + Vector3(0, 2.0, 1.0), 1.0, 6.0, MEMORY, false)
	c.occupy(g, 5.0)


# ----------------------------------------------------------------- east: the way into the Stopped Quarter
func _quarter_road() -> void:
	c.begin("QuarterRoad")
	var q := S(QUARTER.x, QUARTER.y)
	c.point(LayoutPoint.Kind.PORTAL, S(QUARTER.x + 2.5, QUARTER.y), RIGHT + 180.0, {"target_area": "stopped_quarter",
		"target_spawn": "from_boulevards", "label": "The Stopped Quarter", "model": "none"})
	c.spawn("from_quarter", S(QUARTER.x - 4.0, QUARTER.y), LEFT)
	c.prop("Echo_Clock_Tower", S(QUARTER.x + 1.0, QUARTER.y + 9.5), DOWN, 0.9, {"fade": true})
	c.prop("Village_Signpost", S(QUARTER.x - 4.0, QUARTER.y - 4.0), LEFT + 200.0, 0.9)
	c.occupy(q, 5.0)


# ----------------------------------------------------------------- north-west: the hidden alcove and its mirror (S5)
func _alcove() -> void:
	c.begin("HiddenAlcove")
	var door := S(ALCOVE.x, ALCOVE.y + 0.6)
	c.door(LayoutDoor.Model.IRON, door, DOWN, E([ALCOVE_FLAG]),
		"An iron gate in a courtyard arch, rusted shut. Above it a sunburst of bronze has gone dull, as if it misses something to catch.",
		"The beam strikes the bronze sunburst. It flares, and with a sigh of old iron the gate swings in.")
	for s in [-1.0, 1.0]:
		c.prop("Echo_Column_Broken", S(ALCOVE.x + s * 3.4, ALCOVE.y + 0.4), c.rng.randf() * 360.0, 0.75)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, S(ALCOVE.x + s * 1.7, ALCOVE.y + 8.0), DOWN)
	c.prop("Echo_Lectern", S(ALCOVE.x, ALCOVE.y + 9.0), DOWN)
	c.prop("Echo_Memory_Crystal", S(ALCOVE.x + 2.6, ALCOVE.y + 5.0), 40.0, 0.7, {"none": true}, 0.0)
	c.ground("echo_marble", S(ALCOVE.x, ALCOVE.y + 5.5), Vector2(8.0, 10.0), DOWN, 3, 0.5)
	c.light(S(ALCOVE.x, ALCOVE.y + 6.0) + Vector3(0, 2.4, 0), 0.9, 5.5, MEMORY, false)
	c.occupy(S(ALCOVE.x, ALCOVE.y + 5.0), 5.0)
	# the mirror across the ring road: turned to the lamplight, its beam strikes the gate
	var m := S(ALCOVE.x, RING_IN + 0.8)
	c.point(LayoutPoint.Kind.SWITCH, m, LayoutComposer.face(m, door), {"style": LayoutPoint.SwitchStyle.MIRROR,
		"flag": ALCOVE_FLAG, "label": "Turn the mirror to the light",
		"text": "The mirror swings upright and catches a far lamp. Its beam runs across the street to the courtyard gate."})
	lamp(S(ALCOVE.x - 4.0, RING_IN + 1.0), m, true, 0.9)
	c.occupy(m, 2.0)
	c.pack("alcove_guard", S(ALCOVE.x + 9.0, (RING_IN + RING_OUT) * 0.5), E(["mirror_shade", "memory_weaver"]), 4, 3.0,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- the streets: lamp rows along the avenues
func _streets() -> void:
	c.begin("Streets")
	lamp_row(Vector2(0, -52), Vector2(0, -PLAZA - 3.0), AV - 1.2, 11.0, 5)
	lamp_row(Vector2(-58, 0), Vector2(-PLAZA - 3.0, 0), AV - 1.2, 11.0, 0)
	lamp_row(Vector2(PLAZA + 3.0, 0), Vector2(52, 0), AV - 1.2, 11.0, 0)
	lamp_row(Vector2(0, RIVER.y + 3.0), Vector2(0, 52), AV - 1.2, 11.0, 0)
	for v in [Vector2(-37, -20), Vector2(37, -22), Vector2(22, 37), Vector2(-50, 37), Vector2(16, -37), Vector2(-16, -37)]:
		var piece: String = ["Echo_Rubble", "Echo_Column_Broken", "Echo_Rubble"][c.rng.randi() % 3]
		c.prop(piece, S(v.x + c.rng.randf_range(-2.0, 2.0), v.y + c.rng.randf_range(-2.0, 2.0)), c.rng.randf() * 360.0,
			0.9, {"none": true} if piece == "Echo_Rubble" else {}, 0.0)


# ----------------------------------------------------------------- monsters (about fifty; the alcove guard above)
func _packs() -> void:
	c.begin("Packs")
	var mid := (RING_IN + RING_OUT) * 0.5
	var list := [
		["entry_avenue", Vector2(0, -48), ["hollow_citizen", "memory_weaver"], 5],
		["south_ring_west", Vector2(-22, -mid), ["clockwork_hound", "hollow_citizen"], 4],
		["south_ring_east", Vector2(22, -mid), ["archive_warden", "memory_weaver"], 4],
		["west_avenue", Vector2(-26, 0), ["hollow_citizen", "echo_scribe"], 5],
		["west_ring", Vector2(-mid, -20), ["mirror_shade", "hollow_citizen"], 4],
		["east_avenue", Vector2(26, 0), ["clockwork_hound", "mirror_shade"], 5],
		["east_ring", Vector2(mid, -22), ["archive_warden", "hollow_citizen"], 4],
		["east_end", Vector2(50, 0), ["archive_warden", "memory_weaver", "echo_scribe"], 5],
		["bridge_north", Vector2(0, 31), ["memory_weaver", "archive_warden"], 4],
		["north_ring_east", Vector2(22, mid), ["hollow_citizen", "mirror_shade"], 5],
		["north_avenue", Vector2(0, 50), ["archive_warden", "echo_scribe", "mirror_shade"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- beyond the bounds: the city goes on into the haze
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-20, 76), Vector2(18, 78), Vector2(-76, 30), Vector2(-78, -24), Vector2(76, 32), Vector2(78, -30),
			Vector2(-24, -80), Vector2(26, -78)]:
		var piece: String = ["Echo_Clock_Tower", "Echo_Facade", "Echo_Colonnade", "Echo_Facade_Ruin"][c.rng.randi() % 4]
		c.prop(piece, S(v.x, v.y), LayoutComposer.face(S(v.x, v.y), Vector3.ZERO), c.rng.randf_range(1.2, 1.6), {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: setts on the avenues, marble on the plaza
func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, 0), Vector2(190, 190), DOWN)
	c.ground("echo_cobble", S(0, -1), Vector2(AV * 2.0 + 1.0, AREA.size.y + 10.0), DOWN, 1, 1.0)
	c.ground("echo_cobble", S(0, 0), Vector2(AREA.size.x + 10.0, AV * 2.0 + 1.0), DOWN, 1, 1.0)
	var mid := (RING_IN + RING_OUT) * 0.5
	for s in [-1.0, 1.0]:
		c.ground("echo_flagstone", S(0, s * mid), Vector2(RING_OUT * 2.0, RING_OUT - RING_IN + 1.0), DOWN, 1, 1.0)
		c.ground("echo_flagstone", S(s * mid, 0), Vector2(RING_OUT - RING_IN + 1.0, RING_OUT * 2.0), DOWN, 1, 1.0)
	c.ground("echo_marble", S(0, 0), Vector2(PLAZA * 2.0, PLAZA * 2.0), DOWN, 2, 0.5)
	c.ground("echo_flagstone", S(0, 0), Vector2(8.0, 8.0), DOWN, 3, 1.0)
	# drifts of grey dust where the stilled crossroads keep it hanging
	for i in 8:
		var q := Vector2(c.rng.randf_range(-50.0, 50.0), c.rng.randf_range(-55.0, 55.0))
		if in_block(q):
			continue
		c.ground("echo_dust", S(q.x, q.y), Vector2(c.rng.randf_range(5.0, 9.0), c.rng.randf_range(4.0, 7.0)), c.rng.randf() * 90.0, 2, 2.0)
