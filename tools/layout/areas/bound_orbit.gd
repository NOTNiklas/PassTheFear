extends "res://tools/layout/rift_halls.gd"
## FP-13f: the Bound Orbit (REGION_THE_RIFT §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- bound_orbit --fresh
##
## The Meridian observatory's orrery hall at the foot of the Inverted Spire, level 29, about 60 × 82 m.
## Screen directions (north = up):
##   south   the orrery stair up into the Spire, the waypoint, the beacon shrine, the last pack
##   north   the hall: a ring of broken void-rock walls round a floor of old flagstone, the great orrery's brass rings
##           still turning at the north wall, smaller orreries and crystals round the duel floor. Vharos, the Bound
##           Orbit (2 phases) waits in the middle; engaging seals the hall's mouth. Its defeat sets `vharos_defeated`,
##           leaves the Star-Chart (`star_chart`) and opens the portal home to Meridian Watch.

const SCENE := "res://scenes/world/bound_orbit.tscn"
const AREA_SCRIPT := "res://scripts/world/bound_orbit.gd"
const ROOT_NAME := "BoundOrbit"
const SEED := 2929

const AREA := Rect2(-30, -14, 60, 82)
const ENTRY := [Vector2(0, 0), Vector2(22, 14)]
const HALL := Vector2(0, 38)
## The hall's ring of walls (screen metres from HALL).
const RING_R := 18.0
const WALLS := 18
const DEFEAT_FLAG := "vharos_defeated"
const ITEM := "star_chart"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	look.merge({"sun_energy": 0.6, "ambient_energy": 0.44, "fog_density": 0.014}, true)
	look.merge(screen_bounds(AREA, 20.0))
	c.look(look)
	_structure()
	_entry()
	_hall()
	_outside()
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
		c.prop(wall_piece, p, LayoutComposer.face(p, ctr), 1.05, {"fade": true})
		if i % 2 == 1:
			c.prop(corner_piece, H(a + 10.0, RING_R - 0.8), c.rng.randf() * 360.0, 1.0)


# ----------------------------------------------------------------- south: the orrery stair up into the Spire
func _entry() -> void:
	c.begin("Entry")
	var cen: Vector2 = ENTRY[0]
	c.spawn("default", S(0, -3.5), UP)
	c.spawn("from_spire", S(0, -3.5), UP)
	c.prop("Rift_Stairs", S(0, -9.6), DOWN, 1.1, {"none": true})
	c.prop("Rift_Arch_Impossible", S(0, -7.6), DOWN, 0.95)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.0), DOWN, {"target_area": "inverted_spire", "target_spawn": "from_orbit",
		"label": "The Inverted Spire (the orrery stair)", "model": "none"})
	c.light(S(0, -9.0) + Vector3(0, 3.0, 0), 1.0, 7.0, RIFTBLUE, false)
	c.occupy(S(0, -6.5), 3.5)
	var wp := S(-7.5, -2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(7.0, 2.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Rift_Beacon"})
	c.occupy(sh, 2.6)
	c.point(LayoutPoint.Kind.SIGN, S(-7.5, 4.0), RIGHT, {"label": "Read the brass plate",
		"text": "THE MERIDIAN ORRERY. EVERY STAR IN ITS PLACE. – The plate is bolted to a broken ring. Someone has cut beneath it: the keeper would not let the stars move. now he is the one that turns."})
	c.occupy(S(-7.5, 4.0), 1.5)
	c.pack("hall_mouth", S(cen.x + 1.0, HALL.y - RING_R - 4.5), E(["shard_sentinel", "void_seer", "rift_weaver"]),
		5, 2.5, {"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the hall and Vharos
func _hall() -> void:
	c.begin("Hall")
	var ctr := S(HALL.x, HALL.y)
	var gate := H(270.0, RING_R)
	# the great orrery at the north wall; smaller ones and crystals round the duel floor
	c.prop("Rift_Orrery", H(90.0, 13.0), DOWN, 1.8)
	c.occupy(H(90.0, 13.0), 3.0)
	c.light(H(90.0, 13.0) + Vector3(0, 4.0, 0), 1.6, 11.0, RIFTBLUE, false)
	for a in [30.0, 150.0]:
		c.prop("Rift_Orrery", H(a, 13.5), c.rng.randf() * 360.0, 0.9)
	for a in [210.0, 330.0]:
		c.prop("Rift_Crystal_Spire", H(a, 13.0), c.rng.randf() * 360.0, 1.1)
		c.light(H(a, 13.0) + Vector3(0, 2.6, 0), 1.2, 8.0, VOIDLIGHT, false)
	for i in 6:
		c.prop("Rift_Debris", H(60.0 * i, 9.5), c.rng.randf() * 360.0, 0.8, {"none": true}, 0.0)
	for s in [-1.0, 1.0]:
		c.prop("Rift_Anchor", H(270.0 + s * 22.0, RING_R - 2.5), LayoutComposer.face(H(270.0 + s * 22.0, RING_R - 2.5), ctr), 0.75)
	c.light(ctr + Vector3(0, 6.5, 0), 1.5, 18.0, VOIDLIGHT, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_Vharos", S(HALL.x, HALL.y + 2.0), DOWN, {
		"enemy_id": "vharos", "level_bonus": 1, "seal_point": gate, "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "meridian_watch", "return_spawn": "default", "return_label": "Return to Meridian Watch",
		"return_point": H(250.0, 9.0), "drop_quest_item": ITEM, "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 4.0)
	c.occupy(ctr, RING_R + 1.0)


# ----------------------------------------------------------------- outside: the deep round the observatory
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-30, 10), Vector2(28, 18), Vector2(-30, 60), Vector2(30, 62), Vector2(0, 70), Vector2(24, -10)]:
		var piece: String = ["Rift_Island_Large", "Rift_Island_Small", "Rift_Debris"][c.rng.randi() % 3]
		c.prop(piece, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.5), {"none": true}, 0.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, 27), Vector2(110, 120), DOWN)
	c.ground("rift_flagstone", S(ENTRY[0].x, ENTRY[0].y), ENTRY[1] + Vector2(1, 1), DOWN, 1, 0.8)
	c.path("rift_flagstone", S(0, -12), S(0, HALL.y - RING_R + 2.0), DOOR + 1.0, 1, 0.4)
	for k in 3:
		c.ground("rift_flagstone", S(HALL.x, HALL.y), Vector2(RING_R * 2.0, RING_R * 2.0), DOWN + 30.0 * k, 1, 2.0)
	c.ground("rift_rock", S(HALL.x, HALL.y), Vector2(13.0, 13.0), 0.0, 2, 0.4)
	c.ground("rift_crystal", S(HALL.x, HALL.y), Vector2(5.0, 5.0), DOWN, 3, 1.5)
