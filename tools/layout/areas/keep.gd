extends RegionComposition
## VS-01g: The Ashen Keep (REGION_ASHMARK §3.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- keep --fresh
##
## The heart of the old fortress, level 6. Screen directions (north = up), the player comes in from the
## ramparts' inner gate at the bottom:
##   gate court     the way back to the ramparts, the waypoint, a chest
##   approach hall  a pillared hall with braziers and banners, two packs of the King's guard
##   throne hall    the Ash King (3 phases) before his throne, flanked by his statues; the hall seals
##                  behind the player. Defeat: ash_king_defeated, a portal home to Ashfall Camp.

const SCENE := "res://scenes/world/keep.tscn"
const AREA_SCRIPT := "res://scripts/world/keep.gd"
const ROOT_NAME := "Keep"
const SEED := 8803

const AREA := Rect2(-21, -11, 42, 86)
const COURT := [Vector2(0, 0), Vector2(22, 16)]
const HALL := [Vector2(0, 24), Vector2(16, 32)]
const THRONE := [Vector2(0, 56), Vector2(36, 32)]
const EMBER := Color(1.0, 0.5, 0.2)
const BOSS_AT := Vector2(0, 57)


func compose(comp: LayoutComposer) -> void:
	c = comp
	c.look({
		"background_color": Color(0.02, 0.012, 0.01), "fog_color": Color(0.16, 0.08, 0.05), "fog_density": 0.022,
		"ambient_color": Color(0.42, 0.34, 0.32), "ambient_energy": 0.36, "sun_color": Color(1.0, 0.6, 0.38),
		"sun_energy": 0.28, "sun_rotation": Vector3(-58, 30, 0),
	})
	c.look(screen_bounds(AREA, 8.0))
	_walls()
	_court()
	_hall()
	_throne_hall()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


## The four inner faces of a room rectangle (screen): [x0, x1, y0, y1].
static func edges(r: Array) -> Array:
	var cen: Vector2 = r[0]
	var half: Vector2 = r[1] * 0.5
	return [cen.x - half.x, cen.x + half.x, cen.y - half.y, cen.y + half.y]


func _walls() -> void:
	c.begin("Walls")
	var w := 1.8  # half a Fort_Wall's depth: inner faces sit on the room edges
	# gate court: south wall with the entrance gatehouse, side walls, north wall with the hall gate
	var e: Array = edges(COURT)
	fort_wall(Vector2(e[0], e[2] - w), Vector2(-7.4, e[2] - w), DOWN)
	fort_wall(Vector2(7.4, e[2] - w), Vector2(e[1], e[2] - w), DOWN)
	c.prop("Fort_Gatehouse", S(0.0, e[2] - w), DOWN, 1.0, {"fade": true})
	fort_wall(Vector2(e[0] - w, e[2]), Vector2(e[0] - w, e[3]), RIGHT)
	fort_wall(Vector2(e[1] + w, e[2]), Vector2(e[1] + w, e[3]), LEFT)
	fort_wall(Vector2(e[0], e[3] + w), Vector2(-7.4, e[3] + w), DOWN)
	fort_wall(Vector2(7.4, e[3] + w), Vector2(e[1], e[3] + w), DOWN)
	c.prop("Fort_Gatehouse", S(0.0, e[3] + w), DOWN, 1.0, {"fade": true})
	for x in [e[0] - w, e[1] + w]:
		c.prop("Fort_Tower", S(x, e[2] - w), c.rng.randf() * 360.0, 1.0, {"fade": true})
	# approach hall: two long side walls
	e = edges(HALL)
	var y0: float = edges(COURT)[3] + 2.0 * w
	fort_wall(Vector2(e[0] - w, y0), Vector2(e[0] - w, e[3]), RIGHT)
	fort_wall(Vector2(e[1] + w, y0), Vector2(e[1] + w, e[3]), LEFT)
	# throne hall: the south wall with the arena gate, the sides, the back wall, corner towers
	e = edges(THRONE)
	fort_wall(Vector2(e[0], e[2] - w), Vector2(-7.4, e[2] - w), DOWN)
	fort_wall(Vector2(7.4, e[2] - w), Vector2(e[1], e[2] - w), DOWN)
	c.prop("Fort_Gatehouse", S(0.0, e[2] - w), DOWN, 1.0, {"fade": true})
	fort_wall(Vector2(e[0] - w, e[2]), Vector2(e[0] - w, e[3]), RIGHT)
	fort_wall(Vector2(e[1] + w, e[2]), Vector2(e[1] + w, e[3]), LEFT)
	fort_wall(Vector2(e[0], e[3] + w), Vector2(e[1], e[3] + w), DOWN)
	for corner in [Vector2(e[0] - w, e[2] - w), Vector2(e[1] + w, e[2] - w), Vector2(e[0] - w, e[3] + w),
			Vector2(e[1] + w, e[3] + w)]:
		c.prop("Fort_Tower", S(corner.x, corner.y), c.rng.randf() * 360.0, 1.0, {"fade": true})


