# Playable builds

Rule (user request, 2026-12-14): after every large batch of work the game must be playable, and the
Windows build in the repository root is refreshed.

| Artefact | Preset (`export_presets.cfg`) | Notes |
|---|---|---|
| `AshenCovenant.exe` (repo root) | `Windows Desktop` | pck embedded, one file, tracked by Git LFS (`.gitattributes`) |
| `build/linux/AshenCovenant.x86_64` + `.pck` | `Linux` | local verification only (`build/` is gitignored) |
| `build/web/` | `Web` | local only |

All presets exclude `tests/*, tools/*, build/*`; text resources stay text
(`export/convert_text_resources_to_binary=false`, R-34).

## Only the newest build (user rule, 2026-12-14)
The tree holds exactly one `AshenCovenant.exe`: the newest. Each refresh overwrites it in place; old
builds are never kept beside it (no versioned file names, no build folders in git). Refresh only after a
large batch, because every pushed version is a new ~290 MB Git LFS object (runtime 109 MB + pck about
180 MB, of which 145 MB are already-compressed textures). Whether GitHub frees the storage of
superseded LFS objects could not be checked from the build session (docs.github.com unreachable); a
GitHub Release with a replaced asset would avoid the question, but this session may not create
releases.

## Version numbers (user rule, 2026-12-17)
Every pushed batch carries a version: `0.100010`, then `0.100011`, `0.100012`, … until the full release
v1.0. The number lives in `project.godot` (`application/config/version`), is read by `GameVersion` and
shown bottom-right in the main menu (`Ashen Covenant v0.100010`). The lead runs `tools/bump_version.sh`
once before each push; the commit subject starts with the version, and the DEVELOPMENT_LOG entry and the
history table below name it.

## Refresh procedure
1. `tools/run_tests.sh`, smoke test and `INPUT_TEST=1` smoke test all green.
2. `.tools/godot --headless --path . --export-release "Windows Desktop" AshenCovenant.exe`
   (export templates for 4.7.1 in `~/.local/share/godot/export_templates/4.7.1.stable/`).
3. pck probe on the exported file: `.tools/godot --headless --main-pack AshenCovenant.exe -s <probe>`
   — classes, skills, tags and boss loot resolve, JSON data files present.
4. Optional rendered check: export `Linux`, run under `xvfb-run`, drive the menu with `xdotool`
   (title screen → New Character → Begin → move/skills/inventory/pause).
5. Commit (LFS stores the exe) and push.

## History
| Date | Batch | Checks |
|---|---|---|
| 2026-12-14 | Playable build pass: live 3D title scene, menu previews the saved/core class, Windows + Linux presets, root EXE | suite 304/304, smoke 0, input 0, pck probe OK, rendered Linux run OK |
| 2026-12-14 | FP-09d/e: Bloodwood enemies (Meshy), Thornwatch, Bleeding Glade, east road | suite 312/312, smoke 0, input 0, pck probe + Region II probe (scenes, NPC, 3 Meshy models with clips) OK |
| 2026-12-17 | v0.100010 versioning + Gnarlmaw data; v0.100011 FP-09f Rotmire, Hollow Root (code push, EXE not refreshed) | suite 319/319, smoke 0, input 0 |
| 2026-12-18 | v0.100012: FP-09g Thornheart + Mother of the Thornheart, QA-04 tutorial, QA-05 QoL (ux agent) – EXE refreshed | suite 338/338, smoke 0, input 0, pck probe OK (Thornheart scenes, Meshy boss + hero prop, tutorial data, version 0.100012) |
| 2026-12-18 | v0.100013: QA-02 boot card + loading screens + fades, QA-03 shader telegraphs (polish agent), loading art for Rotmire/Hollow Root/Thornheart – EXE refreshed | suite 349/349, smoke 0, input 0, pck probe OK (boot scene, telegraph shader, loading art, version 0.100013) |
| 2026-12-18 | v0.100014: FP-09h quests Q5–Q9, S2, uniques (code push, EXE not refreshed) | suite green, smoke 0 |
| 2026-12-18 | v0.100015: Region II complete (loop driver), systems gaps, Region III FP-10a/b – EXE refreshed | suite 370/370, smoke 0, input 0, REGION=2 loop 0, pck probe OK |
| 2026-12-18 | v0.100016: Region III Saltmere/Causeway/Coral Quarter (FP-10c/d/e), Region II driver kit and respawn route – EXE refreshed | suite 378/378, smoke 0, input 0, REGION=2 loop 0 (5 classes), pck probe OK |
| 2026-12-18 | v0.100017: Region III content complete (Tide Archive, Pearl Vaults, Corallith, Crown Sanctum, Drowned Emperor, Q10–Q14, S3, uniques), life-bar and tint fixes – EXE refreshed | suite 401/401, smoke 0, input 0, pck probe OK |
| 2026-12-19 | v0.100018: Region III complete (REGION=3 loop, quest-xp cut), Region IV groundwork (hazards, enemies, Waste kit) – EXE refreshed | suite 414/414, smoke 0, REGION=3 loop 0 (5 classes), pck probe OK |
| 2026-12-25 | v0.100019: Region IV complete (quests Q15–Q19, S4, REGION=4 loop), Region V areas, Region VI groundwork – EXE refreshed | suite 485/485, smoke 0, REGION=4 loop 0 (5 classes), pck probe OK |
| 2026-12-25 | v0.100020: Region V and VI complete (quests, uniques, REGION=5/6 loops), Rift areas and bosses – EXE refreshed | suite 520/520, smoke 0, REGION=6 loop 0 (warden, warrior, runeknight), pck probe OK |
