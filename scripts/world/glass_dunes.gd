extends AreaBase
## The Glass Dunes (FP-11e): the dune sea below Emberrest, where the Concord's city burned to glass. Sandstorm
## lanes blow down the valleys; a vent fissure smoulders in the south-east basalt.
## The Red Wind (REGION_EMBER_WASTE §3.4): in the rib bowl, the ring of a sand-wyrm's ribs, three sandstorm lanes
## rise when the event starts and turn slowly round the bowl, and three waves of cinder constructs and dune
## stalkers come out of the sand (event `glass_dunes_red_wind`). Once they fall the wind-forge's valve "Bank the
## wind-forge" can be closed (`glass_dunes_wind_banked`): the storm lanes die down and the bowl's reward chest
## appears.
## Authored in scenes/world/glass_dunes.tscn, composed by tools/layout/areas/glass_dunes.gd.

const EVENT := "glass_dunes_red_wind"
const BANKED := "glass_dunes_wind_banked"
## The three storm lanes: their screen angles round the bowl's centre at the start, their distance from it,
## their size (width across, length along the wind), push and how fast the ring of lanes turns (deg/s).
const LANE_ANGLES: Array[float] = [90.0, 210.0, 330.0]
const LANE_R := 8.0
const LANE_SIZE := Vector2(4.5, 10.0)
const LANE_FLOW := 3.0
const TURN_SPEED := 10.0

var event: AreaEvent
## The pivot on the bowl's centre that carries (and turns) the Red Wind's lanes.
var red_wind: Node3D
var lanes: Array[Hazard] = []


func _init() -> void:
	area_id = "glass_dunes"


func populate() -> void:
	event = layout_result.get("events", {}).get(EVENT) as AreaEvent
	if event != null:
		event.wave_started.connect(_on_wave)
		if GameState.has_flag(EVENT) and not GameState.has_flag(BANKED):
			raise_wind(true)  # won but left unbanked: the red wind still blows round the bowl
	EventBus.world_flag_changed.connect(_on_flag)


## Screen polar offset → world offset (the camera looks at yaw 45°, as RegionComposition.P).
static func screen_offset(screen_deg: float, r: float) -> Vector3:
	var sx := cos(deg_to_rad(screen_deg)) * r
	var sy := sin(deg_to_rad(screen_deg)) * r
	return Vector3((sx - sy) * 0.70710678, 0.0, (-sx - sy) * 0.70710678)


func _on_wave(index: int) -> void:
	if index == 0:
		raise_wind(false)


## Raises the three storm lanes round the bowl (once). Each lane lies along the ring and blows round it
## (anticlockwise on screen); the pivot turns them. `instant`: no gust (built on entry).
func raise_wind(instant: bool) -> void:
	if red_wind != null or event == null or GameState.has_flag(BANKED):
		return
	red_wind = Node3D.new()
	red_wind.name = "RedWind"
	props.add_child(red_wind)
	red_wind.position = to_local(event.global_position)
	for a in LANE_ANGLES:
		var h := Hazard.new()
		h.name = "RedWindLane"
		h.kind = "sandstorm"
		h.flow = LANE_FLOW
		h.size = LANE_SIZE
		h.circle = false
		h.off_flag = BANKED
		h.dps = Hazard.dps_for_level(area_level)
		h.area = self
		red_wind.add_child(h)
		h.position = screen_offset(a, LANE_R)
		# −Z along the ring's tangent (anticlockwise on screen): the screen direction a + 90°
		var t := screen_offset(a + 90.0, 1.0)
		h.rotation.y = atan2(-t.x, -t.z)
		h.build()
		lanes.append(h)
		if not instant:
			Vfx.sparks(h, h.global_position + Vector3(0, 1.0, 0), Color(0.85, 0.6, 0.35), 40, 6.0, 1.2)
	if not instant:
		Sfx.play("gate", event.global_position, 0.0, 0.0)
		EventBus.message.emit("The red wind rises! The sand turns round the bowl like a grindstone.", Color(1.0, 0.7, 0.4))


func _physics_process(delta: float) -> void:
	if red_wind != null and not lanes.is_empty() and lanes[0].active:
		red_wind.rotation.y += deg_to_rad(TURN_SPEED) * delta


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != BANKED or not is_inside_tree() or event == null:
		return
	var c := chest(to_local(event.global_position), event.rotation.y)
	Vfx.pillar(c, c.global_position, 3.0, Color(1.0, 0.7, 0.35), 0.9)
	EventBus.message.emit("The wind-forge is banked. The red wind lies down, and the sand gives back what it buried.",
		Color(1.0, 0.8, 0.5))
