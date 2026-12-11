extends AreaBase
## The Ember Crucible (Day 19): the vertical test arena. One compact route through every core system
## in 10–15 minutes: camp with smithy and shrine → two packs in a walled lane → an elite in the
## courtyard (with a chest) → the Cinder Abbot in a sealed arena → portal home.
## Since VS-01a the whole area is authored in scenes/world/crucible.tscn (Layout node: props, walls,
## floors, lights, points, encounters lane_a / lane_b / elite / elite_guard, boss). This script only
## names the area and exposes the boss and the elite for drivers and tests.
## documentation/gameplay/VERTICAL_ARENA.md, documentation/architecture/AREA_LAYOUT.md

var boss: Enemy
var elite: Enemy


func _init() -> void:
	area_id = "crucible"


func populate() -> void:
	var bosses: Array = layout_result.get("bosses", [])
	boss = bosses[0] if not bosses.is_empty() else null
	var elites: Array = layout_result.get("encounters", {}).get("elite", [])
	elite = elites[0] if not elites.is_empty() else null
