extends RegionComposition
## FP-09e: The Bleeding Glade (REGION_BLOODWOOD §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- glade
##
## 110 × 140 m of blood-red forest north-east of Thornwatch, levels 7–8. Screen directions (north = up):
##   south-west  the woodcutters' road in from Thornwatch
##   road        past the overrun logging camp (a pack, a chest) to the centre
##   east        the Rooted Wardens: a ring of standing stones with root-grown faces (lore, a chest)
##   centre      the Bloodbloom, a giant pod in a clearing; the waypoint beside it. Coming close starts
##               "The Bloodbloom" (three waves); once it is cleared the pod can be burned
##               (flag glade_bloodbloom_burned)
##   north       sap pools: blight mire beside the north road (a first taste of Blight)
##   north-west  the boardwalk down into the Rotmire (FP-09f)
##   north-east  the giant hollow tree, the way down into the Hollow Root (FP-09f)
## Thorn thickets and giant trees close the borders.

const SCENE := "res://scenes/world/glade.tscn"
const AREA_SCRIPT := "res://scripts/world/glade.gd"
const ROOT_NAME := "Glade"
const SEED := 9127

const AREA := Rect2(-55, -70, 110, 140)
## The Bloodbloom's clearing.
const BLOOM := Vector2(2, 8)

## Roads (screen): Thornwatch → logging camp → bloom; bloom → north-west (Rotmire), → north-east (Hollow
## Root), → east (the stones).
const ROAD := [Vector2(-44, -64), Vector2(-34, -44), Vector2(-20, -26), Vector2(-8, -8), Vector2(-3, -1)]
const NW := [Vector2(-4, 18), Vector2(-14, 34), Vector2(-30, 50), Vector2(-46, 62)]
const NE := [Vector2(10, 18), Vector2(22, 36), Vector2(36, 54), Vector2(44, 62)]
const EAST := [Vector2(12, 4), Vector2(24, -10), Vector2(30, -24)]


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := BLOODWOOD.duplicate()
	look.merge(screen_bounds(AREA, 2.0))
	c.look(look)
	_bloodbloom()
	_logging_camp()
	_wardens()
	_sap_pools()
	_exits()
	_borders()
	_packs()
	_dressing()
	_ground()


# ----------------------------------------------------------------- centre: the Bloodbloom
func _bloodbloom() -> void:
	c.begin("Bloodbloom")
	var pod := S(BLOOM.x, BLOOM.y)
	c.prop("Blood_Bloom", pod, DOWN, 1.5)
	c.light(pod + Vector3(0, 2.4, 0), 2.0, 11.0, Color(1.0, 0.25, 0.3), false)
	c.occupy(pod, 9.0)
	c.point(LayoutPoint.Kind.WAYPOINT, S(BLOOM.x - 10.0, BLOOM.y - 9.0), DOWN)
	c.occupy(S(BLOOM.x - 10.0, BLOOM.y - 9.0), 3.0)
	# the event: plant beings and blood beasts rise around the pod
	var ev := c.marker(LayoutEvent.new(), "Event_Bloodbloom", pod, 0.0, {"event_id": "glade_bloodbloom",
		"radius": 13.0, "wave_delay": 2.5, "reward_chest": true,
		"start_text": "The Bloodbloom shudders. The wood rises to defend it!",
		"done_text": "The Bloodbloom's guardians are dead. Set it alight before it calls more."}) as LayoutEvent
	var roots: Array[Vector3] = []
	for a in [30.0, 120.0, 210.0, 300.0]:
		var p := P(a, 10.5, BLOOM)
		roots.append(p)
		c.prop("Blood_Roots", p, c.rng.randf() * 360.0, 1.1, {"none": true})
	var waves := [
		[["thornling", "briar_spitter"], 7, 0],
		[["thornling", "blood_ravager"], 7, 0],
		[["blood_ravager", "briar_spitter", "rootbound_druid"], 8, 1],
	]
	for i in waves.size():
		var w: Array = waves[i]
		for k in 2:
			var p: Vector3 = roots[(i + k * 2) % roots.size()]
			var n: int = int(w[1]) / 2 + (int(w[1]) % 2 if k == 0 else 0)
			var en: Array[String] = []
			en.assign(w[0])
			c.wave(ev, p, {"encounter_id": "bloom_wave_%d" % (i + 1), "enemies": en, "count": n,
				"rarity": int(w[2]) if k == 0 else 0, "spread": Vector2(2.0, 2.0)})
	# burning the pod: possible once the event is won
	c.point(LayoutPoint.Kind.SWITCH, P(270.0, 5.4, BLOOM), UP, {"style": LayoutPoint.SwitchStyle.BEACON,
		"flag": "glade_bloodbloom_burned", "label": "Burn the Bloodbloom", "requires_flag": "glade_bloodbloom",
		"locked_text": "The pod's guardians still stir. Clear them first.",
		"text": "The fire catches in the petals. The Bloodbloom screams like a living thing, and burns."})
	for i in 6:
		c.prop(["Blood_Fungus_A", "Blood_Fungus_B"][i % 2], P(30.0 + 60.0 * i, 7.5, BLOOM), c.rng.randf() * 360.0,
			0.9, {"none": true})


