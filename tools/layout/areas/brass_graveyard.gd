extends RegionComposition
## FP-11e: the Brass Graveyard (REGION_EMBER_WASTE §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- brass_graveyard --fresh
##
## 100 × 120 m of the Concord's machine yard and the ruined temple quarter above it, levels 17–18. Screen
## directions (north = up):
##   west        the pass in from the Glass Dunes, the waypoint and a forge shrine
##   north       the temple quarter: column rows, broken walls, sun pillars; the north wind valve
##   south       the machine yard: giant gears, brass wrecks, pipe runs, a row of heat vents and a lava channel;
##               the south wind valve (it also seals the vents)
##   east        the east wind valve among the wrecks
##   centre-east the foreman's yard behind a brass gate, hidden in a permanent sandstorm: with all three valves
##               closed the storm dies and the gate opens on Foreman Vask (named rare Brass Sentinel), who drops
##               the Sun Gear
##   north-west  the glass-sealed cache (S4); its cooling valve hidden in the south-east
##   north-east  the temple road (sealed until FP-11g)
## Each valve also stills the storm lane in its own street. About fifty monsters.

const SCENE := "res://scenes/world/brass_graveyard.tscn"
const AREA_SCRIPT := "res://scripts/world/brass_graveyard.gd"
const ROOT_NAME := "BrassGraveyard"
const SEED := 1733
const AREA_SCRIPT_CLASS := preload("res://scripts/world/brass_graveyard.gd")

const AREA := Rect2(-50, -60, 100, 120)
const ENTRY := Vector2(-44, -8)
const YARD := Vector2(22, 10)
## Half the yard's side and where its gate stands (west side, facing the entry).
const HALF := 10.0
const VALVE_N := Vector2(-6, 44)
const VALVE_S := Vector2(-2, -44)
const VALVE_E := Vector2(42, -22)
const CACHE := Vector2(-40, 46)
const CACHE_VALVE := Vector2(40, -50)
const TEMPLE_ROAD := Vector2(40, 54)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	# brass and smoke: a little more haze, a hotter ambient from the forges
	look.merge({"fog_density": 0.016, "ambient_color": Color(0.42, 0.32, 0.26)}, true)
	look.merge(screen_bounds(AREA, 8.0))
	c.look(look)
	_entry()
	_yard()
	_valves()
	_temple_quarter()
	_machine_yard()
	_cache()
	_temple_road()
	_packs()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


## A point in the yard's frame: `rx` metres right and `ry` metres up the screen from its centre.
static func Y(rx: float, ry: float) -> Vector3:
	return S(YARD.x + rx, YARD.y + ry)


# ----------------------------------------------------------------- west: the pass, the waypoint, the shrine
func _entry() -> void:
	c.begin("Entry")
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x - 4.5, ENTRY.y), LEFT + 180.0, {"target_area": "glass_dunes",
		"target_spawn": "from_graveyard", "label": "The Glass Dunes", "model": "none"})
	c.spawn("default", S(ENTRY.x + 3.0, ENTRY.y), RIGHT + 180.0)
	c.spawn("from_dunes", S(ENTRY.x + 3.0, ENTRY.y), RIGHT + 180.0)
	c.prop("Village_Signpost", S(ENTRY.x + 1.0, ENTRY.y + 3.5), RIGHT, 0.9)
	c.occupy(S(ENTRY.x, ENTRY.y), 5.0)
	var wp := S(ENTRY.x + 8.0, ENTRY.y + 8.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(0, 0)))
	c.occupy(wp, 3.0)
	var sh := S(ENTRY.x + 8.0, ENTRY.y - 9.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, LayoutComposer.face(sh, S(0, -9)), {"model": "Waste_Forge_Furnace"})
	c.prop("Waste_Forge_Anvil", sh + S(3.0, 1.5), 60.0, 0.9)
	c.occupy(sh, 3.5)


