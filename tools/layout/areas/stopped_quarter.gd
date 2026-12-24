extends "res://tools/layout/echo_city.gd"
## FP-12e: the Stopped Quarter (REGION_CITY_OF_ECHOES §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- stopped_quarter --fresh
##
## 112 × 112 m of the clockmakers' quarter, levels 22–23. Blocks of hollow workshops (echo_city.gd) leave a 12 m
## street from the west (the way in from the Hollow Boulevards) to the east, crossed by a lane running south and,
## narrower, north to the bell court. Screen directions (north = up):
##   west        the road in from the Hollow Boulevards; stilled time half-way along the street, and north of it
##               the west tower's court and its clock hand (`stopped_quarter_hand_west`)
##   south       the lane down to a dead end; stilled time, the south tower's court east of it
##               (`stopped_quarter_hand_south`); the hidden workshop (S5) west of it, opened by the clockwork at the
##               lane's end (`stopped_quarter_alcove`)
##   east        the street's end; stilled time, the east tower's court south of it (`stopped_quarter_hand_east`)
##   north       the archive gate into the bell court (needs all three hands): stilled time until the quarter
##               restarts (`stopped_quarter_time_restarted`), Bellwarden Ossory and his wardens; beyond the court the
##               road to the Great Archive (FP-12g)
## About fifty clockwork hounds, wardens, scribes, citizens and shades in twelve packs, plus Ossory's crew.

const SCENE := "res://scenes/world/stopped_quarter.tscn"
const AREA_SCRIPT := "res://scripts/world/stopped_quarter.gd"
const ROOT_NAME := "StoppedQuarter"
const SEED := 2141
const AREA_SCRIPT_CLASS := preload("res://scripts/world/stopped_quarter.gd")

const AREA := Rect2(-56, -56, 112, 112)
## Half the main street's and the south lane's width; half the north lane's (the archive gate's) width.
const ST := 6.0
const LANE := 4.4
## The bell court (screen rect), the archive gate on its south side, the road to the Great Archive beyond it.
const COURT := Rect2(-18, 22, 36, 26)
const GATE := Vector2(0, 21)
const ARCHIVE := Vector2(0, 53)
const ENTRY := Vector2(-52, 0)
## The three towers' side courts (12 × 12 m off the streets): the court, where the street's stilled time lies,
## the side the court opens to (outward from the street, the way the tower faces back).
const WEST_COURT := Rect2(-36, 6, 12, 12)
const SOUTH_COURT := Rect2(6, -40, 12, 12)
const EAST_COURT := Rect2(30, -18, 12, 12)
const WEST_STILL := Vector2(-30, 0)
const SOUTH_STILL := Vector2(0, -34)
const EAST_STILL := Vector2(36, 0)
## The hidden workshop (S5): its court west of the south lane and its gate on the lane.
const ALCOVE := Rect2(-18, -45, 12, 8)
const ALCOVE_FLAG := "stopped_quarter_alcove"
const ALCOVE_CLOCK := Vector2(0, -53)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ECHOES.duplicate()
	look.merge(screen_bounds(AREA, 10.0))
	look.merge({"fog_density": 0.016, "ambient_energy": 0.46}, true)
	c.look(look)
	city_bounds = AREA
	_blocks()
	_entry()
	_crossing()
	var hands := AREA_SCRIPT_CLASS.HANDS
	_tower_court("West", WEST_COURT, Vector2(0, 1), hands[0], WEST_STILL)
	_tower_court("South", SOUTH_COURT, Vector2(1, 0), hands[1], SOUTH_STILL)
	_tower_court("East", EAST_COURT, Vector2(0, -1), hands[2], EAST_STILL)
	_bell_court()
	_archive_road()
	_alcove()
	_east_end()
	build_blocks(0.14)
	_workshops()
	_packs()
	_outside()
	_ground()


