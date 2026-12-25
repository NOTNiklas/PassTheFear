extends RefCounted
## FP-14b: the Heart kit (blender/environment/build_heart_kit.py, KIT_REFERENCE.md §2f), its ground materials and
## light preset.
## The generic checks (catalogued, library materials only, the 5k prop budget, baked) run for the Heart_ pieces in
## test_ashmark_kit; this test checks the set itself, its glowing materials, that the catalog colliders leave the
## rib, the rib cage and the Heart Gate passable while their roots and piers block, the new GroundKit ids and the
## HEARTDEEP look (the "heart" gallery light).

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
const PIECES := ["Heart_Rock", "Heart_Wall", "Heart_Chamber_Wall", "Heart_Rib", "Heart_Ribcage", "Heart_Spine",
	"Heart_Skull", "Heart_Fossil_Shell", "Heart_Vein_Pillar", "Heart_Vein_Root", "Heart_Vein_Clamp",
	"Heart_Ember_Crystal", "Heart_Ash_Mound", "Heart_Obelisk", "Heart_Altar", "Heart_Gate", "Heart_Stairs",
	"Heart_Inversion", "Heart_Pod", "Heart_Core"]
const WALK_THROUGH := ["Heart_Vein_Root", "Heart_Ash_Mound", "Heart_Inversion"]
const MATERIALS := ["AM_HeartStone", "AM_HeartStoneDark", "AM_HeartBone", "AM_HeartAsh", "AM_HeartBasalt",
	"AM_HeartSinew", "AM_HeartGilt", "AM_HeartEmber", "AM_HeartCore", "AM_HeartPale"]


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
	runner.check(PIECES.size() >= 20, "%d Heart pieces" % PIECES.size())
	for p: String in PIECES:
		runner.check(KitCatalog.has(p) and ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "%s built and catalogued" % p)
		runner.check(KitCatalog.collider(p).is_empty() == WALK_THROUGH.has(p),
			"%s: %s" % [p, "walk-through" if WALK_THROUGH.has(p) else "has a collider"])
	for m: String in MATERIALS:
		runner.check(ResourceLoader.exists(LIB + m + ".tres"), "library material %s" % m)
	var ember := load(LIB + "AM_HeartEmber.tres") as StandardMaterial3D
	runner.check(ember != null and ember.emission_enabled and ember.emission.r > ember.emission.b * 3.0, "the veins glow ember-orange")
	var core := load(LIB + "AM_HeartCore.tres") as StandardMaterial3D
	runner.check(core != null and core.emission_enabled and core.emission.r > core.emission.g * 4.0, "the heart glows blood-red")
	var pale := load(LIB + "AM_HeartPale.tres") as StandardMaterial3D
	runner.check(pale != null and pale.emission_enabled and pale.emission.g > 0.7, "the inversion light is pale gold")
	var stone := load(LIB + "AM_HeartStone.tres") as StandardMaterial3D
	runner.check(stone != null and stone.albedo_texture != null and stone.albedo_texture.get_width() >= 512,
		"the primeval stone has a 512 px texture")
	var bone := load(LIB + "AM_HeartBone.tres") as StandardMaterial3D
	runner.check(bone != null and bone.albedo_texture != null, "fossil bone is textured")
	var gilt := load(LIB + "AM_HeartGilt.tres") as StandardMaterial3D
	runner.check(gilt != null and gilt.metallic > 0.5, "the Hearthbound gilt is metal")
	for tall: String in ["Heart_Wall", "Heart_Chamber_Wall", "Heart_Skull", "Heart_Core"]:
		runner.check(KitCatalog.occluder(tall), "%s fades for the camera" % tall)


func test_colliders_keep_the_passages_open() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	a.kit_prop("Heart_Rib", Vector3(0, 0, 0))
	a.kit_prop("Heart_Ribcage", Vector3(30, 0, 0))
	a.kit_prop("Heart_Gate", Vector3(60, 0, 0))
	a.kit_prop("Heart_Vein_Root", Vector3(90, 0, 0))
	a.kit_prop("Heart_Core", Vector3(120, 0, 0))
	a.kit_prop("Heart_Gate", Vector3(0, 0, 40), PI / 2)
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(hits.call(Vector3(-2.5, 1, 0)), "the rib's root blocks")
	runner.check(not hits.call(Vector3(0, 1, 0)) and not hits.call(Vector3(2.5, 1, 0)), "under its arch is open")
	runner.check(not hits.call(Vector3(30, 1, 0)) and not hits.call(Vector3(30, 1, 1.3)), "the rib cage's path is open")
	runner.check(hits.call(Vector3(27.45, 1, 1.3)) and hits.call(Vector3(32.55, 1, -1.3)), "its feet block")
	runner.check(not hits.call(Vector3(60, 1, 0)) and not hits.call(Vector3(61.3, 1, 0)), "the Heart Gate's passage is open")
	runner.check(hits.call(Vector3(57.55, 1, 0)) and hits.call(Vector3(62.45, 1, 0)), "its piers block")
	runner.check(not hits.call(Vector3(90, 0.5, 0)), "vein roots do not block (the hazard does the work)")
	runner.check(hits.call(Vector3(120, 2, 0)), "the heart blocks")
	runner.check(not hits.call(Vector3(0, 1, 40)) and hits.call(Vector3(0, 1, 40 + 2.45)), "a turned gate turns its piers")
	await _cleanup()


func test_ground_and_light() -> void:
	for id: String in ["heart_ashvein", "heart_fossil", "heart_flagstone"]:
		runner.check(GroundKit.has(id), "ground id %s" % id)
		var m := GroundKit.material(id)
		runner.check(m != null and m.get_shader_parameter("albedo_tex") != null, "%s has its texture" % id)
	var vein := GroundKit.material("heart_ashvein")
	runner.check(vein != null and vein.get_shader_parameter("emission_tex") != null, "heart_ashvein has glowing veins")
	for map: String in ["C", "N", "E"]:
		var p := "res://assets/environment/ground/T_Ground_ashvein_%s.png" % map
		var t := load(p) as Texture2D
		runner.check(t != null and t.get_image().has_mipmaps(), "%s imported with mipmaps" % p.get_file())
	for map: String in ["C", "N"]:
		var p := "res://assets/environment/ground/T_Ground_fossilbed_%s.png" % map
		var t := load(p) as Texture2D
		runner.check(t != null and t.get_image().has_mipmaps(), "%s imported with mipmaps" % p.get_file())
	var e: Dictionary = RegionComposition.HEARTDEEP
	for k: String in ["background_color", "fog_color", "fog_density", "ambient_color", "ambient_energy", "sun_color",
			"sun_energy", "sun_rotation"]:
		runner.check(e.has(k), "HEARTDEEP look has %s" % k)
	var sun: Color = e["sun_color"]
	var amb: Color = e["ambient_color"]
	var bg: Color = e["background_color"]
	runner.check(sun.r > sun.b, "a warm ember key light")
	runner.check(amb.r > amb.b, "warm ambient off the ash")
	runner.check(bg.get_luminance() < 0.05, "no sky: the dark behind is near-black")
	runner.check(RegionComposition.HEARTGLOW.r > RegionComposition.HEARTGLOW.b * 4.0, "the vein light is ember-red")
	runner.check(RegionComposition.FOLDLIGHT.r > 0.9 and RegionComposition.FOLDLIGHT.g > 0.8, "the fold light is pale gold")
