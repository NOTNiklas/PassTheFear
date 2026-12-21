extends "res://tools/layout/echo_halls.gd"
## FP-12g: the Great Archive (REGION_CITY_OF_ECHOES §4.6), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- great_archive --fresh
##
## The Recorders' domed archive under the broken roof, level 25, about 64 × 100 m. Screen directions (north = up):
##   south      the archive road up from the Stopped Quarter, the waypoint
##   approach   the outer stacks: rows of archive shelves on both sides of the road, lecterns, the lamplighters'
##              last lamps, two packs of wardens, weavers and scribes; a fountain shrine before the gate
##   north      the reading floor under the dome: a ring of marble fronts (every third one fallen in), archive
##              shelves on its rim, the great clock's movement fallen from the dome. The Archive Gate (Echo_Arch,
##              FP-12c ARCHIVE) opens only to the Hour Key (`hour_key`, Bellwarden Ossory's) and the Silvered Eye
##              (`silvered_eye`, Selvane's) together. Inside, the Nameless Archivist (3 phases: torn-page volleys;
##              warden echoes and stilled pools; shade echoes, the nova and the still margin). Engaging seals the
##              gate; its defeat sets `nameless_archivist_defeated` and opens the way home to Lampwick Gate.

const SCENE := "res://scenes/world/great_archive.tscn"
const AREA_SCRIPT := "res://scripts/world/great_archive.gd"
const ROOT_NAME := "GreatArchive"
const SEED := 2525

const AREA := Rect2(-32, -50, 64, 100)
const ENTRY := Vector2(0, -44)
const HALL := Vector2(0, 26)
## The reading floor's ring of fronts (screen metres from HALL). The still margin (edge_radius 12, 18 pieces)
## reaches about 16 m, inside the shelves on the rim.
const RING_R := 20.0
const WALLS := 20
const SHELF_R := 17.6
const GATE_ITEM := "hour_key,silvered_eye"
const DEFEAT_FLAG := "nameless_archivist_defeated"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	# under the broken dome: the grey dusk falls in through the roof, the stacks glow violet, the lamps warm
	look.merge({"fog_density": 0.015, "fog_color": Color(0.11, 0.1, 0.16), "ambient_color": Color(0.44, 0.42, 0.54),
		"ambient_energy": 0.66, "sun_energy": 0.8}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_entry()
	_hall()
	_approach()
	_borders()
	_ground()


static func H(deg: float, r: float) -> Vector3:
	return P(deg, r, HALL)


# ----------------------------------------------------------------- south: the archive road, the waypoint
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.spawn("from_quarter", S(ENTRY.x, ENTRY.y + 3.0), UP)
	var steps := S(ENTRY.x, ENTRY.y - 2.5)
	c.prop("Echo_Stairs", steps, DOWN, 1.2, {"none": true})
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 3.5), DOWN, {"target_area": "stopped_quarter",
		"target_spawn": "from_archive", "label": "The Stopped Quarter (the archive road)", "model": "none"})
	c.occupy(steps, 5.5)
	var wp := S(ENTRY.x + 8.5, ENTRY.y + 5.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LEFT)
	c.occupy(wp, 3.0)
	lamp(S(ENTRY.x - 5.0, ENTRY.y + 1.0), S(ENTRY.x, ENTRY.y + 3.0), true, 1.0, 2.2, 10.0)


