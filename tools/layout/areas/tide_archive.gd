extends "res://tools/layout/sunken_dungeon.gd"
## FP-10f: the Tide Archive (REGION_SUNKEN_CROWN §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- tide_archive --fresh
##
## The tide-mages' flooded library under the Causeway, level 13: six chambers walled in rune-friezed stone,
## joined by corridors. Screen directions (north = up), the player comes down the portico stair at the bottom:
##   portico       the stair up to the Causeway, the waypoint, the first pack; ankle-deep water
##   stacks        (centre) rows of toppled shelving, two packs; rune obelisk A (`archive_obelisk_a`)
##   reading pool  (west) three whirlpools between islands of floor; an ambush (brine bloats, reef stalkers);
##                 behind its west wall the archive's rune vault (`archive_vault`, S3)
##   scriptorium   (east) currents along the two aisles, a chest, braziers; rune obelisk B
##                 (`archive_obelisk_b`); in a niche off its north wall the rune vault's hidden obelisk
##   sealed stair  (north) a VAULT door with a rune lock (both obelisks); beyond it the stair down to the
##                 Pearl Vaults

const SCENE := "res://scenes/world/tide_archive.tscn"
const AREA_SCRIPT := "res://scripts/world/tide_archive.gd"
const ROOT_NAME := "TideArchive"
const SEED := 1313

const AREA := Rect2(-62, -12, 112, 86)
const PORTICO := [Vector2(0, 0), Vector2(24, 18)]
const STACKS := [Vector2(0, 32), Vector2(30, 22)]
const POOL := [Vector2(-36, 32), Vector2(26, 24)]
const ALCOVE := [Vector2(-54, 32), Vector2(10, 12)]
const SCRIPTORIUM := [Vector2(36, 32), Vector2(26, 22)]
const NICHE := [Vector2(42, 48), Vector2(10, 10)]
const STAIR := [Vector2(0, 63), Vector2(18, 16)]
const OBELISKS: Array[String] = ["archive_obelisk_a", "archive_obelisk_b"]


func compose(comp: LayoutComposer) -> void:
	c = comp
	c.look({
		"background_color": Color(0.01, 0.02, 0.026), "fog_color": Color(0.035, 0.08, 0.09), "fog_density": 0.022,
		"ambient_color": Color(0.34, 0.44, 0.48), "ambient_energy": 0.5, "sun_color": Color(0.72, 0.9, 1.0),
		"sun_energy": 0.4, "sun_rotation": Vector3(-60, -40, 0),
	})
	c.look(screen_bounds(AREA, 6.0))
	_structure()
	_portico()
	_stacks()
	_pool()
	_scriptorium()
	_stair()
	_ground()


# ----------------------------------------------------------------- walls
func _structure() -> void:
	c.begin("Structure")
	room(PORTICO, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 9), Vector2(0, 21))
	room(STACKS, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-15, 32), Vector2(-23, 32))
	room(POOL, {"E": [0.0], "W": [0.0]})
	room(ALCOVE, {}, ["E"])
	corridor(Vector2(15, 32), Vector2(23, 32))
	room(SCRIPTORIUM, {"W": [0.0], "N": [6.0]})
	room(NICHE, {}, ["S"])
	corridor(Vector2(0, 43), Vector2(0, 55))
	room(STAIR, {"S": [0.0]})
	# the portico's stair rises out of the south gap towards the Causeway
	corridor(Vector2(0, -9), Vector2(0, -12))


