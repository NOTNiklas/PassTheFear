extends "res://tools/layout/heart_hollow.gd"
## FP-14g: the Heart Chamber (REGION_HEART_BENEATH §4.6), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- heart_chamber --fresh
##
## The hollow round the god's heart, level 35, about 68 × 104 m. Screen directions (north = up):
##   south     the entry: the road back up to the Unmade Shallows, the waypoint
##   approach  a way of warm, soft stone with two veins across it: two packs, a vigil stone (shrine)
##   north     the chamber: a ring of sinew-grown chamber wall (`Heart_Chamber_Wall`) 22 m round, the Heart Gate
##             (FP-14c HEART on Heart_Gate) in its southern neck, which parts only to the Ember Caul (`ember_caul`) and
##             the Marrow Seal (`marrow_seal`) together. The god's heart (`Heart_Core`) beats at the north rim, the
##             Hearthbound's broken clamps on the arteries round it. Kaerunis, Firstborn of the Ash (4 phases) waits in
##             the middle; engaging seals the gate; its defeat sets `kaerunis_defeated` and opens the way home to
##             Hearthdeep (and the FP-15/16 epilogue hook, scripts/world/heart_chamber.gd).

const SCENE := "res://scenes/world/heart_chamber.tscn"
const AREA_SCRIPT := "res://scripts/world/heart_chamber.gd"
const ROOT_NAME := "HeartChamber"
const SEED := 3535
const AREA_SCRIPT_CLASS := preload("res://scripts/world/heart_chamber.gd")

const AREA := Rect2(-34, -60, 68, 104)
const GATE_ITEM := "ember_caul,marrow_seal"
const DEFEAT_FLAG := "kaerunis_defeated"
## The entry road's mouth and the gate's neck (screen).
const MOUTH := Vector2(0, -56)
const NECK := Vector2(0, -6.6)
const NECK_HALF := 3.6
## The approach's walkable edge (screen), from the neck's east side round the south to its west side; the chamber's
## circle closes it (edge()).
const APPROACH_EAST := [Vector2(6, -10), Vector2(15, -15), Vector2(19, -26), Vector2(16, -38), Vector2(13, -50),
	Vector2(4, -56)]
const CHAMBER_STEP := 20.0


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	# the heart's hollow: darker, redder, the heart's own glow from the north
	look.merge({"background_color": Color(0.03, 0.008, 0.005), "fog_color": Color(0.12, 0.03, 0.02),
		"fog_density": 0.016, "ambient_color": Color(0.5, 0.28, 0.22), "sun_energy": 0.62}, true)
	look.merge(screen_bounds(AREA, 24.0))
	c.look(look)
	_entry()
	_approach()
	_gate()
	_chamber()
	opening(MOUTH, 3.6)
	var e := edge()
	cavern(e[0], e[1])
	exit_niche(MOUTH, Vector2(0, -1))
	beyond([Vector2(-30, -50), Vector2(30, -46), Vector2(-32, -20), Vector2(32, -16), Vector2(-34, 22), Vector2(34, 26),
		Vector2(-22, 44), Vector2(22, 46), Vector2(0, 48), Vector2(-28, 4), Vector2(28, 2)])
	_ground()


func chamber() -> Vector2:
	return AREA_SCRIPT_CLASS.CHAMBER


func cr() -> float:
	return AREA_SCRIPT_CLASS.CHAMBER_R


func H(deg: float, r: float) -> Vector3:
	return P(deg, r, chamber())


