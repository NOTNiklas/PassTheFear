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
- it dies more than 3 times (only possible in unassisted mode);
- clearing the route or killing the boss takes more than 300 game seconds;
- it equips no upgrade;
- it allocates no passive;
- it crafts nothing;
- the reload differs.

**Bot behaviour:**
- It steps along the open route at move speed, without wall collision. Real input is covered by `input_driver.gd`.
- It picks the next affordable, ready skill on the bar (round robin) and closes to 80 % of that skill's range (1.5–7 m).
- With a ranged kit, it backs off when an enemy is closer than 2.5 m.
- **Boss fight:**
  - inside the telegraph it rolls out (i-frames) only when below 60 % life, otherwise it trades hits;
  - at range it strafes sideways out of the rifts;
  - it rests to 80 % life before engaging.
- It drinks flasks below 45 % life or 25 % mana. It rests to 80 % life before the courtyard.
- **Assisted mode (default):** it is refilled at < 30 % life or < 15 % mana, and each refill counts as an "assist".
- **Unassisted mode (`LOOP_UNASSISTED=1`):** deaths count. More than 3 deaths fail the class.

The bot is weaker than a player: it does not kite and it uses every skill in order. A class that
passes with the bot is playable; a class that fails needs a look, not necessarily a balance change.

## 5. Results (Day 19, headless, `LOOP_SPEED=3`)

### Assisted run (default) – the loop works for every class
LOOP RESULT: 0 failures.

| Class | Route | Boss | Total | Level | Picked | Equipped | Passives | Craft | Assists | Deaths |
|---|---|---|---|---|---|---|---|---|---|---|
| Warden | 14 s | 35 s | 81 s | 3 | 17 | 6 | 2 | Awaken (weapon) | 4 | 0 |
| Warrior | 14 s | 36 s | 78 s | 3 | 17 | 6 | 2 | Awaken (off-hand) | 7 | 0 |
| Ranger | 16 s | 30 s | 75 s | 3 | 20 | 6 | 2 | Awaken (amulet) | 4 | 0 |
| Sorcerer | 38 s | 74 s | 140 s | 3 | 13 | 5 | 2 | Awaken (body) | 7 | 1 |
| Witch | 60 s | 59 s | 143 s | 3 | 14 | 4 | 2 | Awaken (weapon) | 12 | 0 |
| Monk | 13 s | 68 s | 105 s | 3 | 16 | 3 | 2 | Awaken (weapon) | 7 | 0 |
| Mercenary | 28 s | 70 s | 130 s | 3 | 18 | 5 | 2 | Awaken (weapon) | 8 | 0 |

For every class, the saved and reloaded character snapshots are equal, and the load needed no repairs. "Assists" are
life or mana refills: at < 30 % life or < 15 % mana in assisted mode, the bot is refilled instead of dying.
They are the balance signal of this run. The witch needs the most help; warden and ranger the least.
The sorcerer death was a burst that dropped it from above 30 % to 0 within one bot step.

Game time is 75–145 s for the bot. A player who reads the loot, the passive tree and the smithy
needs longer; the target of 10–15 minutes is a human estimate, to be confirmed in VS-04.

### Unassisted run (`LOOP_UNASSISTED=1`) – balance finding
| Class | Result | Deaths | Boss life left at the end |
|---|---|---|---|
| Warden | boss killed, loop complete | 0 | – |
| Mercenary | boss killed, loop complete | 2 | – |
| Warrior | failed (time) | 2 | 58 % (killed with 0 deaths in an earlier run of the same build) |
| Ranger | failed (deaths) | 4 | 68 % (16 % in its best attempt) |
| Sorcerer | failed (deaths) | 4 | 41 % |
| Monk | failed (deaths) | 4 | 69 % |
| Witch | failed (deaths) | 4 | 91 %; also died to a lane pack at level 1 |

- **Who passes:** the two armoured shield classes. Fresh casters (sorcerer, witch) can die to ordinary packs at level 1, and all bot runs run out of the two starting flasks before the boss.
- **What it does not prove:** the bot cannot judge telegraphs, kite properly or use defensive skills on purpose, so these runs do not show that the game is too hard.
- **What it does show:** with the bot's limited skill, early survivability differs strongly by class.
- **Follow-up:** recorded as risk R-33 for the VS balance pass with a human playtest (VS-04). The Day 19 tuning of the Abbot is in §6.

## 6. Tuning done on Day 19 (only where the loop stalled)

| Change | From → to | Why |
|---|---|---|
| Crucible area level | 3 → 2 | a fresh character died in the courtyard (elite + 3 guards at level 3) |
| Elite guards | 3 → 2 | same |
| Abbot life | 520 + 80/level → 380 + 60/level | no class got it below about 50 % |
| Abbot armour | 60 → 30 | same |
| Abbot damage | 11 + 2.2/level → 8 + 1.5/level | a first boss for level 2–3 characters, not a level-6 one like the Hollow King |
| Abbot phase 2 summons | 2 → 1 Ashen Chanter | each heals the boss by 15 % |
| Abbot guaranteed loot | – → 3 Ash Shards | the loop must always reach a craft |

The forest, the throne and the Hollow King were not changed.

## 7. Limits
- The bot moves without collision along the open lane. Real movement and input are covered by `input_driver.gd`.
- The Abbot reuses the cultist model at a larger scale. It needs its own asset (asset registry).
- The crucible is a test area. Its place in the world (a region of the vertical slice) is decided in VS-01.
