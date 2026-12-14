# ARCANIST

Status: FP-02 (2026-12-12), full build: 7 skills, 3 masteries with capstones. VS-02 (2026-12-11) core roster class. Model: `class:arcanist` in the asset registry (Meshy HQ
character, fallback `CHR_Sorcerer.glb`).

**Fantasy:** a scholar of the broken elements who does not pick one. The Arcanist weaves fire, cold and
lightning into a *resonance*: every change of element makes the next spell stronger, and the stored
tension is released in one violent discharge. Fragile, mobile, rewards rhythm instead of spam.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 8 / 10 / 26 / 10 / 14 |
| Life / Mana | 46 base / 82; +8.5 / +7 per level |
| Armour / Evasion | 5 / 15 |
| Move speed | 4.9 |
| Start gear | Resonant Rod (wand: +10 % spell damage, +10 % elemental damage), life flask, mana flask |
| Passive start | `start_arcanist` (276°, links into `sorcerer_in` and `witch_in`) |
| Class area | Attunement (+8 % elemental) → Resonant Mind (+2 resonance more, +1 mana regen) → three mastery branches (below) |

## Class mechanic – Arcane Energy (`scripts/classes/arcane_energy.gd`)

0–100 Arcane Energy, HUD bar (violet) with the current resonance chain ("Resonance 3: Fire > Cold >
Lightning").

Rules (every **element spell** = a spell tag, damage type fire/cold/lightning, base damage > 0):

| Event | Effect |
|---|---|
| element differs from the previous cast (**resonant cast**) | +20 Energy, +3 mana; the element moves to the end of the chain (each element at most once) |
| same element as the previous cast | +6 Energy; the chain collapses to that element |
| resonance = elements in the chain (1–3) | every element spell gets **+8 % more damage per element above 1** (+`resonance_more` stat per level) |
| no cast for 5 s | the chain fades; Energy decays by 10 / s |
| **Arcane Overload** (spender) | pays up to 100 Energy (partial spend = partial bonus) and **discharges** the chain (see below) |

**Discharge:** Overload's damage is split evenly across the chained elements (no chain → pure
lightning); it inflicts the first ailment of the chain in priority burn > shock > freeze with the skill's
chance, and the second one with the same chance; cold damage always chills. Then the chain is empty.
A full fire/cold/lightning chain therefore applies burn + shock in one blast, which also sets up the
existing **Overload** reaction. Implemented as a generic `ClassMechanic.modify_activation()` hook that
writes `split_types`, `status_override`, `extra_status` and `damage_more` into the activation mods;
`DamageService._split()` performs the split.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| LMB | **Arcane Missiles** | 3 homing projectiles, 14° spread, range 20 | lightning 2–4 each, mana 4, cast 0.45 s | 10 % shock; missiles bend onto the nearest enemy within 9 m in a 50° cone (`projectile_homing`) |
| RMB | **Flame Rift** | ground line, 7 m long, 1.1 m half width, range 10 | fire 7–11 per tick, mana 10, cd 2 s, lasts 3 s | 30 % burn; `ground_shape = "line"` (`SkillExecutor.line_targets`) |
| Q | **Frost Prison** | ground circle r 2.8 m, range 14 | cold 10–15, mana 12, cd 6 s | freezes everyone inside for **1.6 s** (`status_duration`); ring of ice spikes |
| E | **Arcane Overload** | nova r 4 m around the caster | lightning 12–18, mana 10, cd 4 s | 50 % shock; spends ≤ 100 Energy: up to +150 % more damage, +50 % area, +50 % ailment chance; discharges the chain |
| R | Rift Step (shared) | blink 7 m | mana 6, cd 2 s | mobility; not an element spell (no resonance) |

Rotation: Missiles (lightning) → Rift (fire) → Prison (cold) = resonance 3, +60 Energy, +16 % more
damage on the third spell; one more alternation reaches 100 → Overload discharges three elements.

## Learnable skills (FP-02)

Learned on level-up like the Shadowblade's (`ClassDefinition.learnable_skills`, see SHADOWBLADE.md); both are
element spells and count for resonance.

| Level | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| 4 | **Rime Shards** | 4 cold projectiles, 24° fan, range 16, speed 24 | cold 3–6, mana 5, cast 0.4 s | 40 % chill; the cheap cold filler that keeps a fire/lightning rotation resonant |
| 8 | **Tempest Sigil** | ground circle r 3.2 m, range 14, lasts 4 s (ticks every 0.5 s at 35 %) | lightning 5–8, mana 14, cd 8 s | 25 % shock; style `tempest_sigil` (rune rings, glow, a lightning lash each second) |

