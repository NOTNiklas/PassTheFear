extends "res://tools/layout/rift_isles.gd"
## FP-13e: the Drifting Isles (REGION_THE_RIFT §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- drifting_isles --fresh
##
## 140 × 140 m of small islands drifting in a ring round a central isle, levels 27–28. Screen directions (north = up):
##   south       the entry isle (from the Shattered Approach); a bridge crosses to the central isle
##   ring        six isles, joined in turn by bridges and by causeways of crumbling slabs on alternating beats
##   east, north, west  the three rift anchors (south-east, north and south-west isles): each collapses its isle's
##               gravity well and steadies the causeway beside it; all three still the ring and collapse the three
##               crushing wells round the central isle
##   centre      Kessra the Unmoored and her pack; she drops the Lodestone
##   north       beyond the north isle, the road on to the Void Heart (FP-13g, a placeholder sign for now)
##   north-west  off the ring, the hidden ledge (S6) with a chest
## About fifty voidspawn, rift stalkers, void seers, sentinels, collapsars and weavers in twelve packs, plus Kessra.

const SCENE := "res://scenes/world/drifting_isles.tscn"
const AREA_SCRIPT := "res://scripts/world/drifting_isles.gd"
const ROOT_NAME := "DriftingIsles"
const SEED := 2641
const AREA_SCRIPT_CLASS := preload("res://scripts/world/drifting_isles.gd")

const AREA := Rect2(-70, -70, 140, 140)
const CENTRE_R := 14.0
const RING_ISLE_R := 9.0
const LEDGE_R := 5.5
## Isle indices: 0 the centre, 1–6 the ring (south, south-east, north-east, north, north-west, south-west), 7 the ledge.
enum { CENTRE, SOUTH, SOUTH_EAST, NORTH_EAST, NORTH, NORTH_WEST, SOUTH_WEST, LEDGE }
## The anchor isles, in the order of AREA_SCRIPT_CLASS.ANCHORS, and the causeway each steadies.
const ANCHOR_ISLES := [SOUTH_EAST, NORTH, SOUTH_WEST]
const ANCHOR_CAUSEWAYS := [[SOUTH_EAST, NORTH_EAST], [NORTH, NORTH_WEST], [SOUTH_WEST, SOUTH]]

var centres: Array = []


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	look.merge(screen_bounds(AREA, 30.0))
	look.merge({"fog_density": 0.013}, true)
	c.look(look)
	centres = AREA_SCRIPT_CLASS.isle_centres()
	_isles()
	_links()
	_entry()
	_anchors()
	_centre()
	_void_heart_road()
	_ledge()
	build_rims()
	_dressing()
	_packs()
	_outside()
	_ground()


func q(i: int) -> Vector2:
	return centres[i]


func _isles() -> void:
	c.begin("Isles")
	isle(q(CENTRE), CENTRE_R)
	for i in range(SOUTH, LEDGE):
		isle(q(i), RING_ISLE_R)
	isle(q(LEDGE), LEDGE_R, "rift_crystal")


# ----------------------------------------------------------------- the ring: bridges and crumbling causeways in turn; the spoke
func _links() -> void:
	c.begin("Links")
	var flags: Array = AREA_SCRIPT_CLASS.ANCHORS
	bridge(SOUTH, SOUTH_EAST)
	bridge(NORTH_EAST, NORTH)
	bridge(NORTH_WEST, SOUTH_WEST)
	for k in ANCHOR_CAUSEWAYS.size():
		var pair: Array = ANCHOR_CAUSEWAYS[k]
		causeway(pair[0], pair[1], 6.0, 6, 4.4, 2.4, flags[k])
	bridge(SOUTH, CENTRE)
	bridge(NORTH_WEST, LEDGE)


