extends RegionComposition
## FP-09e: Thornwatch, the hub of Region II (REGION_BLOODWOOD §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- thornwatch
##
## A palisaded woodcutters' outpost in a clearing at the edge of the Bloodwood (radius 21 m). Screen
## directions (north = up):
##   north      the grove shrine (a cut bloodwood stump in a ring of mossy stones); Grovekeeper Seren
##   east       the woodcutters' hall: the smithy and the woodpiles
##   west       Old Tamsin's caravan (trader), who came east with the wagons
##   south      the watch fire: the stash chest, refugees' tents
##   centre     the waypoint
##   south-west the gate back down the east road to Ashfall Camp
##   north-east the gate into the Bleeding Glade
##   north-west the coast road gate (FP-10d): to Saltmere Landing, Region III, once the Mother has fallen
## Outside: the Bloodwood presses against the palisade – blood trees, thickets, giant trees, roots.

const SCENE := "res://scenes/world/thornwatch.tscn"
const AREA_SCRIPT := "res://scripts/world/thornwatch.gd"
const ROOT_NAME := "Thornwatch"
const SEED := 7713

## Palisade radius and the half-width of a gate's wing stubs.
const R := 21.0
const GATE_WING := 6.1
## Screen angles of the two gates.
const GATE_NE := 45.0
const GATE_SW := 225.0
## FP-10d: the coast road gate (north-north-west), cut into the composed ring last.
const GATE_COAST := 118.0


## Screen angle → the composer's ring angle (world, 0 = +X).
static func A(screen_deg: float) -> float:
	return screen_deg + 45.0


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := BLOODWOOD.duplicate()
	# the outpost's clearing lets more light in than the deep wood
	look["fog_density"] = 0.014
	look["sun_energy"] = 1.0
	look["ambient_energy"] = 0.6
	look["ground_size"] = Vector2(80, 80)
	look["ground_center"] = Vector3.ZERO
	# the ring plus the two gate roads, 4 m out each way
	look["bounds"] = Rect2(-22.5, -26.5, 45.0, 53.0)
	c.look(look)
	_palisade()
	_shrine()
	_hall()
	_caravan()
	_watch_fire()
	_square()
	_spawns()
	_outside()
	_ground()
	_coast_road()


# ----------------------------------------------------------------- the ring and its two gates
func _palisade() -> void:
	c.begin("Palisade")
	var inset := sqrt(R * R - GATE_WING * GATE_WING)
	var half := rad_to_deg(asin(GATE_WING / R))
	for g in [GATE_NE, GATE_SW]:
		var gate := P(g, inset)
		var gyaw := LayoutComposer.face(gate, Vector3.ZERO)
		c.prop("Village_Palisade_Gate", gate, gyaw)
		c.door(LayoutDoor.Model.WOOD, gate, gyaw, [], "The gate is barred.", "")
		for s in [-1.0, 1.0]:
			c.light(LayoutComposer.at(gate, gyaw, Vector3(s * 2.95, 3.1, 0.95)), 1.5, 6.0)
	c.point(LayoutPoint.Kind.PORTAL, P(GATE_NE, R + 2.6), LayoutComposer.face(P(GATE_NE, R), Vector3.ZERO),
		{"target_area": "glade", "target_spawn": "from_thornwatch", "label": "The Bleeding Glade", "model": "none"})
	c.point(LayoutPoint.Kind.PORTAL, P(GATE_SW, R + 2.6), LayoutComposer.face(P(GATE_SW, R), Vector3.ZERO),
		{"target_area": "hub", "target_spawn": "from_thornwatch", "label": "Ashfall Camp (the east road)", "model": "none"})
	# two arcs of palisade between the gates
	c.chain_ring("Village_Palisade", Vector3.ZERO, R, A(GATE_NE) + half, A(GATE_SW) - half, 4.1)
	c.chain_ring("Village_Palisade", Vector3.ZERO, R, A(GATE_SW) + half, A(GATE_NE) + 360.0 - half, 4.1)
	c.begin("Towers")
	for ang in [135.0, -45.0]:
		var p := P(ang, 17.0)
		c.prop("Village_Watchtower", p, LayoutComposer.face(p, Vector3.ZERO))


