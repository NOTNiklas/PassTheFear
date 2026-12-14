# Authored Area Layouts (VS-01a)

Until the end of the technical spike every area was built in code (`build()` / `populate()` with
hard-coded positions). Designers could not move a single rock in the editor (TECH_DEBT A-02, R-17).
Since VS-01a an area can be authored as a scene: a `Layout` node with layout markers beneath it. The
markers are placed, rotated and edited in the Godot editor, and each one draws a preview there.

The **hub** (Ashfall Camp) and the **Ember Crucible** are authored this way. Forest and throne are
still code-built; they are replaced by the Ashmark region in VS-01c–g, which is authored from the start.

## 1. How an area is built

`AreaBase._ready()`:
1. sets up environment, sun, navigation region, `Props` and `Actors`;
2. **layout spawns:** every `LayoutPoint` of kind SPAWN adds or overrides an entry in `spawns`; a WAYPOINT adds `waypoint` 3 m in front of the stone;
3. **layout build:**
   - the look (background, fog, ambient, sun);
   - the ground box and bounds;
   - then every ground patch, floor, wall, prop, light and gate marker (gates must block the bake while shut);
4. `build()`: the area script, for anything not in the layout;
5. the navigation mesh is baked from the static colliders (layout and code alike);
6. the player, camera and UI spawn;
7. **layout populate:** portals, chests, shrines, services, waypoints, switches, quest items, signs, NPCs, encounters, events, hazards and bosses. The result is kept in `layout_result`:
   `{"encounters": {encounter_id: [Enemy]}, "bosses": [Enemy], "points": [Node3D], "npcs": [Interactable], "events": {event_id: AreaEvent}, "hazards": [Hazard], "doors": [Door]}`;
8. `populate()`: the area script, e.g. the crucible reads its boss and elite from `layout_result`.

Markers do nothing at runtime themselves. Each one calls the same `AreaBase` helper the code used
(`prop`, `floor_tiles`, `wall_line`, `fire_light`, `portal`, `chest`, `shrine`, `service_point`,
`spawn_enemy`, `seal_boss_arena`). Authored and code-built areas therefore behave the same:
colliders, occluders, navigation and interaction are unchanged.

## 2. Markers (`scripts/world/layout/`)

| Marker | Fields | Built with |
|---|---|---|
| `AreaLayout` (the "Layout" node) | look: background, fog colour/density, ambient colour/energy, sun colour/energy, sun rotation (VS-01k; Ashmark areas use the low side light, KIT_REFERENCE.md §3); ground size and centre; bounds rectangle | environment, `ground()`, `bounds()` |
| `LayoutProp` | env model name, model scale, collider (none, cylinder r/h, box size/y + x/z `box_offset`, or **AUTO** = the KitCatalog collider and fade of an Ashmark kit piece, VS-01k), occluder; position and Y rotation from the node | `prop()` |
| `LayoutFloor` | tile model, from/to cell on the 4 m grid | `floor_tiles()` |
| `LayoutWall` | end point (area space), broken every n-th segment, height scale; start = node position | `wall_line()` |
| `LayoutLight` | energy, range; VS-01c: colour, flicker (lanterns, altar glow) | `fire_light()` |
| `LayoutPoint` | kind (SPAWN, PORTAL, CHEST, SHRINE, STASH, TRADER, SMITHY; VS-01s: WAYPOINT, SWITCH, QUEST_ITEM, SIGN); spawn name; portal target area, target spawn, label, `requires_unlock`; VS-01s: switch style and flag, item id, text, portal `requires_flag` / `requires_item` / `locked_text`; VS-01c: `model` (look of a chest, shrine or service: "" default, "none" = the kit building around it is the look, or an ENV model such as `Village_Shrine_Altar`, which brings its KitCatalog collider) | `spawns`, `portal()`, `chest()`, `shrine()`, `service_point()`, `waypoint()`, `switch()`, `quest_item_drop()` |
| `LayoutEncounter` | mode FIXED / PACK; encounter id, enemy ids, count, rarity, spread (x, z); PACK: rare chance, magic chance, minimum magic | FIXED: `spawn_enemy()` ×count; PACK: `pack()` |
| `LayoutBoss` | enemy id, level bonus, seal point and width, return portal (target, spawn, label, point, delay); VS-01s: `defeat_flag`, `drop_quest_item`; facing = node +Z | `spawn_enemy()`, `seal_boss_arena()`, `portal()` and `quest_item_drop()` after the defeat |
| `LayoutGround` (VS-01s) | ground id (GroundKit), size, layer; VS-01c: `edge` (metres of soft, noisy border, cut by alpha scissor in `shaders/ground_edge.gdshader`; 0 = hard rectangle for the base ground); centre and Y rotation from the node | `ground_patch()` |
| `LayoutDoor` (VS-01s) | model WOOD / IRON, flags, required item, locked text, open text | `door()` → `Door` |
| `LayoutEvent` (VS-01s) | event id, flag, start flag, radius, wave delay, reward chest, start/done text; child `LayoutEncounter`s = waves | `AreaEvent` |
| `LayoutHazard` (VS-01s) | circle or rectangle, size, off flag | `hazard()` → `Hazard` |
| `LayoutNPC` (VS-01s) | npc id; facing = node +Z | `npc()` |

