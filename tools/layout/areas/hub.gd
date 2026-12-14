extends RefCounted
## VS-01c: Ashfall Camp, the region hub (REGION_ASHMARK §3.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- hub
##
## The square of the burned chapel village, ringed by a timber palisade (radius 26 m). Directions are
## given on screen, as the player sees them (the camera looks at yaw 45°): S(x, y) turns "metres to the
## right, metres up the screen" into world space, so north is up the screen.
##
##   north      the chapel ruin, door to the east; the altar (save shrine) and Brother Caddoc inside
##   north-east the palisade gate (open): the road exit to the Cinder Fields
##   east       Hesk's smithy, open towards the square
##   south      Captain Marr's command tent and the stash chest
##   west       Old Tamsin's trading wagon with a stall
##   centre     the waypoint stone on a cobbled square
##   corners    soldiers' fire (SE), refugees' fire (SW), graves (NW); the spike's dev portals (SW) were
##              removed at VS acceptance
## Outside the palisade: the burned village (houses, walls, chimneys), charred woods, rocks, cliffs.

const SCENE := "res://scenes/world/hub.tscn"
const AREA_SCRIPT := "res://scripts/world/hub.gd"
const ROOT_NAME := "Hub"
const SEED := 4107

## Palisade radius; the gate stands on the chord whose ends (its wing stubs at ±6.1 m) meet the ring.
const R := 26.0
const GATE_WING := 6.1
## Screen angle of the gate (0 = right, 90 = up).
const GATE_AT := 45.0
## Yaws that turn a marker's front (+Z) to a screen direction.
const DOWN := 45.0
const RIGHT := 135.0
const UP := 225.0
const LEFT := -45.0
const WARM := Color(1.0, 0.62, 0.3)
const LANTERN := Color(1.0, 0.72, 0.42)

var c: LayoutComposer


## Screen metres (right, up) → world position.
static func S(sx: float, sy: float) -> Vector3:
	return Vector3((sx - sy) * 0.70710678, 0.0, (-sx - sy) * 0.70710678)


## Screen angle → the composer's ring angle (world, 0 = +X).
static func A(screen_deg: float) -> float:
	return screen_deg + 45.0


## Screen polar position (angle, radius) → world.
static func P(screen_deg: float, radius: float) -> Vector3:
	var a := deg_to_rad(screen_deg)
	return S(cos(a) * radius, sin(a) * radius)


func compose(comp: LayoutComposer) -> void:
	c = comp
	c.look({
		"background_color": Color(0.05, 0.04, 0.035),
		"fog_color": Color(0.16, 0.12, 0.1),
		"fog_density": 0.012,
		"ambient_color": Color(0.36, 0.33, 0.38),
		"ambient_energy": 0.5,
		"sun_color": Color(1.0, 0.8, 0.62),
		"sun_energy": 1.0,
		"sun_rotation": Vector3(-38, -50, 0),
		"ground_size": Vector2(64, 64),
		"ground_center": Vector3.ZERO,
		"bounds": Rect2(-27, -30.5, 54, 57.5),  # the gate road leads 4 m out to the exit
	})
	# buildings first: they claim their ground, the dressing scatters around them
	_gate_and_palisade()
	_chapel()
	_smithy()
	_trader()
	_command_tent()
	_square()
	_soldiers_corner()
	_refugees_corner()
	_graves()
	_spawns()
	_outside()
	_ground()
	_east_road()


# ----------------------------------------------------------------- the ring
func _gate_and_palisade() -> void:
	c.begin("Palisade")
	var inset := sqrt(R * R - GATE_WING * GATE_WING)
	var gate := P(GATE_AT, inset)
	var gyaw := LayoutComposer.face(gate, Vector3.ZERO)
	c.prop("Village_Palisade_Gate", gate, gyaw)
	# VS-01d: the gate stands open by day; the road beyond leads to the Cinder Fields
	c.door(LayoutDoor.Model.WOOD, gate, gyaw, [], "The gate is barred.", "")
	c.point(LayoutPoint.Kind.PORTAL, P(GATE_AT, R + 2.5), gyaw,
		{"target_area": "fields", "target_spawn": "from_camp", "label": "The Cinder Fields", "model": "none"})
	for s in [-1.0, 1.0]:
		c.light(LayoutComposer.at(gate, gyaw, Vector3(s * 2.95, 3.1, 0.95)), 1.7, 6.5)
	# the ring of modules from one wing stub round to the other
	var half := rad_to_deg(asin(GATE_WING / R))
	c.chain_ring("Village_Palisade", Vector3.ZERO, R, A(GATE_AT) + half, A(GATE_AT) + 360.0 - half, 4.1)
	# watchtowers inside the ring
	c.begin("Towers")
	for ang in [140.0, -45.0]:
		var p := P(ang, 21.8)
		c.prop("Village_Watchtower", p, LayoutComposer.face(p, Vector3.ZERO))


