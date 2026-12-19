extends "res://tools/layout/forge_dungeon.gd"
## FP-11f: the Crucible Deep (REGION_EMBER_WASTE §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- crucible_deep --fresh
##
## The Concord's great crucible below the Underforge, level 19, about 60 × 80 m. Screen directions (north = up):
##   south   the furnace stair up to the Underforge, the waypoint, a furnace shrine, the last pack
##   north   the casting pit: a ring of sun-glyph walls round a floor of cooling crust, four lava pools on its
##           rim, the white-hot casting floor in the middle. Anvilheart, the Forge Tyrant (2 phases) waits by
##           the great anvil; engaging seals the pit's mouth. Its defeat sets `anvilheart_defeated`, leaves
##           the Heart Ingot (`heart_ingot`) and opens the portal home to Emberrest.

const SCENE := "res://scenes/world/crucible_deep.tscn"
const AREA_SCRIPT := "res://scripts/world/crucible_deep.gd"
const ROOT_NAME := "CrucibleDeep"
const SEED := 1919

const AREA := Rect2(-30, -14, 60, 80)
const ENTRY := [Vector2(0, 0), Vector2(22, 14)]
const PIT := Vector2(0, 36)
## The pit's wall ring (screen metres from PIT).
const RING_R := 17.0
const WALLS := 18
const DEFEAT_FLAG := "anvilheart_defeated"
const ITEM := "heart_ingot"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	look.merge({"background_color": Color(0.025, 0.012, 0.008), "fog_color": Color(0.12, 0.06, 0.04),
		"fog_density": 0.02, "ambient_color": Color(0.4, 0.38, 0.46), "ambient_energy": 0.6,
		"sun_color": Color(1.0, 0.7, 0.5), "sun_energy": 0.4, "sun_rotation": Vector3(-64, -40, 0)}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_structure()
	_entry()
	_pit()
	_ground()


## A point in the pit's frame: polar (screen degrees, radius) round its centre.
static func H(deg: float, r: float) -> Vector3:
	return P(deg, r, PIT)


func _structure() -> void:
	c.begin("Structure")
	room(ENTRY, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, -7), Vector2(0, -12))
	corridor(Vector2(0, 7), Vector2(0, PIT.y - RING_R + 0.5))
	var ctr := S(PIT.x, PIT.y)
	for i in WALLS:
		if i == 0:
			continue  # the pit's mouth
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R)
		c.prop(wall_piece, p, LayoutComposer.face(p, ctr), 1.0, {"fade": true})
		if i % 2 == 1:
			c.prop(corner_piece, H(a + 10.0, RING_R + 0.4), c.rng.randf() * 360.0, 0.95, {"fade": true})


