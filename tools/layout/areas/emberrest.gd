extends RegionComposition
## FP-11d: Emberrest Caravanserai, the hub of Region IV (REGION_EMBER_WASTE §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- emberrest --fresh
##
## A walled caravan stop on a basalt shelf above the dunes, about 52 × 52 m. Screen directions (north = up):
##   north      the forge shrine: the caravanserai's undying furnace (Waste_Forge_Furnace); Forge-Speaker Idris
##              keeps it
##   east       the smithy: an anvil under an awning, brass scrap and a quench barrel
##   west       Old Tamsin's wagon (her caravan came south along the salt road) and Mirelle's glass stall
##   south-east the stash among the caravan tents and the cookfire
##   centre     the waypoint on the flagstone yard, the well
##   north-west the salt road back to Saltmere Landing (a gap in the wall)
##   south      the dune gate (Waste_Gate_Arch) out onto the Glass Dunes
##   north-west FP-12d: beyond the salt road's gap the caravan road forks north to Lampwick Gate (Region V), lost
##              in grey haze until the Sunswallower falls (composed last, so the rest keeps its placements)
## Sandstone walls with a sun frieze close the yard; outside, the shelf drops to the dunes: basalt, ash and sand.

const SCENE := "res://scenes/world/emberrest.tscn"
const AREA_SCRIPT := "res://scripts/world/emberrest.gd"
const ROOT_NAME := "Emberrest"
const SEED := 1601

const AREA := Rect2(-26, -28, 52, 54)
const WALL := 17.5
const SHRINE := Vector2(0, 11.5)
const GATE := Vector2(0, -WALL)
const SALT := Vector2(-8.5, WALL)
const NORTH_ROAD := Vector2(-4.8, 24.2)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	# the hub: a little more light in the yard than out on the waste
	look.merge({"ambient_energy": 0.5, "fog_density": 0.011}, true)
	look.merge(screen_bounds(AREA, 16.0))
	c.look(look)
	_shrine()
	_smithy()
	_traders()
	_camp()
	_yard()
	_walls()
	_dune_gate()
	_salt_road()
	_spawns()
	_outside()
	_dressing()
	_ground()
	_north_road()


# ----------------------------------------------------------------- north: the forge shrine and Idris
func _shrine() -> void:
	c.begin("ForgeShrine")
	var sh := S(SHRINE.x, SHRINE.y)
	c.point(LayoutPoint.Kind.SHRINE, sh, DOWN, {"model": "Waste_Forge_Furnace"})
	c.npc("idris", S(SHRINE.x + 3.4, SHRINE.y - 1.6), LayoutComposer.face(S(SHRINE.x + 3.4, SHRINE.y - 1.6), Vector3.ZERO))
	for s in [-1.0, 1.0]:
		var col := S(SHRINE.x + s * 5.2, SHRINE.y + 1.0)
		c.prop("Waste_Temple_Column", col, c.rng.randf() * 360.0, 0.75)
	c.prop("Waste_Forge_Anvil", S(SHRINE.x - 3.4, SHRINE.y - 1.2), DOWN + 30.0, 0.9)
	c.prop("Village_Sacks", S(SHRINE.x + 2.2, SHRINE.y + 2.6), 40.0)
	c.occupy(sh, 4.5)


# ----------------------------------------------------------------- east: the smithy
func _smithy() -> void:
	c.begin("Smithy")
	var pos := S(11.0, 2.0)
	var yaw := LayoutComposer.face(pos, Vector3.ZERO)
	c.point(LayoutPoint.Kind.SMITHY, pos, yaw, {"model": "Waste_Forge_Anvil"})
	c.light(LayoutComposer.at(pos, yaw, Vector3(0, 1.4, 0.2)), 1.6, 6.0, FORGEFIRE)
	c.prop("Village_Stall", LayoutComposer.at(pos, yaw, Vector3(0, 0, -2.4)), yaw, 1.3, {"none": true})
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(2.0, 0, -0.6)), 15.0)
	c.prop("Waste_Gears_Scatter", LayoutComposer.at(pos, yaw, Vector3(-2.6, 0, 0.6)), 70.0, 0.8, {"none": true})
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.4, 0, -1.8)), 25.0)
	c.prop("Waste_Pipes", S(14.5, 9.0), LEFT + 30.0, 0.7)
	c.occupy(pos, 3.8)


