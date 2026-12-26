extends "res://tools/layout/rift_isles.gd"
## FP-13d: Meridian Watch, the hub of Region VI (REGION_THE_RIFT §4.1), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- meridian_watch --fresh
##
## The last solid cliff of the Meridian spur, about 40 m across, and the first drifting island chained to it.
## Screen directions (north = up):
##   centre      the Wayfinders' beacon (the shrine) on the camp's flagstones, a campfire, the waypoint south of it
##   west        Corwen's forge (the smithy)
##   south-west  the lamplit road back to Lampwick Gate through a cut in the cliff wall; Old Tamsin's caravan
##   south-east  the stash among the Wayfinders' crates
##   north       tents, chain winches (small anchors) on the rim
##   north-east  the great iron anchor at the head of the anchor bridge, Wayfinder Sabeth; across the bridge the
##               first drifting island and the way on to the Shattered Approach
##   south       FP-14d: at the foot of the cliff wall on the south lobe, the Root Stair down to Hearthdeep (Region VII),
##               still being built until the Void Architect falls (composed last, so the rest keeps its placements)
## The cliff wall closes the camp's south-west; everywhere else the rock ends in the starless deep.

const SCENE := "res://scenes/world/meridian_watch.tscn"
const AREA_SCRIPT := "res://scripts/world/meridian_watch.gd"
const ROOT_NAME := "MeridianWatch"
const SEED := 2601

const AREA := Rect2(-32, -32, 64, 64)
const CAMP := Vector2(0, -2)
const CAMP_R := 19.0
const WEST := Vector2(-14, -10)
const SOUTH := Vector2(6, -18)
## The first drifting island, 7 m of void beyond the camp's north-east rim.
const FIRST := Vector2(23.3, 21.3)
const FIRST_R := 7.0
const BEACON := Vector2(0, 2)
## The road to Lampwick Gate leaves the west lobe to the south-west.
const ROAD_A := Vector2(-19.5, -15.5)
const ROAD_B := Vector2(-25.5, -21.5)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := RIFT.duplicate()
	# the camp: a little warmer and brighter round the beacon than the islands beyond
	look.merge({"ambient_energy": 0.48, "fog_density": 0.01}, true)
	look.merge(screen_bounds(AREA, 30.0))
	c.look(look)
	_isles()
	_beacon()
	_bridge_head()
	_first_isle()
	_forge()
	_trader()
	_stash()
	_road()
	_tents()
	build_rims()
	_outside()
	_ground()
	_root_stair()


# ----------------------------------------------------------------- the cliff top (three lobes) and the first island
func _isles() -> void:
	c.begin("Isles")
	var camp := isle(CAMP, CAMP_R)
	var west := isle(WEST, 10.0)
	var south := isle(SOUTH, 9.0)
	isle(FIRST, FIRST_R)
	for i in [camp, west, south]:
		cliff(i, 168.0, 300.0)


# ----------------------------------------------------------------- centre: the Wayfinders' beacon (the shrine) and the waypoint
func _beacon() -> void:
	c.begin("Beacon")
	var b := S(BEACON.x, BEACON.y)
	c.point(LayoutPoint.Kind.SHRINE, b, DOWN, {"model": "Rift_Beacon"})
	c.occupy(b, 3.0)
	campfire(S(-7.0, 4.0), 3, 0.9)
	var wp := S(-2.0, -9.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, b))
	c.occupy(wp, 3.0)
	c.spawn("default", S(-4.0, -12.0), UP)
	c.point(LayoutPoint.Kind.SIGN, S(3.2, -1.0), DOWN, {"label": "Read the Wayfinders' slate",
		"text": "CROSSINGS THIS WATCH: 3 OUT, 2 BACK. Under it, in another hand: the third is not lost, she is just further. Under that, in Sabeth's: anchor before you trust a stair."})


# ----------------------------------------------------------------- north-east: the great anchor, Sabeth, the anchor bridge
func _bridge_head() -> void:
	c.begin("BridgeHead")
	var head := rim_towards(0, FIRST, 4.5)
	c.prop("Rift_Anchor", S(head.x - 4.0, head.y + 1.0), DOWN + 20.0, 1.5)
	c.occupy(S(head.x - 4.0, head.y + 1.0), 3.0)
	c.light(S(head.x - 4.0, head.y + 1.0) + Vector3(0, 3.0, 0), 1.4, 7.0, RIFTBLUE, false)
	var sab := S(head.x + 0.5, head.y - 3.0)
	c.npc("sabeth", sab, LayoutComposer.face(sab, S(CAMP.x, CAMP.y)))
	c.prop("Rift_Beacon", S(head.x + 3.2, head.y - 2.0), 0.0, 0.8)
	bridge(0, 3)
	c.spawn("from_first_isle", S(head.x - 1.0, head.y - 1.0), DOWN)


