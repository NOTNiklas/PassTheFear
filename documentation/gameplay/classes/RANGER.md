# RANGER

Status: FP-04 (2026-12-12). Core roster class 5 (Master Plan §13: ranged combat, traps, elemental projectiles).
- Under ADR-0002 the prototype Ranger (`ranger`) is promoted to the core roster rather than replaced. The id,
  the passive start and old saves stay valid.
- Model: `class:ranger` in the asset registry (Meshy HQ character); fallback `CHR_Ranger.glb`.

**Fantasy:** a forest warden who hunts what crawls out of the mist. The Ranger reads the ground, keeps
its distance and marks its quarry, then sets traps where the prey will run. A Ranger caught in melee is in
trouble. Rift Step, evasion and the traps' cover keep the hunt at bow range.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 10 / 24 / 10 / 10 / 10 |
| Life / Mana | 55 base / 45; +9 / +4 per level |
| Armour / Evasion | 10 / 70 |
| Move speed | 5.4 |
| Start gear | Hunting Bow, life flask, mana flask |
| Passive start | `start_ranger` (prototype ring at 120°): Fletching spine → Hawk Eye notable; side branch → Venomcraft |

## Class mechanic – Hunter's Instinct (`scripts/classes/hunters_instinct.gd`)

- Range: 0–100 Hunter's Instinct.
- HUD bar (moss green) shows "volley +N" (the extra arrows a spend would loose). With Sharpshooter it
  also shows "deadeye ready".
- Every gain is scaled by the `instinct_gain` stat (% increased).

The Master Plan says precise hits, marks and tactical positioning build it:

