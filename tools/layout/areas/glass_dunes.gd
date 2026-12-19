extends RegionComposition
## FP-11e: the Glass Dunes (REGION_EMBER_WASTE §4.2), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- glass_dunes --fresh
##
## 112 × 144 m of dune sea below Emberrest's shelf, levels 16–17. Basalt ridges split it into valleys, and the red
## wind blows down them. Screen directions (north = up):
##   north       the stair down from Emberrest's dune gate
##   north-west  the sand-wyrm's skull: the waypoint
##   centre      the rib bowl, a ring of the wyrm's ribs: the Red Wind (three turning storm lanes, three waves, then
##               the valve "Bank the wind-forge"), its reward chest
##   north/south two sandstorm lanes across the valleys; a gust lane on the road east
##   east        a pass between the spires: the way into the Brass Graveyard
##   south-east  a vent fissure in the basalt: four heat vents erupting in turns
##   south       the basalt stair down to the Underforge (sealed with slag until FP-11f)
##   south-west  the glass field; behind it the glass-sealed cache (S4), its cooling valve hidden in the north-east
## About fifty monsters in ten packs, plus the event's waves.

const SCENE := "res://scenes/world/glass_dunes.tscn"
const AREA_SCRIPT := "res://scripts/world/glass_dunes.gd"
const ROOT_NAME := "GlassDunes"
const SEED := 1617
const AREA_SCRIPT_CLASS := preload("res://scripts/world/glass_dunes.gd")

const AREA := Rect2(-56, -72, 112, 144)
const ENTRY := Vector2(0, 64)
const SKULL := Vector2(-24, 42)
const BOWL := Vector2(2, 6)
const BOWL_R := 15.0
const GRAVE := Vector2(52, -4)
const STAIR := Vector2(6, -66)
const FISSURE := Vector2(30, -40)
const CACHE := Vector2(-46, -52)
const CACHE_VALVE := Vector2(44, 50)
## The roads (screen points): entry → bowl → the east pass; bowl → the south stair.
const ROAD_N := [ENTRY, Vector2(-6, 40), Vector2(BOWL.x, BOWL.y + BOWL_R)]
const ROAD_E := [Vector2(BOWL.x + BOWL_R, BOWL.y), Vector2(30, 0), GRAVE]
const ROAD_S := [Vector2(BOWL.x, BOWL.y - BOWL_R), Vector2(-4, -36), STAIR]
const EVENT := "glass_dunes_red_wind"


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := WASTE.duplicate()
	look.merge(screen_bounds(AREA, 8.0))
	c.look(look)
	_entry()
	_skull()
	_bowl()
	_exits()
	_storms()
	_fissure()
	_cache()
	_roads()
	_ridges()
	_packs()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- north: the way down from Emberrest
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y - 2.0), DOWN)
	c.spawn("from_emberrest", S(ENTRY.x, ENTRY.y - 2.0), DOWN)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y + 4.5), UP, {"target_area": "emberrest", "target_spawn": "from_dunes",
		"label": "Emberrest (the dune gate)", "model": "none"})
	c.prop("Waste_Temple_Stairs", S(ENTRY.x, ENTRY.y + 5.5), UP + 180.0, 1.2, {"none": true})
	for s in [-1.0, 1.0]:
		c.prop("Waste_Basalt_Columns", S(ENTRY.x + s * 6.5, ENTRY.y + 4.0), c.rng.randf() * 360.0, 1.1)
	c.prop("Village_Signpost", S(ENTRY.x + 3.5, ENTRY.y - 1.0), DOWN + 15.0, 0.9)
	c.occupy(S(ENTRY.x, ENTRY.y), 5.5)


