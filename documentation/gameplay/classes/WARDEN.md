# WARDEN

Status: Day 10 (2026-12-10). Core roster class (ADR-0002, amendment Day 10). Model: the Warrior model
until the Meshy pass (Day 15).

**Fantasy:** a sworn keeper of the last bastions – plate, shield and discipline. Holds the line, pulls
enemies onto himself and converts the pressure into crushing strikes.

| | |
|---|---|
| Attributes (Str/Dex/Int/Vit/Will) | 24 / 10 / 8 / 16 / 12 |
| Life / Mana | 78 base (+Vit +Str/2) / 35; +13 / +3 per level |
| Armour / Evasion | 70 / 5 |
| Move speed | 4.7 |
| Start gear | Knight sword, round shield, 2 life flasks |
| Passive start | `start_warden` (beside the Warrior, shares its branch) |

## Class mechanic – Combat Focus (`scripts/classes/combat_focus.gd`)

0–100, HUD bar above the experience bar.

| Source | Focus |
|---|---|
| melee attack hit that deals damage (per target) | +5 |
| hit taken | +2 |
| enemy taunted | +8 |
| no gain for 4 s | −12 / s |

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
