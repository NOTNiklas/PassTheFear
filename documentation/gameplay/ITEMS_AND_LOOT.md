# ITEMS AND LOOT (Day 13)

Master Plan §66 (Day 13) and §32–35. Acceptance: *items can be collected, equipped, and their
values applied*. That already held for 10 slots and 4 rarities; Day 13 extends it to the plan's
item model.

## 1. Equipment slots (§32)
Inventory has 11 slots: `weapon`, `offhand`, `helmet`, `body`, `gloves`, `boots`, `belt`, `amulet`,
`ring_l`, `ring_r` and the new **`artifact`**. Item data uses the slot `ring` for both ring slots.
`GameState.rebuild_stats` reads every slot in `Inventory.SLOTS`, so artifacts apply their stats with no
other changes. The equipment panel shows the artifact slot top left.

| Artifact | Req. level | Implicit |
|---|---|---|
| Ashen Idol | 1 | +6 % Cooldown Recovery |
| Bone Reliquary | 4 | +15 % Minion Life |
| Ember Sigil | 8 | +12 % Duration of inflicted Statuses |

Artifacts roll from their own affix pool (tag `artifact`): all elemental resistances, minion life,
status duration and cooldown recovery.

## 2. Rarities (§33)
`ItemInstance.Rarity { NORMAL, MAGIC, RARE, EPIC, LEGENDARY, MYTHIC }`. NORMAL displays as "Common".

| Rarity | Drop weight | Affixes | Notes |
|---|---|---|---|
| Common | 600 | 0 | not boosted by item rarity |
| Magic | 300 | 1–2 (max 1 prefix / 1 suffix) | name from prefix/suffix words |
| Rare | 90 | 3–5 (max 3/3) | random two-word name |
| Epic | 18 | 5–6 (max 3/3) | tier roll is best of two; can roll Epic-only affixes |
| Legendary | 7 | fixed (data base with tag `unique`) | may carry legendary effects; not modifiable |
| Mythic | 0.6 | fixed values ×1.25 + 1 random affix | upgraded Legendary; not modifiable |

- Item rarity (player stat and boss `loot_rarity_bonus`) multiplies every weight except Common.
- When no Legendary base fits the area level, a Legendary or Mythic roll becomes Epic.
- The rules live in `LootGenerator.AFFIX_RULES` and `RARITY_WEIGHTS`. Currency uses the same rules:
  - Renewal rerolls within the item's rarity rules.
  - Fortune adds one affix up to the cap.
  - Ascension still upgrades Common → Magic → Rare; Epic crafting follows on Day 14.

## 3. Affixes (§34)
An affix is configurable by:
- **item type**: `allowed_tags`;
- **item level**: tier rows `[min_ilvl, min, max, weight]`;
- **rarity**: `min_rarity`, new; 1 = Magic … 3 = Epic.

Candidate order is sorted by id, so seeded rolls stay reproducible.

Plan list → stat ids. The data-integrity test checks that each exists:

| Plan prefix | Stat | Plan suffix | Stat |
|---|---|---|---|
| Maximum life | `life` | Attack speed | `attack_speed` |
| Spell damage | `damage_spell` | Critical hit chance | `crit_chance` |
| Physical damage | `damage_physical` | Movement speed | `move_speed` |
| Minion life | `minion_life` (new affix) | Resource regeneration | `mana_regen` |
| Armour | `armor` | Status duration | `status_duration` (new stat + affix) |
| Elemental resistance | `res_all` (new prefix; single resistances stay suffixes) | Cooldown reduction | `cooldown_recovery` (new affix, Epic+) |

`status_duration` is applied in `StatusController.apply`: debuffs from a source last
`× (1 + status_duration / 100)`. The target's Willpower reduction applies after that.

## 4. Legendary items (§35)
`ItemBase.legendary_effects` lists effect ids. The autoload `LegendaryEffects` gives them their
behaviour through CombatEvents. An effect is active while the player has an item with it equipped.

