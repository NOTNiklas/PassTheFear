extends AreaBase
## The Stopped Quarter (FP-12e): the clockmakers' quarter of Ostravel, levels 22–23. Its clock towers stopped at
## the moment the fragment fell; workshops of spilled gears line three streets that meet at a crossing.
## Three clock hands (switches, FP-12c clock style) stand in side courts off the west, south and east streets
## (`stopped_quarter_hand_west/south/east`). Each restarts its tower and lets time run on in its street. With all
## three running the quarter's time restarts (`stopped_quarter_time_restarted`): the stilled time round the bell
## court dissolves and its archive gate opens. Inside waits Bellwarden Ossory (a named rare Archive Warden with
## more life and an aura of stilled time that slows only the player), who drops the Hour Key.
## Authored in scenes/world/stopped_quarter.tscn, composed by tools/layout/areas/stopped_quarter.gd.
## documentation/gameplay/REGION_CITY_OF_ECHOES.md §4.3

const HANDS: Array[String] = ["stopped_quarter_hand_west", "stopped_quarter_hand_south", "stopped_quarter_hand_east"]
const RESTARTED := "stopped_quarter_time_restarted"
const OSSORY := "bellwarden_ossory"
const OSSORY_DEFEATED := "stopped_quarter_ossory_defeated"
## Bellwarden Ossory: more life on top of his rarity, and a field of stilled time round him that slows the player.
const OSSORY_LIFE_MORE := 70.0
const AURA_SIZE := 8.0

var ossory: Enemy
var aura: Hazard


func _init() -> void:
	area_id = "stopped_quarter"


func populate() -> void:
	if running_hands() == HANDS.size() and not GameState.has_flag(RESTARTED):
		GameState.set_flag(RESTARTED)
	var list: Array = layout_result.get("encounters", {}).get(OSSORY, [])
	if not list.is_empty():
		arm_ossory(list[0] as Enemy)
	EventBus.world_flag_changed.connect(_on_flag)


static func running_hands() -> int:
	var n := 0
	for f in HANDS:
		if GameState.has_flag(f):
			n += 1
	return n


## Ossory's extra life and his aura: stilled time that walks with him, slows only the player and dies with him.
func arm_ossory(e: Enemy) -> void:
	if e == null or e.combatant == null:
		return
	ossory = e
	e.combatant.stats.set_more("ossory", {"life": OSSORY_LIFE_MORE})
	e.combatant.reset_full()
	aura = Hazard.new()
	aura.name = "StilledAura"
	aura.kind = "time_slow"
	aura.player_only = true
	aura.size = Vector2(AURA_SIZE, AURA_SIZE)
	aura.circle = true
	aura.area = self
	e.add_child(aura)
	aura.build()
	e.defeated.connect(func(_x: Enemy) -> void:
		if is_instance_valid(aura) and aura.active:
			aura.extinguish())


func _on_flag(flag: String, on: bool) -> void:
	if not on or not HANDS.has(flag) or not is_inside_tree():
		return
	var n := running_hands()
	if n == HANDS.size():
		if not GameState.has_flag(RESTARTED):
			GameState.set_flag(RESTARTED)
		EventBus.message.emit("The third tower strikes. Every clock in the quarter ticks at once, the air round the bell court runs on and its gate slides open.",
			Color(0.85, 0.78, 1.0))
	else:
		EventBus.message.emit("Clock hands restarted: %d / %d" % [n, HANDS.size()], Color(0.85, 0.78, 1.0))
