extends RegionComposition
## VS-01e: The Smoldering Mines (REGION_ASHMARK §3.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- mines --fresh
##
## A dungeon under the Cinder Fields, level 4: six chambers joined by timbered corridors, walled with the
## Mine_Wall kit. Screen directions (north = up), the player comes in at the bottom:
##   entrance hall     the way back to the fields, the waypoint, carts, the first pack
##   lower gallery     two packs, lever A on the ledge in its north-west corner; corridors west, east, north
##   collapsed shaft   (west) an ambush: the dead wake when the player steps in; a reward chest
##   ember pit         (east) lever B among burning ground
##   flooded gate      (north) an iron gate that opens when both levers are pulled; a guard pack behind it
##   Overseer's forge  the Slag Overseer (2 phases, summons slag ghouls), drops the Keep Sigil
## Rooms and corridors are screen rectangles; walls are Mine_Wall pieces whose rock face (+Z) looks inward.

const SCENE := "res://scenes/world/mines.tscn"
const AREA_SCRIPT := "res://scripts/world/mines.gd"
const ROOT_NAME := "Mines"
const SEED := 6217

const AREA := Rect2(-46, -11, 96, 113)
const WALL_STEP := 4.4  # the Mine_Wall collider width
const WALL_DEPTH := 0.8  # half the collider depth: the inner face sits on the room edge
const DOOR := 7.0  # corridor width (the iron gate's jambs need 6.1 m)
const EMBER := Color(1.0, 0.45, 0.15)