# ----------------------------------------------------------------- north: the grove shrine
func _shrine() -> void:
	c.begin("Shrine")
	var pos := S(-1.0, 11.5)
	c.point(LayoutPoint.Kind.SHRINE, pos, DOWN, {"model": "Blood_Stump"})
	c.light(pos + Vector3(0, 1.4, 0), 1.2, 6.0, FUNGUS, false)
	for i in 7:
		var a := 90.0 + 360.0 * float(i) / 7.0 + c.rng.randf_range(-6.0, 6.0)
		if absf(wrapf(a - 270.0, -180.0, 180.0)) < 30.0:
			continue  # the gap towards the square
		var p := P(a, 3.4, Vector2(-1.0, 11.5))
		c.prop("Blood_Rock_Moss", p, c.rng.randf() * 360.0, c.rng.randf_range(0.42, 0.55))
	c.npc("seren", S(2.6, 9.6), LayoutComposer.face(S(2.6, 9.6), Vector3.ZERO) + 10.0)
	c.prop("Blood_Fungus_A", S(-4.6, 13.8), 30.0, 0.8, {"none": true})
	c.prop("Blood_Fungus_B", S(3.2, 14.2), 200.0, 0.8, {"none": true})
	c.occupy(pos, 4.5)


# ----------------------------------------------------------------- east: the woodcutters' hall
func _hall() -> void:
	c.begin("Hall")
	var pos := S(13.0, -1.0)
	var yaw := DOWN
	c.prop("Village_Smithy", pos, yaw)
	c.point(LayoutPoint.Kind.SMITHY, LayoutComposer.at(pos, yaw, Vector3(0.25, 0, 2.75)), yaw, {"model": "none"})
	c.light(LayoutComposer.at(pos, yaw, Vector3(1.45, 1.25, -1.0)), 2.2, 7.0)
	c.occupy(pos, 4.6)
	c.prop("Village_Woodpile", LayoutComposer.at(pos, yaw, Vector3(-5.4, 0, -0.4)), yaw + 90.0)
	c.prop("Village_Woodpile", LayoutComposer.at(pos, yaw, Vector3(-5.6, 0, 2.0)), yaw + 84.0, 0.9)
	c.prop("Blood_Log", LayoutComposer.at(pos, yaw, Vector3(4.6, 0, 1.6)), yaw + 12.0, 0.75)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.2, 0, -0.9)), 20.0)


# ----------------------------------------------------------------- west: the caravan
func _caravan() -> void:
	c.begin("Caravan")
	var pos := S(-13.0, -1.5)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.3, 5.5, LANTERN, false)
	c.occupy(pos, 3.6)
	c.prop("Village_Cart", LayoutComposer.at(pos, yaw, Vector3(-1.2, 0, -4.6)), yaw + 20.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.3, 0, 0.6)), yaw + 5.0)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-2.2, 0, -0.6)), 40.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(2.6, 0, -3.0)), 0.0)


# ----------------------------------------------------------------- south: the watch fire and the stash
func _watch_fire() -> void:
	c.begin("WatchFire")
	var fire := S(2.0, -11.0)
	campfire(fire, 3)
	c.point(LayoutPoint.Kind.STASH, S(-3.2, -9.4), LayoutComposer.face(S(-3.2, -9.4), Vector3.ZERO))
	for p in [S(7.0, -12.2), S(-1.6, -15.0)]:
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Sacks", S(5.2, -8.4), 120.0)
	c.prop("Village_Crate", S(-5.4, -11.6), 15.0)
	c.occupy(fire, 3.5)


# ----------------------------------------------------------------- centre: the waypoint
func _square() -> void:
	c.begin("Square")
	var wp := S(0.0, 1.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, DOWN)
	c.occupy(wp, 3.5)
	c.prop("Village_Signpost", S(5.6, 4.6), LEFT + 20.0)
	c.prop("Village_Well", S(-6.0, 4.0), 18.0)
	for p in [S(7.5, 7.5), S(-7.5, -7.5)]:  # lantern posts along the gate road
		c.prop("Blood_Lantern", p, LayoutComposer.face(p, Vector3.ZERO), 0.85)
		c.light(p + Vector3(0, 2.5, 0), 1.0, 5.0, Color(1.0, 0.92, 0.7), false)


func _spawns() -> void:
	c.begin("Spawns")
	c.spawn("default", S(-1.5, -3.0), UP)
	c.spawn("from_camp", P(GATE_SW, 16.0), 0.0)
	c.spawn("from_glade", P(GATE_NE, 16.0), 0.0)


