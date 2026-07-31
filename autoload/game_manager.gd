extends Node
## Haelt den Zustand des aktuellen Runs (Biom, Wave, Pause).
## Enthaelt bewusst noch keine Fortschritts-/Meta-Logik - die kommt mit v0.9.

var is_run_active: bool = false
var current_biome_id: String = ""

func start_run() -> void:
	is_run_active = true
	EventBus.run_started.emit()

func end_run(victory: bool) -> void:
	is_run_active = false
	EventBus.run_ended.emit(victory)
