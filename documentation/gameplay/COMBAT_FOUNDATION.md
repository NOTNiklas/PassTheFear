# COMBAT FOUNDATION (Day 4)

## Hit detection
| Piece | File | Rule |
|---|---|---|
| `Hurtbox` | `scripts/combat/hurtbox.gd` | Area3D cylinder (radius = body radius, height 1.8 m) on every damageable actor. Layer 8 = player team (player + minions), layer 9 = enemies. Disabled on death. |
| `HitQuery` | `scripts/combat/hit_query.gd` | broadphase `intersect_shape` against the hostile hurtbox layer; flat (XZ) distance ≤ radius + hurtbox radius; living targets only; each actor once. `actors_in_radius`, `actors_in_arc`. |
| `Hitbox` | `scripts/combat/hitbox.gd` | timed attack volume parented to the attacker; first sweep on the impact frame, then every physics frame until the ACTIVE window ends; each target at most once per hitbox. Used by melee arcs. |

Users: melee arc → `Hitbox`; nova, ground target ticks, slams, dash path, chain search → `HitQuery`;
projectiles → `HitQuery` per step (pierce/fork/chain unchanged); enemy telegraphs resolve with `HitQuery`
plus their own shape test. No hit path scans node groups any more.

## Action phases (AbilityRunner)
`use_time` = cast_time / (attack or cast speed). Phases from `SkillDefinition.impact_fraction`
(default 0.55) and `active_fraction` (default 0.20):

| Phase | Interval | Dodge cancels… |
|---|---|---|
| STARTUP | 0 → impact | the whole action: the effect never happens (no mana/cooldown refund) |
| ACTIVE | impact → impact + active | the remaining lock and the live hitbox; the impact hit already landed |
| RECOVERY | → use_time | only the remaining lock |

## Damage pipeline (unchanged, covered by tests)
`DamageService.roll_skill_hit / roll_enemy_hit` → `HitData` → `Combatant.take_hit` →
`DamageService.apply_hit`: evade (attacks only) → block → armour (physical) / resistances (cap 75 %)
→ shock multiplier → apply → ailments → leech → stagger. Unit tests: `tests/unit/test_damage.gd`.

## Hit reactions
- Flash on every damaged actor; damage numbers via `EventBus.damage_number`.
- Enemies: knockback `clamp(dealt / max_life × 20, 1.5, 6) m/s` (× 1.5 on crit), decays at 40 m/s²;
  bosses ignore it. Crits freeze the target's animation for 60 ms (local hit-stop, no time-scale change).
- Stagger/stun from `Combatant.add_stagger` (threshold per enemy), Hit clip during stagger.
- Player: Hit flinch on ≥ 8 % life hits when not acting (Day 3).

## Death and loot trigger
`Combatant.died` → Enemy: hurtbox disabled, groups removed, `EventBus.enemy_killed(id, pos, xp, boss)`,
`_drop_loot()` via the area's `drop_item`, `defeated` signal, sink + free after 5.5 s.

## Tests
`tests/integration/test_combat.gd`: front/back/out-of-reach melee, nova radius, projectile travel,
death event + no hits on corpses, startup cancel vs. post-impact cancel, phase sequence, hitbox catching
a target that enters the active window exactly once, knockback direction.
