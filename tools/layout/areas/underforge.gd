extends "res://tools/layout/forge_dungeon.gd"
## FP-11f: the Underforge (REGION_EMBER_WASTE §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- underforge --fresh
##
## The Concord's forge halls under the temple, level 18: seven chambers walled in sun-glyph sandstone on a
## basalt floor, lava in the channels, rows of heat vents firing in turns. Two forge locks bar the way down.
## Screen directions (north = up), the player comes down the basalt stair from the Glass Dunes at the bottom:
##   landing     the stair up to the dunes, the waypoint, a lore plate
##   vent hall   (centre) two rows of four vents that erupt in turn, west to east and back – a wave to read
##   smelter     (west) furnaces and anvils; three vents guard forge valve 1 (`underforge_valve_smelter`)
##   quench hall (east) cooling basalt, pipe runs; three vents guard forge valve 2 (`underforge_valve_quench`)
##   foundry     (north, behind the Ember Gate: valves 1 + 2) a lava channel across the floor with a bridge in
##               the middle, furnaces on the north wall; forge valve 4 (`underforge_valve_foundry`)
##   bellows     (west of the foundry) the bellows pipes; two vents guard forge valve 3
##               (`underforge_valve_bellows`); in its corner the glass cache's cooling valve (`underforge_cache`)
##   glass cache (east of the foundry, S4) an iron door, two chests
##   the deep stair (north, behind the Crucible Gate: valves 3 + 4) the stair down to the Crucible Deep

const SCENE := "res://scenes/world/underforge.tscn"
const AREA_SCRIPT := "res://scripts/world/underforge.gd"
const ROOT_NAME := "Underforge"
const SEED := 1818
const AREA_SCRIPT_CLASS := preload("res://scripts/world/underforge.gd")

const AREA := Rect2(-50, -14, 100, 128)
const LANDING := [Vector2(0, 0), Vector2(24, 16)]
const VENT_HALL := [Vector2(0, 32), Vector2(30, 26)]
const SMELTER := [Vector2(-34, 32), Vector2(22, 22)]
const QUENCH := [Vector2(34, 32), Vector2(22, 22)]
const FOUNDRY := [Vector2(0, 72), Vector2(34, 28)]
const BELLOWS := [Vector2(-36, 72), Vector2(22, 20)]
const CACHE := [Vector2(29, 72), Vector2(12, 12)]
const DEEP := [Vector2(0, 104), Vector2(18, 16)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	# underground: no sky, a dim cool fill from the basalt, the forges' orange the only strong light
	look.merge({"background_color": Color(0.02, 0.015, 0.012), "fog_color": Color(0.09, 0.06, 0.05),
		"fog_density": 0.02, "ambient_color": Color(0.38, 0.4, 0.5), "ambient_energy": 0.6,
		"sun_color": Color(0.85, 0.75, 0.7), "sun_energy": 0.35, "sun_rotation": Vector3(-62, -40, 0)}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_structure()
	_landing()
	_vent_hall()
	_smelter()
	_quench()
	_foundry()
	_bellows()
	_cache()
	_deep_stair()
	_ground()


# ----------------------------------------------------------------- walls
func _structure() -> void:
	c.begin("Structure")
	room(LANDING, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, -8), Vector2(0, -13))
	corridor(Vector2(0, 8), Vector2(0, 19))
	room(VENT_HALL, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-15, 32), Vector2(-23, 32))
	room(SMELTER, {"E": [0.0]})
	corridor(Vector2(15, 32), Vector2(23, 32))
	room(QUENCH, {"W": [0.0]})
	corridor(Vector2(0, 45), Vector2(0, 58))
	room(FOUNDRY, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-17, 72), Vector2(-25, 72))
	room(BELLOWS, {"E": [0.0]})
	corridor(Vector2(17, 72), Vector2(23, 72))
	room(CACHE, {"W": [0.0]})  # walled either side of the corridor mouth
	corridor(Vector2(0, 86), Vector2(0, 96))
	room(DEEP, {"S": [0.0]})


