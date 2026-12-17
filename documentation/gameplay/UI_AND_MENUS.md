# UI and character menus (Day 17)

Master Plan §70. Acceptance: every core system can be reached through a working UI, with mouse,
keyboard and gamepad.

## 1. Audit – core systems and their entry points

| Core system | UI | Keyboard / mouse | Gamepad | State after Day 17 |
|---|---|---|---|---|
| Life, mana, class resource | HUD orbs + resource bar | always visible | always visible | pinned to the bottom corners at every scale |
| Skills (use) | HUD skill bar | LMB, RMB, Q, E, R | RT, LT, X, Y, RB | hover/focus tooltip with cost, cast time, damage per type, crit, status |
| Skills (configure, supports) | `SkillsPanel` | K | D-pad down | tooltip per skill and per socketed support |
| Flasks | HUD flask slots | 1, 2 | D-pad left/right | tooltip with the flask item and count |
| Inventory, equipment | `InventoryPanel` | I | Back | item tooltips via the shared layer; virtual cursor on gamepad |
| Character sheet, attributes | `CharacterPanel` | C | D-pad up | new attribute overview; every row has a source tooltip |
| Passive tree | `PassiveTreeUI` | P | LB | node tooltips via the shared layer; cursor + right-stick zoom |
| Quests | quest log + HUD tracker | J | R3 | VS-01s: available quests ("speak to …"), ready quests ("Return to …"), quest bag |
| Stash, trader, smithy | `ServicePanel` (+ inventory) | F at the object | B at the object | stash/recipe tooltips via the shared layer |
| Waypoint travel (VS-01s) | `WaypointPanel` | F at a waypoint | B at a waypoint | VS-04: focus navigation on the pad (D-pad/stick, A, B closes); closes when the player walks away |
| NPC dialogue (VS-01s, VS-03) | `DialoguePanel` | F at an NPC | B at an NPC | topics [!] offer / [?] hand in, conversation topics, decisions; VS-04: focus navigation on the pad; closes when the player walks away |
| Pause, save, quit | pause menu | Esc | Start | focus navigation; Settings and (QA-04) Help entries |
| Settings | `SettingsPanel` | pause → Settings, title → Settings | same, by focus; LB/RB switch tabs | QA-05: General / Gameplay / Controls tabs |
| Help (QA-04) | `CodexPanel` | pause → Help | same, by focus | every tutorial step and hint, the controls; skip/restart tutorial |
| Tutorial (QA-04) | `TutorialPanel` (HUD, left) | "Skip tutorial" link | Help page | see [TUTORIAL.md](TUTORIAL.md) |
| Area map (QA-05) | `AreaMap` overlay | Tab | L3 | see [QOL.md](QOL.md) |
| Death / respawn | death screen | click | A (focused button) | focus navigation; QA-05: "Resurrect at checkpoint" |
| New character / continue | title screen | click | focus (D-pad/stick + A) | class buttons preview on focus |

Before Day 17 the skills menu, quest log and pause had no gamepad button, the character sheet had no
attribute breakdown, tooltips were three separate implementations (inventory, stash, passive tree)
plus Godot's default `tooltip_text`, there were no settings at all and every element sat at a fixed
position in the 1600×900 layout.

## 2. Tooltip system
- **`Tooltips` autoload** (`scripts/ui/tooltip_layer.gd`, CanvasLayer 100): one panel for the whole
  game. `show_text(bbcode, at, avoid, owner)`, `hide_tip(owner)`, `attach(control, provider)`.
  Attached controls show their tooltip on mouse hover **and** on keyboard/gamepad focus. Placement:
  next to the cursor, beside a focused control, above bottom-of-screen elements (skill bar); always
  clamped on screen. Hidden when the owner is hidden or freed.
- **`TooltipText`** (`scripts/ui/tooltip_text.gd`): the only place tooltip text is written – items
  (`UIKit.item_bbcode`), skills, supports, passive nodes, attributes, stats. Panels never format
  tooltip text themselves.
