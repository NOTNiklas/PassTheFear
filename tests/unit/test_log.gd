extends RefCounted

var runner


func test_levels_history_and_counts() -> void:
	var prev_echo := Log.echo
	var prev_min := Log.min_level
	Log.echo = false
	Log.reset()
	Log.min_level = Log.Level.INFO
	Log.debug("test", "hidden")
	Log.info("test", "hello")
	Log.warn("test", "careful")
	Log.error("test", "broken")
	runner.check(Log.count(Log.Level.DEBUG) == 0, "debug filtered below min level")
	runner.check(Log.count(Log.Level.INFO) == 1 and Log.count(Log.Level.WARN) == 1, "info/warn counted")
	runner.check(Log.count(Log.Level.ERROR) == 1, "error counted")
	runner.check(Log.history.size() == 3, "history holds 3 lines")
	runner.check(Log.last(1)[0] == "[ERROR] test: broken", "line format")
	Log.min_level = Log.Level.DEBUG
	Log.debug("test", "visible")
	runner.check(Log.count(Log.Level.DEBUG) == 1, "debug enabled")
	Log.min_level = prev_min
	Log.echo = prev_echo
	Log.reset()


func test_ring_buffer_is_bounded() -> void:
	var prev_echo := Log.echo
	Log.echo = false
	Log.reset()
	for i in Log.HISTORY_SIZE + 25:
		Log.info("test", str(i))
	runner.check(Log.history.size() == Log.HISTORY_SIZE, "bounded to %d" % Log.HISTORY_SIZE)
	runner.check(Log.history[0].ends_with(": 25"), "oldest lines dropped first")
	Log.echo = prev_echo
	Log.reset()
