extends Node
## Scene transitions with a fade. Areas are referenced by stable ids.

const AREAS := {
	"hub": {"scene": "res://scenes/world/hub.tscn", "name": "Ashfall Camp", "level": 1},
	"fields": {"scene": "res://scenes/world/fields.tscn", "name": "The Cinder Fields", "level": 2},
	"mines": {"scene": "res://scenes/world/mines.tscn", "name": "The Smoldering Mines", "level": 4},
	"ramparts": {"scene": "res://scenes/world/ramparts.tscn", "name": "The Broken Ramparts", "level": 5},
	"keep": {"scene": "res://scenes/world/keep.tscn", "name": "The Ashen Keep", "level": 6},
	"forest": {"scene": "res://scenes/world/forest.tscn", "name": "The Cursed Forest", "level": 2},
	"throne": {"scene": "res://scenes/world/throne.tscn", "name": "The Hollow Throne", "level": 5},
	"crucible": {"scene": "res://scenes/world/crucible.tscn", "name": "The Ember Crucible", "level": 2},
}
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

var _layer: CanvasLayer
var _fade: ColorRect
var busy := false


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


func area_level(id: String) -> int:
	return int(AREAS.get(id, {}).get("level", 1))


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


func go_to(path: String) -> void:
	if busy:
		return
	busy = true
	get_tree().paused = false
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25)
	await t.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.35)
	busy = false