# ----------------------------------------------------------------- the blocks of hollow workshops
func _blocks() -> void:
	var e := 70.0
	# north-west: round the west tower's court and the bell court's west side
	add_block(Rect2(-e, ST, WEST_COURT.position.x + e, e - ST))
	add_block(Rect2(WEST_COURT.end.x, ST, -LANE - WEST_COURT.end.x, COURT.position.y - ST))
	add_block(Rect2(WEST_COURT.position.x, WEST_COURT.end.y, COURT.position.x - WEST_COURT.position.x, e - WEST_COURT.end.y))
	add_block(Rect2(COURT.position.x, COURT.end.y, -4.0 - COURT.position.x, e - COURT.end.y))
	# north-east: the bell court's east side and the street's north front
	add_block(Rect2(LANE, ST, e - LANE, COURT.position.y - ST))
	add_block(Rect2(COURT.end.x, ST, e - COURT.end.x, e - ST))
	add_block(Rect2(4.0, COURT.end.y, COURT.end.x - 4.0, e - COURT.end.y))
	# south-east: round the south and east towers' courts
	add_block(Rect2(ST, SOUTH_COURT.end.y, EAST_COURT.position.x - ST, -ST - SOUTH_COURT.end.y))
	add_block(Rect2(ST, -e, SOUTH_COURT.size.x, SOUTH_COURT.position.y + e))
	add_block(Rect2(SOUTH_COURT.end.x, -e, EAST_COURT.position.x - SOUTH_COURT.end.x, e - 18.0))
	add_block(Rect2(EAST_COURT.position.x, -e, EAST_COURT.size.x, EAST_COURT.position.y + e))
	add_block(Rect2(EAST_COURT.end.x, -e, e - EAST_COURT.end.x, e - ST))
	# south-west: round the hidden workshop
	add_block(Rect2(-e, ALCOVE.end.y, e - ST, -ST - ALCOVE.end.y))
	add_block(Rect2(-e, -e, ALCOVE.position.x + e, ALCOVE.end.y + e))
	add_block(Rect2(ALCOVE.position.x, -e, ALCOVE.size.x, ALCOVE.position.y + e))


# ----------------------------------------------------------------- west: the road in from the Hollow Boulevards
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x + 3.0, ENTRY.y), RIGHT)
	c.spawn("from_boulevards", S(ENTRY.x + 3.0, ENTRY.y), RIGHT)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x - 2.5, ENTRY.y), LEFT, {"target_area": "hollow_boulevards",
		"target_spawn": "from_quarter", "label": "The Hollow Boulevards", "model": "none"})
	lamp(S(ENTRY.x + 1.0, ENTRY.y + ST - 1.2), S(ENTRY.x + 1.0, ENTRY.y), true)
	lamp(S(ENTRY.x + 1.0, ENTRY.y - ST + 1.2), S(ENTRY.x + 1.0, ENTRY.y), false)
	c.prop("Village_Signpost", S(ENTRY.x + 5.0, ENTRY.y - 3.8), RIGHT + 20.0, 0.9)
	c.occupy(S(ENTRY.x + 2.0, ENTRY.y), 5.0)


# ----------------------------------------------------------------- centre: the crossing and its fallen clock face
func _crossing() -> void:
	c.begin("Crossing")
	c.prop("Echo_Clock_Gears", S(-3.0, 3.6), DOWN + 10.0, 0.9, {"none": true}, 0.0)
	c.prop("Echo_Statue", S(ST - 1.6, -ST + 1.6), LayoutComposer.face(S(ST - 1.6, -ST + 1.6), S(0, 0)), 0.85)
	c.prop("Echo_Rubble", S(-3.5, -2.5), 30.0, 1.0, {"none": true}, 0.0)
	c.point(LayoutPoint.Kind.SIGN, S(-ST + 1.4, -ST + 1.2), RIGHT, {"label": "Read the guild notice",
		"text": "BY ORDER OF THE BELLWARDEN: NO CLOCK IN THE QUARTER SHALL BE WOUND UNTIL THE GREAT BELL HAS STRUCK. The bell has not struck. Below, scratched into the paper: three hands, three towers. Start them and he must ring."})
	c.light(S(0, 0) + Vector3(0, 4.0, 0), 1.1, 9.0, MEMORY, false)
	c.occupy(S(0, 0), 4.0)


