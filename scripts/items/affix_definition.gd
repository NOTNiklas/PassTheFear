class_name AffixDefinition
extends Resource

@export var affix_id: String = ""
## prefix | suffix
@export var kind: String = "prefix"
@export var stat: String = ""
## Display text, "{v}" is replaced by the rolled value.
@export var text: String = "+{v}"
## Rows of [min_item_level, min_value, max_value, weight] (one per tier, low to high).
@export var tiers: Array = []
## Item tags that may roll this affix (any match).
@export var allowed_tags: PackedStringArray = []
## Only one affix per group can be on an item.
@export var group: String = ""
@export var is_float: bool = false
## Lowest item rarity that can roll this affix (Day 13; 1 = Magic, 3 = Epic).
@export var min_rarity: int = 1
