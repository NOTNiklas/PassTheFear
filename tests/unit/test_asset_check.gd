extends RefCounted
## Day 15: the asset validator measures GLBs and applies the per-kind standards.

var runner


func test_measures_procedural_assets() -> void:
	var r := AssetCheck.inspect("res://assets/characters/CHR_Witch.glb")
	runner.check(r["ok"], "witch loads")
	runner.check(float(r["height"]) > 1.5 and float(r["height"]) < 2.2, "human height (%.2f m)" % r["height"])
	runner.check(int(r["tris"]) > 1000 and int(r["bones"]) > 0, "tris and skeleton measured")
	runner.check((r["clips"] as Array).has("Idle") and (r["clips"] as Array).size() == 8, "8-clip contract")
	runner.check(r["lods"], "LOD generation on")
	runner.check(AssetCheck.problems(r, "character").is_empty(), "witch meets the character standard")
	var env := AssetCheck.inspect("res://assets/environment/ENV_Brazier.glb")
	runner.check(AssetCheck.problems(env, "environment").is_empty() and int(env["bones"]) == 0, "brazier is a valid prop")


func test_reports_problems() -> void:
	var warrior := AssetCheck.inspect("res://assets/characters/CHR_Warrior.glb")
	var probs := AssetCheck.problems(warrior, "character")
	runner.check(probs.size() == 1 and probs[0].begins_with("materials"), "warrior: material budget (%s)" % str(probs))
	var fake := {"ok": true, "tris": 30000, "materials": 2, "max_texture": 4096, "bones": 0, "clips": ["Idle"],
		"height": 0.4, "lods": false}
	var p2 := AssetCheck.problems(fake, "character")
	for needle in ["tris", "texture", "height", "no skeleton", "missing clip Run", "LOD"]:
		var hit := false
		for p in p2:
			hit = hit or p.contains(needle)
		runner.check(hit, "reports %s" % needle)
	runner.check(not AssetCheck.problems(AssetCheck.inspect("res://missing.glb"), "weapon").is_empty(), "missing file fails")
