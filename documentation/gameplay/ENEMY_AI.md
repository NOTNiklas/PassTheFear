# ENEMY AI

Status: Day 11 (2026-12-10).

## Structure

| Part | File | Responsibility |
|---|---|---|
| `Enemy` | `scripts/ai/enemy.gd` | composition root; state machine, attacks/telegraphs, death, loot, taunt, minion rules |
| `EnemyBrain` | `scripts/ai/brains/enemy_brain.gd` | archetype decisions in `chase` (approach/strafe/attack) + `think()` hook |
| `RangedBrain` | `scripts/ai/brains/ranged_brain.gd` | backs away below 45 % of attack range |
| `SupportBrain` | `scripts/ai/brains/support_brain.gd` | heals/wards the most hurt ally, keeps distance, flees < 4 m |
| `EnemyMotor` | `scripts/ai/enemy_motor.gd` | nav direction, separation, knockback, body movement, resting sleep |
| `EnemyLifeBar` | `scripts/ai/enemy_life_bar.gd` | billboard life bar + status pips |
| `BossHollowKing` | `scripts/ai/boss_hollow_king.gd` | subclass overriding `_wants_attack`/`_begin_attack` (Day 12: generic boss controller) |

`EnemyBrain.for_archetype(def.archetype)`: melee/boss → base brain, ranged/caster → RangedBrain,
support → SupportBrain.

## State machine (unchanged behaviour, locked by regression tests)

```
idle ──target found (0.4 s scan, aggro range)/damaged/taunted──► chase
chase ──brain: in reach, cooldown ready, line of sight──► windup (telegraph) ──► recover ──► chase
any ──stun/freeze (disabling status)──► stagger ──► chase/idle
any ──life 0──► dead (hurtbox off, loot, XP, sink + free)
```

Pack aggro: the first aggro pulls idle allies within 7 m. Taunt locks the target.

## Support archetype

`EnemyDefinition` support fields: `support_cooldown` (5 s), `support_heal_pct` (15 %), `support_radius`
(9 m), `support_status` (`warded`: 25 % less damage taken, 5 s, buff). Heals only when an ally is hurt;
green beam + ring VFX. First support enemy: **Ashen Chanter** (fire projectile, forest pack at z −42).

## Echoes (FP-12a)

`EnemyDefinition.death_echo` (0–1) is the chance that a dying enemy rises again on the spot as an **echo**,
aggroed on its killer (REGION_CITY_OF_ECHOES.md §3.1). `Enemy.become_echo(time)` gives 30 % of the life
(`ECHO_LIFE`), 40 % less damage (`ECHO_DAMAGE`) and a translucent violet look (`CharacterVisual.set_ghost`).
The echo fades after `ECHO_TIME` (5 s) and gives no rewards. Bosses, minions and echoes leave no echo, and
neither does an enemy killed by a lightning blow. A boss phase with `summon_echo_time > 0` summons echoes.

## AI budget

- `enemy_ai_ms` = time inside `Enemy._physics_process` per physics frame, probe enabled by the perf driver.
  Budget 2 ms; forest (37 enemies) 2.9 ms → 1.7 ms after:
  - separation every 3rd physics frame, staggered by instance id, push scaled ×3 (same strength/second);
  - resting idle bodies (no input/knockback, on floor, still) sleep after 10 frames: no `move_and_slide`,
    no separation; any state change, knockback or movement wakes them.
- Target scans stay at 0.4 s; navigation repaths at 0.25 s.

## Tests

- `tests/regression/test_enemy_ai_regression.gd` (5, written before the split): aggro + chase + telegraphed hit,
  ranged kiting, ranged shot from range, stagger recovery, pack separation. Player evasion/block removed
  for determinism (first version was flaky because enemy attacks could be evaded).
- `tests/integration/test_enemy_archetypes.gd` (4): brain per archetype, support heal + ward + cooldown,
  support flees, mixed pack fight.

## Elites and bosses (Day 12)
Elite modifiers and the data-driven `Boss` controller build on the components above; see
`BOSSES_AND_ELITES.md`. `Boss` keeps the shared state machine and overrides only `_wants_attack`,
`_speed_mult`, `_begin_attack` and `_on_died`.