Markers can sit in any grouping under `Layout`; the porter makes `Walls`, `Props`, `Floors`, `Lights`,
`Points`, `Spawns` and `Encounters`. All markers are `@tool` scripts that draw an editor preview as
internal children, which are never saved:
- model, floor tiles and wall segments;
- a light for lights;
- a label plus a disc for points, encounters (coloured by rarity) and bosses;
- for bosses, the seal box as well.

Not verified yet: the preview has only run headless here. The first editor session should open
`scenes/world/hub.tscn` and check it (open item in §6).

### Rules
- Positions are in area space (the area root sits at the origin). `LayoutWall.end_point` and the boss's seal and return points are area-space values, not offsets.
- An encounter with count 1 stands exactly on its marker. Larger groups spread randomly within ±spread, using the area's seeded RNG.
- A portal with `requires_unlock` appears only once that area id is in `GameState.unlocked_areas`. In the hub this is the Hollow Throne.
- `Array[String]` enemy lists depend on `export/convert_text_resources_to_binary=false` in exported builds (R-34), like all string arrays.
- The encounters below a `LayoutEvent` are its waves: the general populate pass skips them, and the event spawns them one by one.
- Gates (`LayoutDoor`) belong to the build pass so a shut gate is in the navigation bake. Everything with a moving part (switches, gates, waypoint, quest items) is never batched (`StaticBatcher.ANIMATED`).
- How the region objects behave (flags, quests, events, hazards, dialogue): `documentation/gameplay/REGION_SYSTEMS.md`.

## 3. Porting a code-built area

`tools/layout/port_area.gd` (run as a scene so the autoloads exist):

```
.tools/godot --headless --path . res://tools/layout/port_area.tscn -- <area_id> [out_scene]
```

How it works:
- It loads the area as it is, lets it build, then reads back what was built:
  - the look;
  - ground and bounds (bounds rebuilt from the 4 boundary bodies);
  - every prop holder with its collider and occluder flag;
  - floor tiles, merged into rectangles;
  - fire lights;
  - interactables;
  - spawn points.
- Scattered props come out at their resolved positions, so the authored area is fixed and no longer depends on the RNG.
- Enemies cannot be read back. An area script may declare `PORT_ENCOUNTERS` and `PORT_BOSS` constants for the porter.
- A portal into an area that is locked at the start of the game gets `requires_unlock`.

After the port, remove the area script's own `build()` and `populate()` content, or the area is built twice.

| Area | Markers | Result |
|---|---|---|
| crucible | 102 (wall segments 46, props 35, floors 3, lights 8, points 4, spawns 1, encounters 4, boss 1) | identical route; loop driver 7/7 |
| hub | 83 (props 67, floor 1, lights 4, points 7, spawns 4) | identical camp; smoke and input driver pass |

## 3b. Layout composer (VS-01c)
Region areas are too big to place marker by marker. Their layout is written by a composition script:
- `tools/layout/areas/<area_id>.gd` (constants `SCENE`, `AREA_SCRIPT`, `ROOT_NAME`, `SEED`; `func compose(c: LayoutComposer)`);
- run `.tools/godot --headless --path . res://tools/layout/compose.tscn -- <area_id> [--fresh]`.

`LayoutComposer` (`tools/layout/layout_composer.gd`) writes everything under `Layout/Composed` and replaces
only that group on the next run; markers placed by hand elsewhere under `Layout` (e.g. a group `Manual`)
survive. `--fresh` starts from an empty scene. One seeded RNG makes every run reproducible.