# ----------------------------------------------------------------- the portico (south)
func _portico() -> void:
	c.begin("Portico")
	var cen: Vector2 = PORTICO[0]
	c.spawn("default", S(0, -5.0), UP)
	c.spawn("from_causeway", S(0, -5.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.5), DOWN, {"target_area": "causeway", "target_spawn": "from_archive",
		"label": "The Drowned Causeway (the portico stair)", "model": "none"})
	c.prop("Sunk_Stairs", S(0, -10.0), DOWN, 1.3, {"none": true})
	c.light(S(0, -9.5) + Vector3(0, 3.5, 0), 1.2, 8.0, Color(0.75, 0.88, 1.0), false)  # grey daylight down the stair
	c.occupy(S(0, -7.0), 4.0)
	c.point(LayoutPoint.Kind.WAYPOINT, S(-7.5, -3.5), RIGHT)
	c.occupy(S(-7.5, -3.5), 2.8)
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Column", S(cen.x + s * 6.5, cen.y + 3.0), 0.0, 0.8)
	c.prop("Sunk_Statue_King", S(cen.x + 8.5, cen.y - 4.5), LayoutComposer.face(S(8.5, -4.5), S(0, 0)), 0.75)
	c.occupy(S(cen.x + 8.5, cen.y - 4.5), 2.0)
	c.point(LayoutPoint.Kind.SIGN, S(cen.x - 6.5, cen.y + 7.5), DOWN, {"label": "Read the lintel",
		"text": "WHAT THE TIDE TEACHES, THE ARCHIVE KEEPS. – Above the inner door, half-drowned. Below it a later hand has cut: TWO LOCKS, TWO KEYS. THE STAIR SLEEPS UNTIL BOTH WAKE."})
	c.pack("portico", S(cen.x + 3.0, cen.y + 3.5), E(["drowned_courtier", "tidecaller"]), 4, 2.5)
	scatter_in(["Sunk_Shells", "Sunk_Kelp_A"], 6, inner(PORTICO, 2.5), 3.0)


# ----------------------------------------------------------------- the stacks (centre): obelisk A
func _stacks() -> void:
	c.begin("Stacks")
	var cen: Vector2 = STACKS[0]
	# toppled shelving: ruined wall sections in two rows either side of the central aisle, crates of scrolls
	for s in [-1.0, 1.0]:
		for y in [-5.0, 4.0]:
			var p := S(cen.x + s * 8.5, cen.y + y)
			c.prop("Sunk_Wall_Ruin", p, DOWN + (0.0 if s < 0 else 180.0), 0.75)
			c.prop("Village_Crate", S(cen.x + s * 6.0, cen.y + y - 1.6), c.rng.randf() * 360.0, 0.9)
	c.prop("Sunk_Column_Fallen", S(cen.x + 4.0, cen.y + 8.0), 20.0, 0.8)
	var ob := S(cen.x - 11.5, cen.y + 8.0)
	c.point(LayoutPoint.Kind.SWITCH, ob, LayoutComposer.face(ob, S(cen.x, cen.y)), {"style": LayoutPoint.SwitchStyle.RUNE,
		"flag": OBELISKS[0], "label": "Wake the rune obelisk",
		"text": "The glyphs wake one by one. Far to the north a rune lock answers – one of two."})
	c.occupy(ob, 2.5)
	c.light(S(cen.x + 11.0, cen.y - 7.5) + Vector3(0, 2.5, 0), 1.1, 8.0, TIDE, false)
	c.pack("stacks_west", S(cen.x - 4.0, cen.y + 2.0), E(["drowned_courtier", "pearl_archivist", "tidecaller"]), 5, 3.0,
		{"rare_chance": 0.1})
	c.pack("stacks_east", S(cen.x + 4.5, cen.y - 2.0), E(["crownguard", "drowned_courtier"]), 4, 2.5, {"rare_chance": 0.1})
	scatter_in(["Sunk_Shells", "Sunk_Kelp_B"], 5, inner(STACKS, 2.0), 3.0)