# ----------------------------------------------------------------- north: chapel and shrine
func _chapel() -> void:
	c.begin("Chapel")
	var pos := S(-2.0, 13.0)
	var yaw := RIGHT  # door to the east, the low broken wall towards the camera
	c.prop("Village_Chapel_Ruin", pos, yaw)
	var altar := LayoutComposer.at(pos, yaw, Vector3(0, 0, -6.2))
	c.point(LayoutPoint.Kind.SHRINE, altar, yaw, {"model": "Village_Shrine_Altar"})
	c.npc("caddoc", LayoutComposer.at(pos, yaw, Vector3(-2.0, 0, -4.4)), yaw + 25.0)
	c.occupy(pos, 9.5)
	# rubble and a fallen bell outside the door
	c.prop("Nature_Rock_Ash", LayoutComposer.at(pos, yaw, Vector3(5.2, 0, 3.6)), 30.0, 0.55)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-4.6, 0, 8.4)), 12.0)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-5.2, 0, 7.6)), 70.0)


# ----------------------------------------------------------------- east: smithy
func _smithy() -> void:
	c.begin("Smithy")
	var pos := S(17.0, -1.5)
	var yaw := DOWN  # open front towards the camera: hearth and anvil under the eave
	c.prop("Village_Smithy", pos, yaw)
	c.point(LayoutPoint.Kind.SMITHY, LayoutComposer.at(pos, yaw, Vector3(0.25, 0, 2.75)), yaw, {"model": "none"})
	c.npc("hesk", LayoutComposer.at(pos, yaw, Vector3(-1.0, 0, 1.05)), yaw + 15.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(1.45, 1.25, -1.0)), 2.4, 7.5)
	c.occupy(pos, 4.6)
	c.prop("Village_Woodpile", LayoutComposer.at(pos, yaw, Vector3(-5.6, 0, -0.6)), yaw + 90.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.4, 0, 1.4)), 20.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.9, 0, 0.5)), 75.0, 0.95)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(4.6, 0, -0.6)), yaw + 8.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(4.6, 0.82, -0.6)), yaw - 14.0, 0.92, {"none": true})
	c.prop("Mine_Ore", LayoutComposer.at(pos, yaw, Vector3(-4.6, 0, 2.2)), yaw + 40.0, 0.8)


# ----------------------------------------------------------------- west: trader
func _trader() -> void:
	c.begin("Trader")
	var pos := S(-17.0, -2.0)
	var yaw := DOWN  # shafts towards the camera, the fold-down counter (right side, +X) towards the square
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.3, 5.5, LANTERN, false)
	c.occupy(pos, 3.6)
	c.prop("Village_Stall", LayoutComposer.at(pos, yaw, Vector3(2.6, 0, -3.2)), RIGHT)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.3, 0, 0.6)), yaw + 5.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.4, 0, 1.5)), yaw - 20.0, 0.9)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-2.2, 0, -0.6)), 40.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(-0.6, 0, -2.9)), 0.0)


# ----------------------------------------------------------------- south: command tent and stash
func _command_tent() -> void:
	c.begin("Command")
	var pos := S(2.0, -16.0)
	var yaw := UP  # open front towards the square
	c.prop("Village_Tent_Command", pos, yaw)
	c.npc("captain_marr", LayoutComposer.at(pos, yaw, Vector3(2.3, 0, 6.3)), yaw - 10.0)
	c.point(LayoutPoint.Kind.STASH, LayoutComposer.at(pos, yaw, Vector3(-2.5, 0, 6.0)), yaw + 8.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0, 1.6, 1.0)), 1.2, 5.0, LANTERN, false)
	c.occupy(pos, 5.6)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(-4.2, 0, 3.8)), 10.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-4.4, 0, 2.7)), yaw + 4.0)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(4.4, 0, 3.2)), 200.0)


# ----------------------------------------------------------------- centre: waypoint square and the gate road
func _square() -> void:
	c.begin("Square")
	var wp := S(0.0, 1.5)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, DOWN)
	c.occupy(wp, 3.5)
	c.prop("Village_Well", S(-7.2, 3.4), 18.0)
	c.prop("Village_Signpost", S(8.2, 6.2), LEFT + 20.0)
	# lantern posts along the road from the gate
	for t in [0.3, 0.55, 0.8]:
		var p: Vector3 = S(4.0, 4.0).lerp(P(GATE_AT, 22.0), t) + S(-2.6, 2.6).normalized() * 2.8
		c.prop("Mine_Lantern", p, LEFT)
		c.light(p + Vector3(0, 2.2, 0), 1.0, 5.0, LANTERN, false)
	# supplies by the gate
	c.prop("Village_Cart", S(19.5, 10.5), 70.0)
	c.prop("Village_Haystack", S(15.5, 8.6), 0.0)
	c.prop("Village_Barrel", S(12.2, 15.8), 0.0)
	c.prop("Village_Barrel", S(12.9, 16.5), 0.0, 0.92)
	c.prop("Village_Crate", S(11.4, 16.6), 33.0)


