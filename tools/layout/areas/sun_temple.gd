extends "res://tools/layout/forge_dungeon.gd"
## FP-11g: the Sun Temple (REGION_EMBER_WASTE §4.6), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- sun_temple --fresh
##
## The sun-temple of Kel Ammaran, level 20, about 60 × 96 m. Screen directions (north = up):
##   south      the temple road down to the Brass Graveyard, the waypoint
##   approach   a processional way between the sun pillars and the temple columns, two packs of the temple's
##              acolytes and sentinels, a furnace shrine before the gate
##   north      the sanctum under the broken dome: a ring of sun-glyph walls, lava gutters along them, the sun
##              wheel on the floor. The Sun Gate (Waste_Gate_Arch, FP-11c SUN) opens only to the Sun Gear
##              (`brass_vask_defeated`, Foreman Vask's defeat) and the Heart Ingot (`heart_ingot`) together.
##              Inside, the Sunswallower waits before the sun altar (3 phases: sun volleys, heat-vent pools, the
##              red wind). Engaging seals the gate; its defeat sets `sunswallower_defeated` and opens the way home
##              to Emberrest.

const SCENE := "res://scenes/world/sun_temple.tscn"
const AREA_SCRIPT := "res://scripts/world/sun_temple.gd"
const ROOT_NAME := "SunTemple"
const SEED := 2020

const AREA := Rect2(-30, -50, 60, 96)
const ENTRY := Vector2(0, -44)
const HALL := Vector2(0, 24)
## The sanctum's wall ring (screen metres from HALL). The red wind (edge_radius 12, 18 storm pieces) reaches
## about 16 m, inside the walls.
const RING_R := 18.5
const WALLS := 18
const ALTAR := Vector2(0, HALL.y + 12.5)
## The gate's requirements: the Sun Gear (the flag Foreman Vask's defeat sets) and the Heart Ingot.
const GATE_FLAG := "brass_vask_defeated"
const GATE_ITEM := "heart_ingot"
const DEFEAT_FLAG := "sunswallower_defeated"
const SUNGOLD := Color(1.0, 0.8, 0.42)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	# the temple floor lies in a basin of the waste: low red sun, haze, gold bounce from the sandstone
	look.merge({"fog_density": 0.016, "sun_energy": 0.9, "ambient_energy": 0.46,
		"ambient_color": Color(0.4, 0.34, 0.34)}, true)
	look.merge(screen_bounds(AREA, 4.0))
	c.look(look)
	_entry()
	_hall()
	_approach()
	_borders()
	_dressing()
	_ground()


static func H(deg: float, r: float) -> Vector3:
	return P(deg, r, HALL)


# ----------------------------------------------------------------- south: the temple road, the waypoint
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.spawn("from_graveyard", S(ENTRY.x, ENTRY.y + 3.0), UP)
	var steps := S(ENTRY.x, ENTRY.y - 2.5)
	c.prop("Waste_Temple_Stairs", steps, DOWN, 1.3, {"none": true})
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 3.5), DOWN, {"target_area": "brass_graveyard",
		"target_spawn": "from_temple", "label": "The Brass Graveyard (the temple road)", "model": "none"})
	for s in [-1.0, 1.0]:
		c.prop("Waste_Temple_Column_Fallen", S(ENTRY.x + s * 6.5, ENTRY.y - 2.0), DOWN + s * 70.0, 0.9)
	c.occupy(steps, 5.5)
	var wp := S(ENTRY.x + 8.5, ENTRY.y + 5.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LEFT)
	c.occupy(wp, 3.0)


