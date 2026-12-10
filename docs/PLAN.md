# DARK ASCENSION – Production Plan & Status

Source: `DARK_ASCENSION_Godot_Webeditor_Blender_Claude_Code.docx` (GDD + Claude Code spec).
> **Superseded (2026-12-10):** the project now follows the ASHEN COVENANT Master Plan.
> The single source of truth for "what is done / what is next" is
> `documentation/production/MASTER_TASK_LIST.md`; the work history is in
> `documentation/production/DEVELOPMENT_LOG.md`. This file is kept as the prototype record.

Original isometric dark-fantasy ARPG (genre-inspired; no names, assets, texts or UI
from any existing game).

## Decisions (fixed at project start, 2026-12-10)

| Topic | Decision |
|---|---|
| Engine | Godot **4.7.1** stable, GDScript 2.0 |
| Renderer | **Compatibility** (GL) – required by the Godot Web Editor and web export |
| 3D source | **Blender 5.3** via Python scripts (`blender/`), run headless with the `bpy` module |
| Exchange format | glTF 2.0 binary (`.glb`) in `assets/` |
| Language | English everywhere (UI, code, docs) |
| Old repo content | Old 2D "Project Eclipse" fully replaced (still in git history) |
| Controls | WASD camera-relative movement + mouse aim (see README) |

## Toolchain (re-create in a fresh container)

`tools/setup_tools.sh` downloads Godot 4.7.1 (linux) and installs `bpy` into a venv.
- `tools/build_assets.sh` – runs all Blender scripts → GLBs in `assets/`
- `tools/run_tests.sh` – imports project headless and runs `tests/run_tests.gd`

## Phases

Legend: `[x]` done & verified (tests / headless smoke run / rendered screenshots),
`[~]` done but only partially verified, `[ ]` open.

### Phase 0 – Setup
- [x] New project.godot (Compatibility, 3D, InputMap, autoloads)
- [x] Toolchain scripts (setup / build assets / tests / smoke)
- [x] Blender lib: humanoid generator (skin-modifier body, procedural weights, rig) – `blender/lib/da_humanoid.py`
- [x] Blender lib: PBR material helper with generated textures – `blender/lib/da_core.py`
- [x] Blender lib: procedural animation library (idle, run, dodge, attack variants, cast, hit, death) – `da_anim.py`
- [x] GLB import validation – covered by `tests/smoke.tscn` (loads every class/enemy model in play)

### Phase 1 – Combat prototype
- [x] IsoCameraRig (follow, zoom, occlusion fade) – `scripts/player/iso_camera_rig.gd`
- [x] Player controller (WASD, mouse aim, dodge + i-frames, flasks, input buffer, hold-to-repeat) –
      verified with synthetic keyboard/mouse events (`INPUT_TEST=1`, 22 checks); game *feel* still
      needs a human play session
- [x] Combatant + Stats + DamageService (central formula, unit-tested)
- [x] Status effects (burn, chill/freeze, shock, poison, bleed, stun) on StatusService 10 Hz tick
- [x] AbilityRunner + SkillExecutor (melee_arc, projectile, nova, ground_target, chain, dash, leap_slam,
      summon, buff) + SkillDefinition resources
- [x] Enemy AI (NavigationAgent3D + runtime navmesh, idle/chase/windup/recover/stagger/dead, telegraphs,
      magic/rare packs, aggro sharing, kiting casters/archers) – `scripts/ai/enemy.gd`

### Phase 2 – Vertical slice (6 classes)
- [x] 6 class models (Warrior, Ranger, Sorcerer, Witch, Monk, Mercenary) – GLB with rig + 8 anims
- [x] Class definitions + 5 starting skills each
- [x] Enemy models: Skeleton, Ghoul, Cultist caster, Hollow King boss
- [x] Environment kit: 22 GLBs (floors, walls, pillars, rocks, trees, props, chest, arch, throne)
- [x] Hub camp + Cursed Forest + Hollow Throne (`scripts/world/*.gd`, scenes in `scenes/world/`)
- [x] Boss "The Hollow King": 3 phases (cleave/slam → rifts + summons + cracks → faster combos)
- [x] HUD: orbs, skill bar with cooldowns, flasks, XP bar, boss bar, damage numbers, radar, quest tracker
- [x] Main menu + class selection with rotating 3D preview + continue