# ----------------------------------------------------------------- corners
func _soldiers_corner() -> void:
	c.begin("Soldiers")
	var fire := S(9.4, -9.4)
	_campfire(fire, 3)
	for p in [S(13.6, -10.4), S(9.0, -14.2)]:
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Crate", S(12.6, -6.8), 12.0)
	c.prop("Village_Barrel", S(6.4, -12.2), 0.0)
	c.prop("Village_Barrel", S(6.9, -12.8), 0.0, 0.9)


func _refugees_corner() -> void:
	c.begin("Refugees")
	var fire := S(-8.5, -9.0)
	_campfire(fire, 2)
	for p in [S(-12.2, -10.6), S(-6.2, -13.2)]:
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Sacks", S(-10.6, -6.6), 120.0)
	c.prop("Village_Sacks", S(-11.3, -7.0), 35.0, 0.9)
	c.prop("Village_Fence_Broken", S(-13.6, -4.6), UP + 12.0)


func _campfire(pos: Vector3, seats: int) -> void:
	c.prop("Village_Campfire", pos, c.rng.randf() * 360.0)
	c.light(pos + Vector3(0, 1.0, 0), 2.6, 9.0)
	for i in seats:
		var ang := TAU * float(i) / float(seats) + c.rng.randf_range(-0.3, 0.3)
		var p := pos + Vector3(cos(ang), 0, sin(ang)) * 2.1
		c.prop("Nature_Log", p, rad_to_deg(-ang) + 90.0, 0.7, {"box": Vector3(3.2, 0.6, 0.6), "y": 0.3})


func _graves() -> void:
	c.begin("Graves")
	var k := 0
	for row in [4.8, 7.5]:
		for sx in [-18.0, -15.4, -12.8]:
			if k == 4:
				k += 1
				continue  # an open spot: one grave not yet dug
			c.prop("Village_Grave", S(sx + c.rng.randf_range(-0.3, 0.3), row), DOWN + c.rng.randf_range(-6.0, 6.0))
			k += 1
	c.prop("Nature_Tree_Charred_B", S(-20.6, 6.2), 40.0, 0.85)
	c.prop("Nature_Shrub_Dead", S(-16.6, 9.6), 0.0)
	c.prop("Village_Fence_Broken", S(-15.4, 3.1), DOWN + 4.0)


func _spawns() -> void:
	c.begin("Spawns")
	c.spawn("default", S(3.5, -3.5), UP)
	# the spike's test areas (forest, crucible, throne) are no longer linked from the camp (VS acceptance);
	# their own portals back still land here
	c.spawn("from_forest", P(205.0, 18.2), 0.0)
	c.spawn("from_crucible", P(225.0, 18.2), 0.0)
	c.spawn("from_throne", P(245.0, 18.2), 0.0)
	c.spawn("from_fields", P(GATE_AT, 20.5), 0.0)


