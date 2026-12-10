# DARK ASCENSION

An original isometric dark-fantasy action RPG built with **Godot 4.7 (Compatibility renderer)**.
All 3D models (6 playable classes, enemies, boss, environment kit) are generated procedurally by
**Blender Python scripts** and exported as glTF.

> Genre-inspired, but every name, model, text and UI element in this repository is original.

## Play
Open the folder in Godot 4.7 (desktop editor or the Godot Web Editor) and press Play.
`Main menu → New Character → pick a class → Begin`.

| Input | Action |
|---|---|
| WASD / arrows | move (camera-relative) |
| Mouse | aim |
| LMB / RMB / Q / E / R | skills 1–5 (hold to repeat) |
| Space | dodge roll (brief invulnerability) |
| 1 / 2 | life / mana flask |
| F | interact (portals, chests, shrines, loot) |
| Alt | show all loot labels |
| I / C / P / K / J | inventory / character / passive tree / skills & supports / quest log |
| Mouse wheel | zoom |
| Esc | close panels / pause menu |

Loop: Ashfall Camp (hub) → The Cursed Forest (quest "Into the Mist") → The Hollow Throne (boss).

## Classes
Warrior (sword & shield), Ranger (bow), Sorcerer (staff, elemental spells), Witch (wand & skull,
chaos + bone sentinels), Monk (fists, fast melee), Mercenary (crossbow & grenades).

## Repository layout
```
blender/      procedural model + animation generators (bpy)
assets/       exported GLBs (characters, enemies, environment)
data/         .tres game data (skills, supports, classes, enemies, items, affixes, passive tree, quests)
scripts/      game code (core, combat, abilities, ai, player, items, inventory, progression, world, ui)
scenes/       entry scenes (main menu, three areas)
tests/        unit tests + runtime smoke test
tools/        setup, asset build, data generator, test runner
docs/PLAN.md  production plan, status and next steps
```

## Toolchain
```
tools/setup_tools.sh      # downloads Godot 4.7.1 + installs bpy (Blender 5.3) into .tools/
tools/build_assets.sh     # regenerate every GLB from the Blender scripts
.tools/bvenv/bin/python tools/gen_data.py   # regenerate data/*.tres
tools/run_tests.sh        # unit tests
.tools/godot --headless --path . res://tests/smoke.tscn   # runtime smoke test
```
