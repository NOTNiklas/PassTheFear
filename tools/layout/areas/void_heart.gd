extends "res://tools/layout/rift_isles.gd"
## FP-13g: the Void Heart (REGION_THE_RIFT §4.6), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- void_heart --fresh
##
## The crater where the fragment struck, level 30, about 112 × 120 m. Screen directions (north = up):
##   south     the entry isle: the ring back to the Drifting Isles, the waypoint
##   approach  the approach isle over a bridge with a gravity well on it: two packs, the beacon shrine
##   north     the heart: a great round platform, the Rift Gate (FP-13c RIFT on Rift_Portal) on its south rim, which
##             opens only to the Lodestone (`lodestone`) and the Star-Chart (`star_chart`) together. Round the duel
##             floor four of the Wayfinders' anchors the Architect took for its frame; the tear the fragment made
##             hangs at the north rim; the frame's broken bridges and drifting platforms float round it all. The Void
##             Architect (3 phases) waits in the middle; engaging seals the gate; its defeat sets
##             `void_architect_defeated` and opens the way home to Meridian Watch.

const SCENE := "res://scenes/world/void_heart.tscn"
const AREA_SCRIPT := "res://scripts/world/void_heart.gd"
const ROOT_NAME := "VoidHeart"
const SEED := 3030
const AREA_SCRIPT_CLASS := preload("res://scripts/world/void_heart.gd")

const AREA := Rect2(-56, -62, 112, 120)
enum { ENTRY, APPROACH, HEART }
const GATE_ITEM := "lodestone,star_chart"
const DEFEAT_FLAG := "void_architect_defeated"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	# the crater: a deeper dark, the fragment's magenta glow from below
	look.merge({"background_color": Color(0.02, 0.01, 0.04), "fog_color": Color(0.07, 0.03, 0.1),
		"fog_density": 0.013, "ambient_color": Color(0.32, 0.26, 0.42)}, true)
	look.merge(screen_bounds(AREA, 30.0))
	c.look(look)
	_isles()
	_entry()
	_approach()
	_heart()
	build_rims()
	_frame()
	_ground()


func q(i: int) -> Vector2:
	return AREA_SCRIPT_CLASS.ISLES[i]


func rad(i: int) -> float:
	return AREA_SCRIPT_CLASS.RADII[i]


func H(deg: float, r: float) -> Vector3:
	return P(deg, r, q(HEART))


func _isles() -> void:
	c.begin("Isles")
	for i in AREA_SCRIPT_CLASS.ISLES.size():
		isle(q(i), rad(i))
	c.begin("Bridges")
	bridge(ENTRY, APPROACH)
	bridge(APPROACH, HEART)
	# broken bridges that end in the sky off the approach
	for dir: Vector2 in [Vector2(-1, 0.2), Vector2(1, -0.3)]:
		var d := dir.normalized()
		var p := q(APPROACH) + d * (rad(APPROACH) + 4.2)
		var w := S(d.x, d.y)
		c.prop("Rift_Bridge_Broken", S(p.x, p.y), rad_to_deg(atan2(w.x, w.z)), 0.9, {"none": true}, 0.0)


# ----------------------------------------------------------------- south: the ring back to the Drifting Isles
func _entry() -> void:
	c.begin("Entry")
	var e := q(ENTRY)
	c.spawn("default", S(e.x, e.y - 3.5), UP)
	c.spawn("from_isles", S(e.x, e.y - 3.5), UP)
	var back := S(e.x, e.y - 6.6)
	c.prop("Rift_Portal", back, DOWN, 0.9)
	c.point(LayoutPoint.Kind.PORTAL, back, DOWN, {"target_area": "drifting_isles", "target_spawn": "from_void_heart",
		"label": "The Drifting Isles (the hanging ring)", "model": "none"})
	c.light(back + Vector3(0, 2.6, 0), 1.0, 6.0, VOIDLIGHT, false)
	c.occupy(S(e.x, e.y - 5.0), 3.5)
	var wp := S(e.x - 4.5, e.y + 2.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(e.x, e.y + 6.0)))
	c.occupy(wp, 3.0)
	c.prop("Rift_Crystal_Cluster", S(e.x + 5.0, e.y + 1.0), 30.0, 0.9)
	c.prop("Rift_Column_Ruin", S(e.x + 4.5, e.y - 4.0), 0.0, 1.0)
	# the bridge's gravity well, halfway over
	well("Bridge", q(ENTRY).lerp(q(APPROACH), 0.5), 5.5, 2.0)


# ----------------------------------------------------------------- the approach: two packs, the beacon shrine
func _approach() -> void:
	c.begin("Approach")
	var a := q(APPROACH)
	var sh := S(a.x - 6.0, a.y + 2.5)
	c.point(LayoutPoint.Kind.SHRINE, sh, RIGHT, {"model": "Rift_Beacon"})
	c.occupy(sh, 2.8)
	c.point(LayoutPoint.Kind.SIGN, S(a.x + 5.5, a.y - 5.5), LEFT, {"label": "Read the Wayfinders' last marker",
		"text": "HERE THE MERIDIAN STAIR BEGAN. – The Wayfinders' mark, cut deep. Under it, scratched later: the gate wants the stone that pulls and the map that knows where to. Bring both. Do not bring them alone."})
	c.occupy(S(a.x + 5.5, a.y - 5.5), 1.4)
	c.pack("approach_west", S(a.x - 4.0, a.y - 3.5), E(["shard_sentinel", "void_seer", "rift_weaver"]), 6, 2.6,
		{"rare_chance": 0.2, "min_magic": 1})
	c.pack("approach_east", S(a.x + 5.0, a.y + 3.0), E(["rift_stalker", "collapsar", "voidspawn"]), 6, 2.6,
		{"rare_chance": 0.2, "min_magic": 1})
	c.prop("Rift_Obelisk", S(a.x + 7.0, a.y + 6.0), 20.0, 0.9)
	c.prop("Rift_Tendrils", S(a.x - 7.0, a.y - 5.0), 0.0, 1.0)
	c.light(S(a.x, a.y) + Vector3(0, 3.5, 0), 1.1, 10.0, RIFTBLUE, false)


