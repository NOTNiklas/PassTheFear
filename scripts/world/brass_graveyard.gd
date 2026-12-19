extends AreaBase
## The Brass Graveyard (FP-11e): the Brasswright Concord's machine yard, toppled giant gears and brass wrecks below
## a ruined temple quarter. Three wind valves (north, south, east; each guarded) each still the storm lane in
## their street – the south valve also seals the machine yard's heat vents. With all three closed the foreman's
## yard opens and the permanent storm that hides it dies down (`brass_storm_stilled`). Inside, Foreman Vask (a
## named rare Brass Sentinel with more life and a fire aura) drops the Sun Gear.
## Authored in scenes/world/brass_graveyard.tscn, composed by tools/layout/areas/brass_graveyard.gd.
## documentation/gameplay/REGION_EMBER_WASTE.md §4.3

const VALVES: Array[String] = ["brass_valve_north", "brass_valve_south", "brass_valve_east"]
const STILLED := "brass_storm_stilled"
const VASK := "foreman_vask"
## Foreman Vask: more life on top of his rarity, and a ring of fire round him that burns the player.
const VASK_LIFE_MORE := 60.0
const AURA_SIZE := 7.0
const AURA_DPS_MULT := 0.6

var vask: Enemy
var aura: Hazard


func _init() -> void:
	area_id = "brass_graveyard"


func populate() -> void:
	if closed_valves() == VALVES.size() and not GameState.has_flag(STILLED):
		GameState.set_flag(STILLED)
	var list: Array = layout_result.get("encounters", {}).get(VASK, [])
	if not list.is_empty():
		arm_vask(list[0] as Enemy)
	EventBus.world_flag_changed.connect(_on_flag)


static func closed_valves() -> int:
	var n := 0
	for f in VALVES:
		if GameState.has_flag(f):
			n += 1
	return n


## Foreman Vask's extra life and his fire aura (a burn hazard that walks with him and dies with him).
func arm_vask(e: Enemy) -> void:
	if e == null or e.combatant == null:
		return
	vask = e
	e.combatant.stats.set_more("vask", {"life": VASK_LIFE_MORE})
	e.combatant.reset_full()
	aura = Hazard.new()
	aura.name = "FireAura"
	aura.kind = "burn"
	aura.size = Vector2(AURA_SIZE, AURA_SIZE)
	aura.circle = true
	aura.dps = Hazard.dps_for_level(area_level) * AURA_DPS_MULT
	aura.area = self
	e.add_child(aura)
	aura.build()
	e.defeated.connect(func(_x: Enemy) -> void:
		if is_instance_valid(aura) and aura.active:
			aura.extinguish())


func _on_flag(flag: String, on: bool) -> void:
	if not on or not VALVES.has(flag) or not is_inside_tree():
		return
	var n := closed_valves()
	if n == VALVES.size():
		GameState.set_flag(STILLED)
		EventBus.message.emit("The third valve slams shut. Over the foreman's yard the red wind falls still, and its gate grinds open.",
			Color(1.0, 0.8, 0.5))
	else:
		EventBus.message.emit("Wind valves closed: %d / %d" % [n, VALVES.size()], Color(1.0, 0.8, 0.5))
