# BLOODBINDER

Status: FP-06 (2026-12-12). Core roster class 7 (Master Plan §15: life sacrifice, curses and damage over time).
- Under ADR-0002 the Bloodbinder (`bloodbinder`, design name *Blutpaktist*) is a **new** class. No prototype
  class is replaced.
- Model: `class:bloodbinder` in the asset registry (Meshy HQ character); fallback `CHR_Witch.glb`.

**Fantasy:** a heretic of the red cloisters who pays for power in her own blood. She bleeds to cast, binds her
enemies to pacts that rot them from within, and drinks back what she spent. The class lives at the edge of its
life bar: life is a second resource, and the skill is knowing how much of it to spend.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 10 / 12 / 20 / 20 / 12 |
| Life / Mana | 72 base / 54; +12 / +5 per level (the largest life pool of the casters: life is spent) |
| Armour / Evasion | 15 / 20 |
| Move speed | 5.0 |
| Start gear | Shade Dagger, two life flasks |
| Passive start | `start_bloodbinder` at 96°, between the Mercenary and the Ranger, linked into both; spine *Thin Blood* → *Red Tithe* → Blood Mage |

## Class mechanic – Crimson Pact (`scripts/classes/crimson_pact.gd`)

Master Plan §15, *Blutpakt*: the player trades life and resources against each other. The name "Blood Pact" is
already taken by the `ks_blood_magic` keystone, so the mechanic is called **Crimson Pact**.

Three exchanges:

| Exchange | Rule |
|---|---|
| **life → mana** (blood exchange) | a skill the Bloodbinder cannot pay in mana is paid with life instead: the mana there is, and **1 life per missing mana point** (Blood Mage: 0.7). It is refused if it would leave less than 1 life. |
| **life → mana** (Blood Rite) | Blood Rite's own cost (8 % of maximum life) comes back as **60 % mana**. |
| **life → Vitae** | every point of life the Bloodbinder spends gives **2 Vitae per 1 % of maximum life**: the exchange, Blood Rite, sacrifice supports (Blood Tithe) and the Blood Magic keystone. Life **Life Theft** drinks past the maximum turns into Vitae at the same rate. |
| **Vitae → power, power → life** | Plague Wave and Sacrificial Pact spend Vitae. A **Pact-Bound** enemy that dies heals **3 %** of maximum life and gives **+8 Vitae**. |

- Range: 0–100 Vitae. Every gain is scaled by `vitae_gain` (% increased).
- After 6 s without a gain Vitae decays by 5 per second.
- HUD bar (blood red) shows the number of Pact-Bound enemies.
- Engine hooks (FP-06, reusable by later classes):
  - `SkillDefinition.life_cost_pct`: life paid on every use, added to a sacrifice support's cost
    (`AbilityRunner.sacrifice_cost(mods, skill)`);
  - `ClassMechanic.pay_shortfall(cost, reserved_life)` / `can_cover(...)`: a mechanic pays a mana cost the pool
    cannot (`AbilityRunner.activate`, `AbilityRunner.can_afford` – the HUD greys a skill by it);
  - status magnitude kind **`dot_taken`**: summed into `StatusController.dot_taken_mult()`, which scales every
    damage-over-time tick the bearer takes.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| LMB | **Life Theft** | spell chain, range 12 m, 2 jumps | phys 6–11, mana 7, cast 0.45 s | heals **25 %** of the damage dealt; overflow → Vitae |
| RMB | **Plague Wave** | spell ground line, 8 m long, 1.4 m wide | chaos 6–10, mana 10, cd 1.2 s | 80 % poison; **spends up to 25 Vitae: up to 100 % more damage over time** |
| Q | **Blood Rite** | spell nova r 4 m | phys 9–15, **8 % of maximum life**, no mana, cd 0.5 s | 50 % bleed; 60 % of the life back as mana; the life becomes Vitae (+16) |
| E | **Sacrificial Pact** | spell ground curse r 3.4 m, range 14 m | chaos 2–4, mana 9, cd 3 s | binds the area: **Pact-Bound** for 6 s (20 % increased damage over time taken, × `curse_effect`); **spends up to 50 Vitae: +30 % and +4 s** |
| R | Rift Step | movement | | shared |

**Pact-Bound** (`pact_bound`, a curse): "strongest" stacking. A new pact replaces the old one, so a cheap recast
never weakens a strong pact without being renewed by the caster.

**Learnable skills:**
- Blight Field (poison ground);
- Soul Drain (chaos thread).

## Masteries

The three masteries are mutually exclusive. All of them leave the spine at *Red Tithe* (`bloodbinder_c1`).