# ----------------------------------------------------------------- outside the palisade: the wood presses in
func _outside() -> void:
	c.begin("Outside")
	var none := {"none": true}
	c.occupy(Vector3.ZERO, R + 1.5)
	for g in [GATE_NE, GATE_SW]:  # the gate roads stay clear
		for r in [R + 4.0, R + 9.0, R + 15.0]:
			c.occupy(P(g, r), 4.5)
	for a in [0.0, 18.0, 70.0, 95.0, 115.0, 160.0, 180.0, 200.0, 250.0, 275.0, 300.0, 340.0]:
		var p := P(a + c.rng.randf_range(-5.0, 5.0), 32.0 + c.rng.randf_range(-2.0, 4.0))
		if c.is_free(p, 3.0):
			c.prop("Blood_Tree_Giant", p, c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.0), none)
			c.occupy(p, 5.0)
	var ring := Vector4(0, 0, R + 2.0, 42.0)
	c.scatter(["Blood_Tree_A", "Blood_Tree_B"], 30, ring, 4.5, {"col": none, "scale": Vector2(0.85, 1.2)})
	c.scatter(["Blood_Thicket"], 14, ring, 4.0, {"col": none})
	c.scatter(["Blood_Roots", "Blood_Log", "Blood_Stump"], 14, ring, 3.0, {"col": none})
	c.scatter(["Blood_Rock_Moss"], 8, ring, 3.5, {"col": none, "scale": Vector2(0.6, 1.1)})
	c.scatter(["Blood_Fungus_A", "Blood_Fungus_B"], 10, Vector4(0, 0, R + 2.0, 30.0), 3.0, {"col": none})
	# stumps inside the ring: the woodcutters cleared this ground
	c.scatter(["Blood_Stump"], 5, Vector4(0, 0, 9.0, 18.5), 3.0, {"col": {}})
	c.scatter(["Village_Fence_Broken"], 3, Vector4(0, 0, 10.0, 18.0), 4.0, {"col": none})


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("bloodsoil", Vector3.ZERO, Vector2(110, 110))
	c.ground("moss", Vector3.ZERO, Vector2(46, 46), 45.0 + 10.0, 1, 6.0)
	c.ground("earth", Vector3.ZERO, Vector2(30, 28), 45.0 - 8.0, 2, 4.5)
	for a in [30.0, 100.0, 170.0, 240.0, 310.0]:
		c.ground("moss", P(a, 34.0), Vector2(c.rng.randf_range(16.0, 22.0), c.rng.randf_range(14.0, 20.0)),
			c.rng.randf() * 90.0, 1, 5.0)
	c.ground("flagstone", S(-1.0, 11.5), Vector2(8.5, 8.0), DOWN + 10.0, 3, 1.6)
	c.ground("setts", S(0.0, 1.0), Vector2(9.0, 8.0), DOWN + 17.0, 3, 2.6)
	c.path("leaf_path", P(GATE_SW, R + 6.0), P(GATE_NE, R + 6.0), 4.2, 2, 1.5)
	var sq := S(0.0, 1.0)
	c.path("road", sq, S(9.5, -1.0), 3.0, 2, 1.2)
	c.path("road", sq, S(-9.5, -1.5), 3.0, 2, 1.2)
	c.path("road", sq, S(1.0, -8.0), 3.0, 2, 1.2)
	c.path("road", sq, S(-1.0, 8.0), 3.0, 2, 1.2)


# ----------------------------------------------------------------- FP-10d: the coast road to Saltmere Landing
## Composed last so every other placement (and the seeded RNG) stays as it was: the palisade modules and the
## outside props in the gate's way are taken out again, then the gate, its road and the portal are added.
func _coast_road() -> void:
	var gate := P(GATE_COAST, sqrt(R * R - GATE_WING * GATE_WING))
	var road_end := P(GATE_COAST, R + 18.0)
	for gname in ["Palisade", "Towers", "Outside"]:
		var g := c.composed.get_node_or_null(gname)
		if g == null:
			continue
		for n in g.get_children():
			var p := (n as Node3D).position
			var clear := 4.3 if gname == "Palisade" else 5.0  # a module centred within 4.3 m lies in the gate span
			if n is LayoutProp and _dist_to_segment(p, gate, road_end) < clear:
				g.remove_child(n)
				n.free()
	c.begin("CoastRoad")
	var gyaw := LayoutComposer.face(gate, Vector3.ZERO)
	c.prop("Village_Palisade_Gate", gate, gyaw)
	c.door(LayoutDoor.Model.WOOD, gate, gyaw, [], "The gate is barred.", "")
	for s in [-1.0, 1.0]:
		c.light(LayoutComposer.at(gate, gyaw, Vector3(s * 2.95, 3.1, 0.95)), 1.5, 6.0)
	c.point(LayoutPoint.Kind.PORTAL, P(GATE_COAST, R + 2.6), LayoutComposer.face(P(GATE_COAST, R), Vector3.ZERO),
		{"target_area": "saltmere", "target_spawn": "from_thornwatch", "label": "Saltmere Landing (the coast road)",
		"model": "none", "requires_flag": "thornheart_defeated",
		"locked_text": "The coast road is choked with thorns while the Mother lives."})
	c.spawn("from_saltmere", P(GATE_COAST, 16.0), 0.0)
	c.prop("Village_Signpost", P(GATE_COAST - 14.0, R + 1.8), LEFT + 30.0, 0.9, {"none": true})
	c.path("leaf_path", P(GATE_COAST, R - 1.0), road_end, 3.8, 2, 1.4)


static func _dist_to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ap := Vector2(p.x - a.x, p.z - a.z)
	var t := clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (ap - ab * t).length()
