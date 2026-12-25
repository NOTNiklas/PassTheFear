extends "res://tools/layout/rift_isles.gd"
## FP-13e: the Shattered Approach (REGION_THE_RIFT §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- shattered_approach --fresh
##
## 132 × 132 m of the Meridian spur broken into islands over the abyss, levels 26–27. Screen directions (north = up):
##   south       the entry island: the way back to Meridian Watch
##   south-west  the west island; a causeway of crumbling slabs on to the west island C
##   south-east  the east island; a long bridge on to the east island D
##   centre      the great central island: the Unmooring (two wells, a crumbling rim, three waves over the bridges),
##               its anchor and reward chest, the waypoint; the bridge up from the entry has a gravity well on it
##   west        island C; beyond a short bridge the hidden ledge (S6) with a chest
##   east        island D and the road off its east rim to the Drifting Isles
##   north       the north island: a stair that runs down onto the underside of an island – the Inverted Spire
##               (FP-13f, a placeholder sign for now)
## About fifty voidspawn, rift stalkers, void seers, sentinels, collapsars and weavers in twelve packs, plus the waves.

const SCENE := "res://scenes/world/shattered_approach.tscn"
const AREA_SCRIPT := "res://scripts/world/shattered_approach.gd"
const ROOT_NAME := "ShatteredApproach"
const SEED := 2621
const AREA_SCRIPT_CLASS := preload("res://scripts/world/shattered_approach.gd")

const AREA := Rect2(-66, -66, 132, 132)
const RADII: Array[float] = [10.0, 12.0, 12.0, 17.0, 11.0, 6.0, 12.0, 12.0]
enum { ENTRY, WEST, EAST, CENTRAL, WEST_C, LEDGE, EAST_D, NORTH }
const EXIT_A := Vector2(51.5, 13.0)
const EXIT_B := Vector2(62.0, 11.0)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	look.merge(screen_bounds(AREA, 30.0))
	c.look(look)
	_isles()
	_bridges()
	_entry()
	_central()
	_ledge()
	_exit()
	_spire_stair()
	_wells()
	build_rims()
	_dressing()
	_packs()
	_outside()
	_ground()


func q(i: int) -> Vector2:
	return AREA_SCRIPT_CLASS.ISLES[i]


# ----------------------------------------------------------------- islands, bridges and the west causeway
func _isles() -> void:
	c.begin("Isles")
	for i in RADII.size():
		isle(q(i), RADII[i], "rift_crystal" if i == LEDGE else "rift_rock")


func _bridges() -> void:
	c.begin("Bridges")
	for pair in [[ENTRY, WEST], [ENTRY, EAST], [ENTRY, CENTRAL], [WEST, CENTRAL], [WEST_C, LEDGE], [WEST_C, CENTRAL],
			[EAST, EAST_D], [CENTRAL, EAST_D], [CENTRAL, NORTH]]:
		bridge(pair[0], pair[1])
	causeway(WEST, WEST_C, 6.0, 5)
	# broken bridges that end in the sky, off the rims
	for v in [[EAST, Vector2(1, -0.4)], [NORTH, Vector2(-1, 0.6)], [WEST, Vector2(-1, -0.2)]]:
		var i: int = v[0]
		var dir: Vector2 = (v[1] as Vector2).normalized()
		var p := q(i) + dir * (RADII[i] + 4.2)
		var d := S(dir.x, dir.y)
		c.prop("Rift_Bridge_Broken", S(p.x, p.y), rad_to_deg(atan2(d.x, d.z)), 0.9, {"none": true}, 0.0)


# ----------------------------------------------------------------- south: the way back to Meridian Watch
func _entry() -> void:
	c.begin("Entry")
	var e := q(ENTRY)
	c.spawn("default", S(e.x, e.y - 4.0), UP)
	c.spawn("from_watch", S(e.x, e.y - 4.0), UP)
	var back := S(e.x, e.y - 7.5)
	c.prop("Rift_Arch_Impossible", back, DOWN, 0.9)
	c.point(LayoutPoint.Kind.PORTAL, back, DOWN, {"target_area": "meridian_watch", "target_spawn": "from_approach",
		"label": "Meridian Watch (the anchor bridge)", "model": "none"})
	c.prop("Rift_Anchor", S(e.x + 4.5, e.y - 4.0), 20.0, 0.7)
	c.light(S(e.x + 4.5, e.y - 4.0) + Vector3(0, 2.4, 0), 1.0, 6.0, RIFTBLUE, false)
	c.occupy(S(e.x, e.y - 5.0), 4.0)


