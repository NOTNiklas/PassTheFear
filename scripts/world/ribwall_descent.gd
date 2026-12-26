extends HeartArea
## The Ribwall Descent (FP-14e): a slope down through the ribs of a thing that walked before the world, levels 31–32.
## Rib passages, lone ribs, ash mounds and the first live heart veins.
## The First Beat (REGION_HEART_BENEATH §3.4): when the player steps into the rib hall it wakes (event
## `ribwall_descent_first_beat`): four heart veins open in the hall's floor and beat, two inversions open between the
## ribs, and three waves of marrow crawlers, vein hounds and ashen augurs come up from below. Once they fall the hall's
## vein clamp can be screwed shut (`ribwall_descent_clamped`): the veins go dark, the folds close and the reward chest
## appears.
## Exits: Hearthdeep (south), the Unmade Shallows (east), the skull stair down to the Marrow Vaults (north; FP-14f).
## Authored in scenes/world/ribwall_descent.tscn, composed by tools/layout/areas/ribwall_descent.gd.
## documentation/gameplay/REGION_HEART_BENEATH.md §4.2

const EVENT := "ribwall_descent_first_beat"
const CLAMPED := "ribwall_descent_clamped"
## The rib hall (screen metres), shared with the layout.
const HALL := Vector2(0, 0)
const HALL_R := 16.0
## The First Beat: four veins (screen angle, distance from the hall's centre) beating in two turns, and two inversions
## between the ribs.
const BEAT_VEINS: Array[Vector2] = [Vector2(45.0, 7.5), Vector2(135.0, 7.5), Vector2(225.0, 7.5), Vector2(315.0, 7.5)]
const BEAT_VEIN_SIZE := 5.0
const BEAT_PERIOD := 4.0
const BEAT_FOLDS: Array[Vector2] = [Vector2(110.0, 11.5), Vector2(290.0, 11.5)]
const BEAT_FOLD_SIZE := 5.0
const FOLD_PERIOD := 5.0
## Road points (screen) the layout's veins throw the player along: the entry passage, the hall's roads, the exits.
const ROADS: Array[Vector2] = [Vector2(0, -56), Vector2(0, -44), Vector2(-2, -30), Vector2(0, -18), Vector2(18, 2),
	Vector2(34, 4), Vector2(50, 6), Vector2(0, 20), Vector2(2, 38), Vector2(0, 54)]

var event: AreaEvent
var beating: Array[Hazard] = []

## FP-14h: the hidden ledge's chest (S7) is at this screen point.
const LEDGE_CHEST := Vector2(-50.0, 31.0)


func _init() -> void:
	area_id = "ribwall_descent"


func populate() -> void:
	aim_beats(ROADS)
	event = layout_result.get("events", {}).get(EVENT) as AreaEvent
	if event != null:
		event.wave_started.connect(_on_wave)
		if GameState.has_flag(EVENT) and not GameState.has_flag(CLAMPED):
			first_beat(true)  # won but never clamped: the hall still beats
	EventBus.world_flag_changed.connect(_on_flag)


func _on_wave(index: int) -> void:
	if index == 0:
		first_beat(false)


## The rib hall wakes (once): four veins open and beat in two turns, two inversions open between the ribs. Every piece
## goes out with the clamp's flag. `instant`: no ripple (rebuilt on entry).
func first_beat(instant: bool) -> void:
	if not beating.is_empty() or GameState.has_flag(CLAMPED):
		return
	var ctr := screen(HALL)
	for i in BEAT_VEINS.size():
		var v := BEAT_VEINS[i]
		var a := deg_to_rad(v.x)
		var h := heart_hazard("heart_vein", ctr + screen(Vector2(cos(a), sin(a)) * v.y), BEAT_VEIN_SIZE, CLAMPED,
			BEAT_PERIOD, BEAT_PERIOD * 0.5 * float(i % 2))
		h.name = "FirstBeatVein"
		h.return_point = to_global(ctr)  # a beat throws the player into the hall, never against the ribs
		beating.append(h)
	for i in BEAT_FOLDS.size():
		var f := BEAT_FOLDS[i]
		var a2 := deg_to_rad(f.x)
		var fo := heart_hazard("inversion", ctr + screen(Vector2(cos(a2), sin(a2)) * f.y), BEAT_FOLD_SIZE, CLAMPED,
			FOLD_PERIOD, 1.0 + FOLD_PERIOD * 0.5 * float(i))
		fo.name = "FirstBeatFold"
		beating.append(fo)
	if not instant:
		Sfx.play("slam", to_global(ctr), 0.0, 0.0)
		Vfx.ring(self, to_global(ctr) + Vector3(0, 0.2, 0), HALL_R, AreaBase.HEART_GLOW, 1.2)
		EventBus.message.emit("The hall beats. Once, twice: the floor lifts under you, the veins in it open, and things climb out of the marrow.",
			Color(1.0, 0.55, 0.35))


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != CLAMPED or not is_inside_tree() or event == null:
		return
	var ch := chest(to_local(event.global_position) + screen(Vector2(0, -3.0)), event.rotation.y)
	Vfx.pillar(ch, ch.global_position, 3.0, AreaBase.HEART_GILT, 0.9)
	EventBus.message.emit("The clamp holds. The veins in the floor go dark, the folds close, and the hall lies still as bone again.",
		Color(1.0, 0.85, 0.6))
