extends "res://tools/layout/heart_hollow.gd"
## FP-14e: the Ribwall Descent (REGION_HEART_BENEATH §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- ribwall_descent --fresh
##
## 120 × 140 m of cavern under Hearthdeep, levels 31–32: a long fall of fossil ground through the ribs of something
## that walked before the world. Screen directions (north = up):
##   south       the rib passage up to Hearthdeep; the waypoint past it
##   centre      the rib hall, a ring of great ribs leaning in: the First Beat (four veins and two folds, three waves),
##               its vein clamp and reward chest
##   east        a road under lone ribs to the Unmade Shallows
##   west        a lobe of ash mounds; behind a cleft in its far wall the hidden ledge (S7) with a chest
##   north       the great skull: the way down to the Marrow Vaults (FP-14f)
## The first live veins lie across the roads and under the packs. About fifty marrow crawlers, vein hounds, ashen
## augurs, rib wardens, ash clots and inverted cantors in eleven packs, plus the waves.

const SCENE := "res://scenes/world/ribwall_descent.tscn"
const AREA_SCRIPT := "res://scripts/world/ribwall_descent.gd"
const ROOT_NAME := "RibwallDescent"
const SEED := 3111
const AREA_SCRIPT_CLASS := preload("res://scripts/world/ribwall_descent.gd")

const AREA := Rect2(-60, -70, 120, 140)
const ENTRY := Vector2(0, -64)
const EAST := Vector2(58, 6)
const SKULL := Vector2(0, 62)
const LEDGE := Vector2(-50, 30)
## The walkable edge (screen), counter-clockwise from the entry.
const EDGE := [Vector2(5, -64), Vector2(16, -56), Vector2(20, -42), Vector2(32, -30), Vector2(44, -16), Vector2(58, -1),
	Vector2(58, 13), Vector2(44, 24), Vector2(30, 28), Vector2(22, 42), Vector2(14, 56), Vector2(5, 62),
	Vector2(-5, 62), Vector2(-16, 56), Vector2(-24, 44), Vector2(-40, 40), Vector2(-56, 36), Vector2(-56, 23),
	Vector2(-42, 19), Vector2(-30, 20), Vector2(-26, 6), Vector2(-34, -8), Vector2(-30, -24), Vector2(-20, -38),
	Vector2(-16, -54), Vector2(-5, -64)]
## The cleft between the west lobe and the hidden ledge: a wall at x = CLEFT_X with a gap round CLEFT_GAP.
const CLEFT_X := -43.0
const CLEFT_GAP := 31.0


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	look.merge(screen_bounds(AREA, 24.0))
	c.look(look)
	_entry()
	_hall()
	_east_road()
	_skull()
	_ledge()
	_veins()
	_dressing()
	_packs()
	opening(ENTRY, 3.6)
	opening(EAST, 3.6)
	opening(SKULL, 3.6)
	cavern(EDGE)
	exit_niche(ENTRY, Vector2(0, -1))
	exit_niche(Vector2(EAST.x, EAST.y), Vector2(1, 0))
	exit_niche(SKULL, Vector2(0, 1))
	_cleft()
	beyond([Vector2(-60, -60), Vector2(40, -56), Vector2(-46, -30), Vector2(66, -24), Vector2(62, 34), Vector2(40, 52),
		Vector2(-40, 58), Vector2(-66, 10), Vector2(-62, 48), Vector2(28, 70), Vector2(-24, 72), Vector2(-36, -48)])
	_ground()


func hall() -> Vector2:
	return AREA_SCRIPT_CLASS.HALL


# ----------------------------------------------------------------- south: the passage up to Hearthdeep, the waypoint
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 6.0), UP)
	c.spawn("from_hearthdeep", S(ENTRY.x, ENTRY.y + 6.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 2.5), DOWN, {"target_area": "hearthdeep",
		"target_spawn": "from_descent", "label": "Hearthdeep (the rib passage)", "model": "none"})
	rib_passage(Vector2(0, -58), Vector2(0, -40), 3)
	var wp := S(-6.0, -33.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(0, 0)))
	c.occupy(wp, 3.0)
	c.point(LayoutPoint.Kind.SIGN, S(4.0, -34.0), DOWN, {"label": "Read the Hearthbound marker",
		"text": "THE RIB HALL SLEEPS. WALK SOFTLY, CLAMP WHAT WAKES. Below it, scratched with a knife: it did not sleep tonight."})
	c.light(S(0, -60.0) + Vector3(0, 2.4, 0), 1.0, 6.5, HEARTGLOW, false)
	c.occupy(S(0, -49.0), 3.0)


