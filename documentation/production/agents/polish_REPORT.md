# Polish report – QA-02 launch/startup sequence, QA-03 ground attack telegraphs

Branch `worktree-agent-aeec6e6c905ea13d4`. Docs: `documentation/production/LAUNCH.md`,
`documentation/art/TELEGRAPHS.md`.

## Work steps
1. Survey: one `Telegraph` class (`scripts/combat/telegraph.gd`, two ImmediateMesh layers + StandardMaterial)
   used by `enemy.gd`, `boss.gd`, `knight_brain.gd` (ravager leap reuses it); `SceneRouter.go_to` = 0.25 s
   black fade + `change_scene_to_file`; main scene = main menu; no window icon.
2. QA-03: `shaders/fx/telegraph.gdshader` – SDF quad (circle, ring, cone, rect/line), fwidth AA, dark
   contrast stroke, cut-off outer glow, tinted under-fill, sweep fill + bright leading front, pulsing rim
   (faster near impact), coloured impact flash; FX tier via `detail`. `Telegraph` rewritten on it with the
   same `spawn(...)` signature, `resolved` signal, timing, `contains`/`targets_inside`; new: `ring`,
   `rect` alias, `damage_type`, `ally`, `progress()`, `cancel()`, `color_for()`, palette. Legacy `color`
   still works (backward compatible for FP-09g volley/blight-pool calls).
3. Migrated callers: enemies → `def.damage_type` (+ `ally` for minions), bosses → `def.damage_type`,
   Volatile death explosion → `death_explosion_type`, knight/ravager charge → `damage_type`/`ally`;
   `_cancel_telegraph` uses `cancel()`; removed `Enemy._tele_color`.
4. Review stills on bright (fields) and dark (mines, glade) ground (`tools/preview/telegraph_gallery.gd`);
   iterated: lower fill opacity, glow cut before the quad edge, chevrons point forward, coloured flash.
5. QA-02: boot splash (`scenes/boot/boot.tscn`, `BootSplash`) as `run/main_scene`; crest drawn in code
   (`CovenantCrest`), wordmark, "Made with Godot Engine", embers; any key/click/pad skip; shader warm-up
   rig (telegraph shapes, lit mesh, all pooled Vfx kinds) under the card, ≥ 6 frames; menu loaded
   threaded; engine boot splash set to the same dark colour without image; window icon
   `assets/ui/brand/icon.png` (`config/icon`).
6. `SceneRouter`: area changes show `LoadingScreen` over the outgoing scene (no black), threaded load with
   real progress, scene swapped under the screen and drawn 4 frames, min 1.2 s, fade out; other changes
   cross-fade from a still of the last frame. `Music.fade_out/fade_in` via an Amplify effect on the
   Music/Ambience buses. Loading art for all 10 areas (`tools/preview/loading_art.gd`), 18 tips.
7. Tests, docs, stills (`tools/preview/launch_shots.gd`).

## DEVELOPMENT REPORT
- **Date:** 2026-12-18
- **Day block:** Quality pass – QA-02, QA-03
- **Implemented systems:** shader ground telegraphs; boot splash with shader warm-up; loading screen with
  threaded progress and tips; cross-fade scene changes; music/ambience scene fade; window icon
- **New files:** `shaders/fx/telegraph.gdshader`; `scripts/boot/{boot_splash,covenant_crest,loading_screen,loading_tips}.gd`;
  `scenes/boot/boot.tscn`; `assets/ui/brand/{icon,crest_1024}.png`; `assets/ui/loading/*.jpg` (10);
  `tools/preview/{telegraph_gallery,loading_art,launch_shots}.{gd,tscn}`; `tests/unit/test_telegraph.gd`,
  `tests/integration/test_launch_flow.gd`; `documentation/production/LAUNCH.md`, `documentation/art/TELEGRAPHS.md`,
  stills in `documentation/art/img/telegraphs_*.jpg`, `documentation/production/img/launch_*.jpg`
- **Changed files:** `scripts/combat/telegraph.gd`, `scripts/core/scene_router.gd`, `scripts/fx/music_director.gd`,
  `scripts/ai/{enemy,boss}.gd`, `scripts/ai/brains/knight_brain.gd`, `project.godot` (main scene, icon,
  boot_splash colour/image – version untouched)
- **Successful tests:** full suite 323/323 (+ 11 new checks files: test_telegraph 6, test_launch_flow 5);
  smoke 0 failures; input driver 0 failures
- **Failed tests:** none
- **Fixed bugs:** hand-off still showed a faint ghost of the card (read-back lagged a frame) – card hidden
  and 2 frames drawn before the hand-off
- **Open problems:** FP-09g boss patterns (volley, blight pools) were not on any branch visible to this
  worktree; they keep working through the legacy `color` parameter but should pass
  `"damage_type": def.damage_type` to join the palette. No `GameVersion` exists on this base, so the menu
  version label was not touched. Loading art for throne/crucible shows the arena edge against the void.
- **Technical risks:** low; `SceneRouter.go_to` now awaits a threaded load (drivers waiting on
  `EventBus.area_entered` are unaffected; smoke/input pass). Shared-owner files touched: `shaders/fx/` (new
  folder under lead's `shaders/`), `scripts/ai/*` telegraph params, `assets/ui/{brand,loading}/` (new).
- **Architecture changes:** new `scripts/boot/` module; SceneRouter owns loading screen and cross-fade covers
- **Performance:** one quad + one ShaderMaterial per telegraph (previously two ImmediateMeshes); quad =
  shape bounds + 0.4 m
- **Next day block:** lead merge; optional per-boss telegraph accents, re-render loading art when areas change
- **Acceptance status:** READY FOR REVIEW