| Mastery | Way | Effect | Capstone |
|---|---|---|---|
| **Blood Mage** (`bloodbinder_mastery`, the VS hook) | directly | `blood_mage`: skills **paid with life** (exchange, Blood Rite, sacrifice, Blood Magic) deal **30 % more** damage; the exchange costs 0.7 life per mana; Blood Rite's ring is **40 % wider**; +15 % spell damage | *Sanguine Font*: +25 % spell damage, +15 life, +20 % Vitae |
| **Plaguelord** (`bloodbinder_plaguelord`) | *Festering* | `contagion` 2: a poisoned enemy of yours that dies passes **60 % of its poison** (3 s) to the **2 nearest** enemies within 5 m; Plague Wave **always poisons**; +15 % chaos, +15 % DoT | *Pestilent Crown*: +30 % DoT, +20 % chaos, +10 % poison chance |
| **Pactbreaker** (`bloodbinder_pactbreaker`) | *Binding Oath* | `pact_burst`: a Pact-Bound enemy **bursts** on death for **15 % of its maximum life** as physical damage within 3.5 m and makes what it strikes bleed; **spending Vitae heals 0.2 % of maximum life per point** (a full pact: 10 %); +20 % curse effect | *Oathbreaker*: +20 % curse effect, +20 % physical, +15 % bleed |

Node positions come from the layout search used for the other classes (`opt3.py`; the 96° sector is shared
with the Ranger's mastery branches). The label check finds no new overlaps. `NODE_MOVES` places the two spine
nodes clear of the Ranger branches.

## Difference from the other classes

| | |
|---|---|
| Summoner | also chaos and soul magic, but fights through minions. The Bloodbinder fights alone and pays with herself. |
| Shadowblade | Venom Master spreads poison on death too, but through crits and blades. The Bloodbinder curses first and lets damage over time and the pact do the work. |
| Arcanist | a pure mana caster that rotates elements. The Bloodbinder's mana is never the limit, her life is. |

## Visuals and audio

Skill styles (`scripts/abilities/skill_vfx.gd`):
- `blood_rite`: a dark blood ring spilling outward, a lingering pool and a red mist;
- `plague_wave`: a murky green strip that rolls along the line and fades, spore bursts along it;
- `life_theft`: a stream of blood from each struck enemy back into the Bloodbinder;
- `sacrificial_pact`: a binding circle with five pillars of light (chains) and a dark inner ring.

The exchange throws a few blood sparks. A pact kill draws a blood beam back to the Bloodbinder; Pactbreaker
bursts and Plaguelord contagion draw their own rings and beams.

**Icons:** Meshy image-to-image from the house style master (four skills and the Pact-Bound status), framed by
`tools/art/frame_icons.py`.

## Character model

`assets/characters/meshy/CHR_Bloodbinder_HQ.glb`: Meshy text-to-3D (meshy-t2.5 smart topology, T-pose) →
meshy-7 2k texture → rig (biped, 1.75 m) → seven library clips + rig running clip, merged with
`blender/meshy/merge_meshy_clips.py`.
- 1.75 m, 14,551 triangles, 1 material, 2048 px texture, 28 bones, 8 clips, LOD.
- Clips: Idle 3, Stand Dodge, Mage Spell Cast 2 (Attack, Life Theft), Charged Spell Cast 1 (Attack2), Charged
  Spell Cast (Cast), Hit Reaction 1, Dying Backwards.
- A slender cultist in layered crimson and black robes, a chained corset, bandaged forearms and a sheathed ritual
  dagger.

## Balance notes

- Loop driver (crucible, level 3): 0 failures and 0 deaths over several seeds, but the boss takes **70–90 s**; region run (seed 11): 0 failures, 1 death, Ash King 349 s
  (Arcanist on the same seed: 36 s; Runeknight: 21 s). The damage tally shows the hits land; the gap is
  sustained damage under the bot (it stands in melee for Blood Rite, dodges often below 60 % life, and a
  support enemy heals the boss).
- Recorded as balance finding **R-36** for the balancing phase (Master Plan §77): candidates are a stronger
  Pact-Bound (hit damage as well as DoT) and DoT that the bot cannot see in its tally.
- The loop driver now uses `AbilityRunner.can_afford` (the exchange counts) and does not cast life-paid skills
  below 55 % life.

## Tests

`tests/integration/test_bloodbinder.gd` (7 tests):
- class data, order, Blood Rite's life cost, `dot_taken`, tree, mastery exclusivity, tooltip names;
- Blood Rite: 8 % life, 60 % back as mana, +16 Vitae, strikes; refused without the life; Blood Mage widens the
  ring and cheapens the exchange;
- blood exchange: missing mana paid with life, counted, becomes Vitae; refused when it would kill; HUD
  affordability; `vitae_gain`;
- Life Theft: chains, heals, overflow → Vitae;
- Sacrificial Pact: binds the area (not outside), magnitude, Vitae spend (+30 %, longer), DoT multiplier, pact
  kill heals and gives Vitae;
- Pactbreaker: the bound corpse bursts and bleeds a neighbour; spending Vitae heals;
- Plague Wave: strikes, spends 25 Vitae, VFX; Plaguelord contagion to the 2 nearest (not the third), 60 %;
  the wave always poisons.