# ----------------------------------------------------------------- the overrun logging camp
func _logging_camp() -> void:
	c.begin("LoggingCamp")
	var o := Vector2(-30, -28)
	var fire := S(o.x, o.y)
	campfire(fire, 2, 0.9)
	for p in [S(o.x - 5.0, o.y + 3.0), S(o.x + 3.5, o.y + 5.0)]:
		c.prop("Village_Tent", p, LayoutComposer.face(p, fire))
	c.prop("Village_Woodpile", S(o.x + 6.0, o.y - 2.0), RIGHT)
	c.prop("Village_Woodpile", S(o.x + 6.5, o.y + 0.8), RIGHT + 6.0, 0.9)
	c.prop("Village_Cart_Broken", S(o.x - 6.0, o.y - 4.5), 60.0)
	for i in 4:
		c.prop("Blood_Log", S(o.x - 9.0 + i * 0.2, o.y + 1.0 + i * 1.3), RIGHT + c.rng.randf_range(-8, 8), 0.8, {"none": true})
	c.prop("Blood_Stump", S(o.x + 2.5, o.y - 6.0), 0.0)
	c.prop("Blood_Stump", S(o.x - 2.0, o.y - 7.5), 70.0, 0.85)
	c.prop("Blood_Thicket", S(o.x + 1.0, o.y + 9.5), 20.0, 0.8)  # the wood growing back over the tents
	c.point(LayoutPoint.Kind.CHEST, S(o.x - 2.5, o.y + 6.5), DOWN)
	c.occupy(fire, 7.0)


# ----------------------------------------------------------------- east: the Rooted Wardens
func _wardens() -> void:
	c.begin("Wardens")
	var o := Vector2(32, -26)
	var ctr := S(o.x, o.y)
	for i in 7:
		var p := P(90.0 + 360.0 * i / 7.0, 7.0, o)
		c.prop("Blood_Standing_Stone", p, LayoutComposer.face(p, ctr) + 180.0)
	c.prop("Blood_Roots", ctr, 30.0, 1.2, {"none": true})
	c.point(LayoutPoint.Kind.CHEST, ctr, DOWN)
	c.point(LayoutPoint.Kind.SIGN, P(225.0, 9.5, o), RIGHT, {"label": "The Rooted Wardens",
		"text": "Seven stones in a ring. Each has a face grown through it – a mouth of bark, eyes of knotwood. The roots hold them still. One of the faces is missing: the stone is bare where the eighth warden should stand."})
	c.prop("Blood_Fungus_A", P(160.0, 4.0, o), 0.0, 0.9, {"none": true})
	c.light(ctr + Vector3(0, 1.2, 0), 1.0, 6.0, FUNGUS, false)
	c.occupy(ctr, 8.5)


