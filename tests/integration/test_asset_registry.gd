extends RefCounted
## Day 15: generated (Meshy) assets are registered, validated and loaded behind the procedural
## fallback.

var runner


func _restore() -> void:
	AssetRegistry.enabled = true
	AssetRegistry.reload()


func test_registered_assets_meet_standards() -> void:
	AssetRegistry.reload()
	var list := AssetRegistry.entries()
	runner.check(list.size() >= 3, "registry lists the Day 15 assets (%d)" % list.size())
	var ids := {}
	for e in list:
		var entry := e as Dictionary
		var id := str(entry.get("id", ""))
		runner.check(id != "" and not ids.has(id), "unique id %s" % id)
		ids[id] = true
		for key in ["name", "kind", "region", "quality_tier", "status", "source", "path", "targets", "fallback",
				"textures", "poly_budget", "lod", "rigging", "animation", "import_status", "meshy_task_ids", "credits_spent"]:
			runner.check(entry.has(key), "%s has %s" % [id, key])
		var report := AssetCheck.inspect(str(entry["path"]))
		# Optional in-game scale (EnemyDefinition.model_scale) for models generated smaller than final size.
		if report.get("ok", false) and entry.has("model_scale"):
			report["height"] = float(report["height"]) * float(entry["model_scale"])
		var probs := AssetCheck.problems(report, str(entry["kind"]))
		runner.check(probs.is_empty(), "%s meets the %s standard %s" % [id, entry["kind"], probs])
		var fb := str(entry["fallback"])
		runner.check(fb == "" or ResourceLoader.exists(fb), "%s keeps its procedural fallback" % id)
		for a in entry.get("attachments", []):
			runner.check(ResourceLoader.exists(str((a as Dictionary)["path"])), "%s attachment exists" % id)
	runner.check(AssetRegistry.credits_spent() <= 3100 - 500, "spend keeps the 500-credit reserve")


func test_resolve_and_fallback() -> void:
	AssetRegistry.reload()
	var warrior := "res://assets/characters/CHR_Warrior.glb"
	runner.check(AssetRegistry.resolve("class:warden", warrior).ends_with("CHR_Warden_HQ.glb"), "warden uses the HQ model")
	runner.check(AssetRegistry.resolve("class:warrior", warrior) == warrior, "warrior keeps the shared procedural model")
	runner.check(AssetRegistry.resolve("enemy:skeleton", "x").ends_with("ENM_Skeleton_HQ.glb"), "skeleton uses the HQ model")
	runner.check(AssetRegistry.resolve("", warrior) == warrior, "no target: procedural")
	AssetRegistry.enabled = false
	runner.check(AssetRegistry.resolve("class:warden", warrior) == warrior, "disabled: procedural")
	AssetRegistry.enabled = true
	# Unapproved or missing files never replace the procedural model.
	AssetRegistry._loaded = true
	AssetRegistry._data = {"assets": [
		{"id": "a", "status": "draft", "path": "res://assets/characters/meshy/CHR_Warden_HQ.glb", "targets": ["class:x"]},
		{"id": "b", "status": "approved", "path": "res://assets/missing.glb", "targets": ["class:y"]}]}
	runner.check(AssetRegistry.resolve("class:x", warrior) == warrior, "draft entry ignored")
	runner.check(AssetRegistry.resolve("class:y", warrior) == warrior, "missing file ignored")
	_restore()


func test_visual_loads_hq_with_attachment() -> void:
	AssetRegistry.reload()
	var vis := CharacterVisual.new()
	vis.load_model("res://assets/characters/CHR_Warrior.glb", 1.0, "class:warden")
	runner.check(vis.model_path.ends_with("CHR_Warden_HQ.glb"), "HQ model loaded")
	for clip in ["Idle", "Run", "Dodge", "Attack", "Attack2", "Cast", "Hit", "Death"]:
		runner.check(vis.has(clip), "warden HQ has %s" % clip)
	runner.check(vis.anim.get_animation("Run").loop_mode == Animation.LOOP_LINEAR, "Run loops")
	runner.check(not vis.model.find_children("Attach_*", "BoneAttachment3D", true, false).is_empty(), "sword mounted on the hand")
	vis.free()
	AssetRegistry.enabled = false
	var proc := CharacterVisual.new()
	proc.load_model("res://assets/characters/CHR_Warrior.glb", 1.0, "class:warden")
	runner.check(proc.model_path.ends_with("CHR_Warrior.glb"), "procedural when disabled")
	runner.check(proc.model.find_children("Attach_*", "BoneAttachment3D", true, false).is_empty(), "no attachment on procedural")
	proc.free()
	_restore()
