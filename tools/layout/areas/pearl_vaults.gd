extends "res://tools/layout/sunken_dungeon.gd"
## FP-10f: the Pearl Vaults (REGION_SUNKEN_CROWN §4.5), composed with LayoutComposer.
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- pearl_vaults --fresh
##
## The Dominion's treasure halls behind the Sealed Stair, level 14. Screen directions (north = up), the player
## comes down the stair at the bottom:
##   landing       the stair back up to the Tide Archive, the waypoint
##   vault halls   three halls heaped with gold and pearls in brazier light: the west and east halls each
##                 hold a Crownguard pack and a bonus chest; the centre hall joins them
##   warden's hall (north) Corallith, the Vault Warden (2 phases). Engaging seals the hall's gate; its defeat
##                 sets `corallith_defeated`, leaves the Pearl Seal and rolls the great vault door aside
##   reward room   behind the vault door: the chest with a guaranteed rare (built by the area script) and,
##                 once the warden falls, the portal home to Saltmere

const SCENE := "res://scenes/world/pearl_vaults.tscn"
const AREA_SCRIPT := "res://scripts/world/pearl_vaults.gd"
const ROOT_NAME := "PearlVaults"
const SEED := 1414
const AREA_SCRIPT_CLASS := preload("res://scripts/world/pearl_vaults.gd")

const AREA := Rect2(-46, -10, 92, 106)
const LANDING := [Vector2(0, 0), Vector2(18, 14)]
const HALL_W := [Vector2(-32, 26), Vector2(24, 22)]
const HALL_C := [Vector2(0, 26), Vector2(24, 22)]
const HALL_E := [Vector2(32, 26), Vector2(24, 22)]
const WARDEN := [Vector2(0, 62), Vector2(32, 32)]
const REWARD := [Vector2(0, 86), Vector2(14, 16)]
const DEFEAT_FLAG := "corallith_defeated"


func compose(comp: LayoutComposer) -> void:
	c = comp
	# warmer than the archive: the vaults' gold and braziers against the sea-cold stone
	c.look({
		"background_color": Color(0.025, 0.018, 0.012), "fog_color": Color(0.1, 0.075, 0.05), "fog_density": 0.018,
		"ambient_color": Color(0.5, 0.42, 0.34), "ambient_energy": 0.5, "sun_color": Color(0.85, 0.9, 1.0),
		"sun_energy": 0.35, "sun_rotation": Vector3(-60, -40, 0),
	})
	c.look(screen_bounds(AREA, 6.0))
	_structure()
	_landing()
	_halls()
	_warden()
	_reward()
	_ground()


func _structure() -> void:
	c.begin("Structure")
	room(LANDING, {"S": [0.0], "N": [0.0]})
	corridor(Vector2(0, 7), Vector2(0, 15))
	room(HALL_C, {"S": [0.0], "N": [0.0], "W": [0.0], "E": [0.0]})
	corridor(Vector2(-12, 26), Vector2(-20, 26))
	room(HALL_W, {"E": [0.0]})
	corridor(Vector2(12, 26), Vector2(20, 26))
	room(HALL_E, {"W": [0.0]})
	corridor(Vector2(0, 37), Vector2(0, 46))
	room(WARDEN, {"S": [0.0], "N": [0.0]})
	room(REWARD, {}, ["S"])
	corridor(Vector2(0, -7), Vector2(0, -10))


# ----------------------------------------------------------------- the landing (south)
func _landing() -> void:
	c.begin("Landing")
	c.spawn("default", S(0, -3.5), UP)
	c.spawn("from_archive", S(0, -3.5), UP)
	c.point(LayoutPoint.Kind.PORTAL, S(0, -8.5), DOWN, {"target_area": "tide_archive", "target_spawn": "from_vaults",
		"label": "The Tide Archive (the Sealed Stair)", "model": "none"})
	c.prop("Sunk_Stairs", S(0, -8.0), DOWN, 1.3, {"none": true})
	c.occupy(S(0, -6.0), 3.5)
	c.point(LayoutPoint.Kind.WAYPOINT, S(-5.5, 1.5), RIGHT)
	c.occupy(S(-5.5, 1.5), 2.6)
	c.light(S(0, -6.0) + Vector3(0, 3.0, 0), 1.0, 7.0, TIDE, false)
	brazier(Vector2(5.5, 3.5), false)
	c.point(LayoutPoint.Kind.SIGN, S(5.0, -3.5), LEFT, {"label": "Read the warning",
		"text": "HERE THE DOMINION KEEPS ITS DUE. THE WARDEN SLEEPS IN THE LAST HALL AND DOES NOT DREAM. – Fresh scratches in the bronze show where someone tried to prise the letters out."})


