extends RegionComposition
## FP-10e: the Coral Quarter (REGION_SUNKEN_CROWN §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- coral_quarter --fresh
##
## 100 × 120 m of the drowned city's palace streets, overgrown with coral, levels 12–13. Screen directions
## (north = up):
##   south       the arch in from the Causeway, the waypoint, a pearl-altar shrine
##   west, north, east   three mill-races (5 m/s currents) run down the old canals to the moat of the reading
##               hall; a sluice wheel at each canal head (guarded by a pack) stills its canal and one side of
##               the moat (`coral_sluice_west` / `_north` / `_east`)
##   centre-north the reading hall: its iron water-gate opens only when all three sluices are shut. Inside,
##               Archivist Thessane (a named rare Tidecaller) and her Crownguards; she drops the Tide Sigil
##   south-west  the quarter's vault alcove (VAULT door), its rune obelisk hidden in the south-east ruins
## Pearl Archivists heal and ward the packs here. About fifty drowned.

const SCENE := "res://scenes/world/coral_quarter.tscn"
const AREA_SCRIPT := "res://scripts/world/coral_quarter.gd"
const ROOT_NAME := "CoralQuarter"
const SEED := 1213

const AREA := Rect2(-50, -60, 100, 120)
const ENTRY := Vector2(0, -54)
const HALL := Vector2(0, 22)
## Half the reading hall's side (three Sunk_Wall pieces) and the moat's distance from its centre.
const HALF := 9.4
const MOAT := 13.5
const SLUICES := ["coral_sluice_west", "coral_sluice_north", "coral_sluice_east"]
const VAULT := Vector2(-40, -26)
const VAULT_RUNE := Vector2(40, -40)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := SUNKEN.duplicate()
	# narrow streets between high walls: a little more mist, a little less sun
	look.merge({"fog_density": 0.019, "sun_energy": 0.9, "ambient_energy": 0.6}, true)
	look.merge(screen_bounds(AREA, 6.0))
	c.look(look)
	_entry()
	_hall()
	_canals()
	_vault()
	_ruins()
	_packs()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- south: the arch, the waypoint and the shrine
func _entry() -> void:
	c.begin("Entry")
	var arch := S(ENTRY.x, ENTRY.y - 2.0)
	c.prop("Sunk_Arch", arch, UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 3.5), DOWN, {"target_area": "causeway", "target_spawn": "from_coral",
		"label": "The Drowned Causeway", "model": "none"})
	c.spawn("default", S(ENTRY.x, ENTRY.y + 4.0), UP)
	c.spawn("from_causeway", S(ENTRY.x, ENTRY.y + 4.0), UP)
	c.light(arch + Vector3(0, 5.0, 0), 1.1, 7.0, TIDE, false)
	c.occupy(arch, 6.0)
	c.point(LayoutPoint.Kind.WAYPOINT, S(ENTRY.x - 8.0, ENTRY.y + 6.0), RIGHT)
	c.occupy(S(ENTRY.x - 8.0, ENTRY.y + 6.0), 3.0)
	var sh := S(ENTRY.x + 11.0, ENTRY.y + 9.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, LEFT, {"model": "Sunk_Pearl_Altar"})
	c.prop("Sunk_Column_Broken", sh + S(2.8, 2.0), 30.0, 0.8)
	c.occupy(sh, 3.5)


# ----------------------------------------------------------------- centre-north: the reading hall and its moat
## A point in the hall's frame: `rx` metres right and `ry` metres up the screen from its centre.
static func H(rx: float, ry: float) -> Vector3:
	return S(HALL.x + rx, HALL.y + ry)