# ----------------------------------------------------------------- centre-east: the foreman's yard
func _yard() -> void:
	c.begin("ForemansYard")
	var fwd := RIGHT + 180.0  # the gate faces west (screen-left), towards the entry
	# walls: north, east, south full; west either side of the gate
	for k in [-1.0, 0.0, 1.0]:
		c.prop("Waste_Temple_Wall", Y(k * 6.4, HALF), DOWN, 1.05, {"fade": true})
		c.prop("Waste_Temple_Wall", Y(k * 6.4, -HALF), DOWN, 1.05, {"fade": true})
		c.prop("Waste_Temple_Wall", Y(HALF, k * 6.4), RIGHT, 1.05, {"fade": true})
	for s in [-1.0, 1.0]:
		c.prop("Waste_Temple_Wall", Y(-HALF, s * 6.7), RIGHT, 0.9, {"fade": true})
	for v in [Vector2(-HALF, -HALF), Vector2(HALF, -HALF), Vector2(-HALF, HALF), Vector2(HALF, HALF)]:
		c.prop("Waste_Temple_Column", Y(v.x, v.y), 0.0, 0.9, {"fade": true})
	var flags: Array[String] = []
	flags.assign(AREA_SCRIPT_CLASS.VALVES)
	c.door(LayoutDoor.Model.IRON, Y(-HALF, 0), fwd, flags,
		"The foreman's gate. Behind it the red wind howls in a ring that never moves. Three wind valves still feed it – north, south and east.",
		"With the last valve shut the wind round the yard dies, and the foreman's gate grinds open.")
	# the yard's own storm: it hides the yard until all three valves are shut
	c.marker(LayoutHazard.new(), "Hazard_YardStorm", Y(1.0, 0), DOWN + 70.0, {"circle": true, "size": Vector2(17.0, 17.0),
		"kind": "sandstorm", "flow": 2.0, "off_flag": AREA_SCRIPT_CLASS.STILLED})
	# inside: a toppled gear, the foreman's anvil, Vask and his crew
	c.prop("Waste_Gear_Giant", Y(5.0, 5.0), DOWN + 20.0, 0.9)
	c.prop("Waste_Forge_Anvil", Y(4.0, -4.5), LEFT, 1.0)
	c.light(Y(4.0, -4.5) + Vector3(0, 1.6, 0), 1.2, 6.0, FORGEFIRE)
	c.marker(LayoutEncounter.new(), "Vask", Y(2.0, 0), fwd, {
		"encounter_id": AREA_SCRIPT_CLASS.VASK, "enemies": E(["brass_sentinel"]), "count": 1, "rarity": 2,
		"unique_name": "Foreman Vask", "extra_modifiers": 1, "defeat_flag": "brass_vask_defeated",
		"drop_quest_item": "sun_gear"})
	c.pack("vask_crew", Y(-2.5, 0), E(["brass_sentinel", "forgewright", "cinder_construct"]), 4, 3.0,
		{"min_magic": 2, "rare_chance": 0.1})
	c.occupy(Y(0, 0), HALF + 1.5)
	c.ground("sun_flagstone", Y(0, 0), Vector2(HALF * 2.0, HALF * 2.0), DOWN, 2, 0.5)


# ----------------------------------------------------------------- the three wind valves, each with the storm lane of its street
func _valves() -> void:
	c.begin("WindValves")
	# [valve (screen), its storm lane centre, lane yaw (screen dir of −Z), lane size, flag, guard]
	var list := [
		[VALVE_N, Vector2(4, 30), LEFT, Vector2(6.0, 30.0), AREA_SCRIPT_CLASS.VALVES[0], ["brass_sentinel", "sun_acolyte"]],
		[VALVE_S, Vector2(6, -28), RIGHT, Vector2(6.0, 32.0), AREA_SCRIPT_CLASS.VALVES[1], ["cinder_construct", "forgewright"]],
		[VALVE_E, Vector2(38, -6), DOWN, Vector2(6.0, 18.0), AREA_SCRIPT_CLASS.VALVES[2], ["brass_sentinel", "cinder_husk"]],
	]
	for v in list:
		var vp: Vector2 = v[0]
		var p := S(vp.x, vp.y)
		c.point(LayoutPoint.Kind.SWITCH, p, LayoutComposer.face(p, Y(0, 0)), {"style": LayoutPoint.SwitchStyle.VALVE,
			"flag": v[4], "label": "Close the wind valve"})
		c.prop("Waste_Pipes", p + S(0, 2.6), DOWN, 0.9)
		c.occupy(p, 3.0)
		var lc: Vector2 = v[1]
		c.marker(LayoutHazard.new(), "Hazard_StreetStorm", S(lc.x, lc.y), v[2], {"circle": false, "size": v[3],
			"kind": "sandstorm", "flow": 2.5, "off_flag": v[4]})
		var sz: Vector2 = v[3]
		c.ground("waste_ash", S(lc.x, lc.y), Vector2(sz.x + 3.0, sz.y + 2.0), float(v[2]), 4, 2.5)
		var away := (vp - YARD).normalized() * 6.0
		c.pack("valve_" + String(v[4]).trim_prefix("brass_valve_"), S(vp.x + away.x, vp.y + away.y), E(v[5]), 5, 3.0,
			{"rare_chance": 0.12, "min_magic": 1})


