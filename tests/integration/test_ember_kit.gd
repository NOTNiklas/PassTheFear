extends RefCounted
## FP-11b: the Ember Waste kit (blender/environment/build_ember_kit.py, KIT_REFERENCE.md §2c), its ground
## materials and light preset.
## The generic checks (catalogued, library materials only, the 5k prop budget, baked) run for the Waste_
## pieces in test_ashmark_kit; this test checks the set itself, its materials, that the catalog colliders
## leave the passages of the gate and the ruined wall open while their masonry blocks, the new GroundKit
## ids and the WASTE look (the "ember" gallery light).

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
const PIECES := ["Waste_Dune", "Waste_Rock_Spire", "Waste_Basalt_Columns", "Waste_Obsidian_Shards", "Waste_Temple_Wall",
	"Waste_Temple_Wall_Ruin", "Waste_Temple_Column", "Waste_Temple_Column_Fallen", "Waste_Gate_Arch", "Waste_Temple_Stairs",
	"Waste_Sun_Pillar", "Waste_Brass_Wreck", "Waste_Gear_Giant", "Waste_Gears_Scatter", "Waste_Pipes", "Waste_Valve",
	"Waste_Forge_Anvil", "Waste_Forge_Furnace", "Waste_Lava_Channel", "Waste_Lava_Pool", "Waste_Heat_Vent", "Waste_Wyrm_Ribs",
	"Waste_Wyrm_Skull"]
const WALK_THROUGH := ["Waste_Dune", "Waste_Gears_Scatter", "Waste_Lava_Channel", "Waste_Lava_Pool", "Waste_Heat_Vent",
	"Waste_Wyrm_Ribs"]
const MATERIALS := ["AM_Sandstone", "AM_SandRock", "AM_Basalt", "AM_Sand", "AM_Obsidian", "AM_BrassWorn", "AM_SootIron",
	"AM_SunBone", "AM_SunCloth", "AM_SunMarble", "AM_Lava", "AM_LavaCool", "AM_SunGlyph"]


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _stub() -> StubArea:
	var a := StubArea.new()
	runner.add_child(a)
	_stubs.append(a)
	a.props = Node3D.new()
	a.add_child(a.props)
	return a


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for i in 3:
		await runner.get_tree().physics_frame


func test_the_set_is_complete() -> void:
	runner.check(PIECES.size() >= 20, "%d Ember Waste pieces" % PIECES.size())
	for p in PIECES:
		runner.check(KitCatalog.has(p) and ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "%s built and catalogued" % p)
		runner.check(KitCatalog.collider(p).is_empty() == WALK_THROUGH.has(p),
			"%s: %s" % [p, "walk-through" if WALK_THROUGH.has(p) else "has a collider"])
	for m in MATERIALS:
		runner.check(ResourceLoader.exists(LIB + m + ".tres"), "library material %s" % m)
	var lava := load(LIB + "AM_Lava.tres") as StandardMaterial3D
	runner.check(lava != null and lava.emission_enabled and lava.emission.r > lava.emission.g * 3.0,
		"lava glows red-orange")
	var glyph := load(LIB + "AM_SunGlyph.tres") as StandardMaterial3D
	runner.check(glyph != null and glyph.emission_enabled and glyph.emission.r > glyph.emission.b, "the sun glyphs glow gold")
	var obs := load(LIB + "AM_Obsidian.tres") as StandardMaterial3D
	runner.check(obs != null and obs.roughness < 0.3, "obsidian is glassy")
	var brass := load(LIB + "AM_BrassWorn.tres") as StandardMaterial3D
	runner.check(brass != null and brass.metallic > 0.5 and brass.albedo_texture != null, "brass is textured metal")
	for tall in ["Waste_Rock_Spire", "Waste_Temple_Wall", "Waste_Temple_Column"]:
		runner.check(KitCatalog.occluder(tall), "%s fades for the camera" % tall)


func test_colliders_keep_the_passages_open() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	a.kit_prop("Waste_Gate_Arch", Vector3(0, 0, 0))
	a.kit_prop("Waste_Temple_Wall_Ruin", Vector3(30, 0, 0))
	a.kit_prop("Waste_Temple_Column", Vector3(60, 0, 0))
	a.kit_prop("Waste_Wyrm_Ribs", Vector3(90, 0, 0))
	a.kit_prop("Waste_Lava_Channel", Vector3(120, 0, 0))
	a.kit_prop("Waste_Gate_Arch", Vector3(0, 0, 40), PI / 2)
	a.kit_prop("Waste_Brass_Wreck", Vector3(150, 0, 0))
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(not hits.call(Vector3(0, 1, 0)) and not hits.call(Vector3(2.2, 1, 0)), "the gate's 5 m passage is open")
	runner.check(hits.call(Vector3(-3.6, 1, 0)) and hits.call(Vector3(3.6, 1, 0)), "its pylons block")
	runner.check(not hits.call(Vector3(30.3, 1, 0)), "the ruined wall's gap is open")
	runner.check(hits.call(Vector3(28.1, 1, 0)) and hits.call(Vector3(32.2, 1, 0)), "its stubs block")
	runner.check(hits.call(Vector3(60, 1, 0)) and not hits.call(Vector3(61.2, 1, 0)), "a column blocks its shaft only")
	runner.check(not hits.call(Vector3(90, 1, 0)), "the wyrm's ribcage is walk-through")
	runner.check(not hits.call(Vector3(120, 0.5, 0)), "a lava channel does not block (its burn hazard does the work)")
	runner.check(not hits.call(Vector3(0, 1, 40)) and hits.call(Vector3(0, 1, 40 + 3.6)), "a turned gate turns its pylons")
	runner.check(hits.call(Vector3(150, 1, 0)), "the wreck blocks")
	await _cleanup()


func test_ground_and_light() -> void:
	for id in ["dune_sand", "waste_ash", "basalt", "lava_crust", "sun_flagstone"]:
		runner.check(GroundKit.has(id), "ground id %s" % id)
		var m := GroundKit.material(id)
		runner.check(m != null and m.get_shader_parameter("albedo_tex") != null, "%s has its texture" % id)
	for tex in ["dunesand", "basalt", "lavacrust"]:
		for map in ["C", "N"]:
			var p := "res://assets/environment/ground/T_Ground_%s_%s.png" % [tex, map]
			var t := load(p) as Texture2D
			runner.check(t != null and t.get_image().has_mipmaps(), "%s imported with mipmaps" % p.get_file())
	var crust := GroundKit.material("lava_crust")
	runner.check(crust.get_shader_parameter("emission_tex") != null and float(crust.get_shader_parameter("emission_energy")) >= 1.0,
		"the lava crust's seams glow")
	var e: Dictionary = RegionComposition.WASTE
	for k in ["background_color", "fog_color", "fog_density", "ambient_color", "ambient_energy", "sun_color", "sun_energy",
			"sun_rotation"]:
		runner.check(e.has(k), "WASTE look has %s" % k)
	var sun: Color = e["sun_color"]
	runner.check(sun.r > sun.b + 0.3 and float(e["sun_energy"]) >= RegionComposition.SUNKEN["sun_energy"],
		"a hard, warm desert sun")
	runner.check(RegionComposition.FORGEFIRE.r > RegionComposition.FORGEFIRE.b * 3.0, "forge light is fire-coloured")
