extends AreaBase
## The Drowned Causeway (FP-10e): the processional road across the drained sea floor from the cliff foot
## below Saltmere to the drowned city. Currents run across the tidal flats and along the road.
## The Turning Tide (REGION_SUNKEN_CROWN §3.4): in the dry Plaza of Tides the sea pours back in through
## three culverts – whirlpools open in front of them when the event starts – and three waves of drowned rise
## (event `causeway_turning_tide`). Once they fall, the sluice wheel "Seal the culverts" can be turned
## (`causeway_culverts_sealed`): the whirlpools still and the plaza's reward chest appears.
## Authored in scenes/world/causeway.tscn, composed by tools/layout/areas/causeway.gd.

const EVENT := "causeway_turning_tide"
const SEALED := "causeway_culverts_sealed"
## The culverts round the plaza: screen angles (0 = right, 90 = up the screen) and the whirlpools' distance
## from the event's centre. The composition builds the culvert mouths behind these points.
const CULVERT_ANGLES: Array[float] = [90.0, 210.0, 330.0]
const CULVERT_R := 10.5
const WHIRL_SIZE := 5.0
const WHIRL_FLOW := 2.6

var event: AreaEvent
var whirlpools: Array[Hazard] = []


func _init() -> void:
	area_id = "causeway"


func populate() -> void:
	event = layout_result.get("events", {}).get(EVENT) as AreaEvent
	if event != null:
		event.wave_started.connect(_on_wave)
		if GameState.has_flag(EVENT) and not GameState.has_flag(SEALED):
			open_culverts(true)  # won but left unsealed: the water still pours in
	EventBus.world_flag_changed.connect(_on_flag)


## Screen polar offset → world offset (the camera looks at yaw 45°, as RegionComposition.P).
static func culvert_offset(screen_deg: float, r: float) -> Vector3:
	var sx := cos(deg_to_rad(screen_deg)) * r
	var sy := sin(deg_to_rad(screen_deg)) * r
	return Vector3((sx - sy) * 0.70710678, 0.0, (-sx - sy) * 0.70710678)


func _on_wave(index: int) -> void:
	if index == 0:
		open_culverts(false)


## Opens the three whirlpools in front of the culverts (once). `instant`: no splash (built on entry).
func open_culverts(instant: bool) -> void:
	if not whirlpools.is_empty() or event == null or GameState.has_flag(SEALED):
		return
	for a in CULVERT_ANGLES:
		var pos := to_local(event.global_position) + culvert_offset(a, CULVERT_R)
		var h := hazard(pos, Vector2(WHIRL_SIZE, WHIRL_SIZE), true, SEALED, 0.0, "whirlpool", WHIRL_FLOW)
		h.name = "Culvert"
		whirlpools.append(h)
		if not instant:
			Vfx.sparks(h, h.global_position + Vector3(0, 0.6, 0), Color(0.7, 0.95, 1.0), 40, 5.0, 1.2)
			Vfx.ring(h, h.global_position + Vector3(0, 0.1, 0), WHIRL_SIZE, Color(0.4, 0.85, 1.0), 0.9)
	if not instant:
		Sfx.play("gate", event.global_position, 2.0, 0.0)
		EventBus.message.emit("The culverts roar open. The sea is coming back in!", Color(0.6, 0.9, 1.0))


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != SEALED or not is_inside_tree() or event == null:
		return
	var c := chest(to_local(event.global_position), event.rotation.y)
	Vfx.pillar(c, c.global_position, 3.0, Color(0.4, 0.95, 0.9), 0.9)
	EventBus.message.emit("The culverts are sealed. The plaza drains, and something glints where the water was.",
		Color(0.6, 0.95, 0.9))
