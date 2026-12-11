# SHADOWBLADE

Status: VS-02 (2026-12-11). Core roster class. Model: `class:shadowblade` in the asset registry (Meshy
HQ character, fallback `CHR_Monk.glb`).

**Fantasy:** an assassin who fights beside her own shadow. She marks a victim, slips through the crowd,
and when the moment is right her shadow copies step out of the dark and repeat her killing stroke.
Critical hits, poison and bleeding are her language; she is fast and evasive but dies to a straight
fight.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 12 / 26 / 10 / 12 / 10 |
| Life / Mana | 58 base / 45; +10 / +4.5 per level |
| Armour / Evasion | 15 / 60 |
| Move speed | 5.5 |
| Start gear | Shade Dagger (4–9, 1.55 attacks/s, 8 % crit, range 2.2), 2 life flasks |
| Passive start | `start_shadowblade` (156°, links into `ranger_in` and `monk_in`) |
| Class area | Keen Edge (+12 % crit chance) → Toxin Edge (+10 % poison chance, +8 % chaos) → **Phantom** (mastery) |
| Later dagger | Nightglass Dirk (req. level 10, 9–17) |

## Class mechanic – Shadow Resonance (`scripts/classes/shadow_resonance.gd`)

0–100 Shadow Energy, HUD bar (purple) with "N shadow copies ready".

| Source (own hits only) | Energy |
|---|---|
| critical hit | +12 |
| hit on an enemy carrying a Shadow Mark (counted before Phantom Burst consumes it) | +5 |
| enemy struck by Phantom Step | +8 |
| enemy killed | +8 |
| no gain for 4 s | −10 / s |

**Spender – Blood Blade** pays up to 40 Energy (partial spend = partial bonus): up to **+60 % more
damage** and **one shadow copy per 20 Energy paid** (+`shadow_copy_add` at a full spend).

**Shadow copies** (`scripts/classes/shadow_copy.gd`): each copy appears beside one of the enemies
within 5 m of the strike (nearest first), wearing the class model as a dark translucent silhouette with
a violet rim, plays an attack clip and after 0.22 s (+0.08 s per copy) repeats the skill's hit on that
enemy at **50 % damage** (+`shadow_copy_damage` %). Copies carry `_echo` so they never spawn copies or
echoes themselves. They fade after 0.75 s.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| LMB | **Shadow Thrust** | melee arc 60°, range 2.6 | 2–4 + weapon ×1.2, cast 0.4 s | 20 % poison; fast single-target builder (crits) |
| RMB | **Blood Blade** | melee arc 150°, range 2.9 | 4–8 + weapon ×1.5, mana 7, cast 0.55 s | 60 % bleed; spends ≤ 40 Energy: +60 % more, shadow copies |
| Q | **Phantom Step** | dash 7.5 m, hits r 1.5 m along the path | 3–6 + weapon ×0.9, mana 6, cd 3 s | invulnerable during the step; +8 Energy per enemy struck |
| E | **Deadly Mark** | ground circle r 2.6 m, range 12 | chaos 4–7, mana 8, cd 6 s | applies **Shadow Mark** (8 s, +10 % damage taken) and poison to everyone inside |
| R | Smoke Dash (shared) | backwards dash 6 m | mana 5, cd 3 s | escape |

## Reactions

| Reaction | Trigger | Effect |
|---|---|---|
| **Phantom Burst** (new) | critical hit on a Shadow-Marked enemy | consumes the mark: chaos burst 0.6 × hit + 8 in r 3 m, cd 1.5 s |
| **Blood Blaze** (new) | fire hit on a bleeding enemy | consumes the bleed: fire burst 0.5 × hit + 6 in r 2.5 m, applies burn, cd 2 s |

`ReactionManager` now evaluates `critical_hit` triggers (new trigger type; empty damage types = any).
Shadow Mark gives +10 % damage taken (was a pure tag in the prototype).

Loop: Deadly Mark the pack → Shadow Thrust crits (Energy +12, +5 on marked targets, Phantom Burst) →
Phantom Step through the pack (+8 each) → Blood Blade at 40 Energy: +60 % and two copies repeat it on
the nearest other enemies, bleeding them.

## Mastery hook (VS) – Phantom

Class notable `shadowblade_mastery` "Phantom": a full Blood Blade spend calls **one more shadow copy**
(`shadow_copy_add`), copies deal **25 % more** (`shadow_copy_damage`), +15 % crit multiplier.
Nightstalker and Venom Master are listed in `ClassDefinition.masteries` and are post-VS.

## Difference from the prototype classes

* **Ranger** (legacy): ranged bow attacks, no class resource.
* **Monk** (legacy): unarmed combos and stuns. The Shadowblade is a dagger crit/poison class whose
  payoff is the shadow copies, not combo chains.
* **Mercenary** (legacy): generic physical attacks. The Shadowblade's identity is the mark → crit →
  copy rhythm and two ailments (poison, bleed).

## Visuals and audio

Skill styles in `scripts/abilities/skill_vfx.gd`: `shadow_thrust` (narrow violet streak), `blood_blade`
(wide crimson arc), `phantom_step` (shadow streak along the path + afterimage sparks), `deadly_mark`
(violet sigil decal + rising pillar). Shadow copies use the real class model. Sound: procedural `shadow`
(copies, Phantom Step).

## Tests

`tests/integration/test_shadowblade.gd` (10): data/tree/reactions, Energy gains per source and decay
(enemy hits never count), copy count/multiplier rules incl. Phantom, Blood Blade spend → 2 copies that
strike enemies beyond the arc, copies never echo themselves, Shadow Thrust/Blood Blade hits and
ailments, Phantom Step movement + Energy, Deadly Mark area + poison + Phantom Burst, Blood Blaze, full
kill loop through `AbilityRunner.activate`.