## A forge lock: an iron gate across a corridor mouth, two temple columns closing the gap beside its jambs.
func _forge_lock(at: Vector2, yaw: float, flags: Array[String], locked: String, opened: String) -> void:
	var p := S(at.x, at.y)
	c.door(LayoutDoor.Model.IRON, p, yaw, flags, locked, opened)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Temple_Column", LayoutComposer.at(p, yaw, Vector3(s * 3.4, 0, 0)), 0.0, 0.85)
	c.light(p + Vector3(0, 3.2, 0), 0.9, 6.0, FORGEFIRE, false)
	c.occupy(p, 3.5)


## A forge valve (FP-11c VALVE switch style on Waste_Valve) that sets `flag`.
func _valve(at: Vector2, face_to: Vector2, flag: String, text: String, label: String = "Close the forge valve") -> void:
	var p := S(at.x, at.y)
	c.point(LayoutPoint.Kind.SWITCH, p, LayoutComposer.face(p, S(face_to.x, face_to.y)), {"style": LayoutPoint.SwitchStyle.VALVE,
		"flag": flag, "label": label, "text": text})
	c.occupy(p, 2.4)


# ----------------------------------------------------------------- the landing (south)
func _landing() -> void:
	c.begin("Landing")
	var cen: Vector2 = LANDING[0]
	c.spawn("default", S(0, -4.5), UP)
	c.spawn("from_dunes", S(0, -4.5), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -11.0), DOWN, {"target_area": "glass_dunes", "target_spawn": "from_underforge",
		"label": "The Glass Dunes (the basalt stair)", "model": "none"})
	c.prop("Waste_Temple_Stairs", S(0, -10.5), DOWN, 1.25, {"none": true})
	c.light(S(0, -10.0) + Vector3(0, 3.5, 0), 1.1, 8.0, Color(1.0, 0.75, 0.5), false)  # the desert's glare down the stair
	c.occupy(S(0, -7.5), 4.0)
	var wp := S(-8.0, -3.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, RIGHT)
	c.occupy(wp, 2.8)
	c.point(LayoutPoint.Kind.SIGN, S(8.0, 5.0), LEFT, {"label": "Read the shift plate",
		"text": "THE FIRE IS FED OR THE FIRE FEEDS. – A brass plate on the wall. Under it, scratched later: The valves lock the gates. Two to the Foundry, two to the Deep. Shut them all and the forge breathes slower."})
	c.occupy(S(8.0, 5.0), 1.6)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Basalt_Columns", S(cen.x + s * 9.0, cen.y + 5.5), c.rng.randf() * 360.0, 0.8)
	c.prop("Waste_Gears_Scatter", S(6.5, -3.0), 30.0, 1.0, {"none": true})
	c.pack("landing", S(3.0, 5.0), E(["cinder_husk", "cinder_construct"]), 4, 2.5)


# ----------------------------------------------------------------- the vent hall (centre)
func _vent_hall() -> void:
	c.begin("VentHall")
	var cen: Vector2 = VENT_HALL[0]
	# two rows of four vents; the south row erupts west to east, the north row east to west (a 4 s beat)
	for k in 4:
		var x := -9.0 + 6.0 * k
		vent(Vector2(cen.x + x, cen.y - 4.5), 4.0, float(k))
		vent(Vector2(cen.x + x, cen.y + 4.5), 4.0, float(3 - k))
	# lava gutters along the west and east walls, north of the doorways
	lava(Vector2(cen.x - 13.0, cen.y + 5.0), Vector2(cen.x - 13.0, cen.y + 11.5), false)
	lava(Vector2(cen.x + 13.0, cen.y + 5.0), Vector2(cen.x + 13.0, cen.y + 11.5), false)
	c.light(S(cen.x, cen.y + 0.5) + Vector3(0, 4.0, 0), 1.4, 13.0, FORGEFIRE, false)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Pipes", S(cen.x + s * 10.0, cen.y - 11.0), DOWN + 90.0, 1.0)
		c.prop("Waste_Basalt_Columns", S(cen.x + s * 12.5, cen.y - 9.5), c.rng.randf() * 360.0, 0.75)
	c.pack("vent_hall", S(cen.x - 1.0, cen.y + 9.5), E(["cinder_construct", "forgewright", "cinder_husk"]), 5, 3.0,
		{"rare_chance": 0.1})


