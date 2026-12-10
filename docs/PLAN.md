# DARK ASCENSION – Production Plan & Status

Source: `DARK_ASCENSION_Godot_Webeditor_Blender_Claude_Code.docx` (GDD + Claude Code spec).
This file is the single source of truth for "what is done / what is next".
**Next session: read this file first, then continue at the first unchecked item of the
current phase.**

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

Legend: `[x]` done & verified headless, `[~]` done but only partially verified, `[ ]` open.

### Phase 0 – Setup
- [ ] New project.godot (Compatibility, 3D, InputMap, autoloads)
- [ ] Toolchain scripts (setup / build assets / tests)
- [ ] Blender lib: humanoid generator (skin-modifier body, procedural weights, rig)
- [ ] Blender lib: PBR material helper with generated textures
- [ ] Blender lib: procedural animation library (idle, run, dodge, attack variants, cast, hit, death)
- [ ] GLB import validation scene

### Phase 1 – Combat prototype
- [ ] IsoCameraRig (follow, zoom, occlusion fade)
- [ ] Player controller (CharacterBody3D, WASD, mouse aim, dodge roll + i-frames)
- [ ] Combatant + StatBlock + DamageService (central formula, tested)
- [ ] Status effects (burn, chill/freeze, shock, poison, bleed, stun) on a central tick
- [ ] AbilityRunner + SkillDefinition resources (cost, cooldown, tags)
- [ ] Enemy AI (NavigationAgent3D, state machine: idle/chase/windup/attack/recover/stagger/dead)

### Phase 2 – Vertical slice (6 classes)
- [ ] 6 class models (Warrior, Ranger, Sorcerer, Witch, Monk, Mercenary) – GLB with rig + anims
- [ ] Class definitions + starting skills (4 per class)
- [ ] Enemy models: Skeleton, Ghoul, Cultist caster, Hollow King boss
- [ ] Environment kit: floor, walls, pillars, rocks, dead trees, props, chest
- [ ] Hub camp + Cursed Forest area + boss arena
- [ ] Boss "The Hollow King" with 3 phases and telegraphs
- [ ] HUD: life/mana orbs, skill bar with cooldowns, boss bar, damage numbers, XP bar
- [ ] Main menu + class selection with 3D preview

### Phase 3 – RPG core
- [ ] XP curve + level up + attributes
- [ ] ItemDefinition / ItemInstance / affixes / LootGenerator (seeded)
- [ ] Grid inventory + equipment slots + tooltips + drag & drop
- [ ] Save/Load (versioned JSON in user://)

### Phase 4 – Build depth
- [ ] Support modifiers (tag compatible)
- [ ] Passive tree graph data + UI (path validation, respec)

### Phase 5+ – Content / Endgame / Polish
- [ ] Further biomes (Forgotten Desert, Fallen Kingdom, Ashen Depths)
- [ ] Quests (QuestManager + quest log)
- [ ] Area modifiers / boss runs
- [ ] Audio (procedural SFX), settings menu, controller UI navigation
- [ ] Web export test

## Session log
- 2026-12-10: Session 1 started. Repo wiped, plan created.
