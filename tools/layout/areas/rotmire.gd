extends RegionComposition
## FP-09f: The Rotmire (REGION_BLOODWOOD §4.3), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- rotmire --fresh
##
## 90 × 120 m of black bog north-west of the Bleeding Glade, level 8. Screen directions (north = up):
##   south-east  the boardwalk in from the Glade, the waypoint, a shrine on a hummock
##   west        lantern island A (rotmire_lantern_west), ringed by blight mires
##   east        lantern island B (rotmire_lantern_east)
##   north       lantern island C (rotmire_lantern_north)
##   centre      the Mire Matron's island, closed by a thorn wall (THORN gate) until all three lanterns
##               burn. She drops the Heartwood Ember.
## Each lantern withers the mires that share its flag; the area script thins the fog per lantern.
## Low ground is bog (walkable, slow-looking); islands are moss and blood-soil.

const SCENE := "res://scenes/world/rotmire.tscn"
const AREA_SCRIPT := "res://scripts/world/rotmire.gd"
const ROOT_NAME := "Rotmire"
const SEED := 4471

const AREA := Rect2(-45, -60, 90, 120)
const ENTRY := Vector2(30, -54)
const HUB := Vector2(6, -30)  # where the boardwalks fork
const WEST := Vector2(-27, -20)
const EAST := Vector2(27, 8)
const NORTH := Vector2(-13, 42)
const MATRON := Vector2(2, 14)
const MATRON_R := 9.5
const LANTERN_FLAGS := ["rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north"]
## Boardwalk lines (screen points).
const WALKS := [
	[ENTRY, Vector2(20, -42), HUB],
	[HUB, Vector2(-10, -26), WEST],
	[HUB, Vector2(4, -14), Vector2(2, 3)],
	[Vector2(4, -14), Vector2(18, -4), EAST],
	[WEST, Vector2(-30, 6), Vector2(-24, 24), NORTH],
	[EAST, Vector2(20, 28), Vector2(4, 38), NORTH],
]
const MIRE := Color(0.55, 0.9, 0.35)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := BLOODWOOD.duplicate()
	look.merge({"fog_color": Color(0.09, 0.12, 0.07), "fog_density": 0.032, "ambient_color": Color(0.3, 0.38, 0.3),
		"sun_energy": 0.7}, true)
	look.merge(screen_bounds(AREA, 2.0))
	c.look(look)
	_entry()
	_lantern_island("West", WEST, LANTERN_FLAGS[0], "thornling", 200.0)
	_lantern_island("East", EAST, LANTERN_FLAGS[1], "briar_spitter", 20.0)
	_lantern_island("North", NORTH, LANTERN_FLAGS[2], "rootbound_druid", 110.0)
	_matron()
	_open_mires()
	_borders()
	_packs()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- south-east: the way in
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x - 2.0, ENTRY.y + 3.0), UP)
	c.spawn("from_glade", S(ENTRY.x - 2.0, ENTRY.y + 3.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x + 4.0, ENTRY.y - 4.0), DOWN, {"target_area": "glade",
		"target_spawn": "from_rotmire", "label": "The Bleeding Glade", "model": "none"})
	c.prop("Village_Signpost", S(ENTRY.x + 3.0, ENTRY.y + 2.0), UP)
	c.point(LayoutPoint.Kind.WAYPOINT, S(ENTRY.x - 9.0, ENTRY.y + 4.0), DOWN)
	c.occupy(S(ENTRY.x - 9.0, ENTRY.y + 4.0), 3.0)
	c.occupy(S(ENTRY.x, ENTRY.y), 6.0)
	# the shrine on a dry hummock beside the first fork
	var sh := Vector2(18, -30)
	c.point(LayoutPoint.Kind.SHRINE, S(sh.x, sh.y), DOWN)
	c.prop("Blood_Standing_Stone", S(sh.x + 2.5, sh.y + 2.0), DOWN + 20.0, 0.9)
	c.prop("Blood_Standing_Stone", S(sh.x - 2.5, sh.y + 2.2), DOWN - 25.0, 0.8)
	c.light(S(sh.x, sh.y) + Vector3(0, 1.6, 0), 1.2, 6.0, Color(0.85, 0.9, 1.0), false)
	c.occupy(S(sh.x, sh.y), 4.0)
	c.ground("moss", S(sh.x, sh.y), Vector2(10, 9), DOWN, 2, 2.5)
	c.ground("moss", S(ENTRY.x - 4.0, ENTRY.y + 2.0), Vector2(18, 14), DOWN + 10.0, 2, 3.0)