# ----------------------------------------------------------------- the smelter (west): forge valve 1
func _smelter() -> void:
	c.begin("Smelter")
	var cen: Vector2 = SMELTER[0]
	var flag: String = AREA_SCRIPT_CLASS.VALVES[0]
	furnace(Vector2(cen.x - 8.0, cen.y + 6.5), RIGHT)
	furnace(Vector2(cen.x - 8.0, cen.y - 6.5), RIGHT, false)
	c.prop("Waste_Forge_Anvil", S(cen.x - 2.0, cen.y + 6.0), 20.0, 1.0)
	c.prop("Waste_Forge_Anvil", S(cen.x + 3.5, cen.y - 7.0), 110.0, 0.9)
	c.occupy(S(cen.x - 2.0, cen.y + 6.0), 1.5)
	c.occupy(S(cen.x + 3.5, cen.y - 7.0), 1.5)
	c.prop("Waste_Lava_Pool", S(cen.x - 3.0, cen.y - 2.0), 0.0, 0.9, {"none": true})
	c.marker(LayoutHazard.new(), "Hazard_Pool", S(cen.x - 3.0, cen.y - 2.0), 0.0, {"circle": true,
		"size": Vector2(3.0, 3.0), "kind": "burn"})
	c.occupy(S(cen.x - 3.0, cen.y - 2.0), 2.4)
	# three vents across the room's west half guard the valve
	for k in 3:
		vent(Vector2(cen.x - 3.0 + 3.0 * k, cen.y + 2.5), 3.5, float(k) * 1.1, flag)
	_valve(Vector2(cen.x - 7.5, cen.y + 1.0), cen, flag,
		"The wheel grinds round. A gate somewhere to the north shudders: one of the Ember Gate's two locks lets go, and the smelter's vents choke and die.")
	c.pack("smelter", S(cen.x + 2.5, cen.y - 2.0), E(["cinder_construct", "cinder_husk", "forgewright"]), 5, 3.0,
		{"rare_chance": 0.12, "min_magic": 1})
	scatter_in(["Waste_Gears_Scatter"], 2, inner(SMELTER, 2.5), 4.0)


# ----------------------------------------------------------------- the quench hall (east): forge valve 2
func _quench() -> void:
	c.begin("QuenchHall")
	var cen: Vector2 = QUENCH[0]
	var flag: String = AREA_SCRIPT_CLASS.VALVES[1]
	# the quench: cool basalt and blackened brass, the one place the forge lets the metal rest
	for v in [Vector2(6.5, 6.5), Vector2(-5.5, 7.0), Vector2(7.5, -6.0)]:
		c.prop("Waste_Basalt_Columns", S(cen.x + v.x, cen.y + v.y), c.rng.randf() * 360.0, 1.0)
		c.occupy(S(cen.x + v.x, cen.y + v.y), 1.8)
	c.prop("Waste_Pipes", S(cen.x, cen.y + 8.5), DOWN + 90.0, 1.1)
	c.prop("Waste_Pipes", S(cen.x + 8.5, cen.y), DOWN, 1.0)
	c.prop("Waste_Brass_Wreck", S(cen.x - 5.0, cen.y - 6.5), 15.0, 0.85)
	c.occupy(S(cen.x - 5.0, cen.y - 6.5), 2.5)
	c.light(S(cen.x, cen.y) + Vector3(0, 3.0, 0), 1.0, 10.0, COOLGLOW, false)
	for k in 3:
		vent(Vector2(cen.x + 3.0, cen.y - 4.0 + 3.0 * k), 3.5, float(2 - k) * 1.1, flag)
	_valve(Vector2(cen.x + 7.5, cen.y + 1.0), cen, flag,
		"The wheel turns stiffly. Steam bursts from the pipes, the quench hall's vents go dark – and to the north one of the Ember Gate's locks lets go.")
	c.pack("quench", S(cen.x - 2.5, cen.y + 2.0), E(["brass_sentinel", "sun_acolyte", "cinder_construct"]), 5, 3.0,
		{"rare_chance": 0.12, "min_magic": 1})


