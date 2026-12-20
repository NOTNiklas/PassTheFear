extends RefCounted
## FP-12b: the City of Echoes kit (blender/environment/build_echo_kit.py, KIT_REFERENCE.md §2d), its ground
## materials and light preset.
## The generic checks (catalogued, library materials only, the 5k prop budget, baked) run for the Echo_
## pieces in test_ashmark_kit; this test checks the set itself, its materials, that the catalog colliders
## leave the street arch's passage, the ruined facade's breach, the colonnade's bays and the bridge deck open
## while their masonry blocks, the new GroundKit ids and the ECHOES look (the "echoes" gallery light).

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
const PIECES := ["Echo_Facade", "Echo_Facade_Ruin", "Echo_Colonnade", "Echo_Column_Broken", "Echo_Arch", "Echo_Stairs",
	"Echo_Balustrade", "Echo_Bridge", "Echo_Clock_Tower", "Echo_Clock_Gears", "Echo_Archive_Shelf", "Echo_Lectern",
	"Echo_Statue", "Echo_Statue_Fallen", "Echo_Street_Lamp", "Echo_Mirror", "Echo_Mirror_Shards", "Echo_Memory_Crystal",
	"Echo_Fountain", "Echo_Rubble", "Echo_Time_Rift"]
const WALK_THROUGH := ["Echo_Mirror_Shards", "Echo_Rubble", "Echo_Time_Rift"]
const MATERIALS := ["AM_EchoMarble", "AM_EchoMarbleDark", "AM_EchoSlate", "AM_EchoBronze", "AM_EchoIron", "AM_EchoPaper",
	"AM_EchoLeather", "AM_EchoWood", "AM_EchoMirror", "AM_EchoMemory", "AM_EchoLamp", "AM_EchoDial"]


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
	runner.check(PIECES.size() >= 20, "%d City of Echoes pieces" % PIECES.size())
	for p in PIECES:
		runner.check(KitCatalog.has(p) and ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "%s built and catalogued" % p)
		runner.check(KitCatalog.collider(p).is_empty() == WALK_THROUGH.has(p),
			"%s: %s" % [p, "walk-through" if WALK_THROUGH.has(p) else "has a collider"])
	for m in MATERIALS:
		runner.check(ResourceLoader.exists(LIB + m + ".tres"), "library material %s" % m)
	var memory := load(LIB + "AM_EchoMemory.tres") as StandardMaterial3D
	runner.check(memory != null and memory.emission_enabled and memory.emission.b > memory.emission.g * 1.5
		and memory.emission.b >= memory.emission.r, "memory crystals glow violet")
	var lamp := load(LIB + "AM_EchoLamp.tres") as StandardMaterial3D
	runner.check(lamp != null and lamp.emission_enabled and lamp.emission.b >= lamp.emission.r, "street lamps burn cool white")
	var dial := load(LIB + "AM_EchoDial.tres") as StandardMaterial3D
	runner.check(dial != null and dial.emission_enabled, "the clock dials are lit")
	var mirror := load(LIB + "AM_EchoMirror.tres") as StandardMaterial3D
	runner.check(mirror != null and mirror.metallic > 0.4 and mirror.roughness < 0.3, "the mirrors are polished")
	var marble := load(LIB + "AM_EchoMarble.tres") as StandardMaterial3D
	runner.check(marble != null and marble.albedo_texture != null and marble.albedo_texture.get_width() >= 512,
		"the marble has a 512 px texture")
	var bronze := load(LIB + "AM_EchoBronze.tres") as StandardMaterial3D
	runner.check(bronze != null and bronze.metallic > 0.5 and bronze.albedo_texture != null, "bronze is textured metal")
	for tall in ["Echo_Facade", "Echo_Facade_Ruin", "Echo_Colonnade", "Echo_Clock_Tower", "Echo_Archive_Shelf"]:
		runner.check(KitCatalog.occluder(tall), "%s fades for the camera" % tall)


func test_colliders_keep_the_passages_open() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	a.kit_prop("Echo_Arch", Vector3(0, 0, 0))
	a.kit_prop("Echo_Facade_Ruin", Vector3(30, 0, 0))
	a.kit_prop("Echo_Colonnade", Vector3(60, 0, 0))
	a.kit_prop("Echo_Bridge", Vector3(90, 0, 0))
	a.kit_prop("Echo_Time_Rift", Vector3(120, 0, 0))
	a.kit_prop("Echo_Fountain", Vector3(150, 0, 0))
	a.kit_prop("Echo_Arch", Vector3(0, 0, 40), PI / 2)
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(not hits.call(Vector3(0, 1, 0)) and not hits.call(Vector3(1.8, 1, 0)), "the arch's 4.4 m passage is open")
	runner.check(hits.call(Vector3(-3.2, 1, 0)) and hits.call(Vector3(3.2, 1, 0)), "its piers block")
	runner.check(not hits.call(Vector3(30.3, 1, 0)), "the ruined facade's breach is open")
	runner.check(hits.call(Vector3(28.1, 1, 0)) and hits.call(Vector3(32.2, 1, 0)), "its standing bay and stub block")
	runner.check(hits.call(Vector3(60, 1, 0)) and hits.call(Vector3(62.6, 1, 0)), "the colonnade's columns block")
	runner.check(not hits.call(Vector3(61.3, 1, 0)), "and its bays are open")
	runner.check(not hits.call(Vector3(90, 1, 0)) and not hits.call(Vector3(90, 1, 3.5)), "the bridge deck is open")
	runner.check(hits.call(Vector3(87.95, 0.8, 0)) and hits.call(Vector3(92.05, 0.8, 2.0)), "its parapets block")
	runner.check(not hits.call(Vector3(120, 1, 0)), "a time rift does not block (its stilled-time hazard does the work)")
	runner.check(hits.call(Vector3(150, 0.5, 0)), "the fountain blocks")
	runner.check(not hits.call(Vector3(0, 1, 40)) and hits.call(Vector3(0, 1, 40 + 3.2)), "a turned arch turns its piers")
	await _cleanup()


func test_ground_and_light() -> void:
	for id in ["echo_cobble", "echo_marble", "echo_dust", "echo_flagstone"]:
		runner.check(GroundKit.has(id), "ground id %s" % id)
		var m := GroundKit.material(id)
		runner.check(m != null and m.get_shader_parameter("albedo_tex") != null, "%s has its texture" % id)
	for tex in ["citycobble", "marble", "dust"]:
		for map in ["C", "N"]:
			var p := "res://assets/environment/ground/T_Ground_%s_%s.png" % [tex, map]
			var t := load(p) as Texture2D
			runner.check(t != null and t.get_image().has_mipmaps(), "%s imported with mipmaps" % p.get_file())
	var e: Dictionary = RegionComposition.ECHOES
	for k in ["background_color", "fog_color", "fog_density", "ambient_color", "ambient_energy", "sun_color", "sun_energy",
			"sun_rotation"]:
		runner.check(e.has(k), "ECHOES look has %s" % k)
	var sun: Color = e["sun_color"]
	var amb: Color = e["ambient_color"]
	runner.check(sun.b >= sun.r and float(e["sun_energy"]) < RegionComposition.WASTE["sun_energy"],
		"a cool, low dusk sun")
	runner.check(amb.b > amb.r, "violet-grey ambient")
	runner.check(RegionComposition.MEMORY.b > RegionComposition.MEMORY.g * 1.5, "memory light is violet")