# ----------------------------------------------------------------- north: the heart, the Rift Gate, the Void Architect
func _heart() -> void:
	c.begin("Heart")
	var h := q(HEART)
	var ctr := S(h.x, h.y)
	var gq := rim_towards(HEART, q(APPROACH), 0.6)
	var gate := S(gq.x, gq.y)
	var gyaw := LayoutComposer.face(gate, ctr) + 180.0
	c.door(LayoutDoor.Model.RIFT, gate, gyaw, E([]),
		"The Rift Gate. Its ward is dark and the swirl behind it hangs still. In the frame, two hollows: one that pulls at your hand, one cut like a map of stars. The Lodestone and the Star-Chart. Both.",
		"The Lodestone drags the swirl round; the Star-Chart tells it where to. The ward thins to nothing, and the Rift Gate turns.",
		GATE_ITEM)
	c.occupy(gate, 4.5)
	# the tear the fragment made, at the north rim; the Wayfinders' anchors round the floor, taken for the frame
	var tear := H(90.0, rad(HEART) - 3.5)
	c.prop("Rift_Portal", tear, DOWN, 1.5)
	c.occupy(tear, 3.5)
	c.light(tear + Vector3(0, 3.6, 0), 1.8, 12.0, VOIDLIGHT, false)
	for i in 6:
		var a := 30.0 + 60.0 * float(i)
		if is_equal_approx(a, 90.0) or is_equal_approx(a, 270.0):
			continue  # the tear (north) and the gate (south)
		var p := H(a, rad(HEART) - 2.5)
		c.prop("Rift_Anchor", p, LayoutComposer.face(p, ctr), 0.8)
		c.occupy(p, 1.5)
	for a in [210.0, 330.0]:
		c.prop("Rift_Crystal_Spire", H(a, rad(HEART) - 4.0), c.rng.randf() * 360.0, 1.2)
		c.light(H(a, rad(HEART) - 4.0) + Vector3(0, 2.8, 0), 1.2, 8.0, VOIDLIGHT, false)
	for a in [0.0, 180.0]:
		c.prop("Rift_Crystal_Cluster", H(a, rad(HEART) - 3.0), c.rng.randf() * 360.0, 1.0)
	c.light(ctr + Vector3(0, 7.0, 0), 1.6, 22.0, VOIDLIGHT, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_VoidArchitect", S(h.x, h.y + 2.0), DOWN, {
		"enemy_id": "void_architect", "level_bonus": 1, "seal_point": gate, "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "meridian_watch", "return_spawn": "default", "return_label": "Return to Meridian Watch",
		"return_point": S(h.x - 6.0, h.y - 9.0), "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, rad(HEART) - 1.0)


# ----------------------------------------------------------------- the Architect's frame: broken bridges and platforms in the sky
func _frame() -> void:
	c.begin("Frame")
	var h := q(HEART)
	for i in 8:
		var a := 22.5 + 45.0 * float(i)
		var p := H(a, rad(HEART) + 9.0) + Vector3(0, 2.5 + 1.5 * float(i % 2), 0)
		var piece := "Rift_Bridge_Broken" if i % 2 == 0 else "Rift_Island_Small"
		c.prop(piece, p, a + 90.0, 1.1, {"none": true}, 0.0)
	drifting([Vector2(h.x - 38, h.y + 20), Vector2(h.x + 38, h.y + 16), Vector2(h.x - 34, h.y - 18), Vector2(h.x + 36, h.y - 22),
		Vector2(-30, -44), Vector2(30, -40), Vector2(-24, -6), Vector2(26, -12)], Vector2(0.9, 1.5))
	for v in [Vector2(-50, 52), Vector2(52, 50), Vector2(-52, -58)]:
		c.prop("Rift_Spire_Alien", S(v.x, v.y), 0.0, 2.0, {"none": true}, 0.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, -2), Vector2(200, 210), DOWN)
	var h := q(HEART)
	for k in 3:
		c.ground("rift_flagstone", S(h.x, h.y), Vector2(26.0, 26.0), DOWN + 30.0 * k, 2, 2.5)
	c.ground("rift_crystal", S(h.x, h.y), Vector2(8.0, 8.0), DOWN, 3, 2.0)
	c.ground("rift_crystal", S(q(APPROACH).x, q(APPROACH).y), Vector2(6.0, 6.0), 20.0, 2, 2.0)
	c.ground("rift_flagstone", S(q(ENTRY).x, q(ENTRY).y - 3.0), Vector2(7.0, 8.0), DOWN, 2, 1.5)
