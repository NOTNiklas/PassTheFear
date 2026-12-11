# Technical Debt and Bug Priorities (Day 20 spike close)

Collected from the DEVELOPMENT_LOG reports of Days 1–19, the RISK_REGISTER and the Day 20 review.
Each row has an effort estimate (S < ½ day, M ≈ 1 day, L > 1 day), the risk of leaving it, and the
proposed slot. Priorities: **P0** blocks the vertical slice, **P1** fix in the vertical slice, **P2** before
production content, **P3** nice to have.

## 1. Bugs and defects

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| B-01 | The rendered input driver run under Xvfb did not finish within 20 min. Headless passes 22/22 (see SPIKE_CLOSE.md §2). | Day 19/20 | P2 | S | VS-04 (test infra) |
| B-02 | Intermittent engine error "slot >= slot_max" in the projectile hit callback (R-32) | Day 18 | P2 | S | VS |
| B-03 | "ObjectDB instances leaked" and "resources still in use" at test-runner exit (R-21). Shutdown only, no growth in play (memory cycles, SPIKE_CLOSE.md §4). | Day 2 | P3 | M | production |
| B-04 | Skills panel overlaps the inventory when both are open | Day 17 | P2 | S | VS-02 (UI pass) |
| B-05 | "Save & quit" leaves even when the save failed | Day 18 | P1 | S | VS |
| B-06 | Selected item not highlighted in the inventory grid during crafting | Day 14 | P3 | S | VS UI pass |

Fixed on Day 20 (were defects in the test infrastructure):
- the perf driver quit after the forest VFX stress, so the throne was not measured from Day 16 to Day 19;
- smoke autosaves and the input driver wrote the player's save slots 0 and 1.

## 2. Architecture and code

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| A-01 | Camera shake called from gameplay through the `camera_rig` group (Boss, SkillExecutor, AreaBase, Feedback). Replace with an EventBus `camera_shake` signal. | Day 20 review | P3 | S | production |
| A-02 | Areas are code-built; designers cannot edit levels in the editor (R-17). `RegionData`/`DungeonData` and editable scenes are needed for VS-01. | Day 1 | P0 | L | VS-01 |
| A-03 | Projectiles, damage numbers and telegraphs are not pooled (R-05, partly open) | Day 16 | P2 | M | VS perf pass |
| A-04 | Spatial hash for more than 60 enemies (R-03) | Day 11 | P2 | M | when a region needs > 60 enemies |
| A-05 | `player.gd` holds flasks and interaction (about 350 lines). Split into components. | Day 3 | P3 | S | production |
| A-06 | Static geometry is not merged or MultiMeshed, and has no LODs (R-04, draw calls up to about 3 000 in the throne under software GL) | Day 1 | P1 | M | VS-01 (regions built with MultiMesh) |
| A-07 | Boss arenas share `seal_boss_arena`, but encounter layout lives in each area script. Make encounters data (`Crucible.ENCOUNTERS` is the model). | Day 19 | P2 | S | VS-01 |
| A-08 | Two balance drivers with different bots (`balance_driver`, `loop_driver`). Merge onto the loop bot. | Day 19 | P3 | S | production |

## 3. Content and design debt

| # | Item | Source | Prio | Effort | Slot |
|---|---|---|---|---|---|
| C-01 | Class roster: 4 legacy classes, 3 planned classes missing (R-02, ADR-0002) | Day 1 | P1 | L | VS / production |
| C-02 | Mixed art fidelity. Only Warden, skeleton and one weapon are HQ; the Abbot reuses the cultist (R-27). | Day 15 | P1 | L | VS-03 (asset pass) |
| C-03 | Placeholder audio, all synthesised (R-28) | Day 16 | P1 | M | VS-03 |
| C-04 | Early survivability spread by class, two non-refilling flasks (R-33) | Day 19 | P1 | M | VS-04 (human playtest) |
| C-05 | No key rebinding; name entry needs a keyboard | Day 17 | P2 | M | VS |
| C-06 | Untiered support gems; no "+skill level" items; no respec cost | Days 5, 8, 9 | P2 | M | production |
| C-07 | Crafting: Identify, sockets as items, legendary crafting, four other workshops not built (CRAFTING.md §4) | Day 14 | P3 | L | production |
| C-08 | Fixed trader stock | Day 13 | P3 | S | production |

## 4. Test debt

| # | Item | Prio | Slot |
|---|---|---|---|
| T-01 | GPU performance is unverified; all rendered numbers come from software GL (R-15) | P1 | VS-04 (real hardware) |
| T-02 | The loop bot moves without collision; real pathing is only tested by the input driver in the camp | P3 | production |
| T-03 | No automated web-build smoke run. Day 20 only exports and checks the files (SPIKE_CLOSE.md §6). | P2 | VS |
