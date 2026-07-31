extends Node
## Zentraler Signal-Hub. Systeme kommunizieren ueber Signale statt ueber
## direkte Knoten-Referenzen, damit z.B. UI, Audio und Gameplay entkoppelt bleiben.
## Neue Signale werden hier ergaenzt, sobald das jeweilige System existiert.

signal player_leveled_up(new_level: int)
signal player_health_changed(current: float, max: float)
signal dash_performed(direction: Vector2)
signal enemy_died(enemy: Node2D)
signal run_started()
signal run_ended(victory: bool)
