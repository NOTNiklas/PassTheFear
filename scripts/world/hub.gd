extends AreaBase
## Ashfall Camp: safe hub with shrine, stash, trader, smithy and portals.
## Since VS-01a the camp is authored in scenes/world/hub.tscn (Layout node); the Hollow Throne portal
## appears once the throne is unlocked (LayoutPoint.requires_unlock).
## documentation/architecture/AREA_LAYOUT.md


func _init() -> void:
	area_id = "hub"
