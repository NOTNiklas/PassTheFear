extends RegionComposition
## FP-10e: the Drowned Causeway (REGION_SUNKEN_CROWN §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- causeway --fresh
##
## 100 × 140 m of drained sea floor below Saltmere's cliff, levels 11–12. A processional road of wet
## flagstones runs from the cliff foot to the drowned city's wall. Screen directions (north = up):
##   south       the cliff foot: the stair up to Saltmere, a wrecked barge with a chest
##   south       the tidal flats: a wide, slow current (1.5 m/s) sweeps across the road; a faster race on the
##               road itself carries the player north
##   west        the broken colossus (the fallen head of a mage-king, a lore plaque); behind its crown the
##               causeway's vault alcove, a VAULT door opened by a rune obelisk hidden among the western wrecks
##   centre      the Plaza of Tides, a dry basin ringed by columns: the Turning Tide (three culverts, three
##               waves, then the sluice wheel "Seal the culverts"), the waypoint at its south edge
##   north-west  a broken arch in the city wall: the way into the Coral Quarter
##   north-east  a stair down into a half-flooded portico: the way into the Tide Archive (FP-10f)
## About fifty drowned in ten packs, plus the event's waves.

const SCENE := "res://scenes/world/causeway.tscn"
const AREA_SCRIPT := "res://scripts/world/causeway.gd"
const ROOT_NAME := "Causeway"
const SEED := 1123
const AREA_SCRIPT_CLASS := preload("res://scripts/world/causeway.gd")

const AREA := Rect2(-50, -70, 100, 140)
const ENTRY := Vector2(0, -63)
const PLAZA := Vector2(0, 0)
const PLAZA_R := 15.5
const CORAL_GATE := Vector2(-34, 62)
const PORTICO := Vector2(33, 60)
const COLOSSUS := Vector2(-22, -24)
const VAULT := Vector2(-37, -14)
const VAULT_RUNE := Vector2(-40, 30)
## The road (screen points): cliff foot → plaza → the two city exits.
const ROAD_S := [ENTRY, Vector2(0, -PLAZA_R)]
const ROAD_NW := [Vector2(-11, 11), Vector2(-22, 34), CORAL_GATE]
const ROAD_NE := [Vector2(11, 11), Vector2(22, 36), PORTICO]
const EVENT := "causeway_turning_tide"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := SUNKEN.duplicate()
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_entry()
	_plaza()
	_colossus_and_vault()
	_exits()
	_currents()
	_road()
	_packs()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- south: the cliff foot
func _entry() -> void:
	c.begin("CliffFoot")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.spawn("from_saltmere", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 4.5), DOWN, {"target_area": "saltmere",
		"target_spawn": "from_causeway", "label": "Saltmere Landing (the cliff stair)", "model": "none"})
	c.prop("Sunk_Stairs", S(ENTRY.x, ENTRY.y - 6.0), UP, 1.2, {"none": true})
	c.prop("Village_Signpost", S(ENTRY.x + 3.5, ENTRY.y - 1.0), UP + 15.0, 0.9)
	c.occupy(S(ENTRY.x, ENTRY.y - 2.0), 5.0)
	# a wrecked barge with a chest in its lee
	var wreck := S(ENTRY.x + 13.0, ENTRY.y + 4.0)
	c.prop("Sunk_Boat_Wreck", wreck, RIGHT + 20.0, 1.0)
	c.point(LayoutPoint.Kind.CHEST, S(ENTRY.x + 9.5, ENTRY.y + 7.5), LEFT)
	c.prop("Sunk_Kelp_A", S(ENTRY.x + 16.0, ENTRY.y + 8.0), 40.0, 0.9, {"none": true})
	c.occupy(wreck, 4.5)


