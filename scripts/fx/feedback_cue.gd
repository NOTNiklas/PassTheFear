class_name FeedbackCue
extends Resource
## One audiovisual reaction to a gameplay action (Day 16): what to show (a Vfx shape), what to
## play (an Sfx sound) and how often. Played by the Feedback autoload; data in data/feedback/.

const VFX_KINDS := ["none", "flash", "ring", "sparks", "burst", "pillar", "streak", "shockwave"]

@export var cue_id: String = ""
@export var description: String = ""
## Shape from VFX_KINDS. burst = flash + sparks; shockwave = ring + flash; streak needs a direction.
@export var vfx: String = "none"
## Colour; status cues may take the status colour instead (use_source_color).
@export var color: Color = Color.WHITE
@export var use_source_color: bool = false
@export var size: float = 1.0
@export var lifetime: float = 0.3
@export var amount: int = 12
## Height above the position the effect is played at (hit centre of a body ≈ 1.0).
@export var height: float = 0.0
@export var sound: String = ""
@export var volume_db: float = 0.0
@export var pitch_variance: float = 0.08
## Simultaneous copies of the sound allowed (0 = no limit).
@export var max_voices: int = 3
## Minimum seconds between two plays of this cue (0 = none); throttles AoE spam.
@export var cooldown: float = 0.0
## Lowest quality tier (0 Low … 2 High) at which the VFX is shown; sound always plays.
@export var min_quality: int = 0
## Camera shake added when played near the player (0 = none).
@export var shake: float = 0.0