| Item | Slot | Values | Effect |
|---|---|---|---|
| Heart of the Last King | amulet | +30 % spell, +20 % elemental, +20 % fire res | `ember_heart`: killing a Burning enemy spreads Burn (same magnitude) to enemies within 4 m and leaves burning ground (zone, 3 s, 4 fire per 0.5 s, applies Burn) |
| The Bone Pact | offhand (focus) | +40 % minion damage, +25 % minion life, +30 mana | `bone_pact`: the player's minions' hits heal the player for 8 % of the damage dealt |
| Thornmother's Embrace (FP-09h, Q9 reward) | body | 120 armour, +60 life, 6 life regen, 50 % poison res, 15 % chaos res | `thorn_bloom`: each kill by the player grants the buff **Thorns** (status `thorns`, 3 s, refreshed by the next kill); while it lasts, melee hits taken return 40 % of the damage dealt to the attacker as physical damage (cannot be evaded or blocked; projectiles and area blows are not answered) |
| Rootsplitter (FP-09h, rare boss drop) | two-handed axe | +30 % damage, +25 % physical, 1.5 % leech | `root_splitter`: the player's hits deal 40 % more damage to enemies that are Rooted (`overgrown`) or Poisoned (`poison`, `blight`); applied in `DamageService.apply_hit` before mitigation through `LegendaryEffects.hit_more()` |
| The Hollow Crown, Emberheart, Mistwalker Treads | – | stat-only legendaries (Day 3) | – |

- Emberheart's unused stats `damage_fire` and `burn_chance` (nothing read them) became
  `damage_elemental` and `status_duration`.
- The Hollow King's `BossData.guaranteed_items` now holds the Heart of the Last King.

The plan's other examples (Blade of Remembrance, Crown of the Null Point) need echo and time skills
that do not exist yet. They are listed for the Vertical Slice.

**Poison resistance (FP-09h).** Poison is a status (chaos DoT), not a damage type. The stat `res_poison`
reduces the DoT of every status tagged `poison` (Poison; Blight deals none itself) on top of the chaos
resistance, capped at 75 % like the others (`StatusController.tick`). It shows in the character sheet's
resistances only when gear grants it.

**Melee tag on monster hits (FP-09h).** `DamageService.roll_enemy_hit` now tags cone attacks `melee` and
projectile attacks `projectile` (circle attacks: none), so effects can tell how a blow landed.

DoT kills now emit the CombatEvent `enemy_killed` with `{dot: true}` and the status source as
`source` (`Combatant.tick`). Without this, burn kills could never trigger kill effects.

## 5. Comparison
`ItemCompare.delta(candidate, equipped)` returns stat deltas, plus `weapon_avg` and `weapon_aps`
for weapons. `Inventory.compare_target` returns the left ring, else the right one; before Day 13,
rings were never compared. The tooltip lists the deltas in green and red under "Compared to
equipped …". It also shows the rarity name and the legendary effect texts.

## 6. Hub services (stash and trader)
- The hub has two service points: a stash (chest, west of the shrine) and a trader (crate and banner,
  east of it). Interacting emits `EventBus.service_opened(kind)`.
- `GameUI.open_service` opens `ServicePanel` next to the inventory:
  - **Stash**: a 12×5 grid. Right click a stashed item to take it; right click an inventory item
    (`InventoryPanel.service_mode = "stash"`) to store it.
  - **Trader**: buy buttons for `Trade.PRICES`. Right click an inventory item to sell it; the tooltip
    shows "Sells for".
- All moves go through `Trade.transfer`, `Trade.sell` and `Trade.buy`, which are atomic.
- Trader values for the new rarities:
  - Epic: 2 Ascension + 1 Renewal;
  - Legendary: 1 Fortune;
  - Mythic: 3 Fortune.

## 7. Saves
Schema version **2**:
- `SaveManager.migrate` maps the old Unique rarity (3) to Legendary (4) in the inventory and stash,
  both grid and equipment.
- Rarity 3 now means Epic.
- The migration is idempotent and covered by a test.

## 8. Tests
- `tests/unit/test_itemization.gd` (9): rarities and weights, affix counts per rarity, `min_rarity`
  gating, item-type and level gating, Legendary/Mythic, artifact slot, comparison, migration v2,
  trader values, status-duration stat.
- `tests/integration/test_loot_services.gd` (7): Heart of the Last King spread and zone, DoT kill
  event, Bone Pact heal, Thornmother's thorns (kill grows the buff, melee reflected, projectiles not,
  expiry after 3 s), poison resistance on the Poison DoT, Rootsplitter's bonus (poisoned, rooted, the damage
  actually dealt), stash and trader through the panels.
- `test_data_integrity.gd::test_itemization_definitions`: the plan's affix list, artifact data,
  known legendary effect ids.
- Smoke: the hub has a stash and a trader, and the stash panel opens.
- Test infrastructure fix: `runner.near()` only returned a bool, so 59 bare `runner.near(...)` calls
  across all test files asserted nothing. They now call `runner.expect_near()`, which records failures.
  All 59 pass.
