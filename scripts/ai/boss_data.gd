class_name BossData
extends Resource
## Boss definition on top of its EnemyDefinition (same id). Phases are BossPhaseData files with the
## same boss_id (data/boss_phases/). documentation/gameplay/BOSSES_AND_ELITES.md

@export var boss_id: String = ""
## The boss engages (intro, health bar, aggro) when the player comes this close.
@export var engage_range: float = 15.0
## Status ids the boss ignores entirely (e.g. "taunted").
@export var immune_statuses: PackedStringArray = []
@export var loot_rolls: int = 6
@export var loot_rarity_bonus: float = 300.0
## Item base ids always dropped on defeat (in addition to the rolls).
@export var guaranteed_items: PackedStringArray = []
## VS-01g: equipment drops rolled at rare rarity or better, on top of the rolls.
@export var guaranteed_rare: int = 0
@export var defeat_message: String = ""
## VS-01g: colour of the boss's rifts, rings, cracks and novas (purple = the Hollow King's chaos).
@export var accent_color: Color = Color(0.6, 0.2, 1.0)
