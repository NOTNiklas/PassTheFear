class_name EliteModifierData
extends Resource
## Modifier rolled on magic (1) and rare (2) enemies. documentation/gameplay/BOSSES_AND_ELITES.md

@export var modifier_id: String = ""
## Shown before the enemy name ("Hasted Risen Skeleton").
@export var display_name: String = ""
@export_multiline var description: String = ""
## Added to the enemy's stats as the "elite" source.
@export var stats: Dictionary = {}
## Multiplies attack windup (< 1 = faster telegraphs).
@export var windup_mult: float = 1.0
## Extra status on the enemy's hits.
@export var hit_status: String = ""
@export var hit_status_chance: float = 0.0
## Death explosion (0 radius = none): telegraphed circle after `death_explosion_delay`.
@export var death_explosion_radius: float = 0.0
@export var death_explosion_delay: float = 0.8
@export var death_explosion_mult: float = 1.0
@export var death_explosion_type: String = "fire"
@export var color: Color = Color(1, 1, 1)
