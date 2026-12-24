extends "res://tools/layout/echo_halls.gd"
## FP-12f: the Hall of Reflections (REGION_CITY_OF_ECHOES §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- hall_of_reflections --fresh
##
## The round hall under the Mirror Galleries, level 24, about 60 × 80 m. Screen directions (north = up):
##   south   the glass stair up to the Mirror Galleries, the waypoint, a fountain shrine, the last pack
##   north   the hall: a ring of marble fronts, a tall mirror before each, a floor of veined marble round a ring of
##           memory crystals. Selvane, the Mirrored Duke (2 phases) waits in the middle; engaging seals the hall's
##           mouth. Its defeat sets `selvane_defeated`, leaves the Silvered Eye (`silvered_eye`) and opens the
##           portal home to Lampwick Gate.

const SCENE := "res://scenes/world/hall_of_reflections.tscn"
const AREA_SCRIPT := "res://scripts/world/hall_of_reflections.gd"
const ROOT_NAME := "HallOfReflections"
const SEED := 2424

const AREA := Rect2(-30, -14, 60, 80)
const ENTRY := [Vector2(0, 0), Vector2(22, 14)]
const HALL := Vector2(0, 36)
## The hall's ring of fronts (screen metres from HALL).
const RING_R := 17.5
const WALLS := 18
const DEFEAT_FLAG := "selvane_defeated"
const ITEM := "silvered_eye"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	look.merge({"background_color": Color(0.02, 0.02, 0.035), "fog_color": Color(0.09, 0.085, 0.14),
		"fog_density": 0.015, "ambient_color": Color(0.48, 0.46, 0.6), "ambient_energy": 0.74,
		"sun_color": Color(0.84, 0.86, 1.0), "sun_energy": 0.5, "sun_rotation": Vector3(-62, -40, 0)}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_structure()
	_entry()
	_hall()
	_ground()


static func H(deg: float, r: float) -> Vector3:
	return P(deg, r, HALL)


func _structure() -> void:
	c.begin("Structure")
	room(ENTRY, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, -7), Vector2(0, -12))
	corridor(Vector2(0, 7), Vector2(0, HALL.y - RING_R + 0.5))
	var ctr := S(HALL.x, HALL.y)
	for i in WALLS:
		if i == 0:
			continue  # the hall's mouth
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R)
		c.prop(wall_piece, p, LayoutComposer.face(p, ctr), 1.0, {"fade": true})
		if i % 2 == 1:
			c.prop(corner_piece, H(a + 10.0, RING_R - 0.6), c.rng.randf() * 360.0, 0.9)


# ----------------------------------------------------------------- the glass stair (south)
func _entry() -> void:
	c.begin("Entry")
	var cen: Vector2 = ENTRY[0]
	c.spawn("default", S(0, -3.5), UP)
	c.spawn("from_galleries", S(0, -3.5), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.0), DOWN, {"target_area": "mirror_galleries", "target_spawn": "from_hall",
		"label": "The Mirror Galleries (the glass stair)", "model": "none"})
	c.prop("Echo_Stairs", S(0, -9.5), DOWN, 1.1, {"none": true})
	c.light(S(0, -9.0) + Vector3(0, 3.0, 0), 1.0, 7.0, LAMPLIGHT, false)
	c.occupy(S(0, -6.5), 3.5)
	var wp := S(-7.5, -2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(7.0, 2.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Echo_Fountain"})
	c.occupy(sh, 3.2)
	c.point(LayoutPoint.Kind.SIGN, S(-7.5, 4.0), RIGHT, {"label": "Read the plaque",
		"text": "THE DUKE OF SELVANE, WHO LOOKED SO LONG HE BECAME THE LOOKING. – A brass plaque under an empty frame. Scratched into the frame: he has my eye. he has everyone's."})
	c.occupy(S(-7.5, 4.0), 1.5)
	lamp(S(cen.x + 9.0, cen.y - 5.0), S(cen.x, cen.y), true)
	c.pack("stair_guard", S(cen.x + 1.0, HALL.y - RING_R - 4.0), E(["mirror_shade", "archive_warden", "memory_weaver"]),
		5, 2.5, {"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the hall and Selvane
func _hall() -> void:
	c.begin("Hall")
	var ctr := S(HALL.x, HALL.y)
	var gate := H(270.0, RING_R)
	# a tall mirror before every other front: the Duke's audience of reflections
	for i in WALLS:
		if i == 0 or i % 2 == 1:
			continue
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R - 2.0)
		c.prop("Echo_Mirror", p, LayoutComposer.face(p, ctr), 1.35)
	# a ring of memory crystals round the duel floor, mirror shards between them
	for i in 6:
		var p := H(30.0 + 60.0 * i, 11.5)
		c.prop("Echo_Memory_Crystal", p, c.rng.randf() * 360.0, 0.85, {"none": true}, 0.0)
		c.prop("Echo_Mirror_Shards", H(60.0 + 60.0 * i, 10.0), c.rng.randf() * 360.0, 1.0, {"none": true}, 0.0)
	c.light(H(90.0, 11.5) + Vector3(0, 2.0, 0), 1.4, 9.0, MEMORY)
	c.light(H(210.0, 11.5) + Vector3(0, 2.0, 0), 1.4, 9.0, MEMORY)
	c.light(H(330.0, 11.5) + Vector3(0, 2.0, 0), 1.4, 9.0, MEMORY)
	# the Duke's dais: the fountain's empty basin at the north wall, two warm lamps the lamplighters never reached
	c.prop("Echo_Statue", H(90.0, 14.0), DOWN, 1.1)
	for s in [-1.0, 1.0]:
		var lp := H(90.0 + s * 26.0, 14.0)
		lamp(lp, ctr, true, 1.15, 2.2, 10.0)
	c.light(ctr + Vector3(0, 6.5, 0), 1.6, 18.0, LAMPLIGHT, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_Selvane", S(HALL.x, HALL.y + 2.0), DOWN, {
		"enemy_id": "selvane", "level_bonus": 1, "seal_point": gate, "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "lampwick", "return_spawn": "default", "return_label": "Return to Lampwick Gate",
		"return_point": H(250.0, 9.0), "drop_quest_item": ITEM, "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 4.0)
	c.occupy(ctr, RING_R + 1.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, 26), Vector2(76, 96), DOWN)
	c.ground("echo_marble", S(ENTRY[0].x, ENTRY[0].y), ENTRY[1] + Vector2(1, 1), DOWN, 1, 0.8)
	c.path("echo_marble", S(0, -12), S(0, HALL.y - RING_R + 2.0), DOOR, 1, 0.4)
	c.ground("echo_marble", S(HALL.x, HALL.y), Vector2(RING_R * 1.9, RING_R * 1.9), DOWN, 1, 2.0)
	c.ground("echo_marble", S(HALL.x, HALL.y), Vector2(13.0, 13.0), 0.0, 2, 0.4)
	c.ground("echo_dust", S(HALL.x, HALL.y), Vector2(5.0, 5.0), DOWN, 3, 1.5)