- **Numbers come from the systems that use them.** Skill damage uses
  `DamageService.skill_damage_range`, which runs the same steps as `roll_skill_hit` (level scaling,
  weapon share, added damage, conversion, increased, more) with each roll at its minimum and maximum;
  a test rolls every class skill 60 times and checks that every non-crit hit lies inside the shown
  range. Attribute tooltips use `AttributeRules.derived`; stat tooltips list the `Stats` sources
  (class base, passive tree, attributes, each equipped item, increased %).
- `UIKit.tip(control, text_or_callable)` is the one-line way to attach a tooltip.

## 3. Character window (attribute overview)
`CharacterPanel`: name/level/class, experience, unspent passive points, then

| Section | Rows |
|---|---|
| Attributes | Strength, Dexterity, Intelligence, Vitality, Willpower – value plus a second line with what it grants now (`AttributeRules.describe`). Tooltip: value, sources, grants, per-point rule |
| Resources | Life, Mana, Life/Mana regeneration |
| Defence | Armour, Evasion, Block, shorter statuses |
| Resistances | Fire, Cold, Lightning, Chaos (cap 75 %, negative in red) |
| Offence | weapon damage, attacks per second, crit chance and multiplier, cast and movement speed, every non-zero increased-damage stat |

Every stat row has a tooltip with an explanation and its sources. Attributes are not spent directly:
they come from the class, passives and items (ATTRIBUTES_AND_PASSIVES.md); the sheet links to the
passive tree through the unspent-points row.

## 4. Settings
`Settings` autoload (`scripts/core/settings.gd`), stored in `user://settings.cfg` (ConfigFile,
section `settings`), applied at boot and on every change, saved immediately.

| Key | Default | Range | Applies to |
|---|---|---|---|
| `ui_scale` | 1.0 | 0.8–1.25 (0.05) | root `content_scale_factor` (in-game UI; the title screen suspends it) |
| `fx_quality` | 2 (High) | 0–2 | `Vfx.set_quality` (Day 16 tiers); env `FX_QUALITY` wins |
| `vol_master/music/sfx/ambience` | 1.0 / 0.7 / 1.0 / 0.8 | 0–1 (0.05) | bus volume (linear → dB), 0 mutes |
| `screen_shake` | 1.0 | 0–1 (0.25) | multiplier in `IsoCameraRig.add_shake` |
| `vibration` | 1.0 | 0–1 (0.25) | gamepad rumble scale (VS-04) |
| `tutorial_hints` (QA-04) | on | toggle | the tutorial card and hints for every character |
| `damage_numbers` (QA-05) | on | toggle | `DamageNumbers` (reaction names always show) |
| `loot_filter` (QA-05) | 0 | 0–2 | 0 all, 1 hide normal gear, 2 hide normal + magic gear on the ground |
| `always_show_labels` (QA-05) | off | toggle | every ground label visible |
| `auto_pickup` (QA-05) | on | toggle | shards and materials picked up when walked over |

QA-05: the panel has three tabs. **General** (the display/audio keys), **Gameplay**
(`Settings.GAMEPLAY_KEYS`, check buttons and the loot filter choice), **Controls** (key rebinding:
one row per `Settings.REBINDABLE` action with its keyboard/mouse key and, dimmed, its pad button).
Bindings are stored in the section `keys` of the same file (`key:<physical keycode>` /
`mouse:<button>`), applied to the InputMap at boot; every prompt relabels (`Settings.changed("keys")`).
"Reset to defaults" resets the open tab. The window centres itself in its parent.

`SettingsPanel` builds one row per key from `Settings.RANGES`/`LABELS` (slider, or a choice for the
effects tier) with a help tooltip; "Reset to defaults" and "Back". Reachable from the pause menu and
the title screen. Env `UI_SCALE` overrides the scale for test runs.

