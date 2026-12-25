extends "res://tools/layout/rift_halls.gd"
## FP-13f: the Inverted Spire (REGION_THE_RIFT §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- inverted_spire --fresh
##
## The Meridian Stair's tower, hanging head-down under the Shattered Approach's north isle, level 28; about
## 84 × 130 m. Its floors are rooms of broken void rock one under the other (screen north = deeper down):
##   south     the stair foot: the stair from the isle comes down through an impossible arch; waypoint, beacon shrine
##   nave      the Upturned Nave: a checker of crumbling slabs across the middle, three packs on its solid sides;
##             a side passage west over two crumbling slabs to the hidden ledge (S6) and its chest
##   stairwell the Stairwell Hall: a gravity well in its heart, four slabs that come and go, three packs
##   north     the Orrery Stair: two slabs, the tower's guard and the stair on down to the Bound Orbit
## Gravity wells hang in the three stairwells between the floors. About 47 shard sentinels, void seers, rift weavers
## and voidspawn in ten packs.

const SCENE := "res://scenes/world/inverted_spire.tscn"
const AREA_SCRIPT := "res://scripts/world/inverted_spire.gd"
const ROOT_NAME := "InvertedSpire"
const SEED := 2828
const AREA_SCRIPT_CLASS := preload("res://scripts/world/inverted_spire.gd")

const AREA := Rect2(-42, -16, 84, 130)
enum { FOOT, NAVE, LEDGE, STAIRWELL, ORRERY_STAIR }


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	# inside the tower: less of the pale sky, more of the crystals' own light
	look.merge({"sun_energy": 0.6, "ambient_energy": 0.4, "fog_density": 0.016, "fog_color": Color(0.05, 0.035, 0.1)}, true)
	look.merge(screen_bounds(AREA, 20.0))
	c.look(look)
	_structure()
	_foot()
	_nave()
	_ledge()
	_stairwell()
	_orrery_stair()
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


# ----------------------------------------------------------------- walls: five floors and their stairwells
func _structure() -> void:
	c.begin("Structure")
	room(R(FOOT), {"S": [0.0], "N": [0.0]})
	room(R(NAVE), {"S": [0.0], "N": [0.0], "W": [0.0]})
	room(R(LEDGE), {"E": [0.0]})
	room(R(STAIRWELL), {"S": [0.0], "N": [0.0]})
	room(R(ORRERY_STAIR), {"S": [0.0]})
	corridor(Vector2(0, bottom(FOOT)), Vector2(0, bottom(FOOT) - 5.0))
	corridor(Vector2(0, top(FOOT)), Vector2(0, bottom(NAVE)))
	corridor(Vector2(q(NAVE).x - float(R(NAVE)[1].x) * 0.5, q(NAVE).y), Vector2(q(LEDGE).x + float(R(LEDGE)[1].x) * 0.5, q(LEDGE).y))
	corridor(Vector2(0, top(NAVE)), Vector2(0, bottom(STAIRWELL)))
	corridor(Vector2(0, top(STAIRWELL)), Vector2(0, bottom(ORRERY_STAIR)))
	# gravity wells hang in the three stairwells between the floors
	var k := 0
	for pair in [[FOOT, NAVE], [NAVE, STAIRWELL], [STAIRWELL, ORRERY_STAIR]]:
		var y := (top(pair[0]) + bottom(pair[1])) * 0.5
		well("Stairwell%d" % (k + 1), Vector2(0, y), 4.5, 1.8)
		k += 1


