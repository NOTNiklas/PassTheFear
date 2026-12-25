# Region VI – The Rift (FP-13)

Master Plan §7 and §77 ("Region VI produzieren"). *Theme: a foreign dimension. Dimension creatures, unstable
arenas, gravity effects, distortions of reality. Main boss: the Void Architect.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the City of Echoes plan (REGION_CITY_OF_ECHOES.md) and reuses its systems: the layout composer,
ground, packs, waypoints, switches, doors, events, hazards (now with gravity wells and crumbling ground), NPCs,
quest objectives, the region driver, regional hub respawn and the data-driven boss controller (`pool_kind`,
`edge_kind`). Levels 26–30 (Region V ends at level 25).

## 1. Story frame (original)

The Ashfall did not burn the sixth fragment's land, nor make it grow, drain it, kindle it or keep it. Here it
*tore*.

- The Recorders of Ostravel wrote down where every fragment would fall. Their **master surveyor**, the one
  Recorder who measured the sky instead of the city, took those measures north-east to the **Meridian Stair**,
  an observatory on a mountain spur, to watch the last fragment come down.
- The sixth fragment's power is *space*. It struck the Meridian Stair and the land around it came apart: the
  mountain broke into islands that drift on nothing, bridges end in the sky, stairs lead down onto ceilings,
  and between the pieces is a starless deep. Things from that deep walk the islands now.
- The surveyor took the fragment into their own hands and tried to measure the tear shut. They could not: so
  they began to **build** instead, a frame of anchors, bridges and orbits that holds the broken land in a
  shape only they can read. They became **the Void Architect**. The frame is not finished. Whatever they are
  building, they were told to build it (the "planted" thread from Regions II–V, continued for FP-15).
- After the Nameless Archivist falls, the last page in the Great Archive is a star-chart with a line drawn
  from Ostravel to the Meridian Stair, signed with a surveyor's mark. A lamplighters' road leads from Lampwick
  Gate to **Meridian Watch**, the camp of the **Wayfinders**, who chain the drifting islands down with iron
  anchors so that travellers can cross.
- **Wayfinder Sabeth** leads them. She has crossed the Rift more often than anyone and has started to see
  stairs where there are none.

## 2. Area flow

```
  Lampwick Gate (Region V hub) ── the lamplit road (after the Archivist) ──┐
                                                                           │
                       ┌───────────────────────────────────────────────────▼┐
                       │          Meridian Watch (hub VI)                   │  lvl 26  waypoint · trader · smith ·
                       │   the Wayfinders' anchored camp on the last cliff  │          shrine · stash · Sabeth · Corwen
                       └───────────────────┬────────────────────────────────┘
                                           │ the anchor bridge
                       ┌───────────────────▼────────────────────────────────┐
                       │  The Shattered Approach (outdoor)                  │  lvl 26–27  voidspawn, wells,
                       │  waypoint · event "The Unmooring"                  │             broken bridges
                       └───────┬───────────────────────────────┬────────────┘
                               │                               │
            ┌──────────────────▼──────────┐   ┌────────────────▼─────────────────┐
            │ The Drifting Isles (outdoor)│   │ The Inverted Spire (dungeon)     │  lvl 28
            │ lvl 27–28, three rift       │   │ crumbling floors, wells →        │
            │ anchors, named Kessra the   │   │ The Bound Orbit (lvl 29)         │
            │ Unmoored → the Lodestone    │   │ mini-boss Vharos                 │
            └──────────────────┬──────────┘   │ → the Star-Chart                 │
                               │              └────────────────┬─────────────────┘
                               │  needs the Lodestone + the Star-Chart
                       ┌───────▼───────────────────────────────▼────────────┐
                       │ The Void Heart (boss)                               │  lvl 30
                       │ the Void Architect                                  │
                       └─────────────────────────────────────────────────────┘
```

**Area ids:** `meridian_watch`, `shattered_approach`, `drifting_isles`, `inverted_spire`, `bound_orbit`,
`void_heart`. `SceneRouter.AREAS` entries carry `"hub": "meridian_watch"` (regional respawn, as in Regions II–V).

**Way in:** Lampwick Gate gets a portal marked "Meridian Watch". It needs the world flag
`nameless_archivist_defeated` and shows "The road east folds back on itself while the Archivist still writes."
until then. It is composed last in the Lampwick Gate area file (FP-13d), so the plaza's other placements do
not move (the FP-09e rule). FP-13a/b do not touch the Region V area files.

**Target time for a first play-through:** about 90–110 minutes.
- Meridian Watch: 5 minutes;
- the Shattered Approach: 20;
- the Drifting Isles: 25;
- the Inverted Spire and the Bound Orbit: 25;
- the Void Heart: 15.

## 3. Regional mechanics

Exactly two new mechanics: **gravity wells** and **crumbling ground**. Both are built in FP-13a. (Reversed
gravity, teleport tears and drifting platforms the player rides were considered and left out: two mechanics
per region. The impossible architecture is dressing, not a new system.)

**Rule for both:** the void moves and drops the player, never an enemy. Enemies are not pulled by wells and
never fall through crumbling ground; bosses stand fast. This keeps the AI, the pathing and the pack logic
untouched.