# ----------------------------------------------------------------- the outer stacks: shelves, lamps, two packs, the shrine
func _approach() -> void:
	c.begin("Approach")
	var gate_y := HALL.y - RING_R
	c.path("echo_marble", S(ENTRY.x, ENTRY.y), S(0, gate_y - 1.0), 7.0, 2, 0.6)
	for t in 10:
		c.occupy(S(0, lerpf(ENTRY.y, gate_y, float(t) / 9.0)), 3.2)
	# rows of shelves square to the road, aisles between them, a lectern at the head of every other aisle
	var rows := [-34.0, -26.0, -18.0, -10.0]
	for r in rows.size():
		var y: float = rows[r]
		for s in [-1.0, 1.0]:
			for k in 4:
				if k == 3 and r == 1:
					continue  # a gap in the outer stacks for the shrine's aisle
				var x: float = s * (9.0 + 3.6 * k)
				c.prop("Echo_Archive_Shelf", S(x, y), DOWN if s > 0.0 else UP, 1.0, {"fade": true})
			if r % 2 == 0:
				var lec := S(s * 6.0, y + 2.0)
				c.prop("Echo_Lectern", lec, LayoutComposer.face(lec, S(0, y + 2.0)), 0.9)
				c.occupy(lec, 1.0)
	# the lamplighters' last lamps along the road (every other one lit: warm against the violet stacks)
	var lamps := [-30.0, -14.0, 0.0]
	for k in lamps.size():
		var ly: float = lamps[k]
		for s in [-1.0, 1.0]:
			lamp(S(s * 4.6, ly), S(0, ly), (s < 0.0) == (k % 2 == 0), 1.0, 2.2, 10.0)
	c.prop("Echo_Statue", S(-6.5, -38.0), RIGHT, 0.85)
	c.prop("Echo_Statue_Fallen", S(7.0, -37.0), 200.0, 0.9, {"none": true}, 0.0)
	c.prop("Echo_Memory_Crystal", S(-13.0, -2.0), 30.0, 1.1, {"none": true}, 0.0)
	c.prop("Echo_Memory_Crystal", S(14.0, -22.0), 150.0, 0.9, {"none": true}, 0.0)
	c.light(S(-13.0, -2.0) + Vector3(0, 2.0, 0), 1.3, 8.0, MEMORY, false)
	c.point(LayoutPoint.Kind.SIGN, S(-4.2, -40.0), RIGHT, {"label": "Read the founding inscription",
		"text": "NOTHING REMEMBERED IS EVER TRULY LOST. – Cut over the road in letters a hand high. Below it, every Recorder signed the stone. One name has been scraped out so hard the marble is hollowed."})
	c.pack("stacks_low", S(-5.0, -27.0), E(["archive_warden", "memory_weaver", "echo_scribe"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})
	c.pack("stacks_high", S(5.0, -8.0), E(["mirror_shade", "archive_warden", "memory_weaver"]), 6, 3.0,
		{"rare_chance": 0.2, "min_magic": 2})
	var sh := S(-12.5, 0.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, RIGHT, {"model": "Echo_Fountain"})
	c.occupy(sh, 3.5)


# ----------------------------------------------------------------- north: the reading floor and the Nameless Archivist
func _hall() -> void:
	c.begin("ReadingFloor")
	var ctr := S(HALL.x, HALL.y)
	for i in WALLS:
		if i == 0:
			continue  # the Archive Gate
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R)
		# the broken dome: every fourth front has fallen in, its rubble inside
		var ruin := i % 4 == 2
		c.prop("Echo_Facade_Ruin" if ruin else wall_piece, p, LayoutComposer.face(p, ctr), 1.06, {"fade": true})
		if ruin:
			c.prop("Echo_Rubble", H(a, RING_R - 2.6), c.rng.randf() * 360.0, 1.1, {"none": true}, 0.0)
			c.prop("Echo_Archive_Shelf", H(a, RING_R + 2.0), LayoutComposer.face(H(a, RING_R + 2.0), ctr), 1.1, {"fade": true})
		elif i % 2 == 1:
			# shelves on the rim between the fronts, leaning in towards the floor
			var q := H(a, SHELF_R)
			c.prop("Echo_Archive_Shelf", q, LayoutComposer.face(q, ctr), 1.0, {"fade": true})
	var gate := H(270.0, RING_R)
	var gyaw := LayoutComposer.face(gate, ctr) + 180.0
	c.door(LayoutDoor.Model.ARCHIVE, gate, gyaw, E([]),
		"The Archive Gate. Two locks in the bronze lattice, under the stopped clock: one cut like the hands of a dial, one round and blind, like an eye. The Hour Key and the Silvered Eye. Both.",
		"The Hour Key turns the clock's hands; the Silvered Eye opens in its socket and looks. The veil thins, and the lattice slides back into the piers.",
		GATE_ITEM)
	c.occupy(gate, 4.5)
	# the great clock's movement, fallen from the dome, across the north of the floor
	c.prop("Echo_Clock_Gears", H(90.0, 13.0), DOWN + 8.0, 1.7)
	c.prop("Echo_Statue_Fallen", H(130.0, 12.5), 70.0, 1.2, {"none": true}, 0.0)
	for s in [-1.0, 1.0]:
		var lec := H(90.0 + s * 24.0, 11.5)
		c.prop("Echo_Lectern", lec, LayoutComposer.face(lec, ctr), 1.0)
		c.occupy(lec, 1.0)
	# the reading floor: memory crystals where the fragment's light still drips through the dome
	for i in 4:
		var p := H(45.0 + 90.0 * i, 9.0)
		c.prop("Echo_Memory_Crystal", p, c.rng.randf() * 360.0, 0.8, {"none": true}, 0.0)
		if i % 2 == 0:
			c.light(p + Vector3(0, 2.0, 0), 1.5, 9.0, MEMORY)
	c.prop("Echo_Time_Rift", ctr, 0.0, 1.6, {"none": true}, 0.0)
	# two warm lamps at the gate, a cold shaft of dusk through the broken dome
	for s in [-1.0, 1.0]:
		lamp(H(270.0 + s * 24.0, RING_R - 3.0), ctr, s < 0.0, 1.1, 2.2, 10.0)
	c.light(ctr + Vector3(0, 7.0, 0), 1.6, 20.0, LAMPLIGHT, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_NamelessArchivist", S(HALL.x, HALL.y + 2.0), DOWN, {
		"enemy_id": "nameless_archivist", "level_bonus": 1, "seal_point": gate, "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "lampwick", "return_spawn": "default", "return_label": "Return to Lampwick Gate",
		"return_point": S(HALL.x - 6.0, HALL.y - 10.0), "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, RING_R + 2.0)


# ----------------------------------------------------------------- borders: the archive's outer walls
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x
	var x1 := AREA.end.x
	var y0 := AREA.position.y
	var y1 := AREA.end.y
	wall(Vector2(x0, y0), Vector2(x0, y1), Vector2(1, 0))
	wall(Vector2(x1, y0), Vector2(x1, y1), Vector2(-1, 0))
	wall(Vector2(x0, y1), Vector2(x1, y1), Vector2(0, -1))
	wall(Vector2(x0, y0), Vector2(ENTRY.x - 5.0, y0), Vector2(0, 1))
	wall(Vector2(ENTRY.x + 5.0, y0), Vector2(x1, y0), Vector2(0, 1))
	# beyond the walls: the city's clock towers in the haze (no colliders)
	for v in [Vector2(-46, 30), Vector2(46, 12), Vector2(-44, -24), Vector2(44, -36), Vector2(-16, 66), Vector2(22, 64)]:
		var piece: String = ["Echo_Clock_Tower", "Echo_Facade", "Echo_Clock_Tower", "Echo_Facade_Ruin"][c.rng.randi() % 4]
		c.prop(piece, S(v.x, v.y), LayoutComposer.face(S(v.x, v.y), Vector3.ZERO), c.rng.randf_range(1.3, 1.7), {"none": true}, 0.0)
	# paper and rubble in the corners of the stacks
	var field := Rect2(AREA.position + Vector2(3, 3), Vector2(AREA.size.x - 6.0, HALL.y - RING_R - AREA.position.y - 4.0))
	scatter_in(["Echo_Rubble"], 6, field, 5.0)
	scatter_in(["Echo_Column_Broken"], 3, field, 6.0, {})


func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, 0), Vector2(110, 140), DOWN)
	c.ground("echo_cobble", S(0, (AREA.position.y + HALL.y - RING_R) * 0.5), Vector2(AREA.size.x - 2.0, HALL.y - RING_R - AREA.position.y + 4.0), DOWN, 1, 1.0)
	for i in 8:
		var p := S(c.rng.randf_range(-26.0, 26.0), c.rng.randf_range(-46.0, -6.0))
		c.ground(["echo_dust", "echo_flagstone", "echo_dust"][i % 3], p, Vector2(c.rng.randf_range(7.0, 12.0),
			c.rng.randf_range(6.0, 10.0)), DOWN, 2, 2.5)
	# the reading floor: veined marble, a ring of flagstone, dust where the dial fell
	c.ground("echo_marble", S(HALL.x, HALL.y), Vector2(RING_R * 1.9, RING_R * 1.9), DOWN, 1, 2.0)
	c.ground("echo_marble", S(HALL.x, HALL.y), Vector2(15.0, 15.0), 0.0, 2, 0.4)
	c.ground("echo_dust", S(HALL.x, HALL.y), Vector2(7.0, 7.0), DOWN, 3, 2.0)
	c.ground("echo_dust", H(90.0, 13.0), Vector2(8.0, 5.0), DOWN, 3, 1.5)