# ----------------------------------------------------------------- south: the stair foot, the way back up
func _foot() -> void:
	c.begin("StairFoot")
	var f := q(FOOT)
	c.spawn("default", S(f.x, f.y - 3.5), UP)
	c.spawn("from_approach", S(f.x, f.y - 3.5), UP)
	var back := S(f.x, bottom(FOOT) - 3.0)
	c.prop("Rift_Stairs", S(f.x, bottom(FOOT) - 3.6), DOWN, 1.1, {"none": true})
	c.prop("Rift_Arch_Impossible", S(f.x, bottom(FOOT) - 1.2), DOWN, 0.95)
	c.point(LayoutPoint.Kind.PORTAL, back, DOWN, {"target_area": "shattered_approach", "target_spawn": "from_spire",
		"label": "The Shattered Approach (the stair up)", "model": "none"})
	c.light(back + Vector3(0, 3.0, 0), 1.0, 7.0, RIFTBLUE, false)
	c.occupy(S(f.x, f.y - 5.0), 3.8)
	var wp := S(f.x - 7.0, f.y + 1.5)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(f.x + 7.0, f.y + 2.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Rift_Beacon"})
	c.occupy(sh, 2.6)
	c.point(LayoutPoint.Kind.SIGN, S(f.x - 7.5, f.y - 4.5), RIGHT, {"label": "Read the chalk on the wall",
		"text": "THE FLOORS FALL ON THE BEAT. COUNT, THEN CROSS. – Wayfinder chalk, the letters upside down, as if written from the ceiling. Below, in another hand: the seers below have counted longer than we have."})
	c.occupy(S(f.x - 7.5, f.y - 4.5), 1.4)
	guard("stair_foot", Vector2(f.x + 4.0, f.y + 5.0), ["voidspawn"], 3)


# ----------------------------------------------------------------- the Upturned Nave: a checker of crumbling slabs
func _nave() -> void:
	c.begin("UpturnedNave")
	var n := q(NAVE)
	var k := 0
	for y in [-4.0, 4.0]:
		for x in [-7.0, 0.0, 7.0]:
			slab(n + Vector2(x, y), Vector2(5.0, 5.0), 5.0, 2.5 * float(k % 2), 2.4)
			k += 1
	guard("nave_west", n + Vector2(-13.0, -10.0), ["shard_sentinel", "void_seer"], 5)
	guard("nave_east", n + Vector2(13.0, -10.0), ["void_seer", "rift_weaver", "voidspawn"], 5)
	guard("nave_north", n + Vector2(0.0, 10.0), ["shard_sentinel", "rift_weaver"], 5)
	crystal(n + Vector2(-14.0, 10.0), true, 1.0, VOIDLIGHT)
	crystal(n + Vector2(14.0, 10.0), false, 1.0, RIFTBLUE)
	c.prop("Rift_Obelisk", S(n.x + 14.0, n.y + 2.0), LEFT, 0.9)
	c.prop("Rift_Obelisk", S(n.x - 14.0, n.y - 3.0), RIGHT, 0.9)
	c.occupy(S(n.x + 14.0, n.y + 2.0), 1.8)
	c.occupy(S(n.x - 14.0, n.y - 3.0), 1.8)


# ----------------------------------------------------------------- west: the side passage over the void to the hidden ledge (S6)
func _ledge() -> void:
	c.begin("HiddenLedge")
	var l := q(LEDGE)
	var x0 := q(NAVE).x - float(R(NAVE)[1].x) * 0.5
	var x1 := l.x + float(R(LEDGE)[1].x) * 0.5
	for k in 2:
		var x := lerpf(x0, x1, (float(k) + 0.5) / 2.0)
		slab(Vector2(x, l.y), Vector2((x0 - x1) * 0.5 + 0.05, DOOR), 4.4, 2.2 * float(k), 2.4)
	c.point(LayoutPoint.Kind.CHEST, S(l.x - 2.5, l.y + 1.5), RIGHT)
	c.prop("Rift_Crystal_Spire", S(l.x - 3.0, l.y - 3.0), 0.0, 0.8)
	c.light(S(l.x - 1.5, l.y + 1.0) + Vector3(0, 2.0, 0), 0.9, 5.0, RIFTBLUE, false)
	c.occupy(S(l.x, l.y), 4.0)
	c.pack("ledge_guard", S(l.x + 1.0, l.y - 2.0), E(["rift_weaver", "void_seer"]), 3, 1.6, {"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- the Stairwell Hall: a well in its heart, slabs round it
func _stairwell() -> void:
	c.begin("StairwellHall")
	var h := q(STAIRWELL)
	well("HallHeart", h, 6.0, 2.0)
	var k := 0
	for v: Vector2 in [Vector2(6, -7), Vector2(-6, 7), Vector2(10, 3), Vector2(-10, -3)]:
		slab(h + v, Vector2(4.2, 4.2), 5.5, 2.75 * float(k % 2), 2.6)
		k += 1
	guard("stairwell_south", h + Vector2(-11.0, -10.0), ["shard_sentinel", "void_seer"], 5)
	guard("stairwell_east", h + Vector2(12.0, 10.0), ["rift_weaver", "shard_sentinel", "voidspawn"], 6)
	guard("stairwell_west", h + Vector2(-12.0, 10.0), ["void_seer", "voidspawn"], 5)
	crystal(h + Vector2(13.0, -10.0), true, 1.1, VOIDLIGHT)
	crystal(h + Vector2(-13.5, 2.5), false, 0.9)
	c.light(S(h.x, h.y) + Vector3(0, 3.5, 0), 1.2, 10.0, VOIDLIGHT, false)
	# the tower's stairs run on the ceiling here; from below, their broken flights hang into the hall
	for v: Vector2 in [Vector2(-5.0, 11.5), Vector2(5.5, -11.5)]:
		c.prop("Rift_Stairs", S(h.x + v.x, h.y + v.y), c.rng.randf() * 360.0, 0.9)


# ----------------------------------------------------------------- north: the Orrery Stair down to the Bound Orbit
func _orrery_stair() -> void:
	c.begin("OrreryStair")
	var o := q(ORRERY_STAIR)
	for s in [-1.0, 1.0]:
		slab(o + Vector2(s * 7.0, -3.0), Vector2(4.0, 4.0), 4.8, 2.4 if s > 0.0 else 0.0, 2.4)
	var down := S(o.x, top(ORRERY_STAIR) - 2.5)
	c.prop("Rift_Stairs", S(o.x, top(ORRERY_STAIR) - 2.2), UP, 1.1, {"none": true})
	c.prop("Rift_Arch_Impossible", S(o.x, top(ORRERY_STAIR) - 3.6), UP, 0.95)
	c.point(LayoutPoint.Kind.PORTAL, down, UP, {"target_area": "bound_orbit", "target_spawn": "from_spire",
		"label": "The Bound Orbit (the orrery stair)", "model": "none"})
	c.spawn("from_orbit", S(o.x, top(ORRERY_STAIR) - 6.5), DOWN)
	c.light(down + Vector3(0, 3.0, 0), 1.1, 7.0, VOIDLIGHT, false)
	c.occupy(S(o.x, top(ORRERY_STAIR) - 4.5), 4.0)
	# a little brass orrery, the observatory's model of the one below, still ticking round
	c.prop("Rift_Orrery", S(o.x - 9.0, o.y + 5.0), 0.0, 0.7)
	c.occupy(S(o.x - 9.0, o.y + 5.0), 1.6)
	guard("orrery_guard", o + Vector2(0.0, -5.0), ["shard_sentinel", "shard_sentinel", "void_seer"], 6,
		{"rare_chance": 0.2, "min_magic": 1})
	guard("orrery_watch", o + Vector2(8.0, 5.0), ["rift_weaver", "void_seer"], 4)


# ----------------------------------------------------------------- dressing: crystals, tendrils, rubble of the tower
func _dressing() -> void:
	c.begin("Dressing")
	for i in [FOOT, NAVE, STAIRWELL, ORRERY_STAIR]:
		scatter_in(["Rift_Debris", "Rift_Tendrils", "Rift_Column_Ruin"], 3 if i != FOOT else 2, inner(R(i), 2.2), 4.0, {})
	scatter_in(["Rift_Debris"], 2, inner(R(LEDGE), 1.5), 3.0)


# ----------------------------------------------------------------- outside the walls: the underside of the isle, the deep
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-34, -6), Vector2(32, 8), Vector2(-30, 58), Vector2(30, 44), Vector2(-28, 92), Vector2(30, 100),
			Vector2(-14, 120), Vector2(18, -14)]:
		var piece: String = ["Rift_Island_Large", "Rift_Island_Small", "Rift_Debris"][c.rng.randi() % 3]
		c.prop(piece, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.6), {"none": true}, 0.0)
	for v in [Vector2(36, 76), Vector2(-38, 12)]:
		c.prop("Rift_Spire_Alien", S(v.x, v.y), 0.0, 1.8, {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: flagstone floors over the star-field
func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, 49), Vector2(140, 170), DOWN)
	for i in AREA_SCRIPT_CLASS.ROOMS.size():
		var r: Array = R(i)
		c.ground("rift_flagstone", S(q(i).x, q(i).y), r[1] + Vector2(1.5, 1.5), DOWN, 1, 0.8)
	for pair in [[FOOT, NAVE], [NAVE, STAIRWELL], [STAIRWELL, ORRERY_STAIR]]:
		c.path("rift_flagstone", S(0, top(pair[0]) - 1.0), S(0, bottom(pair[1]) + 1.0), DOOR + 1.0, 1, 0.4)
	c.path("rift_flagstone", S(0, bottom(FOOT) + 1.0), S(0, bottom(FOOT) - 5.0), DOOR + 1.0, 1, 0.4)
	c.ground("rift_rock", S(q(LEDGE).x, q(LEDGE).y), Vector2(13.0, 13.0), DOWN, 1, 1.2)
	c.path("rift_rock", S(q(NAVE).x - 16.0, q(NAVE).y), S(q(LEDGE).x + 5.0, q(LEDGE).y), DOOR + 1.0, 1, 0.4)
	for v in [[NAVE, Vector2(-12, 9)], [STAIRWELL, Vector2(11, -9)], [ORRERY_STAIR, Vector2(-8, 5)], [FOOT, Vector2(6, 4)]]:
		var p: Vector2 = q(v[0]) + v[1]
		c.ground("rift_crystal", S(p.x, p.y), Vector2(6.0, 5.0), c.rng.randf() * 90.0, 2, 2.0)
	c.ground("rift_rock", S(q(STAIRWELL).x, q(STAIRWELL).y), Vector2(9.0, 9.0), DOWN + 45.0, 2, 1.5)