### 3.1 Gravity wells — built (FP-13a)
Where the tear is deepest, space runs downhill.
- **Gravity well** (`Hazard.kind = "gravity_well"`, `LayoutHazard.kind = "gravity_well"`): a round patch
  that pulls the player toward its centre (`flow`, m/s, default 2.0).
  - The pull grows toward the eye: `WELL_EDGE` 0.5× at the rim, `WELL_EYE` 1.5× in the middle
    (`Hazard.well_strength`).
  - **The core** (the inner 30 %, `Hazard.CORE`) **crushes**: chaos damage per tick (`dps`), reduced by chaos
    resistance. A well with `dps` 0 only pulls.
  - **Projectiles bend** toward a well they fly past (`Hazard.bend()`, read by `Projectile` each frame;
    `PROJECTILE_BEND` 4.5): a well beside an archer curves the shots, and the player's own bolts curl into it
    too.
  - **Enemies and bosses are not pulled.** `off_flag` collapses it (a Wayfinders' anchor, FP-13c).
- **The Collapsar** (`death_hazard = "gravity_well"`) leaves a short-lived well where it dies.
- **Look:** a dark eye with two counter-rotating rings of violet streaks, motes spiralling inward, a cold
  magenta light.
- **Design use:** terrain that herds the player: wells beside a pack drag a kiting player into melee range;
  a well on a bridge must be crossed at a run.

### 3.2 Crumbling ground — built (FP-13a)
The broken land does not stay where it was put.
- **Crumbling ground** (`Hazard.kind = "crumble"`, `LayoutHazard.kind = "crumble"`): a round or rectangular
  slab of floor on a beat (`period`, `phase`, `open_time`):
  - **solid**: walkable, a dark violet slab;
  - **warn** (the last `CRUMBLE_WARN` 1.4 s): magenta cracks spread, the slab shudders, a light rises;
  - **open** (`open_time`, default 3 s): the slab is gone and the void shows through.
- **Falling:** the player who stands on open ground **falls**: they reappear on the rim (`Hazard.rim_point`),
  take 12 % of their maximum life as physical damage (`FALL_DAMAGE`; not while invulnerable) and get the
  message "You fall through the void." With a `return_point` (e.g. a boss's arena centre) the rim point is on
  the side toward it, so a fall never throws the player outside an arena.
- **Enemies do not fall** (they float over it; the AI needs no new rule).
- `off_flag` makes it solid for good (an anchor chains the floor down).
- **Design use:** a beat to read: a corridor of slabs on alternating beats, a bridge whose middle drops out.

**Implementation:** `scripts/world/hazard.gd` (`gravity_well`, `crumble`, `well_strength`, `crush`, `bend`,
`void_at`, `crumble_step`, `fall_check`, `rim_point`; static `_wells`/`_crumbles` registries, no group
scans), `scripts/combat/projectile.gd` (bend), `LayoutHazard.kind` enum + `open_time` + preview,
`Boss.build_edge` / `spawn_pool` for `"crumble"` and `"gravity_well"`, `Enemy._death_hazard` look.
Tests: `tests/integration/test_rift_systems.gd`.

### 3.3 Rift anchors (switch style, FP-13c)
The Wayfinders' iron anchors (`Rift_Anchor`): a switch style that drives the anchor's chain taut. Each
anchored flag collapses the wells and steadies the crumbling ground that share it. No new door logic.

### 3.4 The Unmooring (event)
The Shattered Approach's central island tears loose. Event `shattered_approach_unmooring` (like the Last
Parade): two gravity wells open, the island's edge starts to crumble, three waves of voidspawn, rift stalkers
and void seers come over the broken bridges, then the switch "Drive the anchor" steadies the island and opens
the reward chest.

## 4. Areas

### 4.1 Meridian Watch (hub VI, level 26)
The Wayfinders' camp on the last solid cliff: tents and chain-winches round a great iron anchor, a beacon
burning ice-blue, the first drifting island chained to the cliff by a bridge. Waypoint, trader (Old Tamsin's
caravan), smith, shrine on the `Rift_Beacon`, stash, Wayfinder Sabeth, Corwen the chain-wright. Ground:
`rift_flagstone` in the camp, `rift_rock` beyond.

### 4.2 The Shattered Approach (outdoor, levels 26–27)
The mountain spur in pieces: large islands joined by stone bridges, broken bridges, wells in the gaps,
crystal clusters, the first impossible arches. Waypoint, the Unmooring. Two exits: the Drifting Isles (east)
and the Inverted Spire (down a stair that leads onto the underside of an island, north). One hidden ledge for
S6. Ground: `rift_rock`, `rift_crystal`, `rift_abyss` round the islands.

### 4.3 The Drifting Isles (outdoor, levels 27–28)
Small islands drifting in a slow ring, crumbling slabs between them on alternating beats. Three **rift
anchors** (switches, FP-13c anchor style) chain them still and dissolve the wells round the central isle.
**Kessra the Unmoored** (named rare Rift Stalker, +life, leaves a gravity well on each leap) drops
**the Lodestone** (quest item). One S6 ledge. Ground: `rift_rock`, `rift_abyss`.

### 4.4 The Inverted Spire (dungeon, level 28)
The Meridian Stair's tower, hanging upside down under an island: stairs on the ceiling, crumbling floors,
wells in the stairwells. Packs of shard sentinels, void seers and rift weavers. One S6 ledge. Ground:
`rift_flagstone`, `rift_crystal`.

### 4.5 The Bound Orbit (mini-boss, level 29)
The observatory's orrery hall, its brass rings still turning. **Vharos, the Bound Orbit** (`vharos`,
mini-boss, two phases): P1 `cleave`, `slam`, `leap`; P2: gravity-well pools under the player
(`pool_kind = "gravity_well"`), summons 3 voidspawn, `volley` of 7 shards. Drops **the Star-Chart** (quest
item). Placeholder model until its Meshy model exists.

### 4.6 The Void Heart (boss, level 30)
The crater where the fragment struck: a ring of floating platforms round a portal, the Architect's frame of
anchors and bridges overhead. The approach: two packs, a waypoint. The entry is the **Rift Gate**
(`Rift_Portal`): it needs **the Lodestone** **and** **the Star-Chart**: `required_item = "lodestone,star_chart"`.

**The Void Architect** (`void_architect`, boss, own model, accent colour magenta):

| Phase | Life | Patterns (existing) | Arena |
|---|---|---|---|
| 1 | 100–66 % | `cleave`, `cleave`, `slam`; `volley` (7 shards, 60°) at range | – |
| 2 | 66–33 % | `cleave`, `slam`, `volley`, `rifts` (4); `leap` at range | summons 2 **Rift Stalkers** at r 6; `pool_interval` 7 s: telegraphed **gravity wells** under the player (`pool_kind = "gravity_well"`) |
| 3 | < 33 % | `cleave`, `slam`, `volley` (11, 100°), `rifts` (6); `leap` at range; `speed_mult` 0.75 | `nova_interval` 10 s (r 7, "the frame tightens"); summons 3 voidspawn; `edge_kind = "crumble"`, `edge_radius` 12: **the Unmaking**, the arena's rim crumbles in three turns; `pool_kind = "crumble"`: the floor drops out under the player |

- Engaging seals the platform ring. Defeat sets `void_architect_defeated`, drops a guaranteed rare-or-better
  item and the unique of Q29, and opens the portal home to Meridian Watch.
- **The Unmaking, the well pools and the crumbling pools are built** (FP-13a):
  `BossPhaseData.edge_kind = "crumble"` → `Boss.build_edge()` puts 18 crumbling tiles round the ring on
  `EDGE_TURNS` (3) staggered beats, each returning a fallen player inward toward the arena centre;
  `pool_kind = "gravity_well"` leaves a pulling well (`WELL_PULL` 2.2) for `pool_time`;
  `pool_kind = "crumble"` drops the floor after the warning beat. Tested.

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `voidspawn` | Voidspawn | melee (fast) | a small hunched thing from the deep; comes in swarms; bleeding claws | reuse: Thornling HQ ×1.0, violet tint — placeholder, own Meshy model pending |
| `rift_stalker` | Rift Stalker | ravager (`RavagerBrain`) | a long-limbed hunter that leaps between islands; leap at 6–10 m, bleed | reuse: Reef Stalker HQ ×2.0, blue-violet tint |
| `void_seer` | Void Seer | ranged | a hooded watcher of the deep; magenta chaos bolts that poison | reuse: Tidecaller HQ ×1.9, violet tint — placeholder, own Meshy model pending |
| `shard_sentinel` | Shard Sentinel | knight (`KnightBrain`) | the Meridian Stair's crystal-grown guardian; shield and charge; heavy armour | reuse: Ashbound Knight HQ ×1.1, slate-violet tint — placeholder, own Meshy model pending |
| `collapsar` | Collapsar | melee (slow, area) | a swollen knot of folded space; slow circle slam; **leaves a gravity well** when it dies (r 3.5, 5 s) | reuse: Sporebloat HQ ×1.25, deep violet tint |
| `rift_weaver` | Rift Weaver | support | a Wayfinder lost to the Rift, weaving space for its kind; mends (20 %) and wards | reuse: Cultist (procedural), violet tint |
| `kessra` | Kessra the Unmoored | named rare | §4.3 (a Rift Stalker with modifiers, FP-13e) | – |
| `vharos` | Vharos, the Bound Orbit | boss (mini) | §4.5 | reuse: Slag Overseer HQ ×1.25, cold blue-brass tint — placeholder, own Meshy model pending (FP-13f, §14) |
| `void_architect` | The Void Architect | boss | §4.6 | reuse: Ash King HQ ×1.55, magenta tint — placeholder, own Meshy model pending (FP-13g, §14) |