# ----------------------------------------------------------------- west: Old Tamsin and Mirelle the glassblower
func _traders() -> void:
	c.begin("Traders")
	var pos := S(-12.0, 1.5)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.2, 5.5, LANTERN, false)
	c.prop("Village_Crate", LayoutComposer.at(pos, yaw, Vector3(-2.3, 0, 0.6)), yaw + 5.0)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(2.6, 0, -3.0)), 0.0)
	c.occupy(pos, 3.6)
	# Mirelle's stall: dune glass on the counter, a small kiln glowing behind
	var st := S(-10.5, -7.5)
	var syaw := LayoutComposer.face(st, Vector3.ZERO)
	c.prop("Village_Stall", st, syaw)
	c.prop("Waste_Obsidian_Shards", LayoutComposer.at(st, syaw, Vector3(-2.4, 0, -0.6)), 20.0, 0.45, {"none": true})
	c.npc("mirelle", LayoutComposer.at(st, syaw, Vector3(1.4, 0, 1.8)), syaw)
	c.light(LayoutComposer.at(st, syaw, Vector3(0, 1.6, 0.2)), 0.9, 4.5, Color(0.75, 0.9, 1.0), false)
	c.occupy(st, 2.8)


# ----------------------------------------------------------------- south-east: the stash and the caravan tents
func _camp() -> void:
	c.begin("Camp")
	var fire := S(6.5, -9.5)
	campfire(fire, 3)
	c.point(LayoutPoint.Kind.STASH, S(11.5, -5.0), LayoutComposer.face(S(11.5, -5.0), Vector3.ZERO))
	for v in [Vector2(12.5, -12.5), Vector2(2.0, -13.0)]:
		var p := S(v.x, v.y)
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Cart", S(14.0, 12.0), LEFT + 10.0)
	c.prop("Village_Sacks", S(9.5, -2.5), 120.0)
	c.prop("Village_Crate", S(13.8, -2.8), 15.0)
	c.prop("Village_Barrel", S(10.0, -14.5), 0.0)
	c.occupy(fire, 3.5)


# ----------------------------------------------------------------- centre: the waypoint and the well
func _yard() -> void:
	c.begin("Yard")
	var wp := S(0.0, 1.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, DOWN)
	c.occupy(wp, 3.5)
	c.prop("Village_Well", S(-5.0, 5.5), 18.0)
	c.prop("Village_Signpost", S(4.5, -4.5), LEFT + 20.0)
	for p in [S(5.5, 6.5), S(-6.0, -4.0)]:
		c.prop("Waste_Sun_Pillar", p, LayoutComposer.face(p, Vector3.ZERO), 0.55)


# ----------------------------------------------------------------- the yard walls (gaps: dune gate south, salt road north-west)
func _walls() -> void:
	c.begin("Walls")
	var w := WALL
	_wall_run(Vector2(-w, w), Vector2(SALT.x - 3.5, w))
	_wall_run(Vector2(SALT.x + 3.5, w), Vector2(w, w))
	_wall_run(Vector2(-w, -w), Vector2(GATE.x - 6.5, -w))
	_wall_run(Vector2(GATE.x + 6.5, -w), Vector2(w, -w))
	_wall_run(Vector2(-w, -w), Vector2(-w, w))
	_wall_run(Vector2(w, -w), Vector2(w, w))
	for v in [Vector2(-w, -w), Vector2(w, -w), Vector2(-w, w), Vector2(w, w)]:
		c.prop("Waste_Temple_Column", S(v.x, v.y), 0.0, 0.9, {"fade": true})


