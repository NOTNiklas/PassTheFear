extends "res://tools/layout/marrow_halls.gd"
## FP-14f: the Marrow Vaults (REGION_HEART_BENEATH §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- marrow_vaults --fresh
##
## Halls hollowed out of a fossil spine under the Ribwall Descent's great skull, level 33; about 84 × 130 m. Five halls
## one under the other (screen north = deeper down), joined by short stairs with a vein across each:
##   south      the skull stair's foot: the stair up into the skull, the waypoint, a vigil stone (shrine)
##   spine      the Spine Hall: two fossil spines along its sides, four veins in its floor, three packs; a side passage
##              west through a fold (an inversion carries the player across) to the hidden ledge (S7) and its chest
##   junction   the Junction: a vein in its heart, three inversions round it, four packs
##   north      the Marrow Stair: two veins, the vaults' guard and the stair on down to the Cradle of Ash
## About fifty rib wardens, ash clots and inverted cantors with marrow crawlers, vein hounds and ashen augurs in eleven
## packs. 10 veins and 4 inversions in the layout.

const SCENE := "res://scenes/world/marrow_vaults.tscn"
const AREA_SCRIPT := "res://scripts/world/marrow_vaults.gd"
const ROOT_NAME := "MarrowVaults"
const SEED := 3331
const AREA_SCRIPT_CLASS := preload("res://scripts/world/marrow_vaults.gd")

const AREA := Rect2(-42, -16, 84, 130)
enum { FOOT, SPINE_HALL, LEDGE, JUNCTION, MARROW_STAIR }


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	# inside the spine: closer, darker, the veins' own light carries the halls
	look.merge({"sun_energy": 0.6, "ambient_energy": 0.4, "fog_density": 0.017}, true)
	look.merge(screen_bounds(AREA, 20.0))
	c.look(look)
	_structure()
	_foot()
	_spine_hall()
	_ledge()
	_junction()
	_marrow_stair()
	_dressing()
	_outside()
	_ground()


func R(i: int) -> Array:
	return AREA_SCRIPT_CLASS.ROOMS[i]


func q(i: int) -> Vector2:
	return AREA_SCRIPT_CLASS.ROOMS[i][0]


func top(i: int) -> float:
	return q(i).y + float(R(i)[1].y) * 0.5


func bottom(i: int) -> float:
	return q(i).y - float(R(i)[1].y) * 0.5


## A pack that also keeps dressing off its ground.
func guard(id: String, at: Vector2, enemies: Array, n: int, values: Dictionary = {"rare_chance": 0.12}) -> void:
	c.pack(id, S(at.x, at.y), E(enemies), n, 2.6, values)
	c.occupy(S(at.x, at.y), 3.0)


# ----------------------------------------------------------------- walls: five halls and the stairs between them
func _structure() -> void:
	c.begin("Structure")
	room(R(FOOT), {"S": [0.0], "N": [0.0]})
	room(R(SPINE_HALL), {"S": [0.0], "N": [0.0], "W": [0.0]})
	room(R(LEDGE), {"E": [0.0]})
	room(R(JUNCTION), {"S": [0.0], "N": [0.0]})
	room(R(MARROW_STAIR), {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, bottom(FOOT)), Vector2(0, bottom(FOOT) - 5.0))
	corridor(Vector2(0, top(FOOT)), Vector2(0, bottom(SPINE_HALL)))
	corridor(Vector2(q(SPINE_HALL).x - float(R(SPINE_HALL)[1].x) * 0.5, q(SPINE_HALL).y),
		Vector2(q(LEDGE).x + float(R(LEDGE)[1].x) * 0.5, q(LEDGE).y))
	corridor(Vector2(0, top(SPINE_HALL)), Vector2(0, bottom(JUNCTION)))
	corridor(Vector2(0, top(JUNCTION)), Vector2(0, bottom(MARROW_STAIR)))
	corridor(Vector2(0, top(MARROW_STAIR)), Vector2(0, top(MARROW_STAIR) + 5.0))
	# a vein across each stair between the halls: cross it between beats
	var k := 0
	for pair in [[FOOT, SPINE_HALL], [SPINE_HALL, JUNCTION], [JUNCTION, MARROW_STAIR]]:
		var y := (top(pair[0]) + bottom(pair[1])) * 0.5
		vein("Stair%d" % (k + 1), Vector2(0, y), 4.5, 4.0, 1.3 * float(k))
		k += 1