With Rime Shards the Arcanist has two spells of every element, so a rotation never has to repeat one.

## Masteries (FP-02)

Three branches leave Resonant Mind, each minor → **mastery notable** → capstone; only one mastery per
character (rules and UI as described in SHADOWBLADE.md, `PassiveTreeData.mastery_conflict`). Mechanic
switches (`shatter`, `storm_bolt`) are not printed as stat lines; the notable's text explains them.

| Mastery | Minor | Notable (mastery) | Capstone |
|---|---|---|---|
| **Pyromancer** (fire, burn) | – (the VS hook links to Resonant Mind) | **Pyromancer**: +20 % fire, +15 % burn chance, resonant fire spells +10 Energy | **Ashen Crown**: +25 % fire, +10 % burn chance, +15 % damage over time |
| **Cryomancer** (cold, control) | Rime: +10 % cold, +10 % chill chance | **Cryomancer**: a **frozen or chilled** enemy you kill **shatters** (`shatter`): cold 8 (+10 %/level) + 15 % of its maximum life to every enemy within 3 m, which are chilled; shatter kills shatter again, at most 3 deep. +15 % cold, resonant cold spells +10 Energy | **Winter's Heart**: +25 % cold, +10 % freeze chance, +20 % status duration |
| **Stormcaller** (lightning, resonance) | Static: +10 % lightning, +10 % shock chance | **Stormcaller**: every **resonant** cast calls a **lightning bolt** onto the nearest enemy within 12 m (`storm_bolt`): lightning 5 (+12 %/level) × the resonance after the cast, 50 % shock. +15 % lightning, resonant lightning spells +10 Energy | **Eye of the Storm**: +25 % lightning, +15 % shock chance, +8 % cast speed |

Node ids: `arcanist_mastery` (Pyromancer, id kept from the VS), `arcanist_pyro_cap`, `arcanist_k0`,
`arcanist_cryomancer`, `arcanist_cryo_cap`, `arcanist_s0`, `arcanist_stormcaller`, `arcanist_storm_cap`
(`MASTERY_BRANCHES` in `tools/gen_data.py`, positions from the same layout search as the Shadowblade's:
Cryomancer runs north, Pyromancer and Stormcaller north-east).

Loops per mastery:
* **Pyromancer:** Flame Rift under the pack, burn everything, Ashen Crown makes the burns last; Overload
  discharges burn + shock.
* **Cryomancer:** Frost Prison or Rime Shards freeze/chill the pack → kill one → shatters chill the rest and
  chain through weakened enemies.
* **Stormcaller:** alternate elements every cast (Missiles > Rift > Shards > Sigil): each resonant cast drops
  a bolt worth up to 3× its base on the nearest enemy, on top of the resonance bonus.

## Difference from the prototype classes

* **Sorcerer** (legacy): one element at a time (fireball/frost/arc), mana only, no class resource.
  The Arcanist is punished for repeating an element and rewarded for alternating.
* **Witch** (legacy): chaos/curses and minions. The Arcanist has no minions and no chaos.
* New engine features it brought: homing projectiles, line ground targets, per-skill status duration,
  damage split across types, a second (extra) status per hit, the `modify_activation` mechanic hook.

## Visuals and audio

Skill styles in `scripts/abilities/skill_vfx.gd`: `arcane_missiles` (violet-white trail), `flame_rift`
(glowing crack strips + embers, ticking), `frost_prison` (rising ice-spike ring + frost decal),
`arcane_overload` (flash + pillar + one ring per discharged element). Resonant casts flash a ring in the
element colour. Sounds: procedural `arcane` (resonant cast, Overload).

## Tests

`tests/integration/test_arcanist.gd` (9): data/tree/start node, resonance rules (gain, mana, chain order,
collapse, idle fade, Pyromancer bonus), resonance bonus in activation mods, homing missiles hit an
off-axis target, Flame Rift line (hit on line, miss beside, keeps burning), Frost Prison area freeze and
duration, Overload discharge (spend, split across three types, ailments, empty-chain lightning),
Overload scaling, full kill loop through `AbilityRunner.activate`.

`tests/integration/test_arcanist_masteries.gd` (5): learnable skills (levels, resonance elements); masteries
exclusive (per class, tooltip, mechanic switch not printed); Cryomancer shatter (chilled kill shatters, near
enemy hit and chilled, far spared, no shatter without the mastery or without chill/freeze); Stormcaller bolt
(resonant casts only, nearest enemy only, next target after a death); Rime Shards reach and chill, Tempest
Sigil keeps striking, VFX.
