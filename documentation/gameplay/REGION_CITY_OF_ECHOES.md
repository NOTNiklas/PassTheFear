# Region V – The City of Echoes (FP-12)

Master Plan §7 and §77 ("Region V produzieren"). *Theme: an abandoned metropolis and the manipulation of
memory. Illusions, copies of enemies, distortions of time, lost memories. Main boss: the Nameless Archivist.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the Ember Waste plan (REGION_EMBER_WASTE.md) and reuses its systems: the layout composer,
ground, packs, waypoints, switches, doors, events, hazards (now with stilled time), NPCs, quest objectives,
the region driver, regional hub respawn and the data-driven boss controller (`pool_kind`, `edge_kind`, and
now `summon_echo_time`). Levels 21–25 (Region IV ends at level 20).

## 1. Story frame (original)

The Ashfall did not burn the fifth fragment's land, nor make it grow, nor drain it, nor kindle it. Here it
*kept*.

- Long before the Ashfall, **Ostravel** was the greatest city of the north: marble avenues, clock towers,
  bridges over a slow grey river. Its rulers were the **Recorders**, an order of scribes who believed that
  nothing remembered is ever truly lost. Every birth, every bargain, every death was written into the
  **Great Archive** under the city's central dome, and the Recorders swore to forget nothing.
- The fifth fragment fell through the Archive's dome. Its power, *memory*, did what the Recorders had
  always asked of their books: it kept everything. It kept the last day of every citizen and plays it over
  and over. The streets are full of **echoes**, translucent shapes that walk to work, argue at market,
  fight and die, and rise to do it again.
- The last High Recorder took the fragment into their own hands to stop it. To make room for a city's
  memory they wrote their own name out of every book. They became **the Nameless Archivist**, who no
  longer remembers who they were and is rewriting Ostravel to match the one memory they still hold: the
  night the fragment fell. Where the Archivist's ink runs thin, time itself sticks: clocks stop, falling
  dust hangs in the air, and anything that walks into a **stilled** street slows to a crawl.
- After the Sunswallower falls, Forge-Speaker Idris finds a brass tablet in the temple's mould: a contract
  with "the Recorders of Ostravel" for a casting "to the measure written in the Archive". Someone in Ostravel
  knew where the fragments would land, and wrote it down (the "planted" thread from Regions II–IV, continued
  for FP-15). A caravan road runs north from Emberrest to **Lampwick Gate**, the city's last lit gatehouse.
- At Lampwick Gate, **Lamplighter Maren** and the last lamplighters keep their lamps burning day and night:
  in lamplight the echoes fade. Maren has walked the boulevards for years and has started to forget her own
  sister's face.

## 2. Area flow

```
  Emberrest (Region IV hub) ── the north road (after the Sunswallower) ──┐
                                                                         │
                       ┌─────────────────────────────────────────────────▼┐
                       │          Lampwick Gate (hub V)                   │  lvl 21  waypoint · trader · smith ·
                       │   the city's last lit gatehouse and plaza        │          shrine · stash · Maren · Pell
                       └───────────────────┬──────────────────────────────┘
                                           │ the lamplit gate
                       ┌───────────────────▼──────────────────────────────┐
                       │  The Hollow Boulevards (outdoor)                 │  lvl 21–22  echo citizens, stilled
                       │  waypoint · event "The Last Parade"              │             streets, fallen statues
                       └───────┬─────────────────────────────┬────────────┘
                               │                             │
            ┌──────────────────▼──────────┐   ┌──────────────▼─────────────────┐
            │ The Stopped Quarter (ruins) │   │ The Mirror Galleries (dungeon)  │  lvl 23
            │ lvl 22–23, three clock      │   │ stilled halls, mirror locks →   │
            │ hands, named Bellwarden     │   │ The Hall of Reflections (lvl 24)│
            │ Ossory → the Hour Key       │   │ mini-boss Selvane               │
            └──────────────────┬──────────┘   │ → the Silvered Eye              │
                               │              └──────────────┬─────────────────┘
                               │  needs the Hour Key + the Silvered Eye
                       ┌───────▼─────────────────────────────▼────────────┐
                       │ The Great Archive (boss)                          │  lvl 25
                       │ the Nameless Archivist                            │
                       └───────────────────────────────────────────────────┘
```

**Area ids:** `lampwick`, `hollow_boulevards`, `stopped_quarter`, `mirror_galleries`, `hall_of_reflections`,
`great_archive`. `SceneRouter.AREAS` entries carry `"hub": "lampwick"` (regional respawn, as in Regions II–IV).

**Way in:** Emberrest gets a north-road portal marked "Lampwick Gate". It needs the world flag
`sunswallower_defeated` and shows "The north road ends in a wall of grey haze while the Sun-Devourer burns."
until then. It is composed last in `emberrest.gd`, so the caravanserai's other placements do not move (the
FP-09e rule; the Region IV area files are otherwise untouched).

**Target time for a first play-through:** about 80–100 minutes.
- Lampwick Gate: 5 minutes;
- the Hollow Boulevards: 20;
- the Stopped Quarter: 20;
- the Mirror Galleries and the Hall of Reflections: 25;
- the Great Archive: 12.

## 3. Regional mechanics

Exactly two new mechanics: **echoes** and **stilled time**. Both are built in FP-12a. (Illusion walls that
vanish at a touch were considered and left out: two mechanics per region. Mirror illusions are dressing and
door styles in FP-12c, not a new system.)

### 3.1 Echoes — built (FP-12a)
The fragment keeps the last moment of whatever dies here.
- **Echo on death** (`EnemyDefinition.death_echo` 0–1, the chance): when such an enemy dies it may rise at
  once as an **echo** (`Enemy.become_echo()`): a translucent, pale-violet copy of itself that
  - has 30 % of its life (`Enemy.ECHO_LIFE`) and deals 40 % less damage (`ECHO_DAMAGE`);
  - lasts 5 s (`ECHO_TIME`), then fades out silently;
  - attacks at once: it repeats the blow it died on (its attack cooldown starts at zero, on the killer);
  - gives no experience, drops no loot and no quest collectible, leaves no death hazard and never echoes again.
