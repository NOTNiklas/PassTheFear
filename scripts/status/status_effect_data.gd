class_name StatusEffectData
extends Resource
## Definition of one status effect (≙ Master Plan StatusEffectData). Runtime state lives in
## StatusController; this resource is never modified at runtime.

@export var status_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Element/category tags used by reactions and modifiers (fire, cold, lightning, chaos, poison,
## physical, blood, shadow, soul, water, mark, control).
@export var tags: PackedStringArray = []
## strongest   – one instance; a stronger application replaces it, a weaker one only extends time
## independent – every application is its own instance (up to max_stacks, oldest dropped)
## stacks      – one instance whose stack count grows (up to max_stacks); duration refreshes
@export var stack_rule: String = "strongest"
@export var max_stacks: int = 1
@export var default_duration: float = 2.0
## Used when an application gives no magnitude.
@export var default_magnitude: float = 0.0
## What the magnitude means: none | dps | slow | damage_taken | dot_taken | miss_chance (FP-11a: the
## bearer's attacks miss this often, Sand-Blinded)
@export var magnitude_kind: String = "none"
## Damage type of the damage over time ("" = no DoT). Elemental/chaos DoT is reduced by the
## matching resistance; physical DoT ignores armour.
@export var dot_type: String = ""
## damage_taken only applies to these damage types (empty = all).
@export var damage_taken_types: PackedStringArray = []
@export var disables_actions: bool = false
## Duration multiplier against bosses for disabling effects.
@export var boss_duration_mult: float = 1.0
@export var is_debuff: bool = true
@export var color: Color = Color(1, 1, 1)
@export var icon_glyph: String = "?"
## Status icon override; empty = res://assets/ui/icons/statuses/<status_id>.png (IconLibrary).
@export var icon: Texture2D

# ------------------------------------------------------------------ FP-09c (Bloodwood: Blight)
## `stacks` rule only: when the timer runs out, one stack falls off and the timer restarts with the
## last application's duration, instead of the whole status ending at once.
@export var decay_one_stack: bool = false
## Fraction of maximum life lost per stack while the status lasts (Blight: 0.02 = 2 % per stack).
@export var max_life_loss_per_stack: float = 0.0
## Reaching max_stacks consumes the status and applies this one instead (Blight → Overgrown).
@export var on_max_status: String = ""
## Fire damage dealt by the bearer burns away one stack (at most every 0.5 s).
@export var cleansed_by_fire: bool = false
