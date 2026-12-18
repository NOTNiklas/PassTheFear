extends RegionComposition
## FP-09f: The Hollow Root (REGION_BLOODWOOD §4.4), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- hollow_root --fresh
##
## The tunnels inside the giant hollow tree's roots, level 9: six chambers of wood turned to something like
## flesh, walled with the Root_Wall kit. Screen directions (north = up), the player comes in at the bottom:
##   root gate       the way back up to the Glade, the waypoint, the first pack
##   vein gallery    two packs; heart sac A on a root mound in its north-west corner
##   spore nursery   (west) an ambush – sporebloats and thornlings; a blight mire; the event's chest
##   sap well        (east) heart sac B among sap pools (blight)
##   the Sphincter   (north) an organic gate that opens when both heart sacs are burst; guards behind it
##   Gorging Hall    Gnarlmaw, the Root-Gorger (2 phases); seals behind the player; drops the Thornheart
##                   Seed and opens a way back to Thornwatch
## Rooms and corridors are screen rectangles; Root_Wall pieces face inward (+Z), like the Mines.

const SCENE := "res://scenes/world/hollow_root.tscn"
const AREA_SCRIPT := "res://scripts/world/hollow_root.gd"
const ROOT_NAME := "HollowRoot"
const SEED := 5309

const AREA := Rect2(-46, -11, 96, 113)
const WALL_STEP := 4.4  # the Root_Wall collider width
const WALL_DEPTH := 0.8
const DOOR := 7.0  # corridor width (the sphincter's ring needs 6.6 m)
const SAP := Color(1.0, 0.2, 0.18)
const SPORE := Color(0.55, 0.95, 0.4)

const ROOT_GATE := [Vector2(0, 0), Vector2(24, 18)]
const GALLERY := [Vector2(0, 32), Vector2(30, 20)]
const NURSERY := [Vector2(-35, 32), Vector2(18, 18)]
const WELL := [Vector2(37, 32), Vector2(22, 18)]
const THROAT := [Vector2(0, 61), Vector2(18, 10)]
const HALL := [Vector2(0, 87), Vector2(34, 26)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	c.look({
		"background_color": Color(0.01, 0.006, 0.006), "fog_color": Color(0.07, 0.035, 0.03), "fog_density": 0.024,
		"ambient_color": Color(0.42, 0.38, 0.36), "ambient_energy": 0.4, "sun_color": Color(0.95, 0.78, 0.7),
		"sun_energy": 0.2, "sun_rotation": Vector3(-62, 35, 0),
	})
	c.look(screen_bounds(AREA, 6.0))
	_structure()
	_root_gate()
	_gallery()
	_nursery()
	_well()
	_throat()
	_hall()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- walls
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
		c.prop("Root_Wall", S(p.x, p.y), yaw + c.rng.randf_range(-4.0, 4.0), c.rng.randf_range(0.97, 1.1), {"fade": true})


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
	# root pillars in the corners hide the wall joints
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			c.prop("Root_Pillar", S(cen.x + sx * (half.x - 0.6), cen.y + sy * (half.y - 0.6)), c.rng.randf() * 360.0,
				c.rng.randf_range(0.9, 1.1))


## A straight corridor, DOOR wide, walled on both sides (root arches across it on request; they hide the
## player from the iso camera, so the main corridors go without).
func corridor(a: Vector2, b: Vector2, arches: bool = false) -> void:
	var along := (b - a).normalized()
	var side := Vector2(-along.y, along.x)
	var h := DOOR * 0.5
	wall(a + side * h, b + side * h, -side)
	wall(a - side * h, b - side * h, side)
	if arches:
		var n := int(a.distance_to(b) / 7.0)
		for i in n:
			var p := a.lerp(b, (float(i) + 0.5) / float(n))
			var w := S(side.x, side.y)
			c.prop("Root_Arch", S(p.x, p.y), rad_to_deg(atan2(-w.z, w.x)), 1.0)
	for k in 8:
		var q := a.lerp(b, float(k) / 7.0)
		c.occupy(S(q.x, q.y), 2.4)


## A glowing cluster: fungus (green-white) or a sap bleed (red), with its light.
func glow(at: Vector2, sap: bool = false, scl: float = 1.0) -> void:
	if sap:
		c.prop("Blood_Roots", S(at.x, at.y), c.rng.randf() * 360.0, scl, {"none": true})
		c.ground("sap", S(at.x, at.y), Vector2(3.0, 2.6) * scl, c.rng.randf() * 90.0, 3, 1.0)
	else:
		c.prop("Blood_Fungus_B", S(at.x, at.y), c.rng.randf() * 360.0, 1.1 * scl, {"none": true})
		c.prop("Blood_Fungus_A", S(at.x + 0.9, at.y - 0.6), c.rng.randf() * 360.0, 0.9 * scl, {"none": true})
	c.light(S(at.x, at.y) + Vector3(0, 1.0, 0), 1.2 * scl, 6.0 * scl, SAP if sap else SPORE, false)


# ----------------------------------------------------------------- layout
func _structure() -> void:
	c.begin("Structure")
	room(ROOT_GATE, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 9), Vector2(0, 22))
	room(GALLERY, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-15, 32), Vector2(-26, 32))
	room(NURSERY, {"E": [0.0]})
	corridor(Vector2(15, 32), Vector2(26, 32))
	room(WELL, {"W": [0.0]})
	corridor(Vector2(0, 42), Vector2(0, 56))
	room(THROAT, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 66), Vector2(0, 74), false)
	room(HALL, {"S": [0.0]})
	corridor(Vector2(0, -9), Vector2(0, -13), false)


