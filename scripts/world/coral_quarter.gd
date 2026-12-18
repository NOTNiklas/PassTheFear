extends AreaBase
## The Coral Quarter (FP-10e): the drowned city's palace streets, overgrown with coral. Three sluice wheels
## at the canal heads each still one mill-race and one side of the reading hall's moat; with all three shut
## the hall's water-gate opens on Archivist Thessane, who drops the Tide Sigil.
## Authored in scenes/world/coral_quarter.tscn, composed by tools/layout/areas/coral_quarter.gd.
## documentation/gameplay/REGION_SUNKEN_CROWN.md §4.3

const SLUICES: Array[String] = ["coral_sluice_west", "coral_sluice_north", "coral_sluice_east"]


func _init() -> void:
	area_id = "coral_quarter"


func populate() -> void:
	EventBus.world_flag_changed.connect(_on_flag)


static func closed_sluices() -> int:
	var n := 0
	for f in SLUICES:
		if GameState.has_flag(f):
			n += 1
	return n


func _on_flag(flag: String, on: bool) -> void:
	if not on or not SLUICES.has(flag) or not is_inside_tree():
		return
	var n := closed_sluices()
	if n == SLUICES.size():
		EventBus.message.emit("The last sluice slams shut. Around the reading hall the moat sinks away.", Color(0.6, 0.95, 0.9))
	else:
		EventBus.message.emit("Sluices closed: %d / %d" % [n, SLUICES.size()], Color(0.6, 0.95, 0.9))
