# Region I – The Ashmark (Vertical Slice, VS-01)

Master Plan §7 and §74–76. *Theme: a burned medieval land. Ruins, abandoned villages, cursed woods,
old fortresses, mines, undead knights. Main boss: the Ash King.*

This document is the build plan for the region:
- area flow;
- every area's layout, encounters and points of interest;
- quests and NPCs;
- the systems the region needs that do not exist yet;
- the asset list with sources and credit budget;
- acceptance checks.

It is the reference for VS-01c–g and the region part of VS-03.

## 1. Story frame (original)
The Ashfall broke the world when an old civilisation tried to bind the seven primal powers. In the
Ashmark it burned a kingdom down to its foundations:
- its last king did not die; the fire hollowed him and left a crown of embers on a husk – **the Ash King**;
- the dead of his realm rise wherever his ash falls;
- the player, an **Ash-born** carrying one of the seven fragments, arrives at Ashfall Camp, the last refuge in the ruins of the chapel village below the old keep.

## 2. Area flow

```
                        ┌──────────────────────┐
                        │  Ashfall Camp (hub)  │  lvl 1   waypoint · trader · smith · shrine · stash · quest NPCs
                        └──────────┬───────────┘
                                   │
                        ┌──────────▼───────────┐
     side area  ◄───────┤   The Cinder Fields  │  lvl 2–3  outdoor: burned farms, Hollowbrook village,
  The Cursed Forest     │      (outdoor)       │           bell event, waypoint, 3 exits
     lvl 3 (existing)   └───┬──────────────┬───┘
                            │              │
              ┌─────────────▼───┐      ┌───▼──────────────────┐
              │ Smoldering Mines│      │  The Broken Ramparts │  lvl 5   elite area: undead knights,
              │   (dungeon)     │      │    (elite area)      │          3 Knight-Captains, beacon
              │ lvl 4, levers,  │      └───┬──────────────────┘
              │ Slag Overseer   │          │ needs the Keep Sigil (from the mines)
              └─────────────────┘      ┌───▼──────────────────┐
                                       │   The Ashen Keep     │  lvl 6   main boss: the Ash King
                                       └──────────────────────┘
```

**Area ids:**
- New areas: `fields`, `mines`, `ramparts`.
- For save compatibility, the keep keeps the existing id `throne` (renamed "The Ashen Keep"), and the forest keeps `forest`.
- `crucible` stays as the automated test arena. At VS acceptance the camp loses its portal to it, and only the drivers enter it.

**Target time for a first play-through:** about 60–90 minutes.
- camp 5;
- fields 20;
- forest 10 (optional);
- mines 15;
- ramparts 15;
- keep 10.

## 3. Areas

### 3.1 Ashfall Camp (hub, VS-01c)
The square of a ruined chapel village, ringed by a palisade, about 50 × 50 m.

| Point | Content |
|---|---|
| Chapel ruin (north) | shrine; Brother Caddoc (lore, heals) |
| Smithy (east) | Hesk the Smith: smithy service, quest "The Smoldering Deep" |
| Trader's cart (west) | Old Tamsin: trader |
| Command tent (south) | Captain Ysolde Marr: main quest giver; stash chest |
| Waypoint stone (centre) | travel between discovered waypoints |
| Gate (north-east) | exit to the Cinder Fields |

Dev portals (crucible, old forest and throne portals) are removed at VS acceptance. The forest and the
keep are then reached through the fields, as the flow above shows.

