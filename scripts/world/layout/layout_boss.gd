@tool
class_name LayoutBoss
extends LayoutNode
## A boss with an arena seal and a return portal that opens after the defeat.
## The boss faces the node's +Z axis. Seal and portal positions are in area space.

@export var enemy_id := "cinder_abbot":
	set(v):
		enemy_id = v
		refresh_preview()
## Added to the area level.
@export var level_bonus := 1
@export var seal_point := Vector3(0, 0, 10):
	set(v):
		seal_point = v
		refresh_preview()
@export var seal_width := 12.0:
	set(v):
		seal_width = v
		refresh_preview()
## Return portal after the defeat ("" target = none).
@export var return_target := "hub"
@export var return_spawn := "default"
@export var return_label := "Return to camp"
@export var return_point := Vector3.ZERO
@export var return_delay := 3.0


func apply(area: AreaBase) -> Enemy:
	var boss := area.spawn_enemy(enemy_id, area.to_local(global_position), area.area_level + level_bonus, 0)
	if boss == null:
		return null
	boss.visual.face(Vector3(sin(rotation.y), 0, cos(rotation.y)), true)
	area.seal_boss_arena(boss, seal_point, seal_width)
	if return_target != "":
		boss.defeated.connect(func(_e: Enemy):
			await area.get_tree().create_timer(return_delay).timeout
			if area.is_inside_tree():
				area.portal(return_point, return_target, return_label, return_spawn))
	return boss


func _build_preview(root: Node3D) -> void:
	LayoutNode.preview_disc(root, 1.5, Color(0.8, 0.2, 1.0, 0.4))
	LayoutNode.preview_label(root, "BOSS " + enemy_id, Color(0.9, 0.5, 1.0), 4.0)
	var seal := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(seal_width, 3.0, 0.3)
	seal.mesh = bm
	seal.top_level = true
	root.add_child(seal)
	seal.global_position = seal_point + Vector3(0, 1.5, 0)