## The walkable edge: the approach (east side, south, west side), the neck, and the chamber's circle from 290° round
## the north to 250°. Returns [points, {edge index: piece}]: the circle's chords are chamber wall.
func edge() -> Array:
	var ring: Array = []
	# east side, north to south
	ring.append(Vector2(NECK.x + NECK_HALF, NECK.y))
	for v in APPROACH_EAST:
		ring.append(v)
	# west side, south to north
	for i in range(APPROACH_EAST.size() - 1, -1, -1):
		var w: Vector2 = APPROACH_EAST[i]
		ring.append(Vector2(-w.x, w.y))
	ring.append(Vector2(NECK.x - NECK_HALF, NECK.y))
	# the chamber, from 250° back round the north to 290°
	var pieces := {}
	var first := ring.size()
	var a := 250.0
	while a >= 290.0 - 360.0 - 0.01:
		var r := deg_to_rad(a)
		ring.append(chamber() + Vector2(cos(r), sin(r)) * cr())
		a -= CHAMBER_STEP
	for i in range(first, ring.size() - 1):
		pieces[i] = "Heart_Chamber_Wall"
	return [ring, pieces]


# ----------------------------------------------------------------- south: the road back up to the Unmade Shallows
func _entry() -> void:
	c.begin("Entry")
	var e: Vector2 = AREA_SCRIPT_CLASS.ENTRY
	c.spawn("default", S(e.x, e.y - 2.0), UP)
	c.spawn("from_shallows", S(e.x, e.y - 2.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(MOUTH.x, MOUTH.y - 2.5), DOWN, {"target_area": "unmade_shallows",
		"target_spawn": "from_heart_chamber", "label": "The Unmade Shallows (the road up)", "model": "none"})
	c.light(S(MOUTH.x, MOUTH.y + 1.0) + Vector3(0, 2.4, 0), 1.0, 6.5, HEARTGLOW, false)
	c.occupy(S(e.x, e.y - 4.0), 3.5)
	var wp := S(e.x - 6.0, e.y + 3.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(e.x, e.y + 10.0)))
	c.occupy(wp, 3.0)
	for s in [-1.0, 1.0]:
		c.prop("Heart_Vein_Pillar", S(e.x + s * 6.5, e.y - 5.0), c.rng.randf() * 360.0, 0.9)
		c.occupy(S(e.x + s * 6.5, e.y - 5.0), 1.6)
	vein("EntryRoad", Vector2(0, -36), 5.0, 4.0, 0.0)


# ----------------------------------------------------------------- the approach: two packs, the vigil stone
func _approach() -> void:
	c.begin("Approach")
	var a: Vector2 = AREA_SCRIPT_CLASS.APPROACH
	var sh := S(a.x - 9.0, a.y - 3.0)
	c.point(LayoutPoint.Kind.SHRINE, sh, RIGHT, {"model": "Heart_Obelisk"})
	c.occupy(sh, 2.8)
	c.point(LayoutPoint.Kind.SIGN, S(a.x + 9.5, a.y - 6.0), LEFT, {"label": "Read the last Hearthbound marker",
		"text": "HERE WE SANG. HERE WE CLAMPED THE VEINS. HERE WE KEPT IT ASLEEP. – The order's mark, gilt worn to bone. Under it, in Yselde's hand: the gate wants the caul that hid a face and the seal the Ribkeeper kept. Bring both. And when it opens, do not sing."})
	c.occupy(S(a.x + 9.5, a.y - 6.0), 1.4)
	c.pack("approach_west", S(a.x - 7.0, a.y + 4.0), E(["rib_warden", "inverted_cantor", "ashen_augur"]), 6, 2.6,
		{"rare_chance": 0.2, "min_magic": 1})
	c.pack("approach_east", S(a.x + 7.0, a.y + 2.0), E(["vein_hound", "ash_clot", "marrow_crawler"]), 6, 2.6,
		{"rare_chance": 0.2, "min_magic": 1})
	vein("Approach", Vector2(a.x + 1.0, a.y + 10.0), 5.0, 4.4, 2.0)
	for v in [Vector2(-12, -34), Vector2(12, -28), Vector2(-12, -14)]:
		c.prop("Heart_Pod", S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.1))
		c.occupy(S(v.x, v.y), 2.0)
	for v in [Vector2(10, -44), Vector2(-9, -42), Vector2(8, -16)]:
		c.prop("Heart_Ash_Mound", S(v.x, v.y), c.rng.randf() * 360.0, 1.0, {"none": true}, 0.0)
	c.prop("Heart_Ember_Crystal", S(a.x + 12.5, a.y + 4.0), 20.0, 1.0)
	c.light(S(a.x + 12.5, a.y + 4.0) + Vector3(0, 1.8, 0), 1.0, 7.0, HEARTGLOW, false)
	c.light(S(a.x, a.y) + Vector3(0, 3.5, 0), 1.0, 10.0, HEARTGLOW, false)


