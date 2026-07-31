extends Area2D
class_name HitboxComponent
## Repraesentiert die "verursacht Schaden"-Seite einer Kollision (z.B. Projektil,
## Nahkampf-Schwung). Traegt selbst keine Logik zur Schadensberechnung -
## das macht die HurtboxComponent auf der empfangenden Seite.

@export var damage: float = 10.0
