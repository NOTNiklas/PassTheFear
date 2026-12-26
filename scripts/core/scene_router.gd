extends Node
## Scene transitions (QA-02). Areas are referenced by stable ids. Entering an area shows the loading
## screen (LoadingScreen) over the outgoing scene, loads the area threaded with a real progress bar,
## lets the new scene draw a few frames under the screen (shaders compile there, not in play), then
## fades the screen away; any other change (main menu, boot) cross-fades from a still of the last frame.
## Music and ambience fade out and back in around each change. No black or blank frame is ever shown.

const AREAS := {
	"hub": {"scene": "res://scenes/world/hub.tscn", "name": "Ashfall Camp", "level": 1},
	"fields": {"scene": "res://scenes/world/fields.tscn", "name": "The Cinder Fields", "level": 2},
	"mines": {"scene": "res://scenes/world/mines.tscn", "name": "The Smoldering Mines", "level": 4},
	"ramparts": {"scene": "res://scenes/world/ramparts.tscn", "name": "The Broken Ramparts", "level": 5},
	"keep": {"scene": "res://scenes/world/keep.tscn", "name": "The Ashen Keep", "level": 6},
	"forest": {"scene": "res://scenes/world/forest.tscn", "name": "The Cursed Forest", "level": 2},
	"throne": {"scene": "res://scenes/world/throne.tscn", "name": "The Hollow Throne", "level": 5},
	"crucible": {"scene": "res://scenes/world/crucible.tscn", "name": "The Ember Crucible", "level": 2},
	# Region II – the Bloodwood (FP-09)
	"thornwatch": {"scene": "res://scenes/world/thornwatch.tscn", "name": "Thornwatch", "level": 7, "hub": "thornwatch"},
	"glade": {"scene": "res://scenes/world/glade.tscn", "name": "The Bleeding Glade", "level": 8, "hub": "thornwatch"},
	"rotmire": {"scene": "res://scenes/world/rotmire.tscn", "name": "The Rotmire", "level": 8, "hub": "thornwatch"},
	"hollow_root": {"scene": "res://scenes/world/hollow_root.tscn", "name": "The Hollow Root", "level": 9, "hub": "thornwatch"},
	"thornheart": {"scene": "res://scenes/world/thornheart.tscn", "name": "The Thornheart", "level": 10, "hub": "thornwatch"},
	# Region III – the Sunken Crown (FP-10)
	"saltmere": {"scene": "res://scenes/world/saltmere.tscn", "name": "Saltmere Landing", "level": 11, "hub": "saltmere"},
	"causeway": {"scene": "res://scenes/world/causeway.tscn", "name": "The Drowned Causeway", "level": 11, "hub": "saltmere"},
	"coral_quarter": {"scene": "res://scenes/world/coral_quarter.tscn", "name": "The Coral Quarter", "level": 12, "hub": "saltmere"},
	"tide_archive": {"scene": "res://scenes/world/tide_archive.tscn", "name": "The Tide Archive", "level": 13, "hub": "saltmere"},
	"pearl_vaults": {"scene": "res://scenes/world/pearl_vaults.tscn", "name": "The Pearl Vaults", "level": 14, "hub": "saltmere"},
	"crown_sanctum": {"scene": "res://scenes/world/crown_sanctum.tscn", "name": "The Crown Sanctum", "level": 15, "hub": "saltmere"},
	# Region IV – the Ember Waste (FP-11)
	"emberrest": {"scene": "res://scenes/world/emberrest.tscn", "name": "Emberrest Caravanserai", "level": 16, "hub": "emberrest"},
	"glass_dunes": {"scene": "res://scenes/world/glass_dunes.tscn", "name": "The Glass Dunes", "level": 16, "hub": "emberrest"},
	"brass_graveyard": {"scene": "res://scenes/world/brass_graveyard.tscn", "name": "The Brass Graveyard", "level": 17, "hub": "emberrest"},
	"underforge": {"scene": "res://scenes/world/underforge.tscn", "name": "The Underforge", "level": 18, "hub": "emberrest"},
	"crucible_deep": {"scene": "res://scenes/world/crucible_deep.tscn", "name": "The Crucible Deep", "level": 19, "hub": "emberrest"},
	"sun_temple": {"scene": "res://scenes/world/sun_temple.tscn", "name": "The Sun Temple", "level": 20, "hub": "emberrest"},
	# Region V – the City of Echoes (FP-12)
	"lampwick": {"scene": "res://scenes/world/lampwick.tscn", "name": "Lampwick Gate", "level": 21, "hub": "lampwick"},
	"hollow_boulevards": {"scene": "res://scenes/world/hollow_boulevards.tscn", "name": "The Hollow Boulevards", "level": 21, "hub": "lampwick"},
	"stopped_quarter": {"scene": "res://scenes/world/stopped_quarter.tscn", "name": "The Stopped Quarter", "level": 22, "hub": "lampwick"},
	"mirror_galleries": {"scene": "res://scenes/world/mirror_galleries.tscn", "name": "The Mirror Galleries", "level": 23, "hub": "lampwick"},
	"hall_of_reflections": {"scene": "res://scenes/world/hall_of_reflections.tscn", "name": "The Hall of Reflections", "level": 24, "hub": "lampwick"},
	"great_archive": {"scene": "res://scenes/world/great_archive.tscn", "name": "The Great Archive", "level": 25, "hub": "lampwick"},
	# Region VI – the Rift (FP-13)
	"meridian_watch": {"scene": "res://scenes/world/meridian_watch.tscn", "name": "Meridian Watch", "level": 26, "hub": "meridian_watch"},
	"shattered_approach": {"scene": "res://scenes/world/shattered_approach.tscn", "name": "The Shattered Approach", "level": 26, "hub": "meridian_watch"},
	"drifting_isles": {"scene": "res://scenes/world/drifting_isles.tscn", "name": "The Drifting Isles", "level": 27, "hub": "meridian_watch"},
	"inverted_spire": {"scene": "res://scenes/world/inverted_spire.tscn", "name": "The Inverted Spire", "level": 28, "hub": "meridian_watch"},
	"bound_orbit": {"scene": "res://scenes/world/bound_orbit.tscn", "name": "The Bound Orbit", "level": 29, "hub": "meridian_watch"},
	"void_heart": {"scene": "res://scenes/world/void_heart.tscn", "name": "The Void Heart", "level": 30, "hub": "meridian_watch"},
	# Region VII – the Heart Beneath the World (FP-14)
	"hearthdeep": {"scene": "res://scenes/world/hearthdeep.tscn", "name": "Hearthdeep", "level": 31, "hub": "hearthdeep"},
	"ribwall_descent": {"scene": "res://scenes/world/ribwall_descent.tscn", "name": "The Ribwall Descent", "level": 31, "hub": "hearthdeep"},
	"unmade_shallows": {"scene": "res://scenes/world/unmade_shallows.tscn", "name": "The Unmade Shallows", "level": 32, "hub": "hearthdeep"},
	"marrow_vaults": {"scene": "res://scenes/world/marrow_vaults.tscn", "name": "The Marrow Vaults", "level": 33, "hub": "hearthdeep"},
	"cradle_of_ash": {"scene": "res://scenes/world/cradle_of_ash.tscn", "name": "The Cradle of Ash", "level": 34, "hub": "hearthdeep"},
	"heart_chamber": {"scene": "res://scenes/world/heart_chamber.tscn", "name": "The Heart Chamber", "level": 35, "hub": "hearthdeep"},
}
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"


