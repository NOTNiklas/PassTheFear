extends RegionComposition
## VS-01d: The Cinder Fields (REGION_ASHMARK §3.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- fields
##
## 110 × 150 m of burned farmland north of Ashfall Camp, levels 2–3. Screen directions (north = up):
##   south      the road in from the camp gate
##   road       south → north through two burned farmsteads (west and east), each with a pack and a chest
##   centre     Hollowbrook: eight burned houses round a square, the well, the bell tower, the waypoint;
##              the warning bell starts "The Warning Bell" (3 waves from the pyres, a reward chest)
##   west       the road to the Cursed Forest
##   north-west the mine entrance (rockfall until VS-01e opens The Smoldering Mines)
##   north-east the ruined outer gatehouse of the ramparts (rubble until VS-01f)
## Cliffs (north and west) and charred woods (east and south) close the borders.

const SCENE := "res://scenes/world/fields.tscn"
const AREA_SCRIPT := "res://scripts/world/fields.gd"
const ROOT_NAME := "Fields"
const SEED := 5309

## The playable rectangle in screen metres.
const AREA := Rect2(-55, -75, 110, 150)
## The village square.
const HB := Vector2(0, 4)

## Road waypoints (screen): camp → square → fork → mines / ramparts; the forest branch.
const ROAD := [Vector2(0, -76), Vector2(-4, -50), Vector2(3, -24), Vector2(0, -6)]
const NORTH := [Vector2(0, 14), Vector2(-3, 30), Vector2(-14, 48), Vector2(-34, 66)]
const NE := [Vector2(-3, 30), Vector2(14, 46), Vector2(36, 66)]
const WEST := [Vector2(-12, 4), Vector2(-32, 10), Vector2(-56, 8)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ASHMARK.duplicate()
	look["fog_density"] = 0.016
	look.merge(screen_bounds(AREA, 2.0))
	c.look(look)
	_hollowbrook()
	_farm_west()
	_farm_east()
	_exits()
	_borders()
	_packs()
	_dressing()
	_ground()


# ----------------------------------------------------------------- Hollowbrook
func _hollowbrook() -> void:
	c.begin("Hollowbrook")
	var sq := S(HB.x, HB.y)
	# the bell tower on the north side of the square, the warning bell at its foot
	var tower := S(HB.x + 5.0, HB.y + 9.5)
	c.prop("Village_BellTower", tower, DOWN)
	c.point(LayoutPoint.Kind.SWITCH, S(HB.x + 2.2, HB.y + 6.0), DOWN, {"style": LayoutPoint.SwitchStyle.BELL,
		"flag": "fields_bell_rung", "label": "Ring the warning bell",
		"text": "The bell's voice rolls over the dead fields. The pyres flare, and the ash begins to move."})
	c.prop("Village_Well", S(HB.x - 3.0, HB.y + 1.0), 20.0)
	c.point(LayoutPoint.Kind.WAYPOINT, S(HB.x - 6.5, HB.y - 6.5), DOWN)
	c.occupy(S(HB.x - 6.5, HB.y - 6.5), 3.0)
	c.occupy(sq, 6.5)
	# eight burned houses round the square, doors towards it, two gaps for the roads
	var houses := [[20.0, 17.0], [60.0, 19.0], [112.0, 18.0], [150.0, 17.5], [205.0, 18.5], [240.0, 17.0],
		[300.0, 18.0], [338.0, 17.5]]
	for h in houses:
		var p := P(h[0], h[1], HB)
		var name := "Village_House_Burned" if c.rng.randf() < 0.75 else "Village_House_Small"
		c.prop(name, p, LayoutComposer.face(p, sq) + c.rng.randf_range(-12.0, 12.0))
	# walls and a chimney between the houses
	for w in [[40.0, 19.5], [130.0, 20.0], [222.0, 20.0], [318.0, 19.5]]:
		var p := P(w[0], w[1], HB)
		c.prop(["Village_Wall_Burned", "Village_Wall_Window"][c.rng.randi() % 2], p, LayoutComposer.face(p, sq) + 90.0)
	c.prop("Village_Chimney", P(176.0, 22.0, HB), 0.0, 1.0, {"none": true})
	# the event: pyres round the square spit out three waves of risen dead
	var ev := c.marker(LayoutEvent.new(), "Event_WarningBell", sq, 0.0, {"event_id": "warning_bell",
		"start_flag": "fields_bell_rung", "radius": 16.0, "wave_delay": 2.5,
		"start_text": "The dead answer the bell!", "done_text": "Hollowbrook falls silent again."}) as LayoutEvent
	var pyres: Array[Vector3] = []
	for a in [45.0, 135.0, 225.0, 315.0]:
		var p := P(a, 10.0, HB)
		pyres.append(p)
		campfire(p, 0, 1.35)
		c.prop("Nature_Log", p + Vector3(0.9, 0, 0.4), c.rng.randf() * 360.0, 0.8, {"none": true})
	var waves := [
		[["skeleton", "ghoul"], 6, 0],
		[["skeleton", "skeleton_archer", "ghoul"], 7, 0],
		[["cultist", "skeleton", "ashen_chanter"], 7, 1],
	]
	for i in waves.size():
		var w: Array = waves[i]
		for k in 2:  # each wave rises from two pyres
			var p: Vector3 = pyres[(i + k * 2) % pyres.size()]
			var n: int = int(w[1]) / 2 + (int(w[1]) % 2 if k == 0 else 0)
			var en: Array[String] = []
			en.assign(w[0])
			c.wave(ev, p, {"encounter_id": "bell_wave_%d" % (i + 1), "enemies": en, "count": n,
				"rarity": int(w[2]) if k == 0 else 0, "spread": Vector2(2.0, 2.0)})


# ----------------------------------------------------------------- farmsteads
func _farm_west() -> void:
	c.begin("FarmWest")
	var o := Vector2(-28, -40)
	var house := S(o.x - 4.0, o.y + 3.0)
	c.prop("Village_House_Long", house, RIGHT + 8.0)
	c.prop("Village_Haystack", S(o.x + 6.0, o.y + 7.0), 0.0)
	c.prop("Village_Haystack", S(o.x + 8.5, o.y + 4.0), 40.0, 0.85)
	c.prop("Village_Cart_Broken", S(o.x + 7.0, o.y - 4.0), 120.0)
	c.prop("Village_Woodpile", S(o.x - 3.0, o.y - 5.5), DOWN)
	c.line("Village_Fence_Broken", S(o.x - 12.0, o.y - 10.0), S(o.x + 12.0, o.y - 10.0), 2.6, {"skip": 0.3, "turn": 8.0})
	c.line("Village_Fence_Broken", S(o.x + 13.0, o.y - 8.0), S(o.x + 13.0, o.y + 12.0), 2.6, {"skip": 0.35, "turn": 8.0})
	c.point(LayoutPoint.Kind.CHEST, S(o.x + 2.0, o.y + 8.5), DOWN)


func _farm_east() -> void:
	c.begin("FarmEast")
	var o := Vector2(30, -22)
	c.prop("Village_House_Burned", S(o.x + 3.0, o.y + 4.0), LEFT - 10.0)
	c.prop("Village_House_Burned", S(o.x - 6.0, o.y + 7.0), DOWN + 15.0)
	c.prop("Village_Haystack", S(o.x - 2.0, o.y - 5.0), 0.0, 0.9)
	c.prop("Village_Stall", S(o.x + 7.0, o.y - 4.0), LEFT)
	c.line("Village_Fence_Broken", S(o.x - 12.0, o.y - 9.0), S(o.x + 10.0, o.y - 11.0), 2.6, {"skip": 0.3, "turn": 10.0})
	c.point(LayoutPoint.Kind.CHEST, S(o.x - 1.0, o.y + 0.5), LEFT)
	# the barn burned down to embers: hazardous ground
	var pit := S(o.x + 9.0, o.y + 9.0)
	c.marker(LayoutHazard.new(), "Hazard_Embers", pit, 0.0, {"circle": true, "size": Vector2(5, 5)})
	c.light(pit + Vector3(0, 0.8, 0), 1.6, 6.0)
	c.ground("embers", pit, Vector2(7, 6), 20.0, 3, 1.6)
	for i in 4:  # the fallen beams of the barn
		var ang := TAU * float(i) / 4.0 + c.rng.randf_range(-0.4, 0.4)
		c.prop("Nature_Log", pit + Vector3(cos(ang), 0, sin(ang)) * 3.4, rad_to_deg(-ang) + c.rng.randf_range(60, 120),
			1.0, {"none": true}, 0.0)
	c.prop("Village_Wall_Burned", pit + Vector3(-2.0, 0, -3.6), LEFT + 10.0)
	c.occupy(pit, 3.0)


# ----------------------------------------------------------------- exits
func _exits() -> void:
	c.begin("Exits")
	# south: back to the camp
	c.spawn("default", S(0.0, -66.0), UP)
	c.spawn("from_camp", S(0.0, -66.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0.0, -73.0), UP, {"target_area": "hub", "target_spawn": "from_fields",
		"label": "Ashfall Camp", "model": "none"})
	c.prop("Village_Signpost", S(3.2, -63.0), UP)
	# west: the Cursed Forest
	c.spawn("from_forest", S(-48.0, 8.5), RIGHT)
	c.point(LayoutPoint.Kind.PORTAL, S(-53.5, 8.0), LEFT, {"target_area": "forest", "target_spawn": "default",
		"label": "The Cursed Forest", "model": "none"})
	c.prop("Village_Signpost", S(-44.0, 11.5), RIGHT)
	# north-west: the mine entrance, sealed until VS-01e
	var mine := S(-36.0, 69.0)
	c.prop("Mine_Entrance", mine, DOWN + 25.0)
	c.point(LayoutPoint.Kind.SIGN, S(-33.0, 63.0), DOWN, {"label": "Read the warning",
		"text": "A rockfall seals the old ember mine. Hesk in the camp swears there is another way down."})
	c.prop("Nature_Rock_Ash", S(-35.0, 66.0), 10.0, 1.2)
	c.prop("Nature_Rock_Ash", S(-37.5, 65.5), 80.0, 0.9)
	c.prop("Mine_Cart", S(-30.0, 61.0), 30.0)
	var ra := S(-30.0, 57.0)
	var rb := S(-34.5, 66.0)
	c.line("Mine_Rails", ra, rb, 3.4, {"col": {"none": true}, "rot": LayoutComposer.face(ra, rb)})
	c.prop("Mine_Lantern", S(-29.5, 64.5), DOWN)
	c.light(S(-29.5, 64.5) + Vector3(0, 2.2, 0), 1.2, 5.0, LANTERN, false)
	c.spawn("from_mines", S(-31.0, 57.0), DOWN)
	# north-east: the outer gatehouse of the ramparts, choked with rubble until VS-01f
	var gh := S(36.0, 70.0)
	c.prop("Fort_Gatehouse", gh, DOWN - 20.0)
	c.prop("Fort_Wall_Breach", S(26.0, 72.0), DOWN - 10.0)
	c.prop("Fort_Wall", S(46.0, 66.0), DOWN - 35.0)
	c.prop("Nature_Rock_Ash", S(35.0, 66.5), 0.0, 1.3)
	c.prop("Nature_Rock_Ash", S(37.5, 67.0), 120.0, 1.1)
	c.point(LayoutPoint.Kind.SIGN, S(33.0, 62.0), DOWN, {"label": "Read the marker",
		"text": "Rubble fills the old gate. Beyond it the Broken Ramparts climb towards the Ashen Keep."})
	c.spawn("from_ramparts", S(31.0, 58.0), DOWN)


# ----------------------------------------------------------------- borders
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 3.0
	var x1 := AREA.end.x + 3.0
	var y0 := AREA.position.y - 3.0
	var y1 := AREA.end.y + 3.0
	# cliffs: north (gaps at the two exits) and west (gap at the forest road)
	border([Vector2(x0, y1), Vector2(-46.0, y1)], 9.0, ["Nature_Cliff_A", "Nature_Cliff_B"], true, 3.0)
	border([Vector2(-26.0, y1 + 1.0), Vector2(24.0, y1 + 1.0)], 9.0, ["Nature_Cliff_A", "Nature_Cliff_B"], true, 3.0)
	border([Vector2(x0, y1), Vector2(x0, 16.0)], 9.0, ["Nature_Cliff_A", "Nature_Cliff_B"], true, 3.0)
	border([Vector2(x0, 1.0), Vector2(x0, y0)], 9.0, ["Nature_Cliff_A", "Nature_Cliff_B"], true, 3.0)
	# charred woods: east and south (gap for the camp road)
	var trees := ["Nature_Tree_Charred_A", "Nature_Tree_Charred_B", "Nature_Tree_Charred_A", "Nature_Rock_Ash"]
	border([Vector2(x1, y1), Vector2(x1, y0)], 3.0, trees, true, 2.5)
	border([Vector2(x1 - 5.0, y1 - 4.0), Vector2(x1 - 7.0, 20.0), Vector2(x1 - 4.0, y0 + 4.0)], 6.5, trees, true, 3.0)
	border([Vector2(x0, y0), Vector2(-7.0, y0)], 3.0, trees, true, 2.5)
	border([Vector2(7.0, y0), Vector2(x1, y0)], 3.0, trees, true, 2.5)
	# beyond the borders: more woods and rocks so the camera never sees the edge of the world
	_screen_scatter(["Nature_Tree_Charred_A", "Nature_Tree_Charred_B", "Nature_Rock_Ash"], 30,
		Rect2(x1 + 2.0, y0 - 10.0, 18.0, y1 - y0 + 20.0), 5.0)
	_screen_scatter(["Nature_Tree_Charred_A", "Nature_Tree_Charred_B", "Nature_Rock_Ash"], 30,
		Rect2(x0 - 20.0, y0 - 18.0, x1 - x0 + 40.0, 16.0), 5.0)
	_screen_scatter(["Nature_Rock_Ash", "Nature_Tree_Charred_B"], 20, Rect2(x0 - 18.0, y0, 14.0, y1 - y0), 5.0)
	_screen_scatter(["Nature_Rock_Ash", "Nature_Tree_Charred_A"], 20, Rect2(x0, y1 + 3.0, x1 - x0, 14.0), 5.0)


## scatter() in a screen rectangle (the composer's Rect2 is in world space).
func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var name: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(name, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.25), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- monsters
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["road_south", Vector2(-3, -50), ["skeleton"], 4],
		["farm_west", Vector2(-24, -36), ["skeleton", "ghoul"], 5],
		["farm_east", Vector2(27, -20), ["cultist", "skeleton"], 5],
		["road_mid", Vector2(2, -28), ["skeleton_archer", "skeleton"], 4],
		["hb_west", Vector2(-21, 9), ["ghoul"], 5],
		["hb_east", Vector2(21, 12), ["skeleton", "skeleton_archer"], 5],
		["forest_road", Vector2(-40, 12), ["ghoul", "skeleton"], 4],
		["north", Vector2(-4, 33), ["cultist", "ashen_chanter"], 5],
		["mine_road", Vector2(-24, 52), ["skeleton", "skeleton_archer"], 5],
		["rampart_road", Vector2(22, 50), ["skeleton", "cultist"], 6],
	]
	for p in list:
		var en: Array[String] = []
		en.assign(p[2])
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), en, int(p[3]), 3.0, {"rare_chance": 0.12 if p[0] == "rampart_road" else 0.06})


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	# keep the roads clear
	for line in [ROAD, NORTH, NE, WEST]:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			for t in 8:
				var p := a.lerp(b, float(t) / 7.0)
				c.occupy(S(p.x, p.y), 3.5)
	var field := Rect2(AREA.position + Vector2(4, 4), AREA.size - Vector2(8, 8))
	_screen_scatter(["Nature_Tree_Charred_A", "Nature_Tree_Charred_B"], 34, field, 7.0, {"col": {}})
	_screen_scatter(["Nature_Rock_Ash"], 18, field, 5.0, {"col": {}})
	_screen_scatter(["Nature_Stump", "Nature_Log"], 22, field, 3.5, {"col": {}})
	_screen_scatter(["Nature_Shrub_Dead"], 45, field, 2.0, none)
	_screen_scatter(["Village_Fence_Broken"], 10, field, 4.0, none)
	_screen_scatter(["Village_Grave"], 6, Rect2(-18, 22, 14, 8), 2.5, {"col": {}})
	_screen_scatter(["Village_Haystack"], 4, field, 8.0, {"col": {}})
	_screen_scatter(["Village_Cart_Broken"], 2, field, 8.0, {"col": {}})
	_screen_scatter(["Village_Wall_Burned"], 5, field, 8.0, {"col": {}})
	_screen_scatter(["Bones"], 26, field, 3.0, none)
	_screen_scatter(["Nature_Rock_Ash", "Nature_Stump"], 16, field, 4.0, {"col": {}})
	_screen_scatter(["Village_Sacks", "Village_Barrel", "Village_Crate"], 12, field, 5.0, {"col": {}})
	_screen_scatter(["Gravestone"], 5, Rect2(-18, 22, 14, 8), 2.5, {"col": {}})


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("ash", S(0, 0), Vector2(150, 190), DOWN)
	for i in 14:
		var p := S(c.rng.randf_range(-50.0, 50.0), c.rng.randf_range(-70.0, 70.0))
		c.ground(["scorch", "earth", "scorch"][i % 3], p, Vector2(c.rng.randf_range(14.0, 28.0), c.rng.randf_range(12.0, 24.0)),
			c.rng.randf() * 90.0, 1, 5.0)
	for i in 6:
		var p := S(c.rng.randf_range(-45.0, 45.0), c.rng.randf_range(-60.0, 60.0))
		c.ground("embers", p, Vector2(c.rng.randf_range(4.0, 7.0), c.rng.randf_range(4.0, 6.0)), c.rng.randf() * 90.0, 2, 1.8)
	c.ground("earth", S(HB.x, HB.y), Vector2(40, 40), DOWN + 10.0, 2, 7.0)
	c.ground("setts", S(HB.x, HB.y), Vector2(17, 15), DOWN - 12.0, 4, 3.6)
	c.ground("earth", S(-28, -38), Vector2(24, 22), DOWN + 5.0, 2, 5.0)
	c.ground("earth", S(30, -19), Vector2(22, 20), DOWN - 8.0, 2, 5.0)
	for line in [ROAD, NORTH, NE, WEST]:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			c.path("road", S(a.x, a.y), S(b.x, b.y), 4.8, 3, 1.6)
