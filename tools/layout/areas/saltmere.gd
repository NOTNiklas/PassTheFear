extends RegionComposition
## FP-10d: Saltmere Landing, the hub of Region III (REGION_SUNKEN_CROWN §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- saltmere --fresh
##
## A cliff-top fishing village, about 50 × 50 m, above the drained bay. Screen directions (north = up):
##   north      the ruined lighthouse: the save shrine is its cold brazier (Sunk_Brazier, turquoise flame);
##              Tide-Reader Oriel stands beside it
##   east       the net sheds: the smithy, a boat up on blocks, nets and kelp drying on the fences
##   west       the harbour wall: Old Tamsin's wagon (her caravan came north)
##   south      the fish market: the stash, stalls, the refugees' fire and tents
##   centre     the waypoint on a cobbled square
##   south      the coast road back to Thornwatch
##   north-east the cliff stair (a drowned arch at its head) down into the Drowned Causeway
##   north-west FP-10g: the drowned stair down to the Crown Sanctum, sealed until Corallith falls (composed
##              last, so the rest of the village keeps its placements)
##   south-west FP-11d: the salt road south to Emberrest (Region IV), lost in the red haze until the Drowned
##              Emperor falls (composed after the sanctum stair, for the same reason)
## North and east the village ends at the cliff edge; below, the ruins of Vael Ithra stand in the mist.

const SCENE := "res://scenes/world/saltmere.tscn"
const AREA_SCRIPT := "res://scripts/world/saltmere.gd"
const ROOT_NAME := "Saltmere"
const SEED := 1011

const AREA := Rect2(-26, -28, 52, 52)
const SHRINE := Vector2(-3, 14)
const STAIR := Vector2(18.5, 17.5)
const GATE := Vector2(0, -25)
const SANCTUM := Vector2(-13.5, 18.8)
const SALT_ROAD := Vector2(-20.0, -22.5)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := SUNKEN.duplicate()
	# the cliff top: more open sky than the trough below, the mist sits lower
	look.merge({"fog_density": 0.012, "ambient_energy": 0.6, "sun_energy": 1.0}, true)
	look.merge(screen_bounds(AREA, 14.0))
	c.look(look)
	_lighthouse()
	_net_sheds()
	_harbour()
	_market()
	_square()
	_stair()
	_coast_road()
	_spawns()
	_edges()
	_dressing()
	_ground()
	_sanctum_stair()
	_salt_road()


# ----------------------------------------------------------------- north: the lighthouse and the shrine
func _lighthouse() -> void:
	c.begin("Lighthouse")
	var sh := S(SHRINE.x, SHRINE.y)
	c.prop("Fort_Tower", S(SHRINE.x - 1.0, SHRINE.y + 7.5), DOWN + 8.0, 0.8, {"fade": true})
	c.point(LayoutPoint.Kind.SHRINE, sh, DOWN, {"model": "Sunk_Brazier"})
	for a in [20.0, 70.0, 110.0, 160.0, 205.0, 335.0]:
		var p := P(a, 3.6, SHRINE)
		c.prop("Pillar_Broken", p, c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.0))
	c.npc("oriel", S(SHRINE.x + 3.6, SHRINE.y - 1.2), LayoutComposer.face(S(SHRINE.x + 3.6, SHRINE.y - 1.2), Vector3.ZERO))
	c.prop("Sunk_Shells", S(SHRINE.x - 3.4, SHRINE.y - 2.4), 30.0, 0.9, {"none": true})
	c.prop("Village_Barrel", S(SHRINE.x + 5.5, SHRINE.y + 2.0), 0.0)
	c.occupy(sh, 4.5)


