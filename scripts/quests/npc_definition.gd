class_name NpcDefinition
extends Resource
## VS-01s: a talking NPC. LayoutNPC places one by id; the dialogue panel shows the greeting, then one
## line per quest the NPC gives or takes back. VS-03 adds full dialogue trees and voice.

@export var npc_id: String = ""
@export var display_name: String = ""
## Small line under the name plate ("Captain of the Camp").
@export var title: String = ""
@export_multiline var greeting: String = ""
## Appearance: a class id whose character model the NPC wears when no own model is registered as
## "npc:<npc_id>" in AssetRegistry (A-10), and a tint for the name plate.
@export var look_class: String = "warrior"
@export var plate_color: Color = Color(0.95, 0.85, 0.6)
## Lines keyed by quest id: {"q_id": {"offer": "...", "active": "...", "turn_in": "...", "done": "..."}}.
@export var quest_lines: Dictionary = {}
