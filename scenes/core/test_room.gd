extends Node2D
## Testraum fuer v0.1: kein Combat, nur Bewegungs-/Kamera-Verifikation.
## Boden/Waende sind bewusst simple Primitiven statt TileMap - ein hand-
## geschriebenes TileSet ohne Editor-Verifikation waere ein unnoetiges
## Bruch-Risiko fuer diesen Meilenstein. TileMapLayer kommt mit echtem
## Biom-Art in einer spaeteren Session (siehe docs/TechnicalDesign.md).

@export var room_size: Vector2 = Vector2(1000, 600)

func _ready() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera:
		var half: Vector2 = room_size / 2.0
		camera.limit_left = int(-half.x)
		camera.limit_right = int(half.x)
		camera.limit_top = int(-half.y)
		camera.limit_bottom = int(half.y)
	GameManager.start_run()