# ----------------------------------------------------------------- centre: the Plaza of Tides and the Turning Tide
func _plaza() -> void:
	c.begin("Plaza")
	var ctr := S(PLAZA.x, PLAZA.y)
	# a ring of drowned columns with gaps for the three roads (south 270°, north-west ~118°, north-east ~62°)
	for i in 14:
		var a := 360.0 * float(i) / 14.0 + 6.0
		if _near_angle(a, [270.0, 118.0, 62.0], 13.0) or _near_angle(a, AREA_SCRIPT_CLASS.CULVERT_ANGLES, 12.0):
			continue
		var p := P(a, PLAZA_R + 1.5, PLAZA)
		c.prop("Sunk_Column_Broken" if c.rng.randf() < 0.45 else "Sunk_Column", p, c.rng.randf() * 360.0, 0.9)
	# the three culvert mouths: a ruined wall section with water pouring from its gap, behind each whirlpool
	for a in AREA_SCRIPT_CLASS.CULVERT_ANGLES:
		var mouth := P(a, PLAZA_R + 2.0, PLAZA)
		c.prop("Sunk_Wall_Ruin", mouth, LayoutComposer.face(mouth, ctr), 1.0)
		c.ground("shallows", P(a, AREA_SCRIPT_CLASS.CULVERT_R + 1.5, PLAZA), Vector2(7.0, 7.0), a, 4, 2.0)
		c.prop("Sunk_Kelp_B", P(a + 9.0, PLAZA_R + 0.5, PLAZA), c.rng.randf() * 360.0, 0.8, {"none": true})
	c.prop("Sunk_Pearl_Altar", S(PLAZA.x, PLAZA.y + 4.5), DOWN, 1.0)
	c.light(S(PLAZA.x, PLAZA.y + 4.5) + Vector3(0, 2.2, 0), 1.4, 8.0, TIDE, false)
	var ev := c.marker(LayoutEvent.new(), "Event_TurningTide", ctr, DOWN, {"event_id": EVENT, "radius": 12.0,
		"wave_delay": 2.5, "reward_chest": false,
		"start_text": "The ground shudders. Far off, the sea answers – and comes back.",
		"done_text": "The last of the drowned sinks back into the water. Seal the culverts before the tide takes the plaza."}) as LayoutEvent
	var waves := [
		[["drowned_courtier", "brine_bloat"], 7, 0],
		[["drowned_courtier", "reef_stalker", "tidecaller"], 8, 0],
		[["crownguard", "tidecaller", "reef_stalker"], 9, 1],
	]
	for i in waves.size():
		var w: Array = waves[i]
		var each := int(w[1]) / 3
		for k in 3:
			var a: float = AREA_SCRIPT_CLASS.CULVERT_ANGLES[k]
			var n := each + (int(w[1]) % 3 if k == 0 else 0)
			c.wave(ev, P(a, 9.0, PLAZA), {"encounter_id": "tide_wave_%d" % (i + 1), "enemies": E(w[0]), "count": n,
				"rarity": int(w[2]) if k == 0 else 0, "spread": Vector2(1.8, 1.8)})
	# the sluice wheel that seals the culverts: usable once the waves are beaten
	var wheel := P(246.0, PLAZA_R - 2.5, PLAZA)
	c.point(LayoutPoint.Kind.SWITCH, wheel, LayoutComposer.face(wheel, ctr), {"style": LayoutPoint.SwitchStyle.SLUICE,
		"flag": "causeway_culverts_sealed", "label": "Seal the culverts", "requires_flag": EVENT,
		"locked_text": "The wheel will not turn against the rising water. Hold the plaza first.",
		"text": "The great wheel grinds round. One by one the culvert gates slam shut, and the water stills."})
	c.point(LayoutPoint.Kind.WAYPOINT, P(292.0, PLAZA_R + 5.0, PLAZA), UP)
	c.occupy(P(292.0, PLAZA_R + 5.0, PLAZA), 3.0)
	c.occupy(ctr, PLAZA_R + 1.0)


static func _near_angle(a: float, list: Array, tol: float) -> bool:
	for b in list:
		if absf(wrapf(a - float(b), -180.0, 180.0)) < tol:
			return true
	return false


