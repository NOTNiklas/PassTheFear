extends AreaBase
## Ashfall Camp: safe hub with shrine and portals.


func _init() -> void:
	area_id = "hub"
	spawns = {"default": Vector3(0, 0, 4), "from_forest": Vector3(0, 0, -11), "from_throne": Vector3(6, 0, -10),
		"from_crucible": Vector3(-6, 0, -10)}


func build() -> void:
	env.fog_light_color = Color(0.16, 0.13, 0.12)
	env.ambient_light_color = Color(0.5, 0.45, 0.42)
	sun.light_energy = 0.55
	ground(Vector2(60, 60))
	floor_tiles("Floor_Forest", Vector2i(-6, -6), Vector2i(6, 6))
	bounds(Rect2(-20, -20, 40, 40))
	# fence ring with an opening to the north
	for i in 28:
		var ang := TAU * i / 28.0
		var p := Vector3(cos(ang), 0, sin(ang)) * 17.0
		if p.z < -12.0 and abs(p.x) < 6.0:
			continue
		prop("Fence", p, -ang + PI * 0.5, 1.0, {"box": Vector3(2.0, 1.2, 0.3)})
	# camp
	prop("Tent", Vector3(-8, 0, 2), 0.6, 1.0, {"box": Vector3(3.2, 2.2, 3.2)}, true)
	prop("Tent", Vector3(8, 0, 4), -0.7, 1.0, {"box": Vector3(3.2, 2.2, 3.2)}, true)
	prop("Tent", Vector3(-5, 0, 9), 2.6, 1.0, {"box": Vector3(3.2, 2.2, 3.2)}, true)
	for b in [Vector3(-3, 0, 0), Vector3(3, 0, 0), Vector3(-4, 0, -12), Vector3(4, 0, -12)]:
		prop("Brazier", b, 0.0, 1.0, {"r": 0.4, "h": 1.2})
		fire_light(b + Vector3(0, 1.6, 0), 2.2, 8.0)
	prop("Banner", Vector3(-6, 0, -9), 0.3, 1.0, {"r": 0.15, "h": 3.0})
	prop("Banner", Vector3(6, 0, -9), -0.3, 1.0, {"r": 0.15, "h": 3.0})
	for c in [Vector3(9, 0, -3), Vector3(10, 0, -2), Vector3(-10, 0, -4)]:
		prop("Crate", c, rng.randf() * TAU, 1.0, {"box": Vector3(0.8, 0.8, 0.8)})
	prop("Barrel", Vector3(9.5, 0, -4.3), 0.0, 1.0, {"r": 0.4, "h": 1.0})
	prop("Barrel", Vector3(-9.2, 0, -5.2), 0.0, 1.0, {"r": 0.4, "h": 1.0})
	scatter(["Tree_Pine", "Tree_Dead_A", "Tree_Dead_B"], 22, Rect2(-24, -24, 48, 48),
		[Vector3(0, 18.5, 0)], {"r": 0.45, "h": 4.0}, true, 4.0)
	scatter(["Rock_A", "Rock_B"], 6, Rect2(-15, -15, 30, 30), [Vector3(0, 6, 0), Vector3(0, 5, -14), Vector3(-8, 3.5, 2), Vector3(8, 3.5, 4),
		Vector3(-5, 3.5, 9), Vector3(10, 2.5, -3)],
		{"r": 0.9, "h": 1.2}, false, 5.0)


func populate() -> void:
	shrine(Vector3(0, 0, -2))
	service_point("stash", Vector3(-5, 0, -3), 0.4)
	service_point("trader", Vector3(5, 0, -4), -0.4)
	service_point("smithy", Vector3(3, 0, 8), 2.8)
	portal(Vector3(0, 0, -16), "forest", "The Cursed Forest", "default")
	if GameState.unlocked_areas.has("throne"):
		portal(Vector3(8, 0, -13), "throne", "The Hollow Throne", "default").rotation.y = -0.5
	portal(Vector3(-8, 0, -13), "crucible", "The Ember Crucible", "default").rotation.y = 0.5
