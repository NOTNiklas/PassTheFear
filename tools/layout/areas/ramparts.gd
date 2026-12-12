extends RegionComposition
## VS-01f: The Broken Ramparts (REGION_ASHMARK §3.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- ramparts --fresh
##
## The outer wall ring of the old fortress, level 5: three walled courts stacked north, joined by
## gatehouses. Screen directions (north = up); the player comes in from the Cinder Fields at the bottom:
##   outer gatehouse  the way back to the fields, the waypoint
##   outer bailey     the old barracks: tents, racks, a chest; Knight-Captain Ser Varrick
##   siege yard       burning siege wreckage (hazard), a shrine, the muster (an event); Dame Halsa
##   beacon terrace   the beacon (lit only once all three captains have fallen); Ser Odric; a chest
##   inner gate       an iron gate under the north gatehouse: it opens to the beacon's fire, and only
##                    for a bearer of the Keep Sigil. Beyond it the road to the Ashen Keep (VS-01g).
## Elite rules: every pack has at least one magic monster; each Knight-Captain is a named rare Ashbound
## Knight with an extra modifier. Their flags (ramparts_captain_1..3) unlock the beacon.

const SCENE := "res://scenes/world/ramparts.tscn"
const AREA_SCRIPT := "res://scripts/world/ramparts.gd"
const ROOT_NAME := "Ramparts"
const SEED := 7411

const AREA := Rect2(-34, -10, 68, 124)
## Inner faces of the side walls (screen x) and the cross wall lines (screen y).
const SIDE := 32.0
const LINES := [0.0, 36.0, 72.0, 106.0]
const GATE_HALF := 7.4  # half the gatehouse width
const WALL_STEP := 7.8  # a Fort_Wall piece is 8 m long
const BRAZIER := Color(1.0, 0.55, 0.25)

const CAPTAINS := [
	["captain_1", "Ser Varrick the Unburned", Vector2(17, 25)],
	["captain_2", "Dame Halsa of the Cinder Oath", Vector2(-18, 62)],
	["captain_3", "Ser Odric Ashveil", Vector2(16, 93)],
]
const BEACON := Vector2(-16, 95)
const BEACON_FLAG := "ramparts_beacon_lit"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := ASHMARK.duplicate()
	look["fog_density"] = 0.018
	look["fog_color"] = Color(0.2, 0.12, 0.09)
	look["sun_color"] = Color(1.0, 0.68, 0.48)
	look["sun_energy"] = 0.85
	look["ambient_color"] = Color(0.38, 0.32, 0.34)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_walls()
	_outer_gate()
	_bailey()
	_siege_yard()
	_terrace()
	_inner_gate()
	_captains()
	_ground()


## A typed enemy id list.
static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- walls
## Fort_Wall pieces along the screen segment a → b. `yaw`: the pieces' facing (screen yaw constant).
## `breach`: chance per piece of a Fort_Wall_Breach instead (a narrow gap in the middle).
func wall_run(a: Vector2, b: Vector2, yaw: float, breach: float = 0.0) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, int(ceil(length / WALL_STEP)))
	for i in n:
		var p := a.lerp(b, (float(i) + 0.5) / float(n))
		var name := "Fort_Wall_Breach" if c.rng.randf() < breach else "Fort_Wall"
		c.prop(name, S(p.x, p.y), yaw + (180.0 if c.rng.randf() < 0.5 and name == "Fort_Wall" else 0.0), 1.0,
			{"fade": true})


