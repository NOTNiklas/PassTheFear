extends "res://tools/layout/heart_hollow.gd"
## FP-14e: the Unmade Shallows (REGION_HEART_BENEATH §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- unmade_shallows --fresh
##
## 124 × 112 m of ash flat under a low stone sky, levels 32–33, where the god's dreaming is strongest. Screen
## directions (north = up):
##   west        the road back to the Ribwall Descent; the waypoint
##   centre      the central circle, a ring of Hearthbound standing stones: two inversions and three veins inside it,
##               and Ysolt the Twice-Born with her choir
##   north       the north clamp on its flagstones, its vein
##   south-east  the east clamp; south-west the west clamp (each with its vein and a guard)
##   about       three inversions in their stone rings, more veins between them, pods and ember crystals
##   east        the road on to the Heart Chamber (FP-14g)
##   north-east  behind a cleft in the stones, the hidden ledge (S7) with a chest
## Each clamp puts out its own vein; all three still the central circle (`unmade_shallows_stilled`). About fifty
## monsters in twelve packs, Ysolt among them.

const SCENE := "res://scenes/world/unmade_shallows.tscn"
const AREA_SCRIPT := "res://scripts/world/unmade_shallows.gd"
const ROOT_NAME := "UnmadeShallows"
const SEED := 3221
const AREA_SCRIPT_CLASS := preload("res://scripts/world/unmade_shallows.gd")

const AREA := Rect2(-64, -56, 128, 116)
const ENTRY := Vector2(-60, 0)
const EAST := Vector2(60, 0)
## The three clamps (north, east, west), in the order of AREA_SCRIPT_CLASS.CLAMPS.
const CLAMP_AT: Array[Vector2] = [Vector2(4, 44), Vector2(34, -36), Vector2(-26, -38)]
const LEDGE := Vector2(45, 46)
## The walkable edge (screen), counter-clockwise from the entry's south side.
const EDGE := [Vector2(-58, -6), Vector2(-50, -24), Vector2(-38, -42), Vector2(-20, -50), Vector2(0, -52),
	Vector2(20, -50), Vector2(38, -46), Vector2(50, -30), Vector2(58, -8), Vector2(58, 8), Vector2(56, 28),
	Vector2(54, 54), Vector2(38, 56), Vector2(22, 54), Vector2(4, 56), Vector2(-14, 54), Vector2(-30, 46),
	Vector2(-46, 34), Vector2(-54, 18), Vector2(-58, 6)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	# the dreaming flat: a little paler and hazier than the Descent
	look.merge({"fog_density": 0.017, "ambient_energy": 0.44}, true)
	look.merge(screen_bounds(AREA, 24.0))
	c.look(look)
	_entry()
	_circle()
	_clamps()
	_folds()
	_veins()
	_east_road()
	_ledge()
	_dressing()
	_packs()
	opening(ENTRY, 3.6)
	opening(EAST, 3.6)
	cavern(EDGE)
	exit_niche(ENTRY, Vector2(-1, 0))
	exit_niche(EAST, Vector2(1, 0))
	_cleft()
	beyond([Vector2(-66, -40), Vector2(-24, -62), Vector2(26, -62), Vector2(66, -36), Vector2(68, 24), Vector2(64, 64),
		Vector2(20, 66), Vector2(-28, 62), Vector2(-62, 46), Vector2(-70, 16), Vector2(70, -10)])
	_ground()


func circle() -> Vector2:
	return AREA_SCRIPT_CLASS.CIRCLE


# ----------------------------------------------------------------- west: the road back to the Ribwall Descent, the waypoint
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x + 6.0, ENTRY.y), RIGHT)
	c.spawn("from_descent", S(ENTRY.x + 6.0, ENTRY.y), RIGHT)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x - 2.5, ENTRY.y), LEFT, {"target_area": "ribwall_descent",
		"target_spawn": "from_shallows", "label": "The Ribwall Descent", "model": "none"})
	var wp := S(-46.0, 7.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(0, 0)))
	c.occupy(wp, 3.0)
	c.point(LayoutPoint.Kind.SIGN, S(-48.0, -5.0), DOWN, {"label": "Read the Hearthbound marker",
		"text": "HERE THE GOD DREAMS NEAREST. THREE CLAMPS HOLD THE CIRCLE. Below it, in a careful hand: Ysolt sings in the middle now. Do not answer her."})
	c.light(S(ENTRY.x + 1.0, ENTRY.y) + Vector3(0, 2.4, 0), 1.0, 6.5, HEARTGLOW, false)
	c.occupy(S(ENTRY.x + 5.0, ENTRY.y), 4.0)


