# Vertical Arena – The Ember Crucible

Day block: 19 (Master Plan §72). Acceptance: a complete gameplay loop is playable.
Area: `crucible` (`scenes/world/crucible.tscn`, `scripts/world/crucible.gd`), reached from Ashfall
Camp through the portal on the north-west side of the fence. Check: `tests/integration/loop_driver.gd`.

## 1. Audit: the existing areas against the loop

| Loop step | Hub | Forest | Throne | Gap |
|---|---|---|---|---|
| Enemy packs | – | 8 packs (random magic/rare) | 2 packs | – |
| Elite | – | only by chance (15 % per pack leader) | by chance (20–25 %) | **no guaranteed elite** |
| Boss | – | – | Hollow King (level 6) | needs level ~6, after the whole forest |
| Loot, inventory | stash, trader | 2 chests, drops | chest, boss drops | – |
| Skill interactions | – | yes | yes | – |
| Progression | – | levels, passives | levels | – |
| Crafting | smithy | – | – | materials only by chance |
| Save/load | shrine, area change | area change | area change, boss kill (Day 18) | – |

The full route (camp → forest → throne → camp) holds every system, but:
- it takes 30–40 minutes;
- elites and crafting materials are random, so a single run is not guaranteed to touch the elite or crafting step.

That is too long and too random for a loop that has to be checked every day. Decision: one compact
area with fixed encounters, built only from existing systems and data. The forest and throne are
unchanged.

## 2. Route

```
z +40  ┌──────── camp ────────┐   portal → Ashfall Camp, smithy (west), renewal shrine (east)
z +30  └──┐               ┌───┘
          │  lane A  (4)  │      skeletons
          │  lane B  (5)  │      ghouls, skeleton archers
z +10  ┌──┘               └───┐
       │ courtyard: ELITE     │   rare cultist (2 elite modifiers) + 2 guards, chest (east)
z  −8  └──┐   ArenaSeal   ┌───┘
       ┌──┘               └───┐
       │   Cinder Abbot       │   boss, level = area level + 1; return portal after the defeat
z −36  └──────────────────────┘
```

| Encounter | Position | Enemies | Rarity |
|---|---|---|---|
| `lane_a` | z 24 | 4 × skeleton | normal |
| `lane_b` | z 14 | 5 × ghoul / skeleton archer | normal |
| `elite` | z 0 | 1 × cultist | rare (always) |
| `elite_guard` | z 2 | 2 × skeleton / ashen chanter | normal |
| boss | z −24 | Cinder Abbot (BOSSES_AND_ELITES.md) | boss |

- **Area level:** 2, the same as the forest, so a new character can play the loop. The boss is level 3.
- **Encounters:** fixed (`Crucible.ENCOUNTERS`). Only positions inside a pack are random.

## 3. The loop

1. Leave the camp through the crucible portal. The area change autosaves.
2. Clear the lanes. They give the first level and normal or magic drops.
3. Courtyard: the guaranteed elite and the chest give rare-capable drops. Equip upgrades and allocate the passive point.
4. Boss arena:
   - the seal closes on engage;
   - two phases; the second summons Ashen Chanters (heal + ward);
   - the defeat autosaves.
5. Boss loot: 4 rolls plus 3 Ash Shards. The return portal opens 3 s after the defeat.
6. Camp smithy: one craft with the shards (Awaken on a normal item, Temper on a magic or rare one).
7. Save and quit, Continue, and the character is the same.

## 4. Loop check (driver)

`LOOP=1 godot --headless --path . res://tests/smoke.tscn` (options `LOOP_CLASSES`, `LOOP_SPEED`, `SMOKE_SHOTS`).
For every class, the driver does the following:
1. creates a new character in save slot 9 (never touches the player's slot 0);
2. clears the lanes, rests, clears the courtyard;
3. opens the chest and picks up every drop;
4. equips upgrades and allocates passives;
5. rests, engages the boss, kills it, and checks the seal, the world progress and the return portal;
6. walks through the portal and crafts at the smithy;
7. saves, loads into another character, and compares the snapshot (`SaveSnapshot`, shared with the save tests).

The run fails a class when:
- it dies more than 3 times;
- clearing the route or killing the boss takes more than 300 game seconds;
- it equips no upgrade;
- it allocates no passive;
- it crafts nothing;
- the reload differs.

**Bot behaviour:**
- It steps along the open route at move speed, without wall collision. Real input is covered by `input_driver.gd`.
- It casts the bar in order at the nearest enemy from 3.5 m.
- It steps out of the boss's telegraphed attacks.
- It drinks flasks below 45 % life or 25 % mana.
- It rests to 80 % life before the elite and the boss.

The bot is weaker than a player: it does not kite and it uses every skill in order. A class that
passes with the bot is playable; a class that fails needs a look, not necessarily a balance change.

## 5. Results

See §6, filled from the driver output of the Day 19 run.

## 6. Run log
