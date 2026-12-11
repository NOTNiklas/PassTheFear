@tool
class_name AreaLayout
extends Node3D
## Root of an authored area layout (VS-01a). Holds the area's look (fog, ambient, sun), its ground
## and outer bounds, and any number of layout markers below it in any grouping. AreaBase finds a child
## named "Layout" and builds the area from it in three passes:
##   spawns   → before the player spawns (LayoutPoint SPAWN)
##   build    → environment, ground, bounds, floors, walls, props, lights (navigation is baked after)
##   populate → portals, chests, shrines, services, encounters, bosses
## documentation/architecture/AREA_LAYOUT.md

@export_group("Look")
@export var background_color := Color(0.03, 0.035, 0.045)
@export var fog_color := Color(0.12, 0.13, 0.16)
@export var fog_density := 0.012
@export var ambient_color := Color(0.42, 0.45, 0.55)
@export var ambient_energy := 0.55
@export var sun_color := Color(0.75, 0.78, 0.9)
@export var sun_energy := 0.75
@export_group("Ground")
## Walkable ground box (x, z) and its centre.
@export var ground_size := Vector2(60, 60)
@export var ground_center := Vector3.ZERO
## Invisible walls around this rectangle (x, z); zero size = none.
@export var bounds := Rect2()


func markers() -> Array:
	var out: Array = []
	_collect(self, out)
	return out


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is LayoutNode:
			out.append(c)
		_collect(c, out)


func apply_spawns(area: AreaBase) -> void:
	for m in markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.SPAWN:
			area.spawns[m.spawn_name] = m.spawn_position(area)


func apply_build(area: AreaBase) -> void:
	area.env.background_color = background_color
	area.env.fog_light_color = fog_color
	area.env.fog_density = fog_density
	area.env.ambient_light_color = ambient_color
	area.env.ambient_light_energy = ambient_energy
	area.sun.light_color = sun_color
	area.sun.light_energy = sun_energy
	area.ground(ground_size, ground_center)
	if bounds.has_area():
		area.bounds(bounds)
	for m in markers():
		if m is LayoutFloor or m is LayoutWall or m is LayoutProp or m is LayoutLight:
			m.apply(area)


## Returns {"encounters": {encounter_id: [Enemy]}, "bosses": [Enemy], "points": [Node3D]}.
func apply_populate(area: AreaBase) -> Dictionary:
	var res := {"encounters": {}, "bosses": [], "points": []}
	for m in markers():
		if m is LayoutPoint and m.kind != LayoutPoint.Kind.SPAWN:
			var n: Node3D = m.apply(area)
			if n != null:
				res["points"].append(n)
		elif m is LayoutEncounter:
			var list: Array = res["encounters"].get(m.encounter_id, [])
			list.append_array(m.apply(area))
			res["encounters"][m.encounter_id] = list
		elif m is LayoutBoss:
			var b: Enemy = m.apply(area)
			if b != null:
				res["bosses"].append(b)
	return res
