@tool
class_name LayoutNPC
extends LayoutNode
## VS-01s: a talking NPC (data/npcs). Faces the node's +Z axis. Talking opens the dialogue panel and
## counts for `talk` objectives; the "!" / "?" above the head shows quests to take or hand in.

@export var npc_id := "":
	set(v):
		npc_id = v
		refresh_preview()


func apply(area: AreaBase) -> Interactable:
	return area.npc(npc_id, area.to_local(global_position), rotation.y)


func _build_preview(root: Node3D) -> void:
	LayoutNode.preview_disc(root, 0.5, Color(1.0, 0.85, 0.4, 0.5))
	var arrow := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1, 0.1, 0.8)
	arrow.mesh = bm
	arrow.position = Vector3(0, 0.1, 0.5)
	root.add_child(arrow)
	var d: NpcDefinition = null
	if npc_id != "" and ResourceLoader.exists("res://data/npcs/%s.tres" % npc_id):
		d = load("res://data/npcs/%s.tres" % npc_id)
	LayoutNode.preview_label(root, "NPC " + (d.display_name if d != null else npc_id), Color(1.0, 0.85, 0.4), 2.3)
