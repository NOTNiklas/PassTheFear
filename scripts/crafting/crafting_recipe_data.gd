class_name CraftingRecipeData
extends Resource
## One crafting recipe (Day 14, Master Plan §36–38). Run by CraftingService.
## documentation/gameplay/CRAFTING.md

const OPERATIONS := ["add_affix", "remove_affix", "reroll_values", "reroll_affixes", "reroll_one_affix",
	"upgrade_rarity", "improve"]
const WORKSHOPS := ["smithy", "rune_master", "soul_binder", "alchemist", "artifact_researcher"]

@export var recipe_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## smithy | rune_master | soul_binder | alchemist | artifact_researcher (only smithy is built so far)
@export var workshop: String = "smithy"
## material base id -> quantity consumed on success
@export var inputs: Dictionary = {}
@export var operation: String = "add_affix"
## Item must carry at least one of these tags (empty = any equippable item).
@export var valid_tags: PackedStringArray = []
## Inclusive rarity range of the input item (ItemInstance.Rarity values).
@export var min_rarity: int = 0
@export var max_rarity: int = 3
@export var min_item_level: int = 1
## "improve": item levels added (capped at CraftingService.MAX_ITEM_LEVEL)
@export var level_step: int = 3
@export var sort_order: int = 0
## FP-09h: a locked recipe is not offered until it is unlocked (a quest's `reward_recipes`); the unlock
## is the world flag CraftingService.unlock_flag(recipe_id), so it is saved with the world.
@export var locked: bool = false