# ----------------------------------------------------------------- the foundry (north): the Ember Gate, forge valve 4
func _foundry() -> void:
	c.begin("Foundry")
	var cen: Vector2 = FOUNDRY[0]
	var gate_flags: Array[String] = E([AREA_SCRIPT_CLASS.VALVES[0], AREA_SCRIPT_CLASS.VALVES[1]])
	_forge_lock(Vector2(cen.x, cen.y - 14.0), DOWN, gate_flags,
		"The Ember Gate. Two brass lock-wheels in the frame, both spinning hot. Two forge valves – west and east of the vent hall – hold it.",
		"Both locks cool with a hiss. The Ember Gate grinds up into the dark.")
	# the lava channel across the floor, a basalt bridge in the middle
	lava(Vector2(cen.x - 16.0, cen.y + 1.0), Vector2(cen.x - 3.5, cen.y + 1.0))
	lava(Vector2(cen.x + 3.5, cen.y + 1.0), Vector2(cen.x + 16.0, cen.y + 1.0), false)
	c.ground("basalt", S(cen.x, cen.y + 1.0), Vector2(6.0, 6.0), DOWN, 4, 0.6)
	furnace(Vector2(cen.x - 9.0, cen.y + 12.0), DOWN)
	furnace(Vector2(cen.x + 9.0, cen.y + 12.0), DOWN, false)
	for x in [-11.0, -4.0, 5.0, 11.5]:
		c.prop("Waste_Forge_Anvil", S(cen.x + x, cen.y + (6.0 if x < 0 else -6.5)), c.rng.randf() * 360.0, 1.0)
		c.occupy(S(cen.x + x, cen.y + (6.0 if x < 0 else -6.5)), 1.5)
	c.prop("Waste_Gear_Giant", S(cen.x - 12.0, cen.y - 9.5), DOWN + 10.0, 0.9)
	c.occupy(S(cen.x - 12.0, cen.y - 9.5), 2.6)
	var flag: String = AREA_SCRIPT_CLASS.VALVES[3]
	_valve(Vector2(cen.x + 13.5, cen.y + 10.5), cen, flag,
		"The great wheel turns. North, behind the foundry, one of the Crucible Gate's locks falls open.")
	c.pack("foundry_south", S(cen.x + 4.0, cen.y - 6.0), E(["cinder_construct", "cinder_husk", "forgewright"]), 6, 3.0,
		{"rare_chance": 0.12})
	c.pack("foundry_north", S(cen.x - 2.0, cen.y + 8.0), E(["brass_sentinel", "forgewright", "sun_acolyte"]), 5, 3.0,
		{"rare_chance": 0.2, "min_magic": 1})


# ----------------------------------------------------------------- the bellows (west of the foundry): forge valve 3, the cache valve
func _bellows() -> void:
	c.begin("Bellows")
	var cen: Vector2 = BELLOWS[0]
	var flag: String = AREA_SCRIPT_CLASS.VALVES[2]
	for y in [-5.0, 0.0, 5.0]:
		c.prop("Waste_Pipes", S(cen.x - 6.0, cen.y + y), DOWN, 1.0)
	c.prop("Waste_Brass_Wreck", S(cen.x + 2.0, cen.y + 6.5), 80.0, 1.0)
	c.occupy(S(cen.x + 2.0, cen.y + 6.5), 2.6)
	for k in 2:
		vent(Vector2(cen.x - 1.0, cen.y - 2.0 + 4.0 * k), 3.0, float(k) * 1.5, flag)
	furnace(Vector2(cen.x + 6.0, cen.y - 6.5), UP)
	_valve(Vector2(cen.x - 7.5, cen.y + 7.0), cen, flag,
		"The bellows sigh and fall still. Their vents die – and beyond the foundry one of the Crucible Gate's locks falls open.")
	# the glass cache's cooling valve, half hidden behind the pipes in the south-west corner (S4)
	_valve(Vector2(cen.x - 8.5, cen.y - 7.5), cen, AREA_SCRIPT_CLASS.CACHE_FLAG,
		"The wheel turns. Across the foundry, something glassy cracks with a sound like a bell.", "Close the cooling valve")
	c.pack("bellows", S(cen.x + 2.5, cen.y - 1.0), E(["cinder_construct", "brass_sentinel", "forgewright"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})


# ----------------------------------------------------------------- the glass cache (S4)
func _cache() -> void:
	c.begin("GlassCache")
	var cen: Vector2 = CACHE[0]
	var door := S(cen.x - 6.0, cen.y)
	c.door(LayoutDoor.Model.IRON, door, LEFT, E([AREA_SCRIPT_CLASS.CACHE_FLAG]),
		"An iron door sealed with a skin of fused glass. Somewhere a cooling valve keeps it hot.",
		"The glass skin cracks and falls away in shards. The door swings in.")
	c.prop("Waste_Obsidian_Shards", S(cen.x + 3.5, cen.y + 3.5), 10.0, 0.8)
	c.prop("Waste_Obsidian_Shards", S(cen.x + 3.0, cen.y - 4.0), 140.0, 0.6)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, S(cen.x + 2.0, cen.y + s * 2.0), LEFT)
	c.light(S(cen.x + 1.0, cen.y) + Vector3(0, 1.6, 0), 1.0, 6.0, COOLGLOW, false)
	c.occupy(S(cen.x, cen.y), 5.0)