# ----------------------------------------------------------------- centre: the circle, its folds and veins, Ysolt and her choir
func _circle() -> void:
	c.begin("CentralCircle")
	var q := circle()
	var cp := S(q.x, q.y)
	var r: float = AREA_SCRIPT_CLASS.CIRCLE_R
	var stilled: String = AREA_SCRIPT_CLASS.STILLED
	for i in 12:
		var a := 360.0 * float(i) / 12.0 + 15.0
		if _near_angle(a, [0.0, 90.0, 180.0, 270.0], 12.0):
			continue
		var p := P(a, r + 0.8, q)
		c.prop("Heart_Obelisk", p, LayoutComposer.face(p, cp), c.rng.randf_range(0.9, 1.05))
		c.occupy(p, 1.6)
	for s in [-1.0, 1.0]:
		inversion("Circle%d" % int(s + 1.0), q + Vector2(s * 7.5, 0.0), 5.5, 5.0, 1.5 + s, stilled)
	for k in 3:
		var a2 := deg_to_rad(90.0 + 120.0 * k)
		vein("Circle%d" % k, q + Vector2(cos(a2), sin(a2)) * 9.0, 5.0, 4.0, 1.3 * k, stilled)
	c.marker(LayoutEncounter.new(), "Ysolt", S(q.x, q.y + 2.0), DOWN, {
		"encounter_id": AREA_SCRIPT_CLASS.YSOLT, "enemies": E(["inverted_cantor"]), "count": 1, "rarity": 2,
		"unique_name": "Ysolt the Twice-Born", "extra_modifiers": 1, "defeat_flag": AREA_SCRIPT_CLASS.YSOLT_DEFEATED,
		"drop_quest_item": "ember_caul"})
	c.pack("ysolt_choir", S(q.x, q.y - 3.5), E(["rib_warden", "marrow_crawler", "ash_clot"]), 4, 2.5,
		{"min_magic": 1, "rare_chance": 0.0})
	c.light(cp + Vector3(0, 4.5, 0), 1.3, 12.0, FOLDLIGHT, false)
	c.occupy(cp, 5.0)


static func _near_angle(a: float, list: Array, tol: float) -> bool:
	for b in list:
		if absf(wrapf(a - float(b), -180.0, 180.0)) < tol:
			return true
	return false


# ----------------------------------------------------------------- the three vein clamps, each with its vein
func _clamps() -> void:
	c.begin("Clamps")
	var flags: Array = AREA_SCRIPT_CLASS.CLAMPS
	var names := ["north", "east", "west"]
	for k in CLAMP_AT.size():
		var at: Vector2 = CLAMP_AT[k]
		var to := circle()
		clamp_switch(at, to, flags[k], "Clamp the %s vein" % names[k],
			"The wheel grinds down onto the clamp. The vein under it shudders, slows and goes dark, and the dreaming round you thins.")
		var out := (at - to).normalized()
		vein("Clamp%d" % k, at - out * 5.0 + out.orthogonal() * 3.0, 5.0, 3.6, 1.2 * k, flags[k])
		c.prop("Heart_Obelisk", S(at.x + out.orthogonal().x * 3.2, at.y + out.orthogonal().y * 3.2),
			LayoutComposer.face(S(at.x, at.y), S(to.x, to.y)), 0.8)
		c.light(S(at.x, at.y) + Vector3(0, 3.0, 0), 0.8, 6.0, FOLDLIGHT, false)


