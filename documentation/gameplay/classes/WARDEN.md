# WARDEN

Status: Day 10 (2026-12-10). Core roster class (ADR-0002, amendment Day 10). Model: the Warrior model
until the Meshy pass (Day 15).

**Fantasy:** a sworn keeper of the last bastions – plate, shield and discipline. Holds the line, pulls
enemies onto himself and converts the pressure into crushing strikes.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 24 / 14 / 8 / 16 / 12 (Dex 10 → 14 in VS-02f) |
| Life / Mana | 78 base (+Vit +Str/2) / 35; +13 / +3 per level |
| Armour / Evasion | 70 / 5 |
| Move speed | 4.7 |
| Start gear | Knight sword, round shield, 2 life flasks |
| Passive start | `start_warden` (beside the Warrior, shares its branch) |
| Class area (VS-02) | Shieldwall (+3 % block) → Tempered Focus (+15 % Focus gain, +10 % armour) → **Bastion** (mastery) |

## Class mechanic – Combat Focus (`scripts/classes/combat_focus.gd`)

0–100, HUD bar above the experience bar.

| Source | Focus |
|---|---|
| melee attack hit that deals damage (per target) | +5 |
| hit taken | +2 |
| heavy hit taken (≥ 10 % of maximum life) | +6 (VS-02f) |
| hit blocked | +6 (+`focus_on_block`) and opens the **counter window** (VS-02f) |
| enemy taunted | +8 |
| no gain for 4 s | −12 / s |

**Counter (VS-02f):** for 2.5 s after a block, the next melee attack is a Counter: +50 % more damage
and +10 Focus (popup "Counter"). One counter per block. All Focus gains scale with `focus_gain_inc`.
Implemented through the shared `ClassMechanic.modify_activation()` hook; blocks are the new
`hit_blocked` combat event.

Spenders pay **up to** `class_resource_spend` and get `spend_bonus × paid / spend` as activation mods
(`AbilityRunner._spend_class_resource`), so partial Focus gives a partial bonus. Every spend emits
`resource_consumed {resource: focus}`.

## Skills (bar: LMB, RMB, Q, E, R)

| Slot | Skill | Kind | Base | Focus |
|---|---|---|---|---|
| LMB | Heavy Strike (shared) | melee arc | weapon ×1.3, 20 % stun | builds |
| RMB | Shattering Blow | melee arc 100° | weapon ×1.6 + 6–10, 25 % stun | spends ≤ 40: up to +100 % more damage, +75 % stun chance |
| Q | Ground Breaker | leap slam r 3 m | weapon ×1.6 + 10–16, brittle 100 %, cd 4 s | spends ≤ 30: up to +60 % area, +30 % more damage |
| E | Challenging Shout | warcry nova r 6 m | no damage; taunt 4 s, cd 8 s | +8 per taunted enemy |
| R | Ironskin | buff 6 s | +60 % armour, +10 % all res, +4 life regen; cd 12 s | spends ≤ 50: up to double effect |

Synergy: Ground Breaker makes enemies **brittle** (+15 % physical damage taken) → Shattering Blow; shout
gathers and taunts → cleave-style hits build Focus fast; freezes from allies/modifiers turn Shattering
Blow into **Shatter** reactions.

## Taunt

Status `taunted` (4 s, control/warcry). `Enemy` switches its target to the status source on
`Combatant.status_applied` and ignores other aggro while taunted (`Enemy.is_taunted`). Bosses can be
taunted (no immunity yet; Day 12 decides per boss).

## Tests

`tests/integration/test_warden.gd` (7): data, Focus gain/decay/spend maths, Shattering Blow with Focus,
Ironskin scaling, shout taunt + Focus + aggro lock, Ground Breaker brittle, full kill loop via
`AbilityRunner.activate` that builds and spends Focus.

## Balance (seeded run, 20 s forest)

Warden 9 kills / 23.0 dps / 42 taken vs. Warrior 9 / 20.4–20.8 / 38–42. The probe never uses Ironskin
or the shout (it skips buffs), so this is the lower bound.

## VS-02f review against the master plan (§9: Warden = tank / melee, heavy armour, shield, "stands
## the line and converts pressure into damage")

| Plan item | State before VS-02 | Result |
|---|---|---|
| Resource fed by taking pressure | Focus only from hits dealt/taken (+2) | **fixed:** heavy hits +6, blocks +6, block → counter window |
| Shield matters | block chance was a passive number only | **fixed:** blocks feed Focus and open counters; class node Shieldwall, Bastion mastery |
| Attribute profile Str high / Dex medium / Int low | Dex 10 (= low) | **fixed:** Dex 14 |
| Own class area + VS mastery hook | none | **fixed:** 3 class nodes, Bastion (+6 % block, +20 % armour, +4 Focus per block) |
| Masteries Warmaster / Bastion / Earthbreaker | not present | Bastion as a VS hook; **FP-07:** Warmaster (War Rhythm, Counter readies the shout) and Earthbreaker (aftershock + Brittle) added, all three with capstones – see [PASSIVE_TREE.md](../PASSIVE_TREE.md) |
| "Kinetic energy": Ground Breaker leaps and lands | the slam does not move the caster | **open (big):** needs a leap motor (movement + landing i-frames) in `SkillExecutor._slam`; documented for the skill engine pass |
| Active block / parry skill | none (block is passive) | **open (big):** a timed guard skill would make the counter window a player decision; post-VS |

## Tests (VS-02)

`test_block_opens_counter_window`: a blocked hit grants Focus and opens the window, the next melee
skill becomes a Counter (+50 % more, +10 Focus), only once; a heavy hit grants +6.

## Masteries (FP-07)

The three masteries exclude each other. Each has a capstone.
- **Bastion** (`warden_c1`): +6 % block, +20 % armour, +4 Focus per block. Capstone: Unbroken Line.
- **Warmaster** (`warden_c1` → Drill):
  - War Rhythm: a melee attack used with 50+ Combat Focus deals 25 % more damage. Focus is read before
    the skill's own spend.
  - Melee hits grant 3 more Focus.
  - A Counter readies Challenging Shout.
  - Capstone: Field Marshal.
- **Earthbreaker** (`warden_c0` → Bedrock): the first hit of Ground Breaker or Shattering Blow sends an
  aftershock 0.5 s later. It deals 50 % of that hit as physical damage within 3.5 m and leaves Brittle.
  Capstone: Faultline.

Tests: `tests/integration/test_passive_expansion.gd` (`test_warden_masteries_are_exclusive`,
`test_warmaster_rhythm_and_counter_reset`, `test_earthbreaker_aftershock`).
