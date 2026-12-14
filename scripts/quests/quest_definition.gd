class_name QuestDefinition
extends Resource

@export var quest_id: String = ""
## VS-03: "main" (the region's story chain, gold in the log) or "side".
@export var kind: String = "main"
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
##   item (quest item id held in the quest bag),
##   enter (area id, VS-03: entering it or having been there).
## interact / event / item / enter / kill_boss also count what the world already holds when the quest
## starts (flags, the quest bag, areas visited, bosses defeated), so the chain never soft-locks.
@export var objectives: Array = []
@export var reward_xp: float = 0.0
@export var reward_items: PackedStringArray = []
@export var reward_passive_points: int = 0
## VS-03: a decision made when handing the quest in. Empty = a plain "Complete". Each choice:
##   {id, text (the button), line (the NPC's answer), flag (world flag it sets), reward_xp, reward_items}
## on top of the quest's own rewards. The flag drives later dialogue and NPC fates.
@export var choices: Array = []