# ----------------------------------------------------------------- the processional way, two packs, the shrine
func _approach() -> void:
	c.begin("Approach")
	var gate_y := HALL.y - RING_R
	c.path("sun_flagstone", S(ENTRY.x, ENTRY.y), S(0, gate_y - 1.0), 7.0, 2, 1.6)
	for t in 10:
		c.occupy(S(0, lerpf(ENTRY.y, gate_y, float(t) / 9.0)), 3.2)
	# the sun pillars line the way, the temple columns behind them
	for y in [-32.0, -21.0, -10.0]:
		for s in [-1.0, 1.0]:
			var p := S(s * 7.0, y)
			c.prop("Waste_Sun_Pillar", p, LayoutComposer.face(p, S(0, y)), 1.0)
			c.prop("Waste_Temple_Column" if y > -30.0 else "Waste_Temple_Column_Fallen", S(s * 11.0, y + 4.5),
				c.rng.randf() * 360.0 if y > -30.0 else DOWN + s * 40.0, 0.9)
			c.occupy(p, 2.4)
	c.light(S(0, -21.0) + Vector3(0, 4.5, 0), 1.2, 12.0, SUNGOLD, false)
	c.point(LayoutPoint.Kind.SIGN, S(-4.2, -36.0), RIGHT, {"label": "The Way of the Furnace-Sun",
		"text": "WE FEED THE SUN, AND THE SUN FEEDS ON. – On the first pillar's foot. Each pillar after it bears a name, smith-priests of the Concord. The last pillar's name has been melted smooth."})
	c.pack("approach_low", S(-5.0, -27.0), E(["sun_acolyte", "brass_sentinel", "forgewright"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})
	c.pack("approach_high", S(5.0, -6.0), E(["dune_stalker", "cinder_construct", "sun_acolyte"]), 6, 3.0,
		{"rare_chance": 0.2, "min_magic": 2})
	var sh := S(-13.0, 2.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, RIGHT, {"model": "Waste_Forge_Furnace"})
	c.occupy(sh, 3.5)


# ----------------------------------------------------------------- north: the sanctum and the Sunswallower
func _hall() -> void:
	c.begin("Sanctum")
	var ctr := S(HALL.x, HALL.y)
	for i in WALLS:
		if i == 0:
			continue  # the Sun Gate
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R)
		# the broken dome: every fourth wall is a ruin, its fallen blocks inside
		var ruin := i % 4 == 2
		c.prop("Waste_Temple_Wall_Ruin" if ruin else wall_piece, p, LayoutComposer.face(p, ctr), 1.08, {"fade": true})
		if ruin:
			# behind a ruined wall the basalt shows: the waste's black rock holds the temple up
			c.prop(corner_piece, H(a, RING_R + 2.2), c.rng.randf() * 360.0, 1.2, {"fade": true})
		if i % 2 == 1:
			c.prop("Waste_Temple_Column", H(a + 10.0, RING_R - 1.2), c.rng.randf() * 360.0, 0.9)
	var gate := H(270.0, RING_R)
	var gyaw := LayoutComposer.face(gate, ctr) + 180.0
	c.door(LayoutDoor.Model.SUN, gate, gyaw, E([GATE_FLAG]),
		"The Sun Gate. A brass portcullis under a sun disc with two empty sockets: one toothed like a great gear, one a narrow slot that breathes heat. The Sun Gear and the Heart Ingot, Idris said. Both.",
		"The Sun Gear bites into its socket and turns; the Heart Ingot sinks into the slot, white-hot. The portcullis sinks into the sand.",
		GATE_ITEM)
	c.occupy(gate, 4.5)
	# lava gutters along the walls, between the columns (east and west arcs)
	for a in [0.0, 50.0, 130.0, 180.0, 220.0, 320.0]:
		var p0 := Vector2(HALL.x + cos(deg_to_rad(a - 8.0)) * 16.2, HALL.y + sin(deg_to_rad(a - 8.0)) * 16.2)
		var p1 := Vector2(HALL.x + cos(deg_to_rad(a + 8.0)) * 16.2, HALL.y + sin(deg_to_rad(a + 8.0)) * 16.2)
		lava(p0, p1, a == 0.0 or a == 180.0)
	# the sun altar: a stepped dais, the great sun pillar, two furnaces burning gold
	var al := S(ALTAR.x, ALTAR.y)
	c.prop("Waste_Temple_Stairs", al, DOWN, 1.1)
	c.prop("Waste_Sun_Pillar", S(ALTAR.x, ALTAR.y + 2.8), DOWN, 1.5)
	c.light(S(ALTAR.x, ALTAR.y + 2.0) + Vector3(0, 6.0, 0), 1.8, 11.0, SUNGOLD, false)
	for s in [-1.0, 1.0]:
		furnace(Vector2(ALTAR.x + s * 5.0, ALTAR.y - 0.5), DOWN, s > 0.0)
	c.occupy(al, 5.0)
	# the sun wheel on the floor: a ring of eight glyph stones round the centre (walk-over)
	for i in 8:
		c.prop("Waste_Gears_Scatter", H(22.5 + 45.0 * i, 7.0), 45.0 * i, 0.7, {"none": true})
	c.light(ctr + Vector3(0, 6.0, 0), 1.6, 16.0, FORGEFIRE)
	var boss := c.marker(LayoutBoss.new(), "Boss_Sunswallower", S(HALL.x, HALL.y + 1.0), DOWN, {
		"enemy_id": "sunswallower", "level_bonus": 1, "seal_point": gate, "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "emberrest", "return_spawn": "default", "return_label": "Return to Emberrest",
		"return_point": S(HALL.x - 6.0, HALL.y - 9.0), "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, RING_R + 2.0)


# ----------------------------------------------------------------- borders: the basin's basalt and ruin
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var walls := ["Waste_Temple_Wall_Ruin", "Waste_Basalt_Columns", "Waste_Rock_Spire", "Waste_Temple_Wall"]
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, walls, true, 1.0)
	border([Vector2(x0, y1), Vector2(x1, y1)], 6.0, walls, true, 1.0)
	border([Vector2(x1, y1), Vector2(x1, y0)], 6.0, walls, true, 1.0)
	border([Vector2(x0, y0), Vector2(ENTRY.x - 6.0, y0)], 6.0, walls, true, 1.0)
	border([Vector2(ENTRY.x + 6.0, y0), Vector2(x1, y0)], 6.0, walls, true, 1.0)
	# beyond the basin: spires and the temple's broken towers in the haze (no colliders)
	for v in [Vector2(-44, 30), Vector2(44, 12), Vector2(-42, -20), Vector2(40, -36), Vector2(-14, 62), Vector2(22, 60)]:
		var name: String = ["Waste_Rock_Spire", "Waste_Temple_Column", "Waste_Sun_Pillar", "Waste_Basalt_Columns"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.3, 1.8), {"none": true}, 0.0)


