extends RefCounted
## Build versioning: one 0.000001 step per pushed batch, shown in the main menu.

var runner


func test_version_format() -> void:
	var v := GameVersion.string()
	runner.check(v == GameVersion.FALLBACK, "project setting matches fallback (%s)" % v)
	var parts := v.split(".")
	runner.check(parts.size() == 2 and parts[0].is_valid_int() and parts[1].length() == 6, "0.NNNNNN format")
	runner.check(GameVersion.label() == "v" + v, "label prefix")


func test_main_menu_shows_version() -> void:
	var menu: Control = load("res://scenes/ui/main_menu.tscn").instantiate()
	runner.add_child(menu)
	var lbl := menu.get_node_or_null("VersionLabel") as Label
	runner.check(lbl != null and lbl.text.contains(GameVersion.label()), "menu has the version label")
	menu.queue_free()
