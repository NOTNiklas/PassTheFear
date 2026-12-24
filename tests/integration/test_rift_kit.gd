extends RefCounted
## FP-13b: the Rift kit (blender/environment/build_rift_kit.py, KIT_REFERENCE.md §2e), its ground materials
## and light preset.
## The generic checks (catalogued, library materials only, the 5k prop budget, baked) run for the Rift_
## pieces in test_ashmark_kit; this test checks the set itself, its glowing materials, that the catalog
## colliders leave the impossible arch, the portal and the bridge decks open while the broken bridge's gap
## blocks, the new GroundKit ids and the RIFT look (the "rift" gallery light).

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
const PIECES := ["Rift_Island_Large", "Rift_Island_Small", "Rift_Rock", "Rift_Wall", "Rift_Debris",
	"Rift_Crystal_Cluster", "Rift_Crystal_Spire", "Rift_Obelisk", "Rift_Spire_Alien", "Rift_Tendrils", "Rift_Bridge",
	"Rift_Bridge_Broken", "Rift_Arch_Impossible", "Rift_Stairs", "Rift_Platform_Fractured", "Rift_Portal",
	"Rift_Anchor", "Rift_Orrery", "Rift_Beacon", "Rift_Gravity_Well", "Rift_Column_Ruin"]
const WALK_THROUGH := ["Rift_Island_Small", "Rift_Debris", "Rift_Platform_Fractured", "Rift_Gravity_Well"]
const MATERIALS := ["AM_RiftRock", "AM_RiftRockDark", "AM_RiftStone", "AM_RiftObsidian", "AM_RiftIron",
	"AM_RiftBronze", "AM_RiftTendril", "AM_RiftCrystal", "AM_RiftCrystalBlue", "AM_RiftVoid", "AM_RiftRune"]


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
	runner.check(PIECES.size() >= 20, "%d Rift pieces" % PIECES.size())
	for p: String in PIECES:
		runner.check(KitCatalog.has(p) and ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "%s built and catalogued" % p)
		runner.check(KitCatalog.collider(p).is_empty() == WALK_THROUGH.has(p),
			"%s: %s" % [p, "walk-through" if WALK_THROUGH.has(p) else "has a collider"])
	for m: String in MATERIALS:
		runner.check(ResourceLoader.exists(LIB + m + ".tres"), "library material %s" % m)
	var crystal := load(LIB + "AM_RiftCrystal.tres") as StandardMaterial3D
	runner.check(crystal != null and crystal.emission_enabled and crystal.emission.r > crystal.emission.g * 1.5
		and crystal.emission.b > crystal.emission.g * 1.5, "the void crystals glow magenta")
	var blue := load(LIB + "AM_RiftCrystalBlue.tres") as StandardMaterial3D
	runner.check(blue != null and blue.emission_enabled and blue.emission.b > blue.emission.r, "the anchor crystals glow blue")
	for lit: String in ["AM_RiftVoid", "AM_RiftRune"]:
		var m := load(LIB + lit + ".tres") as StandardMaterial3D
		runner.check(m != null and m.emission_enabled, "%s is lit" % lit)
	var rock := load(LIB + "AM_RiftRock.tres") as StandardMaterial3D
	runner.check(rock != null and rock.albedo_texture != null and rock.albedo_texture.get_width() >= 512,
		"the void rock has a 512 px texture")
	var bronze := load(LIB + "AM_RiftBronze.tres") as StandardMaterial3D
	runner.check(bronze != null and bronze.metallic > 0.5 and bronze.albedo_texture != null, "bronze is textured metal")
	for tall: String in ["Rift_Island_Large", "Rift_Wall", "Rift_Spire_Alien"]:
		runner.check(KitCatalog.occluder(tall), "%s fades for the camera" % tall)