# ----------------------------------------------------------------- centre: the rib hall, the First Beat, its clamp
func _hall() -> void:
	c.begin("RibHall")
	var h := hall()
	var cp := S(h.x, h.y)
	var r: float = AREA_SCRIPT_CLASS.HALL_R
	# great ribs round the hall, leaning in, gaps for the roads (south 270°, east 0°, north 90°)
	for i in 14:
		var a := 360.0 * float(i) / 14.0 + 8.0
		if _near_angle(a, [270.0, 0.0, 90.0], 14.0):
			continue
		var p := P(a, r - 0.5, h)
		# Heart_Rib's root (its only collider) is at local −X: turn −X outward, so the root stands just outside the rim
		# and the rib arches in over the hall
		c.prop("Heart_Rib", p, LayoutComposer.face(p, cp) - 90.0, c.rng.randf_range(1.15, 1.3))
		c.occupy(p, 2.5)
	var ev := c.marker(LayoutEvent.new(), "Event_FirstBeat", cp, DOWN, {"event_id": AREA_SCRIPT_CLASS.EVENT,
		"radius": 12.0, "wave_delay": 2.5, "reward_chest": false,
		"start_text": "Under your feet something vast draws breath. The ribs round the hall begin to hum.",
		"done_text": "The last of them falls back into the marrow. Clamp the vein before the hall beats again."}) as LayoutEvent
	var waves := [
		[["marrow_crawler", "ashen_augur"], 7, 0],
		[["marrow_crawler", "vein_hound", "ashen_augur"], 8, 0],
		[["vein_hound", "ashen_augur", "marrow_crawler"], 9, 1],
	]
	# they come up through the roads: from the south, the east and the north
	var from := [270.0, 0.0, 90.0]
	for i in waves.size():
		var w: Array = waves[i]
		var each := int(w[1]) / 3
		for k in 3:
			var n := each + (int(w[1]) % 3 if k == 0 else 0)
			c.wave(ev, P(from[k], 10.0, h), {"encounter_id": "first_beat_wave_%d" % (i + 1), "enemies": E(w[0]), "count": n,
				"rarity": int(w[2]) if k == 1 else 0, "spread": Vector2(1.8, 1.8)})
	var cl := Vector2(h.x, h.y) + Vector2(cos(deg_to_rad(200.0)), sin(deg_to_rad(200.0))) * 5.0
	clamp_switch(cl, h, AREA_SCRIPT_CLASS.CLAMPED, "Clamp the vein",
		"The wheel grinds down onto the clamp. Under the hall the great vein shudders, slows and goes still.",
		{"requires_flag": AREA_SCRIPT_CLASS.EVENT,
		"locked_text": "The clamp's wheel will not turn while the hall beats under it. Clear the things off the floor first."})
	c.prop("Heart_Spine", cp, 30.0, 0.9, {"none": true}, 0.0)
	c.light(cp + Vector3(0, 4.0, 0), 1.3, 12.0, HEARTGLOW, false)
	c.occupy(cp, 6.0)


static func _near_angle(a: float, list: Array, tol: float) -> bool:
	for b in list:
		if absf(wrapf(a - float(b), -180.0, 180.0)) < tol:
			return true
	return false


