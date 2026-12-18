# CRAFTING (Day 14)

Master Plan §67 (Day 14) and §36–38. Acceptance: *an item can be changed through the crafting
system*.

## 1. Overview
| Part | Where |
|---|---|
| Recipe data | `CraftingRecipeData` (`scripts/crafting/crafting_recipe_data.gd`), `data/crafting/*.tres` (generated) |
| Rules | `CraftingService` (`scripts/crafting/crafting_service.gd`): `recipes`, `check`, `craft`, `salvage_value`, `salvage` |
| Materials | 6 stackable bases, item class `material` (`data/items/`) |
| Menu | `ServicePanel` mode `smithy`, opened by the hub smithy (forge brazier, east of the camp centre) |

`CraftingService` is static and atomic like `Trade`:
- `check()` returns an empty string or the reason the recipe cannot be used. The menu shows the
  reason in the disabled button's tooltip.
- `craft()` snapshots the item and the inventory. It changes the item first and consumes the
  materials only when that succeeds. On any failure it restores both and sets `last_result`.
- Crafting uses `GameState.rng`, so results are seeded in tests.
- After a craft, the menu calls `GameState.rebuild_stats()`, because equipped items can be crafted too.

## 2. Materials (§37)
| Material | Drop from area level | Drop weight | Main use |
|---|---|---|---|
| Ash Shard | 1 | 40 | Awaken, Temper, Hone, Improve |
| Rune Dust | 1 | 30 | Ennoble, Grind, Hone, Reforge |
| Soul Essence | 1 (base level 3) | 12 | Exalt |
| Elemental Core | 3 (base level 5) | 10 | Exalt |
| Lost Memory | 4 (base level 6) | 5 | Recall |
| Primal Fragment | 6 (base level 8) | 3 | Improve |

- A material drops when it fits the area level (`drop_level ≤ area level + 2`).
- 8 % of all drops are materials (`LootGenerator.roll_base_id`). In exchange, the flask, support-gem
  and equipment shares each moved down by that much.
- The Day 3 shards (Ascension, Renewal, Fortune) stay as currency.

**Resource management: salvage.** In the smithy, "Salvage selected item" destroys an inventory
item (not an equipped one) for materials:

| Rarity | Materials |
|---|---|
| Common | 1 Ash Shard |
| Magic | 2 Ash Shards |
| Rare | 2 Ash Shards, 1 Rune Dust |
| Epic | 2 Rune Dust, 1 Soul Essence |
| Legendary | 1 Soul Essence, 1 Lost Memory |
| Mythic | 2 Lost Memories, 1 Primal Fragment |

## 3. Smithy recipes (§36 basic functions)
| Recipe | Operation | Input rarity | Cost | Effect |
|---|---|---|---|---|
| Awaken | `upgrade_rarity` | Common | 2 Ash | → Magic, +1 property |
| Ennoble | `upgrade_rarity` | Magic | 4 Ash, 2 Rune Dust | → Rare, properties up to 3 |
| Exalt | `upgrade_rarity` | Rare, ilvl ≥ 10 | 2 Soul Essence, 1 Elemental Core | → Epic, properties up to 5 |
| Temper | `add_affix` | Magic–Epic | 3 Ash | add a property (refused when full) |
| Grind | `remove_affix` | Magic–Epic | 2 Rune Dust | remove a random property |
| Hone | `reroll_values` | Magic–Epic | 2 Ash, 1 Rune Dust | reroll tier and value of every property |
| Recall | `reroll_one_affix` | Magic–Epic | 1 Lost Memory | replace one random property (same kind preferred, never the same one) |
| Reforge | `reroll_affixes` | Magic–Epic | 3 Rune Dust | replace all properties (rarity rules) |
| Improve | `improve` | Common–Epic | 1 Primal Fragment, 2 Ash | +3 item level (max 60), then reroll values so higher tiers become possible |

All operations obey the Day 13 affix rules:
- rarity caps and per-kind limits;
- `min_rarity`;
- item tags and item level;
- Epic best-of-two tier rolls.

Legendary and Mythic items cannot be crafted.

**Locked recipes (FP-09h).** `CraftingRecipeData.locked = true` hides a recipe until a quest teaches it
(`QuestDefinition.reward_recipes`, world flag `recipe_<id>`). `CraftingService.recipes()` lists known recipes
only, `check()` answers "Recipe not learned yet". First one: **Rootgraft** (`smith_rootgraft`, Q8): +6 item
level then reroll values, 1 Primal Fragment + 2 Soul Essence, Magic to Epic.

## 4. Not yet built (by design for this day)
| §36/§38 item | Status |
|---|---|
| Identify | No unidentified items exist; out of scope until loot needs it |
| Change sockets | Support gems are socketed in the skills panel (Day 8); sockets are not items |
| Craft legendary effects (Soul Binder) | Needs a legendary-effect pool; planned with the Vertical Slice |
| Rune Master, Alchemist, Artifact Researcher | Workshop ids exist in `CraftingRecipeData.WORKSHOPS`; no recipes yet |

## 5. Tests
- `tests/unit/test_crafting.gd` (7):
  - upgrade path Common → Epic with exact costs;
  - every affix operation;
  - Improve and its cap;
  - validation reasons and atomicity (no change, no material loss);
  - salvage;
  - material drop levels and a JSON round trip;
  - the smithy panel flow.
- `test_data_integrity.gd::test_crafting_definitions`: known operations and workshops, inputs are
  materials, every material is used, salvage materials exist.
- Smoke: the hub smithy opens and selects an item (screenshot `32_smithy`).
