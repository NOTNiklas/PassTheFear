@tool
class_name LayoutPoint
extends LayoutNode
## A named spot: player spawn, portal, chest, shrine or a service (stash, trader, smithy).
## Position and Y rotation come from the node.

enum Kind { SPAWN, PORTAL, CHEST, SHRINE, STASH, TRADER, SMITHY }
const SERVICE := {Kind.STASH: "stash", Kind.TRADER: "trader", Kind.SMITHY: "smithy"}
const COLORS := [Color(0.4, 1.0, 0.5), Color(0.5, 0.7, 1.0), Color(1.0, 0.85, 0.3), Color(0.6, 0.9, 1.0),
	Color(0.9, 0.8, 0.6), Color(0.9, 0.8, 0.6), Color(1.0, 0.6, 0.3)]

@export var kind: Kind = Kind.SPAWN:
	set(v):
		kind = v
		refresh_preview()
## SPAWN: the spawn point name ("default", "from_forest", ...).
@export var spawn_name := "default":
	set(v):
		spawn_name = v
		refresh_preview()
## PORTAL: target area id, the spawn point there and the label shown above the arch.
@export var target_area := "hub":
	set(v):
		target_area = v
		refresh_preview()
@export var target_spawn := "default"
@export var label := "":
	set(v):
		label = v
		refresh_preview()
## PORTAL: only built once this area id is in GameState.unlocked_areas ("" = always).
@export var requires_unlock := ""


func spawn_position(area: AreaBase) -> Vector3:
	return area.to_local(global_position)


func apply(area: AreaBase) -> Node3D:
	var pos := area.to_local(global_position)
	match kind:
		Kind.PORTAL:
			if requires_unlock != "" and not GameState.unlocked_areas.has(requires_unlock):
				return null
			var p := area.portal(pos, target_area, label if label != "" else SceneRouter.area_name(target_area), target_spawn)
			p.rotation.y = rotation.y
			return p
		Kind.CHEST:
			return area.chest(pos, rotation.y)
		Kind.SHRINE:
			var s := area.shrine(pos)
			s.rotation.y = rotation.y
			return s
		Kind.STASH, Kind.TRADER, Kind.SMITHY:
			return area.service_point(SERVICE[kind], pos, rotation.y)
	return null


func _build_preview(root: Node3D) -> void:
	var text: String = Kind.keys()[kind].to_lower()
	match kind:
		Kind.SPAWN:
			text = "spawn: " + spawn_name
			LayoutNode.preview_disc(root, 0.6, Color(0.4, 1.0, 0.5, 0.5))
		Kind.PORTAL:
			text = "portal → %s (%s)" % [target_area, label]
			var arch := LayoutNode.env_model("Arch")
			if arch != null:
				root.add_child(arch)
		Kind.CHEST, Kind.STASH:
			var c := LayoutNode.env_model("Chest")
			if c != null:
				root.add_child(c)
		Kind.SHRINE:
			var g := LayoutNode.env_model("Gravestone")
			if g != null:
				g.scale = Vector3.ONE * 1.8
				root.add_child(g)
		Kind.TRADER:
			var cr := LayoutNode.env_model("Crate")
			if cr != null:
				root.add_child(cr)
		Kind.SMITHY:
			var b := LayoutNode.env_model("Brazier")
			if b != null:
				b.scale = Vector3.ONE * 1.4
				root.add_child(b)
	LayoutNode.preview_label(root, text, COLORS[kind], 3.2)