# ----------------------------------------------------------------- west: the broken colossus and the vault alcove
func _colossus_and_vault() -> void:
	c.begin("Colossus")
	var head := S(COLOSSUS.x, COLOSSUS.y)
	c.prop("Sunk_Statue_Fallen", head, RIGHT + 30.0, 2.2, {"r": 1.4, "h": 1.8})
	c.point(LayoutPoint.Kind.SIGN, S(COLOSSUS.x + 5.5, COLOSSUS.y - 2.0), RIGHT, {"label": "Read the plaque",
		"text": "VAEL ITHRA KEEPS THE TIDE. THE TIDE KEEPS VAEL ITHRA. – the words are cut round the colossus's broken crown. Someone has scratched beneath them, much later: it did not."})
	c.occupy(head, 6.0)
	# the vault alcove: three walls and a round vault door facing the road
	c.begin("VaultAlcove")
	var door := S(VAULT.x, VAULT.y)
	var yaw := RIGHT - 25.0
	c.door(LayoutDoor.Model.VAULT, door, yaw, E(["causeway_vault"]),
		"A round door of green bronze, sealed with a rune lock. Somewhere nearby a rune obelisk must hold its key.",
		"Far behind you a rune lock answers its obelisk. The vault door rolls aside.")
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Wall", LayoutComposer.at(door, yaw, Vector3(s * 3.9, 0, -4.0)), yaw + 90.0, 1.15)
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Wall", LayoutComposer.at(door, yaw, Vector3(s * 1.9, 0, -7.9)), yaw, 1.0)
	c.prop("Sunk_Treasure", LayoutComposer.at(door, yaw, Vector3(0, 0, -4.6)), yaw + 30.0, 1.0)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, LayoutComposer.at(door, yaw, Vector3(s * 2.0, 0, -5.8)), yaw)
	c.occupy(LayoutComposer.at(door, yaw, Vector3(0, 0, -3.5)), 6.0)
	c.pack("vault_guard", LayoutComposer.at(door, yaw, Vector3(0, 0, 7.0)), E(["reef_stalker", "drowned_courtier"]), 5, 3.0,
		{"rare_chance": 0.3, "min_magic": 2})
	# its key: a rune obelisk among the wrecks far to the north-west
	var rune := S(VAULT_RUNE.x, VAULT_RUNE.y)
	c.point(LayoutPoint.Kind.SWITCH, rune, DOWN, {"style": LayoutPoint.SwitchStyle.RUNE, "flag": "causeway_vault",
		"label": "Wake the rune obelisk",
		"text": "The glyphs wake one by one. Far to the south, something heavy answers with a grinding roll."})
	c.prop("Sunk_Boat_Wreck", S(VAULT_RUNE.x + 4.0, VAULT_RUNE.y + 4.5), DOWN + 70.0, 0.9)
	c.occupy(rune, 3.5)


# ----------------------------------------------------------------- north: the city wall, the arch and the portico
func _exits() -> void:
	c.begin("CoralGate")
	var arch := S(CORAL_GATE.x, CORAL_GATE.y)
	var ayaw := LayoutComposer.face(arch, S(PLAZA.x, PLAZA.y))
	c.prop("Sunk_Arch", arch, ayaw)
	c.point(LayoutPoint.Kind.PORTAL, LayoutComposer.at(arch, ayaw, Vector3(0, 0, -1.0)), ayaw,
		{"target_area": "coral_quarter", "target_spawn": "from_causeway", "label": "The Coral Quarter", "model": "none"})
	c.spawn("from_coral", LayoutComposer.at(arch, ayaw, Vector3(0, 0, 6.0)), ayaw)
	c.light(LayoutComposer.at(arch, ayaw, Vector3(0, 5.0, 0.6)), 1.2, 7.0, TIDE, false)
	c.occupy(arch, 6.0)
	c.begin("Portico")
	var por := S(PORTICO.x, PORTICO.y)
	var pyaw := LayoutComposer.face(por, S(PLAZA.x, PLAZA.y))
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Column", LayoutComposer.at(por, pyaw, Vector3(s * 4.2, 0, -1.0)), 0.0, 1.0)
		c.prop("Sunk_Column_Broken", LayoutComposer.at(por, pyaw, Vector3(s * 4.2, 0, -6.0)), 90.0, 1.0)
	c.prop("Sunk_Stairs", LayoutComposer.at(por, pyaw, Vector3(0, 0, -2.5)), pyaw + 180.0, 1.3, {"none": true})
	c.ground("shallows", LayoutComposer.at(por, pyaw, Vector3(0, 0, -5.0)), Vector2(8.0, 7.0), pyaw, 4, 1.5)
	# FP-10f: the stair down into the Tide Archive's portico (it replaced the "too deep to pass" sign)
	c.point(LayoutPoint.Kind.PORTAL, LayoutComposer.at(por, pyaw, Vector3(0, 0, -3.5)), pyaw + 180.0, {"target_area": "tide_archive",
		"target_spawn": "from_causeway", "label": "The Tide Archive (the portico stair)", "model": "none"})
	c.spawn("from_archive", LayoutComposer.at(por, pyaw, Vector3(0, 0, 5.0)), pyaw)
	c.light(LayoutComposer.at(por, pyaw, Vector3(0, 2.0, -3.0)), 1.0, 6.0, TIDE, false)
	c.occupy(por, 6.5)