# ----------------------------------------------------------------- outside the palisade
func _outside() -> void:
	c.begin("Outside")
	var none := {"none": true}
	c.occupy(Vector3.ZERO, R + 1.5)
	# the road on to the fields
	var road := [P(GATE_AT, R + 4.0), P(GATE_AT + 3.0, 36.0), P(GATE_AT + 1.0, 46.0), P(GATE_AT - 2.0, 58.0)]
	for p in road:
		c.occupy(p, 4.0)
	# the burned village around the camp
	for h in [[98.0, 36.0], [148.0, 35.0], [-100.0, 34.0], [12.0, 37.0], [178.0, 38.5], [-55.0, 39.0]]:
		var p := P(h[0], h[1])
		c.prop("Village_House_Burned", p, LayoutComposer.face(p, Vector3.ZERO) + c.rng.randf_range(-25.0, 25.0), 1.0, none)
		c.occupy(p, 5.0)
	for w in [[120.0, 33.0], [-75.0, 33.5], [30.0, 33.0], [200.0, 33.0]]:
		var p := P(w[0], w[1])
		c.prop("Village_Wall_Burned", p, LayoutComposer.face(p, Vector3.ZERO) + 90.0 + c.rng.randf_range(-15.0, 15.0), 1.0, none)
		c.occupy(p, 2.5)
	for ch in [[132.0, 41.0], [-20.0, 42.0]]:
		c.prop("Village_Chimney", P(ch[0], ch[1]), c.rng.randf() * 360.0, 1.0, none)
	# cliffs frame the far side (up the screen), where the camera looks furthest
	for a in [70.0, 92.0, 114.0, 136.0, 158.0, 180.0, 22.0]:
		var p := P(a, 51.0 + c.rng.randf_range(-2.0, 2.0))
		c.prop(["Nature_Cliff_A", "Nature_Cliff_B"][c.rng.randi() % 2], p, LayoutComposer.face(p, Vector3.ZERO), 1.15, none)
	# charred woods, rocks and dead brush
	var ring := Vector4(0, 0, R + 2.5, 52.0)
	c.scatter(["Nature_Tree_Charred_A", "Nature_Tree_Charred_B"], 26, ring, 5.0, {"col": none, "scale": Vector2(0.85, 1.25)})
	c.scatter(["Nature_Rock_Ash"], 12, ring, 4.0, {"col": none, "scale": Vector2(0.7, 1.4)})
	c.scatter(["Nature_Stump", "Nature_Log"], 12, ring, 3.0, {"col": none})
	c.scatter(["Nature_Shrub_Dead"], 22, ring, 2.0, {"col": none, "keep": 0.0})
	c.scatter(["Village_Fence_Broken"], 7, Vector4(0, 0, R + 3.0, 40.0), 5.0, {"col": none})
	c.scatter(["Village_Cart_Broken"], 1, Vector4(0, 0, R + 4.0, 34.0), 5.0, {"col": none})


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("ash", Vector3.ZERO, Vector2(140, 140))
	# trodden earth inside the ring, fraying into the ash at the palisade
	c.ground("earth", Vector3.ZERO, Vector2(56, 56), 45.0 + 12.0, 1, 7.0)
	# scorched patches and smouldering embers around the burned houses outside
	for a in [10.0, 70.0, 130.0, 190.0, 250.0, 310.0]:
		c.ground("scorch", P(a + c.rng.randf_range(-15.0, 15.0), 38.0 + c.rng.randf_range(-4.0, 6.0)),
			Vector2(c.rng.randf_range(16.0, 24.0), c.rng.randf_range(14.0, 22.0)), c.rng.randf() * 90.0, 1, 5.0)
	for a in [98.0, 148.0, -100.0]:
		c.ground("embers", P(a, 36.0) + Vector3(c.rng.randf_range(-2.0, 2.0), 0, c.rng.randf_range(-2.0, 2.0)),
			Vector2(7, 6), c.rng.randf() * 90.0, 2, 2.4)
	# the cobbled square round the waypoint and the chapel floor
	c.ground("setts", S(0.0, 1.0), Vector2(13, 11), DOWN + 17.0, 3, 3.8)
	c.ground("flagstone", S(-2.6, 13.0), Vector2(7.6, 16.5), RIGHT, 3, 1.2)
	c.ground("gravel", S(17.0, -1.5), Vector2(9.0, 7.5), LEFT, 2, 1.6)
	# roads: gate to square, square to each service, and on out to the fields
	var sq := S(0.0, 1.5)
	c.path("road", P(GATE_AT, R + 1.0), sq, 4.6, 2, 1.6)
	c.path("road", P(GATE_AT, R + 1.0), P(GATE_AT + 2.0, 62.0), 4.6, 2, 1.6)
	c.path("road", sq, S(13.0, -1.5), 3.4, 2, 1.4)
	c.path("road", sq, S(-12.8, -2.0), 3.4, 2, 1.4)
	c.path("road", sq, S(2.0, -9.5), 3.4, 2, 1.4)
	c.path("road", S(3.0, 6.5), S(6.2, 12.6), 3.0, 2, 1.2)


# ----------------------------------------------------------------- FP-09e: the east road to Thornwatch
## Composed last so the camp's earlier random placements stay where they were. The road forks right
## outside the gate; the portal only opens once the Ash King has fallen (REGION_BLOODWOOD §2).
func _east_road() -> void:
	c.begin("EastRoad")
	c.point(LayoutPoint.Kind.PORTAL, P(GATE_AT - 9.0, R + 3.5), LayoutComposer.face(P(GATE_AT - 9.0, R), Vector3.ZERO),
		{"target_area": "thornwatch", "target_spawn": "from_camp", "label": "Thornwatch (the east road)", "model": "none",
		"requires_flag": "ash_king_defeated",
		"locked_text": "The east road is held by the dead until the Ash King falls."})
	c.prop("Village_Signpost", P(GATE_AT - 16.0, R + 1.6), LEFT + 30.0, 0.9, {"none": true})
	c.spawn("from_thornwatch", P(GATE_AT - 6.0, 20.5), 0.0)
	c.path("leaf_path", P(GATE_AT - 9.0, R + 1.0), P(GATE_AT - 30.0, 60.0), 3.6, 2, 1.4)