func _hall() -> void:
	c.begin("ReadingHall")
	var fwd := DOWN  # the hall's front (and its gate) faces down the screen
	# north wall, side walls (frieze inward), and the south wall either side of the water-gate
	for k in [-1.0, 0.0, 1.0]:
		c.prop("Sunk_Wall", H(k * 6.2, HALF), fwd, 1.0)
		c.prop("Sunk_Wall", H(-HALF, k * 6.2), fwd - 90.0, 1.0)
		c.prop("Sunk_Wall", H(HALF, k * 6.2), fwd + 90.0, 1.0)
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Wall", H(s * 6.45, -HALF), fwd + 180.0, 1.0)
	var flags: Array[String] = []
	flags.assign(SLUICES)
	c.door(LayoutDoor.Model.IRON, H(0, -HALF), fwd, flags,
		"The water-gate of the reading hall. The moat's pressure holds it shut – three sluices still feed the canals.",
		"With the last sluice shut the moat sinks away, and the water-gate grinds open.")
	# inside: the reading pool, shelves of statues, the archivist and her guard
	c.prop("Sunk_Pearl_Altar", H(0, 5.0), fwd, 1.1)
	c.light(H(0, 5.0) + Vector3(0, 2.4, 0), 1.6, 9.0, TIDE, false)
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Statue_King", H(s * 6.0, 6.0), fwd + s * 20.0, 0.85)
		c.prop("Sunk_Column", H(s * 5.0, -4.0), 0.0, 0.8)
	c.marker(LayoutEncounter.new(), "Thessane", H(0, 1.5), fwd, {
		"encounter_id": "archivist_thessane", "enemies": E(["tidecaller"]), "count": 1, "rarity": 2,
		"unique_name": "Archivist Thessane", "extra_modifiers": 1, "defeat_flag": "coral_thessane_defeated",
		"drop_quest_item": "tide_sigil"})
	c.pack("thessane_guard", H(0, -2.5), E(["crownguard", "crownguard", "pearl_archivist"]), 4, 3.0,
		{"min_magic": 2, "rare_chance": 0.1})
	c.occupy(H(0, 0), HALF + 1.0)
	# the moat: three sides of moving water, each stilled by one sluice
	c.begin("Moat")
	var sides := [
		[H(-MOAT, 0), DOWN, SLUICES[0]],  # west side flows up the screen (−Z faces screen-up)
		[H(0, MOAT), LEFT, SLUICES[1]],  # north side flows right
		[H(MOAT, 0), UP, SLUICES[2]],  # east side flows down
	]
	for sd in sides:
		var p: Vector3 = sd[0]
		var yaw: float = sd[1]
		c.marker(LayoutHazard.new(), "Hazard_Moat", p, yaw, {"circle": false, "size": Vector2(4.5, MOAT * 2.0 + 4.0),
			"kind": "current", "flow": 4.0, "off_flag": sd[2]})
		c.ground("shallows", p, Vector2(5.5, MOAT * 2.0 + 5.0), yaw, 4, 1.0)
		c.occupy(p, 3.0)


# ----------------------------------------------------------------- the three canals and their sluice wheels
func _canals() -> void:
	c.begin("Canals")
	# [head (screen), end (screen), sluice flag, guard pack]
	var canals := [
		[Vector2(-44, HALL.y), Vector2(-MOAT - 2.5, HALL.y), SLUICES[0], ["crownguard", "pearl_archivist", "drowned_courtier"]],
		[Vector2(0, 56), Vector2(0, HALL.y + MOAT + 2.5), SLUICES[1], ["reef_stalker", "pearl_archivist", "tidecaller"]],
		[Vector2(44, HALL.y), Vector2(MOAT + 2.5, HALL.y), SLUICES[2], ["drowned_courtier", "pearl_archivist", "brine_bloat"]],
	]
	for cn in canals:
		var a: Vector2 = cn[0]
		var b: Vector2 = cn[1]
		var pa := S(a.x, a.y)
		var pb := S(b.x, b.y)
		var d := pb - pa
		var yaw := rad_to_deg(atan2(-d.x, -d.z))  # −Z downstream
		c.marker(LayoutHazard.new(), "Hazard_Canal", (pa + pb) * 0.5, yaw, {"circle": false,
			"size": Vector2(4.5, d.length()), "kind": "current", "flow": 5.0, "off_flag": cn[2]})
		c.ground("shallows", (pa + pb) * 0.5, Vector2(5.5, d.length() + 1.0), yaw, 4, 1.0)
		for t in 5:
			c.occupy(pa.lerp(pb, float(t) / 4.0), 3.0)
		# the canal head: the sluice wheel beside the race, a ruined wall behind it
		var side := Vector3(d.z, 0, -d.x).normalized()
		var wheel := pa + side * 4.0 + d.normalized() * 1.5
		c.point(LayoutPoint.Kind.SWITCH, wheel, LayoutComposer.face(wheel, wheel + side), {"style": LayoutPoint.SwitchStyle.SLUICE,
			"flag": cn[2], "label": "Close the sluice"})
		c.prop("Sunk_Wall_Ruin", pa - d.normalized() * 2.5, LayoutComposer.face(pa, pb), 1.0)
		c.occupy(wheel, 2.5)
		c.pack("sluice_" + String(cn[2]).trim_prefix("coral_sluice_"), pa + d.normalized() * 7.0 - side * 4.0, E(cn[3]), 5, 3.0,
			{"rare_chance": 0.12, "min_magic": 1})


