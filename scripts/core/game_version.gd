class_name GameVersion
extends RefCounted
## Build version shown in the main menu. One bump per pushed batch (0.100010, 0.100011, …)
## until the full release v1.0. Source of truth: project.godot application/config/version,
## bumped with tools/bump_version.sh. See documentation/production/BUILDS.md.

const FALLBACK := "0.100020"


static func string() -> String:
	return str(ProjectSettings.get_setting("application/config/version", FALLBACK))


static func label() -> String:
	return "v" + string()
