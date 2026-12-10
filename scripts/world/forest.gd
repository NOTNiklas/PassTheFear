extends AreaBase
## The Cursed Forest: a long misty path from the camp to the ruined throne gate.


func _init() -> void:
	area_id = "forest"
	spawns = {"default": Vector3(0, 0, 52)}


func build() -> void:
	env.fog_density = 0.03
	env.fog_light_color = Color(0.1, 0.14, 0.13)
	env.ambient_light_color = Color(0.38, 0.46, 0.45)
	sun.light_energy = 0.45
	ground(Vector2(60, 140))
	floor_tiles("Floor_Forest", Vector2i(-4, -15), Vector2i(4, 15))
	bounds(Rect2(-15, -60, 30, 120))
	# dense tree walls on both sides, winding path in the middle
	for z in range(-58, 60, 5):
		var wob := sin(z * 0.07) * 3.0
		for side in [-1, 1]:
			var x: float = side * (11.0 + rng.randf_range(0, 3)) + wob * 0.3
			prop(["Tree_Pine", "Tree_Dead_A", "Tree_Dead_B"][rng.randi() % 3], Vector3(x, 0, z + rng.randf_range(-1, 1)),
				rng.randf() * TAU, rng.randf_range(0.9, 1.3), {"r": 0.5, "h": 4.0}, true)
	var keep := [Vector3(0, 6, 52), Vector3(0, 7, -10), Vector3(0, 6, -55)]
	scatter(["Tree_Dead_A", "Tree_Pine"], 16, Rect2(-10, -50, 20, 95), keep + [Vector3(0, 3.5, 30),
		Vector3(0, 3.5, 10), Vector3(0, 3.5, -30)], {"r": 0.45, "h": 4.0}, true, 6.0)
	scatter(["Rock_A", "Rock_B", "Gravestone", "Bones"], 26, Rect2(-10, -56, 20, 110), keep, {}, false, 3.0)
	# ruined chapel around the shrine
	for p in [Vector3(-5, 0, -6), Vector3(5, 0, -6), Vector3(-5, 0, -14), Vector3(5, 0, -14)]:
		prop("Pillar_Broken" if rng.randf() < 0.5 else "Pillar", p, 0.0, 1.0, {"r": 0.5, "h": 3.0}, true)
	prop("Wall_Broken", Vector3(-6.5, 0, -10), PI * 0.5, 1.0, {"box": Vector3(4.0, 3.0, 0.7)}, true)
	prop("Brazier", Vector3(-2.5, 0, -8), 0.0, 1.0, {"r": 0.4, "h": 1.2})
	fire_light(Vector3(-2.5, 1.6, -8), 2.0, 8.0)


func populate() -> void:
	portal(Vector3(0, 0, 57), "hub", "Ashfall Camp", "from_forest").rotation.y = PI
	shrine(Vector3(0, 0, -10))
	Interactable.reach_trigger(self, Vector3(0, 0, -10), "forest_shrine", 5.0)
	portal(Vector3(0, 0, -57), "throne", "The Hollow Throne", "default")
	chest(Vector3(-7, 0, 22), 0.4)
	chest(Vector3(7, 0, -36), -0.4)
	var packs := [
		[Vector3(0, 0, 38), ["skeleton", "skeleton"], 4],
		[Vector3(-4, 0, 26), ["ghoul"], 3],
		[Vector3(4, 0, 16), ["skeleton", "skeleton_archer"], 5],
		[Vector3(-3, 0, 4), ["ghoul", "skeleton"], 5],
		[Vector3(0, 0, -20), ["cultist", "skeleton"], 4],
		[Vector3(4, 0, -30), ["skeleton_archer", "ghoul"], 5],
		[Vector3(-3, 0, -42), ["cultist", "ghoul", "skeleton", "ashen_chanter"], 6],
		[Vector3(0, 0, -50), ["skeleton", "skeleton_archer"], 5],
	]
	for pk in packs:
		pack(pk[0], pk[1], pk[2], 3.0, 0.15)