# ----------------------------------------------------------------- the reading pool (west): whirlpools, an ambush, the rune vault
func _pool() -> void:
	c.begin("ReadingPool")
	var cen: Vector2 = POOL[0]
	c.ground("shallows", S(cen.x, cen.y), Vector2(24.0, 22.0), DOWN, 3, 1.0)
	# three whirlpools between islands of floor
	for w in [Vector2(-6, 5), Vector2(5, 6), Vector2(-1, -6)]:
		var p := S(cen.x + w.x, cen.y + w.y)
		c.marker(LayoutHazard.new(), "Hazard_Whirlpool", p, 0.0, {"circle": true, "size": Vector2(5.5, 5.5),
			"kind": "whirlpool", "flow": 2.2})
		c.occupy(p, 3.0)
	for isl in [Vector2(0, 0), Vector2(-8, -4), Vector2(8, -3), Vector2(-1, 9)]:
		c.ground("wet_flagstone", S(cen.x + isl.x, cen.y + isl.y), Vector2(5.5, 5.0), c.rng.randf() * 90.0, 4, 1.0)
	c.prop("Sunk_Pearl_Altar", S(cen.x - 1.0, cen.y + 9.0), DOWN, 0.9)
	c.light(S(cen.x - 1.0, cen.y + 9.0) + Vector3(0, 2.2, 0), 1.5, 10.0, TIDE, false)
	c.occupy(S(cen.x - 1.0, cen.y + 9.0), 2.0)
	c.prop("Sunk_Coral_Fan", S(cen.x - 10.0, cen.y - 9.0), 40.0, 1.1)
	c.prop("Sunk_Coral_A", S(cen.x + 10.0, cen.y + 9.5), 10.0, 1.1)
	var ev := c.marker(LayoutEvent.new(), "Event_ReadingPool", S(cen.x, cen.y), DOWN, {"event_id": "archive_reading_pool",
		"radius": 8.0, "wave_delay": 1.5, "reward_chest": true,
		"start_text": "The pool heaves. Things that drowned reading here come up out of the water!",
		"done_text": "The pool stills. Something heavy rises out of the water at its heart."}) as LayoutEvent
	c.wave(ev, S(cen.x - 7.0, cen.y + 6.0), {"encounter_id": "pool_wave_1", "enemies": E(["brine_bloat", "reef_stalker"]),
		"count": 5, "spread": Vector2(3.0, 3.0)})
	c.wave(ev, S(cen.x + 6.0, cen.y - 5.0), {"encounter_id": "pool_wave_2",
		"enemies": E(["reef_stalker", "brine_bloat", "drowned_courtier"]), "count": 6, "rarity": 1,
		"spread": Vector2(3.0, 3.0)})
	# the rune vault behind the pool's west wall (S3); its obelisk sleeps in the scriptorium's niche
	c.begin("RuneVault")
	var acen: Vector2 = ALCOVE[0]
	var door := S(acen.x + 5.0, acen.y)
	c.door(LayoutDoor.Model.VAULT, door, RIGHT, E(["archive_vault"]),
		"A round vault door in the pool room's wall, its rune lock dark. Its obelisk is not in this room.",
		"Across the archive a hidden obelisk wakes. The vault door behind the reading pool rolls aside.")
	c.prop("Sunk_Treasure", S(acen.x - 1.5, acen.y), RIGHT + 20.0, 1.0)
	c.light(S(acen.x - 1.5, acen.y) + Vector3(0, 1.0, 0), 1.3, 6.0, GOLD, false)
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, S(acen.x - 1.0, acen.y + s * 3.5), RIGHT)
	c.occupy(S(acen.x, acen.y), 5.0)


# ----------------------------------------------------------------- the scriptorium (east): obelisk B, currents, the hidden obelisk
func _scriptorium() -> void:
	c.begin("Scriptorium")
	var cen: Vector2 = SCRIPTORIUM[0]
	# two aisles of moving water run the length of the hall, north along the west aisle and south along the east
	for a in [[-8.0, DOWN], [8.0, UP]]:
		var p := S(cen.x + float(a[0]), cen.y)
		c.marker(LayoutHazard.new(), "Hazard_Aisle", p, float(a[1]), {"circle": false, "size": Vector2(3.5, 18.0),
			"kind": "current", "flow": 3.0})
		c.ground("shallows", p, Vector2(4.5, 19.0), float(a[1]), 4, 0.8)
		c.occupy(p, 2.0)
	# the scribes' desks down the middle (crates and fallen drums), a brazier at each end
	for y in [-5.0, 0.0, 5.0]:
		c.prop("Village_Crate", S(cen.x - 1.5, cen.y + y), c.rng.randf() * 360.0, 1.0)
		c.prop("Village_Crate", S(cen.x + 1.5, cen.y + y + 1.0), c.rng.randf() * 360.0, 0.85)
	brazier(Vector2(cen.x, cen.y + 9.0))
	brazier(Vector2(cen.x, cen.y - 9.0), false)
	var ob := S(cen.x + 11.0, cen.y - 8.0)
	c.point(LayoutPoint.Kind.SWITCH, ob, LayoutComposer.face(ob, S(cen.x, cen.y)), {"style": LayoutPoint.SwitchStyle.RUNE,
		"flag": OBELISKS[1], "label": "Wake the rune obelisk",
		"text": "The glyphs climb the obelisk in cold light. Far to the north the second rune lock answers."})
	c.occupy(ob, 2.5)
	c.point(LayoutPoint.Kind.CHEST, S(cen.x - 4.0, cen.y + 9.0), LayoutComposer.face(S(cen.x - 4.0, cen.y + 9.0), S(cen.x, cen.y)))
	c.occupy(S(cen.x - 4.0, cen.y + 9.0), 1.5)
	c.pack("scriptorium", S(cen.x + 3.0, cen.y - 3.0), E(["tidecaller", "pearl_archivist", "crownguard"]), 5, 3.0,
		{"rare_chance": 0.12, "min_magic": 1})
	# the niche: a sleeping obelisk behind a fallen column – the key to the rune vault
	c.begin("Niche")
	var ncen: Vector2 = NICHE[0]
	var hob := S(ncen.x, ncen.y + 2.0)
	c.point(LayoutPoint.Kind.SWITCH, hob, DOWN, {"style": LayoutPoint.SwitchStyle.RUNE, "flag": "archive_vault",
		"label": "Wake the rune obelisk",
		"text": "A small obelisk, hidden from the scribes. Its glyphs wake – and far to the west, behind the reading pool, a vault door grinds."})
	c.occupy(hob, 2.0)
	c.prop("Sunk_Column_Fallen", S(ncen.x - 1.5, ncen.y - 2.5), RIGHT, 0.6)
	c.prop("Sunk_Kelp_A", S(ncen.x + 3.0, ncen.y - 1.0), 0.0, 1.0, {"none": true})