# rooms: centre, size (screen metres)
const ENTRANCE := [Vector2(0, 0), Vector2(24, 18)]
const GALLERY := [Vector2(0, 32), Vector2(30, 20)]
const SHAFT := [Vector2(-35, 32), Vector2(18, 18)]
const PIT := [Vector2(37, 32), Vector2(22, 18)]
const FLOODED := [Vector2(0, 61), Vector2(18, 10)]
const FORGE := [Vector2(0, 87), Vector2(34, 26)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	c.look({
		"background_color": Color(0.012, 0.008, 0.006), "fog_color": Color(0.12, 0.06, 0.03), "fog_density": 0.03,
		"ambient_color": Color(0.42, 0.32, 0.27), "ambient_energy": 0.32, "sun_color": Color(1.0, 0.62, 0.4),
		"sun_energy": 0.14, "sun_rotation": Vector3(-62, 35, 0),
	})
	c.look(screen_bounds(AREA, 6.0))
	_structure()
	_entrance()
	_gallery()
	_shaft()
	_pit()
	_flooded()
	_forge()
	_ground()


## A typed enemy id list.
static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- walls
## Mine_Wall pieces along the screen segment a → b, their rock face towards `inward` (a screen direction).
func wall(a: Vector2, b: Vector2, inward: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var n := maxi(1, int(ceil(length / WALL_STEP)))
	var d := S(b.x - a.x, b.y - a.y).normalized()
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var inw := S(inward.x, inward.y).normalized()
	var front := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
	if front.dot(inw) < 0.0:
		yaw += 180.0
	for i in n:
		var p := a.lerp(b, (float(i) + 0.5) / float(n)) - inward.normalized() * WALL_DEPTH
		c.prop("Mine_Wall", S(p.x, p.y), yaw + c.rng.randf_range(-3.0, 3.0), c.rng.randf_range(0.98, 1.08), {"fade": true})


## A rectangular chamber: walls on all four sides, with openings. `gaps`: side ("N", "S", "E", "W") →
## Array of offsets along that side from the room centre (each opening is DOOR wide).
func room(r: Array, gaps: Dictionary = {}) -> void:
	var cen: Vector2 = r[0]
	var half: Vector2 = r[1] * 0.5
	var sides := {
		"S": [Vector2(cen.x - half.x - 1.0, cen.y - half.y), Vector2(cen.x + half.x + 1.0, cen.y - half.y), Vector2(0, 1)],
		"N": [Vector2(cen.x - half.x - 1.0, cen.y + half.y), Vector2(cen.x + half.x + 1.0, cen.y + half.y), Vector2(0, -1)],
		"W": [Vector2(cen.x - half.x, cen.y - half.y), Vector2(cen.x - half.x, cen.y + half.y), Vector2(1, 0)],
		"E": [Vector2(cen.x + half.x, cen.y - half.y), Vector2(cen.x + half.x, cen.y + half.y), Vector2(-1, 0)],
	}
	for side: String in sides:
		var a: Vector2 = sides[side][0]
		var b: Vector2 = sides[side][1]
		var inward: Vector2 = sides[side][2]
		var along := (b - a).normalized()
		var cuts: Array = []
		for off in gaps.get(side, []):
			var mid := Vector2(cen.x, a.y) + along * float(off) if side in ["S", "N"] else Vector2(a.x, cen.y) + along * float(off)
			cuts.append([mid - along * DOOR * 0.5, mid + along * DOOR * 0.5])
		cuts.sort_custom(func(p: Array, q: Array) -> bool: return (p[0] - a).length() < (q[0] - a).length())
		var from := a
		for cut in cuts:
			wall(from, cut[0], inward)
			from = cut[1]
		wall(from, b, inward)


## A straight corridor from a to b (screen), DOOR wide, walled on both sides, with timber supports.
func corridor(a: Vector2, b: Vector2, supports: bool = true) -> void:
	var along := (b - a).normalized()
	var side := Vector2(-along.y, along.x)
	var h := DOOR * 0.5
	wall(a + side * h, b + side * h, -side)
	wall(a - side * h, b - side * h, side)
	if supports:
		var n := int(a.distance_to(b) / 6.0)
		for i in n:
			var p := a.lerp(b, (float(i) + 0.5) / float(n))
			var w := S(side.x, side.y)
			c.prop("Mine_Support", S(p.x, p.y), rad_to_deg(atan2(-w.z, w.x)), 1.0)
	for k in 8:
		var q := a.lerp(b, float(k) / 7.0)
		c.occupy(S(q.x, q.y), 2.4)


## A wall lantern with its light, set `inset` metres in from a wall point towards `inward`.
func lantern(at: Vector2, inward: Vector2, energy: float = 1.4) -> void:
	var p := at + inward.normalized() * 0.6
	var w := S(inward.x, inward.y)
	c.prop("Mine_Lantern", S(p.x, p.y), rad_to_deg(atan2(w.x, w.z)), 1.0)
	c.light(S(p.x, p.y) + Vector3(0, 2.3, 0), energy, 7.5, LANTERN, true)


## A glowing ember crystal cluster.
func crystal(at: Vector2, scl: float = 1.0) -> void:
	c.prop("Mine_Crystal", S(at.x, at.y), c.rng.randf() * 360.0, scl)
	c.light(S(at.x, at.y) + Vector3(0, 1.2, 0), 1.1 * scl, 5.0 * scl, EMBER, true)


# ----------------------------------------------------------------- layout
func _structure() -> void:
	c.begin("Structure")
	room(ENTRANCE, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 9), Vector2(0, 22))
	room(GALLERY, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-15, 32), Vector2(-26, 32))
	room(SHAFT, {"E": [0.0]})
	corridor(Vector2(15, 32), Vector2(26, 32))
	room(PIT, {"W": [0.0]})
	corridor(Vector2(0, 42), Vector2(0, 56))
	room(FLOODED, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 66), Vector2(0, 74), false)
	room(FORGE, {"S": [0.0]})
	# the way out: a short tunnel mouth below the entrance hall
	corridor(Vector2(0, -9), Vector2(0, -13), false)