# ----------------------------------------------------------------- north: sap pools (blight)
func _sap_pools() -> void:
	c.begin("SapPools")
	for v in [Vector2(-9, 30), Vector2(-20, 40), Vector2(6, 42)]:
		var p := S(v.x, v.y)
		var sz := Vector2(c.rng.randf_range(5.5, 7.5), c.rng.randf_range(4.5, 6.0))
		c.marker(LayoutHazard.new(), "Hazard_SapPool", p, 0.0, {"circle": true, "size": sz, "kind": "blight"})
		c.ground("sap", p, sz + Vector2(1.5, 1.5), c.rng.randf() * 90.0, 3, 1.4)
		for k in 3:
			c.prop("Blood_Reeds", p + Vector3(c.rng.randf_range(-3.5, 3.5), 0, c.rng.randf_range(-3.5, 3.5)),
				c.rng.randf() * 360.0, c.rng.randf_range(0.8, 1.1), {"none": true})
		c.occupy(p, sz.x * 0.5 + 0.5)


# ----------------------------------------------------------------- exits
func _exits() -> void:
	c.begin("Exits")
	# south-west: back to Thornwatch
	c.spawn("default", S(-40.0, -58.0), UP + 20.0)
	c.spawn("from_thornwatch", S(-40.0, -58.0), UP + 20.0)
	c.point(LayoutPoint.Kind.PORTAL, S(-46.0, -67.0), UP, {"target_area": "thornwatch", "target_spawn": "from_glade",
		"label": "Thornwatch", "model": "none"})
	c.prop("Village_Signpost", S(-36.5, -55.0), UP)
	# north-west: the boardwalk down into the Rotmire
	for i in 3:
		c.prop("Blood_Boardwalk", S(-46.0 - i * 2.8, 62.0 + i * 2.8), LEFT + 90.0, 1.0, {"none": true})
	c.point(LayoutPoint.Kind.PORTAL, S(-51.0, 67.0), DOWN, {"target_area": "rotmire", "target_spawn": "from_glade",
		"label": "The Rotmire", "model": "none"})
	c.prop("Village_Signpost", S(-41.0, 58.0), DOWN)
	c.spawn("from_rotmire", S(-40.0, 55.0), DOWN)
	# north-east: the giant hollow tree over the Hollow Root
	c.prop("Blood_Tree_Hollow", S(46.0, 66.0), DOWN - 20.0)
	c.point(LayoutPoint.Kind.PORTAL, S(46.0, 61.0), DOWN, {"target_area": "hollow_root", "target_spawn": "from_glade",
		"label": "The Hollow Root", "model": "none"})
	c.point(LayoutPoint.Kind.SIGN, S(38.0, 57.0), DOWN, {"label": "The Hollow Root",
		"text": "The roots of the hollow tree part around a dark wet throat. Something below breathes, slow and heavy."})
	c.spawn("from_hollow_root", S(36.0, 54.0), DOWN)


# ----------------------------------------------------------------- borders
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 3.0
	var x1 := AREA.end.x + 3.0
	var y0 := AREA.position.y - 3.0
	var y1 := AREA.end.y + 3.0
	var wall := ["Blood_Thicket", "Blood_Thicket", "Blood_Tree_Giant"]
	border([Vector2(x0, y0 + 10.0), Vector2(x0, y1)], 6.0, wall, true, 2.5)
	border([Vector2(x0 + 12.0, y1), Vector2(x1 - 16.0, y1)], 6.0, wall, true, 2.5)
	border([Vector2(x1, y1 - 12.0), Vector2(x1, y0)], 6.0, wall, true, 2.5)
	border([Vector2(x1, y0), Vector2(x0 + 14.0, y0)], 6.0, wall, true, 2.5)
	# beyond the borders: deep wood so the camera never sees the edge of the world
	var deep := ["Blood_Tree_Giant", "Blood_Tree_A", "Blood_Tree_B", "Blood_Thicket"]
	_screen_scatter(deep, 34, Rect2(x1 + 2.0, y0 - 10.0, 18.0, y1 - y0 + 20.0), 5.5)
	_screen_scatter(deep, 34, Rect2(x0 - 20.0, y0 - 18.0, x1 - x0 + 40.0, 16.0), 5.5)
	_screen_scatter(deep, 24, Rect2(x0 - 18.0, y0, 14.0, y1 - y0), 5.5)
	_screen_scatter(deep, 24, Rect2(x0, y1 + 3.0, x1 - x0, 14.0), 5.5)


