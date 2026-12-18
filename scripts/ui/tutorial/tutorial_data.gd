class_name TutorialData
extends Resource
## QA-04: the tutorial's content (data/tutorial/tutorial.tres). Two lists of plain dictionaries:
##
## steps – the guided first minutes, shown one at a time in order. Keys:
##   id, title, text: the card. Text may hold {action} glyph tokens (see Tutorial.format).
##   event: the gameplay event that completes it (Tutorial.notify ids, e.g. "skill_0", "dodge").
##   events: optional list of further events that also complete it.
##   area: "any" (default), "hub" (Ashfall Camp only) or "wild" (outside the camp).
##   when: optional condition for showing it: "wounded", "has_gear", "has_point".
##
## hints – contextual one-time tips on a first occurrence. Keys: id, title, text, event (as above).
## Every step and hint is listed on the Help page of the pause menu.

@export var steps: Array[Dictionary] = []
@export var hints: Array[Dictionary] = []
