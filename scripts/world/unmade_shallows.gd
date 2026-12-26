extends HeartArea
## The Unmade Shallows (FP-14e): a flat of ash and standing stones where the god's dreaming is strongest, levels 32–33.
## Inversions turn in rings of standing stones, heart veins beat between them, pods and ember crystals stand about.
## Three Hearthbound vein clamps (switches, FP-14c clamp style) stand at the flat's edges
## (`unmade_shallows_clamp_north/east/west`): each puts out the vein beside it. With all three screwed shut the dreaming
## round the central circle is stilled (`unmade_shallows_stilled`): its veins go dark and its inversions close. In the
## circle sings Ysolt the Twice-Born (a named rare Inverted Cantor with more life): each time she mends an ally an
## inversion opens under the player. She drops the Ember Caul.
## Exits: the Ribwall Descent (west), the road down to the Heart Chamber and its Heart Gate (east; FP-14g).
## Authored in scenes/world/unmade_shallows.tscn, composed by tools/layout/areas/unmade_shallows.gd.
## documentation/gameplay/REGION_HEART_BENEATH.md §4.3

const CLAMPS: Array[String] = ["unmade_shallows_clamp_north", "unmade_shallows_clamp_east", "unmade_shallows_clamp_west"]
const STILLED := "unmade_shallows_stilled"
const YSOLT := "ysolt"
const YSOLT_DEFEATED := "unmade_shallows_ysolt_defeated"
## Ysolt: more life on top of her rarity; the fold each mend opens under the player (diameter, period, seconds).
const YSOLT_LIFE_MORE := 70.0
const MEND_FOLD := 5.0
const MEND_FOLD_PERIOD := 4.0
const MEND_FOLD_TIME := 2.4
## The central circle (screen metres), shared with the layout.
const CIRCLE := Vector2(6, 2)
const CIRCLE_R := 15.0
## Road points (screen) the layout's veins throw the player along.
const ROADS: Array[Vector2] = [Vector2(-50, 0), Vector2(-36, 2), Vector2(-20, 2), Vector2(6, 2), Vector2(30, 2),
	Vector2(50, 0), Vector2(6, 26), Vector2(6, 44), Vector2(32, -24), Vector2(-22, -28)]

var ysolt: Enemy
var mend_folds := 0
var _heals_seen := 0

## FP-14h: the hidden ledge's chest (S7) is at this screen point.
const LEDGE_CHEST := Vector2(44.0, 45.0)


func _init() -> void:
	area_id = "unmade_shallows"


func populate() -> void:
	aim_beats(ROADS)
	if count_flags(CLAMPS) == CLAMPS.size() and not GameState.has_flag(STILLED):
		GameState.set_flag(STILLED)
	var list: Array = layout_result.get("encounters", {}).get(YSOLT, [])
	if not list.is_empty():
		arm_ysolt(list[0] as Enemy)
	EventBus.world_flag_changed.connect(_on_flag)


## Ysolt's extra life, and her mends watched so that each one opens a fold under the player.
func arm_ysolt(e: Enemy) -> void:
	if e == null or e.combatant == null:
		return
	ysolt = e
	e.combatant.stats.set_more("ysolt", {"life": YSOLT_LIFE_MORE})
	e.combatant.reset_full()
	var b := e.brain as SupportBrain
	_heals_seen = b.heals_done if b != null else 0


func _physics_process(_delta: float) -> void:
	if ysolt == null or not is_instance_valid(ysolt) or ysolt.combatant == null or ysolt.combatant.dead:
		return
	var b := ysolt.brain as SupportBrain
	if b != null and b.heals_done > _heals_seen:
		_heals_seen = b.heals_done
		mended()


## Ysolt mends, and her song turns the world inside out under the player: a short-lived inversion that folds once.
func mended() -> Hazard:
	if player == null or not is_instance_valid(player):
		return null
	var h := heart_hazard("inversion", to_local(player.global_position), MEND_FOLD, "", MEND_FOLD_PERIOD)
	h.name = "YsoltFold"
	h.lifetime = MEND_FOLD_TIME
	mend_folds += 1
	Vfx.flash(self, player.global_position + Vector3(0, 0.8, 0), MEND_FOLD * 0.5, Color(1.0, 0.92, 0.7, 0.6), 0.4)
	return h


func _on_flag(flag: String, on: bool) -> void:
	if not on or not CLAMPS.has(flag) or not is_inside_tree():
		return
	var n := count_flags(CLAMPS)
	if n == CLAMPS.size():
		if not GameState.has_flag(STILLED):
			GameState.set_flag(STILLED)
		EventBus.message.emit("The third clamp bites. Round the standing stones the veins go dark, and the circle in the middle closes like an eye.",
			Color(1.0, 0.85, 0.6))
	else:
		EventBus.message.emit("Vein clamps shut: %d / %d" % [n, CLAMPS.size()], Color(1.0, 0.85, 0.6))
