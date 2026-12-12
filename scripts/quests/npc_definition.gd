class_name NpcDefinition
extends Resource
## VS-01s: a talking NPC. LayoutNPC places one by id; the dialogue panel shows the greeting, then one
## line per quest the NPC gives or takes back. VS-03: flag-dependent greetings, conversation topics
## with branching dialogue, and NPC fates (an NPC leaves when its `absent_flag` is set).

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
## VS-03: greetings that replace `greeting` once a world flag is set: [{"flag": id, "text": "..."}].
## The last entry whose flag is set wins, so list them in story order.
@export var greetings: Array = []
## VS-03: conversation topics on the NPC's first page: [{"text": button, "node": dialogue node id,
## "requires_flag": "" (all of a comma list), "hide_flag": ""}].
@export var topics: Array = []
## VS-03: dialogue nodes: {node_id: {"text": "...", "options": [{"text": button, "next": node id
## ("" = back to the first page), "set_flag": "", "requires_flag": "", "close": false}]}}.
## A node without options gets a "Back" button.
@export var dialogue: Dictionary = {}
## VS-03: when this world flag is set the NPC is gone from the world (its fate in a quest choice).
@export var absent_flag: String = ""


## The greeting for the current world state.
func current_greeting() -> String:
	var g := greeting
	for e in greetings:
		if GameState.has_flag(str(e.get("flag", ""))):
			g = str(e.get("text", g))
	return g


## Every flag in a comma list is set ("" = no requirement).
static func flags_met(list: String) -> bool:
	for f in list.split(",", false):
		if not GameState.has_flag(f.strip_edges()):
			return false
	return true


## Topics shown now: their requirements are met and their hide flag is not set.
func current_topics() -> Array:
	var out: Array = []
	for t in topics:
		if not flags_met(str(t.get("requires_flag", ""))):
			continue
		var hide := str(t.get("hide_flag", ""))
		if hide != "" and GameState.has_flag(hide):
			continue
		out.append(t)
	return out


func is_absent() -> bool:
	return absent_flag != "" and GameState.has_flag(absent_flag)
