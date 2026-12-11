class_name QuestDefinition
extends Resource

@export var quest_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var prerequisites: PackedStringArray = []
## VS-01s: the NPC who offers the quest ("" = it starts by itself once its prerequisites are done).
@export var giver: String = ""
## The NPC who takes it back ("" = it completes by itself when every objective is done).
@export var turn_in: String = ""
## Objectives: [{id, text, type, target, count}]. Types:
##   kill (enemy id or "any"), kill_boss (boss id), reach (reach-trigger id), collect,
##   talk (npc id), interact (world flag a lever/bell/beacon sets), event (world flag an event sets),
##   item (quest item id held in the quest bag).
@export var objectives: Array = []
@export var reward_xp: float = 0.0
@export var reward_items: PackedStringArray = []
@export var reward_passive_points: int = 0