## Seconds: loading screen in/out, minimum time on screen (headless: none), cross-fade.
const LOADING_IN := 0.35
const LOADING_OUT := 0.55
const MIN_LOADING := 1.2
const CROSSFADE := 0.7
## Frames the new scene renders under the cover before it is revealed.
const SETTLE_FRAMES := 4

var _layer: CanvasLayer
var _fade: ColorRect
var _snap: TextureRect
var _loading: LoadingScreen
var _cover_tween: Tween
var busy := false
## "loading" or "crossfade": how the last change was covered (tests, LAUNCH.md).
var last_transition := ""
var min_loading: float = 0.0 if DisplayServer.get_name() == "headless" else MIN_LOADING


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade)
	_snap = TextureRect.new()
	_snap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_snap.stretch_mode = TextureRect.STRETCH_SCALE
	_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap.visible = false
	_layer.add_child(_snap)


func area_level(id: String) -> int:
	return int(AREAS.get(id, {}).get("level", 1))


## The region hub an area belongs to (where a dead player wakes): "hub" (Ashfall Camp) unless the entry
## names another (FP-09e: the Bloodwood's areas → Thornwatch).
func hub_of(id: String) -> String:
	return str(AREAS.get(id, {}).get("hub", "hub"))


## True for the safe region hubs (Ashfall Camp, Thornwatch).
func is_hub(id: String) -> bool:
	return hub_of(id) == id