**Built in VS-01c** (`tools/layout/areas/hub.gd`, composed into `scenes/world/hub.tscn`): a palisade ring of
radius 26 m (37 modules) with the timber gate towers and a barred wooden gate (flag `camp_gate_open`,
VS-01d opens the road); the chapel ruin with its door to the east and the low broken wall towards the camera,
the altar as the save shrine and Brother Caddoc beside it; Hesk's smithy open towards the camera (the
anvil is the smithy service); Tamsin's wagon with its counter to the square and a stall; Captain Marr and the
stash at the command tent; the waypoint on a cobbled square; two watchtowers; a soldiers' fire (SE), a
refugees' fire (SW) and five graves with an open sixth (NW); lantern posts along the gate road; the spike's
three dev portals were removed at VS acceptance (the gate is the camp's only exit). Outside: six burned houses, burned walls and chimneys,
charred woods, rocks, cliffs on the far side, the road on to the fields. Ground: trodden earth fraying into
the ash at the palisade, soft-edged roads, setts, chapel flagstones, scorch and ember patches.
Spawn points: `default`, `from_forest`, `from_crucible`, `from_throne`, `from_fields`, `waypoint`.

![Ashfall Camp from above (screen-up = north)](img/ashfall_camp_top.jpg)
![The waypoint square](img/ashfall_camp_square.jpg)

### 3.2 The Cinder Fields (outdoor, VS-01d)
About 110 × 150 m, the biggest area. Levels 2–3, about 45–55 enemies plus event waves.
- **Road** from the camp gate south → north, through burned farmsteads (two farm clusters with packs and a chest each).
- **Hollowbrook** (centre): an abandoned village of about 8 burned houses, a well, the bell tower; the **waypoint**.
  - Event **"The Warning Bell"**: ringing the bell starts 3 waves of risen dead from the burning pyres around the square (about 20 enemies). Clearing them completes the event and opens a reward chest.
- **Exits:**
  - west to the Cursed Forest (side area);
  - north-west to the mine entrance (cart track, waypoint);
  - north-east to the ramparts (old road with a ruined gatehouse, waypoint).
- **Look:** ash-grey ground with burned grass patches, a dirt road, charred trees, smouldering embers, low fog. Cliffs and dense dead woods mark the borders instead of invisible walls.

#### Built in VS-01d
Composed by `tools/layout/areas/fields.gd` (extends `RegionComposition`, seed 5309; about 570 markers).
The playable rectangle is 110 × 150 screen metres, turned 45° so that north is up the screen
(`AreaLayout.bounds_yaw` / `ground_yaw`).
- **South:** spawn `from_camp`, exit to Ashfall Camp (the camp gate is open now and leads here; the hub
  gets spawn `from_fields`).
- **Road:** two farmsteads.
  - West: long house, haystacks, fences, a cart, a pack, a chest.
  - East: two burned houses, a stall, a pack, a chest, and the smouldering barn, which is a hazard with
    fallen beams.
- **Hollowbrook** (centre):
  - eight burned houses round a sett-paved square, walls and a chimney between them, the well;
  - the bell tower with the **warning bell** (switch, flag `fields_bell_rung`);
  - the waypoint;
  - four pyres.
- **Event `warning_bell`** (radius 16 m): three waves rise from two pyres each.
  - Wave 1: skeleton / ghoul, 6.
  - Wave 2: skeleton / archer / ghoul, 7.
  - Wave 3: cultist / skeleton / chanter, 7, led by a magic monster.
  - Clearing them opens the reward chest.
- **Ten packs, 48 monsters:** road, the two farms, both sides of the village, the forest road, the north
  road (cultists and a chanter), the mine road and the rampart road (6, with a higher rare chance).
- **Exits:**
  - West: the Cursed Forest (portal).
  - North-west: the mine entrance with the cart and rails, sealed by a rockfall (sign; VS-01e opens it;
    spawn `from_mines`).
  - North-east: the ruined outer gatehouse with a breached wall, choked with rubble (sign; VS-01f;
    spawn `from_ramparts`).
- **Borders and dressing:**
  - cliffs to the west and north, charred woods to the east and south, all set with sideways jitter
    (`RegionComposition.border(depth)`);
  - outside the borders, more woods and rocks;
  - in the fields, charred trees, rocks, stumps, logs, dead shrubs, bones, broken fences, carts, sacks and
    barrels, and a small grave field.
- **Ground:** ash base, scorch and earth patches, ember patches, earth under the village and farms, setts
  on the square, dirt roads (soft edges).

![Cinder Fields from above](img/cinder_fields_top.jpg)
![The warning bell in Hollowbrook](img/cinder_fields_bell.jpg)

### 3.3 The Smoldering Mines (dungeon, VS-01e)
Narrow rock tunnels and timbered chambers, about 6 rooms connected by corridors. Level 4.

| Room | Content |
|---|---|
| Entrance hall | waypoint, ore carts, first pack |
| Lower gallery | 2 packs, lever A on a ledge |
| Collapsed shaft | ambush (encounter wakes on entry), chest |
| Ember pit | lever B; hazardous embers (burning ground) |
| Flooded gate | iron gate: opens when levers A and B are pulled |
| Overseer's forge | mini-boss **Slag Overseer** (2 phases, summons slag ghouls), drops the **Keep Sigil** (quest item) |

#### Built in VS-01e
Composed by `tools/layout/areas/mines.gd` (seed 6217, about 290 markers). Level 4.
- **Construction:**
  - The six chambers and the corridors are screen rectangles walled with `Mine_Wall` pieces (rock face
    inward, colliders, fade when they hide the player).
  - The corridors are 7 m wide with timber supports.
  - The way in is the `Mine_Entrance` in the north-west of the Cinder Fields (portal `mines`, spawn
    `from_fields`; back to the fields at spawn `from_mines`).
- **Entrance hall:** the waypoint, rails with carts, ore, lanterns, a pack of skeletons and ghouls.
- **Lower gallery:** timber frames, rails, two packs, and lever A (`mines_lever_a`) on the ledge in the
  north-west corner.
- **Collapsed shaft** (west): fallen rock and bones; the event `shaft_ambush` starts when the player steps
  in. It has two waves (ghouls, then skeletons with a magic leader) and ends with the reward chest.
- **Ember pit** (east): three patches of burning ground; lever B (`mines_lever_b`) behind them; a pack of
  slag ghouls and cultists.
- **Flooded gate:** an iron gate in the north corridor that opens only when both levers are pulled. The
  locked notice says where the levers are. Behind it is a guard pack (skeletons, a bone sentinel, at least
  one magic).
- **The Overseer's forge:**
  - the forge building at the back wall, braziers, slag, ember crystals.
  - **The Slag Overseer** (`slag_overseer`, boss data and two phases): phase 2 at 50 % life adds
    cracking slams and summons three **slag ghouls** (new enemy, fire, burns).
  - The arena seals behind the player (`LayoutBoss.seal_yaw`).
  - Defeat sets `slag_overseer_defeated`, drops the **Keep Sigil** and opens a portal back to the camp.
- **Look:** near-black background, dark fog, low ambient light, warm lantern and ember lights.
- **Fixed with it:** the kit's emissive materials (ember veins, crystals, lantern glass) clipped to white in
  the Compatibility renderer. Their emission now uses the linear ember colour at a fifth of the Cycles strength (at most 1.4), with a darker base
  colour, in the generator and the library. The hazard glow is softer.

![Ember pit](img/mines_ember_pit.jpg)
![The flooded gate](img/mines_gate.jpg)

### 3.4 The Broken Ramparts (elite area, VS-01f)
The outer wall ring of the old fortress, about 60 × 120 m. Courtyards linked by gate passages. Level 5.
- **Undead knights:** the new enemy *Ashbound Knight*, a heavy melee knight with shield block and a charge.
- **Elite rules:** every pack has at least one magic monster. Three named **Knight-Captains** (rare, extra modifier) guard the courtyards.
- **Beacon:** lighting it after the captains fall opens the inner gate to the keep, but only with the Keep Sigil.
- **Waypoint** at the outer gatehouse.

#### Built in VS-01f
Composed by `tools/layout/areas/ramparts.gd` (seed 7411, about 170 markers). Level 5.
- **Construction:**
  - Three courts, 64 m wide, stacked north.
  - Fortress walls (`Fort_Wall`) with corner towers, and a gatehouse in every cross wall.
  - The second cross wall is breached in places.
  - Road and cobbles; ash rocks and charred trees outside the walls.
  - The way in is the outer gatehouse in the north-east of the Cinder Fields (portal `ramparts`, spawn
    `from_fields`; back at spawn `from_ramparts`).
- **Outer gatehouse:** the waypoint.
- **Outer bailey:** barracks tents, a campfire, a chest, a training yard with broken pillars, two packs;
  **Ser Varrick the Unburned**.
- **Siege yard:** burning siege wreckage (hazard), a shrine, the event **siege_muster** (2 waves, starts on
  entry), a pack of archers and cultists; **Dame Halsa of the Cinder Oath**.
- **Beacon terrace:** a pack, a chest, **Ser Odric Ashveil**, and the **beacon** (`ramparts_beacon_lit`).
  The beacon stays sealed until all three captains have fallen (`ramparts_captain_1..3`).
- **Inner gate:** an iron gate under the north gatehouse. It needs the beacon's fire *and* the Keep Sigil
  from the mines. Behind it is the road to the keep (a marker until VS-01g; spawn `from_keep`).
- **Ashbound Knight** (`ashbound_knight`, archetype `knight`, `KnightBrain`):
  - a heavy melee knight (armour 120);
  - it raises its shield near the player: +60 % block for 1.8 s, slow advance;
  - it charges along a telegraphed line from 5–11 m: 1.5× damage and a 0.3 s stun on contact;
  - it never charges through walls.
- **Elite rules:**
  - Every pack rolls at least one magic monster.
  - A Knight-Captain is a named rare knight with a third elite modifier and its own guard pack.
  - The markers behind this: `LayoutEncounter.unique_name`, `extra_modifiers` and `defeat_flag`.
- **Fixed with it:** the camera fade.
  - It cast one chest-high ray, so tall walls hid the player's body without fading. It now casts three
    rays (feet, chest, head).
  - Gatehouse and tower colliders now reach the roof (the arch over the passage too).
  - Fading uses cached alpha-blended material copies, because the Compatibility renderer ignores
    `GeometryInstance3D.transparency`. Faded walls were drawn opaque in every area until now.

![Siege yard: a knight's charge telegraph](img/ramparts_siege_yard.jpg)
![Beacon terrace and the inner gate](img/ramparts_beacon.jpg)
![The gatehouse fades over the player](img/ramparts_gate_fade.jpg)

### 3.5 The Ashen Keep (main boss, VS-01g)
The existing throne room (area id `throne`), rebuilt in the region kit. A short approach hall with 2
packs leads to the sealed throne arena.

**The Ash King** (new boss, own model):

| Phase | Life | Behaviour |
|---|---|---|
| 1 | 100–66 % | sword combos, ember cleave, falling-ash rifts |
| 2 | 66–33 % | summons two Ashbound Knights, ground cracks, gap-closer leap |
| 3 | < 33 % | crown flares: faster attacks, an ember nova every 12 s, burning arena edge |

Reward: guaranteed rare-or-better item, ash shards, a passive point via the quest. The return portal leads to the camp.

#### Built in VS-01g
A new area `keep` (level 6) replaces the plan's rebuilt `throne`: the legacy Hollow King throne is a
test-only area since VS acceptance (no portal leads there; its quest `q_hollow_king` is retired). Composed by `tools/layout/areas/keep.gd` (seed 8803,
119 markers).
- **Way in:** the inner gate of the Broken Ramparts (beacon + Keep Sigil) leads to a portal `keep`
  (spawn `from_ramparts`); the gate court has the portal back (spawn `from_keep`).
- **Gate court** (22 × 16 m): the keep's south gatehouse, the waypoint, a chest, braziers, a cart.
- **Approach hall** (16 × 32 m): two pillar rows, braziers and banners of the King, two guard packs
  (`hall_guard_1/2`: Ashbound Knights with skeletons, archers, a cultist and a bone sentinel; at least
  one magic monster each).
- **Throne hall** (36 × 32 m): the throne on a dais, flanked by two **Ash King statues** (registry hero
  prop `prop:ash_king_statue`, Meshy model), braziers along the walls.
  - The **Ash King** waits before the throne. It uses its own model through the registry
    (`BOS_AshKing_HQ`, fallback: the Hollow King body) with the orange boss accent.
  - Engaging seals the hall's south gate (6 m seal, `seal_yaw` 45).
  - Defeat sets `ash_king_defeated` and opens a portal home to Ashfall Camp.
- **Boss mechanics:** see BOSSES_AND_ELITES.md, "Ash King data": the new `leap` ranged pattern, the
  phase-3 nova and burning edge, and the `guaranteed_rare` reward.
- **Code that came with it:**
  - Hero props: `AreaBase.env_path(name)` resolves `prop:<id>` through the asset registry, else the
    kit piece `ENV_<name>.glb`. The composer, `LayoutNode` and `model()` use it.
  - `RegionComposition.fort_wall(a, b, yaw, breach, step)`: a run of `Fort_Wall` pieces, shared by the
    ramparts and the keep.
- **Region loop driver** (`tests/integration/region_driver.gd`, `REGION=1`): the bot plays the whole
  region per class, from the camp through the bell event, the mine levers and the Slag Overseer, the
  Keep Sigil, the three Knight-Captains, the beacon and the inner gate, to the Ash King. It finishes
  with the portal home and a save/load round trip of all world flags. It fights its way along every
  walk, as a player clears the path.

![The Ash King's throne hall with his statues](img/keep_throne_hall.jpg)
![The approach hall: the King's guard](img/keep_guard_hall.jpg)

## 4. Quests (VS-03 builds the dialogue; the region provides the objectives)

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q1 Smoke over Hollowbrook | Captain Marr | reach Hollowbrook; ring the warning bell; survive the waves | xp, flask, waypoint unlocked |
| Q2 The Smoldering Deep | Hesk | enter the mines; pull both levers; defeat the Slag Overseer; recover the Keep Sigil | xp, ash shards, crafting recipe |
| Q3 Ramparts of the Fallen | Captain Marr | slay 3 Knight-Captains; light the beacon | xp, passive point |
| Q4 The Ash King | Captain Marr | enter the keep (needs the Sigil); defeat the Ash King | xp, passive point, unique item |
| S1 Echoes in the Pines (side) | Brother Caddoc | the Cursed Forest: slay the risen dead, reach the old shrine (existing q_mist, reframed) | xp, shard |

New objective types:
- `talk` (NPC);
- `interact` (bell, lever, beacon);
- `event` (an event completed);
- `item` (holding a quest item).

`kill`, `kill_boss`, `reach` and `collect` stay. Quest items live in a quest bag: they cannot be dropped or sold.

**Built in VS-03:** the chain, the dialogue and the S1 decision are in QUESTS_AND_DIALOGUE.md. Changes to
the plan above: the objective type `enter` (area) replaces "reach Hollowbrook" and "enter the keep";
Q4's unique is Emberheart; S1 ends in a decision (return the relic or keep it), and keeping it sends
Brother Caddoc away from the camp.

## 5. New systems the region needs

**Status: built in VS-01s.** See `documentation/gameplay/REGION_SYSTEMS.md` for how each one works.
The doors/requirements row became `LayoutDoor` (flags + item) and portal requirements on `LayoutPoint`;
levers, the bell and the beacon are `LayoutPoint` SWITCH styles.

| System | Purpose | Layout marker |
|---|---|---|
| Ground tiles | large walkable ground: big flat tiles (2 triangles each), not 16-slab floor tiles; batched | `LayoutGround` (material, rectangle) |
| Random packs | outdoor packs with magic/rare chance (as `AreaBase.pack`) | `LayoutEncounter.mode = PACK` |
| Waypoints | discover by walking up; travel menu at any discovered waypoint; saved in `GameState.world` | `LayoutPoint.Kind.WAYPOINT` |
| Interact objects | bell, lever, beacon: one-shot or toggle, emit a world flag and a quest `interact` event | `LayoutPoint.Kind.LEVER` (+ id) |
| Doors and gates | blocking body that opens on a world flag (lever, sigil, event); navigation link opens with it | `LayoutDoor` (flag id) |
| Requirements | portals and doors that need a world flag or quest item | `requires_flag` on points |
| Events | trigger zone → waves of encounters → completion flag and reward chest | `LayoutEvent` (+ wave encounters as children) |
| Hazards | burning ground in the ember pit (status burn) | `LayoutHazard` |
| NPCs | idle character with a name plate, talk interaction, quest offer and turn-in | `LayoutNPC` (npc id) |
| Region boundary | cliffs and dense woods as walls with colliders | kit props |

## 6. Assets

### 6.1 Procedural (Blender scripts, modular, exact sizes, free): DONE in VS-01k
The asset list per piece (sizes, triangles, materials, colliders), the pipeline and the contact sheets are in
asset_pipeline/KIT_REFERENCE.md.
- **Ground** (VS-01s):
  - materials: ash, scorch, embers, dirt, road, cobble, stone, gravel and burned forest floor;
  - the world-space anti-tiling ground shader replaced the planned 8 × 8 m tiles, so the ground has no
    visible tile grid (REGION_SYSTEMS.md §3.1);
  - the ember patches of the plan are the `embers` ground material (glowing seams).
- **Village kit (21 pieces):**
  - three complete houses (small, long with lean-to, burned shell);
  - wall modules: plain, window, door, burned;
  - gable, roof and chimney modules;
  - palisade, watchtower, well, bell tower;
  - broken fence, haystack, cart and broken cart, woodpile, market stall, signpost.
- **Fortress kit (6 pieces):**
  - rampart wall with crenellations and walkway, plus a breached variant with a walkable gap;
  - round tower;
  - gatehouse: two towers with an open passage; the moving gate is the VS-01s interactive `Gate`;
  - stairs to the walkway;
  - Covenant banner.
- **Mine kit (8 pieces):**
  - rock tunnel wall with ember veins;
  - timber support, rails;
  - ore cart, ore pile, ember crystal, lantern post;
  - mine entrance portal.
- **Nature (8 pieces):** two border cliffs, two charred trees with ember cracks, stump, log, dead shrub, ash
  rock.
- **Lighting:** the kit is reviewed under the Ashmark light, a low warm side sun with dark ambient and ash
  haze (KIT_REFERENCE.md §3). Every Ashmark area sets it through `AreaLayout.sun_rotation` and its
  environment values.

### 6.2 Generated (Meshy: characters and hero pieces)

| Asset | Kind | Pipeline | Credits (estimate) |
|---|---|---|---|
| Ashbound Knight | enemy | text-to-image reference → t2.5 geometry (t-pose) → texture → rig → 5 clips | ~45 |
| Slag Overseer | mini-boss | same, 7 clips | ~55 |
| The Ash King | boss | same, 7 clips; geometry 7.1 if the t2.5 result lacks detail | ~60–75 |
| 4 NPCs (Marr, Hesk, Tamsin, Caddoc) | character, idle + talk | image → t2.5 → texture → rig → 2 clips | ~4 × 32 = 128 |
| Hero props: Ash King statue, altar, pyre | environment | image → 7.1 geometry → texture | ~3 × 30 = 90 (the hay cart is covered by the procedural `Village_Cart`, VS-01k) |
| **Region total** | | | **~320–390** |

Together with VS-02 (Arcanist, Shadowblade: about 100) and VS-05 (icons and UI: about 400–700), the
vertical slice needs about 900–1,200 credits. That fits the current balance of 2,997 with the 500 reserve.

## 7. Performance budget per area
- ≤ 60 spawned enemies at once (event waves count when spawned);
- ≤ 2,000 draw calls rendered (static batching), ≤ 5,000 nodes;
- enemy AI ≤ 2 ms per physics frame;
- area load ≤ 2 s headless.

The perf driver measures every new area (`PERF_AREAS`).

## 8. Acceptance (region part of Master Plan §76)
- [ ] All five areas authored as layouts. Tests check the marker references; every area passes the perf driver.
- [ ] The main quest line Q1–Q4 can be completed from a new character by a driver (region loop driver), for every vertical-slice class.
- [ ] The dungeon is fully playable: levers, gate, mini-boss, sigil.
- [ ] The boss fight works: all 3 phases, seal, reward, return.
- [ ] Waypoints, doors, events, quest items and NPCs are saved and restored (save round trip).
- [ ] No critical bugs open. Visual check of every area rendered and in the web build.