# ----------------------------------------------------------------- north: the ruined temple quarter
func _temple_quarter() -> void:
	c.begin("TempleQuarter")
	# a colonnade along the avenue (screen y 30), some columns fallen
	for x in [-30.0, -20.0, -10.0, 10.0, 20.0]:
		for s in [-1.0, 1.0]:
			var p := S(x, 30.0 + s * 7.0)
			if c.rng.randf() < 0.3:
				c.prop("Waste_Temple_Column_Fallen", p, c.rng.randf() * 360.0, 0.9)
			else:
				c.prop("Waste_Temple_Column", p, c.rng.randf() * 360.0, 0.95)
			c.occupy(p, 2.0)
	for b in [[Vector2(-30, 48), DOWN], [Vector2(14, 48), DOWN + 10.0], [Vector2(-22, 14), UP - 15.0]]:
		var v: Vector2 = b[0]
		var o := S(v.x, v.y)
		c.prop("Waste_Temple_Wall_Ruin", o, b[1], 1.0, {"fade": true})
		c.prop("Waste_Sun_Pillar", LayoutComposer.at(o, b[1], Vector3(4.5, 0, 2.5)), b[1], 0.8)
		c.occupy(o, 4.5)
	c.prop("Waste_Temple_Stairs", S(-6, 52), UP, 1.0, {"none": true})
	c.point(LayoutPoint.Kind.SIGN, S(-12, 40), DOWN, {"label": "Read the shift board",
		"text": "A brass board of names, each struck through but one: VASK, FOREMAN. Beneath it the last order of the Concord: FEED THE YARD UNTIL RELIEVED. No one came to relieve him."})


# ----------------------------------------------------------------- south: the machine yard (vents, lava, wrecks)
func _machine_yard() -> void:
	c.begin("MachineYard")
	for g in [[Vector2(-28, -30), 20.0], [Vector2(20, -42), 110.0], [Vector2(-14, -52), 70.0]]:
		var v: Vector2 = g[0]
		c.prop("Waste_Gear_Giant", S(v.x, v.y), float(g[1]), c.rng.randf_range(1.0, 1.25))
		c.occupy(S(v.x, v.y), 4.0)
	for w in [Vector2(-34, -44), Vector2(28, -30), Vector2(-20, -18), Vector2(12, -54)]:
		c.prop("Waste_Brass_Wreck", S(w.x, w.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.15))
		c.occupy(S(w.x, w.y), 3.5)
	# a pipe run with six vents along it, firing in turns (the south valve seals them)
	var a := S(-30, -16)
	var b := S(-8, -36)
	for i in 3:
		c.prop("Waste_Pipes", a.lerp(b, (float(i) + 0.5) / 3.0) + S(-2.2, -2.2), rad_to_deg(atan2(-(b - a).z, (b - a).x)), 1.0)
	for i in 6:
		var p := a.lerp(b, (float(i) + 0.5) / 6.0) + S(1.6, 1.6)
		c.prop("Waste_Heat_Vent", p, c.rng.randf() * 360.0, 0.95, {"none": true})
		c.marker(LayoutHazard.new(), "Hazard_Vent", p, 0.0, {"circle": true, "size": Vector2(2.5, 2.5), "kind": "heat_vent",
			"period": 4.0, "phase": float(i) * 0.66, "off_flag": AREA_SCRIPT_CLASS.VALVES[1]})
		c.occupy(p, 1.6)
	c.ground("lava_crust", (a + b) * 0.5 + S(1.6, 1.6), Vector2(4.5, a.distance_to(b) + 3.0), rad_to_deg(atan2((b - a).x, (b - a).z)),
		3, 1.2)
	# a lava channel across the yard's south-east corner
	var lv := S(30, -18)
	c.prop("Waste_Lava_Channel", lv, DOWN + 20.0, 1.2, {"none": true})
	c.marker(LayoutHazard.new(), "Hazard_Lava", lv, DOWN + 20.0, {"circle": false, "size": Vector2(6.4, 2.4), "kind": "burn"})
	c.light(lv + Vector3(0, 1.0, 0), 1.2, 7.0, FORGEFIRE)
	c.occupy(lv, 4.0)