func area_name(id: String) -> String:
	return str(AREAS.get(id, {}).get("name", id))


func go_to_area(id: String, spawn: String = "default") -> void:
	if not AREAS.has(id):
		push_error("Unknown area %s" % id)
		return
	GameState.current_area = id
	GameState.spawn_point = spawn
	if not GameState.unlocked_areas.has(id):
		GameState.unlocked_areas.append(id)
	SaveManager.save_game()
	await go_to(AREAS[id]["scene"])
	EventBus.area_entered.emit(id)


## The area id whose scene is `path` ("" for menus and other scenes).
func area_for_scene(path: String) -> String:
	for id in AREAS:
		if AREAS[id]["scene"] == path:
			return id
	return ""


func go_to(path: String) -> void:
	if busy:
		return
	busy = true
	get_tree().paused = false
	var id := area_for_scene(path)
	if id != "":
		await _via_loading_screen(path, id)
	else:
		await _via_crossfade(path)
	busy = false


## Loads `path` on a loader thread, reporting 0..1 to `on_progress` each frame.
func load_scene(path: String, on_progress: Callable = Callable()) -> PackedScene:
	if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
		var prog: Array = []
		while true:
			var st := ResourceLoader.load_threaded_get_status(path, prog)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				if on_progress.is_valid() and not prog.is_empty():
					on_progress.call(float(prog[0]))
				await get_tree().process_frame
				continue
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var ps := ResourceLoader.load_threaded_get(path) as PackedScene
				if ps != null:
					return ps
			break
	return load(path) as PackedScene


func _via_loading_screen(path: String, id: String) -> void:
	last_transition = "loading"
	var started := Time.get_ticks_msec()
	Music.fade_out(LOADING_IN + 0.35)
	if _loading == null:
		_loading = LoadingScreen.new()
		_loading.modulate.a = 0.0
		_layer.add_child(_loading)
	_loading.setup(id)
	_loading.visible = true
	_kill_cover_tween()
	_cover_tween = create_tween()
	_cover_tween.tween_property(_loading, "modulate:a", 1.0, LOADING_IN * (1.0 - _loading.modulate.a))
	await _cover_tween.finished
	_snap.visible = false
	_fade.color.a = 0.0
	var ls := _loading
	var packed := await load_scene(path, func(p: float): ls.set_progress(p * 0.85))
	get_tree().change_scene_to_packed(packed)
	ls.set_progress(0.9)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	ls.set_progress(1.0)
	while (Time.get_ticks_msec() - started) / 1000.0 < min_loading or (min_loading > 0.0 and not ls.bar_full()):
		await get_tree().process_frame
	Music.fade_in(1.4)
	_cover_tween = create_tween()
	_cover_tween.tween_property(ls, "modulate:a", 0.0, LOADING_OUT).set_ease(Tween.EASE_IN_OUT)
	_cover_tween.tween_callback(func(): ls.visible = false)


func _via_crossfade(path: String) -> void:
	last_transition = "crossfade"
	Music.fade_out(0.5)
	_kill_cover_tween()
	var tex := _snapshot()
	if tex != null:
		_snap.texture = tex
		_snap.modulate.a = 1.0
		_snap.visible = true
		if _loading != null:
			_loading.visible = false
	else:
		_cover_tween = create_tween()
		_cover_tween.tween_property(_fade, "color:a", 1.0, 0.25)
		await _cover_tween.finished
	var packed := await load_scene(path)
	get_tree().change_scene_to_packed(packed)
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	Music.fade_in(1.2)
	_cover_tween = create_tween().set_parallel(true)
	_cover_tween.tween_property(_snap, "modulate:a", 0.0, CROSSFADE).set_ease(Tween.EASE_IN_OUT)
	_cover_tween.tween_property(_fade, "color:a", 0.0, 0.35)
	_cover_tween.chain().tween_callback(func(): _snap.visible = false)


## A still of the last rendered frame (null when headless: there is no image to read back).
func _snapshot() -> ImageTexture:
	if DisplayServer.get_name() == "headless":
		return null
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _kill_cover_tween() -> void:
	if _cover_tween != null and _cover_tween.is_valid():
		_cover_tween.kill()
	_cover_tween = null