# ----------------------------------------------------------------- the three vault halls
func _halls() -> void:
	c.begin("VaultHalls")
	var ccen: Vector2 = HALL_C[0]
	# the centre hall: a mage-king over the heaped tribute, braziers either side
	c.prop("Sunk_Statue_King", S(ccen.x, ccen.y + 7.5), DOWN, 0.85)
	c.occupy(S(ccen.x, ccen.y + 7.5), 2.2)
	treasure(Vector2(ccen.x - 4.0, ccen.y + 4.0), 20.0, 1.2, true)
	treasure(Vector2(ccen.x + 4.5, ccen.y + 3.5), 200.0, 1.0)
	brazier(Vector2(ccen.x - 8.5, ccen.y - 7.5))
	brazier(Vector2(ccen.x + 8.5, ccen.y - 7.5), false)
	c.pack("hall_centre", S(ccen.x, ccen.y - 2.0), E(["reef_stalker", "drowned_courtier", "brine_bloat"]), 4, 3.0,
		{"rare_chance": 0.1})
	# the west and east halls: treasure heaps, a Crownguard pack and a bonus chest each
	for side in [[HALL_W, -1.0, "west"], [HALL_E, 1.0, "east"]]:
		var r: Array = side[0]
		var cen: Vector2 = r[0]
		var s: float = side[1]
		var far := cen.x + s * 8.0  # the side away from the centre hall
		treasure(Vector2(far, cen.y + 6.0), c.rng.randf() * 360.0, 1.3, true)
		treasure(Vector2(far - s * 1.0, cen.y - 6.0), c.rng.randf() * 360.0, 1.1)
		treasure(Vector2(cen.x, cen.y + 7.5), c.rng.randf() * 360.0, 0.9)
		treasure(Vector2(cen.x - s * 3.0, cen.y - 7.5), c.rng.randf() * 360.0, 0.8)
		var chest := S(far + s * 1.5, cen.y)
		c.point(LayoutPoint.Kind.CHEST, chest, LayoutComposer.face(chest, S(cen.x, cen.y)))
		c.occupy(chest, 1.5)
		brazier(Vector2(cen.x - s * 2.0, cen.y + 3.5))
		for k in [-1.0, 1.0]:
			c.prop("Sunk_Column", S(cen.x + s * 2.0, cen.y + k * 5.0), 0.0, 0.7)
		c.pack("crownguard_" + str(side[2]), S(cen.x - s * 1.5, cen.y - 1.0), E(["crownguard", "crownguard", "pearl_archivist"]),
			5, 3.0, {"rare_chance": 0.25, "min_magic": 1})
		scatter_in(["Sunk_Shells", "Sunk_Coral_Fan"], 3, inner(r, 2.0), 3.0)


# ----------------------------------------------------------------- the Warden's Hall and Corallith
func _warden() -> void:
	c.begin("WardensHall")
	var cen: Vector2 = WARDEN[0]
	# a ring of drowned columns, braziers at the four quarters (two lit), coral grown up the walls
	for i in 8:
		var a := 22.5 + 45.0 * i
		c.prop("Sunk_Column" if i % 3 != 1 else "Sunk_Column_Broken", P(a, 12.5, cen), c.rng.randf() * 360.0, 0.9)
	for i in 4:
		var ang := deg_to_rad(45.0 + 90.0 * i)
		brazier(cen + Vector2(cos(ang), sin(ang)) * 9.5, i % 2 == 0)
	for v in [Vector2(-14, 10), Vector2(13, 12), Vector2(-13, -11), Vector2(14, -9)]:
		c.prop(["Sunk_Coral_A", "Sunk_Coral_Fan"][c.rng.randi() % 2], S(cen.x + v.x, cen.y + v.y), c.rng.randf() * 360.0, 1.3)
	treasure(Vector2(cen.x - 11.0, cen.y + 13.0), 30.0, 1.0)
	treasure(Vector2(cen.x + 11.5, cen.y + 12.5), 250.0, 0.9)
	c.ground("shallows", S(cen.x, cen.y), Vector2(12.0, 12.0), DOWN, 3, 2.5)
	var gate := S(0, 46.5)
	var boss := c.marker(LayoutBoss.new(), "Boss_Corallith", S(cen.x, cen.y + 3.0), DOWN, {
		"enemy_id": "corallith", "level_bonus": 1, "seal_point": gate, "seal_width": 8.0, "seal_yaw": 45.0,
		"return_target": "saltmere", "return_spawn": "default", "return_label": "Return to Saltmere Landing",
		"return_point": S(REWARD[0].x - 3.5, REWARD[0].y - 1.0), "drop_quest_item": "pearl_seal",
		"defeat_flag": DEFEAT_FLAG})
	c.occupy(boss.position, 4.0)
	# behind the warden: the great vault door
	var door := S(cen.x, cen.y + 16.0)
	c.door(LayoutDoor.Model.VAULT, door, DOWN, E([DEFEAT_FLAG]),
		"The great vault door of the Dominion. No rune lock, no keyhole – only the warden's will holds it shut.",
		"The warden falls, and with a sound like the tide going out the great vault door rolls aside.")
	c.occupy(door, 3.5)


# ----------------------------------------------------------------- the reward room
func _reward() -> void:
	c.begin("RewardRoom")
	var cen: Vector2 = REWARD[0]
	var chest: Vector2 = AREA_SCRIPT_CLASS.REWARD_CHEST
	c.occupy(S(chest.x, chest.y), 2.0)  # the area script puts the reward chest here
	treasure(Vector2(cen.x + 3.5, cen.y + 4.5), 200.0, 1.4, true)
	treasure(Vector2(cen.x - 3.5, cen.y + 5.0), 40.0, 1.1)
	c.prop("Sunk_Pearl_Altar", S(cen.x + 4.0, cen.y - 2.0), LEFT, 0.8)
	c.occupy(S(cen.x - 3.5, cen.y - 1.0), 2.0)  # the return portal appears here


# ----------------------------------------------------------------- ground
func _ground() -> void:
	c.begin("Ground")
	c.ground("wet_flagstone", S(0, 43), Vector2(110, 120), DOWN)
	for r in [LANDING, HALL_W, HALL_C, HALL_E, WARDEN, REWARD]:
		var cen: Vector2 = r[0]
		var size: Vector2 = r[1]
		c.ground("stone", S(cen.x, cen.y), size + Vector2(1, 1), DOWN, 1, 1.5)
	for seg in [[Vector2(0, -10), Vector2(0, 46)], [Vector2(-20, 26), Vector2(20, 26)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		c.path("wet_flagstone", S(a.x, a.y), S(b.x, b.y), DOOR - 1.0, 2, 1.0)
	c.ground("salt_lane", S(REWARD[0].x, REWARD[0].y), Vector2(10, 12), DOWN, 2, 1.5)