# ----------------------------------------------------------------- south-west: the vault alcove (its rune obelisk in the south-east)
func _vault() -> void:
	c.begin("VaultAlcove")
	var door := S(VAULT.x, VAULT.y)
	var yaw := RIGHT
	c.door(LayoutDoor.Model.VAULT, door, yaw, E(["coral_vault"]),
		"A round vault door, its rune lock dark. The tide-mages hid their keys in plain sight – look for a sleeping obelisk.",
		"Somewhere across the quarter a rune lock wakes. The vault door rolls aside.")
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Wall", LayoutComposer.at(door, yaw, Vector3(s * 3.9, 0, -4.0)), yaw + 90.0, 1.15)
		c.prop("Sunk_Wall", LayoutComposer.at(door, yaw, Vector3(s * 1.9, 0, -7.9)), yaw, 1.0)
		c.point(LayoutPoint.Kind.CHEST, LayoutComposer.at(door, yaw, Vector3(s * 2.0, 0, -5.8)), yaw)
	c.prop("Sunk_Treasure", LayoutComposer.at(door, yaw, Vector3(0, 0, -4.6)), yaw - 20.0, 1.0)
	c.occupy(LayoutComposer.at(door, yaw, Vector3(0, 0, -3.5)), 6.0)
	c.pack("vault_guard", LayoutComposer.at(door, yaw, Vector3(0, 0, 7.0)), E(["crownguard", "reef_stalker"]), 4, 3.0,
		{"rare_chance": 0.3, "min_magic": 2})
	var rune := S(VAULT_RUNE.x, VAULT_RUNE.y)
	c.point(LayoutPoint.Kind.SWITCH, rune, UP, {"style": LayoutPoint.SwitchStyle.RUNE, "flag": "coral_vault",
		"label": "Wake the rune obelisk",
		"text": "The glyphs wake. Across the quarter, far to the west, stone grinds on stone."})
	c.prop("Sunk_Wall_Ruin", rune + S(0, 4.0), DOWN, 1.0)
	c.prop("Sunk_Coral_A", rune + S(3.0, 1.0), 20.0, 1.2)
	c.occupy(rune, 3.5)


# ----------------------------------------------------------------- the ruined palace blocks along the streets
func _ruins() -> void:
	c.begin("Ruins")
	for b in [[Vector2(-26, -16), 0.0], [Vector2(24, -14), 90.0], [Vector2(-26, -42), 180.0], [Vector2(26, -40), 270.0],
			[Vector2(-30, 46), 90.0], [Vector2(30, 46), 0.0], [Vector2(-34, 0), 270.0], [Vector2(34, 2), 180.0]]:
		var v: Vector2 = b[0]
		var o := S(v.x, v.y)
		var turn: float = b[1]
		# an L of broken walls round a court with a column and coral
		c.prop("Sunk_Wall_Ruin" if c.rng.randf() < 0.6 else "Sunk_Wall", LayoutComposer.at(o, DOWN + turn, Vector3(0, 0, -3.5)),
			DOWN + turn, 1.0)
		c.prop("Sunk_Wall_Ruin", LayoutComposer.at(o, DOWN + turn, Vector3(-3.5, 0, 0)), DOWN + turn + 90.0, 1.0)
		c.prop(["Sunk_Column", "Sunk_Column_Broken"][c.rng.randi() % 2], LayoutComposer.at(o, DOWN + turn, Vector3(1.5, 0, 1.5)),
			c.rng.randf() * 360.0, 0.85)
		c.prop("Sunk_Coral_A", LayoutComposer.at(o, DOWN + turn, Vector3(-1.5, 0, -1.8)), c.rng.randf() * 360.0, 1.3)
		c.occupy(o, 5.0)
	# mage-kings guard the street from the arch to the hall
	for y in [-36.0, -18.0]:
		for s in [-1.0, 1.0]:
			var p := S(s * 6.5, y)
			c.prop("Sunk_Statue_King", p, LayoutComposer.face(p, S(0, y)), 0.85)
			c.occupy(p, 2.5)