# ----------------------------------------------------------------- the deep stair (north): the Crucible Gate
func _deep_stair() -> void:
	c.begin("DeepStair")
	var cen: Vector2 = DEEP[0]
	var gate_flags: Array[String] = E([AREA_SCRIPT_CLASS.VALVES[2], AREA_SCRIPT_CLASS.VALVES[3]])
	_forge_lock(Vector2(cen.x, cen.y - 8.0), DOWN, gate_flags,
		"The Crucible Gate. Its two lock-wheels glow white. The bellows and the foundry's great valve hold it.",
		"The last locks cool. The Crucible Gate rises, and heat like a hand pushes up from the stair below.")
	c.pack("deep_guard", S(cen.x, cen.y - 16.0), E(["brass_sentinel", "brass_sentinel", "forgewright"]), 4, 2.5,
		{"rare_chance": 0.25, "min_magic": 1})
	c.spawn("from_crucible", S(cen.x, cen.y), DOWN)
	c.prop("Waste_Temple_Stairs", S(cen.x, cen.y + 5.5), DOWN, 1.2, {"none": true})
	c.point(LayoutPoint.Kind.PORTAL, S(cen.x, cen.y + 5.0), UP, {"target_area": "crucible_deep",
		"target_spawn": "from_underforge", "label": "The Crucible Deep (the furnace stair)", "model": "none"})
	c.light(S(cen.x, cen.y + 5.0) + Vector3(0, 2.0, 0), 1.8, 8.0, WHITEHOT, false)
	c.occupy(S(cen.x, cen.y + 4.0), 3.5)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Sun_Pillar", S(cen.x + s * 6.0, cen.y + 4.0), DOWN, 0.75)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("basalt", S(0, 50), Vector2(116, 140), DOWN)
	for r in [LANDING, VENT_HALL, SMELTER, QUENCH, FOUNDRY, BELLOWS, CACHE, DEEP]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("waste_ash", S(cen.x, cen.y), size + Vector2(1, 1), DOWN, 1, 1.5)
	for seg in [[Vector2(0, -13), Vector2(0, 96)], [Vector2(-23, 32), Vector2(23, 32)], [Vector2(-25, 72), Vector2(23, 72)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("sun_flagstone", S(a.x, a.y), S(b.x, b.y), DOOR - 2.0, 2, 1.0)
	# lava crust round the vent rows and under the smelter's pool
	c.ground("lava_crust", S(VENT_HALL[0].x, VENT_HALL[0].y), Vector2(24, 13), DOWN, 2, 2.0)
	c.ground("lava_crust", S(SMELTER[0].x - 3.0, SMELTER[0].y), Vector2(9, 9), DOWN, 2, 1.5)
	c.ground("basalt", S(QUENCH[0].x, QUENCH[0].y), Vector2(14, 14), DOWN + 20.0, 2, 2.5)
