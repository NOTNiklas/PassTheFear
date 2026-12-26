extends "res://tools/layout/heart_hollow.gd"
## FP-14d: Hearthdeep, the hub of Region VII (REGION_HEART_BENEATH §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- hearthdeep --fresh
##
## A hollow of primeval stone about 44 m across under the world. Screen directions (north = up):
##   centre      the vigil altar (the shrine) on warm flagstones in a ring of six Hearthbound standing stones; Keeper
##               Yselde beside it; the waypoint south-west of it
##   north-east  the Root Stair climbing back up to Meridian Watch
##   north-west  Brannoch's bench among fossil bones (the smithy)
##   west        Old Tamsin's caravan (the trader), come down the stair
##   south-east  the stash among the order's chests
##   south       a passage through fossil ribs, down to the Ribwall Descent
## Strata cliffs close the hollow all round; fossil bones serve as benches.

const SCENE := "res://scenes/world/hearthdeep.tscn"
const AREA_SCRIPT := "res://scripts/world/hearthdeep.gd"
const ROOT_NAME := "Hearthdeep"
const SEED := 3101

const AREA := Rect2(-30, -32, 60, 62)
const ALTAR := Vector2(0, 2)
const STAIR := Vector2(15.5, 17.0)
const DOWN_ROAD := Vector2(0, -24.5)
## The walkable edge of the hollow (screen), counter-clockwise from the south road.
const EDGE := [Vector2(4, -20), Vector2(14, -16), Vector2(21, -6), Vector2(22, 6), Vector2(20, 15), Vector2(16, 21.5),
	Vector2(8, 22), Vector2(-4, 21), Vector2(-15, 16), Vector2(-21, 7), Vector2(-22, -5), Vector2(-16, -15),
	Vector2(-4, -20)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := HEARTDEEP.duplicate()
	# the vigil: a little warmer and brighter round the altar than the hollows below
	look.merge({"ambient_energy": 0.5, "fog_density": 0.011}, true)
	look.merge(screen_bounds(AREA, 24.0))
	c.look(look)
	_altar()
	_root_stair()
	_down_road()
	_bench()
	_trader()
	_stash()
	_dressing()
	opening(Vector2(0, -21.0), 3.4)
	cavern(EDGE)
	exit_niche(Vector2(0, -20.0), Vector2(0, -1), 3.4, 6.5)
	beyond([Vector2(-30, 26), Vector2(28, -24), Vector2(-30, -24), Vector2(30, 22), Vector2(2, 31), Vector2(-14, -30),
		Vector2(14, -30), Vector2(-32, 2), Vector2(33, 0), Vector2(24, 30)])
	_ground()


# ----------------------------------------------------------------- centre: the vigil altar (the shrine), Yselde, the waypoint
func _altar() -> void:
	c.begin("Vigil")
	var a := S(ALTAR.x, ALTAR.y)
	c.point(LayoutPoint.Kind.SHRINE, a, DOWN, {"model": "Heart_Altar"})
	c.occupy(a, 2.5)
	for k in 6:
		var p := P(30.0 + 60.0 * k, 7.5, ALTAR)
		c.prop("Heart_Obelisk", p, LayoutComposer.face(p, a), 0.85)
		c.occupy(p, 1.6)
	var ys := S(ALTAR.x + 3.0, ALTAR.y - 1.8)
	c.npc("yselde", ys, LayoutComposer.face(ys, S(0, -10)))
	var wp := S(-5.0, -9.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, a))
	c.occupy(wp, 3.0)
	c.spawn("default", S(-2.0, -12.5), UP)
	c.point(LayoutPoint.Kind.SIGN, S(ALTAR.x - 3.2, ALTAR.y - 2.6), DOWN, {"label": "Read the vigil stone",
		"text": "KEEP THE FIRE. SING THE VERSES. DO NOT WAKE WHAT SLEEPS. Below it, cut later and less evenly: and if it wakes, keep it company."})
	for k in 3:  # fossil bones as benches round the altar
		var p := P(200.0 + 55.0 * k, 11.5, ALTAR)
		c.prop("Heart_Spine", p, LayoutComposer.face(p, a) + 90.0, 0.5)


# ----------------------------------------------------------------- north-east: the Root Stair back up to Meridian Watch
func _root_stair() -> void:
	c.begin("RootStair")
	var st := S(STAIR.x + 0.8, STAIR.y + 1.6)
	var inward := S(ALTAR.x, ALTAR.y)
	c.prop("Heart_Stairs", st, LayoutComposer.face(inward, st), 1.2)
	var foot := S(STAIR.x - 0.8, STAIR.y - 0.6)
	c.point(LayoutPoint.Kind.PORTAL, foot, LayoutComposer.face(inward, foot), {"target_area": "meridian_watch",
		"target_spawn": "from_hearthdeep", "label": "Meridian Watch (the Root Stair)", "model": "none"})
	c.spawn("from_meridian", S(STAIR.x - 4.0, STAIR.y - 4.0), LayoutComposer.face(foot, inward))
	for s in [-1.0, 1.0]:
		var q: Vector2 = STAIR + Vector2(1, -1).normalized() * s * 3.4 + Vector2(0, 1.2)
		c.prop("Heart_Vein_Pillar", S(q.x, q.y), c.rng.randf() * 360.0, 0.7)
	c.light(st + Vector3(0, 2.6, 0), 1.2, 7.0, HEARTGLOW, false)
	c.occupy(foot, 3.5)