# ----------------------------------------------------------------- east: the net sheds and the smithy
func _net_sheds() -> void:
	c.begin("NetSheds")
	var pos := S(14.0, 0.0)
	var yaw := DOWN
	c.prop("Village_Smithy", pos, yaw)
	c.point(LayoutPoint.Kind.SMITHY, LayoutComposer.at(pos, yaw, Vector3(0.25, 0, 2.75)), yaw, {"model": "none"})
	c.light(LayoutComposer.at(pos, yaw, Vector3(1.45, 1.25, -1.0)), 2.2, 7.0)
	c.occupy(pos, 4.6)
	var shed := S(15.5, 9.5)
	c.prop("Village_House_Small", shed, LEFT + 180.0 + 45.0, 0.9)
	c.occupy(shed, 4.0)
	# a fishing boat up on blocks for the winter (the wreck piece, whole side towards the square)
	var boat := S(15.0, -9.0)
	c.prop("Sunk_Boat_Wreck", boat, LEFT - 10.0, 0.62)
	c.prop("Village_Crate", boat + Vector3(-1.2, 0, 1.6), 20.0, 0.8)
	c.prop("Village_Crate", boat + Vector3(1.8, 0, -1.0), 65.0, 0.7)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.3, 0, -0.6)), 15.0)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-4.6, 0, 0.6)), 80.0)
	# nets and kelp drying on the fences
	for p in [S(9.0, 6.0), S(10.5, -6.0)]:
		c.prop("Fence", p, LEFT + 45.0, 1.0)
		c.prop("Sunk_Kelp_B", p + Vector3(0.3, 0, 0.3), c.rng.randf() * 360.0, 0.45, {"none": true})


# ----------------------------------------------------------------- west: the harbour wall and Old Tamsin
func _harbour() -> void:
	c.begin("Harbour")
	var pos := S(-14.0, -1.5)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.3, 5.5, LANTERN, false)
	c.occupy(pos, 3.6)
	c.prop("Village_Cart", LayoutComposer.at(pos, yaw, Vector3(-1.2, 0, -4.6)), yaw + 20.0)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.3, 0, 0.6)), yaw + 5.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(2.6, 0, -3.0)), 0.0)
	# the old harbour wall, now a windbreak along the west edge
	for y in [-14.0, -10.0, -6.0, 6.0, 10.0]:
		c.prop("Village_Wall", S(-21.5, y), RIGHT, 1.0, {"fade": true})
	c.prop("Village_House_Long", S(-16.0, 11.5), RIGHT, 0.95)
	c.occupy(S(-16.0, 11.5), 5.0)


# ----------------------------------------------------------------- south: the fish market and the stash
func _market() -> void:
	c.begin("Market")
	var fire := S(5.0, -13.0)
	campfire(fire, 3)
	c.point(LayoutPoint.Kind.STASH, S(-4.0, -10.0), LayoutComposer.face(S(-4.0, -10.0), Vector3.ZERO))
	for v in [Vector2(-9.0, -8.0), Vector2(-10.0, -13.5)]:
		var p := S(v.x, v.y)
		c.prop("Village_Stall", p, LayoutComposer.face(p, S(-4.0, -10.0)))
		c.prop("Sunk_Shells", p + Vector3(0.9, 0, 0.6), c.rng.randf() * 360.0, 0.6, {"none": true})
	for p in [S(11.0, -15.5), S(-2.5, -17.5)]:
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Sacks", S(8.0, -9.5), 120.0)
	c.prop("Village_Crate", S(-6.4, -15.6), 15.0)
	c.prop("Village_House_Small", S(-15.5, -15.0), UP - 90.0 + 45.0, 0.9)
	c.occupy(S(-15.5, -15.0), 4.2)
	c.occupy(fire, 3.5)


# ----------------------------------------------------------------- centre: the waypoint
func _square() -> void:
	c.begin("Square")
	var wp := S(0.0, 1.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, DOWN)
	c.occupy(wp, 3.5)
	c.prop("Village_Well", S(-6.0, 4.5), 18.0)
	c.prop("Village_Signpost", S(5.5, 5.0), LEFT + 20.0)
	for p in [S(6.5, 9.5), S(-6.5, -6.5)]:
		c.prop("Blood_Lantern", p, LayoutComposer.face(p, Vector3.ZERO), 0.85)
		c.light(p + Vector3(0, 2.5, 0), 1.0, 5.0, Color(1.0, 0.92, 0.7), false)