# ----------------------------------------------------------------- centre: the great island, the Unmooring, its anchor
func _central() -> void:
	c.begin("CentralIsle")
	var ctr := q(CENTRAL)
	var cp := S(ctr.x, ctr.y)
	var ev := c.marker(LayoutEvent.new(), "Event_Unmooring", cp, DOWN, {"event_id": AREA_SCRIPT_CLASS.EVENT,
		"radius": 13.0, "wave_delay": 2.5, "reward_chest": false,
		"start_text": "The ground shudders under you. With a sound like a rope parting, the great island tears at its moorings.",
		"done_text": "The last of them falls into the deep. Drive the anchor before the island tears loose for good."}) as LayoutEvent
	var waves := [
		[["voidspawn", "void_seer"], 7, 0],
		[["voidspawn", "rift_stalker", "void_seer"], 8, 0],
		[["rift_stalker", "void_seer", "voidspawn"], 9, 1],
	]
	# they come over the bridges: from the west, the east and the north
	var from := [180.0, 20.0, 90.0]
	for i in waves.size():
		var w: Array = waves[i]
		var each := int(w[1]) / 3
		for k in 3:
			var n := each + (int(w[1]) % 3 if k == 0 else 0)
			c.wave(ev, P(from[k], 10.5, ctr), {"encounter_id": "unmooring_wave_%d" % (i + 1), "enemies": E(w[0]), "count": n,
				"rarity": int(w[2]) if k == 1 else 0, "spread": Vector2(1.8, 1.8)})
	var ap := P(250.0, 4.5, ctr)
	c.point(LayoutPoint.Kind.SWITCH, ap, LayoutComposer.face(ap, cp), {"style": LayoutPoint.SwitchStyle.ANCHOR,
		"flag": AREA_SCRIPT_CLASS.ANCHOR, "label": "Drive the island's anchor", "requires_flag": AREA_SCRIPT_CLASS.EVENT,
		"locked_text": "The anchor's chains will not bite while the island heaves. Clear the things off it first.",
		"text": "The anchor bites into the rock. Its chains snap taut, and the great island stops pulling at its moorings."})
	c.occupy(ap, 2.0)
	var wp := P(285.0, 12.0, ctr)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, cp))
	c.occupy(wp, 3.0)
	for a in [60.0, 200.0, 330.0]:
		var p := P(a, 13.0, ctr)
		c.prop("Rift_Column_Ruin", p, c.rng.randf() * 360.0, 1.1)
		c.occupy(p, 1.4)
	c.prop("Rift_Obelisk", P(120.0, 12.5, ctr), 0.0, 1.0)
	c.prop("Rift_Platform_Fractured", cp, 0.0, 1.6, {"none": true}, 0.0)
	c.light(cp + Vector3(0, 4.0, 0), 1.3, 11.0, VOIDLIGHT, false)
	c.occupy(cp, 6.0)


# ----------------------------------------------------------------- west: the hidden ledge (S6)
func _ledge() -> void:
	c.begin("HiddenLedge")
	var l := q(LEDGE)
	c.point(LayoutPoint.Kind.CHEST, S(l.x - 1.0, l.y + 1.5), RIGHT)
	c.prop("Rift_Crystal_Spire", S(l.x + 2.0, l.y + 2.0), 0.0, 0.8)
	c.light(S(l.x + 1.0, l.y + 1.5) + Vector3(0, 2.0, 0), 0.9, 5.0, RIFTBLUE, false)
	c.occupy(S(l.x, l.y), 3.0)


