extends AreaBase
## The Ember Crucible (Day 19): the vertical test arena. One compact route through every core system
## in 10–15 minutes: camp with smithy and shrine → two packs in a walled lane → an elite in the
## courtyard (with a chest) → the Cinder Abbot in a sealed arena → portal home.
## documentation/gameplay/VERTICAL_ARENA.md

## Fixed encounter list (also read by the loop driver and the docs): position, enemy ids, count, rarity.
const ENCOUNTERS := [
	{"id": "lane_a", "at": Vector3(0, 0, 24), "enemies": ["skeleton", "skeleton"], "count": 4, "rarity": 0},
	{"id": "lane_b", "at": Vector3(0, 0, 14), "enemies": ["ghoul", "skeleton_archer"], "count": 5, "rarity": 0},
	{"id": "elite", "at": Vector3(0, 0, 0), "enemies": ["cultist"], "count": 1, "rarity": 2},
	{"id": "elite_guard", "at": Vector3(0, 0, 2), "enemies": ["skeleton", "ashen_chanter"], "count": 2, "rarity": 0},
]
const BOSS_ID := "cinder_abbot"
const BOSS_AT := Vector3(0, 0, -24)
const SEAL_AT := Vector3(0, 0, -8.4)

var boss: Enemy
var elite: Enemy


func _init() -> void:
	area_id = "crucible"
	spawns = {"default": Vector3(0, 0, 34)}


func build() -> void:
	env.background_color = Color(0.03, 0.015, 0.01)
	env.fog_light_color = Color(0.2, 0.09, 0.04)
	env.fog_density = 0.022
	env.ambient_light_color = Color(0.5, 0.38, 0.32)
	env.ambient_light_energy = 0.55
	sun.light_energy = 0.4
	sun.light_color = Color(1.0, 0.7, 0.5)
	ground(Vector2(40, 90), Vector3(0, 0, 2))
	bounds(Rect2(-12, -36, 24, 77))
	# camp z 30..40, lane z 10..30, courtyard z -8..10, arena z -36..-8
	floor_tiles("Floor_Stone", Vector2i(-1, 8), Vector2i(1, 9))
	floor_tiles("Floor_Stone", Vector2i(-1, 3), Vector2i(1, 7))
	floor_tiles("Floor_Forest", Vector2i(-2, -1), Vector2i(2, 2))
	floor_tiles("Floor_Stone", Vector2i(-2, -8), Vector2i(2, -3))
	wall_line(Vector3(-6, 0, 30), Vector3(-6, 0, 10), 3)
	wall_line(Vector3(6, 0, 10), Vector3(6, 0, 30), 3)
	wall_line(Vector3(-10, 0, 10), Vector3(-6, 0, 10))
	wall_line(Vector3(6, 0, 10), Vector3(10, 0, 10))
	wall_line(Vector3(-10, 0, -8), Vector3(-10, 0, 10), 2)
	wall_line(Vector3(10, 0, 10), Vector3(10, 0, -8), 2)
	wall_line(Vector3(-12, 0, -8), Vector3(-6, 0, -8))
	wall_line(Vector3(6, 0, -8), Vector3(12, 0, -8))
	wall_line(Vector3(-12, 0, -36), Vector3(-12, 0, -8), 3)
	wall_line(Vector3(12, 0, -8), Vector3(12, 0, -36), 3)
	wall_line(Vector3(12, 0, -36), Vector3(-12, 0, -36))
	# camp
	prop("Tent", Vector3(-8.5, 0, 36), 0.5, 1.0, {"box": Vector3(3.2, 2.2, 3.2)}, true)
	for b in [Vector3(-3, 0, 30.5), Vector3(3, 0, 30.5)]:
		prop("Brazier", b, 0.0, 1.0, {"r": 0.4, "h": 1.2})
		fire_light(b + Vector3(0, 1.6, 0), 2.0, 8.0)
	# lane
	for z in [26.0, 18.0]:
		for x in [-4.2, 4.2]:
			prop("Pillar_Broken" if int(z) % 4 == 2 else "Pillar", Vector3(x, 0, z), 0.0, 1.0, {"r": 0.5, "h": 3.0}, true)
	prop("Brazier", Vector3(-4.5, 0, 21), 0.0, 0.9, {"r": 0.35, "h": 1.0})
	fire_light(Vector3(-4.5, 1.5, 21), 1.8, 7.0)
	scatter(["Bones", "Rock_A"], 6, Rect2(-5, 11, 10, 18), [Vector3(0, 2.5, 24), Vector3(0, 2.5, 14)], {}, false, 2.5)
	# courtyard
	for p in [Vector3(-7, 0, 6), Vector3(7, 0, -5)]:
		prop("Tree_Dead_A", p, rng.randf() * TAU, 1.1, {"r": 0.45, "h": 4.0}, true)
	prop("Gravestone", Vector3(-7.5, 0, -3), 0.4)
	prop("Gravestone", Vector3(-6, 0, -5), -0.2)
	prop("Brazier", Vector3(6, 0, 6), 0.0, 1.0, {"r": 0.4, "h": 1.2})
	fire_light(Vector3(6, 1.6, 6), 2.2, 9.0)
	# arena
	for p in [Vector3(-8, 0, -14), Vector3(8, 0, -14), Vector3(-8, 0, -30), Vector3(8, 0, -30)]:
		prop("Pillar", p, 0.0, 1.2, {"r": 0.6, "h": 3.5}, true)
		prop("Brazier", p + Vector3(0, 0, 2.0), 0.0, 1.0, {"r": 0.4, "h": 1.2})
		fire_light(p + Vector3(0, 1.6, 2.0), 2.4, 10.0)
	prop("Banner", Vector3(-3, 0, -35), 0.0, 1.0)
	prop("Banner", Vector3(3, 0, -35), 0.0, 1.0)
	for i in 6:
		prop("Bones", Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-34, -12)), rng.randf() * TAU)


func populate() -> void:
	portal(Vector3(0, 0, 39), "hub", "Ashfall Camp", "from_crucible").rotation.y = PI
	service_point("smithy", Vector3(-5.5, 0, 32.5), 0.8)
	shrine(Vector3(5.5, 0, 33))
	chest(Vector3(8, 0, -2), -0.6)
	for enc in ENCOUNTERS:
		var ids: Array = enc["enemies"]
		for i in int(enc["count"]):
			var off := Vector3.ZERO if enc["count"] == 1 else Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.0, 2.0))
			var e := spawn_enemy(ids[i % ids.size()], enc["at"] + off, area_level, int(enc["rarity"]))
			if enc["id"] == "elite" and e != null:
				elite = e
	boss = spawn_enemy(BOSS_ID, BOSS_AT, area_level + 1, 0)
	if boss == null:
		return
	boss.visual.face(Vector3(0, 0, 1), true)
	seal_boss_arena(boss, SEAL_AT, 12.0)
	boss.defeated.connect(func(_e: Enemy):
		await get_tree().create_timer(3.0).timeout
		if is_inside_tree():
			portal(Vector3(0, 0, -18), "hub", "Return to camp", "from_crucible"))