# ----------------------------------------------------------------- north-west: the glass-sealed cache (S4); its valve in the south-east
func _cache() -> void:
	c.begin("GlassCache")
	var door := S(CACHE.x, CACHE.y)
	var yaw := LayoutComposer.face(door, S(0, 20))
	c.door(LayoutDoor.Model.IRON, door, yaw, E(["brass_graveyard_cache"]),
		"An iron door glazed shut with poured dune glass. The Concord cooled its seals with water – a valve somewhere still holds this one.",
		"Far off a valve shudders shut. The glass over the door crazes, cracks and falls away in sheets.")
	for s in [-1.0, 1.0]:
		c.prop("Waste_Temple_Wall", LayoutComposer.at(door, yaw, Vector3(s * 3.7, 0, -3.4)), yaw + 90.0, 0.95)
		c.point(LayoutPoint.Kind.CHEST, LayoutComposer.at(door, yaw, Vector3(s * 1.6, 0, -5.2)), yaw)
	c.prop("Waste_Temple_Wall", LayoutComposer.at(door, yaw, Vector3(0, 0, -6.9)), yaw, 1.15)
	c.prop("Waste_Gears_Scatter", LayoutComposer.at(door, yaw, Vector3(0, 0, -4.0)), yaw, 0.8, {"none": true})
	c.light(LayoutComposer.at(door, yaw, Vector3(0, 2.2, -4.0)), 0.8, 5.0, Color(0.75, 0.9, 1.0), false)
	c.occupy(LayoutComposer.at(door, yaw, Vector3(0, 0, -3.5)), 6.0)
	c.pack("cache_guard", LayoutComposer.at(door, yaw, Vector3(0, 0, 8.0)), E(["brass_sentinel", "sun_acolyte"]), 4, 3.0,
		{"rare_chance": 0.3, "min_magic": 2})
	var v := S(CACHE_VALVE.x, CACHE_VALVE.y)
	c.point(LayoutPoint.Kind.SWITCH, v, LayoutComposer.face(v, S(0, 0)), {"style": LayoutPoint.SwitchStyle.VALVE,
		"flag": "brass_graveyard_cache", "label": "Close the cooling valve",
		"text": "The wheel turns. Far to the north-west, something glassy cracks with a sound like a bell."})
	c.prop("Waste_Brass_Wreck", v + S(3.5, -3.0), 40.0, 0.9)
	c.occupy(v, 3.0)


# ----------------------------------------------------------------- north-east: the temple road (FP-11g)
func _temple_road() -> void:
	c.begin("TempleRoad")
	var p := S(TEMPLE_ROAD.x, TEMPLE_ROAD.y)
	c.prop("Waste_Temple_Stairs", p + S(0, 2.0), UP, 1.2, {"none": true})
	for s in [-1.0, 1.0]:
		c.prop("Waste_Sun_Pillar", p + S(s * 4.5, 0), DOWN, 0.9)
	# FP-11g replaces this sign with the road up to the Sun Temple
	c.point(LayoutPoint.Kind.SIGN, p, DOWN, {"label": "Look up the temple road",
		"text": "Steps climb towards a dome of broken gold far to the north-east. The road is buried in a dune the height of a house. Not yet."})
	c.spawn("from_temple", p + S(-2.0, -5.0), DOWN)
	c.occupy(p, 5.0)


