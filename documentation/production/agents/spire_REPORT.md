# spire: FP-13f/g report (2026-12-25)

Reset to `claude/bold-knuth-ehkjew` (93b9be0) before any work. One commit; no version bump; nothing pushed. No Meshy
calls. `data/quests`, NPC lines and uniques were not touched (FP-13h).

## Built
- **FP-13f**
  - The Inverted Spire (`inverted_spire`, level 28): five rooms of void rock, 14 crumbling slabs (each falls back
    towards its room's middle), 4 gravity wells (three stairwells and the Stairwell Hall), the hidden ledge (S6)
    chest behind a crumbling passage, 47 monsters in 10 packs, waypoint, shrine.
  - The Bound Orbit (`bound_orbit`, level 29): the orrery hall. Vharos, the Bound Orbit (2 phases: cleave/slam/leap;
    then gravity-well pools, 3 voidspawn, a 7-shard volley). He drops the Star-Chart (`star_chart`, new quest item),
    sets `vharos_defeated` and opens a portal to Meridian Watch.
  - The Shattered Approach's stair is now a portal to the Spire.
- **FP-13g**
  - The Void Heart (`void_heart`, level 30): entry isle, approach isle (two packs, shrine), the heart platform behind
    the Rift Gate (`required_item = "lodestone,star_chart"`).
  - The Void Architect, 3 phases per §4.6: volley; rift stalkers and gravity-well pools; the Unmaking (crumbling
    edge at r 12) with crumbling pools, voidspawn and the nova. It sets `void_architect_defeated` and opens a portal
    to Meridian Watch.
  - The Drifting Isles' hanging ring is now a portal to the Void Heart. The ring is open; the gate inside asks for
    both items.
- Shared helper `tools/layout/rift_halls.gd`. Routing (hub `meridian_watch`), ambience `void`, loading art for all
  three areas.
- Placeholders: Vharos is the Slag Overseer HQ (×1.25, blue-brass tint) and the Architect is the Ash King HQ (×1.55,
  magenta tint). Both have registry `target_notes` "placeholder, own Meshy model pending".
- Docs: REGION_THE_RIFT §14 (as built, all ids), §5/§8.2/§11 updated; MASTER_TASK_LIST FP-13f/g COMPLETED (Meshy
  PENDING); PERFORMANCE_BUDGETS rows.

## Checks
- Full suite: `RESULT: 508 passed, 0 failed`; 336 scripts compiled, 0 broken.
- The new file `tests/integration/test_rift_depths.gd` has 7 tests.
- `test_rift_areas.gd` now expects the two portals instead of the placeholder signs.
- Smoke: `SMOKE RESULT: 0 failures`.
- Perf (`PERF=1 PERF_AREAS=inverted_spire,bound_orbit,void_heart`): `PERF RESULT: 0 budget warnings`. Enemies 47 / 6 / 13; worst frame 10 / 8 / 8 ms.
- Renders reviewed: top views, game shots, arena stills and loading art.
  - The big fractured platform under each boss read as a crumbling slab, so it was removed.
  - An anchor stood in the Void Heart's gate path, so it was removed.
  - The loading stills were re-aimed: at first they looked into the back of the entry arch.

## Ids for FP-13h
- Flags: `vharos_defeated`, `void_architect_defeated`.
- `boss_defeated` events: `vharos`, `void_architect`.
- Quest items: `star_chart` (new), `lodestone` (FP-13e).
- Spawns:
  - inverted_spire: `default`, `from_approach`, `from_orbit`
  - bound_orbit: `default`, `from_spire`
  - void_heart: `default`, `from_isles`
  - shattered_approach `from_spire` and drifting_isles `from_void_heart` are unchanged
- Waypoints in all three areas. The S6 ledge chest is in the Inverted Spire.

## Files touched outside my own
- `tools/layout/areas/shattered_approach.gd`, `tools/layout/areas/drifting_isles.gd` and their scenes (recomposed `--fresh`).
- The two area scripts' header comments.
- `scripts/core/scene_router.gd`, `scripts/fx/music_director.gd`, `assets/asset_registry.json`.
- `tests/integration/test_rift_areas.gd`.

## Known issues
- Own Meshy models are pending for Vharos, the Void Architect, voidspawn, the void seer and the shard sentinel.
- The tower is not drawn upside down. Broken `Rift_Stairs` flights hint at the stairs on the ceiling, because props cannot be rolled.
- A crumbling slab reads as a dark square under a round fractured platform until it falls (the FP-13a visual).
- Perf ran headless, so draw calls were not measured.
- The Void Heart loading art was rendered before one anchor near the gate was removed. That anchor is not in view.
- The Q29 unique and the region driver run through these areas are FP-13h.