# ----------------------------------------------------------------- the Heart Gate in the chamber's neck
func _gate() -> void:
	c.begin("Gate")
	var gate := S(NECK.x, NECK.y)
	var gyaw := LayoutComposer.face(gate, S(chamber().x, chamber().y)) + 180.0
	c.door(LayoutDoor.Model.HEART, gate, gyaw, E([]),
		"The Heart Gate. Its membrane hangs taut and dark between the ribs, and it beats against your hand. In the arch two hollows: one shaped like a face, one round as a seal. The Ember Caul and the Marrow Seal. Both.",
		"The Caul settles over one hollow, the Seal turns in the other. The membrane shudders, draws up into the arch, and the Heart Gate stands open.",
		GATE_ITEM)
	c.occupy(gate, 4.5)


# ----------------------------------------------------------------- north: the chamber, the heart, Kaerunis
func _chamber() -> void:
	c.begin("Chamber")
	var h := chamber()
	var ctr := S(h.x, h.y)
	# the god's heart at the north rim, its arteries rooting it into the floor
	var heart := H(90.0, cr() - 4.5)
	c.prop("Heart_Core", heart, DOWN, 1.4)
	c.occupy(heart, 4.0)
	c.light(heart + Vector3(0, 4.5, 0), 2.0, 16.0, HEARTGLOW, false)
	# the Hearthbound's last clamps on the arteries round it, long since burst; vein pillars beside the neck
	for a in [40.0, 140.0]:
		var p := H(a, cr() - 3.0)
		c.prop("Heart_Vein_Clamp", p, LayoutComposer.face(p, ctr), 1.1)
		c.occupy(p, 1.8)
	for a in [0.0, 180.0]:
		var p2 := H(a, cr() - 3.2)
		c.prop("Heart_Vein_Pillar", p2, c.rng.randf() * 360.0, 1.2)
		c.occupy(p2, 1.8)
	for a in [215.0, 325.0]:
		var p3 := H(a, cr() - 3.0)
		c.prop("Heart_Obelisk", p3, LayoutComposer.face(p3, ctr), 1.0)
		c.occupy(p3, 1.6)
	c.light(ctr + Vector3(0, 7.0, 0), 1.6, 22.0, HEARTGLOW, false)
	var boss := c.marker(LayoutBoss.new(), "Boss_Kaerunis", S(h.x, h.y + 2.0), DOWN, {
		"enemy_id": "kaerunis", "level_bonus": 1, "seal_point": S(NECK.x, NECK.y), "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "hearthdeep", "return_spawn": "default", "return_label": "Return to Hearthdeep",
		"return_point": S(h.x - 6.0, h.y - 9.0), "defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, cr() - 1.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_ashvein", S(0, -8), Vector2(130, 150), DOWN)
	var h := chamber()
	for k in 3:
		c.ground("heart_fossil", S(h.x, h.y), Vector2(32.0, 32.0), DOWN + 30.0 * k, 1, 2.5)
	for k in 3:
		c.ground("heart_flagstone", S(h.x, h.y + 2.0), Vector2(9.0, 9.0), DOWN + 30.0 * k, 2, 2.0)
	c.path("heart_flagstone", S(MOUTH.x, MOUTH.y), S(NECK.x, NECK.y), 4.0, 2, 1.6)
	var a: Vector2 = AREA_SCRIPT_CLASS.APPROACH
	c.ground("heart_fossil", S(a.x, a.y), Vector2(20.0, 22.0), DOWN, 1, 4.0)
