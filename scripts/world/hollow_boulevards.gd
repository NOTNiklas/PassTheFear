extends AreaBase
## The Hollow Boulevards (FP-12e): two grand avenues of Ostravel crossing at the parade plaza, lined with the marble
## fronts of houses that are hollow behind; echo citizens walk their last day along them. Stilled time lies on three
## crossroads (the west one runs on once its street lamp is lit); a stone bridge crosses the dry river north of the
## plaza.
## The Last Parade (REGION_CITY_OF_ECHOES §3.4): when the player steps into the plaza, three fields of stilled time
## settle between its fallen statues and the city's last parade marches in down the avenues in three waves (event
## `hollow_boulevards_last_parade`). Once they fall the parade lamp can be lit (`hollow_boulevards_parade_lamp`): the
## stilled time runs on and the plaza's reward chest appears.
## Authored in scenes/world/hollow_boulevards.tscn, composed by tools/layout/areas/hollow_boulevards.gd.

const EVENT := "hollow_boulevards_last_parade"
const PARADE_LAMP := "hollow_boulevards_parade_lamp"
## The three stilled fields of the parade: screen angles round the plaza's centre, distance and diameter.
const PATCH_ANGLES: Array[float] = [45.0, 165.0, 285.0]
const PATCH_R := 7.5
const PATCH_SIZE := 7.0

var event: AreaEvent
var patches: Array[Hazard] = []


func _init() -> void:
	area_id = "hollow_boulevards"


func populate() -> void:
	event = layout_result.get("events", {}).get(EVENT) as AreaEvent
	if event != null:
		event.wave_started.connect(_on_wave)
		if GameState.has_flag(EVENT) and not GameState.has_flag(PARADE_LAMP):
			still_plaza(true)  # won but the lamp left dark: the plaza stays stilled
	EventBus.world_flag_changed.connect(_on_flag)


## Screen polar offset → world offset (the camera looks at yaw 45°, as RegionComposition.P).
static func screen_offset(screen_deg: float, r: float) -> Vector3:
	var sx := cos(deg_to_rad(screen_deg)) * r
	var sy := sin(deg_to_rad(screen_deg)) * r
	return Vector3((sx - sy) * 0.70710678, 0.0, (-sx - sy) * 0.70710678)


func _on_wave(index: int) -> void:
	if index == 0:
		still_plaza(false)


## Lays the parade's three fields of stilled time on the plaza (once). `instant`: no ripple (built on entry).
func still_plaza(instant: bool) -> void:
	if not patches.is_empty() or event == null or GameState.has_flag(PARADE_LAMP):
		return
	for a in PATCH_ANGLES:
		var h := hazard(to_local(event.global_position) + screen_offset(a, PATCH_R), Vector2(PATCH_SIZE, PATCH_SIZE), true,
			PARADE_LAMP, 0.0, "time_slow")
		h.name = "ParadeStill"
		patches.append(h)
		if not instant:
			Vfx.ring(h, h.global_position + Vector3(0, 0.2, 0), PATCH_SIZE * 0.5, Color(0.7, 0.62, 1.0), 0.9)
	if not instant:
		Sfx.play("cold", event.global_position, 0.0, 0.0)
		EventBus.message.emit("The air of the plaza thickens and stops. Down the avenues, a parade begins to march.",
			Color(0.8, 0.75, 1.0))


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != PARADE_LAMP or not is_inside_tree() or event == null:
		return
	var ch := chest(to_local(event.global_position) + screen_offset(270.0, 3.4), event.rotation.y)
	Vfx.pillar(ch, ch.global_position, 3.0, AreaBase.ECHO_LAMP_WARM, 0.9)
	EventBus.message.emit("The parade lamp burns. Time runs on over the plaza, and the dust gives back what the parade left.",
		Color(1.0, 0.85, 0.6))