# ----------------------------------------------------------------- south: the way back to the Shattered Approach
func _entry() -> void:
	c.begin("Entry")
	var e := q(SOUTH)
	c.spawn("default", S(e.x, e.y - 3.5), UP)
	c.spawn("from_approach", S(e.x, e.y - 3.5), UP)
	var back := S(e.x, e.y - 6.8)
	c.prop("Rift_Arch_Impossible", back, DOWN, 0.85)
	c.point(LayoutPoint.Kind.PORTAL, back, DOWN, {"target_area": "shattered_approach", "target_spawn": "from_isles",
		"label": "The Shattered Approach", "model": "none"})
	c.point(LayoutPoint.Kind.SIGN, S(e.x + 3.4, e.y - 1.5), DOWN, {"label": "Read the Wayfinders' marker",
		"text": "THREE ANCHORS STILL THE RING. Scratched below: east, north, west. Below that, fresh: K. jumped the gap again. Do not follow her onto the middle while the wells are open."})
	c.occupy(S(e.x, e.y - 4.0), 4.0)
	var wp := S(e.x - 4.0, e.y + 2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(0, 0)))
	c.occupy(wp, 3.0)


# ----------------------------------------------------------------- the three rift anchors, each with its isle's well
func _anchors() -> void:
	c.begin("Anchors")
	var flags: Array = AREA_SCRIPT_CLASS.ANCHORS
	var names := ["east", "north", "west"]
	for k in ANCHOR_ISLES.size():
		var i: int = ANCHOR_ISLES[k]
		var ctr := q(i)
		var out := ctr.normalized()
		var ap := ctr + out * 2.5
		var p := S(ap.x, ap.y)
		c.point(LayoutPoint.Kind.SWITCH, p, LayoutComposer.face(p, S(0, 0)), {"style": LayoutPoint.SwitchStyle.ANCHOR,
			"flag": flags[k], "label": "Drive the %s anchor" % names[k],
			"text": "The anchor bites into the drifting rock. Its chains draw taut, the isle stops moving, and the slabs beside it settle into stone."})
		c.occupy(p, 2.5)
		var wq := ctr - out * 3.5 + out.orthogonal() * 2.5
		well("Anchor%d" % k, wq, 5.5, 2.0, flags[k])


# ----------------------------------------------------------------- centre: Kessra's isle and its crushing wells
func _centre() -> void:
	c.begin("CentralIsle")
	var anchored: String = AREA_SCRIPT_CLASS.ANCHORED
	for a in [30.0, 150.0, 330.0]:
		well("Central%d" % int(a), Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 8.0, 6.0, 2.6, anchored)
	c.marker(LayoutEncounter.new(), "Kessra", S(0, 2.0), DOWN, {
		"encounter_id": AREA_SCRIPT_CLASS.KESSRA, "enemies": E(["rift_stalker"]), "count": 1, "rarity": 2,
		"unique_name": "Kessra the Unmoored", "extra_modifiers": 1, "defeat_flag": AREA_SCRIPT_CLASS.KESSRA_DEFEATED,
		"drop_quest_item": "lodestone"})
	c.pack("kessra_pack", S(0, -4.5), E(["voidspawn", "rift_stalker"]), 4, 2.5, {"min_magic": 1, "rare_chance": 0.0})
	c.prop("Rift_Orrery", S(0, 9.0), DOWN, 0.8)
	for a in [90.0, 210.0]:
		c.prop("Rift_Crystal_Spire", P(a, 11.5), c.rng.randf() * 360.0, 1.1)
	c.light(S(0, 0) + Vector3(0, 4.5, 0), 1.4, 12.0, VOIDLIGHT, false)
	c.occupy(S(0, 0), 5.0)


# ----------------------------------------------------------------- north: the Void Heart road (FP-13g placeholder)
func _void_heart_road() -> void:
	c.begin("VoidHeartRoad")
	var n := q(NORTH)
	var top := Vector2(n.x - 3.0, n.y + 5.2)
	c.prop("Rift_Portal", S(top.x, top.y), DOWN, 0.9)
	c.point(LayoutPoint.Kind.SIGN, S(top.x + 3.2, top.y - 1.8), DOWN, {"label": "Look through the ring",
		"text": "A ring of hanging stones, the void between them turning slowly. Far beyond, past the last of the isles, a crater of light where the fragment struck: the Void Heart. The ring will not take you yet. The Wayfinders say it wants two things the Rift has hidden."})
	c.spawn("from_void_heart", S(n.x, n.y + 1.0), DOWN)
	c.light(S(top.x, top.y) + Vector3(0, 2.6, 0.6), 1.0, 6.0, VOIDLIGHT, false)
	c.occupy(S(top.x, top.y), 3.0)