func test_colliders_keep_the_passages_open() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	a.kit_prop("Rift_Arch_Impossible", Vector3(0, 0, 0))
	a.kit_prop("Rift_Portal", Vector3(30, 0, 0))
	a.kit_prop("Rift_Bridge", Vector3(60, 0, 0))
	a.kit_prop("Rift_Bridge_Broken", Vector3(90, 0, 0))
	a.kit_prop("Rift_Gravity_Well", Vector3(120, 0, 0))
	a.kit_prop("Rift_Orrery", Vector3(150, 0, 0))
	a.kit_prop("Rift_Arch_Impossible", Vector3(0, 0, 40), PI / 2)
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(not hits.call(Vector3(0, 1, 0)) and not hits.call(Vector3(1.6, 1, 0)), "the arch's passage is open")
	runner.check(hits.call(Vector3(-2.8, 1, 0)) and hits.call(Vector3(2.8, 1, 0)), "its piers block")
	runner.check(not hits.call(Vector3(30, 1, 0)) and not hits.call(Vector3(31.2, 1, 0)), "the portal can be walked into")
	runner.check(hits.call(Vector3(28.0, 1, 0)) and hits.call(Vector3(32.0, 1, 0)), "its frame blocks")
	runner.check(not hits.call(Vector3(60, 1, 0)) and not hits.call(Vector3(60, 1, 3.5)), "the bridge deck is open")
	runner.check(hits.call(Vector3(58.3, 0.8, 0)) and hits.call(Vector3(61.7, 0.8, 2.0)), "its parapets block")
	runner.check(hits.call(Vector3(90, 1, 0)), "the broken bridge's gap blocks")
	runner.check(not hits.call(Vector3(90, 1, 3.5)), "but its deck ends are walkable")
	runner.check(not hits.call(Vector3(120, 1, 0)), "a gravity well does not block (its hazard does the work)")
	runner.check(hits.call(Vector3(150, 1, 0)), "the orrery blocks")
	runner.check(not hits.call(Vector3(0, 1, 40)) and hits.call(Vector3(0, 1, 40 + 2.8)), "a turned arch turns its piers")
	await _cleanup()


func test_ground_and_light() -> void:
	for id: String in ["rift_rock", "rift_crystal", "rift_abyss", "rift_flagstone"]:
		runner.check(GroundKit.has(id), "ground id %s" % id)
		var m := GroundKit.material(id)
		runner.check(m != null and m.get_shader_parameter("albedo_tex") != null, "%s has its texture" % id)
	for id: String in ["rift_rock", "rift_crystal", "rift_abyss"]:
		var m := GroundKit.material(id)
		runner.check(m != null and m.get_shader_parameter("emission_tex") != null, "%s has lit seams" % id)
	for tex: String in ["voidrock", "riftcrystal", "starfield"]:
		for map: String in ["C", "N", "E"]:
			var p := "res://assets/environment/ground/T_Ground_%s_%s.png" % [tex, map]
			var t := load(p) as Texture2D
			runner.check(t != null and t.get_image().has_mipmaps(), "%s imported with mipmaps" % p.get_file())
	var e: Dictionary = RegionComposition.RIFT
	for k: String in ["background_color", "fog_color", "fog_density", "ambient_color", "ambient_energy", "sun_color",
			"sun_energy", "sun_rotation"]:
		runner.check(e.has(k), "RIFT look has %s" % k)
	var sun: Color = e["sun_color"]
	var amb: Color = e["ambient_color"]
	var bg: Color = e["background_color"]
	runner.check(sun.b >= sun.r and sun.b >= sun.g, "a cold blue-white starlight")
	runner.check(amb.b > amb.r, "deep blue ambient")
	runner.check(bg.get_luminance() < 0.05, "the void behind is near-black")
	runner.check(RegionComposition.VOIDLIGHT.r > RegionComposition.VOIDLIGHT.g * 2.0
		and RegionComposition.VOIDLIGHT.b > RegionComposition.VOIDLIGHT.g * 2.0, "void light is magenta")
	runner.check(RegionComposition.RIFTBLUE.b > RegionComposition.RIFTBLUE.r, "anchor light is blue")