# ----------------------------------------------------------------- north-west: the wyrm's skull and the waypoint
func _skull() -> void:
	c.begin("WyrmSkull")
	var sk := S(SKULL.x, SKULL.y)
	c.prop("Waste_Wyrm_Skull", sk, RIGHT - 20.0, 1.6)
	c.prop("Waste_Wyrm_Ribs", S(SKULL.x - 9.0, SKULL.y + 4.0), RIGHT + 30.0, 1.0)
	c.occupy(sk, 5.0)
	var wp := S(SKULL.x + 6.5, SKULL.y - 3.0)
	c.point(LayoutPoint.Kind.WAYPOINT, wp, LayoutComposer.face(wp, S(BOWL.x, BOWL.y)))
	c.occupy(wp, 3.0)
	c.point(LayoutPoint.Kind.SIGN, S(SKULL.x + 2.0, SKULL.y + 4.5), DOWN, {"label": "Read the brass plate",
		"text": "HERE THE WYRM WAS MADE TO SERVE THE FURNACE. – nailed to the skull in Concord brass. Under it, scratched by a later hand: and here it stopped."})


# ----------------------------------------------------------------- centre: the rib bowl and the Red Wind
func _bowl() -> void:
	c.begin("RibBowl")
	var ctr := S(BOWL.x, BOWL.y)
	# the wyrm's ribs round the bowl, arches leaning in, gaps for the three roads (north 90°, east 0°, south 270°)
	for i in 12:
		var a := 360.0 * float(i) / 12.0 + 15.0
		if _near_angle(a, [90.0, 0.0, 270.0], 16.0):
			continue
		var p := P(a, BOWL_R + 1.5, BOWL)
		c.prop("Waste_Wyrm_Ribs", p, LayoutComposer.face(p, ctr) + 90.0, c.rng.randf_range(0.9, 1.1), {"none": true})
		c.occupy(p, 2.5)
	c.prop("Waste_Obsidian_Shards", S(BOWL.x - 3.0, BOWL.y + 2.0), 30.0, 0.7)
	var ev := c.marker(LayoutEvent.new(), "Event_RedWind", ctr, DOWN, {"event_id": EVENT, "radius": 12.0,
		"wave_delay": 2.5, "reward_chest": false,
		"start_text": "The ribs begin to sing. Out of the south the red wind comes, and it is not alone.",
		"done_text": "The last of them falls back into the sand. Bank the wind-forge before the red wind grinds the bowl to glass."}) as LayoutEvent
	var waves := [
		[["cinder_construct", "dune_stalker"], 7, 0],
		[["dune_stalker", "sun_acolyte", "cinder_husk"], 8, 0],
		[["cinder_construct", "forgewright", "dune_stalker"], 9, 1],
	]
	for i in waves.size():
		var w: Array = waves[i]
		var each := int(w[1]) / 3
		for k in 3:
			var a: float = AREA_SCRIPT_CLASS.LANE_ANGLES[k] + 60.0
			var n := each + (int(w[1]) % 3 if k == 0 else 0)
			c.wave(ev, P(a, 9.0, BOWL), {"encounter_id": "red_wind_wave_%d" % (i + 1), "enemies": E(w[0]), "count": n,
				"rarity": int(w[2]) if k == 0 else 0, "spread": Vector2(1.8, 1.8)})
	# the wind-forge: a valve on the bowl's rim, usable once the waves are beaten
	var valve := P(200.0, BOWL_R - 2.5, BOWL)
	c.point(LayoutPoint.Kind.SWITCH, valve, LayoutComposer.face(valve, ctr), {"style": LayoutPoint.SwitchStyle.VALVE,
		"flag": AREA_SCRIPT_CLASS.BANKED, "label": "Bank the wind-forge", "requires_flag": EVENT,
		"locked_text": "The valve wheel is too hot to hold while the red wind howls. Survive it first.",
		"text": "The wheel screams round. Under the bowl the old wind-forge sighs, and the red wind falls still."})
	c.prop("Waste_Pipes", P(200.0, BOWL_R + 0.2, BOWL), LayoutComposer.face(P(200.0, BOWL_R + 0.2, BOWL), ctr), 0.8)
	c.light(P(200.0, BOWL_R - 3.0, BOWL) + Vector3(0, 2.0, 0), 1.0, 6.0, FORGEFIRE)
	c.occupy(valve, 2.0)
	c.occupy(ctr, BOWL_R)