func _dressing() -> void:
	c.begin("Dressing")
	var field := Rect2(AREA.position + Vector2(3, 3), AREA.size - Vector2(6, 6))
	scatter_in(["Waste_Obsidian_Shards"], 8, field, 5.0, {})
	scatter_in(["Waste_Temple_Column_Fallen"], 4, field, 8.0, {})
	scatter_in(["Waste_Basalt_Columns"], 5, field, 5.0, {})
	scatter_in(["Waste_Dune"], 8, field, 7.0)
	scatter_in(["Waste_Gears_Scatter"], 6, field, 4.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("dune_sand", S(0, -2), Vector2(110, 140), DOWN)
	for i in 10:
		var p := S(c.rng.randf_range(-26.0, 26.0), c.rng.randf_range(-46.0, 0.0))
		c.ground(["basalt", "waste_ash", "basalt"][i % 3], p, Vector2(c.rng.randf_range(8.0, 14.0),
			c.rng.randf_range(7.0, 12.0)), c.rng.randf() * 90.0, 1, 3.5)
	# the sanctum floor: ash round the rim, flagstone inside, the sun wheel of crust and basalt in the middle
	c.ground("waste_ash", S(HALL.x, HALL.y), Vector2(RING_R * 1.85, RING_R * 1.85), DOWN, 1, 3.0)
	c.ground("sun_flagstone", S(HALL.x, HALL.y), Vector2(17.0, 17.0), DOWN, 2, 3.0)
	c.ground("lava_crust", S(HALL.x, HALL.y), Vector2(9.5, 9.5), 0.0, 3, 2.5)
	for i in 4:  # cool basalt slabs between the sun wheel and the gutters
		c.ground("basalt", H(45.0 + 90.0 * i, 12.0), Vector2(7.0, 5.0), c.rng.randf() * 90.0, 2, 2.0)
	c.ground("basalt", S(HALL.x, HALL.y), Vector2(5.0, 5.0), 0.0, 4, 1.2)
	c.ground("basalt", S(ALTAR.x, ALTAR.y - 1.0), Vector2(13.0, 7.0), DOWN, 4, 1.2)
