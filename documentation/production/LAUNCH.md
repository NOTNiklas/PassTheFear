# Launch, startup and loading (QA-02)

What the player sees from double-clicking the game to standing in an area, and how scene changes are
covered. Goal: no engine-grey or black pops, no blank frames, no first-fight shader hitch.

| Piece | Path |
|---|---|
| Boot splash (main scene) | `scenes/boot/boot.tscn`, `scripts/boot/boot_splash.gd` (`BootSplash`) |
| Crest (drawn in code) | `scripts/boot/covenant_crest.gd` (`CovenantCrest`) |
| Loading screen | `scripts/boot/loading_screen.gd` (`LoadingScreen`) |
| Tips | `scripts/boot/loading_tips.gd` (`LoadingTips.TIPS`) |
| Scene changes | `scripts/core/scene_router.gd` (`SceneRouter.go_to`, `go_to_area`, `load_scene`) |
| Music fade | `scripts/fx/music_director.gd` (`Music.fade_out`, `fade_in`, `duck`) |
| Loading art | `assets/ui/loading/<area>.jpg` (rendered with `tools/preview/loading_art.gd`) |
| Window icon | `assets/ui/brand/icon.png` (`application/config/icon`), crest master `crest_1024.png` |
| Review stills | `tools/preview/launch_shots.gd` (+ `MODE=icon` re-renders the icon) |
| Tests | `tests/integration/test_launch_flow.gd` |

## 1. Start-up sequence

1. **Engine start.** `application/boot_splash/show_image=false` and `bg_color` = the card's backdrop
   (`#080608`), so Godot's own splash is the same dark colour as what follows: no grey flash, no logo
   pop. Window title = `config/name` ("Ashen Covenant"), icon = the crest.
2. **Studio card** (`BootSplash`, `application/run/main_scene`). Timeline:
   0.35 s dark → 1.0 s fade in → 1.9 s hold → 0.75 s fade out (≈ 4 s). Content: the Ashen Covenant crest
   (oath ring with seven notches, down-pointing blade, ember flame; original mark), the wordmark in the
   display face with letter spacing and an ember glow, a bronze rule, "Made with Godot Engine" at the
   bottom, a warm radial glow and drifting embers.
3. **Skip.** Any key, mouse button or pad button jumps straight to a 0.3 s fade-out.
4. **Behind the card** (in parallel):
   - the main menu loads on a loader thread (`ResourceLoader.load_threaded_request`);
   - **shader warm-up:** a hidden camera, a shadowed sun and one of every common combat effect are drawn
     under the card's opaque backdrop: all four telegraph shapes, a lit mesh, and the pooled `Vfx` kinds
     (flash, ring, sparks, arc, beam, streak, pillar, lightning, ground decal). The card cannot leave
     before the rig has been drawn `WARM_FRAMES` (6) frames, so the first fight does not stall on
     shader compilation. The rig is freed afterwards.
5. **Hand-off.** `SceneRouter.go_to(main menu)` cross-fades from a still of the faded card to the main
   menu's live 3D title scene (unchanged).

## 2. Scene changes (`SceneRouter`)

`go_to(path)` picks the cover by destination; `go_to_area(id, spawn)` is unchanged for callers
(saves, sets `GameState`, emits `EventBus.area_entered` when the area is in).

**Into an area – loading screen**
1. Music and ambience fade out (`Music.fade_out`, an Amplify effect on the Music/Ambience buses, so the
   volume settings and the director's own crossfades are untouched).
2. The loading screen fades in over the live outgoing scene (0.35 s; no black in between).
3. The area loads threaded; the bar's target is the loader's real progress (0–85 %).
4. The scene is swapped under the screen (90 %) and renders `SETTLE_FRAMES` (4) frames there, so its
   shaders compile and its first frame is complete before anyone sees it (100 %).
5. The screen stays at least 1.2 s (no flicker on fast loads) and until the eased bar is full, then
   fades out over 0.55 s while music fades back in (1.4 s).

**Anything else (main menu, boot) – cross-fade:** a still of the last frame covers the screen, the
scene swaps under it, renders 4 frames, then the still fades out over 0.7 s. Headless runs (tests) have
no frame to read back and use a short black fade instead; the minimum loading time is 0 there.

`busy` is true only while the change is in flight (as before), so portals cannot double-fire.
`last_transition` records the cover used ("loading" / "crossfade").

## 3. Loading screen

Full-bleed region still of the target area (slow 5 % push-in over 14 s), a bottom gradient and vignette,
the area name (display face, 64 px), the region and area level ("Region II · The Bloodwood · Area
level 8"), a rotating tip (every 6.5 s, cross-faded, never the same twice in a row) and a thin ember
progress bar with a glowing head and a percentage. Clicks are swallowed while it is up.

Tips live in `LoadingTips.TIPS`; keep them true to the game and ≤ 140 characters (the test checks).

**Loading art.** One JPG per area in `assets/ui/loading/`; an area without one falls back to its region
hub's, then to the dark backdrop. Re-render after an area changes:

```bash
AREA=glade VIEW="11,8.5,11>-5,0,-5" OUT=assets/ui/loading xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . res://tools/preview/loading_art.tscn
```

## 4. Tests and review

- `tests/integration/test_launch_flow.gd`: main scene and icon, boot warm-up kinds, key skip and
  `finished`, warm frames, loading screen text/art/progress/tips, threaded `load_scene`, music fade.
- The smoke, input and region drivers load the main menu or areas directly and are unaffected by the
  new main scene (`tests/smoke.tscn` is run explicitly).
- Stills: `OUT=/tmp/launch xvfb-run … res://tools/preview/launch_shots.tscn` writes `boot_card`,
  `boot_handoff`, `menu`, `loading_<area>` and `arrived_<area>`.

## 5. Notes

- The version label in the main menu is not touched by this package (the menu is only faded into).
- The main menu still calls `Settings.suspend_ui_scale(true)`; the boot card does the same so both keep
  their full-size layout.