# ----------------------------------------------------------------- monsters (about fifty with the valve, yard and cache packs)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_pass", Vector2(-30, -4), ["dune_stalker", "cinder_husk"], 4],
		["avenue_west", Vector2(-24, 30), ["brass_sentinel", "forgewright"], 4],
		["avenue_east", Vector2(16, 34), ["sun_acolyte", "cinder_construct"], 4],
		["gear_yard", Vector2(-24, -40), ["cinder_construct", "cinder_husk"], 5],
		["wrecks", Vector2(18, -26), ["brass_sentinel", "sun_acolyte", "forgewright"], 4],
		["temple_road", Vector2(32, 44), ["brass_sentinel", "sun_acolyte"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- borders: the yard's broken outer wall, spires beyond
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var walls := ["Waste_Temple_Wall", "Waste_Temple_Wall_Ruin", "Waste_Brass_Wreck", "Waste_Rock_Spire"]
	border([Vector2(x0, y1), Vector2(x1, y1)], 6.5, walls, true, 0.8)
	border([Vector2(x1, y1), Vector2(x1, y0)], 6.5, walls, true, 0.8)
	border([Vector2(x0, y0), Vector2(x1, y0)], 6.5, walls, true, 0.8)
	border([Vector2(x0, y0), Vector2(x0, ENTRY.y - 6.0)], 6.5, walls, true, 0.8)
	border([Vector2(x0, ENTRY.y + 6.0), Vector2(x0, y1)], 6.5, walls, true, 0.8)
	for v in [Vector2(-20, 76), Vector2(16, 78), Vector2(-66, 20), Vector2(66, -10), Vector2(64, 40), Vector2(-64, -36),
			Vector2(10, -78)]:
		var name: String = ["Waste_Rock_Spire", "Waste_Gear_Giant", "Waste_Dune", "Waste_Temple_Column"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.2, 1.6), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	var r := Rect2(AREA.position + Vector2(4, 4), AREA.size - Vector2(8, 8))
	_screen_scatter(["Waste_Gears_Scatter"], 22, r, 4.0, none)
	_screen_scatter(["Waste_Brass_Wreck", "Waste_Pipes"], 6, r, 9.0, {"col": {}})
	_screen_scatter(["Waste_Temple_Column_Fallen"], 4, Rect2(-46, 14, 92, 40), 9.0, {"col": {}})
	_screen_scatter(["Waste_Dune"], 10, r, 10.0, none)
	_screen_scatter(["Village_Crate", "Village_Barrel"], 6, r, 5.0, {"col": {}})


func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var piece: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(piece, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.2), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- ground: worn flagstones, sand drifts, basalt and ash
func _ground() -> void:
	c.begin("Ground")
	c.ground("dune_sand", S(0, 0), Vector2(140, 160), DOWN)
	for i in 14:
		var p := S(c.rng.randf_range(-44.0, 44.0), c.rng.randf_range(-54.0, 54.0))
		c.ground(["waste_ash", "basalt", "waste_ash", "basalt"][i % 4], p, Vector2(c.rng.randf_range(9.0, 16.0),
			c.rng.randf_range(8.0, 14.0)), c.rng.randf() * 90.0, 1, 4.0)
	# the temple quarter's paved avenue and the machine yard's basalt floor
	c.ground("sun_flagstone", S(-4, 32), Vector2(78, 22), DOWN, 2, 3.0)
	c.ground("basalt", S(-8, -36), Vector2(46, 34), DOWN + 10.0, 2, 5.0)
	c.ground("waste_ash", S(-18, -26), Vector2(22, 14), DOWN + 40.0, 3, 4.0)
	# worn flagstone streets: the entry to the yard gate, the yard to each valve and to the temple road
	var gate := Y(-HALF - 3.0, 0)
	c.path("sun_flagstone", S(ENTRY.x, ENTRY.y), gate, 5.0, 3, 1.8)
	for v in [VALVE_N, VALVE_S, VALVE_E, TEMPLE_ROAD]:
		c.path("sun_flagstone", Y(0, 0), S(v.x, v.y), 4.0, 3, 1.8)
	c.ground("dune_sand", S(ENTRY.x + 4.0, ENTRY.y), Vector2(16, 14), DOWN, 4, 4.0)