| Source | Instinct |
|---|---|
| any hit by the Ranger | +1 |
| …loosed from **9 m or farther** (the shooter's spot when the shot left) | +3 instead |
| …a **critical** hit | +4 more |
| …on an enemy with a **Hunter's Mark** | +2 more |
| a marked quarry the Ranger kills | +10 |
| a trap springs | +6 |
| no gain for 4 s | −8 / s |

**Hunter's Mark** (`mark_quarry`, 8 s): Piercing Shot brands every enemy it passes through. A marked enemy
takes 8 % increased damage.

**Traps** (`scripts/abilities/trap.gd`, skill behaviour `trap`):
- The skill lobs a trap to the target point, clamped to its range.
- The trap arms after 0.5 s.
- It then waits up to 12 s for an enemy within 1.8 m.
- When it springs, it bursts as the skill's ground effect on its own spot (radius, duration ticks, status)
  and emits `trap_triggered`.
- At most `summon_cap` (+ `trap_add`) traps of one skill wait per Ranger. Placing one more removes the
  oldest.
- A trap that runs out of time crumbles without effect.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| LMB | **Piercing Shot** | attack projectile, range 26, speed 36 | phys 4–7 + 130 % weapon, mana 5, cast 0.5 s | **pierces 3**; 100 % Hunter's Mark |
| RMB | **Explosive Arrow** | attack projectile, range 22 | fire 5–8 + 90 % weapon, mana 9, cd 1 s | bursts where it strikes: every other enemy within **2.5 m** (`impact_radius`, scaled by area) takes the hit; 30 % burn |
| Q | **Poison Trap** | trap, range 12 | chaos 3–5 per tick, mana 8, cd 0.8 s | poison cloud r 3 m for 3 s (6 ticks at 35 %); 60 % poison; **3 traps at once** |
| E | **Volley** (`arrow_volley`) | attack projectile ×5, 50° fan | phys 2–4 + 70 % weapon, mana 10, cd 3 s | **spends up to 100 Instinct**: up to **+5 arrows** and +40 % more damage |
| R | Rift Step (shared) | blink 7 m | mana 6, cd 2 s | break contact |

**Learnable** (`ClassDefinition.learnable_skills`, the prototype bow kit):
- Quick Shot and Split Arrow (level 1);
- Venom Arrow (level 4);
- Arrow Rain (level 8).

**Loop:**
1. Lay traps on the approach.
2. Piercing Shot the line from range: marks, +3 per long shot.
3. The traps spring (+6 each) and Explosive Arrow bursts the clump.
4. Marked kills give +10.
5. At 100 Instinct, a ten-arrow Volley.

## Masteries

- The masteries hang off the prototype spine. One mastery per character (`PassiveTreeData.mastery_conflict`,
  see SHADOWBLADE.md).
- The mechanic switches (`deadeye`, `trap_snare`, `elemental_arrows`) are not printed as stat lines.

| Mastery | Minor | Notable (mastery) | Capstone |
|---|---|---|---|
| **Sharpshooter** (from Fletching s4) | Steady Aim: +12 % crit chance, +6 % projectile damage | **Sharpshooter**: a Piercing Shot loosed with **40+ Instinct pays 30** for **80 % more damage** and **2 more pierce** (`deadeye`); +15 % crit chance, +10 % projectile damage | **Eagle Eye**: +30 % crit multiplier, +20 % projectile damage, +15 % projectile speed |
| **Trapper** (from s3, outer side) | Snare Wire: +6 % area, +8 % chaos | **Trapper**: **one more trap** (`trap_add`); a sprung trap **chills** everything in its cloud (2.5 s) and feeds **6 more** Instinct (`trap_snare`); +15 % damage over time | **Killing Ground**: +25 % damage over time, +15 % poison chance, +15 % area |
| **Elemental Hunter** (from s3, inner side) | Tempered Heads: +8 % elemental damage | **Elemental Hunter**: Volley and Explosive Arrow **split their damage into fire, cold and lightning**; each cast carries the next ailment of burn → chill → shock at +20 % chance (`elemental_arrows`); +15 % elemental damage | **Storm of Arrows**: +25 % elemental damage, +10 % burn, chill and shock chance |

**Node ids:**
- Sharpshooter: `ranger_d0`, `ranger_sharpshooter`, `ranger_sharp_cap`.
- Trapper: `ranger_t0`, `ranger_trapper`, `ranger_trap_cap`.
- Elemental Hunter: `ranger_e0`, `ranger_elemental`, `ranger_elem_cap`.

**Layout:** positions come from the layout search used for every class cluster and were checked in a
render at zoom 1. To clear the Ranger's own labels:
- The prototype notable "Hunter's Instinct" is renamed **Hawk Eye**, because the mechanic now carries
  that name.
- `NODE_MOVES` moves the Ranger keystone (Blood Pact) and the Ranger bridge.

## Difference from the other classes

- **Shadowblade:** marks and crits too, but in melee range. The Ranger is paid for distance.
- **Arcanist:** elemental projectiles as spells. The Elemental Hunter puts the elements on bow attacks and
  scales with weapon and attack stats.
- **Summoner:** both hold ground. The Summoner holds it with bodies, the Ranger with traps that pay
  Instinct when they spring.

## Visuals and audio

Skill styles (`scripts/abilities/skill_vfx.gd`):
- `piercing_shot`: a hard flash at the bow and a streak along the shot.
- `explosive_arrow`: a fuse spark at the bow.
  - `explosive_arrow_impact`: sparks, smoke and a scorch decal where it bursts, tinted by the split
    elements.
- `poison_trap`: a venom hiss on the throw.
  - `poison_trap_burst`: the jaws snap and a venom cloud boils up.
  - The trap itself is a dark iron plate with eight teeth and a pulsing ring once armed.
- `arrow_volley`: a fan of five streaks.

A marked quarry that dies releases moss-green sparks.

**Icons:** Meshy image-to-image from the house style master (four skills plus the Hunter's Mark status),
framed by `tools/art/frame_icons.py`.

**Character model:** `assets/characters/meshy/CHR_Ranger_HQ.glb`, registry entry `chr_ranger_hq`
(fallback `CHR_Ranger.glb`).
- A lean woodland tracker: hooded short cloak in mottled moss-green and brown, laced leather jerkin,
  bracers, a quiver on the back, and a belt with pouches and a coiled snare wire.
- Built with meshy-t2.5 in T-pose (15k faces), then a 2k refine and a rig at 1.8 m, giving 28 bones.
- It has 8 clips, all of them archery motions:
  - Idle: Archery Aim with Lateral Scan
  - Run: the rig's running clip
  - Dodge: Roll Dodge
  - Attack: Archery Shot
  - Attack2: Draw and Shoot from Back, used by Explosive Arrow
  - Cast: Crouch Pull and Throw, used to place traps
  - Hit: Hit Reaction with Bow
  - Death: Dying Backwards
- AssetCheck: 1.80 m, 15,566 tris, 1 material, 2048 px texture, LOD on.
- Cost: 42 Meshy credits.

## Tests

`tests/integration/test_ranger.gd` (6):
- class data, learnables, tree and masteries;
- Instinct gains: close, far, crit, marked and quarry kill; nothing from someone else's hit;
  `instinct_gain`;
- Piercing Shot pierces three and marks them; Sharpshooter's deadeye at 40+ only;
- Explosive Arrow bursts on the neighbour, not beyond 2.5 m; Elemental Hunter splits into three elements;
- Poison Trap: cap 3, Trapper's fourth trap; no trigger without prey; springs, hurts, chills, feeds
  Instinct;
- Volley: spends 100 Instinct for at least four more arrows.