## 5. UI scaling and layout
The whole UI was laid out at absolute positions in a 1600×900 canvas. Scaling through
`content_scale_factor` shrinks or grows the visible canvas (1.25 → 1280×720, 0.8 → 2000×1125), and
ultrawide or 5:4 windows change its aspect. `UILayout` (`scripts/ui/ui_layout.gd`) keeps the design:
- `UILayout.pin(control, design_pos, anchor)` remembers the 1600×900 position;
- `relayout(root, view)` keeps each element's distance to its nearest edge (left/centre/right and
  top/middle/bottom by thirds, or an explicit anchor for labels whose text changes) and clamps it
  fully on screen;
- `GameUI` re-places everything when the visible canvas changes or a panel opens; the title screen
  does the same for its own elements.

Checked by test at 1600×900, 1280×720, 2000×1125, 2133×900 (21:9) and 1600×1280 (5:4): every HUD
element and panel on screen, orbs in their corners and never overlapping, design positions unchanged
at 1600×900. Screenshots at scale 1.0 and 1.25 in the smoke run.

## 6. Gamepad navigation
Two models, each where it fits:
- **Focus navigation** for button menus (title, class select, pause, settings, death): the first
  button gets focus when the menu opens, D-pad/left stick move focus, A presses, B/Start go back.
  Buttons in these menus are focusable (`UIKit.focusable`); buttons in in-game panels are not, so
  Space (dodge) can never press a hidden focused button.
- **Virtual cursor** (`GamepadCursor`) for the mouse-driven panels (inventory grid, passive tree,
  stash, smithy, skills): as soon as a gamepad is used while a panel is open, the left stick moves a
  drawn cursor that sends ordinary mouse events – A = left click, X = right click, right stick
  up/down = wheel, B closes the panels. Hover, tooltips, drag and click logic are therefore identical
  for mouse and gamepad. While the cursor is active the player ignores the sticks
  (`GamepadCursor.captured`); moving a real mouse hands control back.
- New gamepad buttons: Start = pause, D-pad up = character, D-pad down = skills, R3 = quest log
  (character moved from Start to D-pad up so Start can pause, as players expect).

### VS-04: controller support completed
- **Active device** (`InputDevice` autoload, `scripts/core/input_device.gd`): follows the last real
  input (a pad button or a stick past the deadzone → gamepad; a key, a click or a real mouse movement →
  keyboard/mouse; mouse jitter is ignored). `changed(pad)` fires on every switch.
- **Device-aware prompts:** every label is read from the input map for the active device, so prompts
  can never disagree with the bindings:
  - the interaction prompt: `[F] Talk to …` on keyboard, `(B) Talk to …` on the pad (square brackets
    for keys, round ones for pad buttons), relabelled while it is open;
  - the skill bar (`LMB RMB Q E R` ↔ `RT LT X Y RB`), the flask slots (`1 2` ↔ `D-pad ← →`), the skills
    panel's slot keys;
  - the help line (`I Inventory … Esc Menu` ↔ `Back Inventory … Start Menu`) and the passive point
    reminder;
  - the title screen's controls line.
- **Focus menus:** the dialogue and the waypoint menu are button lists, so on the pad they work by focus
  like the pause menu: the first button takes focus when the menu opens and again whenever a dialogue
  page rebuilds its buttons; D-pad/left stick move, A chooses, B closes (B is also "interact", so
  GameUI takes it first). Meanwhile the player ignores the pad (`GamepadCursor.menu_focus`: no movement,
  no dodge on A, no flask on the D-pad, no character sheet on D-pad ↑ at the end of the list). The
  virtual cursor stays for the grid and tree panels. With mouse and keyboard nothing changes.
- **A presses everywhere:** Godot's built-in `ui_accept` has no gamepad button (only Enter, Kp Enter,
  Space), so `InputDevice.ensure_pad_accept()` adds joypad A at start-up. Without it A could move focus
  but never press a focused button. This was found by the input driver's pad playthrough, not by the unit tests, which press buttons
  directly. A in play still dodges: in-game panels have no focusable buttons.