# ----------------------------------------------------------------- the three lantern islands
func _lantern_island(name: String, at: Vector2, flag: String, guard: String, mire_from: float) -> void:
	c.begin("Island" + name)
	var ctr := S(at.x, at.y)
	c.ground("bloodsoil", ctr, Vector2(17, 15), c.rng.randf() * 90.0, 2, 3.0)
	c.ground("moss", ctr, Vector2(11, 10), c.rng.randf() * 90.0, 2, 2.5)
	c.point(LayoutPoint.Kind.SWITCH, ctr, DOWN, {"style": LayoutPoint.SwitchStyle.LANTERN, "flag": flag,
		"label": "Light the cleansing lantern",
		"text": "The white-gold flame takes. Where its light falls the spore-rot curls up and dies back."})
	c.occupy(ctr, 3.0)
	c.prop("Blood_Stump", P(mire_from + 90.0, 3.5, at), 30.0, 0.9)
	c.prop("Blood_Rock_Moss", P(mire_from + 150.0, 5.0, at), c.rng.randf() * 360.0, 1.0)
	c.prop("Blood_Fungus_B", P(mire_from - 60.0, 4.0, at), 0.0, 1.0, {"none": true})
	c.prop("Bones", P(mire_from + 40.0, 2.5, at), 80.0, 1.0, {"none": true})
	# a crescent of blight mires on the island's far side – the lantern withers them
	for k in 3:
		var p := P(mire_from - 45.0 + 45.0 * k, 11.0, at)
		var sz := Vector2(c.rng.randf_range(6.0, 7.5), c.rng.randf_range(5.0, 6.5))
		c.marker(LayoutHazard.new(), "Hazard_Mire", p, 0.0, {"circle": true, "size": sz, "kind": "blight",
			"off_flag": flag})
		c.ground("sap", p, sz + Vector2(1.5, 1.5), c.rng.randf() * 90.0, 3, 1.4)
		c.occupy(p, sz.x * 0.5)
	var en := E([guard, "sporebloat"])
	c.pack("lantern_" + name.to_lower(), P(mire_from + 180.0, 4.5, at), en, 5, 2.5, {"rare_chance": 0.12, "min_magic": 1})


# ----------------------------------------------------------------- centre: the Mire Matron
func _matron() -> void:
	c.begin("Matron")
	var ctr := S(MATRON.x, MATRON.y)
	c.ground("bloodsoil", ctr, Vector2(MATRON_R * 2.3, MATRON_R * 2.2), 10.0, 2, 3.0)
	c.ground("sap", ctr, Vector2(7, 6), 35.0, 3, 2.0)
	# the thorn ring; its gate faces the south boardwalk (screen 270°)
	var n := 10
	for i in n:
		var a := 270.0 + 360.0 * float(i) / float(n)
		if i == 0:
			continue
		var p := P(a, MATRON_R, MATRON)
		c.prop("Blood_Thorn_Wall", p, LayoutComposer.face(p, ctr), c.rng.randf_range(0.98, 1.06), {"fade": true})
	var gate := P(270.0, MATRON_R, MATRON)
	var flags: Array[String] = []
	flags.assign(LANTERN_FLAGS)
	c.door(LayoutDoor.Model.THORN, gate, LayoutComposer.face(gate, ctr), flags,
		"Living thorn, thick as a wrist. It flinches from light – three cleansing lanterns burn in this bog, and none of them is lit.",
		"The thorns shrivel and fall away from the Matron's island.")
	c.occupy(gate, 3.5)
	# inside: her bower of roots and fungus, her guard and the Matron herself
	c.prop("Blood_Roots", ctr + Vector3(0.5, 0, 0.5), 40.0, 1.3, {"none": true})
	for k in 4:
		c.prop(["Blood_Fungus_A", "Blood_Fungus_B"][k % 2], P(45.0 + 90.0 * k, 5.8, MATRON), c.rng.randf() * 360.0,
			1.0, {"none": true})
	c.prop("Blood_Tree_B", P(100.0, 6.5, MATRON), 0.0, 1.1)
	c.light(ctr + Vector3(0, 1.4, 0), 1.6, 9.0, MIRE, false)
	c.marker(LayoutEncounter.new(), "MireMatron", S(MATRON.x, MATRON.y + 2.0), DOWN, {
		"encounter_id": "mire_matron", "enemies": E(["rootbound_druid"]), "count": 1, "rarity": 2,
		"unique_name": "The Mire Matron", "extra_modifiers": 1, "defeat_flag": "rotmire_matron_defeated",
		"drop_quest_item": "heartwood_ember"})
	c.pack("matron_guard", S(MATRON.x, MATRON.y - 2.0), E(["thornling", "sporebloat", "rootbound_druid"]), 5, 3.0,
		{"min_magic": 2, "rare_chance": 0.1})
	c.occupy(ctr, MATRON_R + 1.5)


# ----------------------------------------------------------------- permanent mires in the deep bog
func _open_mires() -> void:
	c.begin("OpenMires")
	for v in [Vector2(-32, -48), Vector2(36, -18), Vector2(34, 44), Vector2(-36, 52), Vector2(-14, -2)]:
		var p := S(v.x, v.y)
		if not c.is_free(p, 4.0):
			continue
		var sz := Vector2(c.rng.randf_range(7.0, 9.5), c.rng.randf_range(6.0, 8.0))
		c.marker(LayoutHazard.new(), "Hazard_Mire", p, 0.0, {"circle": true, "size": sz, "kind": "blight"})
		c.ground("sap", p, sz + Vector2(2, 2), c.rng.randf() * 90.0, 3, 1.6)
		for k in 4:
			c.prop("Blood_Reeds", p + Vector3(c.rng.randf_range(-4, 4), 0, c.rng.randf_range(-4, 4)),
				c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.2), {"none": true})
		c.occupy(p, sz.x * 0.5)


