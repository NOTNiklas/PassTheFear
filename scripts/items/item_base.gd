class_name ItemBase
extends Resource
## Immutable item template (a "base type"). Rolled values live in ItemInstance.

@export var base_id: String = ""
@export var display_name: String = ""
## weapon_1h | weapon_2h | bow | crossbow | staff | wand | claw | shield | focus | quiver |
## helmet | body | gloves | boots | belt | ring | amulet | currency | potion
@export var item_class: String = ""
## weapon | offhand | helmet | body | gloves | boots | belt | ring | amulet | artifact | "" (not equippable)
@export var slot: String = ""
@export var footprint: Vector2i = Vector2i(1, 1)
@export var required_level: int = 1
@export var drop_level: int = 1
@export var tags: PackedStringArray = []
## Weapon base values
@export var phys_min: float = 0.0
@export var phys_max: float = 0.0
@export var attack_speed: float = 1.0
@export var crit_chance: float = 5.0
@export var weapon_range: float = 2.4
## Implicit / base defence stats: stat -> value
@export var base_stats: Dictionary = {}
@export var stack_size: int = 1
@export var icon_color: Color = Color(0.7, 0.7, 0.7)
@export var icon_glyph: String = "?"
## Inventory icon override; empty = res://assets/ui/icons/items/<base_id>.png (IconLibrary).
@export var icon: Texture2D
@export_multiline var flavor: String = ""
## Legendary effect ids (Day 13, LegendaryEffects): behaviour hooks of Legendary/Mythic bases.
@export var legendary_effects: PackedStringArray = []
## FP-10h: a unique that a boss drops rarely, on top of its loot: the boss's enemy id ("" = none) and the
## chance per defeat (LootGenerator.boss_uniques). The item still drops from the general unique pool too.
@export var boss_drop: String = ""
@export var boss_drop_chance: float = 0.0