func _root_gate() -> void:
	c.begin("RootGate")
	c.spawn("default", S(0, -5.0), UP)
	c.spawn("from_glade", S(0, -5.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -10.5), DOWN, {"target_area": "glade", "target_spawn": "from_hollow_root",
		"label": "The Bleeding Glade", "model": "none"})
	c.light(S(0, -10.0) + Vector3(0, 3.0, 0), 1.0, 6.0, Color(0.85, 0.7, 0.65), false)  # red daylight from the throat
	c.point(LayoutPoint.Kind.WAYPOINT, S(-7.0, -3.0), DOWN)
	c.occupy(S(-7.0, -3.0), 2.5)
	for p in [Vector2(6, -4), Vector2(-5, 5), Vector2(7, 6)]:
		c.prop("Blood_Roots", S(p.x, p.y), c.rng.randf() * 360.0, 1.2, {"none": true})
	c.prop("Bones", S(-8.5, 6.0), 30.0, 1.0, {"none": true})
	c.prop("Blood_Log", S(8.0, 1.0), UP + 20.0, 0.9)
	glow(Vector2(-10, 6))
	glow(Vector2(10, -6), true, 0.8)
	c.pack("root_gate", S(2.0, 5.0), E(["thornling", "briar_spitter"]), 4, 2.5)


func _gallery() -> void:
	c.begin("VeinGallery")
	var cen: Vector2 = GALLERY[0]
	# heart sac A on a root mound in the north-west corner
	var sac := Vector2(cen.x - 10.5, cen.y + 6.0)
	c.prop("Blood_Roots", S(sac.x, sac.y), 20.0, 1.4, {"none": true})
	c.point(LayoutPoint.Kind.SWITCH, S(sac.x, sac.y), DOWN, {"style": LayoutPoint.SwitchStyle.SAC,
		"flag": "hollow_sac_a", "label": "Burst the heart sac",
		"text": "The sac splits in a gush of hot sap. Deep in the root something convulses – one of the gate's two hearts is still."})
	c.occupy(S(sac.x, sac.y), 2.2)
	for p in [Vector2(-5, -3), Vector2(6, 3), Vector2(0, -6)]:
		c.prop("Root_Pillar", S(cen.x + p.x, cen.y + p.y), c.rng.randf() * 360.0, 0.85)
	c.prop("Blood_Log", S(cen.x + 10.0, cen.y - 6.0), 30.0)
	glow(Vector2(cen.x - 12.5, cen.y - 7.0))
	glow(Vector2(cen.x + 12.0, cen.y + 7.0), true)
	c.pack("gallery_west", S(cen.x - 6.0, cen.y - 1.0), E(["thornling", "rootbound_druid"]), 5, 3.0)
	c.pack("gallery_east", S(cen.x + 6.0, cen.y + 2.0), E(["blood_ravager", "briar_spitter"]), 4, 2.5)