func _walls() -> void:
	c.begin("Walls")
	var wx := SIDE + 1.8
	# side walls between the corner towers
	for i in LINES.size() - 1:
		var y0: float = LINES[i] + 4.0
		var y1: float = LINES[i + 1] - 4.0
		wall_run(Vector2(-wx, y0), Vector2(-wx, y1), RIGHT)
		wall_run(Vector2(wx, y0), Vector2(wx, y1), LEFT)
	# cross walls with a gatehouse in the middle; the second line is breached in places
	for i in LINES.size():
		var y: float = LINES[i] + 1.2
		var breach := 0.35 if i == 1 else 0.0
		wall_run(Vector2(-wx + 3.6, y), Vector2(-GATE_HALF, y), DOWN, breach)
		wall_run(Vector2(GATE_HALF, y), Vector2(wx - 3.6, y), DOWN, breach)
		c.prop("Fort_Gatehouse", S(0.0, LINES[i] + 1.2), DOWN, 1.0, {"fade": true})
		for sx in [-wx, wx]:
			c.prop("Fort_Tower", S(sx, y), c.rng.randf() * 360.0, 1.0, {"fade": true})
	# banners on the inner faces of the cross walls, braziers at the gate passages
	for i in range(1, LINES.size()):
		var y: float = LINES[i] - 1.0
		for sx in [-20.0, 20.0]:
			c.prop("Fort_Banner", S(sx, y), DOWN, 1.0)
		for sx in [-4.2, 4.2]:
			c.prop("Brazier", S(sx, y - 2.4), 0.0, 1.1)
			c.light(S(sx, y - 2.4) + Vector3(0, 1.7, 0), 1.8, 8.0, BRAZIER, true)
	for k in 9:
		var y := float(k) * 13.0 + 2.0
		for sx in [-SIDE - 7.0, SIDE + 7.0]:
			c.prop(["Nature_Rock_Ash", "Nature_Cliff_A", "Nature_Tree_Charred_A"][c.rng.randi() % 3],
				S(sx + c.rng.randf_range(-2.0, 2.0), y + c.rng.randf_range(-3.0, 3.0)), c.rng.randf() * 360.0,
				c.rng.randf_range(0.9, 1.3), {"none": true})


# ----------------------------------------------------------------- courts
func _outer_gate() -> void:
	c.begin("OuterGate")
	c.spawn("default", S(0.0, 6.0), UP)
	c.spawn("from_fields", S(0.0, 6.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0.0, -6.5), DOWN, {"target_area": "fields", "target_spawn": "from_ramparts",
		"label": "The Cinder Fields", "model": "none"})
	c.point(LayoutPoint.Kind.WAYPOINT, S(8.0, 6.5), DOWN)
	c.occupy(S(8.0, 6.5), 3.0)
	c.occupy(S(0.0, 4.0), 4.0)
	for p in [Vector2(-7, -5), Vector2(8, -6), Vector2(-11, -8)]:
		c.prop(["Nature_Rock_Ash", "Rock_A", "Pillar_Broken"][c.rng.randi() % 3], S(p.x, p.y), c.rng.randf() * 360.0,
			c.rng.randf_range(0.9, 1.2))


func _bailey() -> void:
	c.begin("OuterBailey")
	# the old barracks along the west wall: tents, crates, barrels, a weapon rack of broken pillars
	for p in [Vector2(-24, 12), Vector2(-24, 22), Vector2(-15, 29)]:
		c.prop(["Tent", "Village_Tent"][c.rng.randi() % 2], S(p.x, p.y), RIGHT + c.rng.randf_range(-15.0, 15.0))
	for p in [Vector2(-18, 9), Vector2(-19.5, 10.5), Vector2(-27, 30), Vector2(-10, 31)]:
		c.prop(["Crate", "Barrel", "Village_Sacks"][c.rng.randi() % 3], S(p.x, p.y), c.rng.randf() * 360.0)
	campfire(S(-16.0, 18.0), 3, 0.9)
	c.point(LayoutPoint.Kind.CHEST, S(-27.0, 26.0), RIGHT)
	c.occupy(S(-27.0, 26.0), 2.0)
	# the east side: training yard with broken pillars, stairs up to the wall walk
	for p in [Vector2(10, 14), Vector2(15, 18), Vector2(20, 13)]:
		c.prop(["Pillar_Broken", "Pillar"][c.rng.randi() % 2], S(p.x, p.y), c.rng.randf() * 360.0)
	c.prop("Fort_Stairs", S(SIDE - 2.0, 18.0), LEFT)
	c.prop("Bones", S(6.0, 22.0), 30.0, 1.0, {"none": true})
	c.prop("Village_Cart_Broken", S(24.0, 6.5), 70.0)
	c.pack("bailey_west", S(-9.0, 15.0), E(["skeleton", "skeleton_archer", "ashbound_knight"]), 5, 3.0,
		{"min_magic": 1, "rare_chance": 0.1})
	c.pack("bailey_east", S(15.0, 17.0), E(["ashbound_knight", "skeleton"]), 4, 2.5, {"min_magic": 1})


