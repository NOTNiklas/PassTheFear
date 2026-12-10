# CHARACTER CONTROLLER (Day 3)

## Components
| Component | File | Responsibility |
|---|---|---|
| `Player` | `scripts/player/player.gd` | composition root; skill requests (buffer, hold-to-repeat), flasks, interaction, death |
| `PlayerInput` | `scripts/player/player_input.gd` | active device, move vector, right-stick aim, auto-target and cursor snap (static, testable) |
| `PlayerMotor` | `scripts/player/player_motor.gd` | movement modes FREE / DODGE / DASH, i-frames, dodge cooldown (pure logic) |
| `AnimStateMachine` | `scripts/player/anim_state_machine.gd` | animation state priorities and locks |
| `CharacterVisual` | `scripts/player/character_visual.gd` | GLB, clips, facing, flash; state API `play_state/locomote` |
| `IsoCameraRig` | `scripts/player/iso_camera_rig.gd` | follow, zoom (`set_distance`), shake, occluder fading, ground basis |

## Movement
Camera-relative: input vector × camera ground basis (forward/right). Speed = class move speed ×
(1 + `move_speed`%) × chill/slow factor; 0 while frozen/stunned; × `busy_slow` while a skill is in its
use time (0 = rooted for melee/casts, 0.25 for projectile attacks).

## Dodge roll
| Parameter | Value |
|---|---|
| Duration | 0.50 s |
| Distance | 5.2 m (front-loaded speed curve 1.6 → 0.4) |
| I-frames | 0.04 s – 0.38 s of the roll |
| Cooldown | 0.85 s from roll start |
| Direction | movement input, else facing |

## Action phases and cancel rules (groundwork; formalised per skill on Day 4)
- A skill use locks movement for its use time; the hit happens at 55 % (AbilityRunner).
- **Buffer:** a skill press arriving while busy is stored for 0.35 s and fires as soon as the action has
  ≤ 0.08 s left (animation tail) and the motor is free.
- **Hold-to-repeat:** holding a skill button re-uses it whenever the previous use ended.
- **Dodge cancels** the remaining use time of a skill (recovery cancel). A dodge cannot be cancelled.
- **Dash** (movement skills) cannot be cancelled; dodge is not possible during a dash.
- Disabled (freeze/stun): no skills, no dodge, no movement.

## Animation states
Priority DEAD > DODGE > ACTION > HIT > RUN/IDLE. Timed states lock lower priorities for their
duration; a HIT flinch (≥ 8 % max life in one hit) never interrupts an attack or roll.
Enemies still use the direct playback API until their Day 11 refactor.

## Input devices
| Action | Keyboard/mouse | Gamepad (Godot button/axis ids) |
|---|---|---|
| Move | WASD / arrows | left stick |
| Aim | mouse cursor (snaps to enemy within 1.2 m) | right stick (axes 2/3); no stick → facing; auto-target nearest enemy in a 70° cone within 14 m |
| Attack (slot 1) | LMB | right trigger (axis 5) |
| Skill 2 | RMB | left trigger (axis 4) |
| Skill 3 / 4 / 5 | Q / E / R | X (2) / Y (3) / right shoulder (10) |
| Dodge | Space | A (0) |
| Interact | F | B (1) |
| Life / mana flask | 1 / 2 | d-pad left (13) / d-pad right (14) |
| Inventory / character / passives | I / C / P | back (4) / d-pad up (11) / left shoulder (9) |
| Skills menu, quest log, pause | K, J, Esc | d-pad down (12) / right stick click (8) / start (6) – Day 17 |
| Panels open (gamepad) | mouse | left stick moves the UI cursor, A/X = left/right click, right stick = wheel, B closes (UI_AND_MENUS.md) |

The active device switches automatically on the last meaningful input (stick noise below 0.3 ignored).