static func _near_angle(a: float, list: Array, tol: float) -> bool:
	for b in list:
		if absf(wrapf(a - float(b), -180.0, 180.0)) < tol:
			return true
	return false


# ----------------------------------------------------------------- east: the pass to the Brass Graveyard; south: the Underforge stair
func _exits() -> void:
	c.begin("GraveyardPass")
	var g := S(GRAVE.x, GRAVE.y)
	c.point(LayoutPoint.Kind.PORTAL, S(GRAVE.x + 2.5, GRAVE.y), RIGHT + 180.0, {"target_area": "brass_graveyard",
		"target_spawn": "from_dunes", "label": "The Brass Graveyard", "model": "none"})
	c.spawn("from_graveyard", S(GRAVE.x - 4.0, GRAVE.y), LEFT + 180.0)
	c.prop("Waste_Gear_Giant", S(GRAVE.x - 1.0, GRAVE.y + 6.0), LEFT + 20.0, 1.1)
	c.prop("Waste_Rock_Spire", S(GRAVE.x - 1.0, GRAVE.y - 7.5), 30.0, 1.1)
	c.prop("Village_Signpost", S(GRAVE.x - 5.0, GRAVE.y - 3.0), LEFT + 200.0, 0.9)
	c.occupy(g, 5.0)
	c.begin("UnderforgeStair")
	var st := S(STAIR.x, STAIR.y)
	c.prop("Waste_Temple_Stairs", st, UP, 1.3, {"none": true})
	for s in [-1.0, 1.0]:
		c.prop("Waste_Basalt_Columns", S(STAIR.x + s * 6.0, STAIR.y - 1.0), c.rng.randf() * 360.0, 1.2)
	# FP-11f replaces this sign with the portal down into the Underforge
	c.point(LayoutPoint.Kind.SIGN, S(STAIR.x, STAIR.y + 3.0), DOWN, {"label": "Look down the stair",
		"text": "The basalt stair drops into the dark, into heat like an open oven. Hot slag has flowed over the lower steps and set. Not yet."})
	c.spawn("from_underforge", S(STAIR.x, STAIR.y + 6.0), DOWN + 180.0)
	c.light(st + Vector3(0, 1.0, 0), 1.4, 7.0, FORGEFIRE)
	c.occupy(st, 6.0)