# ----------------------------------------------------------------- east: the road under lone ribs to the Unmade Shallows
func _east_road() -> void:
	c.begin("ShallowsRoad")
	c.point(LayoutPoint.Kind.PORTAL, S(EAST.x + 2.5, EAST.y), RIGHT, {"target_area": "unmade_shallows",
		"target_spawn": "from_descent", "label": "The Unmade Shallows", "model": "none"})
	c.spawn("from_shallows", S(EAST.x - 5.0, EAST.y), LEFT)
	c.prop("Village_Signpost", S(EAST.x - 4.0, EAST.y + 4.0), LEFT + 20.0, 0.85)
	for x in [26.0, 38.0]:
		c.prop("Heart_Rib", S(x, 9.0), DOWN + 40.0, 1.2)
		c.prop("Heart_Rib", S(x + 4.0, -1.5), UP + 40.0, 1.1)
	c.light(S(EAST.x - 1.0, EAST.y) + Vector3(0, 2.4, 0), 1.0, 6.5, HEARTGLOW, false)
	for t in 6:
		var q := Vector2(16.0, 2.0).lerp(Vector2(EAST.x - 3.0, EAST.y), float(t) / 5.0)
		c.occupy(S(q.x, q.y), 2.5)


# ----------------------------------------------------------------- north: the great skull, the way down to the Marrow Vaults (FP-14f)
func _skull() -> void:
	c.begin("VaultsSkull")
	var sk := S(SKULL.x, SKULL.y - 5.0)
	c.prop("Heart_Skull", S(SKULL.x, SKULL.y - 1.0), DOWN, 1.4)
	c.point(LayoutPoint.Kind.SIGN, S(SKULL.x + 4.0, SKULL.y - 6.5), DOWN, {"label": "Look into the skull",
		"text": "A skull the size of a house, its jaw sunk in the ash. Between the teeth a stair of fossil bone goes down into the spine of the thing: the Marrow Vaults. Something warm breathes up out of it. Not yet."})
	c.spawn("from_vaults", S(SKULL.x, SKULL.y - 9.0), DOWN)
	c.light(sk + Vector3(0, 2.6, 0), 1.1, 7.0, HEARTGLOW, false)
	c.occupy(sk, 4.0)


# ----------------------------------------------------------------- west: the hidden ledge (S7) behind the cleft
func _ledge() -> void:
	c.begin("HiddenLedge")
	var chest_at: Vector2 = AREA_SCRIPT_CLASS.LEDGE_CHEST
	c.point(LayoutPoint.Kind.CHEST, S(chest_at.x, chest_at.y), RIGHT)
	c.prop("Heart_Ember_Crystal", S(LEDGE.x - 3.0, LEDGE.y + 4.0), 0.0, 0.8)
	c.prop("Heart_Fossil_Shell", S(LEDGE.x - 1.0, LEDGE.y - 4.5), RIGHT, 0.6)
	c.light(S(LEDGE.x, LEDGE.y + 1.0) + Vector3(0, 2.0, 0), 0.9, 5.0, FOLDLIGHT, false)
	c.occupy(S(LEDGE.x, LEDGE.y), 3.0)


func _cleft() -> void:
	c.begin("Cleft")
	for y in [23.5, 36.5]:
		var w := S(0, 1)
		c.prop("Heart_Wall", S(CLEFT_X, y), rad_to_deg(atan2(-w.z, w.x)), 1.0, {"fade": true}, 0.0)
	for y in [27.2, 34.8]:
		c.prop("Heart_Rock", S(CLEFT_X, y), c.rng.randf() * 360.0, 1.0, {}, 0.0)


# ----------------------------------------------------------------- the first live veins: across the roads and under the packs
func _veins() -> void:
	c.begin("Veins")
	vein("EntryRoad", Vector2(1.0, -30.0), 5.0, 4.0, 0.0)
	vein("EastRoad", Vector2(32.0, 4.0), 5.0, 4.0, 2.0)
	vein("NorthRoad", Vector2(1.0, 36.0), 5.5, 4.4, 1.0)
	vein("WestLobe", Vector2(-40.0, 30.0), 5.0, 3.6, 0.0)
	vein("SouthEast", Vector2(16.0, -32.0), 5.5, 4.0, 1.0)
	vein("NorthEast", Vector2(18.0, 30.0), 5.0, 4.4, 3.0)


