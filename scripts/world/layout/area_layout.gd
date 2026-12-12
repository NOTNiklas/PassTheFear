@tool
class_name AreaLayout
extends Node3D
## Root of an authored area layout (VS-01a). Holds the area's look (fog, ambient, sun), its ground
## and outer bounds, and any number of layout markers below it in any grouping. AreaBase finds a child
## named "Layout" and builds the area from it in three passes:
##   spawns   → before the player spawns (LayoutPoint SPAWN)
##   build    → environment, ground, bounds, ground patches, floors, walls, props, lights, gates
##              (navigation is baked after)
##   populate → portals, chests, shrines, services, waypoints, switches, quest items, signs, NPCs,
##              encounters, events (with their waves), hazards, bosses
## documentation/architecture/AREA_LAYOUT.md

@export_group("Look")
@export var background_color := Color(0.03, 0.035, 0.045)
@export var fog_color := Color(0.12, 0.13, 0.16)
@export var fog_density := 0.012
@export var ambient_color := Color(0.42, 0.45, 0.55)
@export var ambient_energy := 0.55
@export var sun_color := Color(0.75, 0.78, 0.9)
@export var sun_energy := 0.75
## Sun direction in degrees (pitch, yaw, roll). VS-01k: the default matches AreaBase; Ashmark areas
## use a low side light (e.g. -38, -50, 0) so walls and rocks get form instead of flat front light.
@export var sun_rotation := Vector3(-52, 35, 0)
@export_group("Ground")
## Walkable ground box (x, z) and its centre.
@export var ground_size := Vector2(60, 60)
@export var ground_center := Vector3.ZERO
## VS-01d: turns the ground box about its centre (degrees).
@export var ground_yaw := 0.0
## Invisible walls around this rectangle (x, z); zero size = none.
@export var bounds := Rect2()
## VS-01d: turns the bounds rectangle about its centre (degrees), for areas laid out in screen directions.
@export var bounds_yaw := 0.0


func markers() -> Array:
	var out: Array = []
	_collect(self, out)
	return out


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is LayoutNode:
			out.append(c)
		if c is LayoutEvent:
			continue  # its encounters are waves: the event spawns them itself
		_collect(c, out)


func apply_spawns(area: AreaBase) -> void:
	for m in markers():
		if m is LayoutPoint and m.spawn_key() != "":
			area.spawns[m.spawn_key()] = m.spawn_position(area)


func apply_build(area: AreaBase) -> void:
	area.env.background_color = background_color
	area.env.fog_light_color = fog_color
	area.env.fog_density = fog_density
	area.env.ambient_light_color = ambient_color
	area.env.ambient_light_energy = ambient_energy
	area.sun.light_color = sun_color
	area.sun.light_energy = sun_energy
	area.sun.rotation_degrees = sun_rotation
	area.ground(ground_size, ground_center, deg_to_rad(ground_yaw))
	if bounds.has_area():
		area.bounds(bounds, deg_to_rad(bounds_yaw))
	for m in markers():
		if m is LayoutFloor or m is LayoutWall or m is LayoutProp or m is LayoutLight or m is LayoutGround \
				or m is LayoutDoor:
			var built = m.apply(area)
			if m is LayoutDoor and built != null:
				area.layout_result.get_or_add("doors", []).append(built)


## Returns {"encounters": {encounter_id: [Enemy]}, "bosses": [Enemy], "points": [Node3D],
## "npcs": [Interactable], "events": {event_id: AreaEvent}, "hazards": [Hazard], "doors": [Door]}.
## Doors are built in the build pass (before the navigation bake) and handed on here.
func apply_populate(area: AreaBase) -> Dictionary:
	var res := {"encounters": {}, "bosses": [], "points": [], "npcs": [], "events": {}, "hazards": [],
		"doors": area.layout_result.get("doors", [])}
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
		elif m is LayoutNPC:
			var who = m.apply(area)
			if who != null:  # VS-03: an absent NPC (its fate) is not built
				res["npcs"].append(who)
		elif m is LayoutEvent:
			res["events"][m.event_id] = m.apply(area)
		elif m is LayoutHazard:
			res["hazards"].append(m.apply(area))
	return res
