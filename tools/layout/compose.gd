extends Node
## VS-01c: writes an area scene from its composition script (LayoutComposer).
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- <area_id> [--fresh]
## (a scene, not `-s`, so the autoloads and class names exist)
## The composition is tools/layout/areas/<area_id>.gd: a RefCounted with the constants SCENE (the area
## scene to write), AREA_SCRIPT, ROOT_NAME and SEED, and `func compose(c: LayoutComposer) -> void`.
## Without --fresh the existing scene is loaded and only its "Layout/Composed" group is replaced; markers
## placed by hand elsewhere under "Layout" survive. documentation/architecture/AREA_LAYOUT.md

const AREAS := "res://tools/layout/areas/%s.gd"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not ResourceLoader.exists(AREAS % args[0]):
		printerr("usage: -- <area_id> [--fresh]   (needs tools/layout/areas/<area_id>.gd)")
		get_tree().quit(2)
		return
	var script: GDScript = load(AREAS % args[0])
	var k: Dictionary = script.get_script_constant_map()
	var scene_path: String = k["SCENE"]
	var root: Node3D
	if not args.has("--fresh") and ResourceLoader.exists(scene_path):
		root = (load(scene_path) as PackedScene).instantiate() as Node3D
	else:
		root = Node3D.new()
		root.name = k["ROOT_NAME"]
		root.set_script(load(k["AREA_SCRIPT"]))
	var c := LayoutComposer.new(root, int(k.get("SEED", 1)))
	var comp: Object = script.new()
	comp.call("compose", c)
	var err := c.save(scene_path)
	print("COMPOSE %s → %s: %s (%d composed markers, %d keep-out circles)" % [args[0], scene_path,
		error_string(err), c.count(), c.occupied.size()])
	root.free()
	get_tree().quit(0 if err == OK else 1)
