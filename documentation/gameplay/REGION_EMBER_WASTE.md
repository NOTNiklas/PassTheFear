# Region IV – The Ember Waste (FP-11)

Master Plan §7 and §77 ("Region IV produzieren"). *Theme: a burnt desert of glass dunes and basalt, the
brass ruins of a forge civilisation, a buried sun-temple. Sandstorms, heat vents, forge fire. Main boss:
the Sun-Devourer.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the Sunken Crown plan (REGION_SUNKEN_CROWN.md) and reuses its systems: the layout composer,
ground, packs, waypoints, switches, doors, events, hazards (now with sandstorm and heat vent), NPCs, quest
objectives, the region driver, regional hub respawn and the data-driven boss controller (`pool_kind`,
`edge_kind`). Levels 16–20 (Region III ends at level 15).

## 1. Story frame (original)

The Ashfall drowned nothing here and grew nothing. Here it *kindled*.

- Long before the Ashfall, the **Brasswright Concord** worked the desert from **Kel Ammaran**, a city of
  forges built around a sun-temple. Its smith-priests believed the sun was a furnace to be fed, and fed
  it: gold, brass, at the end their own. When the last high smith tried to forge a second sun beneath
  the temple, the sky answered with fire and the Concord burnt to glass in a day.
- The fourth fragment fell into the temple's crucible. Its power, *the will to make*, reached the thing
  the high smith had been forging: a hollow brass god, half-finished, hungry. It woke as **the
  Sunswallower**, the Sun-Devourer, and its hunger draws the heat of the waste into the temple.
  Its breath is the red wind; its pulse is the vents.
- The Concord's forges started again on their own. Brass sentinels walk their old rounds, cinder
  constructs hammer at nothing, and sun-acolytes, desert folk who found the temple, now tend its fires.
- After the Drowned Emperor falls, Tide-Reader Oriel tells the Ash-born that the tide-mages traded with
  a forge city across the southern sands, and that the bay's sky has burned orange on the horizon since
  the Ashfall. A salt road leads from Saltmere to **Emberrest**, a caravanserai at the edge of the waste.
- At Emberrest, **Forge-Speaker Idris**, the last apprentice of the Concord's line, says the brass god's
  mould was cast centuries ago "to a measure the Concord never chose": the fragment's landing place was
  prepared for it (the "planted" thread from Regions II and III, continued for FP-15).

## 2. Area flow

```
  Saltmere Landing (Region III hub) ── salt road (after the Emperor) ──┐
                                                                       │
                       ┌───────────────────────────────────────────────▼┐
                       │        Emberrest Caravanserai (hub IV)         │  lvl 16  waypoint · trader · smith ·
                       │   a walled caravan stop on a basalt shelf      │          shrine · stash · Idris
                       └───────────────────┬────────────────────────────┘
                                           │ the dune gate
                       ┌───────────────────▼────────────────────────────┐
                       │  The Glass Dunes (outdoor)                      │  lvl 16–17  sandstorms, glass
                       │  waypoint · event "The Red Wind"                │             shards, wyrm bones
                       └───────┬─────────────────────────────┬───────────┘
                               │                             │
            ┌──────────────────▼──────────┐   ┌──────────────▼─────────────────┐
            │ The Brass Graveyard (ruins) │   │ The Underforge (dungeon)        │  lvl 18
            │ lvl 17–18, three forge      │   │ heat vents, forge locks →       │
            │ valves, named Foreman Vask  │   │ The Crucible Deep (lvl 19)      │
            │ → the Sun Gear              │   │ mini-boss Anvilheart            │
            └──────────────────┬──────────┘   │ → the Heart Ingot               │
                               │              └──────────────┬─────────────────┘
                               │  needs the Sun Gear + the Heart Ingot
                       ┌───────▼─────────────────────────────▼──────────┐
                       │ The Sun Temple (boss)                           │  lvl 20
                       │ the Sunswallower, the Sun-Devourer              │
                       └─────────────────────────────────────────────────┘
```

**Area ids:** `emberrest`, `glass_dunes`, `brass_graveyard`, `underforge`, `crucible_deep`, `sun_temple`.
`SceneRouter.AREAS` entries carry `"hub": "emberrest"` (regional respawn, as in Regions II and III).

