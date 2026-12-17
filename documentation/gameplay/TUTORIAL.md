# Tutorial and hints (QA-04)

New players start in Ashfall Camp and head into the Cinder Fields. A non-blocking card on the left of the
HUD walks them through the first minutes; one-time hint toasts explain things the first time they happen.
Nothing pauses the game and nothing takes input except two small links ("Skip tutorial", "Got it").

## Files
| File | Role |
|---|---|
| `data/tutorial/tutorial.tres` (`TutorialData`) | the content: `steps` and `hints`, plain dictionaries |
| `scripts/ui/tutorial/tutorial.gd` (`Tutorial`) | logic: listens to gameplay events, keeps the state, picks the step to show |
| `scripts/ui/tutorial/tutorial_panel.gd` (`TutorialPanel`) | the step card and the hint toast |
| `scripts/ui/tutorial/codex_panel.gd` (`CodexPanel`) | the Help page of the pause menu |
| `tests/integration/test_tutorial.gd` | content integrity, events, gates, hints, skip, save, glyphs, UI |

`GameUI` owns one `Tutorial`, one `TutorialPanel` (pinned at 20, 290 in the 1600x900 layout) and the
`CodexPanel` (pause menu → Help).

## Content format
Step keys: `id`, `title`, `text`, `event` (+ optional `events` list), `area` (`any` / `hub` / `wild`),
`when` (`""` / `wounded` (life < 75 %) / `has_gear` (usable gear in the bags) / `has_point`).
Hint keys: `id`, `title`, `text`, `event`. Text holds glyph tokens `{action}` for any InputMap action,
plus `{move}` (WASD / Left stick), `{click}` (LMB / A) and `{rclick}` (RMB / X, the virtual cursor's
buttons). Keys render as gold chips, `[LMB]` on keyboard/mouse and `(A)` on the gamepad, and relabel the
moment the device changes or a key is rebound.

## Steps (in order)
| id | Shown | Completed by |
|---|---|---|
| move | always | walking 6 m (polled) |
| attack | always | `EventBus.player_action("skill_0")` |
| skill | always | `skill_1`–`skill_4` |
| dodge | always | `player_action("dodge")` (after a successful roll) |
| leave_camp | in a hub | `area_entered` of a non-hub area |
| loot | outside a hub | `EventBus.item_picked` |
| flask | outside a hub, when wounded | `player_action("flask_life"/"flask_mana")` |
| equip | when usable gear is in the bags | the equipment changed (polled) |
| passive | when a point is unspent | a second node allocated (polled) |
| waypoint | outside a hub | `waypoint_discovered` or the waypoint menu opened |

Steps complete in any order: a player who rolls before being asked is never asked to roll. The card
shows the first open step whose area and condition fit now, with "TUTORIAL n / 10" and progress pips.
There is no town-portal skill in the game, so the waypoint step covers travel back to camp.

## Hints
rare, legendary, currency (item picked up), level_up, low_life (< 30 % life, polled), inventory_full
(`EventBus.inventory_full`), boss (`boss_engaged`), death (`player_died`), stash / trader / smithy
(`service_opened`), supports (skills panel opened), area_map (first time outside a hub). Each shows once
per character for 10 s (queued, "Got it" dismisses).

## Skipping and saving
- Progress is per character in the save: `world.tutorial = {done: [ids], seen: [ids], skipped: bool}`.
  No schema bump: `GameState.load_dict` sanitizes it (unknown ids dropped). A save from before QA-04
  has no `tutorial` key: it counts as skipped unless the character is level 1 and has only seen the camp.
- "Skip tutorial" on the card (or on the Help page) sets `skipped` for this character; the Help page
  offers "Restart tutorial" afterwards.
- Settings → Gameplay → "Tutorial and hints" turns the whole system off for every character.

## Help page
Pause → Help: a list of every step ("Getting started"), every hint ("Hints") and "Controls" (all bindings
of the active device). Entries this character has not met yet are muted; the text panel names the
state ("TUTORIAL STEP · DONE", "HINT · NOT MET YET"). Focus navigation on keyboard and gamepad; Esc / B
goes back to the pause menu.

## Review stills
`tools/preview/ux_shots.tscn` (see its header) renders the card, a hint, the Help page and the QoL
screens; `PAD=1` renders gamepad glyphs.
