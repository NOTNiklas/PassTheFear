extends AreaBase
## The Pearl Vaults (FP-10f): the Dominion's treasure halls behind the Sealed Stair. Three vault halls of
## heaped gold and Crownguards; in the Warden's Hall, Corallith, the Vault Warden (2 phases). Its defeat sets
## `corallith_defeated`, leaves the Pearl Seal and rolls the great vault door aside: the reward room holds a
## chest with a guaranteed rare and the portal home to Saltmere.
## Authored in scenes/world/pearl_vaults.tscn, composed by tools/layout/areas/pearl_vaults.gd.
## documentation/gameplay/REGION_SUNKEN_CROWN.md §4.5

const DEFEAT_FLAG := "corallith_defeated"
## The reward room's chest, in screen metres (right, up; the composition builds the room round it).
const REWARD_CHEST := Vector2(0.0, 88.0)

var reward_chest: Interactable


func _init() -> void:
	area_id = "pearl_vaults"


func populate() -> void:
	# behind the great vault door: the Dominion's last chest always holds a rare (or better) piece
	reward_chest = chest(screen(REWARD_CHEST), deg_to_rad(45.0))
	reward_chest.name = "RewardChest"
	reward_chest.guaranteed_rare = 1
	EventBus.world_flag_changed.connect(_on_flag)


## Screen metres → area space (the camera looks at yaw 45°, as RegionComposition.S).
static func screen(v: Vector2) -> Vector3:
	return Vector3((v.x - v.y) * 0.70710678, 0.0, (-v.x - v.y) * 0.70710678)


func _on_flag(flag: String, on: bool) -> void:
	if not on or flag != DEFEAT_FLAG or not is_inside_tree() or reward_chest == null:
		return
	Vfx.pillar(reward_chest, reward_chest.global_position, 3.0, Color(1.0, 0.75, 0.35), 1.0)
	EventBus.message.emit("Deep in the wall a lock older than the Dominion turns. The great vault door rolls aside.",
		Color(1.0, 0.85, 0.5))