# ----------------------------------------------------------------- inversions in their stone rings about the flat
func _folds() -> void:
	c.begin("Folds")
	inversion("NorthWest", Vector2(-30, 24), 6.0, 5.0, 0.0)
	inversion("NorthEast", Vector2(36, 24), 6.0, 5.5, 2.0)
	inversion("South", Vector2(4, -26), 6.0, 4.6, 1.0)


# ----------------------------------------------------------------- veins between the rings
func _veins() -> void:
	c.begin("Veins")
	vein("WestRoad", Vector2(-24, 2), 5.0, 4.0, 0.0)
	vein("EastRoad", Vector2(36, 0), 5.0, 4.4, 2.0)


# ----------------------------------------------------------------- east: the road on to the Heart Chamber (FP-14g)
func _east_road() -> void:
	c.begin("HeartRoad")
	var top := Vector2(EAST.x - 3.0, EAST.y)
	for s in [-1.0, 1.0]:
		c.prop("Heart_Vein_Pillar", S(top.x, top.y + s * 3.4), c.rng.randf() * 360.0, 0.8)
	c.point(LayoutPoint.Kind.SIGN, S(top.x - 1.5, top.y - 2.0), DOWN, {"label": "Look down the road",
		"text": "The road runs on east, downhill, and the stone of its walls grows warm and soft, like flesh over bone. Far ahead something beats, slow and enormous. At the end of the road two great ribs lean together over a seam of light: a gate that wants two things the deep has hidden."})
	c.spawn("from_heart_chamber", S(top.x - 4.5, top.y), LEFT)
	c.light(S(top.x, top.y) + Vector3(0, 2.6, 0), 1.0, 6.5, HEARTGLOW, false)
	c.occupy(S(top.x, top.y), 3.5)
	for t in 6:
		var q := Vector2(22.0, 1.0).lerp(top, float(t) / 5.0)
		c.occupy(S(q.x, q.y), 2.4)


# ----------------------------------------------------------------- north-east: the hidden ledge (S7) behind the cleft
func _ledge() -> void:
	c.begin("HiddenLedge")
	var chest_at: Vector2 = AREA_SCRIPT_CLASS.LEDGE_CHEST
	c.point(LayoutPoint.Kind.CHEST, S(chest_at.x, chest_at.y), DOWN)
	c.prop("Heart_Ember_Crystal", S(LEDGE.x + 4.0, LEDGE.y + 3.5), 0.0, 0.8)
	c.prop("Heart_Pod", S(LEDGE.x + 5.0, LEDGE.y - 3.5), 0.0, 0.7)
	c.light(S(LEDGE.x, LEDGE.y + 1.0) + Vector3(0, 2.0, 0), 0.9, 5.0, FOLDLIGHT, false)
	c.occupy(S(LEDGE.x, LEDGE.y), 3.0)


func _cleft() -> void:
	c.begin("Cleft")
	var across := S(1, 0)
	for x in [41.0, 47.0, 53.0]:
		c.prop("Heart_Wall", S(x, 36.5), rad_to_deg(atan2(-across.z, across.x)), 1.0, {"fade": true}, 0.0)
	var up := S(0, 1)
	for y in [39.5, 52.5]:
		c.prop("Heart_Wall", S(36.0, y), rad_to_deg(atan2(-up.z, up.x)), 1.0, {"fade": true}, 0.0)
	for y in [43.5, 48.5]:
		c.prop("Heart_Rock", S(36.0, y), c.rng.randf() * 360.0, 1.0, {}, 0.0)