**FP-13a implementation:** data in `data/enemies/<id>.tres`. No new models were generated (the brief
forbids Meshy in FP-13a/b): every regular enemy reuses a rigged model with `model_tint` and `model_scale`.
Their registry entries list the new ids as extra `targets`; the three that the plan wants as their own model
carry the `target_notes` "placeholder, own Meshy model pending (REGION_THE_RIFT 8.2)".
Tests: `tests/integration/test_rift_enemies.gd`.

**Resistances** (things of the deep shrug off chaos; fire burns the void away):
- voidspawn: chaos 50, cold 20, fire −30;
- rift stalkers: armour 90, chaos 40, cold 25, fire −30;
- void seers: chaos 60, cold 30, fire −25;
- shard sentinels: armour 230, chaos 35, cold 40, fire −25;
- collapsars: chaos 70, cold 20, fire −30;
- rift weavers: chaos 50, cold 25, fire −25.

Stats are a step above their City of Echoes counterparts (life ×1.1–1.2 base; damage +0.5–1 base) on top of
the per-level growth.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q25 Where the Sky Broke | Lamplighter Maren (after the Archivist) | enter Meridian Watch; talk to Wayfinder Sabeth | xp, flask |
| Q26 The Unmooring | Sabeth | enter the Shattered Approach; survive the Unmooring and drive the anchor (event) | xp, ash shards |
| Q27 Chain the Isles | Sabeth | drive the three rift anchors; defeat Kessra the Unmoored; hold the Lodestone | xp, passive point |
| Q28 The Upside-Down Stair | Sabeth | enter the Inverted Spire; defeat Vharos; hold the Star-Chart | xp, crafting recipe |
| Q29 The Architect | Sabeth | enter the Void Heart; defeat the Void Architect | xp, passive point, unique item |
| S6 Broken Links (side) | Corwen the chain-wright | recover the three lost anchor links (Approach, Isles, Spire) | gold, a support gem, a rare belt |

**NPCs:**
- **Wayfinder Sabeth** (`sabeth`, new `NpcDefinition`): leader of the Wayfinders, a coil of chain on her
  shoulder and an anchor-hook. Greeting, lore topics (the master surveyor, the fall, the Architect's frame,
  the stairs she sees), quest lines Q25–Q29.
- **Corwen the chain-wright** (`corwen`): forges the Wayfinders' anchors and gives S6.
- **Old Tamsin** trades at Meridian Watch; **Maren** gets a farewell line pointing east (Q25 giver).

**New unique items:**
- Q29 reward: **The Architect's Plumb**, an amulet. Adds chaos resistance and life; you are not pulled by
  gravity wells, and once every 8 s a hit you take opens a small well at the attacker's feet.
- Rare Architect drop: **Meridian**, a staff. Chaos spell damage; your projectiles curve toward the nearest
  enemy as if it were a well.
- Rare Vharos drop: **Bound Orbit**, a ring. Attack speed; three shards circle you and strike enemies that
  touch them.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Gravity wells | pull the player toward the eye, crush at the core, bend projectiles; enemies and bosses unaffected; `off_flag` | `Hazard.kind` "gravity_well", `Hazard.well_strength`/`crush`/`bend`, `Projectile`; `LayoutHazard.kind` | done (FP-13a) |