# ----------------------------------------------------------------- the red wind in the valleys (at most 12 push hazards with the event's three)
func _storms() -> void:
	c.begin("Sandstorms")
	# the north valley: a band of driven sand across the road, blowing west (−Z faces screen-left: yaw RIGHT)
	var north := S(-4.0, 30.0)
	c.marker(LayoutHazard.new(), "Hazard_NorthValley", north, RIGHT, {"circle": false, "size": Vector2(7.0, 44.0),
		"kind": "sandstorm", "flow": 2.0})
	# a gust lane down the road east towards the pass (blowing back west, into the player's face)
	var a: Vector2 = ROAD_E[1]
	var b: Vector2 = ROAD_E[2]
	var mid := S((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)
	var dir := S(a.x - b.x, a.y - b.y)
	c.marker(LayoutHazard.new(), "Hazard_EastGust", mid, rad_to_deg(atan2(-dir.x, -dir.z)), {"circle": false,
		"size": Vector2(5.0, 16.0), "kind": "sandstorm", "flow": 3.5})
	# the south valley: blowing east (yaw LEFT)
	var south := S(-2.0, -34.0)
	c.marker(LayoutHazard.new(), "Hazard_SouthValley", south, LEFT, {"circle": false, "size": Vector2(7.0, 48.0),
		"kind": "sandstorm", "flow": 2.5})
	# a dust devil over the glass field (round: pushes along its −Z, a drifting whirl of sand)
	var field := S(-30.0, -28.0)
	c.marker(LayoutHazard.new(), "Hazard_GlassField", field, DOWN + 30.0, {"circle": true, "size": Vector2(12.0, 12.0),
		"kind": "sandstorm", "flow": 2.0})
	c.ground("waste_ash", north, Vector2(46.0, 9.0), RIGHT + 90.0, 2, 3.0)
	c.ground("waste_ash", south, Vector2(50.0, 9.0), LEFT + 90.0, 2, 3.0)


# ----------------------------------------------------------------- south-east: the vent fissure (four heat vents firing in turns)
func _fissure() -> void:
	c.begin("VentFissure")
	var a := S(FISSURE.x - 9.0, FISSURE.y + 4.0)
	var b := S(FISSURE.x + 9.0, FISSURE.y - 4.0)
	for i in 4:
		var p := a.lerp(b, (float(i) + 0.5) / 4.0)
		c.prop("Waste_Heat_Vent", p, c.rng.randf() * 360.0, 1.0, {"none": true})
		c.marker(LayoutHazard.new(), "Hazard_Vent", p, 0.0, {"circle": true, "size": Vector2(2.6, 2.6), "kind": "heat_vent",
			"period": 4.0, "phase": float(i) * 1.0})
		c.occupy(p, 1.8)
	var d := b - a
	c.ground("lava_crust", (a + b) * 0.5, Vector2(5.0, d.length() + 4.0), rad_to_deg(atan2(d.x, d.z)), 2, 1.5)
	c.ground("basalt", (a + b) * 0.5, Vector2(14.0, d.length() + 10.0), rad_to_deg(atan2(d.x, d.z)), 1, 3.0)
	for s in [-1.0, 1.0]:
		c.prop("Waste_Basalt_Columns", S(FISSURE.x + s * 12.0, FISSURE.y - s * 5.0), c.rng.randf() * 360.0, 1.0)
	c.light(S(FISSURE.x, FISSURE.y) + Vector3(0, 1.2, 0), 1.2, 9.0, FORGEFIRE)


# ----------------------------------------------------------------- south-west: the glass-sealed cache (S4) and its cooling valve
func _cache() -> void:
	c.begin("GlassCache")
	var door := S(CACHE.x, CACHE.y)
	var yaw := LayoutComposer.face(door, S(BOWL.x, BOWL.y))
	c.door(LayoutDoor.Model.IRON, door, yaw, E(["glass_dunes_cache"]),
		"An iron door with dune glass poured hot over its seams and set hard. Somewhere a cooling valve must still hold the seal.",
		"Far behind you a valve shudders shut. The glass over the iron door crazes, cracks and falls away.")
	for s in [-1.0, 1.0]:
		c.prop("Waste_Temple_Wall", LayoutComposer.at(door, yaw, Vector3(s * 3.7, 0, -3.4)), yaw + 90.0, 0.95)
	c.prop("Waste_Temple_Wall", LayoutComposer.at(door, yaw, Vector3(0, 0, -6.9)), yaw, 1.15)
	c.prop("Waste_Gears_Scatter", LayoutComposer.at(door, yaw, Vector3(0, 0, -4.0)), yaw + 30.0, 0.8, {"none": true})
	for s in [-1.0, 1.0]:
		c.point(LayoutPoint.Kind.CHEST, LayoutComposer.at(door, yaw, Vector3(s * 1.6, 0, -5.2)), yaw)
	c.light(LayoutComposer.at(door, yaw, Vector3(0, 2.2, -4.0)), 0.8, 5.0, Color(0.75, 0.9, 1.0), false)
	c.occupy(LayoutComposer.at(door, yaw, Vector3(0, 0, -3.5)), 6.0)
	c.pack("cache_guard", LayoutComposer.at(door, yaw, Vector3(0, 0, 8.0)), E(["dune_stalker", "cinder_construct"]), 4, 3.0,
		{"rare_chance": 0.3, "min_magic": 2})
	var v := S(CACHE_VALVE.x, CACHE_VALVE.y)
	c.point(LayoutPoint.Kind.SWITCH, v, LayoutComposer.face(v, S(BOWL.x, BOWL.y)), {"style": LayoutPoint.SwitchStyle.VALVE,
		"flag": "glass_dunes_cache", "label": "Close the cooling valve",
		"text": "The wheel turns stiffly. Far to the south-west something glassy cracks, loud as ice on a river."})
	c.prop("Waste_Obsidian_Shards", v + S(3.0, 1.5), 40.0, 0.9)
	c.prop("Waste_Rock_Spire", v + S(-3.5, 4.0), 10.0, 0.8)
	c.occupy(v, 3.0)


# ----------------------------------------------------------------- the roads: old flagstones half under the sand
func _roads() -> void:
	c.begin("Roads")
	for road in [ROAD_N, ROAD_E, ROAD_S]:
		for i in road.size() - 1:
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			c.path("sun_flagstone", S(a.x, a.y), S(b.x, b.y), 4.5, 2, 2.2)
			for t in 6:
				var q := a.lerp(b, float(t) / 5.0)
				c.occupy(S(q.x, q.y), 3.0)


# ----------------------------------------------------------------- basalt ridges between the valleys
func _ridges() -> void:
	c.begin("Ridges")
	for r in [[Vector2(-52, 16), Vector2(-18, 20)], [Vector2(22, 22), Vector2(50, 16)], [Vector2(-50, -14), Vector2(-16, -20)],
			[Vector2(18, -18), Vector2(48, -24)]]:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var n := int(a.distance_to(b) / 5.0)
		for k in n:
			var q := a.lerp(b, (float(k) + c.rng.randf_range(0.3, 0.7)) / float(n))
			var p := S(q.x, q.y + c.rng.randf_range(-1.5, 1.5))
			if not c.is_free(p, 2.0):
				continue
			var piece := "Waste_Rock_Spire" if c.rng.randf() < 0.25 else "Waste_Basalt_Columns"
			c.prop(piece, p, c.rng.randf() * 360.0, c.rng.randf_range(0.9, 1.25))
		# ragged basalt underfoot: overlapping patches along the ridge, not one strip
		for k in n:
			var q := a.lerp(b, (float(k) + 0.5) / float(n))
			c.ground("basalt", S(q.x + c.rng.randf_range(-2.0, 2.0), q.y + c.rng.randf_range(-2.5, 2.5)),
				Vector2(c.rng.randf_range(7.0, 11.0), c.rng.randf_range(6.0, 9.0)), c.rng.randf() * 90.0, 1, 3.0)


# ----------------------------------------------------------------- monsters (about fifty; the cache guard above)
func _packs() -> void:
	c.begin("Packs")
	var list := [
		["entry_dunes", Vector2(12, 50), ["dune_stalker", "cinder_husk"], 4],
		["skull_valley", Vector2(-34, 30), ["dune_stalker", "sun_acolyte"], 5],
		["north_glass", Vector2(30, 36), ["cinder_construct", "sun_acolyte"], 5],
		["east_road", Vector2(32, 8), ["dune_stalker", "cinder_construct", "forgewright"], 5],
		["west_dunes", Vector2(-36, 2), ["cinder_husk", "sun_acolyte"], 5],
		["glass_field", Vector2(-26, -38), ["cinder_construct", "forgewright"], 4],
		["south_road", Vector2(-10, -46), ["dune_stalker", "sun_acolyte", "cinder_husk"], 5],
		["fissure", Vector2(34, -30), ["cinder_construct", "cinder_husk"], 5],
		["stair_guard", Vector2(16, -58), ["brass_sentinel", "sun_acolyte"], 4],
	]
	for p in list:
		var v: Vector2 = p[1]
		c.pack(p[0], S(v.x, v.y), E(p[2]), int(p[3]), 3.0, {"rare_chance": 0.08})


# ----------------------------------------------------------------- borders: spires and basalt round the dune sea
func _borders() -> void:
	c.begin("Borders")
	var x0 := AREA.position.x - 2.0
	var x1 := AREA.end.x + 2.0
	var y0 := AREA.position.y - 2.0
	var y1 := AREA.end.y + 2.0
	var rock := ["Waste_Rock_Spire", "Waste_Basalt_Columns", "Waste_Rock_Spire"]
	border([Vector2(x0, y1), Vector2(ENTRY.x - 7.0, y1)], 6.0, rock, true, 1.5)
	border([Vector2(ENTRY.x + 7.0, y1), Vector2(x1, y1)], 6.0, rock, true, 1.5)
	border([Vector2(x0, y0), Vector2(STAIR.x - 8.0, y0)], 6.0, rock, true, 1.5)
	border([Vector2(STAIR.x + 8.0, y0), Vector2(x1, y0)], 6.0, rock, true, 1.5)
	border([Vector2(x0, y0), Vector2(x0, y1)], 6.0, rock, true, 1.5)
	border([Vector2(x1, y0), Vector2(x1, GRAVE.y - 7.0)], 6.0, rock, true, 1.5)
	border([Vector2(x1, GRAVE.y + 7.0), Vector2(x1, y1)], 6.0, rock, true, 1.5)
	# beyond: more dunes and the far spires (visual only)
	for v in [Vector2(-20, 90), Vector2(20, 88), Vector2(-72, 30), Vector2(-74, -30), Vector2(74, 40), Vector2(72, -40),
			Vector2(-20, -92), Vector2(30, -90)]:
		var name: String = ["Waste_Dune", "Waste_Rock_Spire", "Waste_Dune"][c.rng.randi() % 3]
		c.prop(name, S(v.x, v.y), c.rng.randf() * 360.0, c.rng.randf_range(1.4, 2.0), {"none": true}, 0.0)


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var none := {"col": {"none": true}}
	var r := Rect2(AREA.position + Vector2(5, 5), AREA.size - Vector2(10, 10))
	_screen_scatter(["Waste_Dune"], 22, r, 10.0, none)
	_screen_scatter(["Waste_Obsidian_Shards"], 14, Rect2(-50, -50, 40, 32), 4.0, {"col": {}})
	_screen_scatter(["Waste_Obsidian_Shards"], 8, Rect2(18, 26, 34, 30), 4.0, {"col": {}})
	_screen_scatter(["Waste_Temple_Column_Fallen", "Waste_Brass_Wreck"], 6, r, 12.0, {"col": {}})
	_screen_scatter(["Waste_Wyrm_Ribs"], 3, r, 14.0, none)
	_screen_scatter(["Waste_Rock_Spire", "Waste_Basalt_Columns"], 8, r, 9.0, {"col": {}})
	_screen_scatter(["Waste_Gears_Scatter"], 8, r, 5.0, none)


func _screen_scatter(names: Array, count: int, r: Rect2, min_d: float, opts: Dictionary = {"col": {"none": true}}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		var piece: String = names[c.rng.randi() % names.size()]
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(piece, p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.2), opts.get("col", {}), 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- ground: warm sand, cool ash and basalt for contrast
func _ground() -> void:
	c.begin("Ground")
	c.ground("dune_sand", S(0, 0), Vector2(170, 200), DOWN)
	for i in 12:
		var p := S(c.rng.randf_range(-48.0, 48.0), c.rng.randf_range(-62.0, 62.0))
		c.ground(["waste_ash", "basalt", "waste_ash"][i % 3], p, Vector2(c.rng.randf_range(10.0, 20.0),
			c.rng.randf_range(8.0, 16.0)), c.rng.randf() * 90.0, 1, 4.0)
	c.ground("basalt", S(BOWL.x, BOWL.y), Vector2(BOWL_R * 2.0, BOWL_R * 2.0), DOWN + 12.0, 2, 4.0)
	c.ground("waste_ash", S(BOWL.x, BOWL.y), Vector2(BOWL_R * 1.3, BOWL_R * 1.3), DOWN + 40.0, 3, 3.0)
	c.ground("basalt", S(SKULL.x, SKULL.y), Vector2(14.0, 12.0), 20.0, 2, 3.0)
	c.ground("basalt", S(CACHE.x, CACHE.y), Vector2(16.0, 16.0), DOWN, 2, 3.0)
