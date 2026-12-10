class_name Log
extends RefCounted
## Project-wide logging. Static, so it works before autoloads exist and inside tests.
##   Log.info("save", "Saved slot %d" % slot)
##   Log.error("data", "Unknown skill id '%s'" % id)
## WARN/ERROR are forwarded to push_warning/push_error (visible in the editor debugger and
## counted by tests); everything is kept in a ring buffer for the debug overlay.

enum Level { DEBUG, INFO, WARN, ERROR }

const HISTORY_SIZE := 200
const LEVEL_NAMES := ["DEBUG", "INFO", "WARN", "ERROR"]

## Messages below this level are dropped. DEBUG is enabled with the env var ASHEN_LOG=debug.
static var min_level: int = Level.INFO
## When false, nothing is printed or forwarded to the engine (history and counters still update).
static var echo: bool = true
static var history: Array[String] = []
static var counts: Dictionary = {Level.DEBUG: 0, Level.INFO: 0, Level.WARN: 0, Level.ERROR: 0}
static var _configured := false


static func debug(channel: String, msg: String) -> void:
	write(Level.DEBUG, channel, msg)


static func info(channel: String, msg: String) -> void:
	write(Level.INFO, channel, msg)


static func warn(channel: String, msg: String) -> void:
	write(Level.WARN, channel, msg)


static func error(channel: String, msg: String) -> void:
	write(Level.ERROR, channel, msg)


static func write(level: int, channel: String, msg: String) -> void:
	_configure()
	if level < min_level:
		return
	counts[level] = int(counts.get(level, 0)) + 1
	var line := "[%s] %s: %s" % [LEVEL_NAMES[level], channel, msg]
	history.append(line)
	if history.size() > HISTORY_SIZE:
		history.pop_front()
	if not echo:
		return
	match level:
		Level.ERROR:
			push_error(line)
		Level.WARN:
			push_warning(line)
		_:
			print(line)


## Number of messages at `level` since start (or the last reset()).
static func count(level: int) -> int:
	return int(counts.get(level, 0))


static func last(n: int = 1) -> Array[String]:
	return history.slice(maxi(0, history.size() - n))


static func reset() -> void:
	history.clear()
	for k in counts.keys():
		counts[k] = 0


static func _configure() -> void:
	if _configured:
		return
	_configured = true
	if OS.get_environment("ASHEN_LOG").to_lower() == "debug":
		min_level = Level.DEBUG