# ----------------------------------------------------------------- north-west: the hidden ledge (S6)
func _ledge() -> void:
	c.begin("HiddenLedge")
	var l := q(LEDGE)
	c.point(LayoutPoint.Kind.CHEST, S(l.x - 1.0, l.y + 1.0), RIGHT)
	c.prop("Rift_Crystal_Cluster", S(l.x + 2.0, l.y + 1.5), 0.0, 0.8)
	c.light(S(l.x, l.y + 1.0) + Vector3(0, 2.0, 0), 0.9, 5.0, RIFTBLUE, false)
	c.occupy(S(l.x, l.y), 2.5)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	for i in [SOUTH_EAST, NORTH_EAST, NORTH_WEST, SOUTH_WEST]:
		var ctr := q(i)
		var side := ctr.normalized().orthogonal() * 4.5 + ctr.normalized() * 3.5
		var p := S(ctr.x - side.x, ctr.y - side.y)
		c.prop(["Rift_Crystal_Cluster", "Rift_Tendrils", "Rift_Column_Ruin"][c.rng.randi() % 3], p, c.rng.randf() * 360.0, 1.0)
		c.occupy(p, 1.5)
	c.prop("Rift_Obelisk", S(q(NORTH_EAST).x + 3.0, q(NORTH_EAST).y + 3.0), 20.0, 0.9)
	c.prop("Rift_Spire_Alien", S(q(NORTH_WEST).x - 3.0, q(NORTH_WEST).y + 3.5), 0.0, 0.9)


# ----------------------------------------------------------------- monsters (about fifty; never on crumbling slabs)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry", SOUTH, Vector2(4.0, 4.0), ["voidspawn"], 4],
		["south_east", SOUTH_EAST, Vector2(-3.0, 2.0), ["rift_stalker", "voidspawn"], 4],
		["south_east_b", SOUTH_EAST, Vector2(3.0, -3.0), ["void_seer", "collapsar"], 4],
		["north_east", NORTH_EAST, Vector2(-2.0, -2.0), ["shard_sentinel", "void_seer"], 5],
		["north_east_b", NORTH_EAST, Vector2(3.5, 2.0), ["voidspawn"], 5],
		["north", NORTH, Vector2(3.0, -3.0), ["rift_weaver", "shard_sentinel", "voidspawn"], 5],
		["north_west", NORTH_WEST, Vector2(2.0, -3.0), ["collapsar", "voidspawn"], 5],
		["north_west_b", NORTH_WEST, Vector2(-3.0, 2.0), ["void_seer", "rift_weaver"], 4],
		["south_west", SOUTH_WEST, Vector2(2.5, 2.5), ["rift_stalker", "void_seer"], 4],
		["south_west_b", SOUTH_WEST, Vector2(-3.0, -2.5), ["voidspawn", "collapsar"], 4],
	]
	for p in list:
		var v: Vector2 = q(p[1]) + p[2]
		c.pack(p[0], S(v.x, v.y), E(p[3]), int(p[4]), 2.4, {"rare_chance": 0.1})
	c.pack("ledge_guard", S(q(LEDGE).x + 1.5, q(LEDGE).y - 1.5), E(["rift_weaver", "void_seer"]), 3, 1.6,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- beyond the ring: the drifting deep
func _outside() -> void:
	c.begin("Outside")
	drifting([Vector2(12, 21), Vector2(-24, 0), Vector2(12, -21), Vector2(60, -50), Vector2(-60, -48),
		Vector2(64, 2), Vector2(-66, -4), Vector2(30, 60), Vector2(-28, 62), Vector2(0, -64), Vector2(52, 44)], Vector2(0.8, 1.4))
	for v in [Vector2(-76, 72), Vector2(74, 70), Vector2(78, -70)]:
		c.prop("Rift_Spire_Alien", S(v.x, v.y), 0.0, 2.0, {"none": true}, 0.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, 0), Vector2(220, 220), DOWN)
	for k in 3:
		c.ground("rift_flagstone", S(0, 0), Vector2(12.0, 12.0), DOWN + 30.0 * k, 2, 2.0)
	for i in [SOUTH, NORTH]:
		c.ground("rift_crystal", S(q(i).x, q(i).y), Vector2(6.0, 6.0), 20.0, 2, 2.0)