## Temple wall pieces (6 m) along a screen segment, frieze facing into the yard; one in five a ruin.
func _wall_run(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, int(round(a.distance_to(b) / 6.0)))
	var d := S(b.x - a.x, b.y - a.y)
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	for k in n:
		var q := a.lerp(b, (float(k) + 0.5) / float(n))
		var p := S(q.x, q.y)
		var face := yaw if (Vector3.ZERO - p).dot(Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))) > 0.0 else yaw + 180.0
		var piece := "Waste_Temple_Wall_Ruin" if c.rng.randf() < 0.2 else "Waste_Temple_Wall"
		c.prop(piece, p, face, a.distance_to(b) / float(n) / 6.0, {"fade": true})


# ----------------------------------------------------------------- south: the dune gate
func _dune_gate() -> void:
	c.begin("DuneGate")
	var g := S(GATE.x, GATE.y)
	c.prop("Waste_Gate_Arch", g, DOWN, 1.0, {"fade": true})
	c.point(LayoutPoint.Kind.PORTAL, S(GATE.x, GATE.y - 4.0), DOWN, {"target_area": "glass_dunes", "target_spawn": "from_emberrest",
		"label": "The Glass Dunes (the dune gate)", "model": "none"})
	c.light(g + Vector3(0, 4.6, 0), 1.2, 7.0, FORGEFIRE, false)
	c.occupy(S(GATE.x, GATE.y - 2.0), 6.0)


# ----------------------------------------------------------------- north-west: the salt road home to Saltmere
func _salt_road() -> void:
	c.begin("SaltRoad")
	c.point(LayoutPoint.Kind.PORTAL, S(SALT.x, SALT.y + 4.0), UP, {"target_area": "saltmere", "target_spawn": "from_emberrest",
		"label": "Saltmere Landing (the salt road)", "model": "none"})
	c.prop("Village_Signpost", S(SALT.x + 3.0, SALT.y - 2.5), DOWN + 20.0, 0.9)
	c.prop("Waste_Obsidian_Shards", S(SALT.x - 5.5, SALT.y + 6.0), RIGHT, 0.8)
	c.occupy(S(SALT.x, SALT.y + 2.0), 4.0)


func _spawns() -> void:
	c.begin("Spawns")
	c.spawn("default", S(-1.5, -3.5), UP)
	c.spawn("from_dunes", S(GATE.x, GATE.y + 4.5), UP)
	c.spawn("from_saltmere", S(SALT.x + 1.0, SALT.y - 4.0), DOWN)


# ----------------------------------------------------------------- beyond the walls: the basalt shelf and the dunes below
func _outside() -> void:
	c.begin("Outside")
	var x0 := AREA.position.x
	var x1 := AREA.end.x
	var y0 := AREA.position.y
	var y1 := AREA.end.y
	var rocks := ["Waste_Basalt_Columns", "Waste_Rock_Spire", "Waste_Basalt_Columns"]
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, rocks, true, 1.0)
	border([Vector2(x1, y0), Vector2(x1, y1)], 6.0, rocks, true, 1.0)
	border([Vector2(x0, y1), Vector2(SALT.x - 5.0, y1)], 6.0, rocks, true, 1.0)
	border([Vector2(SALT.x + 5.0, y1), Vector2(x1, y1)], 6.0, rocks, true, 1.0)
	border([Vector2(x0, y0), Vector2(GATE.x - 6.0, y0)], 6.0, rocks, true, 1.0)
	border([Vector2(GATE.x + 6.0, y0), Vector2(x1, y0)], 6.0, rocks, true, 1.0)
	# far dunes and spires on the waste below the shelf (no colliders; beyond the walkable bounds)
	for v in [Vector2(-10, -40), Vector2(16, -44), Vector2(38, -30), Vector2(42, 0), Vector2(-40, -20), Vector2(-42, 18),
			Vector2(30, 38), Vector2(-26, 40)]:
		var name: String = ["Waste_Dune", "Waste_Rock_Spire", "Waste_Dune", "Waste_Basalt_Columns"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.6), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"none": true}
	# between the walls and the shelf edge: drifts, glass and bones
	var ring := Vector4(0, 0, WALL + 2.5, 24.0)
	c.scatter(["Waste_Dune"], 6, ring, 7.0, {"col": none, "scale": Vector2(0.5, 0.8)})
	c.scatter(["Waste_Obsidian_Shards", "Waste_Gears_Scatter"], 5, ring, 4.0, {"col": none, "scale": Vector2(0.5, 0.8)})
	c.scatter(["Village_Barrel", "Village_Crate", "Village_Sacks"], 5, Vector4(0, 0, 6.0, 14.0), 4.0, {"col": {}})