func _nursery() -> void:
	c.begin("SporeNursery")
	var cen: Vector2 = NURSERY[0]
	var mire := S(cen.x - 2.0, cen.y + 3.0)
	c.marker(LayoutHazard.new(), "Hazard_SporeMire", mire, 0.0, {"circle": true, "size": Vector2(6.0, 5.0),
		"kind": "blight"})
	c.ground("sap", mire, Vector2(7.5, 6.5), 15.0, 3, 1.5)
	for k in 6:
		c.prop(["Blood_Fungus_A", "Blood_Fungus_B"][k % 2], P(60.0 * k, 6.5, cen), c.rng.randf() * 360.0,
			c.rng.randf_range(0.9, 1.3), {"none": true})
	glow(Vector2(cen.x - 6.5, cen.y - 6.0), false, 1.2)
	var ev := c.marker(LayoutEvent.new(), "Event_NurseryAmbush", S(cen.x, cen.y), 0.0, {"event_id": "hollow_nursery",
		"radius": 6.5, "wave_delay": 1.5, "reward_chest": true,
		"start_text": "The pods along the walls split open – the nursery wakes!",
		"done_text": "The last pod lies empty."}) as LayoutEvent
	c.wave(ev, S(cen.x - 4.0, cen.y + 4.0), {"encounter_id": "nursery_wave_1", "enemies": E(["sporebloat", "thornling"]),
		"count": 5, "spread": Vector2(3.0, 3.0)})
	c.wave(ev, S(cen.x + 3.0, cen.y - 4.0), {"encounter_id": "nursery_wave_2",
		"enemies": E(["thornling", "sporebloat", "briar_spitter"]), "count": 6, "rarity": 1, "spread": Vector2(3.0, 3.0)})


func _well() -> void:
	c.begin("SapWell")
	var cen: Vector2 = WELL[0]
	for h in [[Vector2(-3, 3), 5.0], [Vector2(4, -3), 4.5], [Vector2(3, 5), 3.5]]:
		var p: Vector2 = cen + h[0]
		c.marker(LayoutHazard.new(), "Hazard_SapPool", S(p.x, p.y), 0.0, {"circle": true, "size": Vector2(h[1], h[1]),
			"kind": "blight"})
		c.ground("sap", S(p.x, p.y), Vector2(h[1] + 2.0, h[1] + 1.6), c.rng.randf() * 90.0, 3, 1.4)
		c.occupy(S(p.x, p.y), float(h[1]) * 0.5)
	var sac := Vector2(cen.x + 8.0, cen.y - 1.0)
	c.prop("Blood_Roots", S(sac.x, sac.y), 200.0, 1.4, {"none": true})
	c.point(LayoutPoint.Kind.SWITCH, S(sac.x, sac.y), LEFT, {"style": LayoutPoint.SwitchStyle.SAC,
		"flag": "hollow_sac_b", "label": "Burst the heart sac",
		"text": "The second heart bursts. The whole root shudders, and far to the north something wet unclenches."})
	c.occupy(S(sac.x, sac.y), 2.2)
	glow(Vector2(cen.x + 8.5, cen.y + 6.5), true, 1.2)
	glow(Vector2(cen.x - 7.0, cen.y - 6.5), true)
	c.pack("sap_well", S(cen.x + 1.0, cen.y + 1.0), E(["blood_ravager", "sporebloat"]), 5, 3.0)


func _throat() -> void:
	c.begin("Sphincter")
	var cen: Vector2 = THROAT[0]
	var flags: Array[String] = ["hollow_sac_a", "hollow_sac_b"]
	c.door(LayoutDoor.Model.SPHINCTER, S(0, 49.0), DOWN, flags,
		"A ring of muscle clenched shut. Two hearts beat behind the walls of this root – it will not open while they do.",
		"The flesh gate shudders and draws back with a wet sigh.")
	glow(Vector2(-3.0, 46.5), true, 0.8)
	c.ground("sap", S(cen.x, cen.y), Vector2(14, 7), DOWN, 3, 2.0)
	c.prop("Root_Pillar", S(cen.x - 6.0, cen.y + 1.0), 30.0, 0.9)
	c.prop("Root_Pillar", S(cen.x + 6.0, cen.y - 1.0), 120.0, 0.9)
	c.pack("hall_guard", S(cen.x, cen.y + 1.0), E(["blood_ravager", "rootbound_druid"]), 5, 3.0,
		{"rare_chance": 0.15, "min_magic": 1})


