# SHADOWBLADE

Status: FP-01 (2026-12-12), full build: 6 skills, 3 masteries with capstones. VS-02 (2026-12-11) core roster class. Model: `class:shadowblade` in the asset registry (Meshy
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
| Class area | Keen Edge (+12 % crit chance) → Toxin Edge (+10 % poison chance, +8 % chaos) → three mastery branches (below) |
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

## Learnable skills (FP-01)

`ClassDefinition.learnable_skills` lists skills the class learns on level-up (`SkillData.unlock_level`).
`GameState.class_skills()` = starting skills + learnable skills at or below the character's level; the
skills panel offers them for any key, and a level-up that teaches one posts the message
"New skill: X. Put it on a key in the skills panel." Nothing is put on the bar automatically.

| Level | Skill | Kind | Base | Notes |
|---|---|---|---|---|
| 4 | **Venom Fan** | 5 projectiles, 40° fan, range 11, speed 22 | 2–5 + weapon ×0.55, mana 6, cast 0.45 s | 35 % poison each; the ranged answer to a pack she cannot reach |
| 8 | **Umbral Cascade** | nova r 3 m around her | 4–8 + weapon ×0.9, mana 10, cd 5 s, cast 0.5 s | 40 % bleed; **spends up to 100 Energy**: up to +50 % more and one copy per 20 Energy paid |

Umbral Cascade is the big spender: a full 100-Energy cascade calls **five copies** (six with Phantom),
which pick enemies within **8 m** of her (a nova's copies search wider than a melee strike's 5 m) and
repeat the nova's hit on each. Visual style `umbral_cascade`: dark ground ring, violet outer ring, flash
and rising sparks. Icons: `assets/ui/icons/skills/venom_fan.png`, `umbral_cascade.png` (Meshy
image-to-image from the Shadow Thrust master, framed by `tools/art/frame_icons.py`).

## Masteries (FP-01)

Three branches leave Toxin Edge; each runs minor → **mastery notable** → capstone. Mastery notables
carry `"mastery": "shadowblade"` in the tree data, and a character can hold **only one**:
`PassiveTreeData.mastery_conflict()` blocks the others (`can_allocate` is false), the tooltip says
"You follow X. Refund it to choose this mastery.", and the tree draws masteries with a violet ring
(dimmed while a rival is chosen). Refunding the mastery notable (and its capstone) frees the choice.

| Mastery | Minor | Notable (mastery) | Capstone |
|---|---|---|---|
| **Nightstalker** (mobility, marks) | Silent Step: +4 % move speed, +12 % evasion | **Nightstalker**: Phantom Step brands every enemy it cuts with a **Shadow Mark** (`step_marks`); killing a marked enemy **readies Phantom Step at once** (`marked_kill_resets_step`); +6 % move speed | **Unseen**: +30 % evasion, +20 % crit chance, +4 % move speed |
| **Venom Master** (poison) | Black Vial: +10 % poison chance, +10 % DoT damage | **Venom Master**: a poisoned enemy you kill **bursts** (`venom_burst`): chaos hit of 6 (+10 % per level) + 12 % of the corpse's maximum life on every enemy within 3 m, which are poisoned (25 % of the hit per second, 4 s); burst kills burst again, at most 3 deep; +15 % poison chance, +20 % DoT | **Plaguebearer**: +30 % DoT, +20 % chaos damage, +10 % poison chance |
| **Phantom** (shadow copies) | – (the VS hook links straight to Toxin Edge) | **Phantom**: a full spend calls one more copy (`shadow_copy_add`), copies +25 % damage, +15 % crit multiplier | **Legion of Shade**: copies +25 % damage, +20 % crit multiplier |

Node ids: `shadowblade_n0`, `shadowblade_nightstalker`, `shadowblade_nightstalker_cap`, `shadowblade_v0`,
`shadowblade_venom`, `shadowblade_venom_cap`, `shadowblade_mastery` (Phantom, id kept from the VS so old
saves stay valid), `shadowblade_phantom_cap`. The branches are generated from `MASTERY_BRANCHES` in
`tools/gen_data.py`; their positions were laid out so that nodes, links and labels do not overlap at
zoom 1 (Venom Master above, Phantom in the middle, Nightstalker below). Check with
`GALLERY_CLASS=shadowblade GALLERY_ZOOM=1.0 SHOTS=32_passives` in `tools/preview/ui_gallery.gd`.

Loops per mastery:
* **Nightstalker:** Phantom Step through the pack marks everyone → crits on marked enemies (+5 Energy, Phantom
  Burst) → a marked kill resets the step → step again. She never stands still.
* **Venom Master:** Venom Fan / Deadly Mark poison the pack → one kill bursts and spreads poison → the
  next kills burst in turn.
* **Phantom:** build to 100 Energy → Umbral Cascade calls six copies across the whole pack.

## Difference from the prototype classes

* **Ranger** (core since FP-04): ranged bow attacks and traps, paid in Hunter's Instinct for distance and marks (RANGER.md).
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

`tests/integration/test_shadowblade_masteries.gd` (5): learnable skills unlock on level-up (message, panel,
save round-trip); masteries are exclusive (allocation blocked, tooltip names the chosen one); Nightstalker's
step marks and reset; Venom Master's burst (near enemies hit and poisoned, far ones spared); Venom Fan
and Umbral Cascade in combat (fan reach, 100-Energy spend, five copies, a copy hits an enemy 6.4 m away,
VFX).
