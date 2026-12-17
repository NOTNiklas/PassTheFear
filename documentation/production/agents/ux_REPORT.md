# QA-04 Tutorial + QA-05 Quality of life (agent `ux`, 2026-12-17)

### Work steps
1. Audit (grep): input actions, EventBus signals, player actions (dodge, flasks, skill slots), loot
   (`WorldItem`, Alt labels, no gold, shards = currency), compare tooltips (existed), radar (existed),
   respec confirm (existed, double press), screen-shake setting (existed), no town-portal skill.
2. Tutorial content as data (`data/tutorial/tutorial.tres`, `TutorialData`): 10 steps, 13 hints.
3. `Tutorial` logic: events from EventBus (+ new `player_action`, `inventory_full`) and polled states;
   steps complete in any order; area and condition gates; hints once per character.
4. Save: `world.tutorial` (done/seen/skipped), sanitized in `GameState.load_dict`; legacy saves skip
   unless fresh. No schema bump.
5. `TutorialPanel` card + hint toast (UIKit style, ember accent, pips, glyph chips per device);
   `CodexPanel` Help page in the pause menu (all entries, controls, skip/restart).
6. QoL: Settings bools/ints + key rebinding (`[keys]` section), tabbed `SettingsPanel`; ground labels
   (hover highlight, compare tooltip, click pickup, bigger), loot filter, auto-pickup; `Inventory.sort`
   + Sort buttons; radar markers + `AreaMap` (Tab / L3); damage-number toggle; `ConfirmDialog` for
   selling/salvaging rare+; death screen "Resurrect at checkpoint"; smithy panel grows with its content.
7. Tests (`test_tutorial.gd` 7, `test_qol.gd` 8), stills (`tools/preview/ux_shots.tscn`), iterations on
   the stills (area map sizing and label overlap, dialog sizing, settings height/centring, tooltip
   placement beside the hovered label, label over beam, Help list compaction).

### DEVELOPMENT REPORT
- **Implemented:** QA-04 tutorial (guided steps, contextual hints, skip on the card / Help page / setting,
  per-character state in the save, Help page with every entry and the controls). QA-05: key rebinding
  (persisted), Gameplay settings (tutorial, damage numbers, loot filter, always-show labels,
  auto-pickup), ground-label hover + compare tooltip + click-to-pickup, loot filter tiers, auto-pickup of
  shards/materials, inventory and stash sort, minimap markers for waypoints/people/services/named exits,
  full-screen area map, confirm dialogs, resurrect at checkpoint.
- **Changed / new files:** new `scripts/ui/tutorial/{tutorial_data,tutorial,tutorial_panel,codex_panel}.gd`,
  `data/tutorial/tutorial.tres`, `scripts/ui/{area_map,confirm_dialog}.gd`, `tools/preview/ux_shots.*`,
  `tests/integration/{test_tutorial,test_qol}.gd`, `documentation/gameplay/{TUTORIAL,QOL}.md`.
  Changed (mine): `game_ui.gd`, `hud.gd`, `settings_panel.gd`, `inventory_panel.gd`, `service_panel.gd`,
  `radar.gd`, `settings.gd`, `UI_AND_MENUS.md`, `SAVE_SYSTEM.md`.
  **Outside my row (small, named):** `project.godot` (+ input action `area_map`: Tab / pad L3),
  `scripts/core/event_bus.gd` (+2 signals), `scripts/core/game_state.gd` (tutorial state in
  new_character/load_dict), `scripts/player/player.gd` (3 `player_action` emits),
  `scripts/world/world_item.gd` (labels, filter, auto-pickup, hit test), `scripts/world/damage_numbers.gd`
  (toggle), `scripts/world/area_base.gd` (+`respawn_at_checkpoint`, `checkpoint_spawn`),
  `scripts/inventory/inventory.gd` (+`sort`).
- **Successful tests:** full suite 327 passed / 0 failed; `INPUT_TEST=1` smoke: 0 failures.
- **Failed tests (fixed):** hint test with two live Tutorial nodes (tests now free them at once);
  bool settings were not coerced (`_clamp` returned raw values for keys without a range).
- **Fixed bugs:** smithy material line overlapped the salvage button when an item with several affixes
  was selected (panel now grows); death screen always said "Ashfall Camp" (now the region's hub).
- **Open problems:** pad players cannot rebind (by design); `test_skill_variants::flame_rift` failed once
  in a full run (timing, passes alone, untouched by this work). `tools/preview/ui_gallery.gd`'s
  `10_hud` shot will now show the tutorial card (fresh character).
- **Technical risks:** label hit-testing uses `Camera3D.unproject_position` vs the viewport mouse
  position; checked at UI scale 1.0 only.
- **Architecture changes:** `EventBus.player_action(action)` and `EventBus.inventory_full`;
  `Settings` handles bools and key bindings; `Radar.marker` shared by both maps.
- **Performance:** label hover scans the `world_item` group once per frame (a few dozen projections);
  area map records a breadcrumb every 2 m (cap 4000).
- **Meshy credits:** 0.
- **Next day block:** lead merge; then optional: tutorial voice/sfx sting, pad rebinding.
- **Acceptance status:** COMPLETED (QA-04, QA-05).