func _hall() -> void:
	c.begin("GorgingHall")
	var cen: Vector2 = HALL[0]
	# the hall: a great root heart against the back wall, bones of the gorged, sap bleeding from the walls
	c.prop("Root_Heart_Sac", S(cen.x, cen.y + 10.0), DOWN, 2.0)
	c.light(S(cen.x, cen.y + 10.0) + Vector3(0, 2.0, 0), 2.6, 12.0, SAP, true)
	for p in [Vector2(-12, 8), Vector2(12, 8), Vector2(-13, -8), Vector2(13, -8)]:
		c.prop("Root_Pillar", S(cen.x + p.x, cen.y + p.y), c.rng.randf() * 360.0, 1.15)
	for p in [Vector2(-8, 4), Vector2(9, -2), Vector2(-4, -9), Vector2(6, 9)]:
		c.prop("Bones", S(cen.x + p.x, cen.y + p.y), c.rng.randf() * 360.0, 1.0, {"none": true})
	glow(Vector2(cen.x - 15.0, cen.y + 10.0), true, 1.3)
	glow(Vector2(cen.x + 15.0, cen.y - 10.0), true, 1.1)
	c.ground("sap", S(cen.x, cen.y + 4.0), Vector2(12, 7), DOWN, 3, 2.5)
	var boss := c.marker(LayoutBoss.new(), "Boss_Gnarlmaw", S(cen.x, cen.y + 3.0), DOWN, {
		"enemy_id": "gnarlmaw", "level_bonus": 1, "seal_point": S(0, 74.5), "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "thornwatch", "return_spawn": "default", "return_label": "Return to Thornwatch",
		"return_point": S(cen.x - 4.0, cen.y - 6.0), "drop_quest_item": "thornheart_seed",
		"defeat_flag": "gnarlmaw_defeated"})
	c.occupy(boss.position, 4.0)
	# FP-09g: a root tunnel climbs from behind the heart toward a deeper heartbeat – the Thornheart
	c.spawn("from_thornheart", S(cen.x + 11.0, cen.y + 8.0), DOWN)
	c.point(LayoutPoint.Kind.PORTAL, S(cen.x + 13.0, cen.y + 11.0), DOWN, {"target_area": "thornheart",
		"target_spawn": "from_hollow_root", "label": "The Thornheart", "model": "none"})
	c.prop("Root_Arch", S(cen.x + 13.0, cen.y + 11.5), UP - 45.0, 1.0)
	c.light(S(cen.x + 13.0, cen.y + 11.0) + Vector3(0, 2.0, 0), 1.2, 6.0, SAP, false)
	c.occupy(S(cen.x + 13.0, cen.y + 11.0), 2.5)


func _ground() -> void:
	c.begin("Ground")
	c.ground("bog", S(2, 44), Vector2(110, 125), DOWN)
	for r in [ROOT_GATE, GALLERY, NURSERY, WELL, HALL]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("bloodsoil", S(cen.x, cen.y), size + Vector2(2, 2), DOWN + c.rng.randf_range(-4.0, 4.0), 1, 3.0)
	c.ground("moss", S(NURSERY[0].x, NURSERY[0].y), Vector2(14, 14), DOWN + 10.0, 2, 3.0)
	c.ground("bloodsoil", S(HALL[0].x, HALL[0].y), Vector2(26, 18), DOWN, 2, 3.0)
	for seg in [[Vector2(0, -13), Vector2(0, 22)], [Vector2(-26, 32), Vector2(26, 32)], [Vector2(0, 42), Vector2(0, 74)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("bloodsoil", S(a.x, a.y), S(b.x, b.y), DOOR - 0.5, 1, 1.2)