# ----------------------------------------------------------------- the moving water (at most 12 water hazards with the event's three)
func _currents() -> void:
	c.begin("Currents")
	# the tidal flats: a slow current across the road, flowing east (its −Z faces screen-right: yaw LEFT)
	var flats := S(0.0, -38.0)
	c.marker(LayoutHazard.new(), "Hazard_Flats", flats, LEFT, {"circle": false, "size": Vector2(13.0, 66.0),
		"kind": "current", "flow": 1.5})
	c.ground("shallows", flats, Vector2(66.0, 15.0), LEFT + 90.0, 3, 3.0)
	# a race on the road itself, carrying the player north towards the plaza (−Z faces screen-up: yaw DOWN)
	var race := S(0.0, -24.0)
	c.marker(LayoutHazard.new(), "Hazard_Race", race, DOWN, {"circle": false, "size": Vector2(5.0, 12.0),
		"kind": "current", "flow": 3.0})
	c.ground("shallows", race, Vector2(6.0, 13.0), DOWN, 4, 1.0)
	# the north-east road runs down an old canal towards the portico
	var a: Vector2 = ROAD_NE[1]
	var b: Vector2 = ROAD_NE[2]
	var mid := S((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)
	var dir := S(b.x - a.x, b.y - a.y)
	var cyaw := rad_to_deg(atan2(-dir.x, -dir.z))  # −Z along the road
	c.marker(LayoutHazard.new(), "Hazard_Canal", mid, cyaw, {"circle": false, "size": Vector2(5.0, 18.0),
		"kind": "current", "flow": 3.0})
	c.ground("shallows", mid, Vector2(6.0, 19.0), cyaw, 4, 1.0)
	# two tide pools with a slow whirl at their heart
	for v in [Vector2(-24, -52), Vector2(27, -18)]:
		var p := S(v.x, v.y)
		c.marker(LayoutHazard.new(), "Hazard_TidePool", p, 0.0, {"circle": true, "size": Vector2(6.0, 6.0),
			"kind": "whirlpool", "flow": 1.8})
		c.ground("shallows", p, Vector2(9.0, 8.0), c.rng.randf() * 90.0, 3, 2.0)
		c.prop("Sunk_Rock_Barnacle", p + Vector3(4.2, 0, 1.0), c.rng.randf() * 360.0, 1.1)
		c.occupy(p, 4.0)


# ----------------------------------------------------------------- the processional road
func _road() -> void:
	c.begin("Road")
	for road in [ROAD_S, [Vector2(0, PLAZA_R)] + ROAD_NW.slice(0), [Vector2(0, PLAZA_R)] + ROAD_NE.slice(0)]:
		for i in road.size() - 1:
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			c.path("wet_flagstone", S(a.x, a.y), S(b.x, b.y), 8.0, 2, 1.6)
			for t in 6:
				var q := a.lerp(b, float(t) / 5.0)
				c.occupy(S(q.x, q.y), 3.5)
	# mage-kings line the southern road, two by two
	for y in [-50.0, -32.0]:
		for s in [-1.0, 1.0]:
			var p := S(s * 7.0, y)
			c.prop("Sunk_Statue_King", p, LayoutComposer.face(p, S(0, y)), 0.9)
			c.occupy(p, 2.5)


# ----------------------------------------------------------------- monsters (about fifty; the vault guard above)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["flats_west", Vector2(-14, -40), ["drowned_courtier", "brine_bloat"], 5],
		["flats_east", Vector2(16, -34), ["reef_stalker", "drowned_courtier"], 4],
		["wreck_road", Vector2(10, -52), ["drowned_courtier", "tidecaller"], 4],
		["tide_pools", Vector2(28, -6), ["brine_bloat", "tidecaller"], 5],
		["west_wrecks", Vector2(-36, 14), ["reef_stalker", "brine_bloat"], 5],
		["nw_road", Vector2(-20, 30), ["drowned_courtier", "tidecaller"], 5],
		["coral_gate", Vector2(-30, 50), ["crownguard", "drowned_courtier"], 4],
		["ne_road", Vector2(20, 30), ["reef_stalker", "tidecaller"], 5],
		["portico", Vector2(28, 50), ["drowned_courtier", "brine_bloat", "tidecaller"], 5],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- borders: the cliff (south), reefs (east, west), the city wall (north)
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var cliff := ["Nature_Cliff_A", "Nature_Cliff_B"]
	border([Vector2(x0, y0), Vector2(ENTRY.x - 5.0, y0)], 9.0, cliff, true, 1.0)
	border([Vector2(ENTRY.x + 5.0, y0), Vector2(x1, y0)], 9.0, cliff, true, 1.0)
	var reef := ["Sunk_Rock_Barnacle", "Nature_Cliff_B", "Sunk_Coral_Fan", "Sunk_Rock_Barnacle"]
	border([Vector2(x0, y0 + 6.0), Vector2(x0, y1 - 6.0)], 5.0, reef, true, 2.0)
	border([Vector2(x1, y0 + 6.0), Vector2(x1, y1 - 6.0)], 5.0, reef, true, 2.0)
	# the city wall along the north edge, broken where the two ways in pass
	var wall_y := y1 + 1.0
	var x := x0
	while x < x1:
		var mid := x + 3.0
		if absf(mid - CORAL_GATE.x) > 6.5 and absf(mid - PORTICO.x) > 8.0:
			c.prop("Sunk_Wall_Ruin" if c.rng.randf() < 0.3 else "Sunk_Wall", S(mid, wall_y), UP, 1.0, {"fade": true})
		x += 6.0
	# beyond the walls: more of the drowned city and the sea floor (visual only)
	for v in [Vector2(-20, 84), Vector2(8, 88), Vector2(40, 82), Vector2(-46, 80), Vector2(62, 20), Vector2(-64, -10),
			Vector2(-62, 40), Vector2(64, -40)]:
		var name: String = ["Sunk_Column", "Sunk_Statue_King", "Sunk_Column_Broken", "Sunk_Arch"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.3), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	var field := Rect2(AREA.position + Vector2(5, 5), AREA.size - Vector2(10, 10))
	_screen_scatter(["Sunk_Boat_Wreck"], 4, field, 14.0, {"col": {}})
	_screen_scatter(["Sunk_Column_Fallen"], 6, field, 9.0, {"col": {}})
	_screen_scatter(["Sunk_Rock_Barnacle"], 12, field, 5.0, {"col": {}})
	_screen_scatter(["Sunk_Coral_A", "Sunk_Coral_Fan"], 18, field, 4.0, {"col": {}})
	_screen_scatter(["Sunk_Kelp_A", "Sunk_Kelp_B"], 26, field, 3.5, none)
	_screen_scatter(["Sunk_Shells"], 20, field, 3.0, none)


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


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("tidal_sand", S(0, 0), Vector2(150, 190), DOWN)
	for i in 10:
		var p := S(c.rng.randf_range(-44.0, 44.0), c.rng.randf_range(-62.0, 62.0))
		c.ground(["kelp_mat", "tidal_sand", "kelp_mat"][i % 3], p, Vector2(c.rng.randf_range(10.0, 18.0),
			c.rng.randf_range(8.0, 15.0)), c.rng.randf() * 90.0, 1, 4.0)
	c.ground("wet_flagstone", S(PLAZA.x, PLAZA.y), Vector2(PLAZA_R * 2.1, PLAZA_R * 2.1), DOWN + 12.0, 3, 3.0)
	c.ground("kelp_mat", S(COLOSSUS.x, COLOSSUS.y), Vector2(14.0, 12.0), 20.0, 2, 3.0)
	c.ground("wet_flagstone", LayoutComposer.at(S(VAULT.x, VAULT.y), RIGHT - 25.0, Vector3(0, 0, -2.5)), Vector2(11.0, 14.0),
		RIGHT - 25.0, 2, 1.5)