# ----------------------------------------------------------------- south: the rib passage down to the Ribwall Descent
func _down_road() -> void:
	c.begin("DescentRoad")
	rib_passage(Vector2(0, -16.5), Vector2(0, -23.5), 2)
	c.point(LayoutPoint.Kind.PORTAL, S(DOWN_ROAD.x, DOWN_ROAD.y), DOWN, {"target_area": "ribwall_descent",
		"target_spawn": "from_hearthdeep", "label": "The Ribwall Descent", "model": "none"})
	c.spawn("from_descent", S(0, -14.0), UP)
	c.light(S(0, -20.0) + Vector3(0, 2.4, 0), 1.0, 6.5, HEARTGLOW, false)
	c.prop("Village_Signpost", S(3.2, -15.0), DOWN + 20.0, 0.85)


# ----------------------------------------------------------------- north-west: Brannoch's bench (the smithy)
func _bench() -> void:
	c.begin("Bench")
	var pos := S(-11.5, 10.0)
	var yaw := LayoutComposer.face(pos, S(ALTAR.x, ALTAR.y))
	c.point(LayoutPoint.Kind.SMITHY, pos, yaw)
	c.npc("brannoch", LayoutComposer.at(pos, yaw, Vector3(-2.2, 0, 1.2)), yaw + 20.0)
	c.prop("Heart_Spine", LayoutComposer.at(pos, yaw, Vector3(0.4, 0, -2.6)), yaw + 90.0, 0.6)
	c.prop("Heart_Rib", LayoutComposer.at(pos, yaw, Vector3(3.4, 0, -2.0)), yaw - 60.0, 0.8)
	c.prop("Heart_Fossil_Shell", LayoutComposer.at(pos, yaw, Vector3(-3.8, 0, -1.8)), yaw + 30.0, 0.7)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0, 1.6, 0.6)), 1.6, 6.5, WARM)
	c.occupy(pos, 3.5)


# ----------------------------------------------------------------- west: Old Tamsin's caravan
func _trader() -> void:
	c.begin("Trader")
	var pos := S(-15.0, -5.0)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.2, 5.5, LANTERN, false)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-2.6, 0, -1.6)), 40.0)
	c.occupy(pos, 3.6)


# ----------------------------------------------------------------- south-east: the stash among the order's chests
func _stash() -> void:
	c.begin("Stash")
	var st := S(11.0, -9.0)
	c.point(LayoutPoint.Kind.STASH, st, LayoutComposer.face(st, S(ALTAR.x, ALTAR.y)))
	for v in [Vector2(13.5, -11.0), Vector2(14.2, -8.6), Vector2(9.0, -12.5)]:
		c.prop(["Village_Crate", "Village_Barrel"][c.rng.randi() % 2], S(v.x, v.y), c.rng.randf() * 360.0)
	c.prop("Heart_Rib", S(16.0, -3.0), RIGHT + 30.0, 0.9)
	c.occupy(st, 2.0)


# ----------------------------------------------------------------- dressing: the god's body in the walls, ember crystals
func _dressing() -> void:
	c.begin("Dressing")
	for v in [Vector2(-18.0, -1.0), Vector2(18.5, 6.0), Vector2(2.0, 19.0), Vector2(-9.0, -17.0)]:
		c.prop("Heart_Vein_Pillar", S(v.x, v.y), c.rng.randf() * 360.0, 0.9)
		c.occupy(S(v.x, v.y), 1.6)
	for v in [Vector2(-6.0, 17.5), Vector2(17.5, -10.0)]:
		c.prop("Heart_Ember_Crystal", S(v.x, v.y), c.rng.randf() * 360.0, 1.0)
		c.light(S(v.x, v.y) + Vector3(0, 1.6, 0), 0.9, 5.0, HEARTGLOW, false)
		c.occupy(S(v.x, v.y), 1.5)
	c.prop("Heart_Skull", S(-15.5, 15.0), LayoutComposer.face(S(-15.5, 15.0), S(0, 0)), 0.7)
	c.prop("Heart_Fossil_Shell", S(8.5, 18.5), DOWN + 10.0, 0.8)
	for v in [Vector2(6.0, -16.0), Vector2(-12.0, 3.0), Vector2(13.0, 11.0)]:
		c.prop("Heart_Ash_Mound", S(v.x, v.y), c.rng.randf() * 360.0, 0.8, {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: fossil stone, ash-veins, the vigil's flagstones
func _ground() -> void:
	c.begin("Ground")
	c.ground("heart_fossil", S(0, 0), Vector2(110, 110), DOWN)
	for v in [Vector2(-14, 12), Vector2(14, -14), Vector2(16, 12), Vector2(-14, -12)]:
		c.ground("heart_ashvein", S(v.x, v.y), Vector2(14.0, 12.0), c.rng.randf() * 90.0, 1, 3.5)
	for k in 3:
		c.ground("heart_flagstone", S(ALTAR.x, ALTAR.y), Vector2(19.0, 19.0), DOWN + 30.0 * k, 2, 2.5)
	var a := S(ALTAR.x, ALTAR.y)
	for t in [S(-11.5, 10.0), S(-12.5, -5.0), S(11.0, -9.0), S(STAIR.x - 0.8, STAIR.y - 0.6), S(0, -22.0)]:
		c.path("heart_flagstone", a, t, 3.2, 3, 1.0)