## A tower's side court: its clock tower at the back facing the street, the clock hand (switch) before it, a lit
## lamp, spilled gears; and the stilled time on the street in front of it, which the hand lets run on.
func _tower_court(label: String, r: Rect2, out: Vector2, flag: String, still: Vector2) -> void:
	c.begin(label + "Tower")
	var ctr := r.get_center()
	var back := ctr + out * (r.size.x * 0.5 - 3.0)
	var street := ctr - out * (r.size.x * 0.5 + 3.0)
	var face_street := LayoutComposer.face(S(back.x, back.y), S(street.x, street.y))
	c.prop("Echo_Clock_Tower", S(back.x, back.y), face_street, 0.85, {"fade": true})
	var hand := ctr - out * 0.4
	var hp := S(hand.x, hand.y)
	c.point(LayoutPoint.Kind.SWITCH, hp, LayoutComposer.face(hp, S(street.x, street.y)), {"style": LayoutPoint.SwitchStyle.CLOCK,
		"flag": flag, "label": "Restart the %s tower's clock" % label.to_lower(),
		"text": "The wheels bite and the pendulum swings. High above, the %s tower's hands jerk forward, and in the street the hanging dust falls." % label.to_lower()})
	c.occupy(hp, 2.0)
	var side := out.orthogonal()
	lamp(S(ctr.x + side.x * 4.2 - out.x * 3.5, ctr.y + side.y * 4.2 - out.y * 3.5), hp, true, 0.9)
	for s in [-1.0, 1.0]:
		var g: Vector2 = ctr + side * s * 3.8 + out * 2.0
		c.prop("Echo_Rubble", S(g.x, g.y), c.rng.randf() * 360.0, 0.9, {"none": true}, 0.0)
	c.prop("Echo_Column_Broken", S(ctr.x - side.x * 4.2 - out.x * 3.0, ctr.y - side.y * 4.2 - out.y * 3.0), c.rng.randf() * 360.0, 0.8)
	c.ground("echo_flagstone", S(ctr.x, ctr.y), r.size - Vector2(1.0, 1.0), DOWN, 2, 0.6)
	stilled(label + "Street", still, 9.0, flag)


# ----------------------------------------------------------------- north: the archive gate, the bell court, Ossory
func _bell_court() -> void:
	c.begin("BellCourt")
	var hands: Array[String] = []
	hands.assign(AREA_SCRIPT_CLASS.HANDS)
	var g := S(GATE.x, GATE.y)
	c.door(LayoutDoor.Model.ARCHIVE, g, DOWN, hands,
		"The archive gate: a veil of stilled air hangs between its bronze leaves, and the clock above it stands at the hour the city fell. Three towers' clocks still hold it – west, south and east.",
		"The third tower strikes, and the gate's clock answers: its hands spin, the veil thins to nothing and the bronze leaves slide back.")
	lamp(S(GATE.x - LANE + 0.9, GATE.y - 3.5), S(GATE.x, GATE.y - 3.5), true, 0.9)
	lamp(S(GATE.x + LANE - 0.9, GATE.y - 3.5), S(GATE.x, GATE.y - 3.5), false, 0.9)
	c.occupy(g, 4.0)
	var ctr := COURT.get_center()
	var cp := S(ctr.x, ctr.y)
	# the great bell's tower at the court's head, gears spilled round it
	# (west of the road on to the Great Archive, which leaves the court's head in the middle)
	var bell := Vector2(ctr.x - 11.0, COURT.end.y - 3.5)
	c.prop("Echo_Clock_Tower", S(bell.x, bell.y), DOWN + 15.0, 1.25, {"fade": true})
	c.prop("Echo_Clock_Gears", S(bell.x + 5.6, bell.y - 0.5), DOWN - 20.0, 1.0)
	c.prop("Echo_Clock_Gears", S(ctr.x + 11.0, bell.y - 0.5), DOWN + 25.0, 1.0)
	for s in [-1.0, 1.0]:
		c.prop("Echo_Statue", S(ctr.x + s * 13.5, COURT.position.y + 4.0), LayoutComposer.face(S(ctr.x + s * 13.5, COURT.position.y + 4.0), cp), 0.9)
		c.prop("Echo_Column_Broken", S(ctr.x + s * 14.0, ctr.y + 6.0), c.rng.randf() * 360.0, 1.0)
		c.prop("Echo_Statue_Fallen", S(ctr.x + s * 8.0, ctr.y - 4.5), c.rng.randf() * 360.0, 1.0, {"none": true}, 0.0)
	# the court's stilled time: it lies until the quarter restarts
	var restarted: String = AREA_SCRIPT_CLASS.RESTARTED
	stilled("BellCourt", ctr, 15.0, restarted)
	for s in [-1.0, 1.0]:
		stilled("BellCourtSide%d" % int(s), Vector2(ctr.x + s * 12.5, ctr.y + 2.0), 6.0, restarted)
	c.marker(LayoutEncounter.new(), "Ossory", S(ctr.x, ctr.y + 4.0), DOWN, {
		"encounter_id": AREA_SCRIPT_CLASS.OSSORY, "enemies": E(["archive_warden"]), "count": 1, "rarity": 2,
		"unique_name": "Bellwarden Ossory", "extra_modifiers": 1, "defeat_flag": AREA_SCRIPT_CLASS.OSSORY_DEFEATED,
		"drop_quest_item": "hour_key"})
	c.pack("bellwarden_crew", S(ctr.x, ctr.y - 3.0), E(["archive_warden", "clockwork_hound", "echo_scribe"]), 5, 4.0,
		{"min_magic": 2, "rare_chance": 0.1})
	c.light(S(ctr.x, bell.y - 3.0) + Vector3(0, 5.0, 0), 1.6, 12.0, MEMORY, false)
	c.ground("echo_marble", cp, COURT.size - Vector2(1.0, 1.0), DOWN, 2, 0.6)
	c.occupy(cp, 12.0)