## scatter() in a screen rectangle (the composer's Rect2 is in world space).
func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var name: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(name, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.25), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- monsters (about 50 in 10 packs)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["road_south", Vector2(-38, -48), ["thornling"], 4],
		["logging_camp", Vector2(-24, -22), ["thornling", "briar_spitter"], 5],
		["road_mid", Vector2(-12, -12), ["blood_ravager"], 3],
		["west_wood", Vector2(-38, 4), ["thornling", "rootbound_druid"], 5],
		["wardens", Vector2(24, -34), ["thornling", "briar_spitter", "rootbound_druid"], 6],
		["east_wood", Vector2(36, 8), ["blood_ravager", "thornling"], 5],
		["sap_road", Vector2(-14, 26), ["briar_spitter", "thornling"], 5],
		["rotmire_road", Vector2(-32, 46), ["thornling", "rootbound_druid"], 5],
		["hollow_road", Vector2(26, 42), ["blood_ravager", "briar_spitter"], 5],
		["north_wood", Vector2(8, 54), ["blood_ravager", "thornling"], 6],
	]
	for p in list:
		var en: Array[String] = []
		en.assign(p[2])
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), en, int(p[3]), 3.0, {"rare_chance": 0.12 if p[0] in ["north_wood", "wardens"] else 0.07})


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	for line in [ROAD, NW, NE, EAST]:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			for t in 8:
				var p := a.lerp(b, float(t) / 7.0)
				c.occupy(S(p.x, p.y), 3.5)
	var field := Rect2(AREA.position + Vector2(4, 4), AREA.size - Vector2(8, 8))
	_screen_scatter(["Blood_Tree_A", "Blood_Tree_B"], 44, field, 6.5, {"col": {}})
	_screen_scatter(["Blood_Tree_Giant"], 6, field, 12.0, {"col": {}})
	_screen_scatter(["Blood_Thicket"], 14, field, 6.0, {"col": {}})
	_screen_scatter(["Blood_Rock_Moss"], 14, field, 4.5, {"col": {}})
	_screen_scatter(["Blood_Log", "Blood_Stump"], 20, field, 3.5, {"col": {}})
	_screen_scatter(["Blood_Roots"], 26, field, 3.0, none)
	_screen_scatter(["Blood_Fungus_A", "Blood_Fungus_B"], 28, field, 3.0, none)
	_screen_scatter(["Bones"], 10, field, 3.0, none)
	# a few glowing fungus clusters carry a light (the area cap is 12 dynamic lights)
	for v in [Vector2(-30, 12), Vector2(18, -40), Vector2(28, 26), Vector2(-20, 52), Vector2(40, -2)]:
		var p := S(v.x, v.y)
		c.prop("Blood_Fungus_B", p, c.rng.randf() * 360.0, 1.1, {"none": true})
		c.light(p + Vector3(0, 0.8, 0), 0.9, 5.0, FUNGUS, false)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("bloodsoil", S(0, 0), Vector2(150, 180), DOWN)
	for i in 16:
		var p := S(c.rng.randf_range(-50.0, 50.0), c.rng.randf_range(-65.0, 65.0))
		c.ground(["moss", "moss", "earth"][i % 3], p, Vector2(c.rng.randf_range(14.0, 26.0), c.rng.randf_range(12.0, 22.0)),
			c.rng.randf() * 90.0, 1, 5.0)
	c.ground("moss", S(BLOOM.x, BLOOM.y), Vector2(30, 28), DOWN + 10.0, 2, 6.0)
	c.ground("sap", S(BLOOM.x, BLOOM.y), Vector2(9, 8), DOWN - 15.0, 3, 2.4)
	c.ground("earth", S(-30, -28), Vector2(20, 18), DOWN + 5.0, 2, 4.0)
	c.ground("moss", S(32, -26), Vector2(20, 20), DOWN, 2, 4.0)
	for line in [ROAD, NW, NE, EAST]:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			c.path("leaf_path", S(a.x, a.y), S(b.x, b.y), 4.4, 2, 1.5)