func _siege_yard() -> void:
	c.begin("SiegeYard")
	# siege wreckage burning in the middle of the yard
	var fire := Vector2(9.0, 51.0)
	c.marker(LayoutHazard.new(), "Hazard_SiegeFire", S(fire.x, fire.y), 0.0, {"circle": true, "size": Vector2(5.0, 5.0)})
	c.ground("embers", S(fire.x, fire.y), Vector2(7.0, 6.5), 20.0, 3, 1.4)
	c.occupy(S(fire.x, fire.y), 2.5)
	for p in [Vector2(5.5, 48.5), Vector2(12.5, 54.0), Vector2(7.0, 55.5)]:
		c.prop("Nature_Log", S(p.x, p.y), c.rng.randf() * 360.0, 1.1, {"none": true})
	c.prop("Village_Cart_Broken", S(14.0, 47.5), 30.0)
	c.prop("Village_Wagon_Trader", S(24.0, 60.0), RIGHT + 20.0)
	for p in [Vector2(-6, 42), Vector2(25, 41), Vector2(-26, 50)]:
		c.prop(["Wall_Broken", "Pillar_Broken"][c.rng.randi() % 2], S(p.x, p.y), c.rng.randf() * 360.0)
	c.prop("Fort_Stairs", S(-SIDE + 2.0, 46.0), RIGHT)
	c.point(LayoutPoint.Kind.SHRINE, S(-24.0, 41.0), RIGHT)
	c.occupy(S(-24.0, 41.0), 2.5)
	for p in [Vector2(-3, 64), Vector2(3, 39), Vector2(20, 66)]:
		c.prop("Bones", S(p.x, p.y), c.rng.randf() * 360.0, 1.0, {"none": true})
	# the muster: the yard's dead form ranks when the player reaches its centre
	var ev := c.marker(LayoutEvent.new(), "Event_SiegeMuster", S(-2.0, 55.0), 0.0, {"event_id": "siege_muster",
		"radius": 8.0, "wave_delay": 2.0, "start_text": "Horns sound from the walls – the garrison musters!",
		"done_text": "The yard falls quiet."}) as LayoutEvent
	c.wave(ev, S(-10.0, 60.0), {"encounter_id": "muster_wave_1", "enemies": E(["skeleton", "skeleton_archer"]),
		"count": 6, "spread": Vector2(3.5, 3.0)})
	c.wave(ev, S(6.0, 63.0), {"encounter_id": "muster_wave_2", "enemies": E(["ashbound_knight", "skeleton"]),
		"count": 4, "rarity": 1, "spread": Vector2(3.0, 3.0)})
	c.pack("yard_east", S(20.0, 44.0), E(["skeleton_archer", "cultist"]), 5, 3.0, {"min_magic": 1})