# ----------------------------------------------------------------- beyond the bell court: the road to the Great Archive (FP-12g)
func _archive_road() -> void:
	c.begin("ArchiveRoad")
	var a := S(ARCHIVE.x, ARCHIVE.y)
	c.prop("Echo_Arch", S(ARCHIVE.x, ARCHIVE.y + 1.5), DOWN, 0.85, {"fade": true})
	# FP-12g: the road on to the Great Archive (its gate, inside, asks for the Hour Key and the Silvered Eye)
	c.point(LayoutPoint.Kind.PORTAL, a, DOWN, {"target_area": "great_archive", "target_spawn": "from_quarter",
		"label": "The Great Archive (the archive road)", "model": "none"})
	c.spawn("from_archive", S(ARCHIVE.x, ARCHIVE.y - 4.0), DOWN)
	lamp(S(ARCHIVE.x - 2.9, ARCHIVE.y - 3.0), S(ARCHIVE.x, ARCHIVE.y - 3.0), true, 0.9)  # FP-12g: a lamp lights the road on
	c.ground("echo_flagstone", S(ARCHIVE.x, (COURT.end.y + AREA.end.y) * 0.5), Vector2(7.0, AREA.end.y - COURT.end.y + 2.0), DOWN, 2, 0.6)
	c.occupy(a, 3.0)


