extends "res://tools/layout/echo_halls.gd"
## FP-12f: the Mirror Galleries (REGION_CITY_OF_ECHOES §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- mirror_galleries --fresh
##
## The Recorders' hall of portraits under the Hollow Boulevards, level 23: seven rooms walled in marble fronts, every
## portrait a mirror, stilled time in the galleries. Two mirror locks bar the way down. Screen directions (north =
## up), the player comes down the stair from the Boulevards at the bottom:
##   stair foot      the stair up to the Boulevards, the waypoint, a lore lectern
##   portrait hall   (centre) rows of mirrors, statues of faceless Recorders, two permanent stilled fields
##   west gallery    stilled time guards mirror 1 (`mirror_galleries_mirror_west`)
##   east gallery    stilled time guards mirror 2 (`mirror_galleries_mirror_east`)
##   reflecting      (north, behind the Portrait Door: mirrors 1 + 2) a long gallery of mirrors facing each other,
##   gallery         stilled time down its middle; mirror 4 (`mirror_galleries_mirror_north`)
##   scriptorium     (west of the reflecting gallery) lecterns and shelves; mirror 3
##                   (`mirror_galleries_mirror_scriptorium`); in the shelves' shadow a small hidden mirror
##                   (`mirror_galleries_alcove`) that opens the reliquary
##   reliquary       (east of the reflecting gallery, S5) an iron door, two chests
##   the glass stair (north, behind the Glass Door: mirrors 3 + 4) the stair down to the Hall of Reflections

const SCENE := "res://scenes/world/mirror_galleries.tscn"
const AREA_SCRIPT := "res://scripts/world/mirror_galleries.gd"
const ROOT_NAME := "MirrorGalleries"
const SEED := 2323
const AREA_SCRIPT_CLASS := preload("res://scripts/world/mirror_galleries.gd")

const AREA := Rect2(-50, -14, 100, 128)
const LANDING := [Vector2(0, 0), Vector2(24, 16)]
const PORTRAITS := [Vector2(0, 32), Vector2(30, 26)]
const WEST := [Vector2(-34, 32), Vector2(22, 22)]
const EAST := [Vector2(34, 32), Vector2(22, 22)]
const REFLECTING := [Vector2(0, 72), Vector2(34, 28)]
const SCRIPTORIUM := [Vector2(-36, 72), Vector2(22, 20)]
const RELIQUARY := [Vector2(29, 72), Vector2(12, 12)]
const STAIR := [Vector2(0, 104), Vector2(18, 16)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	# underground under the boulevards: no sky, but pale marble and silvered glass throw the light about
	look.merge({"background_color": Color(0.02, 0.02, 0.035), "fog_color": Color(0.08, 0.075, 0.12),
		"fog_density": 0.016, "ambient_color": Color(0.46, 0.44, 0.56), "ambient_energy": 0.72,
		"sun_color": Color(0.82, 0.84, 0.98), "sun_energy": 0.45, "sun_rotation": Vector3(-60, -40, 0)}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_structure()
	_landing()
	_portraits()
	_west()
	_east()
	_reflecting()
	_scriptorium()
	_reliquary()
	_glass_stair()
	_ground()


# ----------------------------------------------------------------- walls
func _structure() -> void:
	c.begin("Structure")
	room(LANDING, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, -8), Vector2(0, -13))
	corridor(Vector2(0, 8), Vector2(0, 19))
	room(PORTRAITS, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-15, 32), Vector2(-23, 32))
	room(WEST, {"E": [0.0]})
	corridor(Vector2(15, 32), Vector2(23, 32))
	room(EAST, {"W": [0.0]})
	corridor(Vector2(0, 45), Vector2(0, 58))
	room(REFLECTING, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-17, 72), Vector2(-25, 72))
	room(SCRIPTORIUM, {"E": [0.0]})
	corridor(Vector2(17, 72), Vector2(23, 72))
	room(RELIQUARY, {}, ["W"])
	corridor(Vector2(0, 86), Vector2(0, 96))
	room(STAIR, {"S": [0.0]})


## A mirror lock: the Archive Gate's bronze lattice (FP-12c ARCHIVE) across a corridor (its own medallion light).
func _mirror_lock(at: Vector2, yaw: float, flags: Array[String], locked: String, opened: String) -> void:
	var p := S(at.x, at.y)
	c.door(LayoutDoor.Model.ARCHIVE, p, yaw, flags, locked, opened)
	c.occupy(p, 4.0)


