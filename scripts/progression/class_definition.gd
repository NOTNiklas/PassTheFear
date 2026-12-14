class_name ClassDefinition
extends Resource

@export var class_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var role: String = ""
@export var model_path: String = ""
@export var color: Color = Color(1, 1, 1)
@export var base_strength: int = 10
@export var base_dexterity: int = 10
@export var base_intelligence: int = 10
@export var base_vitality: int = 10
@export var base_willpower: int = 10
@export var base_life: float = 60.0
@export var base_mana: float = 40.0
@export var life_per_level: float = 8.0
@export var mana_per_level: float = 4.0
@export var base_armor: float = 0.0
@export var base_evasion: float = 0.0
## skill ids: [basic attack (LMB), RMB, Q, E, R]
@export var starting_skills: PackedStringArray = []
## FP-01: further class skills, each available from its SkillDefinition.unlock_level (GameState.class_skills;
## swapped onto the bar in the skills panel).
@export var learnable_skills: PackedStringArray = []
@export var starting_items: PackedStringArray = []
@export var passive_start: String = ""
## Class mechanic node created on the player (ClassMechanic.IDS): "" | "combat_focus" | "arcane_energy" |
## "shadow_resonance"
@export var class_mechanic: String = ""
## One-paragraph rule of the class mechanic, shown in the class select screen.
@export_multiline var mechanic_description: String = ""
## Master Plan masteries (specialisations); the first one has a passive-tree hook in the vertical slice.
@export var masteries: PackedStringArray = []
## Shown in the class select screen; "legacy" classes are kept for old saves and testing.
@export var roster: String = "legacy"
@export var move_speed: float = 5.0