# ----------------------------------------------------------------- the sealed stair (north)
func _stair() -> void:
	c.begin("SealedStair")
	var cen: Vector2 = STAIR[0]
	var gate := S(cen.x, cen.y - 8.0)
	c.door(LayoutDoor.Model.VAULT, gate, DOWN, OBELISKS,
		"The Sealed Stair. A round door of green bronze with two rune locks, both dark. Two obelisks in the archive hold their keys.",
		"Both locks burn turquoise. The great disc rolls aside, and cold air breathes up from below.")
	c.occupy(gate, 3.0)
	c.pack("stair_guard", S(cen.x, cen.y - 15.0), E(["crownguard", "crownguard", "tidecaller"]), 4, 2.5,
		{"rare_chance": 0.25, "min_magic": 1})
	# beyond the door: the stair down to the Pearl Vaults
	c.spawn("from_vaults", S(cen.x, cen.y), DOWN)
	# a broken arch against the north wall frames the dark well of the stair going down
	c.prop("Sunk_Arch", S(cen.x, cen.y + 6.8), DOWN, 0.9)
	c.ground("shallows", S(cen.x, cen.y + 5.0), Vector2(5.0, 4.0), DOWN, 4, 0.6)
	c.point(LayoutPoint.Kind.PORTAL, S(cen.x, cen.y + 5.5), UP, {"target_area": "pearl_vaults",
		"target_spawn": "from_archive", "label": "The Pearl Vaults (the Sealed Stair)", "model": "none"})
	c.occupy(S(cen.x, cen.y + 4.0), 3.5)
	for s in [-1.0, 1.0]:
		c.prop("Sunk_Statue_King", S(cen.x + s * 6.0, cen.y + 4.5), DOWN, 0.7)
	c.light(S(cen.x, cen.y + 5.0) + Vector3(0, 2.0, 0), 1.4, 8.0, GOLD, false)  # a gold gleam from the vaults below


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("wet_flagstone", S(-6, 30), Vector2(130, 100), DOWN)
	for r in [PORTICO, STACKS, SCRIPTORIUM, STAIR, ALCOVE, NICHE]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("stone", S(cen.x, cen.y), size + Vector2(1, 1), DOWN, 1, 1.5)
	c.ground("shallows", S(0, -2.0), Vector2(18.0, 10.0), DOWN, 3, 2.0)
	for seg in [[Vector2(0, -12), Vector2(0, 55)], [Vector2(-23, 32), Vector2(23, 32)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("wet_flagstone", S(a.x, a.y), S(b.x, b.y), DOOR - 1.0, 2, 1.0)
	c.ground("kelp_mat", S(STACKS[0].x, STACKS[0].y), Vector2(10, 14), DOWN + 10.0, 3, 2.0)