func _entrance() -> void:
	c.begin("Entrance")
	c.spawn("default", S(0, -5.0), UP)
	c.spawn("from_fields", S(0, -5.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.5), DOWN, {"target_area": "fields", "target_spawn": "from_mines",
		"label": "The Cinder Fields", "model": "none"})
	c.light(S(0, -10.0) + Vector3(0, 3.0, 0), 1.2, 6.0, Color(0.8, 0.75, 0.7), false)  # grey daylight from the shaft
	c.point(LayoutPoint.Kind.WAYPOINT, S(-7.0, -3.0), DOWN)
	c.occupy(S(-7.0, -3.0), 2.5)
	var ra := S(4.5, -8.0)
	var rb := S(4.5, 8.0)
	c.line("Mine_Rails", ra, rb, 3.8, {"col": {"none": true}, "rot": LayoutComposer.face(ra, rb)})
	c.prop("Mine_Cart", S(4.5, 3.0), LayoutComposer.face(ra, rb))
	c.prop("Mine_Cart", S(8.5, -5.5), 70.0)
	c.prop("Mine_Ore", S(-8.5, 5.5), 20.0)
	c.prop("Barrel", S(-10.0, -6.5), 0.0, 1.0)
	c.prop("Crate", S(-8.5, -7.0), 30.0, 1.0)
	lantern(Vector2(-12, 0), Vector2(1, 0))
	lantern(Vector2(12, 2), Vector2(-1, 0))
	lantern(Vector2(-5, 9), Vector2(0, -1), 1.1)
	c.pack("entrance", S(2.0, 5.0), E(["skeleton", "ghoul"]), 4, 2.5)


func _gallery() -> void:
	c.begin("Gallery")
	var cen: Vector2 = GALLERY[0]
	# the ledge: a raised timber platform in the north-west corner with lever A
	var ledge := Vector2(cen.x - 11.0, cen.y + 6.5)
	c.prop("Mine_Support", S(ledge.x + 1.5, ledge.y - 2.5), DOWN, 0.9)
	c.prop("Crate", S(ledge.x + 3.0, ledge.y), 10.0)
	c.point(LayoutPoint.Kind.SWITCH, S(ledge.x, ledge.y), DOWN, {"style": LayoutPoint.SwitchStyle.LEVER,
		"flag": "mines_lever_a", "label": "Pull the chain lever",
		"text": "Somewhere north a chain rattles and goes taut. One of the gate's two locks gives way."})
	c.occupy(S(ledge.x, ledge.y), 2.0)
	lantern(Vector2(ledge.x - 2.5, cen.y + 10.0), Vector2(0, -1), 1.6)
	# rails through the gallery with carts and ore
	var ra := S(cen.x + 8.0, cen.y - 9.0)
	var rb := S(cen.x + 8.0, cen.y + 9.0)
	c.line("Mine_Rails", ra, rb, 3.8, {"col": {"none": true}, "rot": LayoutComposer.face(ra, rb)})
	c.prop("Mine_Cart", S(cen.x + 8.0, cen.y + 5.0), LayoutComposer.face(ra, rb))
	c.prop("Mine_Ore", S(cen.x + 11.5, cen.y - 6.0), 40.0)
	c.prop("Mine_Ore", S(cen.x - 4.0, cen.y - 7.0), 200.0, 0.85)
	for p in [Vector2(-6, 2), Vector2(4, -3), Vector2(-1, 7)]:
		c.prop("Mine_Support", S(cen.x + p.x, cen.y + p.y), DOWN + c.rng.randf_range(-8.0, 8.0), 1.0)
	crystal(Vector2(cen.x + 12.5, cen.y + 7.5), 0.9)
	crystal(Vector2(cen.x - 13.0, cen.y - 7.5), 0.8)
	lantern(Vector2(cen.x + 15.0, cen.y + 6.0), Vector2(-1, 0))
	lantern(Vector2(cen.x - 15.0, cen.y - 5.0), Vector2(1, 0))
	lantern(Vector2(cen.x + 4.0, cen.y - 10.0), Vector2(0, 1), 1.1)
	c.pack("gallery_west", S(cen.x - 7.0, cen.y - 2.0), E(["skeleton", "skeleton_archer"]), 5, 3.0)
	c.pack("gallery_east", S(cen.x + 5.0, cen.y + 4.0), E(["ghoul", "slag_ghoul"]), 4, 2.5)


