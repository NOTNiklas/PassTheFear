extends AreaBase
## The Crown Sanctum (FP-10g): the Drowned Emperor's round throne hall at the bottom of the trough. The way of
## the mage-kings leads to the Crown Gate, which opens only to the Tide Sigil (Archivist Thessane's defeat) and
## the Pearl Seal (Corallith's) together; the Emperor waits before his coral throne.
## Authored in scenes/world/crown_sanctum.tscn, composed by tools/layout/areas/crown_sanctum.gd.
## documentation/gameplay/REGION_SUNKEN_CROWN.md §4.6

const GATE_FLAG := "coral_thessane_defeated"
const GATE_ITEM := "pearl_seal"


func _init() -> void:
	area_id = "crown_sanctum"


## True when the Crown Gate will open: the Tide Sigil's flag is set and the Pearl Seal is in the quest bag.
static func gate_ready() -> bool:
	return GameState.has_flag(GATE_FLAG) and GameState.has_quest_item(GATE_ITEM)
