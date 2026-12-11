# VFX AND AUDIO (Day 16)

Acceptance (Master Plan §69): every core action has clear audiovisual feedback.

## 1. Layers

| Layer | Where | Role |
|---|---|---|
| Shapes | `Vfx` (`scripts/combat/vfx.gd`) | procedural shapes: ring, flash, sparks, arc, beam, lightning, streak, pillar, ground decal. Pooled, capped, quality-scaled |
| Skill/boss/reaction visuals | `SkillExecutor`, `Boss`, `ReactionManager`, `Telegraph`, `Projectile` | draw the shape of the action itself (cone, nova, slam, beam, telegraph) – unchanged |
| Feedback cues | `Feedback` autoload + `data/feedback/*.tres` (`FeedbackCue`) | the *reaction* to an action: impact, crit, status, kill, dodge, loot, boss fall. Data-driven, throttled |
| Sound | `Sfx` autoload | 24 procedural sounds, 16 positional + 6 UI voices, per-sound voice limits, pitch variation |
| Music/ambience | `Music` autoload | ambience bed per area, music state explore → combat → boss, cross-fades |

Buses: Master → SFX / Music / Ambience (created by `Sfx` at startup).

## 2. Core actions and their feedback (audit)

Before Day 16 the "gap" column was empty feedback; every row now has a visual and a sound.

| Action | Visual | Sound | Source | Was missing before |
|---|---|---|---|---|
| Basic/skill attack swing | arc slash / cone | swing | SkillExecutor, Player | – |
| Spell cast | ring + flash in element colour | element sound | SkillExecutor | – |
| Hit on an enemy (per damage type) | `impact_<type>`: dust, embers, frost, sparks, sickly burst | impact / fire / cold / lightning / chaos | Feedback ← `hit` | **yes** (only the body flash) |
| Critical hit | golden burst + small shake | crit ping | Feedback ← `critical_hit` | **yes** (only a bigger number) |
| Player takes a hit | red flash + small shake | impact | Feedback ← `hit` on player team | **yes** |
| Status applied | status-coloured ring (`status_generic`); bespoke: burn embers, freeze shockwave, shock sparks, stun ring over the head, poison drops | status / element | Feedback ← `status_applied` | **yes** |
| Elemental reaction | ReactionManager ring + flash | slam accent | ReactionManager + Feedback | sound was missing |
| Enemy death | bone-dust burst; elites: golden shockwave + shake | kill thump | Feedback ← `enemy_killed` | visual was missing |
| Dodge | fading streak along the roll + dust | dodge whoosh | Feedback (Player) | visual was missing |
| Level up | ring + sparks + golden pillar | level-up arpeggio | Player + Feedback | – |
| Loot drop | rare/epic/legendary/mythic light pillar; material teal pillar | chime / fanfare | Feedback (WorldItem) | **yes** |
| Boss engage / phase | roar, ring, telegraphs | roar, telegraph | Boss | – |
| Boss defeated | huge purple shockwave + heavy shake | long boom | Feedback ← `boss_defeated` | **yes** |
| Flask | coloured sparks | potion | Player | – |
| UI (open, buy, craft, socket) | – | ui click / pickup / level-up | panels | – |

## 3. Pooling and caps (R-05)

`Vfx._take(kind)` reuses a detached node of the same kind (ring, flash, sparks, beam) and
`_release()` detaches it again when its tween ends (`POOL_KEEP` = 24 free nodes per kind). Live
effects are the nodes in group `vfx_live`. A new effect is **dropped** (and counted) when the tier's
live cap or particle cap would be exceeded – effects are cosmetic, so dropping beats queuing.
`Feedback` frees the pool on exit. Arc slashes and ground decals are not pooled (unique meshes,
returned to callers).

## 4. Quality tiers

| Tier | Live effects | CPU particles | Particle amount | Cue VFX shown |
|---|---|---|---|---|
| 0 Low | 32 | 250 | × 0.35 | cues with `min_quality` 0 (poison drops and material pillars hidden) |
| 1 Medium | 64 | 500 | × 0.65 | all |
| 2 High (default) | 128 | 1 000 | × 1.0 | all |

`Vfx.set_quality(tier)`; `FX_QUALITY=0|1|2` overrides at start. The settings menu (Day 17) will
store it. Sounds play at every tier.

## 5. Sound rules

- `Sfx.play(sound, at, volume_db, pitch_variance, max_voices)` refuses a play while `max_voices`
  copies already sound (counted in `Sfx.limited`); `Feedback` cues set 1–3 voices.
- Cue cooldowns (0.03–0.15 s) throttle AoE spam per cue (counted in `Feedback.throttled`).
- New sounds (Day 16): crit, kill, status, impact, loot_rare, loot_unique, boss_down.

## 6. Music and ambience

| Area | Ambience | Music states |
|---|---|---|
| hub | embers (warm hum, crackles) | explore only |
| forest | wind (filtered noise, gusts) | explore ↔ combat |
| throne | crypt (deep beating drone, drips) | explore ↔ combat, boss |

Combat starts on any hit involving the player and holds 6 s after the last one; `boss_engaged`
forces boss music until `boss_defeated` or an area change. Loops are 8 s, seamless (whole cycles),
synthesised on first use at 11 025 Hz and cached; headless runs skip synthesis but run the state
machine.

## 7. Tests

`tests/unit/test_feedback.gd`: cue data complete (valid shapes, existing sounds, an impact cue per
damage type, loot cue per rarity, status cues name real statuses); pool reuse, live cap, particle
cap and quality scaling; voice limit; Feedback reacts to hit/crit/status/kill/player-hit with
cooldown throttling; music state machine and loop format. Smoke: impact, kill and status feedback
played in the class fights, music changed state, boss defeat cue played. Perf: `fx_<tier>` stress.

## 8. Not done / later

- Real recorded or composed audio (procedural placeholders; ADR-0003 budget does not cover audio).
- Per-skill bespoke VFX beyond the shared shapes; GPU particles for the Forward+ renderer.
- Dynamic light flashes (budget ≤ 8 lights, ADR-0005) for crits and boss phases.