# ----------------------------------------------------------------- south-west: the hidden workshop and its clockwork (S5)
func _alcove() -> void:
	c.begin("HiddenWorkshop")
	var mid := Vector2(ALCOVE.end.x, ALCOVE.get_center().y)
	var door := S(mid.x - 0.6, mid.y)
	c.door(LayoutDoor.Model.IRON, door, RIGHT, E([ALCOVE_FLAG]),
		"A workshop's iron shutter, its bolts driven by a little escapement that stopped with the rest. Its chain runs down the lane, south.",
		"Far down the lane the clockwork ticks; the escapement here answers, and the shutter's bolts draw back one by one.")
	var inner := ALCOVE.get_center() + Vector2(-1.0, 0)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, S(inner.x - 2.5, inner.y + s * 1.8), RIGHT)
	c.prop("Echo_Clock_Gears", S(inner.x + 3.0, ALCOVE.position.y + 2.0), UP, 0.8, {"none": true}, 0.0)
	c.prop("Echo_Memory_Crystal", S(inner.x + 2.0, inner.y + 2.2), 20.0, 0.6, {"none": true}, 0.0)
	c.ground("echo_marble", S(inner.x, inner.y), ALCOVE.size - Vector2(1.0, 1.0), DOWN, 3, 0.5)
	c.light(S(inner.x, inner.y) + Vector3(0, 2.4, 0), 0.9, 5.5, MEMORY, false)
	c.occupy(S(inner.x, inner.y), 4.5)
	# the clockwork at the lane's end that drives the shutter
	var k := S(ALCOVE_CLOCK.x, ALCOVE_CLOCK.y)
	c.point(LayoutPoint.Kind.SWITCH, k, UP, {"style": LayoutPoint.SwitchStyle.CLOCK, "flag": ALCOVE_FLAG,
		"label": "Wind the shutter's clockwork",
		"text": "The little clock ticks again. Its chain jerks taut, and up the lane an iron shutter rattles."})
	lamp(S(ALCOVE_CLOCK.x + 3.8, ALCOVE_CLOCK.y + 0.5), k, true, 0.9)
	c.occupy(k, 2.0)
	c.pack("lane_end", S(0, -47), E(["clockwork_hound", "archive_warden"]), 4, 3.0, {"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- east: the street's end under a fallen tower
func _east_end() -> void:
	c.begin("EastEnd")
	c.prop("Echo_Clock_Tower", S(AREA.end.x + 2.0, 1.0), LEFT, 1.1, {"fade": true})
	c.prop("Echo_Column_Broken", S(50.0, 3.5), 40.0, 1.0)
	c.prop("Echo_Statue_Fallen", S(47.0, -3.0), 130.0, 1.1, {"none": true}, 0.0)
	stilled("EastEnd", Vector2(48.0, 0), 7.0)


# ----------------------------------------------------------------- the streets: workshop dressing and lamps
func _workshops() -> void:
	c.begin("Workshops")
	lamp_row(Vector2(-46, 0), Vector2(-8, 0), ST - 1.2, 12.0, 0)
	lamp_row(Vector2(8, 0), Vector2(44, 0), ST - 1.2, 12.0, 0)
	lamp_row(Vector2(0, -8), Vector2(0, -44), ST - 1.2, 12.0, 0)
	# gear wheels and masonry spilled out of the workshops' doors
	for v in [Vector2(-42, -4.2), Vector2(-18, 4.2), Vector2(14, -4.3), Vector2(24, 4.2), Vector2(-4.3, -22),
			Vector2(4.3, -46), Vector2(42, 4.3)]:
		var piece: String = ["Echo_Rubble", "Echo_Clock_Gears", "Echo_Rubble", "Echo_Column_Broken"][c.rng.randi() % 4]
		var yaw := DOWN if v.y < 0.0 and absf(v.x) > 6.0 else UP if absf(v.x) > 6.0 else (RIGHT if v.x < 0.0 else LEFT)
		c.prop(piece, S(v.x, v.y), yaw + c.rng.randf_range(-15.0, 15.0), 0.8,
			{"none": true} if piece == "Echo_Rubble" else {}, 0.0)


# ----------------------------------------------------------------- monsters (about fifty; Ossory's crew and the lane end above)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_street", Vector2(-37, 0), ["hollow_citizen", "clockwork_hound"], 4],
		["west_still", Vector2(-22, 1), ["clockwork_hound", "echo_scribe"], 4],
		["west_tower", Vector2(-30, 10), ["archive_warden", "hollow_citizen"], 4],
		["crossing", Vector2(-8, -1), ["hollow_citizen", "mirror_shade", "clockwork_hound"], 5],
		["north_lane", Vector2(0, 11), ["archive_warden", "memory_weaver"], 4],
		["south_lane", Vector2(0, -18), ["clockwork_hound", "memory_weaver"], 5],
		["south_tower", Vector2(11, -34), ["archive_warden", "echo_scribe"], 4],
		["south_still", Vector2(0, -28), ["mirror_shade", "hollow_citizen"], 4],
		["east_street", Vector2(18, 0), ["clockwork_hound", "hollow_citizen", "echo_scribe"], 5],
		["east_tower", Vector2(36, -9), ["archive_warden", "clockwork_hound"], 4],
		["east_end", Vector2(42, 1), ["mirror_shade", "memory_weaver", "clockwork_hound"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.1})


# ----------------------------------------------------------------- beyond the bounds: towers in the haze
func _outside() -> void:
	c.begin("Outside")
	for v in [Vector2(-22, 72), Vector2(24, 74), Vector2(-74, 26), Vector2(-76, -28), Vector2(74, 30), Vector2(76, -26),
			Vector2(-26, -76), Vector2(28, -74)]:
		var piece: String = ["Echo_Clock_Tower", "Echo_Clock_Tower", "Echo_Facade", "Echo_Facade_Ruin"][c.rng.randi() % 4]
		c.prop(piece, S(v.x, v.y), LayoutComposer.face(S(v.x, v.y), Vector3.ZERO), c.rng.randf_range(1.2, 1.6), {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: setts on the streets, dust in the corners
func _ground() -> void:
	c.begin("Ground")
	c.ground("echo_dust", S(0, 0), Vector2(180, 180), DOWN)
	c.ground("echo_cobble", S(0, 0), Vector2(AREA.size.x + 10.0, ST * 2.0 + 1.0), DOWN, 1, 1.0)
	c.ground("echo_cobble", S(0, (AREA.position.y + COURT.position.y) * 0.5), Vector2(ST * 2.0 + 1.0, COURT.position.y - AREA.position.y + 6.0), DOWN, 1, 1.0)
	c.ground("echo_flagstone", S(0, 0), Vector2(10.0, 10.0), DOWN, 2, 1.0)
	for i in 9:
		var q := Vector2(c.rng.randf_range(-50.0, 50.0), c.rng.randf_range(-50.0, 50.0))
		if in_block(q):
			continue
		c.ground("echo_dust", S(q.x, q.y), Vector2(c.rng.randf_range(4.0, 8.0), c.rng.randf_range(3.0, 6.0)), c.rng.randf() * 90.0, 2, 2.0)