# ----------------------------------------------------------------- the first drifting island and the way on
func _first_isle() -> void:
	c.begin("FirstIsle")
	var far := FIRST + Vector2(1, 1).normalized() * 3.8
	var fp := S(far.x, far.y)
	c.prop("Rift_Arch_Impossible", fp, LayoutComposer.face(fp, S(FIRST.x, FIRST.y)) + 180.0, 1.0)
	c.point(LayoutPoint.Kind.PORTAL, fp, LayoutComposer.face(fp, S(FIRST.x, FIRST.y)), {"target_area": "shattered_approach",
		"target_spawn": "from_watch", "label": "The Shattered Approach", "model": "none"})
	c.spawn("from_approach", S(FIRST.x - 2.0, FIRST.y - 2.0), DOWN)
	c.light(fp + Vector3(0, 3.5, 0), 1.3, 7.0, VOIDLIGHT, false)
	for s in [-1.0, 1.0]:
		var q: Vector2 = FIRST + Vector2(1, -1).normalized() * s * 4.4
		c.prop("Rift_Crystal_Cluster", S(q.x, q.y), c.rng.randf() * 360.0, 0.8)
	c.occupy(S(FIRST.x, FIRST.y), 4.0)


# ----------------------------------------------------------------- west: Corwen's forge (the smithy)
func _forge() -> void:
	c.begin("Forge")
	var pos := S(-13.5, 1.0)
	var yaw := 0.0
	c.prop("Village_Smithy", pos, yaw)
	c.point(LayoutPoint.Kind.SMITHY, LayoutComposer.at(pos, yaw, Vector3(0.25, 0, 2.75)), yaw, {"model": "none"})
	c.light(LayoutComposer.at(pos, yaw, Vector3(1.45, 1.25, -1.0)), 2.0, 7.0)
	c.npc("corwen", LayoutComposer.at(pos, yaw, Vector3(-2.2, 0, 2.6)), yaw + 30.0)
	c.prop("Rift_Anchor", LayoutComposer.at(pos, yaw, Vector3(-4.6, 0, 0.4)), 10.0, 0.7)
	c.prop("Village_Barrel", LayoutComposer.at(pos, yaw, Vector3(4.0, 0, 1.2)), 20.0)
	c.occupy(pos, 4.8)


# ----------------------------------------------------------------- south-west: Old Tamsin's caravan
func _trader() -> void:
	c.begin("Trader")
	var pos := S(-8.5, -15.5)
	var yaw := DOWN
	c.prop("Village_Wagon_Trader", pos, yaw)
	c.point(LayoutPoint.Kind.TRADER, LayoutComposer.at(pos, yaw, Vector3(2.5, 0, 0.0)), yaw + 90.0, {"model": "none"})
	c.npc("tamsin", LayoutComposer.at(pos, yaw, Vector3(1.75, 0, 1.95)), yaw + 70.0)
	c.light(LayoutComposer.at(pos, yaw, Vector3(0.95, 1.9, 1.45)), 1.2, 5.5, LANTERN, false)
	c.prop("Village_Sacks", LayoutComposer.at(pos, yaw, Vector3(-2.6, 0, -1.6)), 40.0)
	c.occupy(pos, 3.6)


# ----------------------------------------------------------------- south-east: the stash among the Wayfinders' crates
func _stash() -> void:
	c.begin("Stash")
	var st := S(9.0, -11.0)
	c.point(LayoutPoint.Kind.STASH, st, LayoutComposer.face(st, S(BEACON.x, BEACON.y)))
	for v in [Vector2(11.5, -13.0), Vector2(12.4, -11.2), Vector2(7.0, -14.0)]:
		c.prop(["Village_Crate", "Village_Barrel"][c.rng.randi() % 2], S(v.x, v.y), c.rng.randf() * 360.0)
	c.prop("Village_Cart", S(13.0, -16.5), LEFT + 15.0)
	c.occupy(st, 2.0)


# ----------------------------------------------------------------- south-west: the lamplit road to Lampwick Gate
func _road() -> void:
	c.begin("LampwickRoad")
	road(ROAD_A, ROAD_B, 2.6)
	var end := ROAD_B
	c.point(LayoutPoint.Kind.PORTAL, S(end.x, end.y), LayoutComposer.face(S(end.x, end.y), S(WEST.x, WEST.y)) + 180.0,
		{"target_area": "lampwick", "target_spawn": "from_meridian", "label": "Lampwick Gate (the lamplit road)", "model": "none"})
	c.spawn("from_lampwick", S(-16.0, -12.0), RIGHT - 45.0)
	var lp := S(ROAD_A.x + 1.6, ROAD_A.y - 2.2)
	c.prop("Echo_Street_Lamp", lp, LayoutComposer.face(lp, S(ROAD_A.x, ROAD_A.y)) - 90.0, 0.9)
	c.light(lp + Vector3(0, 2.9, 0), 1.0, 6.0, AreaBase.ECHO_LAMP_WARM, true)
	c.prop("Village_Signpost", S(ROAD_A.x + 2.6, ROAD_A.y + 2.2), DOWN + 20.0, 0.9)
	c.occupy(S(ROAD_A.x, ROAD_A.y), 3.0)


