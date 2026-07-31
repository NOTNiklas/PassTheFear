extends Node2D
class_name WeaponSlot
## Wiederverwendbarer Waffen-Mountpoint (Composition, siehe HealthComponent/
## HitboxComponent/HurtboxComponent). Haelt genau eine aktive Waffen-Instanz,
## zur Laufzeit austauschbar - macht das WeaponData/RangedWeapon-System
## (ab v0.3) tatsaechlich einsetzbar statt nur als ungenutzte Daten im
## Repo zu liegen.

var current_weapon: Node2D

func equip(weapon_scene: PackedScene) -> void:
	if current_weapon:
		current_weapon.queue_free()
		current_weapon = null
	current_weapon = weapon_scene.instantiate()
	add_child(current_weapon)