# ----------------------------------------------------------------- north-east: the cliff stair to the Causeway
func _stair() -> void:
	c.begin("CliffStair")
	var head := S(STAIR.x, STAIR.y)
	var yaw := LayoutComposer.face(head, Vector3.ZERO)  # the arch's front looks back into the village
	c.prop("Sunk_Arch", head, yaw)
	c.point(LayoutPoint.Kind.PORTAL, LayoutComposer.at(head, yaw, Vector3(0, 0, -1.2)), yaw,
		{"target_area": "causeway", "target_spawn": "from_saltmere", "label": "The Drowned Causeway (the cliff stair)",
		"model": "none"})
	c.prop("Sunk_Statue_King", LayoutComposer.at(head, yaw, Vector3(-6.4, 0, -1.0)), yaw, 0.8)
	c.light(LayoutComposer.at(head, yaw, Vector3(0, 5.5, 0.4)), 1.2, 7.0, TIDE, false)
	c.occupy(head, 6.5)


# ----------------------------------------------------------------- south: the coast road home
func _coast_road() -> void:
	c.begin("CoastRoad")
	c.point(LayoutPoint.Kind.PORTAL, S(GATE.x, GATE.y), DOWN, {"target_area": "thornwatch", "target_spawn": "from_saltmere",
		"label": "Thornwatch (the coast road)", "model": "none"})
	c.prop("Village_Signpost", S(GATE.x + 3.2, GATE.y + 3.0), UP + 20.0, 0.9)
	for s in [-1.0, 1.0]:
		c.prop("Village_Fence_Broken", S(GATE.x + s * 4.2, GATE.y + 1.5), LEFT + 45.0, 1.0)
	c.occupy(S(GATE.x, GATE.y), 4.0)


func _spawns() -> void:
	c.begin("Spawns")
	c.spawn("default", S(-1.5, -3.5), UP)
	c.spawn("from_thornwatch", S(GATE.x, GATE.y + 5.0), UP)
	c.spawn("from_causeway", S(STAIR.x - 4.5, STAIR.y - 4.5), LayoutComposer.face(S(STAIR.x, STAIR.y), Vector3.ZERO))


# ----------------------------------------------------------------- the cliff edge (north, east) and the rocks (west, south)
func _edges() -> void:
	c.begin("Edges")
	var x0 := AREA.position.x - 1.0
	var x1 := AREA.end.x + 1.0
	var y0 := AREA.position.y - 1.0
	var y1 := AREA.end.y + 1.0
	var cliff := ["Nature_Cliff_A", "Nature_Cliff_B"]
	# north and east: a broken cliff edge with a gap at the stair (north-east corner)
	border([Vector2(x0, y1), Vector2(STAIR.x - 6.0, y1)], 8.0, cliff, true, 1.0)
	border([Vector2(x1, STAIR.y - 6.0), Vector2(x1, y0 + 6.0)], 8.0, cliff, true, 1.0)
	# west and south: rocks and gorse round the gate
	var rocks := ["Rock_A", "Rock_B", "Sunk_Rock_Barnacle", "Nature_Cliff_B"]
	border([Vector2(x0, y0 + 4.0), Vector2(x0, y1)], 5.0, rocks, true, 1.0)
	border([Vector2(x0, y0), Vector2(GATE.x - 6.0, y0)], 5.0, rocks, true, 1.0)
	border([Vector2(GATE.x + 6.0, y0), Vector2(x1, y0)], 5.0, rocks, true, 1.0)
	# below the cliff: the drowned city in the mist (no colliders; beyond the walkable bounds)
	for v in [Vector2(10, 40), Vector2(24, 46), Vector2(38, 34), Vector2(44, 18), Vector2(40, 2), Vector2(-6, 44),
			Vector2(30, 58), Vector2(52, 40)]:
		var name: String = ["Sunk_Column", "Sunk_Statue_King", "Sunk_Column_Broken", "Sunk_Arch"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.4), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"none": true}
	c.scatter(["Sunk_Shells"], 10, Vector4(0, 0, 6.0, 22.0), 3.0, {"col": none, "scale": Vector2(0.5, 0.8)})
	c.scatter(["Rock_A", "Sunk_Rock_Barnacle"], 6, Vector4(0, 0, 10.0, 22.0), 4.0, {"col": {}, "scale": Vector2(0.6, 0.9)})
	c.scatter(["Village_Barrel", "Village_Crate"], 5, Vector4(0, 0, 8.0, 20.0), 4.0, {"col": {}})
	c.scatter(["Village_Fence_Broken"], 3, Vector4(0, 0, 10.0, 20.0), 4.0, {"col": none})


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("cliff_turf", S(0, -2), Vector2(100, 100), DOWN)
	c.ground("tidal_sand", S(STAIR.x + 22.0, STAIR.y + 22.0), Vector2(70, 50), DOWN + 45.0, 1, 8.0)
	c.ground("earth", S(0, 0), Vector2(36, 34), DOWN - 6.0, 1, 5.0)
	c.ground("setts", S(0.0, 1.0), Vector2(10.0, 9.0), DOWN + 17.0, 3, 2.4)
	c.ground("flagstone", S(SHRINE.x, SHRINE.y), Vector2(9.0, 8.5), DOWN + 10.0, 3, 1.6)
	c.ground("wet_flagstone", S(STAIR.x - 1.5, STAIR.y - 1.5), Vector2(10.0, 9.0), DOWN, 3, 2.0)
	var sq := S(0.0, 1.0)
	c.path("salt_lane", S(GATE.x, GATE.y - 2.0), sq, 3.6, 2, 1.4)
	c.path("salt_lane", sq, S(SHRINE.x, SHRINE.y - 3.0), 3.0, 2, 1.2)
	c.path("salt_lane", sq, S(STAIR.x - 2.0, STAIR.y - 2.0), 3.0, 2, 1.2)
	c.path("salt_lane", sq, S(10.0, 0.0), 3.0, 2, 1.2)
	c.path("salt_lane", sq, S(-10.5, -1.0), 3.0, 2, 1.2)
	c.ground("tidal_sand", S(-2.0, -12.0), Vector2(14.0, 9.0), DOWN + 8.0, 2, 3.0)