func _shaft() -> void:
	c.begin("Shaft")
	var cen: Vector2 = SHAFT[0]
	# the collapsed shaft: fallen rock and broken timbers; the dead wake when the player steps in
	for p in [Vector2(-5, 5), Vector2(4, 6), Vector2(-6, -4), Vector2(1, -6)]:
		c.prop(["Nature_Rock_Ash", "Rock_A", "Rock_B"][c.rng.randi() % 3], S(cen.x + p.x, cen.y + p.y),
			c.rng.randf() * 360.0, c.rng.randf_range(1.0, 1.5))
	c.prop("Mine_Support", S(cen.x - 1.0, cen.y + 1.5), DOWN + 35.0, 1.0, {"none": true})
	c.prop("Bones", S(cen.x + 2.0, cen.y - 1.0), 40.0, 1.0, {"none": true})
	c.prop("Bones", S(cen.x - 3.0, cen.y + 2.5), 160.0, 1.0, {"none": true})
	crystal(Vector2(cen.x - 7.0, cen.y + 7.0), 1.1)
	lantern(Vector2(cen.x + 9.0, cen.y + 5.5), Vector2(-1, 0), 1.0)
	var ev := c.marker(LayoutEvent.new(), "Event_ShaftAmbush", S(cen.x, cen.y), 0.0, {"event_id": "shaft_ambush",
		"radius": 6.5, "wave_delay": 1.5, "start_text": "The rubble shifts – the buried dead claw their way out!",
		"done_text": "The shaft falls still."}) as LayoutEvent
	var w1: Array[String] = ["ghoul", "slag_ghoul"]
	var w2: Array[String] = ["skeleton", "skeleton_archer", "slag_ghoul"]
	c.wave(ev, S(cen.x - 4.0, cen.y + 4.0), {"encounter_id": "shaft_wave_1", "enemies": w1, "count": 5,
		"spread": Vector2(3.0, 3.0)})
	c.wave(ev, S(cen.x + 3.0, cen.y - 4.0), {"encounter_id": "shaft_wave_2", "enemies": w2, "count": 5,
		"rarity": 1, "spread": Vector2(3.0, 3.0)})


func _pit() -> void:
	c.begin("EmberPit")
	var cen: Vector2 = PIT[0]
	for h in [[Vector2(-3, 3), 5.0], [Vector2(4, -3), 4.5], [Vector2(5, 5), 3.5]]:
		var p: Vector2 = cen + h[0]
		c.marker(LayoutHazard.new(), "Hazard_Embers", S(p.x, p.y), 0.0, {"circle": true, "size": Vector2(h[1], h[1])})
		c.ground("embers", S(p.x, p.y), Vector2(h[1] + 2.0, h[1] + 1.6), c.rng.randf() * 90.0, 3, 1.4)
		c.occupy(S(p.x, p.y), float(h[1]) * 0.5)
	# lever B on the far side of the burning ground
	var lever := Vector2(cen.x + 8.0, cen.y - 1.0)
	c.point(LayoutPoint.Kind.SWITCH, S(lever.x, lever.y), LEFT, {"style": LayoutPoint.SwitchStyle.LEVER,
		"flag": "mines_lever_b", "label": "Pull the chain lever",
		"text": "The second chain groans through the rock. Far to the north, iron scrapes on stone."})
	c.occupy(S(lever.x, lever.y), 2.0)
	crystal(Vector2(cen.x + 8.5, cen.y + 6.5), 1.3)
	crystal(Vector2(cen.x - 6.0, cen.y - 6.5), 1.0)
	crystal(Vector2(cen.x + 1.0, cen.y + 7.0), 0.8)
	c.prop("Mine_Ore", S(cen.x - 7.5, cen.y + 5.0), 120.0)
	c.prop("Brazier", S(cen.x + 6.5, cen.y - 6.5), 0.0, 1.0)
	c.light(S(cen.x + 6.5, cen.y - 6.5) + Vector3(0, 1.6, 0), 1.6, 7.0, EMBER, true)
	c.pack("ember_pit", S(cen.x + 1.0, cen.y + 1.0), E(["slag_ghoul", "cultist"]), 5, 3.0)


