extends RefCounted
## FP-10b: the Sunken Crown kit (blender/environment/build_sunken_kit.py, KIT_REFERENCE.md §2b).
## The generic checks (catalogued, library materials only, triangle budget, baked) run for the Sunk_
## pieces in test_ashmark_kit; this test checks the set itself and that the catalog colliders leave the
## passages of the arch, the ruined wall and the vault door open while their masonry blocks.

var runner
var _stubs: Array = []

const ENV := "res://assets/environment/"
const LIB := "res://assets/environment/materials/"
const PIECES := ["Sunk_Column", "Sunk_Column_Broken", "Sunk_Column_Fallen", "Sunk_Arch", "Sunk_Wall",
	"Sunk_Wall_Ruin", "Sunk_Floor_Slab", "Sunk_Stairs", "Sunk_Statue_King", "Sunk_Statue_Fallen", "Sunk_Obelisk",
	"Sunk_Brazier", "Sunk_Pearl_Altar", "Sunk_Sluice", "Sunk_Vault_Door", "Sunk_Treasure", "Sunk_Boat_Wreck",
	"Sunk_Kelp_A", "Sunk_Kelp_B", "Sunk_Coral_A", "Sunk_Coral_Fan", "Sunk_Shells", "Sunk_Rock_Barnacle"]
const WALK_THROUGH := ["Sunk_Floor_Slab", "Sunk_Kelp_A", "Sunk_Kelp_B", "Sunk_Shells"]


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
	runner.check(PIECES.size() >= 20, "%d Sunken Crown pieces" % PIECES.size())
	for p in PIECES:
		runner.check(KitCatalog.has(p) and ResourceLoader.exists(ENV + "ENV_%s.glb" % p), "%s built and catalogued" % p)
		runner.check(KitCatalog.collider(p).is_empty() == WALK_THROUGH.has(p),
			"%s: %s" % [p, "walk-through" if WALK_THROUGH.has(p) else "has a collider"])
	for m in ["AM_SunkStone", "AM_SunkSlab", "AM_SunkRock", "AM_SunkMarble", "AM_CoralRed", "AM_CoralBone", "AM_Kelp",
			"AM_Barnacle", "AM_Verdigris", "AM_Shell", "AM_SunkWood", "AM_Pearl", "AM_RuneTide"]:
		runner.check(ResourceLoader.exists(LIB + m + ".tres"), "library material %s" % m)
	var rune := load(LIB + "AM_RuneTide.tres") as StandardMaterial3D
	runner.check(rune != null and rune.emission_enabled and rune.emission.g > rune.emission.r,
		"the tide-mages' runes glow turquoise")
	for tall in ["Sunk_Column", "Sunk_Wall", "Sunk_Statue_King", "Sunk_Vault_Door"]:
		runner.check(KitCatalog.occluder(tall), "%s fades for the camera" % tall)


func test_colliders_keep_the_passages_open() -> void:
	var a := _stub()
	var space := a.get_world_3d().direct_space_state
	a.kit_prop("Sunk_Arch", Vector3(0, 0, 0))
	a.kit_prop("Sunk_Wall_Ruin", Vector3(30, 0, 0))
	a.kit_prop("Sunk_Vault_Door", Vector3(60, 0, 0))
	a.kit_prop("Sunk_Column", Vector3(90, 0, 0))
	a.kit_prop("Sunk_Kelp_A", Vector3(120, 0, 0))
	a.kit_prop("Sunk_Arch", Vector3(0, 0, 40), PI / 2)
	for i in 3:
		await runner.get_tree().physics_frame

	var hits := func(p: Vector3) -> bool:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p
		q.collision_mask = 1
		return not space.intersect_point(q).is_empty()
	runner.check(not hits.call(Vector3(0, 1, 0)), "the arch's passage is open")
	runner.check(hits.call(Vector3(-3.9, 1, 0)) and hits.call(Vector3(3.9, 1, 0)), "its piers block")
	runner.check(not hits.call(Vector3(30.3, 1, 0)), "the ruined wall's gap is open")
	runner.check(hits.call(Vector3(28.2, 1, 0)) and hits.call(Vector3(32.1, 1, 0)), "its stubs block")
	runner.check(not hits.call(Vector3(60, 1, 0)), "the vault frame leaves the door's opening to the door")
	runner.check(hits.call(Vector3(57.3, 1, 0)) and hits.call(Vector3(62.7, 1, 0)), "the vault frame blocks")
	runner.check(hits.call(Vector3(90, 1, 0)) and not hits.call(Vector3(91.2, 1, 0)), "a column blocks its shaft only")
	runner.check(not hits.call(Vector3(120, 1, 0)), "kelp is walk-through")
	runner.check(not hits.call(Vector3(0, 1, 40)) and hits.call(Vector3(0, 1, 40 + 3.9)), "a turned arch turns its piers")
	await _cleanup()