# ----------------------------------------------------------------- east: the road on to the Drifting Isles
func _exit() -> void:
	c.begin("IslesRoad")
	road(EXIT_A, EXIT_B, 2.6)
	c.point(LayoutPoint.Kind.PORTAL, S(EXIT_B.x - 1.0, EXIT_B.y), RIGHT, {"target_area": "drifting_isles",
		"target_spawn": "from_approach", "label": "The Drifting Isles", "model": "none"})
	c.spawn("from_isles", S(EXIT_A.x - 5.0, EXIT_A.y), LEFT)
	c.prop("Village_Signpost", S(EXIT_A.x - 3.0, EXIT_A.y + 3.0), LEFT + 20.0, 0.85)
	# the spur's last span of rock, out over the deep to where the road folds on to the isles
	c.path("rift_rock", S(EXIT_A.x - 3.0, EXIT_A.y), S(EXIT_B.x + 2.0, EXIT_B.y), 6.4, 1, 1.5)
	c.path("rift_crystal", S(EXIT_A.x - 2.0, EXIT_A.y), S(EXIT_B.x + 1.0, EXIT_B.y), 3.0, 2, 1.0)


# ----------------------------------------------------------------- north: the stair down to the Inverted Spire (FP-13f placeholder)
func _spire_stair() -> void:
	c.begin("SpireStair")
	var n := q(NORTH)
	var top := Vector2(n.x, n.y + 7.0)
	c.prop("Rift_Stairs", S(top.x, top.y + 1.0), DOWN, 1.1)
	c.prop("Rift_Arch_Impossible", S(top.x, top.y - 0.6), DOWN, 1.0)
	c.point(LayoutPoint.Kind.SIGN, S(top.x + 2.6, top.y - 1.5), DOWN, {"label": "Look down the stair",
		"text": "The stair runs down off the island's edge, turns over in the air and goes on up the underside, to a tower hanging head-down beneath. The Inverted Spire. The Wayfinders have not chained it yet; the steps shift when you look away."})
	c.spawn("from_spire", S(n.x, n.y + 2.0), DOWN)
	c.light(S(top.x, top.y) + Vector3(0, 3.0, 0), 1.0, 6.0, VOIDLIGHT, false)
	c.occupy(S(top.x, top.y), 3.5)


# ----------------------------------------------------------------- gravity wells: one on the entry bridge, others by the packs
func _wells() -> void:
	c.begin("Wells")
	var a := q(ENTRY).lerp(q(CENTRAL), 0.5)
	well("EntryBridge", a, 6.0, 2.2)
	well("West", q(WEST) + Vector2(-3.0, 3.5), 6.0)
	well("East", q(EAST) + Vector2(3.5, 3.0), 6.0)
	well("EastD", q(EAST_D) + Vector2(-2.0, -4.5), 6.5)
	well("North", q(NORTH) + Vector2(5.0, -2.0), 5.5)
	# two slabs of the north island that come and go
	for v: Vector2 in [Vector2(-5.5, -1.0), Vector2(-3.0, 4.5)]:
		var p := q(NORTH) + v
		c.prop("Rift_Platform_Fractured", S(p.x, p.y), c.rng.randf() * 360.0, 0.9, {"none": true}, 0.0)
		c.marker(LayoutHazard.new(), "Hazard_Crumble", S(p.x, p.y), 0.0, {"circle": true, "size": Vector2(4.2, 4.2),
			"kind": "crumble", "period": 5.0, "phase": 2.5 if v.y > 0.0 else 0.0, "open_time": 2.4})