### Phase 3 – RPG core
- [x] XP curve + level up + attributes
- [x] ItemBase / ItemInstance / affixes / LootGenerator (seeded) / 3 currency shards
- [x] Grid inventory + equipment + tooltips + click-to-move (pick up / place), discard, currency use
- [x] Save/Load (versioned JSON, tmp+rename), autosave on area change and at shrines

### Phase 4 – Build depth
- [x] Support gems (tag compatible, 2 per skill) + skills panel (K) with socketing and key swapping
- [x] Passive tree data (6 class starts, hub ring, notables, 3 keystones) + UI (pan/zoom, allocate, refund)

### Phase 5+ – Content / Endgame / Polish  ← NEXT
- [ ] **Human play-test**: tune dodge distance, attack timing, camera distance, enemy density
- [~] Balance pass 1 (`BALANCE=1` probe, 20 s per class in the forest): forest level 3→2, throne 6→5,
      undead chaos res 50→15, witch base life 58→66, chaos bolt 6–11. Result: 19–40 dps, 9–17 kills,
      no deaths except witch (stand-still bot). Next: XP curve vs. area levels, boss HP at level ~5
- [x] Enemy health bar fill alignment (bar root now copies the camera basis; fill left-aligned)
- [x] Checked "crossbow sideways" and "dark skulls": measured in the GLB the crossbow aims forward
      (the front preview shows the prod end-on); the brown "skulls" are the rusted helmets – no change
- [ ] Stash in the hub; vendor (sell for shards); skill unlocks by level (field exists: `unlock_level`)
- [ ] Settings menu (volume, fullscreen, camera distance), controller UI navigation
- [ ] Further biomes (Forgotten Desert, Fallen Kingdom, Ashen Depths) – reuse AreaBase helpers
- [ ] Area modifiers / boss re-runs ("endgame" loop)
- [ ] Web export test (Compatibility renderer is already set; add export preset, check thread/audio)
- [ ] Music / ambience (SFX are synthesized in `scripts/core/sfx.gd`)

## How to verify (commands)
```
tools/setup_tools.sh          # once per fresh container
tools/run_tests.sh            # unit tests (21) – must print "RESULT: 21 passed, 0 failed"
.tools/godot --headless --path . res://tests/smoke.tscn          # runtime smoke, "SMOKE RESULT: 0 failures"
SMOKE_SHOTS=/some/dir xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . res://tests/smoke.tscn   # + screenshots
BALANCE=1 .tools/godot --headless --path . res://tests/smoke.tscn   # balance probe (prints "BAL ..." lines)
INPUT_TEST=1 xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . res://tests/smoke.tscn   # synthetic input, "INPUT RESULT: 0 failures"
```
Gotcha: Godot 4.7 treats "type inferred from Variant" as an error – never use `:=` with
dictionary lookups, `min()/max()/clamp()` (use `minf/maxf/clampf`) or untyped array items.

## Architecture map
- Autoloads: `EventBus`, `DB` (loads `data/**/*.tres`), `GameState`, `StatusService`, `SaveManager`,
  `QuestManager`, `SceneRouter`, `Sfx`
- Data: `tools/gen_data.py` bootstraps every `.tres` in `data/` (re-run after editing it; only the
  changed files show up in git)
- Actors: `Player` (scripts/player), `Enemy` / `BossHollowKing` (scripts/ai) – all built in code;
  each has a `Combatant` child, a `CharacterVisual` (GLB + AnimationPlayer) and `body_radius`
- Groups: `player`, `player_team` (player + minions), `enemy`, `boss`, `minion`, `interactable`,
  `occluder`, `camera_rig`
- Areas: `AreaBase` (lighting, fog, navmesh bake, spawn helpers `prop/wall_line/pack/chest/portal/shrine`)
- UI: `GameUI` (CanvasLayer) owns `HUD`, `InventoryPanel`, `CharacterPanel`, `PassiveTreeUI`,
  `SkillsPanel`, quest log, pause and death screens; fixed 1600×900 layout (canvas_items stretch)

## Session log
- 2026-12-10, session 1: repo wiped; plan; Blender pipeline (6 classes, 4 enemies, 22 env GLBs);
  Godot core systems + 21 unit tests; full gameplay layer (player, skills, AI, boss, 3 areas, UI);
  headless + rendered smoke test across all classes passes with 0 failures; synthetic-input test
  (menu → class select → move/dodge/skills/flask/panels/pause/shrine save) passes 22/22.
- 2026-12-10, session 1 (cont.): recurring scheduled task "DARK ASCENSION: continue plan" (every 3 h)
  resumes this session; health bars fixed; balance pass 1 with new probe.
