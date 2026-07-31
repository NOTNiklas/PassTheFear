extends Resource
class_name WeaponData
## Datengetriebenes Waffen-Schema (ab v0.3, siehe TechnicalDesign.md
## "Daten statt Code fuer Content"). Verhalten liegt in
## weapons/_shared/ranged_weapon.gd; konkrete Waffen sind .tres-Instanzen
## im jeweiligen weapons/<name>/-Ordner.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

const RARITY_DAMAGE_MULTIPLIER: Dictionary = {
	Rarity.COMMON: 1.0,
	Rarity.UNCOMMON: 1.15,
	Rarity.RARE: 1.35,
	Rarity.EPIC: 1.6,
	Rarity.LEGENDARY: 2.0,
}
const LEVEL_DAMAGE_STEP: float = 0.1

@export var weapon_name: String = ""
@export var level: int = 1
@export var rarity: Rarity = Rarity.COMMON

@export_group("Base Stats")
@export var base_damage: float = 8.0
@export var base_fire_rate: float = 0.18
@export var muzzle_offset: float = 14.0
@export var pellet_count: int = 1
@export var spread_degrees: float = 0.0
@export var bullet_scene: PackedScene

@export_group("Content-Slots")
@export var mods: Array[String] = []
@export var synergy_tags: Array[String] = []

func get_damage() -> float:
	var level_multiplier: float = 1.0 + (level - 1) * LEVEL_DAMAGE_STEP
	return base_damage * level_multiplier * RARITY_DAMAGE_MULTIPLIER[rarity]

func get_fire_rate() -> float:
	return base_fire_rate
