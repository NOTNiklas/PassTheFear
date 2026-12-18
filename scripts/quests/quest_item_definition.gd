class_name QuestItemDefinition
extends Resource
## VS-01s: an item in the quest bag (GameState.world.quest_items). Quest items cannot be dropped,
## sold or stashed. Quests check them with the `item` objective; doors and portals with `requires_item`.

@export var item_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Tint of the glow when it lies in the world and of its line in the quest log.
@export var color: Color = Color(1.0, 0.75, 0.3)
## ENV model shown where it lies in the world (blender/environment/build_interactives.py).
@export var model: String = "Sigil"
## FP-09h: a collectible is counted by `collect` objectives when picked up (QuestManager.notify_collect)
## and never kept in the quest bag. Enemies drop it while a collect objective needs it.
@export var collectible: bool = false
