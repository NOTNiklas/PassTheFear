extends SceneTree
## Einmalig per Godot-CLI ausfuehrbares Bake-Tool: setzt die TileMapLayer-
## Zellen einer Arena-Szene ueber die echte Engine-API (TileMapLayer.set_cell)
## und speichert die Szene neu ab. Vermeidet, das binaere tile_data-Format
## von Hand zu kodieren (hohes Bruchrisiko ohne Editor-Verifikation).
##
## Aufruf: Godot_*_console.exe --headless --script res://utilities/arena_bake.gd --quit
## Wiederverwendbar fuer kuenftige Biom-Arenen - Layout unten anpassen/parametrisieren.

const ARENA_PATH := "res://scenes/core/arena.tscn"
const MIN_X := -15
const MAX_X := 14
const MIN_Y := -10
const MAX_Y := 9

const FLOOR_A := Vector2i(0, 0)
const FLOOR_B := Vector2i(1, 0)
const WALL := Vector2i(2, 0)
const OBSTACLE := Vector2i(3, 0)

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	var packed: PackedScene = load(ARENA_PATH)
	var arena: Node = packed.instantiate()
	var floor_layer: TileMapLayer = arena.get_node("FloorLayer")
	var walls_layer: TileMapLayer = arena.get_node("WallsLayer")

	for x in range(MIN_X, MAX_X + 1):
		for y in range(MIN_Y, MAX_Y + 1):
			var coords := Vector2i(x, y)
			var atlas: Vector2i = FLOOR_B if rng.randf() < 0.22 else FLOOR_A
			floor_layer.set_cell(coords, 0, atlas)

	for x in range(MIN_X, MAX_X + 1):
		walls_layer.set_cell(Vector2i(x, MIN_Y), 0, WALL)
		walls_layer.set_cell(Vector2i(x, MAX_Y), 0, WALL)
	for y in range(MIN_Y, MAX_Y + 1):
		walls_layer.set_cell(Vector2i(MIN_X, y), 0, WALL)
		walls_layer.set_cell(Vector2i(MAX_X, y), 0, WALL)

	var obstacle_clusters: Array[Vector2i] = [
		Vector2i(-1, -5), Vector2i(0, -5), Vector2i(-1, -4), Vector2i(0, -4),
		Vector2i(-8, 2), Vector2i(-7, 2), Vector2i(-8, 3), Vector2i(-7, 3),
		Vector2i(6, 2), Vector2i(7, 2), Vector2i(6, 3), Vector2i(7, 3),
	]
	for cell in obstacle_clusters:
		walls_layer.set_cell(cell, 0, OBSTACLE)

	var result := PackedScene.new()
	result.pack(arena)
	var err: int = ResourceSaver.save(result, ARENA_PATH)
	if err == OK:
		print("arena_bake: OK, gespeichert nach ", ARENA_PATH)
	else:
		printerr("arena_bake: FEHLER beim Speichern, Code ", err)
	quit()
