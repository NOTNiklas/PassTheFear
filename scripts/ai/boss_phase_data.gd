class_name BossPhaseData
extends Resource
## One boss phase. A phase starts when the boss's life ratio drops below `life_threshold`
## (phase 1 uses 1.0); phases never revert.

@export var phase_id: String = ""
@export var boss_id: String = ""
@export var phase_index: int = 1
@export var life_threshold: float = 1.0
## Melee patterns cycled in order when the target is in reach (Boss pattern library:
## cleave, slam, rifts). Out of reach the boss uses `ranged_pattern` if set.
@export var patterns: PackedStringArray = ["cleave", "slam"]
@export var ranged_pattern: String = "rifts"
## Multiplies windup and cooldown (< 1 = faster).
@export var speed_mult: float = 1.0
## Chance per physics frame to start an attack from up to `gap_close_range` (closes distance with rifts).
@export var gap_close_chance: float = 0.0
@export var gap_close_range: float = 16.0
@export var rift_count: int = 3
## Slams leave damaging cracks; cleaves chain into a slam.
@export var cracks_on_slam: bool = false
@export var followup_slam: bool = false
## Spawned once when the phase starts.
@export var summon_enemy_id: String = ""
@export var summon_count: int = 0
@export var summon_radius: float = 4.0
## FP-12a: > 0 = the summons arrive as echoes (Enemy.become_echo) that fade after this many seconds.
@export var summon_echo_time: float = 0.0
@export var message: String = ""
@export_group("Arena (VS-01g)")
## Every `nova_interval` seconds (0 = never) a telegraphed nova of `nova_radius` round the boss.
@export var nova_interval: float = 0.0
@export var nova_radius: float = 6.0
## From the start of the phase the arena burns beyond `edge_radius` metres from where the fight began
## (0 = off): the player team takes `edge_damage` × a hit every half second out there.
@export var edge_radius: float = 0.0
@export var edge_damage: float = 0.15
@export_group("Bloodwood (FP-09g)")
## The "volley" pattern: `volley_count` projectiles in a fan of `volley_spread` degrees at the target.
@export var volley_count: int = 5
@export var volley_spread: float = 50.0
## Every `pool_interval` seconds (0 = never) a telegraphed blight pool spreads under the target; it lasts
## `pool_time` seconds.
@export var pool_interval: float = 0.0
@export var pool_radius: float = 2.6
@export var pool_time: float = 12.0
## FP-10g: what the timed pools become. "" = blight mire (the Bloodwood); "whirlpool" = a whirlpool that drags
## the player to its eye (Hazard kind "whirlpool", pull WHIRLPOOL_PULL m/s, `pool_time` seconds).
## FP-11a: "heat_vent" = a forge vent that erupts every Boss.VENT_PERIOD s (Hazard kind "heat_vent").
## FP-12a: "time_slow" = a pool of stilled time (Hazard kind "time_slow": Time-Slows, slows projectiles).
## FP-13a: "gravity_well" = a gravity well that pulls the player to its eye and bends projectiles (Boss.WELL_PULL);
## "crumble" = the ground under the player cracks and falls open into the void (Hazard kind "crumble").
## FP-14a: "heart_vein" = a vein of ash-blood that beats (fire, throws the player off) every Boss.VEIN_PERIOD s
## and mends between beats (Hazard kind "heart_vein"); "inversion" = a fold of reality that turns the player and
## projectiles inside over through its centre every Boss.FOLD_PERIOD s (Hazard kind "inversion").
@export var pool_kind: String = ""
## "" = the arena edge burns (decals); "blight" = the edge becomes a ring of blight mire.
## FP-10: "current" = the edge becomes a maelstrom, a ring of current that sweeps the player round.
## FP-11a: "sandstorm" = the edge becomes a dust wall, a ring of sandstorm that drives the player inwards.
## FP-12a: "time_slow" = the still margin, a ring of stilled time: out at the edge the player crawls.
## FP-13a: "crumble" = the Unmaking, a ring of crumbling ground that falls open in turns (Boss.EDGE_TURNS).
## FP-14a: "heart_vein" = the Heartwall, a ring of heart veins that beat in turns (Boss.HEARTWALL_PERIOD) and throw
## the player standing on one back in towards the arena centre.
@export var edge_kind: String = ""
