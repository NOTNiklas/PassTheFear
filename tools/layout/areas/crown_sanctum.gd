extends RegionComposition
## FP-10g: the Crown Sanctum (REGION_SUNKEN_CROWN §4.6), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- crown_sanctum --fresh
##
## The Drowned Emperor's throne hall at the bottom of the trough, level 15, about 60 × 96 m. Screen
## directions (north = up):
##   south      the drowned stair down from Saltmere, the waypoint
##   approach   a processional way lined with the statues of the mage-kings, two packs of the Emperor's
##              court, a pearl-altar shrine before the gate
##   north      the round throne hall: a ring of drowned walls and columns open to the sky, water standing
##              on its rim. The Crown Gate (VAULT) opens only to the Tide Sigil (`coral_thessane_defeated`)
##              and the Pearl Seal together. Inside, the Drowned Emperor waits before his coral throne (3
##              phases: tide volleys, whirlpool pools, the maelstrom). Engaging seals the gate; his defeat
##              sets `drowned_emperor_defeated` and opens the way home to Saltmere.

const SCENE := "res://scenes/world/crown_sanctum.tscn"
const AREA_SCRIPT := "res://scripts/world/crown_sanctum.gd"
const ROOT_NAME := "CrownSanctum"
const SEED := 1515

const AREA := Rect2(-30, -50, 60, 96)
const ENTRY := Vector2(0, -44)
const HALL := Vector2(0, 24)
## The hall's wall ring (screen metres from HALL). The maelstrom (edge_radius 12 + 1.6, pieces 4.6 m)
## reaches about 15.9 m, inside the columns.
const RING_R := 18.5
const WALLS := 18
const THRONE := Vector2(0, HALL.y + 12.0)
## The gate's requirements: the Tide Sigil (the flag Archivist Thessane's defeat sets) and the Pearl Seal.
const GATE_FLAG := "coral_thessane_defeated"
const GATE_ITEM := "pearl_seal"
const EMBER := Color(1.0, 0.62, 0.32)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := SUNKEN.duplicate()
	# the bottom of the trough: deeper mist, a dimmer sun, a little warmth from the throne's braziers
	look.merge({"fog_density": 0.021, "sun_energy": 0.8, "ambient_energy": 0.5,
		"fog_color": Color(0.07, 0.12, 0.14)}, true)
	look.merge(screen_bounds(AREA, 4.0))
	c.look(look)
	_entry()
	_hall()
	_approach()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- south: the drowned stair in, the waypoint
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.spawn("from_saltmere", S(ENTRY.x, ENTRY.y + 3.0), UP)
	var arch := S(ENTRY.x, ENTRY.y - 2.5)
	c.prop("Sunk_Arch", arch, UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 3.5), DOWN, {"target_area": "saltmere",
		"target_spawn": "from_sanctum", "label": "Saltmere Landing (the drowned stair)", "model": "none"})
	c.light(arch + Vector3(0, 5.0, 0), 1.1, 7.0, TIDE, false)
	c.occupy(arch, 6.0)
	var wp := S(ENTRY.x + 8.5, ENTRY.y + 5.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LEFT)
	c.occupy(wp, 3.0)


