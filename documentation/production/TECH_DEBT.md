# Technical Debt and Bug Priorities (Day 20 spike close)

Collected from the DEVELOPMENT_LOG reports of Days 1–19, the RISK_REGISTER and the Day 20 review.
Each row has an effort estimate (S < ½ day, M ≈ 1 day, L > 1 day), the risk of leaving it, and the
proposed slot. Priorities: **P0** blocks the vertical slice, **P1** fix in the vertical slice, **P2** before
production content, **P3** nice to have.

## 1. Bugs and defects

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| B-01 | The rendered input driver run under Xvfb did not finish within 20 min. Headless passes 22/22 (see SPIKE_CLOSE.md §2). | Day 19/20 | P2 | S | VS (test infra) |
| B-02 | Intermittent engine error "slot >= slot_max" in the projectile hit callback (R-32) | Day 18 | P2 | S | VS |
| B-03 | "ObjectDB instances leaked" and "resources still in use" at test-runner exit (R-21). Shutdown only, no growth in play (memory cycles, SPIKE_CLOSE.md §4). | Day 2 | P3 | M | production |
| B-04 | Skills panel overlaps the inventory when both are open | Day 17 | P2 | S | RESOLVED at VS acceptance: the skills panel and the inventory, character sheet or quest log close each other (test_ui_menus) |
| B-05 | "Save & quit" leaves even when the save failed | Day 18 | P1 | S | RESOLVED at VS acceptance: a failed save keeps the player in the game with a "Could not save" dialog (Stay / Leave without saving) (test_ui_menus) |
| B-06 | Selected item not highlighted in the inventory grid during crafting | Day 14 | P3 | S | RESOLVED at VS acceptance: ember outline with corner brackets on the smithy's item (test_ui_menus) |
| B-07 | Godot 4.7.1 export: converting text resources to binary empties every `PackedStringArray` read from our `.tres` data (class starting skills and items, tags, boss guaranteed items). The web build started with an empty skill bar and no flasks. Worked around with `[editor] export/convert_text_resources_to_binary=false` in `project.godot`. Remove the setting once an engine update fixes it, and check with the pck probe (SPIKE_CLOSE.md §6). | Day 20 | P1 (workaround in place) | S | each engine update |
| B-08 | The web build has no system font fallback. Symbols outside the default font (♥ ♦ ✔ ◆ ✕, box-drawing lines) drew as empty boxes. Replaced with ASCII and em dashes on Day 20. New UI text must stay inside the font, or the game must ship its own font with wide coverage. | Day 20 | P2 | S | RESOLVED in VS-05: the game ships Grenze / Alegreya Sans with Noto fallbacks (art agent, merged) |

Fixed on Day 20 (were defects in the test infrastructure):
- the perf driver quit after the forest VFX stress, so the throne was not measured from Day 16 to Day 19;
- smoke autosaves and the input driver wrote the player's save slots 0 and 1;
- the memory-cycle budget counted the VFX pool's detached nodes as orphans (36); they are kept on purpose and are now subtracted;
- Godot imported the exported web files inside `build/` as project assets; `build/.gdignore` stops that.

## 2. Architecture and code

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| A-01 | Camera shake called from gameplay through the `camera_rig` group (Boss, SkillExecutor, AreaBase, Feedback). Replace with an EventBus `camera_shake` signal. | Day 20 review | P3 | S | production |
| A-02 | Areas are code-built; designers cannot edit levels in the editor (R-17). **VS-01a: done for hub and crucible** (layout markers, AREA_LAYOUT.md); forest and throne stay code-built until the Ashmark replaces them. | Day 1 | P0 → closed for new areas | L | VS-01a |
| A-03 | Projectiles, damage numbers and telegraphs are not pooled (R-05, partly open) | Day 16 | P2 | M | VS perf pass |
| A-04 | Spatial hash for more than 60 enemies (R-03) | Day 11 | P2 | M | when a region needs > 60 enemies |
| A-05 | `player.gd` holds flasks and interaction (about 350 lines). Split into components. | Day 3 | P3 | S | production |
| A-06 | Static geometry is not merged or MultiMeshed, and has no LODs (R-04, draw calls up to about 3 000 in the throne under software GL). **Done in VS-01b:** StaticBatcher, baked merged meshes with LODs, throne 448 draw calls. | Day 1 | closed | M | VS-01b |
| A-07 | Boss arenas share `seal_boss_arena`, but encounter layout lives in each area script. Make encounters data (`Crucible.ENCOUNTERS` is the model). | Day 19 | P2 | S | VS-01 |
| A-08 | Two balance drivers with different bots (`balance_driver`, `loop_driver`). Merge onto the loop bot. | Day 19 | P3 | S | production |
| A-09 | VS-01s interactables with colliders (bell, beacon, waypoint obelisk, NPCs) are built in the populate pass, after the navigation bake. Enemies path through them and slide around them. Move large blocking objects into the build pass (as props) or rebake once after populate. | VS-01s | P3 | S | VS-01c–g (when an area shows it) |
| A-10 | ~~NPCs wear class models (`NpcDefinition.look_class`) until VS-03 gives them their own models (REGION_ASHMARK §6.2).~~ RESOLVED: the four camp NPCs have their own models (`npc:<id>` registry hook, characters agent, merged in VS-01d). | VS-01s | P2 | M | done |

## 3. Content and design debt

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| C-01 | Class roster: 4 legacy classes, 3 planned classes missing (R-02, ADR-0002) | Day 1 | P1 | L | VS-02 (Warden, Arcanist, Shadowblade) / production |
| C-02 | Mixed art fidelity. Only Warden, skeleton and one weapon are HQ; the Abbot reuses the cultist (R-27). | Day 15 | P1 | L | VS asset pass |
| C-03 | Placeholder audio, all synthesised (R-28) | Day 16 | P1 | M | VS audio pass. Partly done at VS acceptance: each Ashmark area has its own synthesised ambience bed. Recorded or composed audio stays open for production |
| C-04 | Early survivability spread by class, two non-refilling flasks (R-33) | Day 19 | P1 | M | VS acceptance (human playtest) |
| C-05 | No key rebinding; ~~name entry needs a keyboard~~ (VS-04: Random name) | Day 17 | P2 | M | rebinding: production |
| C-06 | Untiered support gems; no "+skill level" items; no respec cost | Days 5, 8, 9 | P2 | M | production |
| C-07 | Crafting: Identify, sockets as items, legendary crafting, four other workshops not built (CRAFTING.md §4) | Day 14 | P3 | L | production |
| C-08 | Fixed trader stock | Day 13 | P3 | S | production |

## 4. Test debt

| # | Item | Prio | Slot |
|---|---|---|---|
| T-01 | GPU performance is unverified; all rendered numbers come from software GL (R-15) | P1 | VS acceptance (real hardware) |
| T-02 | The loop bot moves without collision; real pathing is only tested by the input driver in the camp | P3 | production |
| T-03 | No automated web-build smoke run. Day 20 exported the build and played it by hand-written Playwright scripts (title, class select, camp, save to IndexedDB; SPIKE_CLOSE.md §6). These scripts are not in the repo or CI yet. | P2 | VS |
| T-04 | Web download is about 80 MB (pck ≈ 44 MB, wasm 39.5 MB). No compression, texture budget or progress screen is set for the web (R-16). | P2 | VS acceptance (performance measured) |