**Way in:** Saltmere Landing gets a salt-road portal marked "Emberrest". It needs the world flag
`drowned_emperor_defeated` and shows "The salt road is lost in the red haze while the Emperor reigns."
until then. It is composed last in `saltmere.gd`, so the village's other placements do not move (the
FP-09e rule; the Region III area files are otherwise untouched).

**Target time for a first play-through:** about 75–95 minutes.
- Emberrest: 5 minutes;
- the Glass Dunes: 20;
- the Brass Graveyard: 20;
- the Underforge and the Crucible Deep: 25;
- the Sun Temple: 10.

## 3. Regional mechanics

Exactly two new mechanics: **sandstorms** and **heat vents** (with forge fire, which reuses the existing
`burn` hazard). Both are built in FP-11a.

### 3.1 Sandstorms — built (FP-11a)
The red wind blows down the dune valleys and through the ruined streets.
- **Sandstorm** (`Hazard.kind = "sandstorm"`, `LayoutHazard.kind = "sandstorm"`): a band, round patch or
  rectangle of driven sand. It does no damage. Every physics frame it pushes the player and every ordinary
  enemy in it along its forward axis (the node's −Z; the marker's Y rotation aims it) at `flow` m/s.
  Default 2 m/s, a gust lane 3–4.
- It uses the currents' code path (`Hazard.PUSH_KINDS` = current, whirlpool, sandstorm):
  `move_and_collide`, so walls, columns and closed doors stop bodies. **Bosses stand fast.**
- **Sand-Blinded** (new status `sandblind`, `magnitude_kind = "miss_chance"`): standing in the storm
  refreshes a 1.5 s blind (re-applied every 0.5 s). A blinded body's **attacks** miss 30 % of the time
  ("Missed"). Spells, damage over time and hazards are not affected. It hits enemies too: a storm makes
  a melee pack fumble, and a caster build shrugs it off.
- **Wind valves:** a sandstorm with an `off_flag` dies down when the flag is set (a lever now; FP-11c gives
  it the forge-valve switch style). The Brass Graveyard's three valves still the storm that hides
  Foreman Vask's yard.
- **Look:** big, slow, non-additive dust motes (up to 3 m) in the hazard's local space, sand-coloured;
  the patch decal is a pale, low-alpha haze.
- **Design use:** like currents, terrain rather than traps: a storm lane pushes the player off a straight
  line, drives packs into a pinch, and in the boss fight drives the player in from the edge.

### 3.2 Heat vents and forge fire — built (FP-11a)
Under the waste the Concord's forges still breathe.
- **Heat vent** (`kind = "heat_vent"`): a grate that erupts on a beat. Every `period` seconds (default 4,
  `phase` shifts the beat so rows of vents can take turns), it glows for **1.2 s** first, then erupts:
  one hit of `dps × 2.5` fire damage (reduced by fire resistance) and a burn, **to the player only**.
  Enemies are not hurt: vents are the player's problem to read.
- The telegraph is an additive ring that brightens with the warning; smoke rises all the time. Tests can
  drive it with `vent_step(delta)`; `eruptions` and `vent_hits` count.
- An `off_flag` closes the vent (forge locks in the Underforge).
- **Forge fire** is the existing `burn` hazard on lava channels and pools (`Waste_Lava_Channel`,
  `Waste_Lava_Pool`), and the **Cinder Husk** bursts into a 4 s burn patch on death
  (`death_hazard = "burn"`), now with an orange death flash.

**Implementation:** `scripts/world/hazard.gd` (`PUSH_KINDS`, `DEFAULT_FLOW`, `period`, `phase`, `WARN`,
`ERUPT_MULT`, `SANDBLIND`, `vent_warning()`, `vent_step()`, `erupt()`), `LayoutHazard.kind` enum +
`period`/`phase` exports with a preview, `data/status_effects/sandblind.tres`,
`StatusController.miss_chance()`, the miss roll in `DamageService.apply_hit` (attacks only, before
evasion). Tests: `tests/integration/test_ember_systems.gd` (6 tests).