func _flooded() -> void:
	c.begin("FloodedGate")
	var cen: Vector2 = FLOODED[0]
	# the iron gate across the corridor; both levers open it
	var flags: Array[String] = ["mines_lever_a", "mines_lever_b"]
	c.door(LayoutDoor.Model.IRON, S(0, 49.0), DOWN, flags,
		"Two chains hold the gate shut. Their levers must be somewhere in the gallery and the ember pit.",
		"The chains go slack – the gate grinds open.")
	lantern(Vector2(-3.5, 46.5), Vector2(1, 0), 1.2)
	# the chamber behind it: standing water, drowned timbers, the overseer's guards
	c.ground("stone", S(cen.x, cen.y), Vector2(16, 9), DOWN, 3, 2.0)
	c.prop("Mine_Support", S(cen.x - 5.0, cen.y + 1.0), DOWN + 80.0, 1.0, {"none": true})
	c.prop("Barrel", S(cen.x + 6.5, cen.y + 3.0), 0.0)
	c.prop("Barrel", S(cen.x + 7.2, cen.y + 1.8), 0.0, 0.9)
	lantern(Vector2(cen.x + 9.0, cen.y - 1.0), Vector2(-1, 0), 1.2)
	lantern(Vector2(cen.x - 9.0, cen.y + 2.0), Vector2(1, 0), 1.2)
	c.pack("forge_guard", S(cen.x, cen.y + 1.0), E(["skeleton", "bone_sentinel"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})


func _forge() -> void:
	c.begin("Forge")
	var cen: Vector2 = FORGE[0]
	# the forge itself at the back wall, braziers and slag around the arena
	c.prop("Village_Smithy", S(cen.x, cen.y + 9.0), DOWN)
	c.light(S(cen.x, cen.y + 9.5) + Vector3(0, 1.4, 0), 3.2, 12.0, EMBER, true)
	for p in [Vector2(-12, 8), Vector2(12, 8), Vector2(-13, -8), Vector2(13, -8)]:
		c.prop("Brazier", S(cen.x + p.x, cen.y + p.y), 0.0, 1.2)
		c.light(S(cen.x + p.x, cen.y + p.y) + Vector3(0, 1.8, 0), 1.8, 8.0, EMBER, true)
	for p in [Vector2(-14, 0), Vector2(14, 1), Vector2(-9, 11), Vector2(9, 11)]:
		c.prop("Mine_Ore", S(cen.x + p.x, cen.y + p.y), c.rng.randf() * 360.0, 1.1)
	crystal(Vector2(cen.x - 15.0, cen.y + 10.0), 1.4)
	crystal(Vector2(cen.x + 15.5, cen.y - 10.0), 1.2)
	c.ground("embers", S(cen.x, cen.y + 4.0), Vector2(12, 7), DOWN, 3, 2.5)
	var boss := c.marker(LayoutBoss.new(), "Boss_SlagOverseer", S(cen.x, cen.y + 3.0), DOWN, {
		"enemy_id": "slag_overseer", "level_bonus": 1, "seal_point": S(0, 74.5), "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "hub", "return_spawn": "default", "return_label": "Return to Ashfall Camp",
		"return_point": S(cen.x - 4.0, cen.y - 6.0), "drop_quest_item": "keep_sigil",
		"defeat_flag": "slag_overseer_defeated"})
	c.occupy(boss.position, 4.0)


func _ground() -> void:
	c.begin("Ground")
	c.ground("gravel", S(2, 44), Vector2(110, 125), DOWN)
	for r in [ENTRANCE, GALLERY, SHAFT, PIT, FORGE]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("dirt", S(cen.x, cen.y), size + Vector2(2, 2), DOWN + c.rng.randf_range(-4.0, 4.0), 1, 3.0)
	c.ground("stone", S(FORGE[0].x, FORGE[0].y), Vector2(26, 18), DOWN, 2, 3.0)
	c.ground("scorch", S(PIT[0].x, PIT[0].y), Vector2(18, 14), DOWN + 10.0, 2, 3.0)
	for seg in [[Vector2(0, -13), Vector2(0, 22)], [Vector2(-26, 32), Vector2(26, 32)], [Vector2(0, 42), Vector2(0, 74)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("dirt", S(a.x, a.y), S(b.x, b.y), DOOR - 0.5, 1, 1.2)