# ----------------------------------------------------------------- ground: flagstones in the yard, sand and basalt outside
func _ground() -> void:
	c.begin("Ground")
	c.ground("dune_sand", S(0, -1), Vector2(110, 110), DOWN)
	c.ground("basalt", S(-18, 14), Vector2(30, 22), DOWN + 20.0, 1, 6.0)
	c.ground("basalt", S(20, -18), Vector2(26, 20), DOWN - 15.0, 1, 6.0)
	c.ground("waste_ash", S(20, 16), Vector2(18, 14), DOWN + 35.0, 1, 5.0)
	c.ground("waste_ash", S(-20, -20), Vector2(16, 14), DOWN, 1, 5.0)
	# the yard: packed ash, a flagstone square round the waypoint and flagstone lanes to the gates and services
	c.ground("waste_ash", S(0, 0), Vector2(WALL * 2.0 - 1.0, WALL * 2.0 - 1.0), DOWN, 2, 1.5)
	c.ground("sun_flagstone", S(0, 1), Vector2(14.0, 13.0), DOWN + 8.0, 3, 2.0)
	var sq := S(0, 1)
	for t in [S(GATE.x, GATE.y + 1.0), S(SHRINE.x, SHRINE.y - 3.0), S(SALT.x, SALT.y - 1.0), S(9.0, 2.0), S(-9.5, 0.5),
			S(10.0, -5.0)]:
		c.path("sun_flagstone", sq, t, 3.4, 3, 1.4)
	c.ground("basalt", S(SHRINE.x, SHRINE.y), Vector2(10.0, 8.0), DOWN + 8.0, 4, 1.5)
	c.ground("basalt", S(11.0, 2.0), Vector2(7.0, 6.0), DOWN - 10.0, 4, 1.5)
	c.ground("dune_sand", S(6.5, -10.5), Vector2(11.0, 8.0), DOWN + 12.0, 4, 2.5)
	c.ground("basalt", S(-11.0, -7.5), Vector2(6.0, 5.0), DOWN + 20.0, 4, 1.5)
	c.path("dune_sand", S(GATE.x, GATE.y - 9.0), S(GATE.x, GATE.y - 1.5), 5.0, 3, 1.5)
	c.path("dune_sand", S(SALT.x, SALT.y + 7.0), S(SALT.x, SALT.y + 1.0), 4.0, 3, 1.5)


# ----------------------------------------------------------------- north-west: the north road to Lampwick Gate (FP-12d)
func _north_road() -> void:
	c.begin("NorthRoad")
	var road := S(NORTH_ROAD.x, NORTH_ROAD.y)
	c.point(LayoutPoint.Kind.PORTAL, road, UP, {"target_area": "lampwick", "target_spawn": "from_emberrest",
		"label": "Lampwick Gate (the north road)", "model": "none", "requires_flag": "sunswallower_defeated",
		"locked_text": "The north road ends in a wall of grey haze while the Sun-Devourer burns."})
	c.prop("Echo_Street_Lamp", S(NORTH_ROAD.x + 2.0, NORTH_ROAD.y - 2.4), LEFT + 20.0, 0.9)
	c.prop("Village_Signpost", S(NORTH_ROAD.x - 2.2, NORTH_ROAD.y - 3.2), DOWN - 25.0, 0.85)
	c.light(S(NORTH_ROAD.x + 1.6, NORTH_ROAD.y - 2.4) + Vector3(0, 3.0, 0), 0.9, 5.0, Color(1.0, 0.74, 0.46), false)
	c.spawn("from_lampwick", S(SALT.x + 1.5, WALL - 1.5), DOWN)