# ----------------------------------------------------------------- north: tents and chain winches
func _tents() -> void:
	c.begin("Tents")
	c.prop("Village_Tent_Command", S(-6.0, 11.0), LayoutComposer.face(S(-6.0, 11.0), S(BEACON.x, BEACON.y)))
	c.occupy(S(-6.0, 11.0), 3.5)
	for v in [Vector2(2.5, 12.5), Vector2(-13.0, 9.5)]:
		var p := S(v.x, v.y)
		c.prop("Village_Tent", p, LayoutComposer.face(p, S(BEACON.x, BEACON.y)))
		c.occupy(p, 2.5)
	# chain winches: small anchors staked along the rim, holding the cliff down
	for a in [100.0, 20.0, -20.0]:
		var q := CAMP + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * (CAMP_R - 2.2)
		c.prop("Rift_Anchor", S(q.x, q.y), c.rng.randf() * 360.0, 0.6)
		c.occupy(S(q.x, q.y), 1.6)
	c.prop("Village_Woodpile", S(-9.0, 14.0), 30.0)
	c.prop("Rift_Crystal_Spire", S(15.5, -2.0), 0.0, 0.9)
	c.light(S(15.5, -2.0) + Vector3(0, 2.5, 0), 0.9, 6.0, RIFTBLUE, false)
	c.prop("Rift_Column_Ruin", S(-1.0, 15.5), 40.0, 1.0)


# ----------------------------------------------------------------- beyond the cliff: the drifting deep (no colliders)
func _outside() -> void:
	c.begin("Outside")
	drifting([Vector2(31, -8), Vector2(-22, 27), Vector2(8, 30), Vector2(35, 8), Vector2(-31, 12), Vector2(26, -26),
		Vector2(38, 30), Vector2(-4, 40)])
	c.prop("Rift_Spire_Alien", S(40, 40), 0.0, 1.8, {"none": true}, 0.0)
	c.prop("Rift_Spire_Alien", S(-34, 34), 0.0, 1.4, {"none": true}, 0.0)
	# the mountain beyond the cliff wall
	for v in [Vector2(-30, -6), Vector2(-26, -30), Vector2(-6, -34), Vector2(16, -32)]:
		c.prop("Rift_Wall", S(v.x, v.y), LayoutComposer.face(S(v.x, v.y), Vector3.ZERO), 1.4, {"none": true}, 0.0)


# ----------------------------------------------------------------- ground: the abyss, void rock, the camp's flagstones
func _ground() -> void:
	c.begin("Ground")
	c.ground("rift_abyss", S(0, 0), Vector2(140, 140), DOWN)
	for k in 3:
		c.ground("rift_flagstone", S(1.0, 0.0), Vector2(22.0, 22.0), DOWN + 30.0 * k, 2, 2.5)
	var b := S(BEACON.x, BEACON.y)
	for t in [S(-13.5, -2.0), S(-8.5, -12.0), S(9.0, -11.0), S(11.0, 8.5), S(-17.0, -13.0)]:
		c.path("rift_flagstone", b, t, 3.2, 3, 1.0)
	c.path("rift_crystal", S(ROAD_A.x + 2.0, ROAD_A.y + 2.0), S(ROAD_B.x, ROAD_B.y), 4.5, 3, 1.2)


# ----------------------------------------------------------------- south: the Root Stair down to Hearthdeep (FP-14d)
func _root_stair() -> void:
	c.begin("RootStair")
	var top := Vector2(4.6, -24.2)
	var inward := S(SOUTH.x, SOUTH.y)
	var st := S(top.x, top.y)
	c.prop("Heart_Stairs", st, LayoutComposer.face(inward, st), 1.1)
	for s in [-1.0, 1.0]:
		c.prop("Heart_Vein_Pillar", S(top.x + s * 2.9, top.y + 0.6), c.rng.randf() * 360.0, 0.55)
	var foot := S(top.x - 0.2, top.y + 2.6)
	c.point(LayoutPoint.Kind.PORTAL, foot, LayoutComposer.face(inward, foot), {"target_area": "hearthdeep",
		"target_spawn": "from_meridian", "label": "Hearthdeep (the Root Stair)", "model": "none",
		"requires_flag": "void_architect_defeated", "locked_text": "The stair down is still being built."})
	c.light(st + Vector3(0, 2.2, 0), 1.1, 6.0, HEARTGLOW, false)
	c.spawn("from_hearthdeep", S(top.x - 1.0, top.y + 6.0), LayoutComposer.face(foot, inward))