# ----------------------------------------------------------------- borders
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 3.0
	var x1 := AREA.end.x + 3.0
	var y0 := AREA.position.y - 3.0
	var y1 := AREA.end.y + 3.0
	var wall := ["Blood_Thicket", "Blood_Tree_Giant", "Blood_Thicket"]
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, wall, true, 2.5)
	border([Vector2(x0, y1), Vector2(x1, y1)], 6.0, wall, true, 2.5)
	border([Vector2(x1, y1), Vector2(x1, y0 + 12.0)], 6.0, wall, true, 2.5)
	border([Vector2(x1 - 14.0, y0), Vector2(x0, y0)], 6.0, wall, true, 2.5)
	var deep := ["Blood_Tree_Giant", "Blood_Tree_A", "Blood_Tree_B", "Blood_Thicket"]
	_screen_scatter(deep, 30, Rect2(x1 + 2.0, y0 - 10.0, 18.0, y1 - y0 + 20.0), 5.5)
	_screen_scatter(deep, 30, Rect2(x0 - 20.0, y0 - 18.0, x1 - x0 + 40.0, 16.0), 5.5)
	_screen_scatter(deep, 22, Rect2(x0 - 18.0, y0, 14.0, y1 - y0), 5.5)
	_screen_scatter(deep, 22, Rect2(x0, y1 + 3.0, x1 - x0, 14.0), 5.5)


func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var piece: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(piece, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.25), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- monsters (about 45; lantern and Matron packs above)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["boardwalk_in", Vector2(14, -40), ["thornling", "sporebloat"], 4],
		["fork", Vector2(-4, -22), ["sporebloat", "briar_spitter"], 4],
		["east_reeds", Vector2(16, -8), ["blood_ravager"], 3],
		["west_bog", Vector2(-32, 8), ["sporebloat", "thornling"], 5],
		["north_east", Vector2(16, 30), ["blood_ravager", "briar_spitter"], 4],
		["north_west", Vector2(-26, 30), ["thornling", "rootbound_druid"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Boardwalks")
	for walk in WALKS:
		for i in walk.size() - 1:
			var a: Vector2 = walk[i]
			var b: Vector2 = walk[i + 1]
			var pa := S(a.x, a.y)
			var pb := S(b.x, b.y)
			c.line("Blood_Boardwalk", pa, pb, 2.8, {"col": {"none": true}, "rot": LayoutComposer.face(pa, pb) + 90.0})
			for t in 8:
				var q := a.lerp(b, float(t) / 7.0)
				c.occupy(S(q.x, q.y), 2.6)
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	var field := Rect2(AREA.position + Vector2(4, 4), AREA.size - Vector2(8, 8))
	_screen_scatter(["Blood_Tree_B", "Blood_Tree_A"], 22, field, 7.5, {"col": {}})  # sunken, sparse trees
	_screen_scatter(["Blood_Log"], 16, field, 4.0, {"col": {}})
	_screen_scatter(["Blood_Stump"], 14, field, 3.5, {"col": {}})
	_screen_scatter(["Blood_Rock_Moss"], 8, field, 5.0, {"col": {}})
	_screen_scatter(["Blood_Reeds"], 70, field, 2.2, none)
	_screen_scatter(["Blood_Fungus_A", "Blood_Fungus_B"], 26, field, 3.0, none)
	_screen_scatter(["Blood_Roots"], 14, field, 3.0, none)
	_screen_scatter(["Bones"], 8, field, 3.0, none)
	# hanging lanterns along the boardwalks (dead, unlit) and a few glowing fungus clusters with light
	for v in [Vector2(22, -44), Vector2(-12, -26), Vector2(18, -4)]:
		c.prop("Blood_Lantern", S(v.x + 2.0, v.y + 1.0), DOWN, 0.8)
	for v in [Vector2(-36, -30), Vector2(34, -36), Vector2(-34, 40), Vector2(30, 50), Vector2(8, 52)]:
		var p := S(v.x, v.y)
		c.prop("Blood_Fungus_B", p, c.rng.randf() * 360.0, 1.15, {"none": true})
		c.light(p + Vector3(0, 0.8, 0), 0.9, 5.5, FUNGUS, false)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("bog", S(0, 0), Vector2(130, 160), DOWN)
	for i in 12:
		var p := S(c.rng.randf_range(-40.0, 40.0), c.rng.randf_range(-55.0, 55.0))
		c.ground(["moss", "earth", "bog"][i % 3], p, Vector2(c.rng.randf_range(10.0, 18.0), c.rng.randf_range(8.0, 16.0)),
			c.rng.randf() * 90.0, 1, 4.0)