# ----------------------------------------------------------------- south: the skull stair's foot, the way back up
func _foot() -> void:
	c.begin("StairFoot")
	var f := q(FOOT)
	c.spawn("default", S(f.x, f.y - 3.5), UP)
	c.spawn("from_descent", S(f.x, f.y - 3.5), UP)
	var back := S(f.x, bottom(FOOT) - 3.0)
	c.prop("Heart_Stairs", S(f.x, bottom(FOOT) - 3.6), DOWN, 1.1, {"none": true})
	c.prop("Heart_Ribcage", S(f.x, bottom(FOOT) - 0.8), DOWN, 1.0)
	c.point(LayoutPoint.Kind.PORTAL, back, DOWN, {"target_area": "ribwall_descent", "target_spawn": "from_vaults",
		"label": "The Ribwall Descent (the skull stair)", "model": "none"})
	c.light(back + Vector3(0, 3.0, 0), 1.0, 7.0, HEARTGLOW, false)
	c.occupy(S(f.x, f.y - 5.0), 3.8)
	var wp := S(f.x - 7.0, f.y + 1.5)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(f.x + 7.0, f.y + 2.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Heart_Obelisk"})
	c.occupy(sh, 2.6)
	c.point(LayoutPoint.Kind.SIGN, S(f.x - 7.5, f.y - 4.5), RIGHT, {"label": "Read the Hearthbound marker",
		"text": "THE MARROW KEEPS WHAT THE HEART FORGETS. – A Hearthbound mark, cut into the bone. Below it, newer and shakier: the Ribkeeper still keeps the seal. he does not know there is no one left to give it to."})
	c.occupy(S(f.x - 7.5, f.y - 4.5), 1.4)
	guard("stair_foot", Vector2(f.x + 4.0, f.y + 5.0), ["marrow_crawler"], 3)


# ----------------------------------------------------------------- the Spine Hall: fossil spines, veins in the floor
func _spine_hall() -> void:
	c.begin("SpineHall")
	var n := q(SPINE_HALL)
	var k := 0
	for y in [-6.0, 6.0]:
		for x in [-6.0, 6.0]:
			vein("Spine%d" % (k + 1), n + Vector2(x, y), 4.6, 4.4, 2.2 * float(k % 2))
			k += 1
	# two fossil spines lie along the hall's sides (Heart_Spine runs 7 m along its X: turn X up the screen)
	for s in [-1.0, 1.0]:
		var p := S(n.x + s * 13.0, n.y + s * 2.0)
		c.prop("Heart_Spine", p, UP + 90.0, 1.1)
		c.occupy(p, 3.6)
	guard("spine_west", n + Vector2(-11.0, 8.0), ["rib_warden", "ashen_augur"], 5)
	guard("spine_east", n + Vector2(11.0, -8.0), ["ash_clot", "marrow_crawler", "inverted_cantor"], 5)
	guard("spine_north", n + Vector2(0.0, 10.5), ["rib_warden", "inverted_cantor"], 5)
	c.light(S(n.x, n.y) + Vector3(0, 4.0, 0), 1.2, 12.0, HEARTGLOW, false)


# ----------------------------------------------------------------- west: the folded passage to the hidden ledge (S7)
func _ledge() -> void:
	c.begin("HiddenLedge")
	var l := q(LEDGE)
	var x0 := q(SPINE_HALL).x - float(R(SPINE_HALL)[1].x) * 0.5
	var x1 := l.x + float(R(LEDGE)[1].x) * 0.5
	# the passage folds: an inversion in its middle puts whoever stands in it out on the far side
	inversion("Passage", Vector2((x0 + x1) * 0.5, l.y), 5.0, 4.6, 0.0)
	var chest_at: Vector2 = AREA_SCRIPT_CLASS.LEDGE_CHEST
	c.point(LayoutPoint.Kind.CHEST, S(chest_at.x, chest_at.y), RIGHT)
	c.prop("Heart_Ember_Crystal", S(l.x - 3.0, l.y - 3.0), 0.0, 0.8)
	c.prop("Heart_Fossil_Shell", S(l.x - 3.5, l.y + 4.0), RIGHT, 0.6)
	c.light(S(l.x - 1.5, l.y + 1.0) + Vector3(0, 2.0, 0), 0.9, 5.0, FOLDLIGHT, false)
	c.occupy(S(l.x, l.y), 4.0)
	c.pack("ledge_guard", S(l.x + 1.0, l.y - 2.0), E(["inverted_cantor", "marrow_crawler"]), 3, 1.6,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- the Junction: a vein in its heart, folds round it
func _junction() -> void:
	c.begin("Junction")
	var h := q(JUNCTION)
	vein("JunctionHeart", h, 5.5, 4.0, 0.0)
	var k := 0
	for v: Vector2 in [Vector2(-9, -4), Vector2(9, -4), Vector2(0, 8)]:
		inversion("Junction%d" % (k + 1), h + v, 5.0, 5.0, 1.6 * float(k))
		k += 1
	guard("junction_west", h + Vector2(-12.0, 8.0), ["rib_warden", "ash_clot"], 5)
	guard("junction_east", h + Vector2(12.0, 8.0), ["inverted_cantor", "ashen_augur", "marrow_crawler"], 5)
	guard("junction_south_west", h + Vector2(-11.0, -10.0), ["vein_hound", "marrow_crawler"], 4)
	guard("junction_south_east", h + Vector2(11.0, -10.0), ["ash_clot", "ashen_augur"], 4)
	pod(h + Vector2(-14.0, 12.0), 1.0, true)
	pod(h + Vector2(14.0, -12.0), 0.9)
	c.light(S(h.x, h.y) + Vector3(0, 3.5, 0), 1.2, 10.0, FOLDLIGHT, false)


# ----------------------------------------------------------------- north: the Marrow Stair down to the Cradle of Ash
func _marrow_stair() -> void:
	c.begin("MarrowStair")
	var o := q(MARROW_STAIR)
	for s in [-1.0, 1.0]:
		vein("Marrow%s" % ("East" if s > 0.0 else "West"), o + Vector2(s * 7.0, -3.0), 4.2, 3.8, 1.9 if s > 0.0 else 0.0)
	var down := S(o.x, top(MARROW_STAIR) + 2.5)
	c.prop("Heart_Stairs", S(o.x, top(MARROW_STAIR) + 3.2), DOWN, 1.1, {"none": true})
	c.prop("Heart_Ribcage", S(o.x, top(MARROW_STAIR) + 0.8), UP, 1.0)
	c.point(LayoutPoint.Kind.PORTAL, down, UP, {"target_area": "cradle_of_ash", "target_spawn": "from_vaults",
		"label": "The Cradle of Ash (the marrow stair)", "model": "none"})
	c.spawn("from_cradle", S(o.x, top(MARROW_STAIR) - 4.5), DOWN)
	c.light(down + Vector3(0, 3.0, 0), 1.1, 7.0, HEARTGLOW, false)
	c.occupy(S(o.x, top(MARROW_STAIR) - 2.5), 4.0)
	c.prop("Heart_Skull", S(o.x - 9.0, o.y + 5.0), RIGHT, 0.55)
	c.occupy(S(o.x - 9.0, o.y + 5.0), 2.4)
	guard("marrow_guard", o + Vector2(0.0, -5.5), ["rib_warden", "rib_warden", "inverted_cantor"], 6,
		{"rare_chance": 0.2, "min_magic": 1})
	guard("marrow_watch", o + Vector2(8.0, 5.0), ["ash_clot", "ashen_augur"], 4)


# ----------------------------------------------------------------- dressing: ribs, ash mounds, crystals, the order's stones
func _dressing() -> void:
	c.begin("Dressing")
	for i in [FOOT, SPINE_HALL, JUNCTION, MARROW_STAIR]:
		scatter_in(["Heart_Ash_Mound"], 3 if i != FOOT else 2, inner(R(i), 2.2), 4.0)
	scatter_in(["Heart_Ash_Mound"], 2, inner(R(LEDGE), 1.5), 3.0)
	for v in [[SPINE_HALL, Vector2(-14, -10)], [SPINE_HALL, Vector2(14, 10)], [JUNCTION, Vector2(-14, -3)],
			[JUNCTION, Vector2(14, 3)], [FOOT, Vector2(-9, 6)]]:
		var p: Vector2 = q(v[0]) + v[1]
		if c.is_free(S(p.x, p.y), 1.5):
			c.prop("Heart_Rib", S(p.x, p.y), c.rng.randf() * 360.0, 0.8)
			c.occupy(S(p.x, p.y), 2.0)
	c.prop("Heart_Ember_Crystal", S(q(FOOT).x + 9.0, q(FOOT).y - 5.0), 30.0, 0.9)
	c.light(S(q(FOOT).x + 9.0, q(FOOT).y - 5.0) + Vector3(0, 1.6, 0), 0.8, 6.0, HEARTGLOW, false)


# ----------------------------------------------------------------- outside the walls: more of the spine in the dark
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-34, -6), Vector2(32, 8), Vector2(-30, 58), Vector2(30, 44), Vector2(-28, 92), Vector2(30, 100),
			Vector2(-14, 120), Vector2(18, -14), Vector2(-36, 76), Vector2(34, 72)]:
		var piece: String = ["Heart_Wall", "Heart_Rib", "Heart_Vein_Pillar", "Heart_Rock"][c.rng.randi() % 4]
		c.prop(piece, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.2, 1.6), {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: fossil bed floors over ash-veined stone
func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_ashvein", S(0, 49), Vector2(130, 160), DOWN)
	for i in AREA_SCRIPT_CLASS.ROOMS.size():
		var r: Array = R(i)
		c.ground("heart_fossil", S(q(i).x, q(i).y), r[1] + Vector2(1.5, 1.5), DOWN, 1, 0.8)
	for pair in [[FOOT, SPINE_HALL], [SPINE_HALL, JUNCTION], [JUNCTION, MARROW_STAIR]]:
		c.path("heart_flagstone", S(0, top(pair[0]) - 1.0), S(0, bottom(pair[1]) + 1.0), DOOR + 1.0, 1, 0.4)
	c.path("heart_flagstone", S(0, bottom(FOOT) + 1.0), S(0, bottom(FOOT) - 5.0), DOOR + 1.0, 1, 0.4)
	c.path("heart_flagstone", S(0, top(MARROW_STAIR) - 1.0), S(0, top(MARROW_STAIR) + 5.0), DOOR + 1.0, 1, 0.4)
	c.path("heart_fossil", S(q(SPINE_HALL).x - 16.0, q(SPINE_HALL).y), S(q(LEDGE).x + 5.0, q(LEDGE).y), DOOR + 1.0, 1, 0.4)
	c.ground("heart_flagstone", S(q(JUNCTION).x, q(JUNCTION).y), Vector2(12.0, 12.0), DOWN + 45.0, 2, 1.5)
