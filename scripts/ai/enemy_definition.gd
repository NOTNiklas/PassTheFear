class_name EnemyDefinition
extends Resource

@export var enemy_id: String = ""
@export var display_name: String = ""
@export var model_path: String = ""
@export var model_scale: float = 1.0
## Multiplies the model's base colour (white = unchanged): reused models get their own look, e.g. the
## Briar Spitter is a darker Thornling and the Rootbound Druid a moss-green Cultist (FP-09d).
@export var model_tint: Color = Color(1, 1, 1)
## melee | ranged | caster | support | knight | ravager | boss (EnemyBrain.for_archetype)
@export var archetype: String = "melee"
@export var base_life: float = 40.0
@export var life_per_level: float = 12.0
@export var base_damage: float = 6.0
@export var damage_per_level: float = 1.6
@export var damage_type: String = "physical"
@export var move_speed: float = 3.5
@export var attack_range: float = 1.8
@export var aggro_range: float = 14.0
@export var attack_windup: float = 0.55
@export var attack_recover: float = 0.6
@export var attack_cooldown: float = 1.2
## circle | cone | line | projectile
@export var attack_shape: String = "cone"
@export var attack_radius: float = 2.2
@export var projectile_speed: float = 12.0
@export var projectile_color: Color = Color(1, 0.4, 0.1)
@export var xp: float = 10.0
@export var armor: float = 20.0
@export var resistances: Dictionary = {}
@export var status_effect: String = ""
@export var status_chance: float = 0.0
@export var body_radius: float = 0.45
@export var stagger_threshold: float = 0.15
@export var loot_chance: float = 0.35
@export_group("Support archetype")
## Seconds between heals; heal = support_heal_pct % of the ally's maximum life.
@export var support_cooldown: float = 5.0
@export var support_heal_pct: float = 0.0
@export var support_radius: float = 9.0
## Status applied to the healed ally (e.g. "warded").
@export var support_status: String = ""
@export_group("Bloodwood (FP-09c)")
## Regrowth: the first death (unless the killing blow was fire) leaves a sprout that rises again
## after `regrow_time` s at `regrow_life` of its life – unless the sprout is struck first.
@export var regrow: bool = false
@export var regrow_time: float = 4.0
@export var regrow_life: float = 0.5
## Death burst: on death leaves a hazard of this kind ("" = none; "blight" = spore cloud) with this
## radius for `death_hazard_time` s.
@export var death_hazard: String = ""
@export var death_hazard_radius: float = 3.0
@export var death_hazard_time: float = 6.0
@export_group("City of Echoes (FP-12a)")
## Echo on death: the chance (0–1) that the enemy rises again at once as a short-lived translucent echo of
## itself (Enemy.become_echo: Enemy.ECHO_LIFE of its life, ECHO_DAMAGE % less damage, ECHO_TIME s, no
## rewards). A lightning killing blow scatters the memory: no echo.
@export var death_echo: float = 0.0
