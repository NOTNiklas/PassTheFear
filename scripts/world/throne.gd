extends AreaBase
## The Hollow Throne: a ruined hall leading to the arena of the Hollow King.

var boss: Enemy


func _init() -> void:
	area_id = "throne"
	spawns = {"default": Vector3(0, 0, 40)}


func build() -> void:
	env.background_color = Color(0.02, 0.015, 0.03)
	env.fog_light_color = Color(0.09, 0.06, 0.12)
	env.fog_density = 0.02
	env.ambient_light_color = Color(0.4, 0.35, 0.5)
	env.ambient_light_energy = 0.5
	sun.light_energy = 0.3
	sun.light_color = Color(0.6, 0.55, 0.8)
	ground(Vector2(60, 110))
	# entrance hall: x -6..6, z 10..46
	floor_tiles("Floor_Stone", Vector2i(-2, 3), Vector2i(2, 11))
	# arena: x -14..14, z -18..10
	floor_tiles("Floor_Stone", Vector2i(-4, -5), Vector2i(4, 2))
	wall_line(Vector3(-6, 0, 46), Vector3(-6, 0, 10), 3)
	wall_line(Vector3(6, 0, 10), Vector3(6, 0, 46), 4)
	wall_line(Vector3(-6, 0, 10), Vector3(-14, 0, 10))
	wall_line(Vector3(14, 0, 10), Vector3(6, 0, 10))
	wall_line(Vector3(-14, 0, 10), Vector3(-14, 0, -18), 3)
	wall_line(Vector3(14, 0, -18), Vector3(14, 0, 10), 3)
	wall_line(Vector3(14, 0, -18), Vector3(-14, 0, -18))
	bounds(Rect2(-6, 10, 12, 37))
	for z in range(14, 44, 6):
		for x in [-4.0, 4.0]:
			prop("Pillar" if (z / 6) % 2 == 0 else "Pillar_Broken", Vector3(x, 0, z), 0.0, 1.0, {"r": 0.5, "h": 3.0}, true)
		prop("Brazier", Vector3(-4.0 if (z / 6) % 2 == 0 else 4.0, 0, z + 3), 0.0, 0.9, {"r": 0.35, "h": 1.0})
		fire_light(Vector3(-4.0 if (z / 6) % 2 == 0 else 4.0, 1.5, z + 3), 1.6, 6.0)
	for p in [Vector3(-9, 0, -12), Vector3(9, 0, -12), Vector3(-9, 0, 4), Vector3(9, 0, 4)]:
		prop("Pillar", p, 0.0, 1.2, {"r": 0.6, "h": 3.5}, true)
		prop("Brazier", p + Vector3(0, 0, 2.0), 0.0, 1.0, {"r": 0.4, "h": 1.2})
		fire_light(p + Vector3(0, 1.6, 2.0), 2.0, 9.0)
	prop("Throne", Vector3(0, 0, -15.5), 0.0, 1.2, {"box": Vector3(2.0, 3.0, 1.6)})
	for i in 8:
		prop("Bones", Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-16, 8)), rng.randf() * TAU)
	prop("Banner", Vector3(-3, 0, -16.5), 0.0, 1.0)
	prop("Banner", Vector3(3, 0, -16.5), 0.0, 1.0)


func populate() -> void:
	portal(Vector3(0, 0, 45), "hub", "Ashfall Camp", "from_throne").rotation.y = PI
	pack(Vector3(0, 0, 32), ["skeleton", "skeleton_archer"], 5, 2.5, 0.2)
	pack(Vector3(0, 0, 20), ["cultist", "skeleton"], 5, 2.5, 0.25)
	chest(Vector3(4.5, 0, 44), -0.5)
	if GameState.boss_kills("hollow_king") > 0:
		EventBus.message.emit("The throne stands empty.", Color(0.8, 0.8, 0.9))
		portal(Vector3(0, 0, -12), "hub", "Return to camp", "from_throne")
		return
	boss = spawn_enemy("hollow_king", Vector3(0, 0, -12), area_level + 1, 0)
	seal_boss_arena(boss, Vector3(0, 0, 10.4), 12.0)
	boss.visual.face(Vector3(0, 0, 1), true)
	boss.defeated.connect(func(_e: Enemy):
		await get_tree().create_timer(3.0).timeout
		portal(Vector3(0, 0, -6), "hub", "Return to camp", "from_throne"))