### 3.3 Forge locks (dungeon puzzle)
Doors in the Underforge are sealed by forge locks: a door with two or three flags, each set by turning a
**forge valve** (FP-11c: a switch style on `Waste_Valve`, the wheel turns and the matching heat vents close
through their `off_flag`). No new door logic: `LayoutDoor` with flags.

### 3.4 The Red Wind (event)
The Glass Dunes' central bowl is a ring of wyrm ribs. Event `glass_dunes_red_wind` (like the Turning Tide):
three sandstorm lanes rise and turn round the bowl, three waves of cinder constructs and dune stalkers
come out of the sand, then the switch "Bank the wind-forge" (a valve) stills the storm and opens the
reward chest.

## 4. Areas

### 4.1 Emberrest Caravanserai (hub IV, level 16)
A walled caravan stop on a basalt shelf above the dunes: awnings, a well, a forge shrine. Waypoint, trader
(Old Tamsin's caravan once more), smith, shrine on the `Waste_Forge_Furnace`, stash, Idris. Ground:
`sun_flagstone` in the yard, `dune_sand` outside the walls. The dune gate leads south.

### 4.2 The Glass Dunes (outdoor, levels 16–17)
A wide dune sea with basalt ridges, obsidian glass fields and the bones of a sand-wyrm. Sandstorm lanes in
the valleys, a waypoint at the wyrm's skull, the Red Wind event in the rib bowl. Two exits: the Brass
Graveyard (east) and the Underforge (a basalt stair down, south). One hidden alcove for S4.
Ground: `dune_sand`, `waste_ash`, `basalt`.

### 4.3 The Brass Graveyard (ruins, levels 17–18)
The Concord's machine yard: toppled giant gears, brass wrecks, pipes, a ruined temple quarter. A
permanent sandstorm hides the foreman's yard; three **wind valves** still it. **Foreman Vask** (named rare
Brass Sentinel, +life, fire aura) drops **the Sun Gear** (quest item). One S4 alcove.
Ground: `sun_flagstone`, `dune_sand`, `basalt`.

### 4.4 The Underforge (dungeon, level 18)
The forge halls under the temple: lava channels, rows of heat vents firing in turns, forge locks.
Packs of cinder constructs, husks and forgewrights. One S4 alcove. Ground: `basalt`, `lava_crust`.

### 4.5 The Crucible Deep (mini-boss, level 19)
A round casting pit, the Concord's great crucible. **Anvilheart, the Forge Tyrant** (`anvilheart`,
mini-boss, two phases): P1 `cleave`, `slam`, `leap`; P2 adds `pool_kind = "heat_vent"` vents under the
player and summons two cinder constructs. Drops **the Heart Ingot** (quest item). Placeholder model until
its Meshy model exists (the Slag Overseer HQ rig ×1.25, white-hot tint).

### 4.6 The Sun Temple (boss, level 20)
The sun-temple's sanctum under a broken dome, a sun wheel on the floor, lava gutters along the walls.
The approach: two packs, a waypoint, the sun pillars. The entry is the **Sun Gate** (`Waste_Gate_Arch`):
it needs **the Sun Gear** (flag) **and** **the Heart Ingot** (item).

**The Sunswallower, the Sun-Devourer** (`sunswallower`, boss, own model, accent colour gold-white):

| Phase | Life | Patterns (existing) | Arena |
|---|---|---|---|
| 1 | 100–66 % | `cleave`, `cleave`, `slam`; `volley` (7 sun bolts, 60°) at range | – |
| 2 | 66–33 % | `cleave`, `slam`, `volley`, `rifts` (4); `leap` at range | summons 2 Cinder Constructs at r 5; `pool_interval` 7 s: telegraphed **heat vents** under the player (`pool_kind = "heat_vent"`) |
| 3 | < 33 % | `cleave`, `slam`, `volley` (11, 100°), `rifts` (6); `leap` at range; `speed_mult` 0.75 | `nova_interval` 10 s (r 7, "the sun flares"); `edge_kind = "sandstorm"`, `edge_radius` 12: **the red wind**, a ring of storm that drives the player in towards the boss while the edge damage punishes standing out there |