| Crumbling ground | solid → warn → open on a beat; the player falls (12 % life, back to the rim); enemies never fall | `Hazard.kind` "crumble", `crumble_step`, `fall_check`, `rim_point`, `return_point`; `LayoutHazard.open_time` | done (FP-13a) |
| Well on death | the Collapsar leaves a gravity well | `EnemyDefinition.death_hazard = "gravity_well"` | done (FP-13a) |
| The Unmaking | the boss arena rim crumbles on three staggered beats, falls land inward | `BossPhaseData.edge_kind = "crumble"`, `Boss.build_edge()` | done (FP-13a) |
| Well and crumble pools | the boss's timed pools as wells or dropping floor | `BossPhaseData.pool_kind = "gravity_well"` / `"crumble"`, `Boss.spawn_pool` | done (FP-13a) |
| Region lighting preset | deep blue starlight, magenta void light | `RegionComposition.RIFT` (+ `VOIDLIGHT`, `RIFTBLUE`), `kit_gallery.gd` `LIGHT=rift` | done (FP-13b) |
| Ground materials | void rock with lit fissures, crystal ground, star-field abyss | `GroundKit` ids, `build_ground.py` | done (FP-13b) |
| Anchor switch | a switch style that drives `Rift_Anchor`'s chain taut | `LayoutPoint.SwitchStyle.ANCHOR`, `Interactable.prepare_anchor`/`_drive_anchor` | done (FP-13c) |
| Rift gate | the boss gate opens on two items | `LayoutDoor.Model.RIFT` on `Rift_Portal`, `Door._build_rift` | done (FP-13c) |
| Ambience and music | "void", "orrery" beds | `MusicDirector.AMBIENCE` | "void" done (FP-13e); "orrery" FP-13f |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_rift_kit.py` — built (FP-13b)

21 pieces, each within the 5,000-triangle prop budget:

| Piece | Description | Collision |
|---|---|---|
| `Rift_Island_Large`, `Rift_Island_Small` | a floating island: a domed rock cap with a twisted root of stone, hanging crystals, chains to the ground; a small drifting shard | blocks, occluder; walk-through |
| `Rift_Rock`, `Rift_Wall`, `Rift_Debris` | a void-rock boulder with glowing fissures; a broken cliff wall; scattered floating shards | blocks; blocks, occluder; walk-through |
| `Rift_Crystal_Cluster`, `Rift_Crystal_Spire` | a cluster of magenta and blue crystals; a tall crystal spire | blocks |
| `Rift_Obelisk` | a rune-cut obsidian obelisk with a hovering capstone | blocks |
| `Rift_Spire_Alien` | a twisted alien spire with glowing veins | blocks, occluder |
| `Rift_Tendrils` | void tendrils rising from a crack | blocks |
| `Rift_Bridge`, `Rift_Bridge_Broken` | a stone bridge with parapets (walkable deck); the same, its middle fallen away | blocks the parapets; and the gap |
| `Rift_Arch_Impossible` | an arch that twists through itself, its keystone floating | blocks the piers |
| `Rift_Stairs` | stairs that rise and end in the air | blocks |
| `Rift_Platform_Fractured` | a fractured floor disc, pieces lifting (crumbling-ground dressing) | walk-through |
| `Rift_Portal` | a ring gate of obsidian and bronze with a swirling void membrane (the Rift Gate model) | blocks the frame |
| `Rift_Anchor` | a Wayfinder iron anchor with chain and a blue crystal (anchor switch, FP-13c) | blocks |
| `Rift_Orrery` | the observatory's brass orrery, rings round a crystal sun | blocks |
| `Rift_Beacon` | a Wayfinders' beacon in an open iron cage, burning blue (hub shrine) | blocks |
| `Rift_Gravity_Well` | a ring of floating stones round a dark eye (gravity-well dressing) | walk-through |
| `Rift_Column_Ruin` | a broken column of the Meridian Stair with a lathe capital | blocks |

- **Materials** (new library materials): RiftRock, RiftRockDark, RiftStone, RiftObsidian, RiftIron,
  RiftBronze, RiftTendril; emissive RiftCrystal (magenta), RiftCrystalBlue, RiftVoid (the portal membrane)
  and RiftRune.
- **Ground** (`build_ground.py`): `voidrock`, `riftcrystal` and `starfield` are new, each with an emission
  map; `GroundKit` ids `rift_rock`, `rift_crystal`, `rift_abyss`, `rift_flagstone`.
- **Tests:** `tests/integration/test_rift_kit.gd`; the generic kit checks in `test_ashmark_kit.gd` include
  `Rift_` with the 5k prop budget.

### 8.2 Generated (Meshy) — none in FP-13a/b

| Asset | Kind | Pipeline | Credits |
|---|---|---|---|
| Voidspawn | enemy | text-to-image reference → image_to_3d t2.5 (t-pose, 12k) → texture n1 → rig → 4 clips | ~38 (pending; placeholder reuse) |
| Void Seer | enemy | same (`Attack` = charged cast) | ~38 (pending; placeholder reuse) |
| Shard Sentinel | enemy | same | ~41 (pending; placeholder reuse) |
| Vharos | mini-boss | same, 6 clips | ~44 (pending; placeholder reuse, FP-13f) |
| The Void Architect | boss | same, 6 clips | ~44 (pending; placeholder reuse, FP-13g) |
| Wayfinder Sabeth | NPC (idle, talk) | same, 2 clips | ~27 (optional) |
| Ability, status and item icons | 2D | image-to-image | ~15 |
| **Region total** | | | **~250–280** |

The Rift Stalker, the Collapsar and the Rift Weaver keep their reused models (tinted) for good. FP-13a/b
spent no credits.

## 9. Build order (FP-13 sub-blocks)

1. **FP-13a:** this plan; gravity wells (pull, core, projectile bend), crumbling ground (beat, fall, rim
   return); boss `edge_kind "crumble"`, `pool_kind "gravity_well"`/`"crumble"`; the six regular enemies
   (reuses, registry targets). Tests.
2. **FP-13b:** the Rift kit (Blender, 21 pieces), the library materials, ground types, the RIFT light preset,
   catalog colliders, bake, gallery, tests.
3. **FP-13c:** the anchor switch style, the Rift Gate, the hub shrine on the beacon.
4. **FP-13d:** the hub Meridian Watch and the road from Lampwick Gate; Sabeth, Corwen.
5. **FP-13e:** the Shattered Approach (the Unmooring event) and the Drifting Isles (three anchors, Kessra →
   the Lodestone); ambience beds.
6. **FP-13f:** the Inverted Spire and the Bound Orbit + Vharos (2 phases → the Star-Chart); Meshy models for
   the three placeholder enemies.
7. **FP-13g:** the Void Heart and the Void Architect (Meshy, 3 phases: volley, well pools and stalker summons,
   the Unmaking).
8. **FP-13h:** quests Q25–Q29 and S6, NPC lines, the uniques. The region driver from Lampwick Gate through the
   Void Heart for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once (voidspawn swarms count);
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

Wells and crumbling ground keep static registries (`Hazard._wells`, `_crumbles`), so a projectile's bend
lookup and the player's fall check walk a short array, not a group. Keep at most 10 wells and 24 crumbling
slabs per area (the Unmaking's 18 tiles exist only during phase 3 of the boss fight). Each well has two
streak rings and one particle emitter; each crumbling slab one mesh and one line mesh. Crystals, runes and
the portal use emissive materials; at most 12 dynamic lights per area.

## 11. Acceptance
- [ ] All six areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q25–Q29 can be completed by the region driver from a character who has beaten the
  Nameless Archivist, for every class.
- [x] Gravity wells (pull, eye, core damage, projectile bend, enemies and bosses unmoved, `off_flag`) and
  crumbling ground (beat, warning, fall damage, rim return, enemies never fall, `off_flag`, the Unmaking,
  well and crumble pools) work and are tested.
- [x] The six regular enemies exist as data with region resistances and play on reused rigged models.
- [x] The Rift kit (21 pieces), its materials, ground types and light preset are built, baked, tested and
  rendered.
- [x] The dungeon plays through: crumbling floors, Vharos, the Star-Chart (FP-13f; the full play-through by the region driver is FP-13h).
- [x] The boss fight works: three phases, seal, reward, return (FP-13g; the Q29 unique is FP-13h).
- [ ] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.

## 12. As built (FP-13a/b, 2026-12-21)

**FP-13a – systems and enemies.**
- **Gravity wells** (`Hazard` kind `gravity_well`, in `PUSH_KINDS`, default flow 2.0):
  - `flow_at` pulls toward the centre, scaled by `well_strength(dist)` (0.5× at the rim to 1.5× at the eye);
    the existing push path carries the player and skips enemies;
  - the core (inner 30 % of the radius) deals `dps` chaos damage per tick through `crush()` (chaos
    resistance and damage-taken apply); wells never apply wet or sand-blind;
  - `Hazard.bend(pos, dir, speed, delta)` curves a projectile's direction toward every well it is inside;
    `Projectile` calls it after homing and re-aims its mesh;
  - look: two counter-rotating streak rings and a dark eye (`_build_swirl`), inward-spiralling motes,
    a magenta glow; `off_flag` puts it out with a ripple.
- **Crumbling ground** (`Hazard` kind `crumble`):
  - `crumble_step` runs solid → warn (`CRUMBLE_WARN` 1.4 s: cracks fade in, light ramps, the slab shudders,
    a "telegraph" sound) → open (`open_time`, default 3 s: the slab hides, a black void disc shows, "slam"
    sound and flash) → solid, on `period`/`phase`;
  - while open, `fall_check(player)` moves a player standing inside to `rim_point()` (the rim side toward
    `return_point` if set, else the nearest side; rectangles keep the player's position along that side),
    deals `FALL_DAMAGE` 12 % of max life as physical damage unless invulnerable, zeroes velocity and shows
    "You fall through the void.";
  - enemies are never moved or dropped; `Hazard.void_at(pos)` answers "is this open void" for later AI or
    pathing use; `off_flag` makes it solid.
- `LayoutHazard` gains the two kinds, `open_time`, and editor previews ("gravity well", "crumbling ground").
- **Boss:**
  - `pool_kind "gravity_well"` spawns a well (`WELL_PULL` 2.2); `pool_kind "crumble"` spawns a slab already
    in its warning beat (`UNMAKING_OPEN` 2.5 s open) that returns the player toward the arena centre;
  - `edge_kind "crumble"` builds the Unmaking: 18 crumbling tiles round the ring, `UNMAKING_PERIOD` 6 s, on
    `EDGE_TURNS` 3 staggered beats, each with `return_point = arena_center`;
  - bosses are never pulled (as with currents).
- **Enemies** (`data/enemies/`, table in §5): `voidspawn`, `rift_stalker`, `void_seer`, `shard_sentinel`,
  `collapsar`, `rift_weaver`.
  - All resist chaos (≥ 35 %) and are weak to fire (≤ −25 %); all tints lean blue-violet.
  - The Collapsar leaves a 5 s gravity well (r 3.5) when it dies; the seer's bolts poison; the weaver mends
    20 % and wards.
  - All play tinted reuses (`model_tint`/`model_scale`). The registry targets are:
    - `enm_thornling_hq` → voidspawn;
    - `enm_reef_stalker_hq` → rift stalker;
    - `enm_tidecaller_hq` → void seer;
    - `enm_ashbound_knight_hq` → shard sentinel;
    - `enm_sporebloat_hq` → collapsar.
  - Voidspawn, the seer and the sentinel carry the note "placeholder, own Meshy model pending". The rift
    weaver plays the Cultist fallback with a violet tint.
  - No Meshy calls were made.
- Tests: `test_rift_systems` (5) and `test_rift_enemies` (4).

**FP-13b – kit, ground, light.**
- `blender/environment/build_rift_kit.py` builds:
  - 21 `Rift_` pieces (§8.1, table in KIT_REFERENCE.md §2e), up to 4,960 triangles each (the bridge), all
    within the 5k prop budget;
  - 11 library materials: RiftRock and RiftRockDark (512 px rock), RiftStone (512 px plaster-cut stone),
    RiftObsidian, RiftIron, RiftBronze, RiftTendril, and emissive RiftCrystal (magenta), RiftCrystalBlue,
    RiftVoid (portal membrane) and RiftRune.
- Colliders, walk-throughs (small island, debris, fractured platform, gravity well) and occluders (large
  island, wall, alien spire) are in `KitCatalog`. The arch, the portal and the bridges block only at their
  piers, frames and parapets; the broken bridge's gap blocks. The flat meshes were baked; the other regions'
  bakes are unchanged.
- **Ground:**
  - `build_ground.py` textures, each with colour, normal and emission maps: `voidrock` (large Voronoi plates
    of dark rock, fine cracks, a fifth of the seams lit magenta), `riftcrystal` (rock with clumps of faceted
    magenta and blue crystal) and `starfield` (a dark star-field with faint nebula, for the abyss round the
    islands);
  - `GroundKit` ids: `rift_rock`, `rift_crystal`, `rift_abyss` (emissive, slow pulse) and `rift_flagstone`
    (the old cobble in cold blue-grey).
- **Light:**
  - `RegionComposition.RIFT` is a cold blue-white sun at −46° (0.8), deep blue ambient 0.42, near-black
    background and violet fog 0.012;
  - `VOIDLIGHT` (magenta) and `RIFTBLUE` (ice blue) are the light colours;
  - `kit_gallery.gd` renders with it under `LIGHT=rift`, on `rift_rock`.
- **Visual review** (contact sheet `documentation/asset_pipeline/img/rift_kit.jpg`, three rounds). Fixed:
  - the ground read too purple, with lit seams everywhere: larger plates, a fifth of the seams lit, darker
    rock; the ambient and fog were toned down;
  - the islands read as blobs or boxes: they now have a domed displaced cap, a twisted root, hanging crystals
    and chains to the ground;
  - the beacon's lamp was a black ball (now an open cage round the flame);
  - the ashlar stone read as a brick grid (now a plaster-cut pattern);
  - the column capital looked like a crate (now a lathe capital);
  - the crystals glowed flat-white (emission lowered to 2.4);
  - the alien spire was too dark (brighter material, glowing veins);
  - the portal membrane was flat (now swirl arms and a dark eye);
  - `rift_crystal` read as polka dots (now crystal clumps); `rift_abyss` was a bright cartoon nebula (now
    darker, with faint nebula).

  Still open:
  - `rift_abyss` is still a vivid floor up close; use it for the void beyond the islands, not under play;
  - the ground textures are tile-repetitive from high cameras (like the other regions').
- Tests: `test_rift_kit` (3). `test_ashmark_kit` now includes `ENV_Rift_*` with the 5k budget.

## 13. As built (FP-13c/d/e, 2026-12-25)

**FP-13c, the pieces.**
- *Anchor switch.* `LayoutPoint.SwitchStyle.ANCHOR` ("anchor") wears `Rift_Anchor` and uses the kit collider.
  - Undriven: the 52 chain links sag (`Interactable.anchor_sag`, up to 0.55 m mid-chain), the RAnStone* meshes are dark, and a faint magenta light flickers.
  - Driving it turns the stones blue, puts up a steady blue light (1.6, range 7) and tweens the links taut.
  - Its flag drops every hazard with that `off_flag`, the wells and the crumbling slabs included.
- *Rift Gate.* `LayoutDoor.Model.RIFT` uses `Rift_Portal`.
  - Shut: a dark ward fills the oval, the swirl (RPSwirl*, RPEye) hangs still and the magenta light is dim.
  - Opening fades the ward, raises the light to 2.4 and spins the swirl (`Door.rift_spinning()`).
  - It opens on flag(s) plus an item, like the Archive gate. Meant for FP-13g with the Lodestone and the Star-Chart.
- *Beacon shrine.* Any `Rift_*` shrine look gets a pulsing rift-blue light at 3.3 m.

**FP-13d, the hub and the road.**
- *Meridian Watch* (`meridian_watch`, level 26, hub of Region VI) is a camp across three joined islands.
  - It has the beacon shrine, a waypoint, the stash, Corwen's forge (smithy) and Old Tamsin's wagon (trader).
  - The anchor bridge runs east to the first isle, where the arch leads on to the Approach.
  - The lamplit road runs west back to Lampwick Gate.
  - NPCs: Wayfinder Sabeth (`sabeth`) at the bridge head and Corwen (`corwen`) at the forge. Both have greetings and topics but no quest lines; FP-13h adds them.
  - Spawns: `default`, `from_lampwick`, `from_approach`, `from_first_isle`.
- *Lampwick Gate's road east.* `_meridian_road()` is the last call in `lampwick.gd`.
  - A portal to `meridian_watch/from_lampwick`, with a lamp, a signpost, cobbles and the spawn `from_meridian`.
  - Gated by `nameless_archivist_defeated`.
  - The scene diff only adds nodes (the `MeridianRoad` group); the existing nodes keep their unique ids.
- Routing, the loading line "Region VI · The Rift", the loading art for all three areas, and the "void" ambience bed (a beating sub-drone, crystal chimes, a falling groan).

**FP-13e, the areas.** Both run on `RiftArea` (`scripts/world/rift_area.gd`). It points every crumbling slab's `return_point` at the nearest island centre, so a fall never drops the player beside a causeway. The layouts use `tools/layout/rift_isles.gd`:
- islands are circles of rock over the abyss, ringed by debris colliders;
- bridges and roads open gaps in the ring;
- causeways of crumbling slabs on alternating beats are walled at the sides.

- *The Shattered Approach* (`shattered_approach`, level 26; 132 m, eight islands, 50 monsters in 12 packs).
  - Gravity wells: one on the entry bridge and four by the packs. Two crumbling slabs on the north isle, plus the 5-slab causeway in the west.
  - *The Unmooring* (`shattered_approach_unmooring`, 3 waves of 7/8/9 over three bridges) starts on the central island. Its first wave opens two wells and an 8-tile crumbling rim. Each rim tile falls back towards the centre, and all of them hang on `shattered_approach_anchor`.
  - The anchor switch (`requires_flag` = the event flag) collapses them and drops the reward chest.
  - Also here: the waypoint, the hidden ledge (S6) with a chest beyond a bridge, and the exits east to the Isles and south to the Watch.
  - North stands the stair placeholder (SIGN) for the Inverted Spire, with spawn `from_spire`.
- *The Drifting Isles* (`drifting_isles`, level 27; 140 m; a ring of six isles at r 40 round a central isle; 52 monsters).
  - The ring alternates bridges with three 6-slab causeways. A spoke bridge runs from the entry to the centre.
  - Three anchors: `drifting_isles_anchor_east`, `drifting_isles_anchor_north`, `drifting_isles_anchor_west` (on the south-east, north and south-west isles). Each collapses its isle's well and steadies the next causeway.
  - When all three are driven, `drifting_isles_anchored` is set and the three crushing wells round the central isle collapse.
  - *Kessra the Unmoored* (encounter `kessra`) is a rare Rift Stalker with +1 modifier and +80 % more life. Each leap (the ravager charge) leaves a 5 m gravity well for 5 s. She sets `drifting_isles_kessra_defeated` and drops `lodestone` (new quest item).
  - Also here: the waypoint, the Wayfinders' sign, the hidden ledge (S6) with a chest, and the Void Heart ring placeholder (SIGN) with spawn `from_void_heart` north.

**Placeholders for FP-13f/g.**
- The Inverted Spire stair stands at screen (0, 51) on the Approach's north isle, next to spawn `from_spire`. Swap the SIGN for a PORTAL to `inverted_spire`.
- The Void Heart ring stands at screen (-3, 45.2) on the Isles' north isle, next to spawn `from_void_heart`. Swap the SIGN for a PORTAL, or a RIFT door on the Lodestone and the Star-Chart.

**Budgets.**
- Lights per area: 7, 6 and 3.
- Wells and slabs in the layout: 0/0, 5/7 and 6/18. The Unmooring adds 2 wells and 8 slabs at runtime.
- `tests/integration/test_rift_areas.gd` (6 tests) covers all of the above.

## 14. As built (FP-13f/g, 2026-12-25)

No Meshy calls were made. Both bosses play reused rigged models (registry `target_notes`: "placeholder, own Meshy
model pending"); the three placeholder regular enemies of §5 keep their reuses too. FP-13f/g did not touch
`data/quests`, NPC lines or uniques (FP-13h).

**Connections.**
- *The Shattered Approach:* the north isle's stair (screen (0, 50)) is now a PORTAL to `inverted_spire/from_approach`;
  the placeholder sign is gone. Spawn `from_spire` is unchanged.
- *The Drifting Isles:* the hanging ring on the north isle (screen (-3, 45.2), `Rift_Portal`) is now a PORTAL to
  `void_heart/from_isles`; the placeholder sign is gone. Spawn `from_void_heart` is unchanged. The ring itself is
  open; the Lodestone and the Star-Chart are asked for by the Rift Gate inside the Void Heart (§4.6).
- Both areas were recomposed with `--fresh`.

**Shared helper.** `tools/layout/rift_halls.gd` (extends `forge_dungeon.gd`): rooms and corridors walled with
`Rift_Wall` and `Rift_Column_Ruin`, `well()`, `slab()` (a rectangular crumbling slab lined up with the screen, dressed
with `Rift_Platform_Fractured`), `crystal()`. All three areas run on `RiftArea`.

**The Inverted Spire** (`inverted_spire`, level 28, hub `meridian_watch`, ambience `void`; 84 × 130 m).
- Five rooms one under the other (`InvertedSpire.ROOMS`): the stair foot (south), the Upturned Nave, the hidden
  ledge (west of the nave), the Stairwell Hall, the Orrery Stair (north).
- The stair foot: portal up to `shattered_approach/from_spire`, waypoint, beacon shrine (`Rift_Beacon`), a chalk
  sign, a small voidspawn pack.
- Crumbling floors: 14 slabs. The nave has a 3 × 2 checker of 5 m slabs on alternating beats; the side passage to
  the ledge is two slabs that cover the whole corridor; the Stairwell Hall has 4 and the Orrery Stair 2.
  `populate()` points every slab's `return_point` at its nearest room centre (`steady_falls`).
- Gravity wells: one in each of the three stairwells between the floors (4.5 m) and one in the heart of the
  Stairwell Hall (6 m).
- The hidden ledge (S6): a chest behind the crumbling passage, a 3-monster guard (weavers and seers, at least magic).
- 47 monsters in 10 packs: shard sentinels, void seers, rift weavers and voidspawn. None stand on a slab.
- The Orrery Stair: portal down to `bound_orbit/from_spire`.
- Spawns: `default`, `from_approach`, `from_orbit`; waypoint.

**The Bound Orbit** (`bound_orbit`, level 29; 60 × 82 m).
- South: the orrery stair back up to `inverted_spire/from_orbit`, waypoint, beacon shrine, a brass plate (sign), a
  5-monster pack at the hall's mouth.
- North: a ring of 17 `Rift_Wall` pieces (r 18) round the duel floor, the great `Rift_Orrery` (×1.8) at the north
  wall, two small orreries, two crystal spires, two anchors at the mouth.
- **Vharos, the Bound Orbit** (`vharos`, level 29 + 1):
  - Placeholder model: the Slag Overseer HQ (`bos_slag_overseer_hq`) at `model_scale` 1.25, cold blue-brass tint.
  - Stats: life 1150 + 150/level, physical, armour 220, chaos 50, cold 30, lightning 10, fire −25; bleeds.
  - Boss data: 5 loot rolls, a guaranteed rare, accent blue.
  - P1 (`vharos_p1`): `cleave`, `slam`, `leap`; `leap` at range.
  - P2 (`vharos_p2`, < 50 %): `cleave`, `slam`, `volley` (7, 60°); `volley` at range; speed 0.85; summons 3 voidspawn
    (r 4.5, real bodies, not echoes); `pool_kind "gravity_well"` every 6.5 s (r 2.4, 7 s).
  - Engaging seals the hall's mouth. The defeat sets **`vharos_defeated`**, drops **`star_chart`** (new quest item
    "The Star-Chart") and opens a portal to `meridian_watch/default` ("Return to Meridian Watch").
- Spawns: `default`, `from_spire`; waypoint.

**The Void Heart** (`void_heart`, level 30; 112 × 120 m; three islands, `VoidHeart.ISLES`/`RADII`).
- The entry isle: the hanging ring back to `drifting_isles/from_void_heart` (a `Rift_Portal` prop), the waypoint.
- The bridge to the approach isle carries a gravity well (5.5 m).
- The approach isle: beacon shrine, the Wayfinders' last marker (sign), two packs of 6 (sentinels, seers, weavers;
  stalkers, collapsars, voidspawn).
- The heart: a 21 m platform. **The Rift Gate** (`LayoutDoor.Model.RIFT`) stands on its south rim where the bridge
  lands: `required_item = "lodestone,star_chart"`, no flags. `VoidHeart.gate_ready()` is true with both items.
- Round the duel floor: four anchors (the Architect's frame), two crystal spires, the tear (a `Rift_Portal` ×1.5) at
  the north rim. Broken bridges and small islands float round it at 2.5–4 m height, with no colliders.
- **The Void Architect** (`void_architect`, level 30 + 1):
  - Placeholder model: the Ash King HQ (`bos_ash_king_hq`) at `model_scale` 1.55, magenta tint.
  - Stats: life 1650 + 185/level, chaos damage, armour 160, chaos 60, cold 35, lightning 10, fire −30; poisons.
  - Boss data: 9 loot rolls, a guaranteed rare, accent magenta.
  - Phases follow the §4.6 table exactly:
    - `void_architect_p1`: `cleave`, `cleave`, `slam`; volley 7 / 60° at range.
    - `void_architect_p2` (< 66 %): `cleave`, `slam`, `volley`, `rifts` (4); leap at range; speed 0.9; 2 rift
      stalkers at r 6; gravity-well pools every 7 s (r 2.4, 7 s).
    - `void_architect_p3` (< 33 %): `cleave`, `slam`, `volley` (11, 100°), `rifts` (6); leap at range; speed 0.75;
      nova every 10 s (r 7); 3 voidspawn; `edge_kind "crumble"` at `edge_radius` 12 (the Unmaking: 18 tiles at
      13.6 m, all on the platform, each returning inward); `pool_kind "crumble"` every 7 s (r 2.2, 6 s).
  - Engaging seals the gate. The defeat sets **`void_architect_defeated`** and opens a portal to
    `meridian_watch/default`. The Q29 unique is FP-13h.
- Spawns: `default`, `from_isles`; waypoint.

**Routing and look.**
- `SceneRouter.AREAS`: all three have `"hub": "meridian_watch"`. The loading screen's region line comes from the hub
  ("Region VI · The Rift").
- `Music.AMBIENCE`: `void` for all three.
- Loading art: `assets/ui/loading/inverted_spire.jpg`, `bound_orbit.jpg`, `void_heart.jpg`.
- Renders reviewed (game shots, arena stills, loading art). Fixed: a huge fractured platform under each boss read as
  a crumbling slab (removed); the first loading stills looked into the back of the entry arch (re-aimed).

**Ids for FP-13h.**
- Flags: `vharos_defeated`, `void_architect_defeated`.
- `boss_defeated` events: `vharos`, `void_architect`.
- Quest items: `star_chart` (new), `lodestone` (FP-13e).
- Spawns:
  - inverted_spire: `default`, `from_approach`, `from_orbit`
  - bound_orbit: `default`, `from_spire`
  - void_heart: `default`, `from_isles`
  - shattered_approach `from_spire` and drifting_isles `from_void_heart` (unchanged)
- Waypoints in all three areas. S6 ledge chest: in the Inverted Spire (screen (-33.5, 31.5)).

**Budgets.** Lights 7 / 5 / 6. Wells and slabs in the layouts: 4 / 14 (Spire), 0 / 0, 1 / 0. Enemies 47, 6 and 13
(plus fight summons). Perf rows in PERFORMANCE_BUDGETS.md.

**Tests.** `tests/integration/test_rift_depths.gd` (7 tests). `test_rift_areas.gd` now expects the two new portals
instead of the placeholder signs.

**Still open.**
- Own Meshy models for Vharos and the Void Architect (and for voidspawn, the void seer and the shard sentinel) are
  pending.
- The tower is not drawn upside down: "stairs on the ceiling" are hinted by broken `Rift_Stairs` flights only (props
  cannot be rolled).
- A crumbling slab still reads as a flat dark square under a round fractured platform until it falls (the FP-13a
  visual).

## 15. As built (FP-13h, 2026-12-25)

**Quests** (`data/quests/`). Region V's progression × 1.15; the plan's "gold" is paid in shards (the game has no
gold). As in Regions IV and V, Q27 and Q28 both follow Q26 and Q29 waits for both (the Rift Gate needs both items,
so either may come first).

| id | Giver → turn-in | Objectives (type:target) | Reward |
|---|---|---|---|
| `q25_where_the_sky_broke` | maren (after `q24_the_nameless`) → sabeth | enter:meridian_watch, talk:sabeth | 3 970 xp, life + mana flask |
| `q26_the_unmooring` | sabeth | enter:shattered_approach, event:shattered_approach_unmooring, interact:shattered_approach_anchor | 4 430 xp, 5 ash shards |
| `q27_chain_the_isles` | sabeth (after Q26) | interact:drifting_isles_anchor_east/north/west, event:drifting_isles_kessra_defeated, item:lodestone | 4 890 xp, 1 passive point |
| `q28_the_upside_down_stair` | sabeth (after Q26) | enter:inverted_spire, event:vharos_defeated, item:star_chart | 5 290 xp, recipe `smith_starcast` |
| `q29_the_architect` | sabeth (after Q27 + Q28) | enter:void_heart, kill_boss:void_architect | 7 275 xp, 1 passive point, `unique_architects_plumb` |
| `s6_broken_links` | corwen (after Q25) | interact:shattered_approach_link, drifting_isles_link, inverted_spire_link | 2 300 xp, 3 Shards of Fortune + 3 of Ascension, support gem Wandering Rift, a rare Leather Belt |

Every flag of §13/§14 is used as the area scripts set it, unchanged. S6 needed three new flags: the hidden ledges'
chests (§13/§14) had none. `RiftArea.link_chest(flag, at)` finds the layout's chest nearest the screen point (within
4 m), and opening it sets the flag and says "Among the hoard lies a length of anchor chain, a link stamped with
Corwen's mark." It is called from `populate()` in `shattered_approach.gd` (`shattered_approach_link`, the west
ledge), `drifting_isles.gd` (`drifting_isles_link`) and `inverted_spire.gd` (`inverted_spire_link`). No layout was
recomposed.

**NPCs:**
- Maren: only the Q25 lines (the Archive's last page is a star-chart with a line to the Meridian Stair; find the
  Wayfinders' leader). Nothing else of Region V was touched.
- Sabeth: the Q25 hand-in, every role of Q26–Q29, and greetings after `vharos_defeated` and
  `void_architect_defeated`.
- Corwen: the S6 lines and a greeting after the Architect.

**Recipe:** `smith_starcast` ("Starcast", locked, taught by Q28): +18 item levels, then rerolls values. It takes Rare
or Epic items and costs 3 primal fragments and 3 elemental cores.

**Uniques.** Original names and effects, wired in `LegendaryEffects`; icons rendered with
`blender/icons/render_item_icons.py` from new builders in `item_models.py` (`architects_plumb`, `meridian_staff`,
`bound_orbit_ring`).

| id | Slot | Effect | Source |
|---|---|---|---|
| `unique_architects_plumb` | amulet (35 % chaos res, 55 life) | `architects_plumb`: gravity wells cannot pull you (`Hazard.carry_all` asks `well_fast`; the crush still bites); once every 8 s a hit you take opens a small void well at the attacker's feet (a player-side chaos `ReactionZone`, 2.2 m, 3 s, 7 a tick) | Q29 |
| `unique_meridian` | staff (14–26 phys, 40 % inc. spell, 50 % inc. chaos, 15 % chaos res) | `meridian`: your projectiles curve towards the nearest enemy within 8 m as if it were a well (`Projectile` asks `meridian_bend` after `Hazard.bend`) | the Void Architect, 20 % |
| `unique_bound_orbit` | ring (12 % attack speed, 4–9 added phys) | `orbit_shards`: three shards circle you at 2 m; an enemy one touches takes 12 + 3 per level physical damage (each enemy at most every 0.6 s) | Vharos, 20 % |

**Tests:** `tests/integration/test_rift_quests.gd` (12 tests) covers:
- the quest data, its real ids, the as-built flags and the 1.15 × XP;
- the chain Q25–Q29 with its gating;
- S6, the link chests setting their flags, and the Starcast recipe;
- the NPC lines and greetings;
- the unique data and drop rates;
- each of the three effects.

**Region driver:** `tests/integration/region6_driver.gd` (`REGION=6`; `REGION_LEVEL` 25, `REGION_SLOT` 11), wired
in `tests/smoke_boot.gd`. It extends the Region V driver.
- Start state:
  - Q1–Q24 and S3–S5 are done, with the earlier regions' flags (`nameless_archivist_defeated` among them), quest
    items and waypoints;
  - the kit is the best of 40 item-level-24 rares and the Unwritten Name, plus 4 life and 4 mana flasks.
- The route:
  - Lampwick (Q25) → the lamplit road → Meridian Watch (Q25 in, Q26; S6 from Corwen);
  - the Shattered Approach: the Unmooring, the anchor, the reward chest; the west ledge's chest;
  - Meridian (Q26 in, Q27, Q28);
  - the Approach's waypoint → the Drifting Isles: the east anchor, the causeway to the north-east isle, the north
    anchor, the causeway to the north-west isle, the ledge's chest, the west anchor, the causeway to the south isle,
    Kessra, the Lodestone; Meridian (Q27 in);
  - the Approach's waypoint → the north isle's stair → the Inverted Spire: the ledge passage there and back, the
    floors down → the Bound Orbit: Vharos, the Star-Chart, home (Q28 and S6 in, Q29);
  - the Isles' waypoint → round the anchored ring → the Void Heart: the Rift Gate, the Void Architect, home (Q29 in).
- Every boss and named fight has a respawn route, and boss time is logged per boss (Vharos, the Architect).
- The final checks:
  - the Architect's Plumb, the rare belt and the Starcast recipe are received;
  - the run ends between level 27 and 31;
  - save/load gives a `SaveSnapshot` diff of "" with no repair notes;
  - after the load: 12 world flags, 6 quests, 6 waypoints, both quest items, the Plumb and the recipe.
- Crumbling ground and falls. The bot never walks a causeway before its anchor holds it. The Spire's ledge passage
  (two slabs that fill the corridor) is crossed by `_cross()`: it waits for the beat on which every slab on the line
  stays whole until the bot is past it, then walks straight. A fall brings the player up beyond the slab's rim; on the
  far side the crossing counts as made, on the near side it waits for the next beat. Falls are counted (`falls`), not
  failures. The Architect's Unmaking (phase 3) drops players by design, and most falls come from there.
- Driver walking on islands. The rims are walls except where a crossing lands, so:
  - the Isles' routes run along the centre lines between isle centres (`_line`);
  - each step is tested against the world and stops at a rim, a causeway wall or a bridge parapet. The loop bot
    sets its position outright, and at `LOOP_SPEED=4` it could otherwise come out on the void beyond a rim;
  - after three walks that gain nothing, `_fight_to` goes back to the route's previous point and heads on;
  - chests pick up only what lies near them (loot from a fight on another isle is no straight walk away);
  - the Void Heart's bridge well is crossed without stopping to fight (in its pull the bot fought at the crushing
    core, and its shots bent into the well), then the approach's packs are fought on solid rock.

**Loop results** (assisted, `LOOP_SPEED=4`, level 25 →):

| Class | Result | Deaths | Assists | Vharos | Architect | Kills | End level | Falls | Route |
|---|---|---|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 26 | 49.5 s | 71.3 s | 218 | 28 | 18 | 1 391 s |
| warrior | 0 failures | 0 | 14 | 88.7 s | 106.0 s | 217 | 28 | 43 | 1 159 s |
| runeknight | 0 failures | 0 | 14 | 68.6 s | 18.9 s | 218 | 28 | 27 | 1 127 s |
| arcanist | failed (over 3 deaths) | 4+ | – | – | – | – | – | – | – |
| ranger | failed (over 3 deaths) | 4+ | – | – | – | – | – | – | – |
| monk | failed (over 3 deaths) | 4+ | – | – | – | – | – | – | – |

- Every row is from the final driver. Every class that finished went from level 25 to 28, inside the planned band,
  so the quest XP needed no cut.
- Earlier versions of the driver also passed with 0 failures:
  - the arcanist, with 3 deaths, before the stuck-walk rescue;
  - the ranger, with 0 deaths and 42 assists, when the bot's step also stopped at monsters.
  Neither class finished on the final driver. Their deaths are in fights: low life (324–370) against the Approach's
  and the Isles' packs, and standing at the crushing core of a well on the Approach's central island (a run of
  `chaos 20–24` ticks with no other hits).
- Every falls count is a non-failure. Most come from the Architect's Unmaking.
- No blocked path, unreachable switch, wrong flag, lost reward or softlock was found in the game. The only game code
  changed is the three effects (`LegendaryEffects`, plus the hooks in `Hazard.carry_all` and `Projectile`) and
  `RiftArea.link_chest`.

**Open:**
- The Meshy models (Vharos, the Void Architect, three placeholder enemies) are still pending. FP-13 is marked
  COMPLETED with that part PENDING.
- Ranged and low-life classes (arcanist, ranger, monk) die more than three times on the assisted loop. A bot that
  stands its ground in a well's pull takes the crush every tick. A player would walk out; the bot's fight logic
  does not.
- The loop prints a death over and over once a run passes MAX_DEATHS. `loop_driver._clear` returns at once, and a
  caller looping on it spins without game time passing. This is pre-existing. `region6_driver._fight_to` guards
  against it, but other callers do not.