| Helper | Does |
|---|---|
| `prop(env, pos, yaw°, scale, col)` | one model; kit pieces get AUTO colliders; `{"none": true}` for dressing outside the play space; solid props claim their footprint |
| `line()`, `ring()`, `chain_ring()` | models along a line or an arc; `chain_ring` lays wall modules as chords of a circle (the camp palisade) |
| `scatter(names, count, Rect2 or Vector4 ring, min_d)` | random dressing that keeps out of claimed ground |
| `point()`, `spawn()`, `npc()`, `light()`, `door()`, `marker()` | the other markers, exports set from a dictionary |
| `ground(id, centre, size, yaw°, layer, edge)`, `path(id, a, b, width)` | ground patches and soft-edged roads |
| `at(origin, yaw°, offset)`, `face(from, to)` | a point in a building's own frame (+Z = its front); the yaw that faces a target |
| `pack(id, pos, enemies, count, spread, values)` (VS-01d) | a PACK encounter |
| `wave(event, pos, values)` (VS-01d) | an event wave: a LayoutEncounter under a LayoutEvent at a world position; waves run in child order |

Directions in compositions are screen directions (the camera looks at yaw 45°): `S(right, up)` turns
screen metres into world space, so "north" is up the screen.

`RegionComposition` (`tools/layout/region_composition.gd`, VS-01d) is the base of the Ashmark compositions.
It provides:
- `S()` and `P(screen°, radius, origin)`;
- the screen yaws DOWN / RIGHT / UP / LEFT;
- the Ashmark look;
- `screen_bounds(rect)`: a screen rectangle as ground and bounds turned 45° through
  `AreaLayout.ground_yaw` / `bounds_yaw`, so the walkable space lines up with the screen;
- `campfire()`;
- `border(points, step, names, fade, depth)`: cliffs or trees along a screen polyline, with sideways jitter.

A PORTAL point with `model = "none"` is only a labelled trigger, used at road exits where the road itself
shows the way.

Review stills: `AREA=hub OUT=<dir> xvfb-run -a -s "-screen 0 1600x900x24" .tools/godot --rendering-driver opengl3
--path . res://tools/preview/area_shots.tscn` renders a top-down overview and a game-camera still at every
NPC, service, portal, door and spawn point.

## 4. Tests
`tests/integration/test_area_layout.gd`:
- every marker of hub and crucible points at existing content (models, enemies, boss, portal targets), and the ground and bounds are set;
- the hub layout on a stub area:
  - builds about 67 props, the ground and 4 bounds;
  - applies the look and all 4 spawn points;
  - builds shrine, stash, trader and smithy;
  - shows the throne portal only after unlocking;
- the crucible layout spawns:
  - lanes of 4 + 5;
  - 2 guards and 1 rare elite;
  - the Abbot on the generic boss controller at area level + 1, with the arena seal bound to it;
  - camp points and the chest.

The smoke, input and loop drivers run through both authored areas unchanged.

`tests/integration/test_region_systems.gd` (VS-01s) builds a 14-marker region layout on a stub area
and checks every new marker kind, the gate, switch, portal, quest item, event and hazard behaviour
(REGION_SYSTEMS.md §5).

`tests/integration/test_ashmark_kit.gd` (VS-01k) checks the kit catalog colliders through `prop()` and
`LayoutProp` AUTO:
- the house blocks at its centre but not 4 m in front;
- the gatehouse towers block and the passage is open, also when the gatehouse is rotated;
- the rampart beside the breach blocks, and the breach gap is walkable.

## 5. Why markers, not plain scenes of models
Plain model instances in a scene would lose the colliders, occluder groups, wall segmenting and
interaction setup that the helpers add. They would also make two ways to build an area. Markers keep
one build path (the helpers). They let the next step (VS-01b: MultiMesh batching of repeated props)
change how props are built in one place, and they keep encounter data editable without code.

## 6. Open items
- ~~Big areas placed by hand~~: VS-01c adds the layout composer (§3b).
- Check the editor preview in the Godot editor on first use (it has only run headless).
- ~~Merge repeated props into MultiMesh batches~~: done in VS-01b (`StaticBatcher`, PERFORMANCE_BUDGETS "Static batching").
- ~~Waypoints, events and doors/levers as marker kinds~~: done in VS-01s (REGION_SYSTEMS.md).
- ~~Compound colliders for modular buildings~~: done in VS-01k (`"shapes"` with `"at"` centres; `KitCatalog`, asset_pipeline/KIT_REFERENCE.md §4).
