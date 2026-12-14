# RUNEKNIGHT

Status: FP-05 (2026-12-12). Core roster class 6 (Master Plan §14: magical melee and hybrid builds).
- Under ADR-0002 the Runeknight (`runeknight`, design name *Runenritter*) is a **new** class. No prototype
  class is replaced.
- Model: `class:runeknight` in the asset registry (Meshy HQ character); fallback `CHR_Warrior.glb`.

**Fantasy:** a knight of the sunken scriptoria who fights with sword and script alike. Every blow and every
ward leaves a rune burning in the ground. Runes set close together resonate, and the Runeknight breaks them
all at once in a ring of force. The class plays at sword's reach, but it builds a battlefield: where the runes
lie decides where the fight is fought.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 18 / 10 / 18 / 14 / 14 |
| Life / Mana | 66 base / 58; +11 / +5 per level |
| Armour / Evasion | 45 / 10 |
| Move speed | 4.9 |
| Start gear | Knight Sword, life flask, mana flask |
| Passive start | `start_runeknight` at 36°, between the Warrior and the Mercenary, linked into both; spine *Etched Steel* → *Rune Lore* → Runebreaker |

## Runes (`scripts/abilities/rune.gd`)

- Three skills etch a rune into the ground:
  - Rune Strike: a **Force** rune (gold) where the blade lands, 1.6 m ahead toward the aim;
  - Lightning Blade: a **Storm** rune (blue), in the same place;
  - Arcane Shield: a **Ward** rune (green) at the Runeknight's feet.
- A rune holds **2.2 m** of ground for **10 s**.
- At most **5** runes burn at once (+ `rune_add`). Etching one more removes the oldest.
- A rune does nothing on its own. The other skills and the mechanic read it.
- Visuals: three glowing rings, three to five script strokes (by kind), 14 glyph marks, a soft light (not at
  Low FX quality), and slow rotation.
  Storm runes spin faster and their strokes zig-zag.

## Class mechanic – Rune Resonance (`scripts/classes/rune_resonance.gd`)

- Range: 0–100 Rune Resonance.
- HUD bar (rune blue) shows the number of burning runes and the current barrier.
- Every gain is scaled by `resonance_gain` (% increased).

Master Plan §14: skills leave runes that can strengthen each other.

| Source | Resonance |
|---|---|
| a new rune | +6 |
| …for each of your other runes within **6 m** (at most 3: the runes *link*, drawn as a thread of light) | +4 more |
| a hit of the Runeknight on an enemy standing in one of her runes | +3 |
| each Lightning Blade bolt leaping from a rune | +2 |
| no gain for 5 s | −8 / s |