# ----------------------------------------------------------------- dressing: ribs, spines, ash mounds, pillars, crystals
func _dressing() -> void:
	c.begin("Dressing")
	for v in [Vector2(-12, -48), Vector2(10, -24), Vector2(-20, -16), Vector2(42, -8), Vector2(-14, 26), Vector2(14, 48)]:
		c.prop("Heart_Rib", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.2))
		c.occupy(S(v.x, v.y), 2.0)
	for v in [Vector2(-22, -28), Vector2(26, -14), Vector2(-10, 44)]:
		c.prop("Heart_Spine", S(v.x, v.y), c.rng.randf() * 360.0, 0.9)
		c.occupy(S(v.x, v.y), 3.0)
	for v in [Vector2(-34, 32), Vector2(-28, 26), Vector2(-48, 26), Vector2(-24, 10), Vector2(8, -50), Vector2(36, 18),
			Vector2(-6, 14), Vector2(24, -36)]:
		c.prop("Heart_Ash_Mound", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.3), {"none": true}, 0.0)
	for v in [Vector2(12, -44), Vector2(-26, -4), Vector2(30, 22), Vector2(-18, 50)]:
		c.prop("Heart_Vein_Pillar", S(v.x, v.y), c.rng.randf() * 360.0, 1.0)
		c.occupy(S(v.x, v.y), 1.6)
	for v in [Vector2(46, -12), Vector2(-28, 16)]:
		c.prop("Heart_Ember_Crystal", S(v.x, v.y), c.rng.randf() * 360.0, 1.1)
		c.light(S(v.x, v.y) + Vector3(0, 1.6, 0), 0.9, 6.0, HEARTGLOW, false)
		c.occupy(S(v.x, v.y), 1.5)
	c.prop("Heart_Fossil_Shell", S(-28, -34), 20.0, 1.0)
	c.prop("Heart_Pod", S(24, 40), 0.0, 1.0)
	c.prop("Heart_Pod", S(40, -22), 0.0, 0.9)


# ----------------------------------------------------------------- monsters (about fifty; never on the hall's floor)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_passage", Vector2(-8, -44), ["marrow_crawler"], 5],
		["waypoint_rise", Vector2(10, -30), ["marrow_crawler", "ashen_augur"], 5],
		["south_east", Vector2(22, -26), ["vein_hound", "marrow_crawler"], 4],
		["south_west", Vector2(-20, -24), ["rib_warden", "ashen_augur"], 4],
		["east_road", Vector2(36, 8), ["ash_clot", "marrow_crawler"], 5],
		["east_gate", Vector2(50, 0), ["rib_warden", "inverted_cantor", "vein_hound"], 4],
		["west_lobe", Vector2(-34, 28), ["ash_clot", "ashen_augur"], 4],
		["north_west", Vector2(-16, 34), ["marrow_crawler", "inverted_cantor"], 5],
		["north_road", Vector2(6, 40), ["vein_hound", "ashen_augur"], 4],
		["skull_guard", Vector2(-4, 52), ["rib_warden", "ash_clot", "inverted_cantor"], 5],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 2.6, {"rare_chance": 0.1})
	c.pack("ledge_guard", S(LEDGE.x + 2.0, LEDGE.y - 2.0), E(["inverted_cantor", "marrow_crawler"]), 3, 1.6,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- ground: ash-veined stone, fossil beds round the ribs
func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_ashvein", S(0, 0), Vector2(170, 190), DOWN)
	for v in [Vector2(0, -50), Vector2(-40, 30), Vector2(40, 2), Vector2(0, 50), Vector2(-20, -20), Vector2(20, 26)]:
		c.ground("heart_fossil", S(v.x, v.y), Vector2(c.rng.randf_range(14.0, 22.0), c.rng.randf_range(12.0, 18.0)),
			c.rng.randf() * 90.0, 1, 4.0)
	var h := hall()
	for k in 3:
		c.ground("heart_fossil", S(h.x, h.y), Vector2(26.0, 26.0), DOWN + 30.0 * k, 2, 3.0)
	c.path("heart_flagstone", S(0, -60), S(0, -18), 4.0, 3, 1.6)
	c.path("heart_flagstone", S(16, 2), S(EAST.x, EAST.y), 3.6, 3, 1.6)
	c.path("heart_flagstone", S(0, 18), S(SKULL.x, SKULL.y - 6.0), 3.6, 3, 1.6)
