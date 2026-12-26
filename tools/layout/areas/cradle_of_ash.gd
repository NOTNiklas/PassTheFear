extends "res://tools/layout/marrow_halls.gd"
## FP-14f: the Cradle of Ash (REGION_HEART_BENEATH §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- cradle_of_ash --fresh
##
## The Marrow Vaults' deepest hall, level 34, about 60 × 82 m. Screen directions (north = up):
##   south   the marrow stair up into the Vaults, the waypoint, the vigil stone (shrine), the last pack
##   north   the hall: a ring of strata walls round a floor of fossil bone, sinew pods along the walls, a great
##           primeval skull lying over the north of the floor. Hesk the Ribkeeper (2 phases) waits in the middle;
##           engaging seals the hall's mouth. His defeat sets `hesk_defeated`, leaves the Marrow Seal (`marrow_seal`)
##           and opens the portal home to Hearthdeep.

const SCENE := "res://scenes/world/cradle_of_ash.tscn"
const AREA_SCRIPT := "res://scripts/world/cradle_of_ash.gd"
const ROOT_NAME := "CradleOfAsh"
const SEED := 3434
const AREA_SCRIPT_CLASS := preload("res://scripts/world/cradle_of_ash.gd")

const AREA := Rect2(-30, -14, 60, 82)
const ENTRY := [Vector2(0, 0), Vector2(22, 14)]
const WALLS := 18
const DEFEAT_FLAG := "hesk_defeated"
const ITEM := "marrow_seal"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	look.merge({"sun_energy": 0.6, "ambient_energy": 0.42, "fog_density": 0.015}, true)
	look.merge(screen_bounds(AREA, 20.0))
	c.look(look)
	_structure()
	_entry()
	_hall()
	_outside()
	_ground()


func hall() -> Vector2:
	return AREA_SCRIPT_CLASS.HALL


func ring_r() -> float:
	return AREA_SCRIPT_CLASS.RING_R


func H(deg: float, r: float) -> Vector3:
	return P(deg, r, hall())


func _structure() -> void:
	c.begin("Structure")
	room(ENTRY, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, -7), Vector2(0, -12))
	corridor(Vector2(0, 7), Vector2(0, hall().y - ring_r() + 0.5))
	var ctr := S(hall().x, hall().y)
	for i in WALLS:
		if i == 0:
			continue  # the hall's mouth
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, ring_r())
		c.prop(wall_piece, p, LayoutComposer.face(p, ctr), 1.05, {"fade": true})
		if i % 2 == 1:
			c.prop(corner_piece, H(a + 10.0, ring_r() + 0.4), c.rng.randf() * 360.0, 1.0)


# ----------------------------------------------------------------- south: the marrow stair up into the Vaults
func _entry() -> void:
	c.begin("Entry")
	var cen: Vector2 = ENTRY[0]
	c.spawn("default", S(0, -3.5), UP)
	c.spawn("from_vaults", S(0, -3.5), UP)
	c.prop("Heart_Stairs", S(0, -9.6), DOWN, 1.1, {"none": true})
	c.prop("Heart_Ribcage", S(0, -7.4), DOWN, 1.0)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.0), DOWN, {"target_area": "marrow_vaults", "target_spawn": "from_cradle",
		"label": "The Marrow Vaults (the marrow stair)", "model": "none"})
	c.light(S(0, -9.0) + Vector3(0, 3.0, 0), 1.0, 7.0, HEARTGLOW, false)
	c.occupy(S(0, -6.5), 3.5)
	var wp := S(-7.5, -2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(7.0, 2.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Heart_Obelisk"})
	c.occupy(sh, 2.6)
	c.point(LayoutPoint.Kind.SIGN, S(-7.5, 4.0), RIGHT, {"label": "Read the gilt plate",
		"text": "HERE THE FIRST OF HIS CHILDREN WERE BORN. HERE THEY SLEEP. – A Hearthbound plate, gilt on bone. Scratched under it: the Ribkeeper was set to watch the cradle and keep the seal. no one ever came to tell him the watch was over."})
	c.occupy(S(-7.5, 4.0), 1.5)
	c.pack("hall_mouth", S(cen.x + 1.0, hall().y - ring_r() - 4.5), E(["rib_warden", "inverted_cantor", "ash_clot"]),
		5, 2.5, {"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the hall and Hesk
func _hall() -> void:
	c.begin("Hall")
	var ctr := S(hall().x, hall().y)
	var gate := H(270.0, ring_r())
	# the great skull over the north of the floor; pods along the walls where the god's first children grew
	c.prop("Heart_Skull", H(90.0, 13.0), DOWN, 1.7)
	c.occupy(H(90.0, 13.0), 4.0)
	c.light(H(90.0, 12.0) + Vector3(0, 3.5, 0), 1.5, 11.0, HEARTGLOW, false)
	var k := 0
	for a in [20.0, 50.0, 130.0, 160.0, 200.0, 235.0, 305.0, 340.0]:
		var p := H(a, ring_r() - 2.6)
		c.prop("Heart_Pod", p, c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.2))
		c.occupy(p, 2.0)
		if k % 3 == 0:
			c.light(p + Vector3(0, 1.6, 0), 0.9, 6.0, HEARTGLOW, false)
		k += 1
	for i in 6:
		c.prop("Heart_Ash_Mound", H(60.0 * i + 30.0, 9.0), c.rng.randf() * 360.0, 0.8, {"none": true}, 0.0)
	for s in [-1.0, 1.0]:
		var p2 := H(270.0 + s * 24.0, ring_r() - 2.8)
		c.prop("Heart_Vein_Pillar", p2, c.rng.randf() * 360.0, 0.9)
		c.occupy(p2, 1.6)
	c.light(ctr + Vector3(0, 6.5, 0), 1.5, 18.0, HEARTGLOW, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_Hesk", S(hall().x, hall().y + 2.0), DOWN, {
		"enemy_id": "hesk", "level_bonus": 1, "seal_point": gate, "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "hearthdeep", "return_spawn": "default", "return_label": "Return to Hearthdeep",
		"return_point": H(250.0, 9.0), "drop_quest_item": ITEM, "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 4.0)
	c.occupy(ctr, ring_r() + 1.0)


# ----------------------------------------------------------------- outside: more of the god's bones in the dark
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-30, 10), Vector2(28, 18), Vector2(-30, 60), Vector2(30, 62), Vector2(0, 70), Vector2(24, -10),
			Vector2(-26, -10)]:
		var piece: String = ["Heart_Wall", "Heart_Rib", "Heart_Vein_Pillar", "Heart_Rock"][c.rng.randi() % 4]
		c.prop(piece, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.2, 1.6), {"none": true}, 0.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_ashvein", S(0, 27), Vector2(110, 120), DOWN)
	c.ground("heart_fossil", S(ENTRY[0].x, ENTRY[0].y), ENTRY[1] + Vector2(1, 1), DOWN, 1, 0.8)
	c.path("heart_flagstone", S(0, -12), S(0, hall().y - ring_r() + 2.0), DOOR + 1.0, 1, 0.4)
	for k in 3:
		c.ground("heart_fossil", S(hall().x, hall().y), Vector2(27.0, 27.0), DOWN + 30.0 * k, 1, 2.0)
		c.ground("heart_flagstone", S(hall().x, hall().y), Vector2(10.0, 10.0), DOWN + 30.0 * k, 2, 1.2)