func _terrace() -> void:
	c.begin("BeaconTerrace")
	# the beacon on a paved platform in the north-west
	c.ground("flagstone", S(BEACON.x, BEACON.y), Vector2(10.0, 9.0), DOWN, 3, 1.2)
	c.point(LayoutPoint.Kind.SWITCH, S(BEACON.x, BEACON.y), DOWN, {"style": LayoutPoint.SwitchStyle.BEACON,
		"flag": BEACON_FLAG, "label": "Light the beacon",
		"requires_flag": "ramparts_captain_1,ramparts_captain_2,ramparts_captain_3",
		"locked_text": "The beacon's oil lies under three captains' seals. The Knight-Captains still hold the walls.",
		"text": "Fire climbs the old beacon. Below the keep, the inner gate's counterweights shudder loose."})
	c.occupy(S(BEACON.x, BEACON.y), 3.0)
	for p in [Vector2(-4.5, -3.5), Vector2(4.5, -3.5)]:
		c.prop("Pillar", S(BEACON.x + p.x, BEACON.y + p.y), 0.0, 0.9)
	c.prop("Fort_Stairs", S(SIDE - 2.0, 82.0), LEFT)
	c.point(LayoutPoint.Kind.CHEST, S(26.0, 100.0), LEFT)
	c.occupy(S(26.0, 100.0), 2.0)
	for p in [Vector2(-24, 78), Vector2(4, 84), Vector2(-6, 100)]:
		c.prop(["Pillar_Broken", "Wall_Broken", "Bones"][c.rng.randi() % 3], S(p.x, p.y), c.rng.randf() * 360.0)
	c.pack("terrace_south", S(-4.0, 80.0), E(["ashbound_knight", "skeleton_archer", "bone_sentinel"]), 5, 3.0,
		{"min_magic": 1, "rare_chance": 0.12})


func _inner_gate() -> void:
	c.begin("InnerGate")
	var flags: Array[String] = [BEACON_FLAG]
	c.door(LayoutDoor.Model.IRON, S(0.0, LINES[3] - 2.8), DOWN, flags,
		"The inner gate will not move. The beacon must burn, and the gate answers only to the Keep Sigil.",
		"The beacon's fire and the sigil's mark – the inner gate rises.", "keep_sigil")
	c.spawn("from_keep", S(0.0, 99.0), DOWN)
	c.point(LayoutPoint.Kind.SIGN, S(0.0, 111.0), DOWN, {"label": "Read the marker",
		"text": "The road climbs to the Ashen Keep. Its doors are barred for now."})
	c.light(S(0.0, 110.0) + Vector3(0, 3.0, 0), 1.4, 7.0, BRAZIER, false)


func _captains() -> void:
	c.begin("Captains")
	for i in CAPTAINS.size():
		var cap: Array = CAPTAINS[i]
		var at: Vector2 = cap[2]
		c.marker(LayoutEncounter.new(), "Captain_%d" % (i + 1), S(at.x, at.y), DOWN, {
			"encounter_id": cap[0], "enemies": E(["ashbound_knight"]), "count": 1, "rarity": 2,
			"unique_name": cap[1], "extra_modifiers": 1, "defeat_flag": "ramparts_" + cap[0]})
		c.occupy(S(at.x, at.y), 2.5)
		var guard := at + Vector2(-3.5 if at.x > 0.0 else 3.5, -3.0)
		c.pack(cap[0] + "_guard", S(guard.x, guard.y), E(["ashbound_knight", "skeleton"]), 3, 2.0, {"min_magic": 1})
		c.prop("Fort_Banner", S(at.x + 2.0, at.y + 3.0), DOWN, 1.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("earth", S(0.0, 52.0), Vector2(84.0, 136.0), DOWN)
	for i in LINES.size() - 1:
		var y0: float = LINES[i]
		var y1: float = LINES[i + 1]
		c.ground("cobble", S(0.0, (y0 + y1) * 0.5), Vector2(SIDE * 2.0 - 2.0, y1 - y0 - 3.0),
			DOWN + c.rng.randf_range(-2.0, 2.0), 1, 3.0)
	for p in [[Vector2(-14, 18), Vector2(12, 9)], [Vector2(9, 51), Vector2(16, 12)], [Vector2(14, 92), Vector2(12, 10)],
			[Vector2(-20, 62), Vector2(10, 9)]]:
		c.ground("scorch", S(p[0].x, p[0].y), p[1], c.rng.randf() * 90.0, 2, 3.0)
	c.path("road", S(0.0, -10.0), S(0.0, 113.0), 5.0, 2, 1.5)