# ----------------------------------------------------------------- the stair foot (south)
func _landing() -> void:
	c.begin("StairFoot")
	var cen: Vector2 = LANDING[0]
	c.spawn("default", S(0, -4.5), UP)
	c.spawn("from_boulevards", S(0, -4.5), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -11.0), DOWN, {"target_area": "hollow_boulevards", "target_spawn": "from_galleries",
		"label": "The Hollow Boulevards (the stair up)", "model": "none"})
	c.prop("Echo_Stairs", S(0, -10.5), DOWN, 1.1, {"none": true})
	c.light(S(0, -10.0) + Vector3(0, 3.5, 0), 1.0, 8.0, LAMPLIGHT, false)  # the boulevards' grey dusk down the stair
	c.occupy(S(0, -7.5), 4.0)
	var wp := S(-8.0, -3.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var lec := S(8.0, 4.5)
	c.prop("Echo_Lectern", lec, LEFT)
	c.point(LayoutPoint.Kind.SIGN, S(6.8, 3.4), LEFT, {"label": "Read the visitors' book",
		"text": "THE RECORDERS' GALLERY. LOOK, AND BE REMEMBERED. – The last page is full of the same name in the same hand, over and over. Under it, in another ink: the doors answer to light. Two mirrors to the Portrait Door, two to the Glass."})
	c.occupy(lec, 1.6)
	lamp(S(cen.x - 9.5, cen.y + 5.5), S(cen.x, cen.y + 2.0), true)
	lamp(S(cen.x + 9.5, cen.y - 5.0), S(cen.x, cen.y - 2.0), false)
	c.prop("Echo_Mirror_Shards", S(6.0, -3.5), 30.0, 1.0, {"none": true}, 0.0)
	c.pack("stair_foot", S(3.0, 5.0), E(["mirror_shade", "hollow_citizen"]), 4, 2.5)


# ----------------------------------------------------------------- the portrait hall (centre)
func _portraits() -> void:
	c.begin("PortraitHall")
	var cen: Vector2 = PORTRAITS[0]
	# two rows of mirrors along the hall, facing each other across the floor
	for x in [-9.0, -3.0, 3.0, 9.0]:
		wall_mirror(Vector2(cen.x + x, cen.y + 11.2), Vector2(cen.x + x, cen.y))
		if absf(x) > 4.0:
			wall_mirror(Vector2(cen.x + x, cen.y - 11.2), Vector2(cen.x + x, cen.y))
	for s in [-1.0, 1.0]:
		var st := S(cen.x + s * 8.0, cen.y)
		c.prop("Echo_Statue", st, LayoutComposer.face(st, S(cen.x, cen.y)), 0.8)
	# stilled time hangs where the visitors stood longest
	stilled("PortraitWest", Vector2(cen.x - 4.0, cen.y + 4.5), 6.0)
	stilled("PortraitEast", Vector2(cen.x + 4.5, cen.y - 4.5), 6.0)
	c.light(S(cen.x, cen.y) + Vector3(0, 5.0, 0), 1.3, 14.0, MEMORY, false)
	lamp(S(cen.x - 12.5, cen.y - 10.0), S(cen.x, cen.y), true)
	lamp(S(cen.x + 12.5, cen.y + 10.0), S(cen.x, cen.y), true)
	c.pack("portrait_hall", S(cen.x - 1.0, cen.y + 9.0), E(["mirror_shade", "memory_weaver", "echo_scribe"]), 5, 3.0,
		{"rare_chance": 0.1})
	c.pack("portrait_south", S(cen.x + 3.0, cen.y - 8.0), E(["hollow_citizen", "mirror_shade"]), 4, 3.0)


## A side gallery with its mirror (switch) at the back wall, two stilled fields that share its flag in front of it.
func _side_gallery(label: String, r: Array, back: Vector2, flag: String, text: String, pack_ids: Array) -> void:
	c.begin(label + "Gallery")
	var cen: Vector2 = r[0]
	var m := cen + back * 7.5
	mirror_switch(m, cen, flag, text)
	var side := back.orthogonal()
	for s in [-1.0, 1.0]:
		stilled("%s%d" % [label, int(s)], cen + back * 2.5 + side * s * 3.2, 5.5, flag)
		wall_mirror(cen + side * s * 9.2 + back * 3.0, cen - back * 2.0, 0.95)
		wall_mirror(cen + side * s * 9.2 - back * 4.0, cen, 0.95)
	lamp(S(cen.x + side.x * 6.0 + back.x * 7.0, cen.y + side.y * 6.0 + back.y * 7.0), S(m.x, m.y), true, 1.0, 1.8, 8.0)
	c.prop("Echo_Statue_Fallen", S(cen.x - side.x * 5.0 - back.x * 5.0, cen.y - side.y * 5.0 - back.y * 5.0),
		c.rng.randf() * 360.0, 0.9, {"none": true}, 0.0)
	c.pack(label.to_lower(), S(cen.x - back.x * 2.5, cen.y - back.y * 2.5), E(pack_ids), 5, 3.0,
		{"rare_chance": 0.12, "min_magic": 1})
	scatter_in(["Echo_Mirror_Shards", "Echo_Rubble"], 2, inner(r, 2.5), 4.0)


func _west() -> void:
	_side_gallery("West", WEST, Vector2(-1, 0), AREA_SCRIPT_CLASS.MIRRORS[0],
		"The mirror swings upright and catches a lamp's flame. Its beam runs out of the gallery, the stilled air before it falls like dust – and somewhere north one of the Portrait Door's locks takes the light.",
		["mirror_shade", "memory_weaver", "echo_scribe"])


func _east() -> void:
	_side_gallery("East", EAST, Vector2(1, 0), AREA_SCRIPT_CLASS.MIRRORS[1],
		"The glass turns to the light. The gallery's stilled time runs on, and to the north the Portrait Door's second lock glows.",
		["archive_warden", "mirror_shade", "memory_weaver"])


# ----------------------------------------------------------------- the reflecting gallery (north): the Portrait Door, mirror 4
func _reflecting() -> void:
	c.begin("ReflectingGallery")
	var cen: Vector2 = REFLECTING[0]
	var flags: Array[String] = E([AREA_SCRIPT_CLASS.MIRRORS[0], AREA_SCRIPT_CLASS.MIRRORS[1]])
	_mirror_lock(Vector2(cen.x, cen.y - 14.0), DOWN, flags,
		"The Portrait Door: a bronze lattice with two dull lenses set in it, one west, one east. They are waiting for light.",
		"Both lenses blaze with caught lamplight. The lattice folds back into the arch.")
	# mirrors face each other down the gallery: an endless corridor in the glass
	for x in [-12.0, -6.0, 6.0, 12.0]:
		wall_mirror(Vector2(cen.x + x, cen.y + 12.7), Vector2(cen.x + x, cen.y))
		wall_mirror(Vector2(cen.x + x, cen.y - 12.7), Vector2(cen.x + x, cen.y))
	var flag: String = AREA_SCRIPT_CLASS.MIRRORS[3]
	stilled("ReflectingWest", Vector2(cen.x - 7.0, cen.y + 1.0), 6.5, flag)
	stilled("ReflectingEast", Vector2(cen.x + 7.0, cen.y + 1.0), 6.5, flag)
	c.prop("Echo_Memory_Crystal", S(cen.x, cen.y + 1.0), 20.0, 1.2, {"none": true}, 0.0)
	c.light(S(cen.x, cen.y + 1.0) + Vector3(0, 2.6, 0), 1.6, 10.0, MEMORY, false)
	mirror_switch(Vector2(cen.x + 14.0, cen.y + 9.5), cen, flag,
		"The great mirror turns and throws the crystal's light back on itself. The stilled air down the gallery runs on, and north the Glass Door's lock takes the light.")
	lamp(S(cen.x - 14.0, cen.y + 9.5), S(cen.x, cen.y), true)
	lamp(S(cen.x + 14.0, cen.y - 9.5), S(cen.x, cen.y), false)
	for s in [-1.0, 1.0]:
		c.prop("Echo_Statue", S(cen.x + s * 3.0, cen.y + 10.0), DOWN, 0.75)
	c.pack("reflecting_south", S(cen.x + 4.0, cen.y - 7.0), E(["mirror_shade", "hollow_citizen", "echo_scribe"]), 6, 3.0,
		{"rare_chance": 0.12})
	c.pack("reflecting_north", S(cen.x - 3.0, cen.y + 7.5), E(["archive_warden", "memory_weaver", "mirror_shade"]), 5, 3.0,
		{"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the scriptorium (west): mirror 3, the hidden mirror
func _scriptorium() -> void:
	c.begin("Scriptorium")
	var cen: Vector2 = SCRIPTORIUM[0]
	var flag: String = AREA_SCRIPT_CLASS.MIRRORS[2]
	for y in [-5.0, 0.0, 5.0]:
		var p := S(cen.x - 2.0, cen.y + y)
		c.prop("Echo_Lectern", p, RIGHT)
		c.occupy(p, 1.2)
	for y in [-6.0, 6.0]:
		c.prop("Echo_Archive_Shelf", S(cen.x - 9.4, cen.y + y), RIGHT, 1.0, {"fade": true})
	c.prop("Echo_Archive_Shelf", S(cen.x + 3.0, cen.y + 9.4), DOWN, 1.0, {"fade": true})
	stilled("Scriptorium", Vector2(cen.x + 3.5, cen.y - 1.0), 6.0, flag)
	mirror_switch(Vector2(cen.x - 8.0, cen.y), cen, flag,
		"The scriptorium's mirror turns from the wall. Its beam crosses the lecterns, the stilled air runs on, and beyond the reflecting gallery the Glass Door's lock glows.")
	# the hidden mirror in the shelves' shadow on the north wall (S5)
	mirror_switch(Vector2(cen.x - 5.0, cen.y + 8.2), cen, AREA_SCRIPT_CLASS.ALCOVE_FLAG,
		"A little hand-mirror, hung where no one would look. Turned, it throws a thread of light right across the galleries – and far to the east an iron door unbolts.",
		"Turn the small mirror")
	lamp(S(cen.x + 6.0, cen.y - 7.0), S(cen.x, cen.y), true, 1.0, 1.8, 8.0)
	c.pack("scriptorium", S(cen.x + 3.0, cen.y + 3.0), E(["echo_scribe", "memory_weaver", "archive_warden"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})


# ----------------------------------------------------------------- the reliquary (S5)
func _reliquary() -> void:
	c.begin("Reliquary")
	var cen: Vector2 = RELIQUARY[0]
	var door := S(cen.x - 6.0, cen.y)
	c.door(LayoutDoor.Model.IRON, door, LEFT, E([AREA_SCRIPT_CLASS.ALCOVE_FLAG]),
		"An iron door with a bronze eye in its lock plate, closed. A thread of light could open it – but from where?",
		"A thread of light strikes the bronze eye. It opens, and the door with it.")
	c.prop("Echo_Memory_Crystal", S(cen.x + 3.5, cen.y + 3.5), 10.0, 0.8, {"none": true}, 0.0)
	c.prop("Echo_Mirror_Shards", S(cen.x + 3.0, cen.y - 3.5), 140.0, 0.8, {"none": true}, 0.0)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, S(cen.x + 2.0, cen.y + s * 2.0), LEFT)
	c.light(S(cen.x + 1.0, cen.y) + Vector3(0, 1.8, 0), 1.0, 6.0, MEMORY, false)
	c.occupy(S(cen.x, cen.y), 5.0)


# ----------------------------------------------------------------- the glass stair (north): the Glass Door
func _glass_stair() -> void:
	c.begin("GlassStair")
	var cen: Vector2 = STAIR[0]
	var flags: Array[String] = E([AREA_SCRIPT_CLASS.MIRRORS[2], AREA_SCRIPT_CLASS.MIRRORS[3]])
	_mirror_lock(Vector2(cen.x, cen.y - 8.0), DOWN, flags,
		"The Glass Door: its lattice is mirror-glass, and in it you stand already on the far side. Two lenses wait for light – the scriptorium's mirror and the reflecting gallery's.",
		"Light runs through the glass lattice; it folds back, and cold air sighs up from the stair beyond.")
	stilled("StairWay", Vector2(cen.x, cen.y - 15.0), 5.5)
	c.pack("stair_guard", S(cen.x, cen.y - 18.0), E(["archive_warden", "mirror_shade", "memory_weaver"]), 4, 2.5,
		{"rare_chance": 0.25, "min_magic": 1})
	c.spawn("from_hall", S(cen.x, cen.y), DOWN)
	c.prop("Echo_Stairs", S(cen.x, cen.y + 5.5), DOWN, 1.0, {"none": true})
	c.point(LayoutPoint.Kind.PORTAL, S(cen.x, cen.y + 5.0), UP, {"target_area": "hall_of_reflections",
		"target_spawn": "from_galleries", "label": "The Hall of Reflections (the glass stair)", "model": "none"})
	c.light(S(cen.x, cen.y + 5.0) + Vector3(0, 2.0, 0), 1.6, 8.0, LAMPLIGHT, false)
	c.occupy(S(cen.x, cen.y + 4.0), 3.5)
	for s in [-1.0, 1.0]:
		wall_mirror(Vector2(cen.x + s * 6.0, cen.y + 4.0), Vector2(cen.x, cen.y), 1.1)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, 50), Vector2(116, 140), DOWN)
	for r in [LANDING, PORTRAITS, WEST, EAST, REFLECTING, SCRIPTORIUM, RELIQUARY, STAIR]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("echo_marble", S(cen.x, cen.y), size + Vector2(1, 1), DOWN, 1, 0.8)
	for seg in [[Vector2(0, -13), Vector2(0, 96)], [Vector2(-23, 32), Vector2(23, 32)], [Vector2(-25, 72), Vector2(23, 72)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("echo_marble", S(a.x, a.y), S(b.x, b.y), DOOR, 1, 0.4)
	c.ground("echo_dust", S(PORTRAITS[0].x, PORTRAITS[0].y), Vector2(10, 8), DOWN + 20.0, 2, 2.0)
	c.ground("echo_dust", S(SCRIPTORIUM[0].x - 5.0, SCRIPTORIUM[0].y), Vector2(7, 14), DOWN, 2, 1.5)