# ----------------------------------------------------------------- dressing: pods, ember crystals, ash mounds, lone stones
func _dressing() -> void:
	c.begin("Dressing")
	for v in [Vector2(-40, -20), Vector2(20, -40), Vector2(48, -18), Vector2(-14, 40), Vector2(24, 40)]:
		c.prop("Heart_Pod", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.2))
		c.occupy(S(v.x, v.y), 1.6)
	for v in [Vector2(-42, 22), Vector2(46, 14), Vector2(-8, -42)]:
		c.prop("Heart_Ember_Crystal", S(v.x, v.y), c.rng.randf() * 360.0, 1.1)
		c.occupy(S(v.x, v.y), 1.5)
	for v in [Vector2(-34, -30), Vector2(26, -20), Vector2(-16, 26), Vector2(48, 40), Vector2(-50, 12), Vector2(14, 30)]:
		c.prop("Heart_Obelisk", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.0))
		c.occupy(S(v.x, v.y), 1.5)
	for v in [Vector2(-36, 8), Vector2(18, -28), Vector2(-20, -20), Vector2(30, 34), Vector2(-4, 34), Vector2(42, -6),
			Vector2(-28, 38)]:
		c.prop("Heart_Ash_Mound", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.3), {"none": true}, 0.0)
	c.prop("Heart_Fossil_Shell", S(-44, -30), 30.0, 1.0)
	c.prop("Heart_Rib", S(28, 46), 120.0, 1.1)


# ----------------------------------------------------------------- monsters (about fifty; Ysolt's choir above)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_flat", Vector2(-40, -6), ["marrow_crawler", "ashen_augur"], 5],
		["north_west_ring", Vector2(-22, 30), ["inverted_cantor", "marrow_crawler"], 4],
		["west_clamp", Vector2(-20, -30), ["rib_warden", "ash_clot"], 4],
		["south_ring", Vector2(12, -22), ["vein_hound", "ashen_augur"], 4],
		["east_clamp", Vector2(28, -28), ["rib_warden", "inverted_cantor", "marrow_crawler"], 5],
		["south_east", Vector2(46, -20), ["ash_clot", "vein_hound"], 4],
		["east_road", Vector2(44, 6), ["ashen_augur", "rib_warden"], 4],
		["north_east_ring", Vector2(30, 20), ["marrow_crawler", "inverted_cantor"], 4],
		["north_clamp", Vector2(10, 38), ["vein_hound", "ash_clot", "ashen_augur"], 5],
		["north_west", Vector2(-36, 36), ["marrow_crawler"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 2.6, {"rare_chance": 0.1})
	c.pack("ledge_guard", S(LEDGE.x - 2.0, LEDGE.y - 1.5), E(["inverted_cantor", "ash_clot"]), 3, 1.6,
		{"rare_chance": 0.3, "min_magic": 2})


# ----------------------------------------------------------------- ground: ash-veined stone, flagstones round the clamps
func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_ashvein", S(0, 0), Vector2(170, 160), DOWN)
	for v in [Vector2(-40, 20), Vector2(36, 30), Vector2(-20, -36), Vector2(40, -30), Vector2(0, 40)]:
		c.ground("heart_fossil", S(v.x, v.y), Vector2(c.rng.randf_range(12.0, 18.0), c.rng.randf_range(10.0, 16.0)),
			c.rng.randf() * 90.0, 1, 4.0)
	for at in CLAMP_AT:
		for k in 2:
			c.ground("heart_flagstone", S(at.x, at.y), Vector2(9.0, 9.0), DOWN + 45.0 * k, 2, 2.0)
	var q := circle()
	for k in 3:
		c.ground("heart_flagstone", S(q.x, q.y), Vector2(24.0, 24.0), DOWN + 30.0 * k, 2, 2.5)
	c.path("heart_flagstone", S(ENTRY.x, ENTRY.y), S(q.x - 15.0, q.y), 3.4, 3, 1.6)
	c.path("heart_flagstone", S(q.x + 15.0, q.y), S(EAST.x, EAST.y), 3.4, 3, 1.6)
