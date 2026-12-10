class_name QuestDefinition
extends Resource

@export var quest_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var prerequisites: PackedStringArray = []
## Objectives: [{id, text, type: kill|kill_boss|reach|collect, target, count}]
@export var objectives: Array = []
@export var reward_xp: float = 0.0
@export var reward_items: PackedStringArray = []
@export var reward_passive_points: int = 0
