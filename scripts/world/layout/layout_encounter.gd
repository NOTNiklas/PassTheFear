@tool
class_name LayoutEncounter
extends LayoutNode
## A fixed group of enemies. Each one spawns at the node position plus a random offset inside
## ±spread (a single enemy stands exactly on the node). Ids cycle through `enemies`.

@export var encounter_id := "pack":
	set(v):
		encounter_id = v
		refresh_preview()
@export var enemies: Array[String] = ["skeleton"]:
	set(v):
		enemies = v
		refresh_preview()
@export var count := 3:
	set(v):
		count = v
		refresh_preview()
## Enemy.Rarity: 0 normal, 1 magic, 2 rare.
@export_range(0, 2) var rarity := 0:
	set(v):
		rarity = v
		refresh_preview()
@export var spread := Vector2(2.5, 2.0):
	set(v):
		spread = v
		refresh_preview()


## Spawns the group and returns the enemies.
func apply(area: AreaBase) -> Array:
	var out: Array = []
	if enemies.is_empty():
		return out
	var at := area.to_local(global_position)
	for i in count:
		var off := Vector3.ZERO if count == 1 else Vector3(area.rng.randf_range(-spread.x, spread.x), 0,
			area.rng.randf_range(-spread.y, spread.y))
		var e := area.spawn_enemy(enemies[i % enemies.size()], at + off, area.area_level, rarity)
		if e != null:
			out.append(e)
	return out


func _build_preview(root: Node3D) -> void:
	var col: Color = [Color(1, 0.3, 0.3, 0.35), Color(0.4, 0.5, 1, 0.35), Color(1, 0.85, 0.2, 0.4)][rarity]
	LayoutNode.preview_disc(root, maxf(0.8, maxf(spread.x, spread.y)), col)
	LayoutNode.preview_label(root, "%s: %d× %s" % [encounter_id, count, ", ".join(enemies)], Color(col, 1.0), 2.0)