- Engaging seals the sanctum. Defeat sets `sunswallower_defeated`, drops a guaranteed rare-or-better
  item and the unique of Q19, and opens the portal home to Emberrest.
- **The red wind and the vent pools are built** (FP-11a): `BossPhaseData.edge_kind = "sandstorm"` →
  `Boss.build_edge()` puts 18 sandstorm pieces round the ring, each turned to blow inward
  (`STORM_PUSH` 2.4 m/s); `pool_kind = "heat_vent"` spawns a vent with a 3 s beat (`VENT_PERIOD`) that
  erupts once its telegraph runs out. Tested.

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `cinder_construct` | Cinder Construct | melee | a forge-golem of slag and brass; fire hits that burn | reuse: Slag Overseer HQ ×0.75, ember tint — placeholder, own Meshy model pending |
| `brass_sentinel` | Brass Sentinel | knight (`KnightBrain`) | the Concord's guard; shield and charge; heavy armour | reuse: Ashbound Knight HQ ×1.05, brass tint — placeholder, own Meshy model pending |
| `dune_stalker` | Dune Stalker | ravager (`RavagerBrain`) | sand predator; leap at 6–10 m, bleed; fast | reuse: Reef Stalker HQ ×2.0, sand tint |
| `sun_acolyte` | Sun Acolyte | ranged | desert cultist; fire bolts that burn | reuse: Tidecaller HQ ×1.9, sun-orange tint — placeholder, own Meshy model pending |
| `cinder_husk` | Cinder Husk | melee (slow) | a burnt corpse full of embers; bursts into a 4 s burn patch on death | reuse: Sporebloat HQ ×1.1, charcoal-ember tint |
| `forgewright` | Forgewright | support | smith-priest; heals (20 %) and wards allies | reuse: Cultist (procedural), brass tint |
| `anvilheart` | Anvilheart, the Forge Tyrant | boss (mini) | §4.5 | placeholder reuse, own Meshy model pending (FP-11f) |
| `sunswallower` | The Sunswallower | boss | §4.6 | new (Meshy, FP-11g) |

**FP-11a implementation:** data in `data/enemies/<id>.tres`. No new models were generated (the brief
forbids Meshy in FP-11a/b): every regular enemy reuses a rigged model with `model_tint` and `model_scale`.
Their registry entries list the new ids as extra `targets`; the three that the plan wants as their own
model carry the `target_notes` "placeholder, own Meshy model pending (REGION_EMBER_WASTE 8.2)".
Tests: `tests/integration/test_ember_enemies.gd`.

**Resistances** (fire constructs resist fire and take more cold):
- constructs and husks: fire 60, cold −30, chaos 20–30;
- brass sentinels: armour 180, fire 40, cold −20, lightning −15, chaos 30;
- dune stalkers: armour 85, fire 30, cold −20;
- sun acolytes: fire 45, cold −25;
- forgewrights: fire 40, cold −20, lightning −15.

Stats are a step above their Sunken Crown counterparts (life ×1.15–1.25 base; damage +0.5–1 base) on top
of the per-level growth.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q15 The Salt Road | Oriel (after the Emperor) | enter Emberrest; talk to Forge-Speaker Idris | xp, flask |
| Q16 The Red Wind | Idris | enter the Glass Dunes; survive the Red Wind and bank the wind-forge (event) | xp, ash shards |
| Q17 Gears of the Concord | Idris | turn the three wind valves; defeat Foreman Vask; hold the Sun Gear | xp, passive point |
| Q18 The Heart Ingot | Idris | enter the Underforge; open both forge locks; defeat Anvilheart; hold the Heart Ingot | xp, crafting recipe |
| Q19 The Sun-Devourer | Idris | enter the Sun Temple; defeat the Sunswallower | xp, passive point, unique item |
| S4 Glass Remembers (side) | Mirelle the glassblower | find the three glass-sealed caches (Dunes, Graveyard, Underforge) | gold, a support gem, a rare amulet |

