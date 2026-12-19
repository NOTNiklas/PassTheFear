extends AreaBase
## The Sun Temple (FP-11g): the sun-temple of Kel Ammaran under its broken dome. The way of the furnace-sun leads
## from the Brass Graveyard's temple road to the Sun Gate, which opens only to the Sun Gear (Foreman Vask's defeat,
## `brass_vask_defeated`) and the Heart Ingot (Anvilheart's) together. Inside, the Sunswallower, the
## Sun-Devourer (3 phases: sun volleys; heat-vent pools and two Cinder Constructs; the red wind and the sun's
## flare). Its defeat sets `sunswallower_defeated` and opens the portal home to Emberrest.
## Authored in scenes/world/sun_temple.tscn, composed by tools/layout/areas/sun_temple.gd.
## documentation/gameplay/REGION_EMBER_WASTE.md §4.6

const GATE_FLAG := "brass_vask_defeated"
const GATE_ITEM := "heart_ingot"
const DEFEAT_FLAG := "sunswallower_defeated"


func _init() -> void:
	area_id = "sun_temple"


## True when the Sun Gate will open: the Sun Gear's flag is set and the Heart Ingot is in the quest bag.
static func gate_ready() -> bool:
	return GameState.has_flag(GATE_FLAG) and GameState.has_quest_item(GATE_ITEM)
