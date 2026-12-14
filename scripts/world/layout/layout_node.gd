@tool
class_name LayoutNode
extends Node3D
## Base of every authored layout marker (VS-01a). A marker is an empty Node3D at runtime; the area reads
## it and builds the real thing through the AreaBase helpers, so authored and code-built areas behave
## the same. In the editor each marker draws a preview as internal children (never saved).
## documentation/architecture/AREA_LAYOUT.md

const ENV := "res://assets/environment/ENV_%s.glb"
var _preview_root: Node3D


func _ready() -> void:
	if Engine.is_editor_hint():
		refresh_preview()


## Rebuilds the editor preview (call from export setters).
func refresh_preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if _preview_root != null:
		_preview_root.queue_free()
	_preview_root = Node3D.new()
	add_child(_preview_root, false, Node.INTERNAL_MODE_BACK)
	_build_preview(_preview_root)


## Override: add preview nodes under `root`.
func _build_preview(_root: Node3D) -> void:
	pass


static func env_model(env_name: String) -> Node3D:
	var path := AreaBase.env_path(env_name)
	var ps: PackedScene = load(path) if path != "" and ResourceLoader.exists(path) else null
	return ps.instantiate() as Node3D if ps != null else null


static func preview_label(root: Node3D, text: String, color: Color, height: float = 2.5) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.01
	l.font_size = 32
	l.outline_size = 8
	l.modulate = color
	l.no_depth_test = true
	l.position.y = height
	root.add_child(l)


static func preview_disc(root: Node3D, radius: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.05
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	mi.material_override = m
	mi.position.y = 0.05
	root.add_child(mi)
