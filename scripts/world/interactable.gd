class_name Interactable
extends Node3D
## Generic interactable: portal, chest, shrine, stash, trader, smithy. Behaviour picked by `kind`.

signal used(by: Node)

var kind := "portal"
var prompt_text := "Interact"
var target_area := ""
var target_spawn := "default"
var reach_id := ""
var opened := false
var area_level := 1
var radius := 2.6


func _ready() -> void:
	add_to_group("interactable")


func interact(by: Node) -> void:
	match kind:
		"portal":
			if target_area != "" and not SceneRouter.busy:
				Sfx.play("ui")
				SceneRouter.go_to_area(target_area, target_spawn)
		"chest":
			if opened:
				return
			opened = true
			prompt_text = ""
			remove_from_group("interactable")
			Sfx.play("pickup", global_position)
			var scene := get_tree().current_scene
			if scene.has_method("drop_item"):
				for i in 2 + GameState.rng.randi_range(0, 2):
					var it := LootGenerator.roll_drop(area_level, GameState.rng, 60.0)
					if it != null:
						scene.drop_item(it, global_position + Vector3(GameState.rng.randf_range(-1.2, 1.2), 0,
							GameState.rng.randf_range(0.6, 1.6)).rotated(Vector3.UP, rotation.y))
			var lid := find_child("*Lid*", true, false) as Node3D
			if lid != null:
				var tw := create_tween()
				tw.tween_property(lid, "rotation:x", lid.rotation.x - 1.2, 0.4)
		"shrine":
			var p := by as Node3D
			var c = by.get("combatant")
			if c != null:
				c.reset_full()
			Vfx.ring(self, global_position, 3.0, Color(0.5, 0.8, 1.0), 0.7)
			Vfx.sparks(self, global_position + Vector3(0, 1, 0), Color(0.6, 0.9, 1.0), 30, 3.0, 1.0)
			Sfx.play("levelup", global_position)
			EventBus.message.emit("You feel renewed.", Color(0.6, 0.9, 1.0))
			if p != null:
				SaveManager.save_game()
		"stash", "trader", "smithy":
			EventBus.service_opened.emit(kind)
	used.emit(by)


## Invisible trigger that reports "reach" objectives once the player walks in.
static func reach_trigger(parent: Node, pos: Vector3, id: String, r: float = 4.0) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1 << 1
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = r
	cs.shape = sp
	a.add_child(cs)
	parent.add_child(a)
	a.global_position = pos
	a.body_entered.connect(func(b: Node3D):
		if b.is_in_group("player"):
			QuestManager.notify_reach(id))
	return a
