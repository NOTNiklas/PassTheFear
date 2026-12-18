extends AreaBase
## The Thornheart (FP-09g): the heart of the Bloodwood. A short climb to a clearing walled in living thorn;
## the gate opens to the Heartwood Ember and the Thornheart Seed together. The Mother of the Thornheart
## waits beside the beating heart.
## Authored in scenes/world/thornheart.tscn, composed by tools/layout/areas/thornheart.gd.
## documentation/gameplay/REGION_BLOODWOOD.md §4.5

## The heart's beat: two pulses (lub-dub) per period, in seconds.
const BEAT_PERIOD := 1.6
const HEART_COLOR := Color(1.0, 0.16, 0.12)

var heart_light: OmniLight3D
var _beat_t := 0.0


func _init() -> void:
	area_id = "thornheart"


func populate() -> void:
	var heart := props.find_child("prop_thornheart", false, false) as Node3D if props != null else null
	if heart == null:
		return
	heart_light = OmniLight3D.new()
	heart_light.name = "HeartLight"
	heart_light.light_color = HEART_COLOR
	heart_light.omni_range = 14.0
	heart_light.shadow_enabled = false
	heart_light.position = Vector3(0, 2.6, 0)
	heart.add_child(heart_light)
	heart_light.light_energy = beat_energy(0.0)


## The light's energy at time `t` of the beat: a strong pulse, a weaker echo, then rest.
static func beat_energy(t: float) -> float:
	var p := fposmod(t, BEAT_PERIOD) / BEAT_PERIOD
	var lub := exp(-pow((p - 0.08) / 0.05, 2.0))
	var dub := 0.6 * exp(-pow((p - 0.28) / 0.05, 2.0))
	return 1.2 + 3.2 * maxf(lub, dub)


func _process(delta: float) -> void:
	if heart_light == null:
		return
	_beat_t += delta
	heart_light.light_energy = beat_energy(_beat_t)
