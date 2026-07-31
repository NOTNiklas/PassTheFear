extends Node2D
## Test-Arena fuer v0.2: Boden/Waende/Deckungs-Objekte werden per Bake-Skript
## (utilities/arena_bake.gd) aus TileMapLayer-Zellen erzeugt; Kollision laeuft
## bewusst ueber separate StaticBody2D-Rechtecke statt ueber pro-Tile-Physik-
## Polygone im TileSet - letzteres liesse sich ohne Editor-Verifikation nur
## riskant von Hand kodieren (siehe TechnicalDesign.md).

@export var room_size: Vector2 = Vector2(960, 640)

func _ready() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera:
		var half: Vector2 = room_size / 2.0
		camera.limit_left = int(global_position.x - half.x)
		camera.limit_right = int(global_position.x + half.x)
		camera.limit_top = int(global_position.y - half.y)
		camera.limit_bottom = int(global_position.y + half.y)
	GameManager.start_run()