# ----------------------------------------------------------------- north-west: the drowned stair to the Crown Sanctum (FP-10g)
func _sanctum_stair() -> void:
	c.begin("SanctumStair")
	var head := S(SANCTUM.x, SANCTUM.y + 1.0)
	var yaw := LayoutComposer.face(head, S(SANCTUM.x + 4.0, SANCTUM.y - 6.0))
	c.prop("Sunk_Arch", head, yaw, 0.8)
	c.point(LayoutPoint.Kind.PORTAL, S(SANCTUM.x, SANCTUM.y), yaw, {"target_area": "crown_sanctum",
		"target_spawn": "from_saltmere", "label": "The Crown Sanctum (the drowned stair)", "model": "none",
		"requires_flag": "corallith_defeated",
		"locked_text": "The drowned stair is sealed by the Pearl Vaults' warden. While Corallith stands, the sanctum's way stays shut."})
	c.light(LayoutComposer.at(head, yaw, Vector3(0, 4.4, 0.4)), 1.0, 6.0, TIDE, false)
	c.spawn("from_sanctum", S(SANCTUM.x + 2.5, SANCTUM.y - 4.0), LayoutComposer.face(S(SANCTUM.x, SANCTUM.y), Vector3.ZERO) + 180.0)
	c.occupy(head, 4.0)


# ----------------------------------------------------------------- south-west: the salt road to Emberrest (FP-11d)
func _salt_road() -> void:
	c.begin("SaltRoad")
	var gate := S(SALT_ROAD.x, SALT_ROAD.y)
	var yaw := LayoutComposer.face(gate, Vector3.ZERO) + 180.0  # the road leads away from the village
	c.point(LayoutPoint.Kind.PORTAL, gate, yaw, {"target_area": "emberrest", "target_spawn": "from_saltmere",
		"label": "Emberrest (the salt road)", "model": "none", "requires_flag": "drowned_emperor_defeated",
		"locked_text": "The salt road is lost in the red haze while the Emperor reigns."})
	c.prop("Village_Signpost", LayoutComposer.at(gate, yaw, Vector3(2.6, 0, -2.4)), yaw + 160.0, 0.9)
	c.prop("Village_Cart_Broken", LayoutComposer.at(gate, yaw, Vector3(-3.4, 0, -1.6)), yaw + 70.0, 0.8, {"none": true})
	c.light(LayoutComposer.at(gate, yaw, Vector3(0, 2.2, 1.0)), 0.8, 5.0, FORGEFIRE, false)
	c.spawn("from_emberrest", LayoutComposer.at(gate, yaw, Vector3(0, 0, -4.0)), yaw + 180.0)
