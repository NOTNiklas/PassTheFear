class_name ReactionData
extends Resource
## Definition of one elemental reaction (≙ Master Plan ReactionData). Evaluated by ReactionManager
## on CombatEvents; never modified at runtime. Rules: documentation/gameplay/REACTIONS.md

@export var reaction_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Event that is checked: "status_applied" or "hit".
@export var trigger: String = "hit"
## status_applied: the applied status must be one of these.
@export var trigger_statuses: PackedStringArray = []
## hit: the hit must have dealt damage of one of these types.
@export var trigger_damage_types: PackedStringArray = []
## The target must carry all of these statuses (after the trigger status was applied).
@export var required_statuses: PackedStringArray = []
## Higher wins when several reactions match the same event on the same target (only one fires).
@export var priority: int = 0
## Statuses removed from the target when the reaction fires.
@export var consumes: PackedStringArray = []
## burst = instant damage/status in radius; zone = ground area that ticks for zone_duration.
@export var effect: String = "burst"
@export var damage_type: String = "physical"
## Damage = damage_mult × base + flat_damage × (1 + 0.15 × (source level − 1)).
## base = damage dealt by the triggering hit, or (status trigger) the summed DoT per second of the
## required statuses.
@export var damage_mult: float = 0.0
@export var flat_damage: float = 0.0
## 0 = only the reacting target; > 0 also hits the target's allies within the radius.
@export var radius: float = 0.0
@export var apply_status: String = ""
## Magnitude of apply_status = base × this (≤ 0 → the status default).
@export var apply_magnitude_mult: float = 0.0
@export var apply_duration: float = -1.0
@export var zone_duration: float = 0.0
@export var zone_tick: float = 0.5
## Seconds before the same reaction can fire on the same target again.
@export var cooldown: float = 1.0
## Highest CombatEvents depth at which this reaction may still fire (chains stop beyond it).
@export var max_chain_depth: int = 3
@export var color: Color = Color(1, 1, 1)