# ----------------------------------------------------------------- dressing: crystals, obelisks, impossible architecture
func _dressing() -> void:
	c.begin("Dressing")
	for v in [[WEST, 40.0, 8.0], [EAST, 150.0, 8.0], [WEST_C, 300.0, 7.0], [EAST_D, 120.0, 8.0], [NORTH, 30.0, 8.0],
			[ENTRY, 160.0, 6.5], [CENTRAL, 160.0, 14.5]]:
		var p := P(float(v[1]), float(v[2]), q(v[0]))
		c.prop(["Rift_Crystal_Cluster", "Rift_Crystal_Spire", "Rift_Tendrils"][c.rng.randi() % 3], p, c.rng.randf() * 360.0, 1.0)
		c.occupy(p, 1.5)
	c.prop("Rift_Spire_Alien", P(70.0, 7.5, q(EAST_D)), 0.0, 1.0)
	c.prop("Rift_Obelisk", P(200.0, 7.0, q(WEST_C)), 30.0, 0.9)
	c.prop("Rift_Arch_Impossible", P(320.0, 6.0, q(WEST)), 60.0, 0.9)
	c.light(S(q(WEST_C).x, q(WEST_C).y) + Vector3(0, 3.0, 0), 1.0, 8.0, RIFTBLUE, false)
	c.light(S(q(EAST_D).x, q(EAST_D).y) + Vector3(0, 3.0, 0), 1.0, 8.0, VOIDLIGHT, false)


# ----------------------------------------------------------------- monsters (about fifty; never on crumbling slabs)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_isle", q(ENTRY) + Vector2(3.5, 4.0), ["voidspawn"], 4],
		["west_isle", q(WEST) + Vector2(2.0, -2.0), ["voidspawn", "void_seer"], 5],
		["west_isle_far", q(WEST) + Vector2(-5.0, -5.0), ["collapsar", "voidspawn"], 4],
		["east_isle", q(EAST) + Vector2(-1.0, -2.0), ["rift_stalker", "voidspawn"], 4],
		["east_isle_far", q(EAST) + Vector2(5.0, -5.0), ["void_seer", "rift_weaver"], 4],
		["central_north", q(CENTRAL) + Vector2(0, 9.0), ["shard_sentinel", "void_seer"], 4],
		["west_c", q(WEST_C) + Vector2(0, 2.0), ["collapsar", "voidspawn"], 5],
		["east_d", q(EAST_D) + Vector2(1.0, 3.0), ["shard_sentinel", "rift_weaver", "void_seer"], 5],
		["east_d_road", q(EAST_D) + Vector2(7.0, -3.0), ["voidspawn"], 4],
		["north_isle", q(NORTH) + Vector2(4.5, 2.5), ["rift_stalker", "collapsar"], 4],
		["north_isle_west", q(NORTH) + Vector2(-2.0, -8.0), ["void_seer", "voidspawn"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 2.6, {"rare_chance": 0.1})
	c.pack("ledge_guard", S(q(LEDGE).x + 1.5, q(LEDGE).y - 1.5), E(["rift_weaver", "voidspawn"]), 3, 1.8,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- beyond the islands: the drifting deep (no colliders)
func _outside() -> void:
	c.begin("Outside")
	drifting([Vector2(-50, -56), Vector2(54, -52), Vector2(-60, -6), Vector2(22, 34), Vector2(-24, 46), Vector2(58, 44),
		Vector2(-46, 56), Vector2(18, -14), Vector2(-12, -27), Vector2(14, 66), Vector2(-74, 24), Vector2(72, -16)])
	for v in [Vector2(-70, 70), Vector2(72, 66), Vector2(-76, -60)]:
		c.prop("Rift_Spire_Alien", S(v.x, v.y), 0.0, 2.0, {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: the abyss; crystal and flagstone patches on the rock
func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, 0), Vector2(220, 220), DOWN)
	# the central island's old observatory paving, the entry's Wayfinder flagstones
	for k in 3:
		c.ground("rift_flagstone", S(0, 0), Vector2(18.0, 18.0), DOWN + 30.0 * k, 2, 2.5)
	c.ground("rift_flagstone", S(q(ENTRY).x, q(ENTRY).y - 3.0), Vector2(7.0, 9.0), DOWN, 2, 1.5)
	for v in [[WEST_C, Vector2(4, -3)], [EAST_D, Vector2(-4, 5)], [NORTH, Vector2(-2, -5)], [EAST, Vector2(-5, 4)]]:
		var p: Vector2 = q(v[0]) + v[1]
		c.ground("rift_crystal", S(p.x, p.y), Vector2(6.0, 5.0), c.rng.randf() * 90.0, 2, 2.0)