# ----------------------------------------------------------------- the processional way, the mage-kings, two packs
func _approach() -> void:
	c.begin("Approach")
	var gate_y := HALL.y - RING_R
	c.path("wet_flagstone", S(ENTRY.x, ENTRY.y), S(0, gate_y - 1.0), 7.0, 2, 1.6)
	for t in 10:
		c.occupy(S(0, lerpf(ENTRY.y, gate_y, float(t) / 9.0)), 3.2)
	# the statues of the mage-kings line the way, each looking across it at his rival
	for y in [-32.0, -21.0, -10.0]:
		for s in [-1.0, 1.0]:
			var p := S(s * 7.5, y)
			c.prop("Sunk_Statue_King", p, LayoutComposer.face(p, S(0, y)), 0.95)
			c.prop("Sunk_Column_Broken", S(s * 10.5, y + 4.5), c.rng.randf() * 360.0, 0.85)
			c.occupy(p, 2.6)
	c.point(LayoutPoint.Kind.SIGN, S(-4.2, -36.0), RIGHT, {"label": "The Way of the Mage-Kings",
		"text": "Nine sovereigns of the Tidecrown, carved where the sea once kept them. The last plinth is empty: the last sovereign would not be carved. He meant to stand here himself, forever."})
	c.pack("approach_low", S(-5.0, -27.0), E(["crownguard", "drowned_courtier", "tidecaller"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})
	c.pack("approach_high", S(5.0, -6.0), E(["reef_stalker", "crownguard", "pearl_archivist"]), 6, 3.0,
		{"rare_chance": 0.2, "min_magic": 2})
	# a shrine beside the last statue, before the gate
	var sh := S(-12.0, -2.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, RIGHT, {"model": "Sunk_Pearl_Altar"})
	c.light(sh + Vector3(0, 1.8, 0), 1.0, 6.0, Color(0.85, 0.95, 1.0), false)
	c.occupy(sh, 3.5)


## A point in the hall's frame: polar (screen degrees, radius) round its centre.
static func H(deg: float, r: float) -> Vector3:
	return P(deg, r, HALL)


# ----------------------------------------------------------------- north: the round throne hall and the Emperor
func _hall() -> void:
	c.begin("ThroneHall")
	var ctr := S(HALL.x, HALL.y)
	for i in WALLS:
		if i == 0:
			continue  # the Crown Gate
		var a := 270.0 + 360.0 * float(i) / float(WALLS)
		var p := H(a, RING_R)
		# the frieze faces into the hall
		c.prop("Sunk_Wall", p, LayoutComposer.face(p, ctr), 1.08, {"fade": true})
		if i % 2 == 1:
			var q := H(a + 10.0, RING_R - 1.5)
			c.prop("Sunk_Column" if i % 4 == 1 else "Sunk_Column_Broken", q, c.rng.randf() * 360.0, 0.9)
	var gate := H(270.0, RING_R)
	var gyaw := LayoutComposer.face(gate, ctr)
	c.door(LayoutDoor.Model.VAULT, gate, gyaw, E([GATE_FLAG]),
		"The Crown Gate. Two locks: a sigil-shaped hollow, still wet, and a socket the size of a great pearl. The Tide Sigil and the Pearl Seal, Oriel said. Both.",
		"The Tide Sigil wakes in its hollow and the Pearl Seal sinks into its socket. The Crown Gate rolls aside.",
		GATE_ITEM)
	for s in [-1.0, 1.0]:
		c.light(LayoutComposer.at(gate, gyaw, Vector3(s * 3.4, 4.6, -1.2)), 1.3, 6.5, EMBER)
	c.occupy(gate, 4.5)
	# the throne: a dais of drowned steps under the greatest of the mage-kings, braziers burning warm
	var th := S(THRONE.x, THRONE.y)
	c.prop("Sunk_Stairs", th, DOWN, 1.1)
	c.prop("Sunk_Statue_King", S(THRONE.x, THRONE.y + 3.6), DOWN, 1.35)
	c.light(S(THRONE.x, THRONE.y + 3.0) + Vector3(0, 6.5, 0), 1.6, 10.0, TIDE, false)
	for s in [-1.0, 1.0]:
		var b := S(THRONE.x + s * 4.2, THRONE.y - 0.5)
		c.prop("Sunk_Brazier", b, DOWN, 1.1)
		c.light(b + Vector3(0, 1.9, 0), 2.2, 8.0, EMBER)
		c.prop("Sunk_Treasure", S(THRONE.x + s * 7.0, THRONE.y - 1.5), DOWN + s * 30.0, 0.9)
	c.occupy(th, 5.0)
	for v in [Vector2(-8, -6), Vector2(9, -3), Vector2(-4, 7)]:
		c.prop("Sunk_Shells", S(HALL.x + v.x, HALL.y + v.y), c.rng.randf() * 360.0, 0.8, {"none": true})
	var boss := c.marker(LayoutBoss.new(), "Boss_DrownedEmperor", S(HALL.x, HALL.y + 1.0), DOWN, {
		"enemy_id": "drowned_emperor", "level_bonus": 1, "seal_point": gate, "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "saltmere", "return_spawn": "from_sanctum", "return_label": "Return to Saltmere Landing",
		"return_point": S(HALL.x - 6.0, HALL.y - 9.0), "defeat_flag": "drowned_emperor_defeated"})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, RING_R + 2.0)


# ----------------------------------------------------------------- borders: the trough's walls of ruin and rock
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var walls := ["Sunk_Wall_Ruin", "Sunk_Rock_Barnacle", "Sunk_Wall", "Nature_Cliff_B"]
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, walls, true, 1.0)
	border([Vector2(x0, y1), Vector2(x1, y1)], 6.0, walls, true, 1.0)
	border([Vector2(x1, y1), Vector2(x1, y0)], 6.0, walls, true, 1.0)
	border([Vector2(x0, y0), Vector2(ENTRY.x - 6.0, y0)], 6.0, walls, true, 1.0)
	border([Vector2(ENTRY.x + 6.0, y0), Vector2(x1, y0)], 6.0, walls, true, 1.0)
	# beyond the walls the trough rises: drowned towers in the mist (no colliders)
	for v in [Vector2(-44, 30), Vector2(44, 12), Vector2(-42, -20), Vector2(40, -36), Vector2(-14, 62), Vector2(22, 60)]:
		var name: String = ["Sunk_Column", "Sunk_Statue_King", "Sunk_Column_Broken", "Sunk_Arch"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.1, 1.5), {"none": true}, 0.0)


func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, col: Dictionary = {"none": true}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(names[c.rng.randi() % names.size()], p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.2), col, 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var field := Rect2(AREA.position + Vector2(3, 3), AREA.size - Vector2(6, 6))
	_screen_scatter(["Sunk_Coral_A", "Sunk_Coral_Fan"], 22, field, 3.5, {})
	_screen_scatter(["Sunk_Column_Fallen"], 4, field, 8.0, {})
	_screen_scatter(["Sunk_Rock_Barnacle"], 6, field, 5.0, {})
	_screen_scatter(["Sunk_Kelp_A", "Sunk_Kelp_B"], 14, field, 3.0)
	_screen_scatter(["Sunk_Shells"], 12, field, 3.0)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("tidal_sand", S(0, -2), Vector2(110, 140), DOWN)
	for i in 10:
		var p := S(c.rng.randf_range(-26.0, 26.0), c.rng.randf_range(-46.0, 42.0))
		c.ground(["kelp_mat", "wet_flagstone", "kelp_mat"][i % 3], p, Vector2(c.rng.randf_range(8.0, 14.0),
			c.rng.randf_range(7.0, 12.0)), c.rng.randf() * 90.0, 1, 3.5)
	# the hall floor, water standing on its rim where the walls weep
	c.ground("wet_flagstone", S(HALL.x, HALL.y), Vector2(RING_R * 1.7, RING_R * 1.7), DOWN, 2, 4.0)
	for i in 12:
		var a := 15.0 + 30.0 * i
		var p := H(a, RING_R - 2.6)
		c.ground("shallows", p, Vector2(7.5, 4.5), LayoutComposer.face(p, S(HALL.x, HALL.y)), 3, 1.4)
	c.ground("stone", S(THRONE.x, THRONE.y - 1.0), Vector2(12.0, 7.0), DOWN, 4, 1.2)