# ----------------------------------------------------------------- the furnace stair (south)
func _entry() -> void:
	c.begin("Entry")
	var cen: Vector2 = ENTRY[0]
	c.spawn("default", S(0, -3.5), UP)
	c.spawn("from_underforge", S(0, -3.5), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.0), DOWN, {"target_area": "underforge", "target_spawn": "from_crucible",
		"label": "The Underforge (the furnace stair)", "model": "none"})
	c.prop("Waste_Temple_Stairs", S(0, -9.5), DOWN, 1.25, {"none": true})
	c.light(S(0, -9.0) + Vector3(0, 3.0, 0), 1.0, 7.0, FORGEFIRE, false)
	c.occupy(S(0, -6.5), 3.5)
	var wp := S(-7.5, -2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	var sh := S(7.0, 3.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Waste_Forge_Furnace"})
	c.occupy(sh, 2.8)
	c.point(LayoutPoint.Kind.SIGN, S(-7.5, 4.0), RIGHT, {"label": "Read the founding stone",
		"text": "HERE THE CONCORD CAST ITS HEART. – Cut deep and filled with brass. Below, in the soot, someone has drawn an anvil with a heart in it, and a sun with a mouth."})
	c.occupy(S(-7.5, 4.0), 1.5)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Basalt_Columns", S(cen.x + s * 9.0, cen.y - 4.5), c.rng.randf() * 360.0, 0.8)
	c.pack("stair_guard", S(cen.x + 1.0, PIT.y - RING_R - 4.0), E(["cinder_construct", "forgewright", "brass_sentinel"]),
		5, 2.5, {"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the casting pit and Anvilheart
func _pit() -> void:
	c.begin("CastingPit")
	var ctr := S(PIT.x, PIT.y)
	var gate := H(270.0, RING_R)
	# four lava pools on the rim between the walls and the casting floor
	for i in 4:
		var p := H(45.0 + 90.0 * i, 12.0)
		c.prop("Waste_Lava_Pool", p, c.rng.randf() * 360.0, 1.0, {"none": true})
		c.marker(LayoutHazard.new(), "Hazard_Pool", p, 0.0, {"circle": true, "size": Vector2(3.4, 3.4), "kind": "burn"})
		c.occupy(p, 2.6)
		if i % 2 == 1:
			c.light(p + Vector3(0, 1.2, 0), 1.8, 9.0, FORGEFIRE)
	# lava gutters in the north-west and north-east walls' arcs
	for a in [150.0, 30.0]:
		var p0 := Vector2(PIT.x + cos(deg_to_rad(a - 12.0)) * 14.6, PIT.y + sin(deg_to_rad(a - 12.0)) * 14.6)
		var p1 := Vector2(PIT.x + cos(deg_to_rad(a + 12.0)) * 14.6, PIT.y + sin(deg_to_rad(a + 12.0)) * 14.6)
		lava(p0, p1, false)
	# the great anvil and the mould at the north wall
	var anvil := H(90.0, 10.0)
	c.prop("Waste_Forge_Anvil", anvil, DOWN, 1.9)
	c.occupy(anvil, 2.6)
	c.prop("Waste_Gear_Giant", H(90.0, 14.5), DOWN, 1.2)
	furnace(Vector2(PIT.x - 6.5, PIT.y + 12.5), DOWN, false)
	furnace(Vector2(PIT.x + 6.5, PIT.y + 12.5), DOWN, false)
	c.prop("Waste_Gears_Scatter", H(200.0, 9.0), 10.0, 1.1, {"none": true})
	c.prop("Waste_Gears_Scatter", H(330.0, 8.5), 140.0, 1.0, {"none": true})
	# the white-hot casting floor
	c.light(ctr + Vector3(0, 5.0, 0), 2.2, 16.0, WHITEHOT)
	for s in [-1.0, 1.0]:
		c.light(LayoutComposer.at(gate, LayoutComposer.face(gate, ctr), Vector3(s * 3.0, 3.6, 0.5)), 1.0, 5.5, FORGEFIRE)
	var boss := c.marker(LayoutBoss.new(), "Boss_Anvilheart", S(PIT.x, PIT.y + 3.0), DOWN, {
		"enemy_id": "anvilheart", "level_bonus": 1, "seal_point": gate, "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "emberrest", "return_spawn": "default", "return_label": "Return to Emberrest",
		"return_point": H(250.0, 10.0), "drop_quest_item": ITEM, "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 4.0)
	c.occupy(ctr, RING_R + 1.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("basalt", S(0, 26), Vector2(76, 96), DOWN)
	c.ground("waste_ash", S(ENTRY[0].x, ENTRY[0].y), ENTRY[1] + Vector2(1, 1), DOWN, 1, 1.5)
	c.path("sun_flagstone", S(0, -12), S(0, PIT.y - RING_R + 2.0), DOOR - 2.0, 2, 1.0)
	c.ground("waste_ash", S(PIT.x, PIT.y), Vector2(RING_R * 1.85, RING_R * 1.85), DOWN, 1, 3.0)
	c.ground("lava_crust", S(PIT.x, PIT.y), Vector2(15.0, 15.0), DOWN, 2, 3.5)
	c.ground("basalt", S(PIT.x, PIT.y), Vector2(8.0, 8.0), 0.0, 3, 2.0)