- **Rumble** (`InputDevice.rumble`, only on the pad, scaled by the new **Controller vibration** setting,
  0 turns it off):

  | Event | Weak / strong motor, duration |
  |---|---|
  | hit taken | by its share of max life: 0.2–1.0 / 0–1.0, 0.12–0.37 s; at most one per 0.12 s |
  | boss slam, leap or nova landing | 0.25–0.3 / 0.55–0.65, 0.3–0.35 s |
  | boss phase change | 0.4 / 0.7, 0.45 s |
  | boss defeated | 0.5 / 0.9, 0.9 s |
  | player death | 0.6 / 1.0, 0.7 s |
  | level-up | 0.35 / 0, 0.25 s |
- **A name without a keyboard:** "Random name" on the class screen rolls one from Ashmark's naming lists
  (24 first names × 12 family names, at most 20 characters).

## 7. Tests
`tests/integration/test_controller.gd` (VS-04): device switching and jitter, labels per device for
every action, prompt brackets, HUD/title relabelling, rumble on/off/scaled/throttled and hit strength,
dialogue focus on the pad (focus follows page changes, B closes, the cursor leaves the dialogue alone,
nothing changes on keyboard), the player ignoring the pad behind a menu, random names.
The input driver (`INPUT_TEST=1`) plays a pad section with synthetic joypad events: stick movement, RT
attack, B to talk to Captain Marr, A twice to open and accept Q1, B to leave, Start to pause and resume.

`tests/integration/test_ui_menus.gd`:
- skill damage range vs 60 rolls for every class skill; skill tooltip names, cost and damage lines;
- attribute/stat/passive/item tooltip content; the shared layer shows on focus, hides on focus loss,
  clamps at the screen corner;
- settings round trip through a temporary file, clamping, application to root scale, Vfx tier, bus
  volume and mute, screen shake;
- layout at five canvas sizes;
- reachability: each panel opens and closes from its action, every panel action and pause has a
  gamepad button, character sheet rows for all five attributes, pause → settings → back by focus,
  Back opens the inventory, the stick drives the cursor, B closes and returns the sticks.

The smoke run screenshots the character sheet with an attribute tooltip, a skill-bar tooltip and the
settings menu; the input driver clicks the inventory wherever the layout placed it.

Screens (rendered smoke run, interface scale 1.25 → 1280×720 canvas):

![Character sheet with an attribute tooltip](img/ui_character_scale125.jpg)
![Skill-bar tooltip above the bar](img/ui_skill_tooltip_scale125.jpg)
![Settings menu](img/ui_settings.jpg)

## 8. Not done / limits
- The skills panel and the inventory overlap when both are open (as before Day 17; supports are
  socketed through a menu, not by drag).
- No key rebinding, colour-blind or subtitle options (production backlog).
- ~~The character name field on the title screen needs a keyboard~~ – VS-04: "Random name".
- No key or button rebinding yet (production backlog); the labels already read the input map, so
  rebinding will relabel every prompt for free.
- The title screen ignores the interface scale (its layout is full-size art).

## 9. Icons (VS-05e)
Art direction and budgets: `documentation/art/STYLE_GUIDE.md` §6.
- `IconLibrary` (`scripts/ui/icon_library.gd`) resolves an icon for items, skills, supports and
  statuses: the resource's `icon` export (override) → `res://assets/ui/icons/<kind>/<id>.png` → null.
  Null means the old letter glyph is drawn, so new data never shows a blank tile.
- Item tiles (inventory, equipment, stash) are drawn by `IconLibrary.draw_item_tile`: dark cell, soft
  rarity wash from the bottom, the icon fitted by aspect, rarity edge, stack count bottom right.
- Item tooltips show the icon above the name (`[img height=56|72]`); skill-bar slots and the two
  flask slots draw icons; loot labels on the ground carry the icon left of the name (a billboard
  `Sprite3D` sharing the label's origin, both shifted with `offset`).
- Every control that draws icons uses `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`; icon imports generate
  mipmaps, so the 128–512 px sources stay clean at 34–64 px.
- Tests: `tests/unit/test_ui_art.gd` – every item base has an icon whose aspect matches its
  footprint, ≤ 512 px, ≤ 160 KB each and ≤ 4 MB total, mipmapped import; resolution order and
  fallback; tooltip header; palette source of truth.