**NPCs:**
- **Forge-Speaker Idris** (`idris`, new `NpcDefinition`): the Concord's last apprentice, hands scarred by
  the forge. Greeting, lore topics (the Concord, the second sun, the mould "cast to a measure"), quest
  lines Q15–Q19. Model: the villager NPC set with a soot-and-brass tint, or a Meshy NPC (§8.2).
- **Mirelle the glassblower** (`mirelle`): sells at Emberrest and gives S4.
- **Old Tamsin** trades at Emberrest; **Oriel** gets a farewell line pointing south (Q15 giver).

**New unique items:**
- Q19 reward: **Crown of the Devoured Sun**, a helmet. Adds fire resistance and life; kills while you burn
  restore 3 % life, and you cannot be Sand-Blinded.
- Rare Sunswallower drop: **Dawnbreaker**, a two-handed mace. Fire damage; every fifth hit erupts like a
  heat vent under the target.
- Rare Anvilheart drop: **The Tyrant's Anvil**, a shield. High armour; blocking a hit adds fire damage to
  your next attack.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Sandstorm hazard | push along −Z; Sand-Blinded; walls stop; bosses stand fast; `off_flag` valve | `Hazard.kind` "sandstorm", `PUSH_KINDS`; `LayoutHazard.kind` | done (FP-11a) |
