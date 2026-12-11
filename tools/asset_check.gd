extends SceneTree
## CLI: .tools/godot --headless --path . -s tools/asset_check.gd -- <kind> <res://path.glb> [...]
## Prints the AssetCheck summary and problems; exit code 1 if any asset fails its standards.

const AC := preload("res://scripts/assets/asset_check.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("usage: -- <character|enemy|boss|npc|weapon|environment> <res://…glb> …")
		quit(2)
		return
	var kind := args[0]
	var bad := 0
	for p in args.slice(1):
		var r: Dictionary = AC.inspect(p)
		var probs: PackedStringArray = AC.problems(r, kind)
		print(AC.summary(r))
		for pr in probs:
			print("  PROBLEM ", pr)
		bad += 1 if not probs.is_empty() else 0
	print("ASSET CHECK: %d failing" % bad)
	quit(1 if bad > 0 else 0)