How the runes combine with the other skills (the Master Plan's "combine runes with other abilities"):

| Skill | With runes |
|---|---|
| Rune Strike | **20 % more damage per rune** already under the struck ground (at most 3: +60 %) |
| Lightning Blade | **conducts**: from every rune within 8 m a bolt leaps to the nearest enemy within 5 m of that rune, for 40 % of a Lightning Blade hit |
| Arcane Shield | the Ward rune **wards** the Runeknight while she stands in it (`warded`: 25 % less damage taken) |
| Rune Circle | **detonates** every rune within 12 m (below) |

## Barrier (`Combatant.add_barrier`)

- New in FP-05: a pool that absorbs damage before life, both hits and damage over time.
- It fades when its time runs out, or at once when it breaks.
- Capped at **50 % of maximum life**.
- Absorbed hits show "Absorbed".
- Sources: Arcane Shield, Ward-rune bursts and Aegis.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| LMB | **Rune Strike** | attack melee arc 110°, reach 2.7 m | phys 4–7 + 125 % weapon, mana 4, cast 0.5 s | etches a Force rune; +20 % more per rune under the strike |
| RMB | **Lightning Blade** | attack melee arc 150°, reach 3.2 m | lightning 6–11 + 70 % weapon, mana 8, cd 1.5 s | etches a Storm rune; 20 % shock; conducts through every rune within 8 m |
| Q | **Arcane Shield** | spell buff, 6 s | mana 12, cd 9 s | barrier 20 + 12 % max life (+ `barrier_inc`); +30 % armour, +8 % all resistances; etches a Ward rune |
| E | **Rune Circle** | spell nova r 4 m | phys 7–12, mana 14, cd 3 s, 15 % stun | detonates runes; **spends up to 100 Resonance**: up to +60 % more damage and +30 % area |
| R | Rift Step | movement | | shared |

**Rune Circle's detonation:**
- Every rune within 12 m bursts over its own ground (2.2 m).
- Each burst deals **70 %** of a Rune Circle hit, **+15 % for every other rune** detonated with it. Five runes
  burst at 70 % × 1.6 each.
- Storm runes shock (+50 % chance).
- Ward runes add a barrier of 5 % of maximum life.

**Learnable skills:**
- Cleave (wide sweep);
- Tempest Flurry (lightning spin).

## Masteries

The three masteries are mutually exclusive. All of them leave the spine at *Rune Lore* (`runeknight_c1`).

| Mastery | Way | Effect | Capstone |
|---|---|---|---|
| **Runebreaker** (`runeknight_mastery`, the VS hook) | directly | `rune_break`: rune bursts deal **50 % more** damage and leave what they strike **Brittle** (4 s); `rune_add` +1 (six runes); +15 % physical | *Shatterscript*: +25 % physical, +15 % area, +10 % stun |
| **Aegis** (`runeknight_aegis`) | *Warding Script* | `aegis`: every rune etched adds a **barrier of 3 %** of max life (6 s); standing in **any** of your runes wards you; `barrier_inc` +50 %; +20 % armour | *Bulwark of Script*: +30 % barrier, +10 % resistances, life regeneration |
| **Stormblade** (`runeknight_stormblade`) | *Charged Edge* | `stormblade`: every rune lashes the nearest enemy within **4 m every 1.2 s** (30 % of a Lightning Blade hit); Lightning Blade's bolts **fork** to a second enemy; +15 % lightning | *Thunder Script*: +25 % lightning, +15 % shock, +6 % attack speed |

Node positions come from the same layout search as the other classes. The rendered tree at zoom 1 is
readable. `NODE_MOVES` moves the first class node off the Runeknight start label.

## Difference from the other classes

| | |
|---|---|
| Warden | melee, but holds a spot with blocks and taunts. The Runeknight **builds** the spot: runes are terrain she places. |
| Arcanist | casts from range and alternates elements. The Runeknight mixes sword hits and spells at melee range, and her resource comes from *where* she fights. |
| Ranger | traps also hold ground, but they spring on their own. Runes wait to be combined and spent together. |

## Visuals and audio

Skill styles (`scripts/abilities/skill_vfx.gd`):
- `rune_strike`: a gold streak along the blade and script sparks where it lands;
- `lightning_blade`: three forks of lightning along the sweep;
- `arcane_shield`: a pale-green flash, a ring and a short pillar;
- `rune_circle`: a violet ring of force with a gold inner ring.

Each detonated rune flashes and throws sparks in its own colour. Bolts leaping from runes use `Vfx.lightning`
in the rune's colour.

**Icons:** Meshy image-to-image from the house style master (four skills), framed by
`tools/art/frame_icons.py`.

## Tests

`tests/integration/test_runeknight.gd` (6 tests):
- class data, order, tree, mastery exclusivity, tooltip names;
- runes: Rune Strike etches where the blade lands; +6, link +4; empowered second strike; cap 5; `rune_add`;
  rune hits +3; `resonance_gain`; HUD;
- Lightning Blade: Storm rune; a bolt from a rune strikes an enemy outside the blade's reach; Stormblade forks;
- Arcane Shield: barrier amount, absorption, break, fade, cap; Ward rune wards; Aegis barrier per rune and ward
  from any rune;
- Rune Circle: spends Resonance; detonates the runes within 12 m (not the one at 15 m); each burst strikes its
  enemy; Runebreaker leaves Brittle;
- Stormblade: runes stay silent without it and lash an enemy within 4 m with it.