- **Lightning scatters memory:** a killing blow of lightning leaves no echo (`last_damage_type`, like the
  Bloodwood's fire rule for Regrowth). The region's enemies all take extra lightning damage.
- **Look:** the model's materials turn translucent (alpha 0.45) with a pale-violet additive sheen
  (`CharacterVisual.set_ghost()`); a violet ring flashes where the echo rises; its life bar is shown.
- **Boss echoes:** `BossPhaseData.summon_echo_time` > 0 makes the phase's summons arrive as echoes that last
  that long (the Archivist calls up echoes of the Archive's wardens; Selvane splits into mirror copies).
- **Design use:** a pack of echo-bearing enemies fights for a few seconds longer than it looks; lightning
  builds clear them cleanly, everyone else learns to step back after a kill.

### 3.2 Stilled time — built (FP-12a)
Where the Archivist's memory runs thin, time sticks.
- **Stilled time** (`Hazard.kind = "time_slow"`, `LayoutHazard.kind = "time_slow"`): a round patch or
  rectangle where time has slowed. It does no damage.
  - Every body in it, the player and every ordinary enemy, is **Time-Slowed** (new status `timeslow`,
    `magnitude_kind "slow"`, 40 %, refreshed every 0.5 s for 1.5 s): it moves and acts slower.
  - **Projectiles** that fly through it crawl at 35 % speed (`Hazard.PROJECTILE_TIME`, read by
    `Projectile` through `Hazard.time_scale_at()`): a field is cover from an archer, and the player's own
    bolts stall in it too.
  - **Bosses are not slowed** (they are the ones bending time).
  - An `off_flag` dissolves it: restarting a clock (FP-12c clock switch) lets time run on.
- **Look:** a pale violet, low-alpha disc with a slowly turning ring of clock-hand marks, and big, almost
  still dust motes that hang in the air; a cool violet light.
- **Design use:** terrain, not a trap. A stilled crossroads makes melee packs crawl and ranged packs useless;
  a stilled corridor between two rooms is a choke where the player is slow too.

**Implementation:** `scripts/ai/enemy.gd` (`become_echo`, `ECHO_*`, `_rise_echo`), `EnemyDefinition.death_echo`,
`CharacterVisual.set_ghost()`, `scripts/world/hazard.gd` (`TIME_KINDS`, `TIMESLOW`, `PROJECTILE_TIME`,
`time_scale_at()`), `scripts/combat/projectile.gd` (time scale), `LayoutHazard.kind` enum + preview,
`data/status_effects/timeslow.tres` + icon, `BossPhaseData.summon_echo_time`, `Boss._summon`,
`Boss.build_edge` / `spawn_pool` for `"time_slow"`. Tests: `tests/integration/test_echo_systems.gd`.

### 3.3 Mirror locks (dungeon puzzle)
Doors in the Mirror Galleries are sealed by mirror locks: a door with two flags, each set by turning a
**mirror** to catch the lamplight (FP-12c: a switch style on `Echo_Mirror`, the frame turns and a beam of
light runs to the lock). Each turned mirror also dissolves the stilled time that shares its flag. No new
door logic: `LayoutDoor` with flags.

### 3.4 The Last Parade (event)
The Hollow Boulevards' central plaza is a ring of fallen statues round a dry fountain. Event
`hollow_boulevards_last_parade` (like the Red Wind): the city's last parade replays. Three stilled-time
patches settle on the plaza, three waves of hollow citizens, archive wardens and mirror shades march in
(most of them leave echoes), then the switch "Light the parade lamp" (a street lamp) dissolves the stilled
time and opens the reward chest.

## 4. Areas

### 4.1 Lampwick Gate (hub V, level 21)
A walled gatehouse plaza on the city's southern edge: a ring of lit street lamps, a dry fountain, a
bookbinder's stall under an arcade. Waypoint, trader (Old Tamsin's caravan once more), smith, shrine on the
`Echo_Fountain`, stash, Lamplighter Maren, Pell the bookbinder. Ground: `echo_cobble` in the plaza,
`echo_marble` under the arcade. The lamplit gate leads north.

### 4.2 The Hollow Boulevards (outdoor, levels 21–22)
Two grand avenues crossing at the parade plaza, lined with marble facades, colonnades and street lamps. Echo
citizens walk their last day. Stilled crossroads, a waypoint at the plaza, the Last Parade. A stone bridge over
the dry river. Two exits: the Stopped Quarter (east) and the Mirror Galleries (a stair down under a facade,
north). One hidden alcove for S5. Ground: `echo_cobble`, `echo_marble`, `echo_dust`.

### 4.3 The Stopped Quarter (ruins, levels 22–23)
The clockmakers' quarter: clock towers whose hands stopped at the moment the fragment fell, workshops of
spilled gears. The bell court is wrapped in stilled time; three **clock hands** (switches, FP-12c clock
style) restart the three towers and dissolve it. **Bellwarden Ossory** (named rare Archive Warden, +life,
a slowing aura) drops **the Hour Key** (quest item). One S5 alcove.
Ground: `echo_cobble`, `echo_dust`.

### 4.4 The Mirror Galleries (dungeon, level 23)
The Recorders' hall of portraits, every portrait a mirror: long galleries, stilled corridors, mirror locks.
Packs of mirror shades, memory weavers and echo scribes. One S5 alcove. Ground: `echo_marble`, `echo_dust`.

### 4.5 The Hall of Reflections (mini-boss, level 24)
A round hall of tall mirrors. **Selvane, the Mirrored Duke** (`selvane`, mini-boss, two phases): P1 `cleave`,
`slam`, `leap`; P2 splits: three Mirror Shade echoes (`summon_echo_time` 10 s) and stilled-time pools under the
player (`pool_kind = "time_slow"`). Drops **the Silvered Eye** (quest item). Placeholder model until its Meshy
model exists (the Ashbound Knight HQ rig ×2.1, silver tint, half-translucent; as built, §14).

### 4.6 The Great Archive (boss, level 25)
The domed archive under the broken roof: ring after ring of archive shelves, a reading floor of marble, a
great clock face fallen from the dome. The approach: two packs, a waypoint, the shelves. The entry is the
**Archive Gate** (`Echo_Arch`): it needs **the Hour Key** (item, from Bellwarden Ossory) **and** **the Silvered Eye** (item, from Selvane):
`required_item = "hour_key,silvered_eye"` (as built, §14).

**The Nameless Archivist** (`nameless_archivist`, boss, own model, accent colour pale violet):

| Phase | Life | Patterns (existing) | Arena |
|---|---|---|---|
| 1 | 100–66 % | `cleave`, `cleave`, `slam`; `volley` (7 torn pages, 60°) at range | – |
| 2 | 66–33 % | `cleave`, `slam`, `volley`, `rifts` (4); `leap` at range | summons 2 **echoes** of Archive Wardens at r 5 (`summon_echo_time` 14 s); `pool_interval` 7 s: telegraphed **stilled time** under the player (`pool_kind = "time_slow"`) |
| 3 | < 33 % | `cleave`, `slam`, `volley` (11, 100°), `rifts` (6); `leap` at range; `speed_mult` 0.75 | `nova_interval` 10 s (r 7, "the Archive forgets"); summons 3 Mirror Shade echoes; `edge_kind = "time_slow"`, `edge_radius` 12: **the still margin**, a ring of stilled time at the edge – the player who kites out there crawls while the edge damage bites |

- Engaging seals the archive floor. Defeat sets `nameless_archivist_defeated`, drops a guaranteed
  rare-or-better item and the unique of Q24, and opens the portal home to Lampwick Gate.
- **The still margin, the stilled pools and the echo summons are built** (FP-12a):
  `BossPhaseData.edge_kind = "time_slow"` → `Boss.build_edge()` puts 18 stilled-time pieces round the ring;
  `pool_kind = "time_slow"` leaves a stilled pool for `pool_time`; `summon_echo_time` turns summons into
  echoes. Tested.

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `hollow_citizen` | Hollow Citizen | melee | a citizen worn thin by repeating the same day; slow, chilling claws; **echoes** (60 %) | reuse: Drowned Courtier HQ ×1.95, ash-violet tint |
| `archive_warden` | Archive Warden | knight (`KnightBrain`) | the Recorders' marble-armoured guard; shield and charge; heavy armour | reuse: Ashbound Knight HQ ×1.05, marble tint — placeholder, own Meshy model pending |
| `memory_weaver` | Memory Weaver | ranged | a robed scribe that throws threads of stolen memory; cold bolts that **Time-Slow** | reuse: Tidecaller HQ ×1.9, violet tint — placeholder, own Meshy model pending |
| `clockwork_hound` | Clockwork Hound | ravager (`RavagerBrain`) | a bronze hunting machine of the clockmakers; leap at 6–10 m, bleed; fast | reuse: Reef Stalker HQ ×2.0, verdigris-bronze tint |
| `mirror_shade` | Mirror Shade | melee (fast) | a silvered reflection that stepped out of a mirror; always leaves an **echo** (100 %) | reuse: Skeleton HQ ×1.0, silver tint — placeholder, own Meshy model pending |
| `echo_scribe` | Echo Scribe | support | a Recorder still writing; mends (20 %) and wards its kind | reuse: Cultist (procedural), ink-violet tint |
| `selvane` | Selvane, the Mirrored Duke | boss (mini) | §4.5 | placeholder reuse, own Meshy model pending (FP-12f) |
| `nameless_archivist` | The Nameless Archivist | boss | §4.6 | placeholder reuse (Tidecaller HQ ×4.4, pale violet, half-translucent), own Meshy model pending (FP-12g) |

**FP-12a implementation:** data in `data/enemies/<id>.tres`. No new models were generated (the brief
forbids Meshy in FP-12a/b): every regular enemy reuses a rigged model with `model_tint` and `model_scale`.
Their registry entries list the new ids as extra `targets`; the three that the plan wants as their own model
carry the `target_notes` "placeholder, own Meshy model pending (REGION_CITY_OF_ECHOES 8.2)".
Tests: `tests/integration/test_echo_enemies.gd`.

**Resistances** (memory-things shrug off chaos and cold; lightning scatters them):
- hollow citizens: chaos 45, cold 25, lightning −30;
- archive wardens: armour 200, chaos 35, cold 20, lightning −25;
- memory weavers: chaos 40, cold 40, lightning −25;
- clockwork hounds: armour 95, chaos 30, fire 20, lightning −35 (bronze conducts);
- mirror shades: chaos 50, cold 20, lightning −30;
- echo scribes: chaos 40, cold 25, lightning −25.

Stats are a step above their Ember Waste counterparts (life ×1.1–1.2 base; damage +0.5–1 base) on top of
the per-level growth. Echo-bearers keep a little less life, because each fights twice.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q20 The Remembering City | Idris (after the Sunswallower) | enter Lampwick Gate; talk to Lamplighter Maren | xp, flask |
| Q21 The Last Parade | Maren | enter the Hollow Boulevards; survive the Last Parade and light the parade lamp (event) | xp, ash shards |
| Q22 The Stopped Hours | Maren | restart the three clock hands; defeat Bellwarden Ossory; hold the Hour Key | xp, passive point |
| Q23 Through the Glass | Maren | enter the Mirror Galleries; open both mirror locks; defeat Selvane; hold the Silvered Eye | xp, crafting recipe |
| Q24 The Nameless | Maren | enter the Great Archive; defeat the Nameless Archivist | xp, passive point, unique item |
| S5 What Was Forgotten (side) | Pell the bookbinder | find the three lost memories (Boulevards, Quarter, Galleries) | gold, a support gem, a rare ring |

**NPCs:**
- **Lamplighter Maren** (`maren`, new `NpcDefinition`): the last lamplighters' warden, a long pole and a
  lamp always lit. Greeting, lore topics (the Recorders, the night the fragment fell, the Archivist's lost
  name, her sister), quest lines Q20–Q24. Model: the villager NPC set with a soot-and-violet tint, or a Meshy
  NPC (§8.2).
- **Pell the bookbinder** (`pell`): sells at Lampwick Gate and gives S5; he rebinds what the city forgot.
- **Old Tamsin** trades at Lampwick Gate; **Idris** gets a farewell line pointing north (Q20 giver).

**New unique items:**
- Q24 reward: **The Unwritten Name**, an amulet. Adds chaos resistance and mana; once every 6 s a kill leaves
  an allied echo of the slain for 4 s, and you cannot be Time-Slowed.
- Rare Archivist drop: **Last Page**, a sceptre. Cold spell damage; every fourth spell repeats as an echo at
  50 % damage.
- Rare Selvane drop: **The Duke's Reflection**, a buckler. Block chance; blocking a hit leaves a mirror echo
  of you that taunts nearby enemies for 2 s.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Echoes | a dying enemy may rise as a short-lived translucent copy; lightning prevents it | `EnemyDefinition.death_echo`, `Enemy.become_echo`, `CharacterVisual.set_ghost` | done (FP-12a) |
| Echo summons | a boss phase's summons arrive as echoes | `BossPhaseData.summon_echo_time`, `Boss._summon` | done (FP-12a) |
| Stilled time | slows bodies (Time-Slowed) and projectiles; bosses unaffected; `off_flag` | `Hazard.kind` "time_slow", `Hazard.time_scale_at`, `Projectile`; `LayoutHazard.kind` | done (FP-12a) |
| Time-Slowed status | moves and acts 40 % slower | `timeslow.tres` (`magnitude_kind "slow"`) + icon | done (FP-12a) |
| Still margin | the boss arena edge becomes a ring of stilled time | `BossPhaseData.edge_kind = "time_slow"`, `Boss.build_edge()` | done (FP-12a) |
| Stilled pools | the boss's timed pools as stilled time | `BossPhaseData.pool_kind = "time_slow"`, `Boss.spawn_pool` | done (FP-12a) |
| Region lighting preset | cool dusk, violet memory light | `RegionComposition.ECHOES` (+ `MEMORY`), `kit_gallery.gd` `LIGHT=echoes` | done (FP-12b) |
| Ground materials | city cobble, veined marble, archive dust | `GroundKit` ids, `build_ground.py` | done (FP-12b) |
| Clock switch | a switch style that turns `Echo_Clock_Gears` and dissolves stilled time | `LayoutPoint.SwitchStyle.CLOCK`, `Interactable.rig_clock` | done (FP-12c) |
| Mirror switch | a switch style that turns `Echo_Mirror` to catch the light | `LayoutPoint.SwitchStyle.MIRROR`, `Interactable.rig_mirror` | done (FP-12c) |
| Street-lamp switch | a dark `Echo_Street_Lamp` the player lights (warm flame) | `LayoutPoint.SwitchStyle.LAMP` | done (FP-12c) |
| Archive gate | the archive gate opens on flag + item | `LayoutDoor.Model.ARCHIVE` on `Echo_Arch`, `Door._build_archive` | done (FP-12c) |
| Player-only hazard | a stilling hazard that slows the player but not enemies (Ossory's aura) | `Hazard.player_only` | done (FP-12e) |
| Ambience and music | "city", "clocks" (FP-12e); "mirrors" (Galleries, Hall), "stacks" (Great Archive; "archive" is the Tide Archive's bed) (FP-12f/g) | `MusicDirector.AMBIENCE` | done (FP-12e/f/g) |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_echo_kit.py` — built (FP-12b)

21 pieces, each within the 5,000-triangle prop budget:

| Piece | Description | Collision |
|---|---|---|
| `Echo_Facade`, `Echo_Facade_Ruin` | a marble townhouse front, two storeys of tall windows, pilasters and a cornice; a ruin with a walkable breach | blocks, occluder |
| `Echo_Colonnade` | three fluted columns under an entablature (walk between them) | blocks the columns |
| `Echo_Column_Broken` | a column stump with its fallen drums | blocks |
| `Echo_Arch` | a triumphal street arch with a clock medallion (walkable passage; the Archive Gate model) | blocks the piers |
| `Echo_Stairs` | broad marble steps with balustrade cheeks | walkable |
| `Echo_Balustrade` | a run of marble balusters and rail | blocks |
| `Echo_Bridge` | a stone bridge span with balustrades (walkable deck) | walkable |
| `Echo_Clock_Tower` | a slender clock tower with four glowing dials, a belfry and a spire | blocks, occluder |
| `Echo_Clock_Gears` | a great clockwork of meshed bronze gears in an iron frame (clock switch, FP-12c) | blocks |
| `Echo_Archive_Shelf` | a tall archive bookcase with books, scrolls and a ladder | blocks, occluder |
| `Echo_Lectern` | a reading lectern with an open book and a memory candle (lore, switch) | blocks |
| `Echo_Statue`, `Echo_Statue_Fallen` | a hooded Recorder with a book and no face; its toppled head | blocks |
| `Echo_Street_Lamp` | an iron street lamp, its glass lit cool white (the lamplighters') | blocks |
| `Echo_Mirror`, `Echo_Mirror_Shards` | a tall cracked mirror in a bronze frame (mirror switch, FP-12c); its shards | blocks; walk-through |
| `Echo_Memory_Crystal` | a cluster of glowing violet memory crystals out of broken paving | blocks |
| `Echo_Fountain` | a dry fountain, basin and figure (hub shrine) | blocks |
| `Echo_Rubble` | fallen masonry, books and paper | walk-through |
| `Echo_Time_Rift` | a cracked paving ring with floating stones (stilled-time ground dressing) | walk-through |

- **Materials** (new library materials): EchoMarble, EchoMarbleDark, EchoSlate, EchoBronze, EchoIron,
  EchoPaper, EchoLeather, EchoWood, EchoMirror; emissive EchoMemory (violet), EchoLamp (cool white) and
  EchoDial (pale clock glass).
- **Ground** (`build_ground.py`): `citycobble`, `marble` and `dust` are new; `GroundKit` ids `echo_cobble`,
  `echo_marble`, `echo_dust`, `echo_flagstone`.
- **Tests:** `tests/integration/test_echo_kit.gd`; the generic kit checks in `test_ashmark_kit.gd` include
  `Echo_` with the 5k prop budget.

### 8.2 Generated (Meshy) — none in FP-12a/b

| Asset | Kind | Pipeline | Credits |
|---|---|---|---|
| Archive Warden | enemy | text-to-image reference → image_to_3d t2.5 (t-pose, 12k) → texture n1 → rig → 4 clips | ~41 (pending; placeholder reuse) |
| Memory Weaver | enemy | same (`Attack` = charged cast) | ~38 (pending; placeholder reuse) |
| Mirror Shade | enemy | same | ~38 (pending; placeholder reuse) |
| Selvane | mini-boss | same, 6 clips | ~44 (pending) |
| The Nameless Archivist | boss | same, 6 clips | ~44 (pending) |
| Lamplighter Maren | NPC (idle, talk) | same, 2 clips | ~27 (optional) |
| Ability, status and item icons | 2D | image-to-image | ~15 |
| **Region total** | | | **~250–280** |

Hollow Citizen, Clockwork Hound and Echo Scribe keep their reused models (tinted) for good. FP-12a/b spent
no credits.

## 9. Build order (FP-12 sub-blocks)

1. **FP-12a:** this plan; echoes (death echo, echo summons, lightning rule), stilled time (bodies, projectiles,
   Time-Slowed); boss `edge_kind "time_slow"`, `pool_kind "time_slow"`, `summon_echo_time`; the six regular
   enemies (reuses, registry targets). Tests.
2. **FP-12b:** the City of Echoes kit (Blender, 21 pieces), the library materials, ground types, the ECHOES
   light preset, catalog colliders, bake, gallery, tests.
3. **FP-12c:** the clock and mirror switch styles, the Archive Gate, the hub shrine on the fountain.
4. **FP-12d:** the hub Lampwick Gate and the north road from Emberrest; Maren, Pell.
5. **FP-12e:** the Hollow Boulevards (stilled crossroads, the Last Parade event) and the Stopped Quarter (three
   clock hands, Bellwarden Ossory → the Hour Key); ambience beds.
6. **FP-12f:** the Mirror Galleries and the Hall of Reflections (stilled corridors, mirror locks) + Selvane
   (2 phases → the Silvered Eye); Meshy models for the three placeholder enemies.
7. **FP-12g:** the Great Archive and the Nameless Archivist (Meshy, 3 phases: volley, stilled pools, echo
   summons, still-margin edge).
8. **FP-12h:** quests Q20–Q24 and S5, NPC lines, the uniques. The region driver from Emberrest through the
   Great Archive for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once (echoes count: a pack of echo-bearers can briefly double);
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

Echoes are ordinary enemies for 5 s: their translucent materials are per-kind copies (cached like tints), so
a wave of echoes adds no material churn, but transparent skinned meshes do not batch; keep echo-bearing packs
at most 6 strong. Stilled time costs one group scan per hazard per frame (like currents) plus one cheap
lookup per projectile per frame while any field exists: keep at most 12 stilled-time hazards per area (the
still margin's 18 pieces exist only during phase 3 of the boss fight). Lamps and memory crystals use emissive
materials; at most 12 dynamic lights per area.

## 11. Acceptance
- [x] All six areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q20–Q24 can be completed by the region driver from a character who has beaten the
  Sunswallower, for every class.
- [x] Echoes (death echo, life, damage, time, no rewards, lightning rule, echo summons) and stilled time
  (bodies, projectiles, bosses unaffected, `off_flag`, still margin, stilled pools) work and are tested.
- [x] The six regular enemies exist as data with region resistances and play on reused rigged models.
- [x] The City of Echoes kit (21 pieces), its materials, ground types and light preset are built, baked,
  tested and rendered.
- [x] The dungeon plays through: mirror locks, Selvane, the Silvered Eye.
- [x] The boss fight works: three phases, seal, reward, return.
- [ ] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.

## 12. As built (FP-12a/b, 2026-12-19)

**FP-12a – systems and enemies.**
- **Echoes** (`Enemy`, `EnemyDefinition.death_echo`): a dying enemy with `death_echo > 0` rolls that chance and
  rises again on the spot as an echo, aggroed on its killer. Bosses, minions and echoes never leave echoes, and
  a lightning killing blow scatters the memory (no echo). `Enemy.become_echo(time)` gives an echo `ECHO_LIFE`
  (30 %) of its life (a `set_more` source) and 40 % less damage (`ECHO_DAMAGE`), and makes it translucent
  violet (`CharacterVisual.set_ghost`: cached per-surface alpha copies, no shadows). An echo fades after
  `ECHO_TIME` 5 s and gives no rewards when it falls.
- **Stilled time** (`Hazard` kind `time_slow`, `TIME_KINDS`):
  - each tick it applies the new `timeslow` status (`slow` 0.4, "Time-Slowed", own icon
    `assets/ui/icons/statuses/timeslow.png`) to the player and to non-boss enemies inside;
  - projectiles crossing a field move at `PROJECTILE_TIME` (35 %) speed, through
    `Hazard.time_scale_at(pos)` in `Projectile`;
  - looks: violet glow, near-still dust motes, a slowly turning ring of clock ticks;
  - `off_flag` stills it, with a violet ring when it goes out;
  - `LayoutHazard` exposes the kind ("stilled time").
- **Boss:**
  - `BossPhaseData.summon_echo_time > 0` turns a phase's summons into echoes; `Boss._summon` now returns them;
  - `pool_kind "time_slow"` spawns stilled-time pools;
  - `edge_kind "time_slow"` builds the still margin, an 18-piece ring of stilled time.
- **Enemies** (`data/enemies/`, table in §5): `hollow_citizen`, `archive_warden`, `memory_weaver`,
  `clockwork_hound`, `mirror_shade`, `echo_scribe`.
  - All resist chaos (≥ 30 %) and are weak to lightning (≤ −25 %).
  - The hollow citizen (60 %) and the mirror shade (100 %) leave echoes. The weaver's bolts apply `timeslow`.
  - All play tinted reuses (`model_tint`/`model_scale`). The registry targets are:
    - `enm_skeleton_hq` → mirror shade;
    - `enm_ashbound_knight_hq` → archive warden;
    - `enm_tidecaller_hq` → memory weaver;
    - `enm_drowned_courtier_hq` → hollow citizen;
    - `enm_reef_stalker_hq` → clockwork hound.
  - The shade, the warden and the weaver carry the note "placeholder, own Meshy model pending". The echo scribe
    plays the Cultist fallback with a violet tint.
  - No Meshy calls were made.
- Tests: `test_echo_systems` (5) and `test_echo_enemies` (4).

**FP-12b – kit, ground, light.**
- `blender/environment/build_echo_kit.py` builds:
  - 21 `Echo_` pieces (§8.1, table in KIT_REFERENCE.md §2d), about 270 to 4,960 triangles each, all within
    the 5k prop budget;
  - 12 library materials: EchoMarble (512 px ashlar), EchoMarbleDark, EchoSlate, EchoBronze, EchoIron,
    EchoPaper, EchoLeather, EchoWood, EchoMirror (faintly self-lit so it reads as silvered glass without
    reflection probes), and emissive EchoMemory (violet), EchoLamp (cool white) and EchoDial.
- Colliders, walk-throughs (shards, rubble, time rift) and occluders are in `KitCatalog`. The arch, the ruined
  facade, the colonnade and the bridge block only at their masonry. The flat meshes were baked; the other
  regions' bakes are unchanged.
- **Ground:**
  - `build_ground.py` textures: `citycobble` (granite setts in bent running bond), `marble` (veined slabs with
    slate corner squares) and `dust` (grey powder with half-buried pages);
  - `GroundKit` ids: `echo_cobble`, `echo_marble`, `echo_dust` and `echo_flagstone` (the old cobble in cool
    grey).
- **Light:**
  - `RegionComposition.ECHOES` is a low blue-white sun at −40° (0.85), violet-grey ambient 0.5 and grey
    fog 0.014;
  - `MEMORY` (violet) and `LAMPLIGHT` (cool white) are the light colours;
  - `kit_gallery.gd` renders with it under `LIGHT=echoes`, on `echo_cobble`.
- **Visual review** (contact sheet `documentation/asset_pipeline/img/echo_kit.jpg`, two rounds). Fixed after
  the first round:
  - the whole set and the setts were too blue, so the ambient, the sun and the sett tint were desaturated;
  - the mirrors rendered black (metallic with nothing to reflect);
  - the lectern's stem was invisible (an open lathe) and its desk sloped away from the reader;
  - the fallen statue read as loose blobs, so it is now the whole hooded figure lying on its back.

  Still open:
  - the clock movement's wheels read a little busy behind their frame;
  - the standing statue's hood is plain from the game camera.
- Tests: `test_echo_kit` (3). `test_ashmark_kit` now includes `ENV_Echo_*` with the 5k budget.

## 13. As built (FP-12c/d/e, 2026-12-20)

**FP-12c – switch, door and shrine styles.**
- **Clock switch** (`LayoutPoint.SwitchStyle.CLOCK`, prompt "Restart the clockwork", model `Echo_Clock_Gears`):
  `Interactable.rig_clock` gathers the movement's three gear wheels under pivots `Wheel0–2` on their arbors and
  the pendulum's rod and bob under `Pendulum`. Stopped, a faint violet `ClockLight`; restarted, the wheels turn
  at their own rates, the pendulum swings, the light goes warm (`clock_running()`), a bell and a ring.
- **Mirror switch** (`MIRROR`, "Turn the mirror to the light", `Echo_Mirror`): `rig_mirror` pivots the glass,
  frame and backing (`Glass`), which leans forward (`MIRROR_TILT`) and stares at the floor. Turned, it swings
  upright and throws a 7 m beam of lamplight ahead (`Beam`, `MirrorLight`; `mirror_lit()`).
- **Street-lamp switch** (`LAMP`, "Light the street lamp", `Echo_Street_Lamp`): dark glass until lit; lit, a
  warm flickering `LampLight` (`lamp_lit()`).
- All three build in their done state when the flag is already set, carry the kit collider, and (like the
  forge valve) go out of the "interactable" group once used. Any hazard whose `off_flag` is the switch's flag
  runs on – a clock, mirror or lamp dissolves stilled time.
- **Archive gate** (`LayoutDoor.Model.ARCHIVE` on `Echo_Arch`): two bronze lattice leaves with rosettes and a
  violet veil of stilled air (`Veil`) in the passage; the arch's clock hands are gathered under `ClockHands`;
  a dim `ArchiveLight` medallion. Opening (flags + item), the leaves slide `ARCHIVE_SLIDE` m into the piers,
  the veil fades, the hands run three turns and the medallion lights.
- **Fountain shrine** (`AreaBase.shrine` with an `Echo_` look): the dry fountain's Recorder holds up a warm
  lamp (`ECHO_LAMP_WARM`) that breathes slowly.
- `Hazard.player_only` (FP-12e): a pushing or stilling hazard that acts on the player alone.

**FP-12d – Lampwick Gate and the north road.**
- `scripts/world/lampwick.gd`, `tools/layout/areas/lampwick.gd` (48 × 56 m, 124 markers): the last lit plaza
  of the city, ringed by townhouse fronts (camera fade). The fountain shrine in the middle with eight street
  lamps, every other one lit; the north gate (`Echo_Arch`, lamplighters' board) to the Hollow Boulevards; the
  west arcade (colonnade) with Pell's stall, a lectern and archive shelves; the smithy east; the trader's wagon
  (Old Tamsin) south-west; the stash and a brazier south-east; the waypoint and Lamplighter Maren by the south
  road; a clock tower and a statue as landmarks. Grounds: setts, flagstone paths, marble under the arcade.
  Light: ECHOES with lower sun and ambient so the warm lamps carry the plaza.
- NPCs: `maren` (Lamplighter Maren, Warden of the Last Lamplighters; greetings change with
  `hollow_boulevards_parade_lamp` and `stopped_quarter_ossory_defeated`) and `pell` (Pell, bookbinder). Their
  quest lines are FP-12h.
- Emberrest's north road (`emberrest.gd`, composed last: the caravanserai's other markers keep their places
  and ids): a portal to `lampwick`/`from_emberrest` that needs `sunswallower_defeated` ("The north road ends in
  a wall of grey haze while the Sun-Devourer burns."), a street lamp, a signpost, spawn `from_lampwick`.
- Routing: `SceneRouter.AREAS` lampwick (21, hub), hollow_boulevards (21), stopped_quarter (22), all with
  `"hub": "lampwick"`; the loading screen's region line "Region V · The City of Echoes"; loading art for all
  three (`assets/ui/loading/`).
- Ambience (`MusicDirector`): `city` (wind between the fronts, a far murmur of voices, a distant bell) for
  Lampwick and the Boulevards; `clocks` (ticks, tocks, a low drone) for the Stopped Quarter.

**FP-12e – the Hollow Boulevards and the Stopped Quarter.**
- `tools/layout/echo_city.gd`: shared city helpers. Blocks are screen rectangles; `build_blocks` faces every
  exposed edge with `Echo_Facade`/`Echo_Facade_Ruin` (fade, kit colliders) and fills big blocks with dust,
  rubble and memory crystals; `lamp`/`lamp_row` (lit ones get a warm light), `balustrade`, `stilled` (an
  `Echo_Time_Rift`, a dust patch and a `time_slow` field).
- **The Hollow Boulevards** (`hollow_boulevards`, 124 × 130 m, 403 markers): two 14 m avenues crossing at the
  parade plaza, an 8 m ring road, the dry river and its bridge.
  - Stilled crossroads south and north (permanent) and west (`hollow_boulevards_west_lamp`, its street lamp).
  - **The Last Parade** (`hollow_boulevards_last_parade`, radius 12 at the fountain): when it starts three
    stilled fields settle on the plaza (`ParadeStill`), then three waves of three groups march in down the west,
    north and east avenues (citizens, shades, wardens, weavers). Won, the parade lamp can be lit
    (`hollow_boulevards_parade_lamp`, a lamp switch that needs the event flag): the fields run on and the reward
    chest appears. Re-entering after a win with the lamp dark rebuilds the fields.
  - Hidden alcove (S5): an iron gate in a courtyard arch on the north-west ring road, opened by the mirror
    across the street (`hollow_boulevards_alcove`); two chests, a guard pack of shades and weavers.
  - Exits: Lampwick Gate (south, `from_boulevards`), the Stopped Quarter (east, `from_boulevards`), the Mirror
    Galleries stair (north: a sign until FP-12f, spawn `from_galleries`). Waypoint on the plaza.
  - 11 packs + the alcove guard: 53 monsters; 6 dynamic lights; at most 6 stilled fields at once.
- **The Stopped Quarter** (`stopped_quarter`, 112 × 112 m, 299 markers): a street from the west (the way in)
  to the east, a lane south and a narrower one north to the bell court.
  - Three tower courts off the streets, each a clock tower with a clock hand (clock switch) before it:
    `stopped_quarter_hand_west`, `_south`, `_east`. Each lets the stilled field in its street run on.
  - All three set `stopped_quarter_time_restarted` (the area script, also on entry): the bell court's three
    stilled fields run on, and its archive gate (flags: the three hands) opens.
  - **Bellwarden Ossory** (encounter `bellwarden_ossory`): a rare Archive Warden named "Bellwarden Ossory",
    one extra modifier, +70 % more life (`set_more "ossory"`), and an 8 m aura of stilled time that walks with
    him and slows only the player (`Hazard.player_only`); it goes out when he falls. His defeat sets
    `stopped_quarter_ossory_defeated` and drops the **Hour Key** (`hour_key`). Crew of five wardens, hounds
    and scribes.
  - Hidden workshop (S5): an iron shutter off the south lane, opened by the clockwork at the lane's end
    (`stopped_quarter_alcove`); two chests; a guard pack at the lane's end.
  - A permanent stilled field at the east street's end under a fallen tower.
  - Exits: the Hollow Boulevards (west, `from_quarter`); past the bell court the road to the Great Archive (a
    sign until FP-12g, spawn `from_archive`). No waypoint (the Boulevards' plaza is one street away).
  - 11 packs, Ossory's crew, the lane guard and Ossory: 57 monsters; 9 dynamic lights; 7 stilled fields.
- Rendered and checked by eye (game camera and top view); fixes made: the bell tower moved off the archive
  road, tower courts' towers and hands clear of the fronts, spawn facings, grounds aligned to the screen grid.
- Tests: `test_echo_areas` (8).
- Not in FP-12c/d/e: Selvane, the Nameless Archivist, the Mirror Galleries, the Hall of Reflections, the
  Great Archive, quests Q20–Q24 and S5's quest text.

## 14. As built (FP-12f/g, 2026-12-20)

**Shared.** `tools/layout/echo_halls.gd` (extends `forge_dungeon.gd`): indoor Echo rooms walled with
`Echo_Facade` and `Echo_Column_Broken` corners; `lamp` (an `Echo_Street_Lamp`, lit ones carry a warm
`ECHO_LAMP_WARM` light), `stilled` (a time rift, a dust patch and a `time_slow` field with an optional
`off_flag`), `wall_mirror` (decor) and `mirror_switch` (`SwitchStyle.MIRROR`). Look: `ECHOES` with indoor
ambient 0.72 and sun 0.45, violet memory lights on the crystals, warm lamps at every landing.

**FP-12f – the Mirror Galleries** (`mirror_galleries`, level 23, 100 × 128 m, 315 markers).
- Rooms (screen north = up): stair foot (the way in from the Boulevards), portrait hall, west and east
  galleries, the reflecting gallery behind the **Portrait Door**, the scriptorium west of it, the reliquary
  east of it (S5), the glass stair behind the **Glass Door**.
- Four mirror switches: `mirror_galleries_mirror_west`, `_east` (the Portrait Door), `_scriptorium`, `_north`
  (the Glass Door). Each mirror's turn also lets the stilled field guarding it run on (`off_flag`).
  Both doors are `ARCHIVE` gates on their two mirror flags. The area script sets
  `mirror_galleries_lock_portrait` / `mirror_galleries_lock_glass` when both mirrors of a lock are turned, on
  entry as well, with a message.
- S5 alcove: a small hidden mirror in the scriptorium's shelves (`mirror_galleries_alcove`) opens the
  reliquary's iron door: two chests.
- 10 stilled fields, 12 dynamic lights, 9 packs (43 monsters: mirror shades, memory weavers, echo scribes,
  hollow citizens, archive wardens). Waypoint at the stair foot.
- Exits: up to the Hollow Boulevards (`hollow_boulevards`/`from_galleries`; spawns here `default`,
  `from_boulevards`), down the glass stair to the Hall (`hall_of_reflections`/`from_galleries`; spawn here
  `from_hall`). The Boulevards' north sign at (0, 58.5) is now that portal.

**FP-12f – the Hall of Reflections** (`hall_of_reflections`, level 24).
- An entry room (spawns `default`, `from_galleries`, waypoint, fountain shrine, a pack) and a round hall
  (radius 17.5) of 18 fronts with a tall mirror (`Echo_Mirror` ×1.35) before every other one, memory
  crystals, a statue, lamps; marble floor.
- **Selvane, the Mirrored Duke** (`selvane`; `data/enemies`, `data/bosses`, `data/boss_phases/selvane_p1–2`),
  level + 1, seals the hall mouth. P1 `cleave`, `slam`, `leap`. P2 (50 %): three Mirror Shade echoes (r 4.5,
  `summon_echo_time` 10 s), stilled pools under the player (`pool_kind "time_slow"`, every 6 s, r 2.2, 8 s),
  speed ×0.85. Immune to taunt and Time-Slowed.
- The area script makes him silver and half-translucent (`set_ghost(Color(1.2, 1.28, 1.45), 0.72)`).
- Defeat: `selvane_defeated`, the **Silvered Eye** (`silvered_eye`, new quest item), a guaranteed rare, the
  portal to `lampwick`/`default`. Placeholder model: the Ashbound Knight HQ rig ×2.1, silver tint
  (`assets/asset_registry.json` target `enemy:selvane`, "placeholder, own Meshy model pending").

**FP-12g – the Great Archive** (`great_archive`, level 25, 64 × 100 m).
- The approach from the Stopped Quarter (spawns `default`, `from_quarter`, waypoint, a fountain shrine):
  four rows of archive shelves, lecterns, lamps, two packs (`stacks_low`, `stacks_high`). The Quarter's archive
  road sign at (0, 53) is now the portal here (spawn there `from_archive`, with a lit lamp).
- The **Archive Gate** (`ARCHIVE` on `Echo_Arch`), `required_item = "hour_key,silvered_eye"`: both items are
  needed; either alone leaves it shut. `GreatArchive.gate_ready()` reports it.
- The hall: radius 20, 20 fronts (every fourth a ruin with rubble and a shelf behind it), shelves round the
  rim, clock gears, lecterns, crystals, a time rift at the centre, marble floor; 9 dynamic lights.
- **The Nameless Archivist** (`nameless_archivist`, phases `nameless_archivist_p1–3`) as in §4.6:
  P2 (66 %) two Archive Warden echoes (14 s) and stilled pools (7 s, r 2.2, 9 s); P3 (33 %) three Mirror Shade
  echoes, the nova (10 s, r 7) and the still margin (`edge_kind "time_slow"`, `edge_radius` 12, 18 pieces).
  Immune to taunt, Time-Slowed and chill. The area script makes it pale violet and half-translucent.
- Defeat: `nameless_archivist_defeated`, the boss loot (8 rolls, guaranteed rare), the portal to
  `lampwick`/`default`. Placeholder model: the Tidecaller HQ rig ×4.4, pale violet (target
  `enemy:nameless_archivist`). The Q24 unique is FP-12h.

**Routing, sound, art.** `SceneRouter.AREAS`: `mirror_galleries` (23), `hall_of_reflections` (24),
`great_archive` (25), all `"hub": "lampwick"`. Ambience `mirrors` (a glassy shimmer, a far crack of glass, the hush of a long hall) for
the Galleries and the Hall, `stacks` (a deep slow clock, pages turning, a choir-like drone) for the Archive. Loading art for
all three (`assets/ui/loading/`).

**Checked.** Every area rendered with `area_shots` (game camera and top view) and checked by eye; fixes made:
marble corridor floors instead of flagstone, marble centres in both round halls, more shelves and cobble on
the archive approach, Selvane's silver lifted so he reads as a mirror ghost, both bosses scaled up, a lamp on
the Quarter's archive road, the hidden mirror moved clear of a shelf. Tests: `test_mirror_galleries` (6),
`test_great_archive` (4); `test_echo_areas` updated for the new Quarter portal.

**Not in FP-12f/g:** own Meshy models for Selvane and the Archivist; quests Q20–Q24, S5's quest text, the
NPC lines and the uniques (FP-12h).

## 15. As built (FP-12h, 2026-12-25)

**Quests** (`data/quests/`). Region IV's progression × 1.15; the plan's "gold" is paid in shards (the game has no
gold). One change from §6: Q22 and Q23 both follow Q21 and Q24 waits for both, as Q17/Q18/Q19 do in Region IV
(the Archive Gate needs both items, so either may come first).

| id | Giver → turn-in | Objectives (type:target) | Reward |
|---|---|---|---|
| `q20_remembering_city` | idris (after `q19_sun_devourer`) → maren | enter:lampwick, talk:maren | 3 450 xp, life + mana flask |
| `q21_last_parade` | maren | enter:hollow_boulevards, event:hollow_boulevards_last_parade, interact:hollow_boulevards_parade_lamp | 3 850 xp, 4 ash shards |
| `q22_stopped_hours` | maren (after Q21) | interact:stopped_quarter_hand_west/south/east, event:stopped_quarter_ossory_defeated, item:hour_key | 4 250 xp, 1 passive point |
| `q23_through_the_glass` | maren (after Q21) | enter:mirror_galleries, interact:mirror_galleries_lock_portrait, interact:mirror_galleries_lock_glass, event:selvane_defeated, item:silvered_eye | 4 600 xp, recipe `smith_mirrorcast` |
| `q24_the_nameless` | maren (after Q22 + Q23) | enter:great_archive, kill_boss:nameless_archivist | 6 325 xp, 1 passive point, `unique_unwritten_name` |
| `s5_what_was_forgotten` | pell (after Q20) | interact:hollow_boulevards_alcove, stopped_quarter_alcove, mirror_galleries_alcove | 2 000 xp, 3 Shards of Fortune + 2 of Ascension, support gem Twin Echo, a rare Iron Ring |

Every flag is the one the area scripts set (§13/§14), unchanged. As with every objective of these types, a flag,
item, area or boss kill gained before a quest starts still counts.

**NPCs:**
- Idris: the Q20 offer ("a city the caravans stopped visiting… Ostravel") and farewell; nothing else of Region IV
  was touched.
- Maren: lines for Q20–Q24 (the Q20 hand-in, then every role of Q21–Q24); new greetings after
  `selvane_defeated` and `nameless_archivist_defeated` (after the two from FP-12d).
- Pell: the S5 lines and a greeting after the Archivist.
- Tamsin is unchanged (no quest in the plan).

**Recipe:** `smith_mirrorcast` ("Mirrorcast", locked, taught by Q23). It adds +15 item levels, then rerolls values.
It takes Rare or Epic items and costs 2 primal fragments and 3 elemental cores.

**Uniques.** Original names and effects, wired in `LegendaryEffects`; icons rendered with
`blender/icons/render_item_icons.py` from new builders in `item_models.py` (`unwritten_locket`, `last_page`,
`dukes_reflection`).

| id | Slot | Effect | Source |
|---|---|---|---|
| `unique_unwritten_name` | amulet (30 % chaos res, 45 mana, 35 life) | `unwritten_name`: you cannot be Time-Slowed (`blocks_status`); once every 6 s of game time a kill raises the slain (not a boss, echo or minion) as an allied echo for 4 s (a temporary minion through `Minions.raise`, then `Enemy.become_echo`) | Q24 |
| `unique_last_page` | wand (6–11 phys, 35 % inc. spell, 40 % inc. cold, 30 mana) | `last_page`: every fourth spell hit is written again: the target takes 50 % of the hit's damage once more as cold (the echo never counts) | the Nameless Archivist, 20 % |
| `unique_dukes_reflection` | shield (120 armour, 30 % block, 40 life, 20 % cold res) | `dukes_reflection`: a block sends the blow back: the attacker takes the blocked hit's damage as physical, and enemies within 4 m are Taunted onto you for 2 s (bosses ignore the taunt) | Selvane, 20 % |

**Tests:** `tests/integration/test_echo_quests.gd` (10 tests) covers:
- the quest data, its real ids, the as-built flags (read from the area scripts) and the 1.15 × XP;
- the chain Q20–Q24 with its gating;
- S5 and the Mirrorcast recipe;
- the NPC lines and greetings;
- the unique data and drop rates;
- each of the three effects.

**Region driver:** `tests/integration/region5_driver.gd` (`REGION=5`; `REGION_LEVEL` 21, `REGION_SLOT` 10), wired
in `tests/smoke_boot.gd`. It extends the Region IV driver.
- Start state:
  - Q1–Q19, S3 and S4 are done, with the earlier regions' flags (`sunswallower_defeated` among them), quest items
    and waypoints;
  - the kit is the best of 40 item-level-19 rares and the Crown of the Devoured Sun, plus 4 life and 4 mana flasks.
- The route:
  - Emberrest (Q20) → the north road → Lampwick Gate (Q20 in, Q21, S5 from Pell);
  - the Boulevards: the Last Parade, the parade lamp, the reward chest; the alcove's mirror and its two chests;
  - Lampwick (Q21 in, Q22, Q23);
  - the Boulevards' waypoint → the Stopped Quarter: the west and south clocks, the workshop's clockwork and its
    chests, the east clock (`stopped_quarter_time_restarted`), the archive gate, Bellwarden Ossory, the Hour Key;
  - Lampwick (Q22 in);
  - the Boulevards' waypoint → the Mirror Galleries: the west and east mirrors (`mirror_galleries_lock_portrait`),
    the reflecting gallery's and the scriptorium's mirrors (`mirror_galleries_lock_glass`), the hidden mirror and
    the reliquary, the glass stair;
  - the Hall of Reflections: Selvane, the Silvered Eye, the portal home (Q23 and S5 in, Q24);
  - the Boulevards' waypoint → the Stopped Quarter → the archive road → the Great Archive: the Archive Gate (both
    items), the Nameless Archivist, home (Q24 in).
- Every boss and named fight has a respawn `_route`, and boss time is logged per boss (Ossory, Selvane, the
  Archivist).
- The final checks:
  - the Unwritten Name, the rare ring and the Mirrorcast recipe are received;
  - the run ends between level 23 and 27;
  - save/load gives a `SaveSnapshot` diff of "" with no repair notes;
  - after the load: 18 world flags, 6 quests, 5 waypoints, both quest items, the Unwritten Name and the recipe.

**Loop results** (assisted, `LOOP_SPEED=4`, level 21 →):

| Class | Result | Deaths | Assists | Ossory | Selvane | Archivist | Kills | End level | Route |
|---|---|---|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 1 | 25.3 s | 38.9 s | 23.9 s | 214 | 25 | 999 s |
| arcanist ¹ | 0 failures | 1 | 14 | 18.7 s | 23.7 s | 18.0 s | 219 | 25 | 2 040 s |
| ranger ¹ | 0 failures | 0 | 21 | 50.3 s | 21.2 s | 29.4 s | 219 | 25 | 2 240 s |

¹ Before the driver's loot fix below (the warden's first run was the same: 0 failures, 2 223 s).

- Every class ends at level 25 from 21, as planned, so the quest XP needed no cut.
- **Driver fix: the walk to far loot.** After the Mirror Galleries' reliquary, `_open_chests_near` picks up every
  item lying anywhere in the area, and the bot's straight walk to loot left in the portrait hall pressed it into
  walls for about 400 game seconds (20 s per item). `_loot_memory` now opens the hidden room's chests and picks up
  only what lies within 6 m of them; the warden's route fell from 2 223 s to 999 s.
- No blocked path, unreachable switch, wrong flag, lost reward or softlock was found. The arcanist's one death
  (life 307) was early on the Boulevards and the run went on from the respawn route.
- No game code was changed apart from the three effects in `LegendaryEffects`.

**Open:**
- The Meshy models (Selvane, the Nameless Archivist, three placeholder enemies) are still pending; FP-12 is marked
  COMPLETED with that part PENDING.
- Only three of the classes were looped (the brief asked for the warden and two more).
- The arcanist and the ranger lean on assists (14 and 21 refills).