| Sand-Blinded status | attacks miss 30 % | `sandblind.tres`, `magnitude_kind "miss_chance"`, `StatusController.miss_chance()`, `DamageService.apply_hit` | done (FP-11a) |
| Heat vents | telegraphed eruption on a beat, player only; `period`, `phase`, `off_flag` | `Hazard.kind` "heat_vent", `vent_step`, `erupt`; `LayoutHazard.period/phase` | done (FP-11a) |
| Burn death burst | Cinder Husks leave a 4 s burn patch (orange flash) | `death_hazard = "burn"`, `Enemy` | done (FP-11a) |
| Red wind edge | the boss arena edge becomes an inward storm ring | `BossPhaseData.edge_kind = "sandstorm"`, `Boss.build_edge()` | done (FP-11a) |
| Vent pools | the boss's timed pools as heat vents | `BossPhaseData.pool_kind = "heat_vent"`, `Boss.spawn_pool` | done (FP-11a) |
| Region lighting preset | low red-gold sun, brown haze, warm ambient | `RegionComposition.WASTE` (+ `FORGEFIRE`), `kit_gallery.gd` `LIGHT=ember` | done (FP-11b) |
| Ground materials | dune sand, waste ash, basalt, lava crust (emissive), sun flagstone | `GroundKit` ids, `build_ground.py` | done (FP-11b) |
| Forge valve switch | a switch style that turns `Waste_Valve` and stills a storm or vent | `LayoutPoint.SwitchStyle` | FP-11c |
| Sun gate | the temple gate opens on flag + item | `LayoutDoor` on `Waste_Gate_Arch` | FP-11c |
| Ambience and music | "dunes", "forge", "temple" beds | `MusicDirector.AMBIENCE` | FP-11e |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_ember_kit.py` — built (FP-11b)

23 pieces, each within the 5,000-triangle prop budget (largest about 3,400):

| Piece | Description | Collision |
|---|---|---|
| `Waste_Dune` | a low wind-carved dune with ripple ridges | walk-through |
| `Waste_Rock_Spire` | stacked, wind-eroded sandstone slabs, banded strata | blocks, occluder |
| `Waste_Basalt_Columns` | a cluster of hexagonal basalt columns | blocks |
| `Waste_Obsidian_Shards` | black glass shards out of the sand | blocks |
| `Waste_Temple_Wall`, `Waste_Temple_Wall_Ruin` | sandstone temple wall with a sun-glyph frieze; a ruin with a walkable gap | blocks, occluder |
| `Waste_Temple_Column`, `Waste_Temple_Column_Fallen` | fluted sun column with a gold band; the toppled drums | blocks (column occluder) |
| `Waste_Gate_Arch` | the sun gate: pylons, lintel, cornice, sun-disc crown (walkable passage) | blocks the pylons |
| `Waste_Temple_Stairs` | broad worn temple steps | walkable |
| `Waste_Sun_Pillar` | a marble obelisk with a glowing sun wheel | blocks |
| `Waste_Brass_Wreck` | a half-buried brass machine hull, bands and rivets | blocks |
| `Waste_Gear_Giant`, `Waste_Gears_Scatter` | a standing giant gear; scattered small gears | blocks; walk-through |
| `Waste_Pipes`, `Waste_Valve` | brass pipe run; the valve wheel (switch model, FP-11c) | blocks |
| `Waste_Forge_Anvil`, `Waste_Forge_Furnace` | an anvil on a block; a domed furnace with a lava mouth (hub shrine) | blocks |
| `Waste_Lava_Channel`, `Waste_Lava_Pool` | lava in a basalt bank, cooled floes | walk-through (burn hazard on top) |
| `Waste_Heat_Vent` | an iron grate in a basalt ring (vent hazard on top) | walk-through |
| `Waste_Wyrm_Ribs`, `Waste_Wyrm_Skull` | a sand-wyrm's rib arches; its horned skull | walk-through; blocks |

- **Materials** (13 new library materials): Sandstone, SandRock, Basalt, Sand, Obsidian, BrassWorn,
  SootIron, SunBone, SunCloth, SunMarble; emissive Lava, LavaCool and SunGlyph.
- **Ground** (`build_ground.py`): `dunesand`, `basalt` and `lavacrust` (with an emission map) are new;
  `GroundKit` ids `dune_sand`, `waste_ash`, `basalt`, `lava_crust`, `sun_flagstone`.
- **Tests:** `tests/integration/test_ember_kit.gd` (the set, its materials, colliders and passages, ground
  ids, the WASTE look); the generic kit checks in `test_ashmark_kit.gd` now include `Waste_`.
- Contact sheet under the Ember light: `documentation/asset_pipeline/img/ember_kit.jpg`.

### 8.2 Generated (Meshy) — none in FP-11a/b

| Asset | Kind | Pipeline | Credits |
|---|---|---|---|
| Cinder Construct | enemy | text-to-image reference → image_to_3d t2.5 (t-pose, 12k) → texture n1 → rig → 4 clips | ~38 (pending; placeholder reuse) |
| Brass Sentinel | enemy | same, +Charge clip | ~41 (pending; placeholder reuse) |
| Sun Acolyte | enemy | same (`Attack` = charged cast) | ~38 (pending; placeholder reuse) |
| Anvilheart | mini-boss | same, 6 clips | ~44 (pending) |
| The Sunswallower | boss | same, 6 clips | ~44 (pending) |
| Forge-Speaker Idris | NPC (idle, talk) | same, 2 clips | ~27 (optional) |
| Ability, status and item icons | 2D | image-to-image | ~15 |
| **Region total** | | | **~250–280** |

Dune Stalker, Cinder Husk and Forgewright keep their reused models (tinted) for good. FP-11a/b spent no
credits; the region total stays well above the 900 floor.

## 9. Build order (FP-11 sub-blocks)

1. **FP-11a:** this plan; sandstorm, Sand-Blinded, heat vents; boss `edge_kind "sandstorm"` and
   `pool_kind "heat_vent"`; the six regular enemies (reuses, registry targets). Tests. — done
2. **FP-11b:** the Ember Waste kit (Blender, 23 pieces), the library materials, ground types, the WASTE
   light preset, catalog colliders, bake, gallery, tests. — done
3. **FP-11c:** the forge-valve switch style, the sun gate, the hub shrine on the furnace.
4. **FP-11d:** the hub Emberrest and the salt road from Saltmere; Idris, Mirelle.
5. **FP-11e:** the Glass Dunes (sandstorms, the Red Wind event) and the Brass Graveyard (three wind valves,
   Foreman Vask → the Sun Gear); ambience beds.
6. **FP-11f:** the Underforge and the Crucible Deep (heat vents, forge locks) + Anvilheart (2 phases →
   the Heart Ingot); Meshy models for the three placeholder enemies.
7. **FP-11g:** the Sun Temple and the Sunswallower (Meshy, 3 phases: volley, vent pools, red-wind edge).
8. **FP-11h:** quests Q15–Q19 and S4, NPC lines, the uniques. The region driver from Saltmere through the
   Sun Temple for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once;
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

Sandstorms cost the same as currents (one `move_and_collide` per body inside per frame and a group scan
per hazard per frame) plus one particle system each: keep at most 12 push hazards per area (the red wind's
18 pieces exist only during phase 3 of the boss fight). Heat vents cost a timer and one distance check per
eruption: at most 16 per area. Lava and the furnace use emissive materials; at most 12 dynamic lights per
area.

## 11. Acceptance
- [ ] All six areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q15–Q19 can be completed by the region driver from a character who has beaten the
  Drowned Emperor, for every class.
- [x] Sandstorms (push, Sand-Blinded, `off_flag`), heat vents (telegraph, eruption, turns, `off_flag`), the
  burn death burst, the red-wind edge and the vent pools work and are tested.
- [x] The six regular enemies exist as data with region resistances and play on reused rigged models.
- [x] The Ember Waste kit (23 pieces), its materials, ground types and light preset are built, baked,
  tested and rendered.
- [ ] The dungeon plays through: forge locks, Anvilheart, the Heart Ingot.
- [ ] The boss fight works: three phases, seal, reward, return.
- [ ] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.

## 12. As built (FP-11a/b, 2026-12-19)

**FP-11a – systems and enemies.**
- `Hazard`: kinds `sandstorm` (push 2 m/s, dust motes, applies `sandblind`) and `heat_vent` (`period` 4,
  `phase`, telegraph 1.2 s, eruption `dps × 2.5` fire + burn to the player, telegraph ring);
  `off_flag` stills both. `LayoutHazard` exposes both kinds with `period`/`phase`.
- `sandblind` status (`miss_chance` 0.3, 1.5 s) with its own icon
  (`assets/ui/icons/statuses/sandblind.png`); `DamageService` rolls the miss for attacks only.
- `Boss`: `edge_kind = "sandstorm"` builds an 18-piece inward ring (`STORM_PUSH` 2.4);
  `pool_kind = "heat_vent"` spawns a vent (`VENT_PERIOD` 3 s) in the spread-pool colours.
- `Enemy`: orange death flash for burn death hazards.
- Enemies: `cinder_construct`, `brass_sentinel`, `dune_stalker`, `sun_acolyte`, `cinder_husk`,
  `forgewright` (table in §5). Registry: `bos_slag_overseer_hq`, `enm_ashbound_knight_hq`,
  `enm_tidecaller_hq`, `enm_reef_stalker_hq`, `enm_sporebloat_hq` gained the new targets; the first three
  carry the "own Meshy model pending" note. No Meshy calls were made.

**FP-11b – kit, ground, light.**
- `blender/environment/build_ember_kit.py`: 23 `Waste_` pieces (§8.1), 13 library materials (`AM_*.tres`
  + `T_AM_*_{C,N}.png`), triangle counts about 460–3,400.
- Colliders, walk-throughs and occluders in `KitCatalog`; flat meshes baked by `bake_flat_meshes.gd`
  (other regions' bakes unchanged).
- Ground: `build_ground.py` textures `dunesand`, `basalt`, `lavacrust` (+ emission); `GroundKit` ids
  `dune_sand`, `waste_ash`, `basalt`, `lava_crust` (emission 1.6, pulse), `sun_flagstone`.
- Light: `RegionComposition.WASTE` (low red-gold sun at −44°, brown fog 0.014, warm ambient 0.42) and
  `FORGEFIRE`; `kit_gallery.gd LIGHT=ember`. Named WASTE/FORGEFIRE because area scripts already define
  `EMBER`/`FORGE` constants.
- Visual review (contact sheet `documentation/asset_pipeline/img/ember_kit.jpg`, several rounds): the
  first pass was too bright and too yellow; albedos of sand, sandstone, rock and bone were darkened, the
  lava turned from lemon to red-orange with dark cooled skins, the spire rebuilt from stacked slabs, the
  skull redesigned (it read as a figure), the wreck's bands seated on the hull, the gate given a cornice
  and crown. Open: the lava pool's floes still read a little busy from straight above; the whole set is
  warm, so areas need cool basalt and ash ground to give contrast.
