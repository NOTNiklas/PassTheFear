extends RefCounted
## QA-02: boot splash (main scene, warm-up, skip, hand-off), loading screen, tips, router helpers.

var runner

const BOOT := "res://scenes/boot/boot.tscn"


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().process_frame


func test_main_scene_is_the_boot_splash() -> void:
	runner.check(str(ProjectSettings.get_setting("application/run/main_scene")) == BOOT, "main scene = boot")
	runner.check(BootSplash.NEXT == SceneRouter.MAIN_MENU, "boot hands off to the main menu")
	var icon := str(ProjectSettings.get_setting("application/config/icon", ""))
	runner.check(icon != "" and ResourceLoader.exists(icon), "window icon set (%s)" % icon)


func test_boot_warms_up_and_skips() -> void:
	var boot := (load(BOOT) as PackedScene).instantiate() as BootSplash
	boot.hand_off = false
	runner.add_child(boot)
	var done := [false]
	boot.finished.connect(func(): done[0] = true)
	await _frames(2)
	for k in ["telegraph_circle", "telegraph_ring", "telegraph_cone", "telegraph_line", "lit"]:
		runner.check(k in boot.warm_kinds, "warm-up draws %s" % k)
	runner.check(boot.state == "intro", "card is showing")
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	boot._input(ev)
	runner.check(boot.skipped and boot.state == "out", "any key skips to the fade-out")
	var until := Time.get_ticks_msec() + 4000
	while not done[0] and Time.get_ticks_msec() < until:
		await runner.get_tree().process_frame
	runner.check(done[0] and boot.state == "done", "boot finishes after a skip")
	runner.check(boot.warm_frames >= BootSplash.WARM_FRAMES, "warm-up drawn %d frames" % boot.warm_frames)
	runner.check(boot.get_node_or_null("Warmup") == null or boot.get_node("Warmup").is_queued_for_deletion(),
		"warm-up rig removed")
	boot.queue_free()
	Settings.suspend_ui_scale(false)
	await _frames(1)


func test_loading_screen() -> void:
	var ls := LoadingScreen.new()
	runner.add_child(ls)
	ls.setup("glade")
	runner.check(ls._title.text == "The Bleeding Glade", "area name shown")
	runner.check(ls._region.text.contains("Bloodwood") and ls._region.text.contains("8"), "region and level shown")
	ls.setup("fields")
	runner.check(ls._region.text.contains("Ashmark"), "region I named")
	for id in SceneRouter.AREAS:
		runner.check(LoadingScreen.art_for(id) != null, "%s has loading art" % id)
	runner.check(ls.tip_index >= 0 and ls._tip.text == LoadingTips.TIPS[ls.tip_index], "a tip is shown")
	ls.set_progress(0.5)
	ls.set_progress(0.3)
	runner.check(is_equal_approx(ls.target, 0.5), "progress never goes back")
	await _frames(3)
	runner.check(ls.shown > 0.0 and ls.shown <= 0.5, "bar eases towards the loader")
	ls.set_progress(1.0)
	var until := Time.get_ticks_msec() + 3000
	while not ls.bar_full() and Time.get_ticks_msec() < until:
		await runner.get_tree().process_frame
	runner.check(ls.bar_full(), "bar fills when loading is done")
	ls.queue_free()


func test_tips() -> void:
	runner.check(LoadingTips.TIPS.size() >= 12, "enough tips")
	for t in LoadingTips.TIPS:
		runner.check(t.length() > 20 and t.length() <= 140, "tip length: %s" % t.left(30))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var last := -1
	for i in 50:
		var n := LoadingTips.pick(rng, last)
		runner.check(n != last and n >= 0 and n < LoadingTips.TIPS.size(), "tip pick %d" % i)
		last = n


func test_router_helpers_and_music_fade() -> void:
	runner.check(SceneRouter.area_for_scene(SceneRouter.AREAS["fields"]["scene"]) == "fields", "area of a scene")
	runner.check(SceneRouter.area_for_scene(SceneRouter.MAIN_MENU) == "", "menu is not an area")
	var seen := [0.0]
	var ps: PackedScene = await SceneRouter.load_scene(SceneRouter.MAIN_MENU, func(p: float): seen[0] = maxf(seen[0], p))
	runner.check(ps != null, "threaded load returns the scene")
	Music.fade_out(0.0)
	runner.check(Music.duck == 0.0, "music fades out")
	Music.fade_in(0.0)
	runner.check(Music.duck == 1.0, "music fades back in")