# ----------------------------------------------------------------- monsters (about fifty with the sluice, vault and hall packs)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["arch_street", Vector2(5, -40), ["drowned_courtier", "pearl_archivist"], 4],
		["south_west", Vector2(-20, -30), ["reef_stalker", "drowned_courtier"], 4],
		["south_east", Vector2(22, -26), ["tidecaller", "brine_bloat", "pearl_archivist"], 5],
		["hall_court", Vector2(-4, -4), ["crownguard", "drowned_courtier", "pearl_archivist"], 5],
		["north_west", Vector2(-24, 50), ["drowned_courtier", "tidecaller"], 4],
		["north_east", Vector2(24, 52), ["reef_stalker", "brine_bloat"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- borders: the quarter's broken outer walls
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var walls := ["Sunk_Wall", "Sunk_Wall_Ruin", "Sunk_Wall"]
	border([Vector2(x0, y1), Vector2(x1, y1)], 6.0, walls, true, 0.5)
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, walls, true, 0.5)
	border([Vector2(x1, y1), Vector2(x1, y0)], 6.0, walls, true, 0.5)
	border([Vector2(x0, y0), Vector2(ENTRY.x - 6.0, y0)], 6.0, walls, true, 0.5)
	border([Vector2(ENTRY.x + 6.0, y0), Vector2(x1, y0)], 6.0, walls, true, 0.5)
	for v in [Vector2(-20, 74), Vector2(14, 76), Vector2(-64, 20), Vector2(64, -10), Vector2(62, 40), Vector2(-62, -36)]:
		var name: String = ["Sunk_Column", "Sunk_Statue_King", "Sunk_Column_Broken", "Sunk_Arch"][c.rng.randi() % 4]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.3), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing: coral everywhere
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	var field := Rect2(AREA.position + Vector2(4, 4), AREA.size - Vector2(8, 8))
	_screen_scatter(["Sunk_Coral_A", "Sunk_Coral_Fan"], 34, field, 3.5, {"col": {}})
	_screen_scatter(["Sunk_Column_Fallen"], 6, field, 8.0, {"col": {}})
	_screen_scatter(["Sunk_Rock_Barnacle"], 6, field, 5.0, {"col": {}})
	_screen_scatter(["Sunk_Kelp_A", "Sunk_Kelp_B"], 16, field, 3.5, none)
	_screen_scatter(["Sunk_Shells"], 16, field, 3.0, none)


func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var piece: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(piece, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.25), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("wet_flagstone", S(0, 0), Vector2(140, 160), DOWN)
	for i in 12:
		var p := S(c.rng.randf_range(-44.0, 44.0), c.rng.randf_range(-54.0, 54.0))
		c.ground(["kelp_mat", "tidal_sand", "kelp_mat"][i % 3], p, Vector2(c.rng.randf_range(9.0, 16.0),
			c.rng.randf_range(8.0, 14.0)), c.rng.randf() * 90.0, 1, 4.0)
	c.ground("stone", H(0, 0), Vector2(HALF * 2.0, HALF * 2.0), DOWN, 2, 0.0)
	c.path("tidal_sand", S(ENTRY.x, ENTRY.y), H(0, -HALF - 2.0), 7.0, 2, 1.8)
