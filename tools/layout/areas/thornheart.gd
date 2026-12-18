extends RegionComposition
## FP-09g: The Thornheart (REGION_BLOODWOOD §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- thornheart --fresh
##
## The heart of the Bloodwood, level 10, about 64 × 96 m. Screen directions (north = up):
##   south      the root tunnel up from the Hollow Root, the waypoint
##   approach   a climbing path between blood trees and two packs
##   north      a round clearing walled in living thorn. Its gate (THORN) opens to the Heartwood Ember and
##              the Thornheart Seed together. Inside, the Thornheart beats (hero prop, pulsing light; the area
##              script drives the beat) and the Mother of the Thornheart waits (3 phases). Engaging seals the
##              gate; her defeat sets thornheart_defeated and opens the way home to Thornwatch.

const SCENE := "res://scenes/world/thornheart.tscn"
const AREA_SCRIPT := "res://scripts/world/thornheart.gd"
const ROOT_NAME := "Thornheart"
const SEED := 6121

const AREA := Rect2(-32, -50, 64, 96)
const ENTRY := Vector2(0, -44)
const CLEARING := Vector2(0, 22)
const RING_R := 17.0
const PATH := [ENTRY, Vector2(-9, -30), Vector2(7, -16), Vector2(0, CLEARING.y - RING_R)]
const SAP := Color(1.0, 0.2, 0.16)


func compose(comp: LayoutComposer) -> void:
	c = comp
	var look := BLOODWOOD.duplicate()
	look.merge({"fog_color": Color(0.16, 0.05, 0.05), "fog_density": 0.026, "ambient_color": Color(0.42, 0.3, 0.3),
		"sun_energy": 0.55}, true)
	look.merge(screen_bounds(AREA, 2.0))
	c.look(look)
	_entry()
	_clearing()
	_approach()
	_borders()
	_dressing()
	_ground()