func _court() -> void:
	c.begin("GateCourt")
	c.spawn("default", S(0.0, -3.0), UP)
	c.spawn("from_ramparts", S(0.0, -3.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0.0, -10.0), DOWN, {"target_area": "ramparts", "target_spawn": "from_keep",
		"label": "The Broken Ramparts", "model": "none"})
	c.point(LayoutPoint.Kind.WAYPOINT, S(7.0, -2.0), DOWN)
	c.occupy(S(7.0, -2.0), 3.0)
	c.point(LayoutPoint.Kind.CHEST, S(-8.5, 5.0), RIGHT)
	c.occupy(S(-8.5, 5.0), 2.0)
	for p in [Vector2(-8, -5), Vector2(9, 5.5)]:
		c.prop("Brazier", S(p.x, p.y), 0.0, 1.1)
		c.light(S(p.x, p.y) + Vector3(0, 1.7, 0), 1.8, 8.0, EMBER, true)
	c.prop("Village_Cart_Broken", S(-6.5, -1.0), 50.0)
	c.prop("Bones", S(4.0, 3.0), 10.0, 1.0, {"none": true})
	c.prop("Fort_Banner", S(-4.0, 6.2), DOWN)
	c.prop("Fort_Banner", S(4.0, 6.2), DOWN)


func _hall() -> void:
	c.begin("ApproachHall")
	var e: Array = edges(HALL)
	var i := 0
	var y: float = e[2] + 3.0
	while y < e[3] - 1.0:
		for x in [-5.0, 5.0]:
			var broken := c.rng.randf() < 0.25
			c.prop("Pillar_Broken" if broken else "Pillar", S(x, y), c.rng.randf() * 360.0, 1.15, {"r": 0.6, "h": 4.3})
		var bx := -6.3 if i % 2 == 0 else 6.3
		c.prop("Brazier", S(bx, y + 3.0), 0.0, 1.0)
		c.light(S(bx, y + 3.0) + Vector3(0, 1.6, 0), 1.6, 7.0, EMBER, true)
		c.prop("Fort_Banner", S(-bx * 1.2, y + 1.5), RIGHT if bx > 0.0 else LEFT)
		y += 6.0
		i += 1
	for p in [Vector2(-2, 15), Vector2(3, 27), Vector2(-3, 34)]:
		c.prop("Bones", S(p.x, p.y), c.rng.randf() * 360.0, 1.0, {"none": true})
	c.pack("hall_guard_1", S(0.0, 17.0), E(["ashbound_knight", "skeleton", "skeleton_archer"]), 5, 2.5,
		{"min_magic": 1, "rare_chance": 0.1})
	c.pack("hall_guard_2", S(0.0, 31.0), E(["ashbound_knight", "cultist", "bone_sentinel"]), 5, 2.5,
		{"min_magic": 1, "rare_chance": 0.15})


func _throne_hall() -> void:
	c.begin("ThroneHall")
	var e: Array = edges(THRONE)
	# the dais at the back: throne, two statues of the King, braziers
	c.ground("flagstone", S(0.0, e[3] - 5.0), Vector2(16.0, 9.0), DOWN, 3, 1.0)
	c.prop("Throne", S(0.0, e[3] - 3.5), DOWN, 1.5, {"box": Vector3(2.4, 3.3, 2.0)})
	c.light(S(0.0, e[3] - 4.0) + Vector3(0, 3.0, 0), 2.4, 10.0, EMBER, true)
	for x in [-9.5, 9.5]:
		c.prop("prop:ash_king_statue", S(x, e[3] - 3.5), DOWN, 1.0, {"r": 1.1, "h": 3.2})
		c.light(S(x, e[3] - 5.0) + Vector3(0, 2.2, 0), 1.2, 5.0, EMBER, true)
	for x in [-3.5, 3.5]:
		c.prop("Fort_Banner", S(x, e[3] - 0.6), DOWN, 1.2)
	# braziers round the arena, the burning-edge ring lies just inside them
	for a in range(0, 360, 45):
		var p := Vector2(BOSS_AT.x + cos(deg_to_rad(a)) * 14.5, BOSS_AT.y + sin(deg_to_rad(a)) * 13.0)
		if p.y > e[3] - 6.0 or p.y < e[2] + 2.0:
			continue
		c.prop("Brazier", S(p.x, p.y), 0.0, 1.2)
		c.light(S(p.x, p.y) + Vector3(0, 1.8, 0), 1.6, 8.0, EMBER, true)
	for p in [Vector2(-14, 45), Vector2(15, 68), Vector2(-15, 66), Vector2(13, 44)]:
		c.prop(["Pillar_Broken", "Bones"][c.rng.randi() % 2], S(p.x, p.y), c.rng.randf() * 360.0, 1.0)
	c.ground("scorch", S(BOSS_AT.x, BOSS_AT.y), Vector2(18.0, 16.0), DOWN + 15.0, 2, 3.0)
	var boss := c.marker(LayoutBoss.new(), "Boss_AshKing", S(BOSS_AT.x, BOSS_AT.y), DOWN, {
		"enemy_id": "ash_king", "level_bonus": 1, "seal_point": S(0.0, e[2] - 1.8), "seal_width": 6.0,
		"seal_yaw": 45.0, "return_target": "hub", "return_spawn": "default", "return_label": "Return to Ashfall Camp",
		"return_point": S(-5.0, e[2] + 6.0), "defeat_flag": "ash_king_defeated"})
	c.occupy(boss.position, 4.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("earth", S(0.0, 32.0), Vector2(52.0, 96.0), DOWN)
	for r in [COURT, HALL, THRONE]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("flagstone", S(cen.x, cen.y), size + Vector2(1, 1), DOWN, 1, 2.0)
	c.path("road", S(0.0, -11.0), S(0.0, 42.0), 4.0, 2, 1.2)