static func E(ids: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(ids)
	return out


# ----------------------------------------------------------------- south: the root tunnel in
func _entry() -> void:
	c.begin("Entry")
	c.spawn("default", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.spawn("from_hollow_root", S(ENTRY.x, ENTRY.y + 3.0), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(ENTRY.x, ENTRY.y - 3.5), DOWN, {"target_area": "hollow_root",
		"target_spawn": "from_thornheart", "label": "The Hollow Root", "model": "none"})
	c.prop("Root_Arch", S(ENTRY.x, ENTRY.y - 3.0), DOWN, 1.2, {"fade": true})
	c.light(S(ENTRY.x, ENTRY.y - 3.0) + Vector3(0, 2.0, 0), 1.0, 6.0, SAP, false)
	c.point(LayoutPoint.Kind.WAYPOINT, S(ENTRY.x + 8.0, ENTRY.y + 4.0), DOWN)
	c.occupy(S(ENTRY.x + 8.0, ENTRY.y + 4.0), 3.0)
	c.occupy(S(ENTRY.x, ENTRY.y), 6.0)
	c.ground("bloodsoil", S(ENTRY.x + 3.0, ENTRY.y + 2.0), Vector2(18, 12), DOWN, 2, 3.0)


# ----------------------------------------------------------------- the path up and its two packs
func _approach() -> void:
	c.begin("Approach")
	for i in PATH.size() - 1:
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[i + 1]
		c.path("bloodsoil", S(a.x, a.y), S(b.x, b.y), 6.0, 1, 1.5)
		for t in 8:
			var q := a.lerp(b, float(t) / 7.0)
			c.occupy(S(q.x, q.y), 3.0)
	c.pack("approach_low", S(-8.0, -27.0), E(["thornling", "blood_ravager", "briar_spitter"]), 5, 3.0,
		{"rare_chance": 0.12, "min_magic": 1})
	c.pack("approach_high", S(6.0, -12.0), E(["rootbound_druid", "sporebloat", "thornling"]), 6, 3.0,
		{"rare_chance": 0.18, "min_magic": 1})
	# a shrine beside the last bend, before the gate
	var sh := Vector2(-11, -10)
	c.point(LayoutPoint.Kind.SHRINE, S(sh.x, sh.y), DOWN)
	c.prop("Blood_Standing_Stone", S(sh.x + 2.4, sh.y + 2.0), DOWN + 20.0, 0.9)
	c.light(S(sh.x, sh.y) + Vector3(0, 1.6, 0), 1.1, 6.0, Color(0.85, 0.9, 1.0), false)
	c.occupy(S(sh.x, sh.y), 4.0)


# ----------------------------------------------------------------- the clearing, the heart and the Mother
func _clearing() -> void:
	c.begin("Clearing")
	var ctr := S(CLEARING.x, CLEARING.y)
	var n := 18
	for i in n:
		if i == 0:
			continue
		var p := P(270.0 + 360.0 * float(i) / float(n), RING_R, CLEARING)
		c.prop("Blood_Thorn_Wall", p, LayoutComposer.face(p, ctr), c.rng.randf_range(1.0, 1.12), {"fade": true})
	var gate := P(270.0, RING_R, CLEARING)
	var none: Array[String] = []
	c.door(LayoutDoor.Model.THORN, gate, LayoutComposer.face(gate, ctr), none,
		"A wall of living thorn, older than Thornwatch. It answers only to fire from the heart of the forest – and to its own seed.",
		"The Heartwood Ember flares; the thorns know the seed and unknot, one by one.",
		"heartwood_ember,thornheart_seed")
	c.occupy(gate, 4.0)
	# the Thornheart against the north curve, roots running out across the floor
	var heart := Vector2(CLEARING.x, CLEARING.y + 9.0)
	c.prop("prop:thornheart", S(heart.x, heart.y), DOWN, 1.3, {"r": 2.2, "h": 5.0})
	c.occupy(S(heart.x, heart.y), 4.0)
	for k in 6:
		c.prop("Blood_Roots", P(200.0 + 28.0 * k, 4.5, heart), c.rng.randf() * 360.0, c.rng.randf_range(1.1, 1.4),
			{"none": true})
	c.ground("sap", S(heart.x, heart.y - 2.0), Vector2(10, 6), DOWN, 3, 2.0)
	for k in 4:
		var g := P(45.0 + 90.0 * k, RING_R - 3.0, CLEARING)
		c.prop(["Blood_Fungus_A", "Blood_Fungus_B"][k % 2], g, c.rng.randf() * 360.0, 1.2, {"none": true})
		c.light(g + Vector3(0, 0.8, 0), 0.8, 5.0, FUNGUS, false)
	for v in [Vector2(-9, 6), Vector2(8, -4), Vector2(-5, -9)]:
		c.prop("Bones", S(CLEARING.x + v.x, CLEARING.y + v.y), c.rng.randf() * 360.0, 1.0, {"none": true})
	var boss := c.marker(LayoutBoss.new(), "Boss_ThornMother", S(CLEARING.x, CLEARING.y + 2.0), DOWN, {
		"enemy_id": "thorn_mother", "level_bonus": 1, "seal_point": gate, "seal_width": 9.0, "seal_yaw": 45.0,
		"return_target": "thornwatch", "return_spawn": "default", "return_label": "Return to Thornwatch",
		"return_point": S(CLEARING.x - 6.0, CLEARING.y - 8.0), "defeat_flag": "thornheart_defeated"})
	c.occupy(boss.position, 5.0)
	c.occupy(ctr, RING_R + 2.0)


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
	border([Vector2(x1, y1), Vector2(x1, y0)], 6.0, wall, true, 2.5)
	border([Vector2(x1, y0), Vector2(x0, y0)], 6.0, wall, true, 2.5)


func _scatter(names: Array, count: int, r: Rect2, min_d: float, col: Dictionary = {"none": true}) -> void:
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 30:
		tries += 1
		var p := S(c.rng.randf_range(r.position.x, r.end.x), c.rng.randf_range(r.position.y, r.end.y))
		if not c.is_free(p, min_d * 0.5):
			continue
		c.prop(names[c.rng.randi() % names.size()], p, c.rng.randf() * 360.0, c.rng.randf_range(0.85, 1.2), col, 0.0)
		c.occupy(p, min_d * 0.5)
		placed += 1


# ----------------------------------------------------------------- dressing
func _dressing() -> void:
	c.begin("Dressing")
	var field := Rect2(AREA.position + Vector2(3, 3), AREA.size - Vector2(6, 6))
	_scatter(["Blood_Tree_A", "Blood_Tree_B", "Blood_Tree_Giant"], 20, field, 7.0, {})
	_scatter(["Blood_Thicket"], 8, field, 5.0, {})
	_scatter(["Blood_Stump", "Blood_Log"], 10, field, 3.5, {})
	_scatter(["Blood_Roots"], 14, field, 3.0)
	_scatter(["Blood_Fungus_A", "Blood_Fungus_B"], 16, field, 2.6)
	_scatter(["Blood_Reeds"], 20, field, 2.2)
	for v in [Vector2(-22, -36), Vector2(22, -24), Vector2(-24, 0)]:
		c.prop("Blood_Fungus_B", S(v.x, v.y), 0.0, 1.1, {"none": true})
		c.light(S(v.x, v.y) + Vector3(0, 0.8, 0), 0.8, 5.0, FUNGUS, false)


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("moss", S(0, 0), Vector2(100, 130), DOWN)
	c.ground("bloodsoil", S(CLEARING.x, CLEARING.y), Vector2(RING_R * 2.2, RING_R * 2.2), DOWN, 2, 4.0)
	for i in 8:
		var p := S(c.rng.randf_range(-26.0, 26.0), c.rng.randf_range(-44.0, 0.0))
		c.ground(["earth", "bog", "bloodsoil"][i % 3], p, Vector2(c.rng.randf_range(8.0, 14.0), c.rng.randf_range(7.0, 12.0)),
			c.rng.randf() * 90.0, 1, 3.5)
