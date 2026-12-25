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
| Forge valve switch | a switch style that turns `Waste_Valve` and stills a storm or vent | `LayoutPoint.SwitchStyle.VALVE`, `Interactable.rig_valve` | done (FP-11c) |
| Sun gate | the temple gate opens on flag + item | `LayoutDoor.Model.SUN` on `Waste_Gate_Arch`, `Door._build_grille` | done (FP-11c) |
| Ambience and music | "dunes", "forge", "temple" beds | `MusicDirector.AMBIENCE` | "dunes", "forge" done (FP-11e); "temple" with FP-11g |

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
3. **FP-11c:** the forge-valve switch style, the sun gate, the hub shrine on the furnace. — done
4. **FP-11d:** the hub Emberrest and the salt road from Saltmere; Idris, Mirelle. — done
5. **FP-11e:** the Glass Dunes (sandstorms, the Red Wind event) and the Brass Graveyard (three wind valves,
   Foreman Vask → the Sun Gear); ambience beds. — done
6. **FP-11f:** the Underforge and the Crucible Deep (heat vents, forge locks) + Anvilheart (2 phases →
   the Heart Ingot); Meshy models for the three placeholder enemies.
7. **FP-11g:** the Sun Temple and the Sunswallower (Meshy, 3 phases: volley, vent pools, red-wind edge).
8. **FP-11h:** quests Q15–Q19 and S4, NPC lines, the uniques. The region driver from Saltmere through the
   Sun Temple for every class. Perf, save round trip, renders, docs. — done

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
- [x] The main line Q15–Q19 can be completed by the region driver from a character who has beaten the
  Drowned Emperor, for every class (FP-11h: warden, arcanist, ranger, summoner, bloodbinder, 0 failures).
- [x] Sandstorms (push, Sand-Blinded, `off_flag`), heat vents (telegraph, eruption, turns, `off_flag`), the
  burn death burst, the red-wind edge and the vent pools work and are tested.
- [x] The six regular enemies exist as data with region resistances and play on reused rigged models.
- [x] The Ember Waste kit (23 pieces), its materials, ground types and light preset are built, baked,
  tested and rendered.
- [x] The dungeon plays through: forge locks, Anvilheart, the Heart Ingot (FP-11f; tested with stubs, the region driver is FP-11h).
- [x] The boss fight works: three phases, seal, reward, return (FP-11g).
- [x] Flags, waypoints, quest items and NPC state survive a save round trip (FP-11h region driver).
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

## 13. As built (FP-11c/d/e, 2026-12-19)

**FP-11c – switch, gate, shrine.**
- `LayoutPoint.SwitchStyle.VALVE` (`"valve"`, model `Waste_Valve`, prompt "Close the forge valve"). At build time
  `Interactable.rig_valve` gathers the flat hand-wheel and spindle under a `Wheel` pivot (1.92 m up). An open
  valve's pressure glass glows (a small pulsing `PressureLight`). Closing it spins the wheel three turns about Y
  (`VALVE_TURN`), bursts steam, and turns the glass cold and dark. A valve whose flag is already set is built
  closed. Every sandstorm and heat vent whose `off_flag` is that flag stills (the hazard code from FP-11a).
- `LayoutDoor.Model.SUN` (`Waste_Gate_Arch`). The arch has no leaves, so `Door._build_grille` builds a brass
  portcullis between the pylons: 9 bars, 4 soot-iron bands and a sun disc, in the library materials
  `AM_BrassWorn`/`AM_SootIron`. It also adds the pylons' kit colliders and a dim gold light on the lintel. When
  every flag and item is met, the portcullis sinks 5.1 m into the sand over 2.2 s and the light flares to 2.4.
  FP-11g only needs `c.door(LayoutDoor.Model.SUN, pos, yaw, ["<flag>"], text, open_text, "heart_ingot")`.
- Shrines whose look begins with `Waste_` (the `Waste_Forge_Furnace`) get a pulsing forge-orange light at the
  furnace mouth (front, +Z).

**FP-11d – Emberrest (`emberrest`, hub IV, level 16).** `tools/layout/areas/emberrest.gd`,
`scripts/world/emberrest.gd`. The yard is 35 × 35 m inside sandstone temple walls on a basalt shelf.
- North: the furnace shrine with Forge-Speaker Idris.
- East: the anvil smithy under an awning.
- West: Old Tamsin's wagon (trader) and Mirelle's glass stall.
- South-east: the stash among the caravan tents, by the cookfire.
- Centre: the waypoint on a flagstone square.
- South: the dune gate (`Waste_Gate_Arch`) to the Glass Dunes.
- North-west: a gap in the wall for the salt road to Saltmere.
- Ground: packed ash in the yard, flagstone lanes, basalt under the services, sand and basalt outside the walls.
- NPCs: `idris` and `mirelle` are new `NpcDefinition`s with greeting, topics and dialogue, and no quest lines
  (FP-11h). Idris has flag greetings for `glass_dunes_wind_banked` and `brass_vask_defeated`.
- Saltmere: `_salt_road()` is composed last in `saltmere.gd`, so no other placement moved; the scene diff is
  additions only. It adds a portal to Emberrest in the south-west corner (screen −20, −22.5), which needs
  `drowned_emperor_defeated` and shows "The salt road is lost in the red haze while the Emperor reigns." until
  then, plus a signpost, a broken cart, a forge-fire light and the spawn `from_emberrest`.
- Routing: `SceneRouter.AREAS` has `emberrest` (16), `glass_dunes` (16) and `brass_graveyard` (17), each with
  `"hub": "emberrest"`. `LoadingScreen.REGIONS` names "Region IV · The Ember Waste". Loading art is
  `assets/ui/loading/<area>.jpg`.

**FP-11e – the Glass Dunes (`glass_dunes`, 112 × 144 m, level 16).** `tools/layout/areas/glass_dunes.gd`,
`scripts/world/glass_dunes.gd`.
- Way in: the entry stair from Emberrest is in the north.
- Waypoint: by the wyrm's skull in the north-west, with a lore plate.
- Rib bowl: in the centre, ringed by twelve wyrm ribs with gaps for the north, east and south roads.
- Exits: the east pass to the Brass Graveyard. The basalt stair in the south is a sign placeholder ("Hot slag has
  flowed over the lower steps") with spawn `from_underforge`; FP-11f swaps the sign for the portal.
- Basalt ridges split the dune sea into valleys, and the roads are old flagstones half under the sand.
- Sandstorms (4 permanent): the north valley band (2 m/s, blowing west), the east gust lane on the road to the
  pass (3.5 m/s, into the player's face), the south valley band (2.5 m/s, blowing east) and a dust devil over the
  glass field. With the Red Wind's 3 lanes the area has at most 7 push hazards (budget 12).
- Heat vents: four in the south-east vent fissure on lava crust, `period` 4 s, `phase` 0/1/2/3 s, so they erupt
  in turn.
- The Red Wind (`glass_dunes_red_wind`): the event (r 12) has three waves of 7, 8 and 9 monsters from three points.
  The third wave carries a rare. When the first wave rises, `raise_wind()` puts three sandstorm lanes (4.5 × 10 m,
  3 m/s, blowing anticlockwise round the ring) on a `RedWind` pivot at the bowl's centre, which turns at 10°/s.
  When the waves are beaten, the valve "Bank the wind-forge" (`requires_flag` the event) sets
  `glass_dunes_wind_banked`: the lanes die down and the reward chest appears. If the player leaves with the
  event won but the valve not closed, the lanes are rebuilt still blowing on the next entry.
- The glass-sealed cache (S4): an iron door behind basalt in the south-west, flag `glass_dunes_cache`. Its
  cooling valve hides among glass and spires in the north-east. Two chests and a guard pack.
- About 50 monsters in 10 packs, including the cache guard, plus 24 in the event.

**FP-11e – the Brass Graveyard (`brass_graveyard`, 100 × 120 m, level 17).**
`tools/layout/areas/brass_graveyard.gd`, `scripts/world/brass_graveyard.gd`.
- West: the pass from the dunes, the waypoint and a furnace shrine.
- North: the paved temple quarter, with a colonnade, broken walls, sun pillars and the shift-board lore sign.
- South: the basalt machine yard with giant gears, brass wrecks and pipe runs. Six heat vents along the pipes
  fire in turn (phase step 0.66 s); a lava channel has a burn hazard.
- Three wind valves, each with a guard pack: `brass_valve_north`, `brass_valve_south` and `brass_valve_east`.
  Each stills the storm lane in its street. The south valve also seals the six vents.
- The foreman's yard (centre-east) has an iron gate that needs all three valve flags. A permanent sandstorm
  (r 8.5) inside it has `off_flag` `brass_storm_stilled`; the area script sets that flag when the third valve
  closes, or on entry if all three are already closed.
- **Foreman Vask** (encounter `foreman_vask`): a named rare `brass_sentinel` with one extra modifier, defeat
  flag `brass_vask_defeated`, drop `sun_gear`. `arm_vask()` gives him +60 % more life and a 7 m burn aura
  (0.6 × the level's hazard dps) that moves with him and goes out when he dies. His crew is a pack of four.
- The glass-sealed cache (S4): north-west, flag `brass_graveyard_cache`; its cooling valve is in the south-east.
- The temple road (north-east) is a sign placeholder with spawn `from_temple` for FP-11g.
- 4 sandstorms (budget 12), 6 vents (budget 16), 1 burn hazard. About 50 monsters.
- Quest item `sun_gear` ("The Sun Gear", `data/quest_items/sun_gear.tres`).

**Ambience:** `amb_dunes` (dry gusting wind, ticking sand, a far singing dune) for Emberrest and the dunes;
`amb_forge` (furnace roar, steam on a 2 s beat, a far hammer) for the graveyard.

**Visual review (several render rounds):**
- The sandstorm's big motes drew as hard-edged squares. `Hazard.puff()` now gives sandstorm and vent motes a
  soft radial sprite, at 1.3 m (storm) and 0.55 m (smoke). They read as drifting dust and smoke.
- Emberrest's all-flagstone yard was one orange field. It is now ash with flagstone lanes and basalt pads.
- The graveyard's flagstone base was a flat brown. It is now dune sand with a paved avenue, flagstone streets, a
  basalt machine yard and ash under the storms; ash patches under the storm lanes are lifted above the paving.
- The dunes' ridge strips were straight rectangles. They are now ragged overlapping basalt patches.
- The bowl's pipe ran through the valve; it now lies behind the valve along the rim.
- A pale wyrm skull at Emberrest's salt road read as a body; it was replaced with glass shards.
- Open: the warm palette still dominates from the top-down review camera, but the game camera reads well.

**Tests:** `tests/integration/test_ember_areas.gd` (8 tests: the valve, the sun gate, grounds and the furnace
shrine, marker references, the salt road, the hub, the dunes and the Red Wind, the graveyard, the valves and Vask).

**Checks:** full suite 422 passed, 0 failed; smoke `SMOKE RESULT: 0 failures`; perf 0 budget warnings
(emberrest 1 138 nodes, dunes 46 enemies / 0.37 ms AI, graveyard 49 enemies / 0.61 ms AI, rows in
PERFORMANCE_BUDGETS.md).

## 14. As built (FP-11f/g, 2026-12-19)

**Shared:** `tools/layout/forge_dungeon.gd` walls rooms and corridors with `Waste_Temple_Wall` (frieze inward)
and puts cool `Waste_Basalt_Columns` on the corners, after `sunken_dungeon.gd`. Its helpers are `vent()` (a
`Waste_Heat_Vent` grate with its `heat_vent` hazard), `lava()` (`Waste_Lava_Channel` pieces with one burn hazard
and a lava-crust strip) and `furnace()`. The floors are basalt with ash in the rooms and flagstone lanes; the
forges give the warm light, and the quench hall and glass cache have a cool blue fill.

**FP-11f – the Underforge (`underforge`, 100 × 128 m, level 18).** `tools/layout/areas/underforge.gd`,
`scripts/world/underforge.gd`. Seven chambers.
- Landing (south): the basalt stair up to the Glass Dunes (portal `glass_dunes`/`from_underforge`; spawns
  `default`, `from_dunes`), the waypoint and a lore plate.
- Vent hall: two rows of four vents with a 4 s beat. The south row erupts west to east and the north row
  east to west. There are lava gutters on the side walls.
- Smelter (west): 3 vents guard forge valve `underforge_valve_smelter`. There is a lava pool.
- Quench hall (east): 3 vents guard `underforge_valve_quench`.
- **The Ember Gate** (an iron forge lock with temple columns closing the jamb gaps) needs both valves. Behind it
  is the **foundry**: a lava channel with a basalt bridge in the middle, furnaces, anvils and valve
  `underforge_valve_foundry`.
- Bellows (west of the foundry): 2 vents guard `underforge_valve_bellows`. This room also holds the glass
  cache's cooling valve `underforge_cache`.
- Glass cache (S4, east of the foundry): an iron door and two chests.
- **The Crucible Gate** needs the bellows and foundry valves. Behind it is the stair down to the Crucible Deep
  (spawn `from_crucible`).
- Every valve uses the FP-11c VALVE style and stills the vents that share its flag. The area script sets the
  lock flags `underforge_lock_ember` and `underforge_lock_crucible` when a lock's two valves are closed, also
  on entry for valves closed on an earlier visit. These are the flags for Q18's "open both forge locks".
- Budgets: 16 vents (the cap), 5 burn hazards, 0 push hazards, 11 dynamic lights. 39 monsters in
  8 packs: cinder constructs, husks, forgewrights, brass sentinels and sun acolytes.

**FP-11f – the Crucible Deep (`crucible_deep`, 60 × 80 m, level 19).** `tools/layout/areas/crucible_deep.gd`,
`scripts/world/crucible_deep.gd`.
- South: the furnace stair up (portal `underforge`/`from_crucible`; spawns `default`, `from_underforge`), the
  waypoint, a furnace shrine, a lore stone and one guard pack.
- North: the round casting pit (wall ring r 17). It has four lava pools on the rim, two lava gutters, the
  great anvil and mould at the north wall, and a crust floor round a basalt centre under a white-hot light.
- **Anvilheart, the Forge Tyrant** (`anvilheart`, level 19 + 1):
  - P1: `cleave`, `slam`, `leap`, with cracks on slam.
  - P2 (< 50 %): faster. Vents under the player (`pool_kind "heat_vent"`, every 6 s). Summons two
    `cinder_construct`.
  - Engaging seals the pit mouth. The defeat sets **`anvilheart_defeated`**, drops **`heart_ingot`** ("The
    Heart Ingot", `data/quest_items/heart_ingot.tres`) and opens the portal home to Emberrest
    (`emberrest`/`default`).
  - Boss data: 5 loot rolls and a guaranteed rare; immune to taunt and burn.
- Model: the plan named the Slag Overseer, but that rig already stands in for Corallith and the Cinder
  Construct. Anvilheart plays **Gnarlmaw's HQ rig** (`enm_gnarlmaw_hq`, target `enemy:anvilheart`) at
  `model_scale` 3.6 (about 3.2 m) with a white-hot tint. Placeholder, own Meshy model pending.

**FP-11g – the Sun Temple (`sun_temple`, 60 × 96 m, level 20).** `tools/layout/areas/sun_temple.gd`,
`scripts/world/sun_temple.gd`. The layout follows the Crown Sanctum.
- Entry: the temple road from the Brass Graveyard (spawns `default`, `from_graveyard`; portal back
  `brass_graveyard`/`from_temple`) and the waypoint.
- Approach: the way of the furnace-sun between six sun pillars and temple columns, two packs, a lore sign and
  a furnace shrine.
- **The Sun Gate** (`LayoutDoor.Model.SUN`): flag **`brass_vask_defeated`** (the Sun Gear) plus item
  **`heart_ingot`**. Neither is enough alone. `SunTemple.gate_ready()` reports both.
- The sanctum: a ring of 17 sun-glyph walls (r 18.5); every fourth is a ruin backed by basalt, so the ring stays
  closed. There are six lava gutters along the walls, the sun altar (stairs, a great sun pillar, two furnaces)
  and the sun wheel (flagstone, crust and basalt) on the floor.
- **The Sunswallower** (`sunswallower`, level 20 + 1), phases per the §4.6 table:
  - P1: volley 7 / 60°.
  - P2 (< 66 %): rifts 4, leap at range, two Cinder Constructs at r 5, heat-vent pools every 7 s.
  - P3 (< 33 %): volley 11 / 100°, rifts 6, `speed_mult` 0.75, nova 10 s r 7, `edge_kind "sandstorm"` at 12 m.
    The red wind is 18 inward storm pieces.
  - The defeat sets **`sunswallower_defeated`** and opens the portal home to Emberrest (`emberrest`/`default`).
  - Boss data: 8 loot rolls and a guaranteed rare; immune to taunt, burn and Sand-Blinded. The Q19 unique is
    FP-11h.
- Model: **the Thorn Mother's HQ rig** (`enm_thorn_mother_hq`, target `enemy:sunswallower`) at `model_scale` 4.6
  (about 4.4 m), gold-tinted. Placeholder, own Meshy model pending.

**Links into the dunes areas:**
- `glass_dunes`: the south-stair sign is now the portal `underforge`/`from_dunes`.
- `brass_graveyard`: the temple-road sign is now the portal `sun_temple`/`from_graveyard`.
- `test_ember_areas.gd` expects both portals.

**Routing:** `SceneRouter.AREAS` gains `underforge` (18), `crucible_deep` (19) and `sun_temple` (20), each with
hub `emberrest`. Each has loading art `assets/ui/loading/<area>.jpg`. Ambience is `forge` for all three; there
is no "temple" bed yet.

**Visual review:**
- Each area got top and game-camera stills and close views of the pit and the sanctum.
- The landing pack moved off the spawn.
- The Sun Temple's shrine moved clear of a column.
- The sanctum's all-flagstone floor read as one orange field. It is now ash with a smaller flagstone sun wheel
  and four cool basalt slabs.
- The underforge is lifted (ambient 0.6).
- Its loading art looks from the landing into the vent hall.

**Tests:**
- `tests/integration/test_underforge.gd` (6 tests): markers, budgets, routing, the portal chain, vents, valves,
  locks, the cache, lock flags on entry, Anvilheart's data, and the crucible fight with the Heart Ingot.
- `tests/integration/test_sun_temple.gd` (4 tests): routing, the graveyard road, the gate on flag + item, the
  Sunswallower's data, the vent pools, the inward red wind, and the defeat.

**Checks:** full suite 432 passed, 0 failed; smoke `SMOKE RESULT: 0 failures`; perf 0 budget warnings (rows in
PERFORMANCE_BUDGETS.md).

**Open:**
- Meshy models for Anvilheart and the Sunswallower (and the three placeholder enemies) are still pending.
- There is no "temple" ambience bed; the three areas use "forge".
- The quests Q18/Q19, the uniques and the region driver are FP-11h.

## 15. As built (FP-11h, 2026-12-20)

**Quests** (`data/quests/`). Region III's progression × 1.15; the plan's "gold" is paid in shards (the game has no
gold).

| id | Giver → turn-in | Objectives (type:target) | Reward |
|---|---|---|---|
| `q15_salt_road` | oriel (after `q14_drowned_emperor`) → idris | enter:emberrest, talk:idris | 3 000 xp, life + mana flask |
| `q16_red_wind` | idris | enter:glass_dunes, event:glass_dunes_red_wind, interact:glass_dunes_wind_banked | 3 350 xp, 4 ash shards |
| `q17_gears_of_the_concord` | idris (after Q16) | interact:brass_valve_north/south/east, event:brass_vask_defeated, item:sun_gear | 3 700 xp, 1 passive point |
| `q18_heart_ingot` | idris (after Q16) | enter:underforge, interact:underforge_lock_ember, interact:underforge_lock_crucible, event:anvilheart_defeated, item:heart_ingot | 4 000 xp, recipe `smith_sunforge` |
| `q19_sun_devourer` | idris (after Q17 + Q18) | enter:sun_temple, kill_boss:sunswallower | 5 500 xp, 1 passive point, `unique_crown_devoured_sun` |
| `s4_glass_remembers` | mirelle (after Q15) | interact:glass_dunes_cache, brass_graveyard_cache, underforge_cache | 1 750 xp, 3 Shards of Fortune + 1 of Ascension, support gem Cinder Infusion, a rare Bone Amulet |

Like every objective of these types, a flag, item, area or boss kill gained before a quest starts still counts.

**NPCs:**
- Oriel: the Q15 offer and farewell ("the salt road leaves from the south-west corner").
- Idris: lines for Q15–Q19; greetings after `anvilheart_defeated` and `sunswallower_defeated`; the topic
  "The planted fragment" after the boss (the mould-cutter "the guest", for FP-15).
- Mirelle: the S4 lines and a greeting after the boss.
- Tamsin only trades at Emberrest (the plan gives her no quest).

**Recipe:** `smith_sunforge` ("Sunforge", locked, taught by Q18). It adds +12 item levels, then rerolls values. It
takes Rare or Epic items and costs 2 primal fragments and 2 elemental cores.

**Uniques.** Wired in `LegendaryEffects`, icons rendered with `blender/icons/render_item_icons.py`, which uses
new builders in `item_models.py`.

| id | Slot | Effect | Source |
|---|---|---|---|
| `unique_crown_devoured_sun` | helmet (95 armour, 70 life, 40 % fire res) | `devoured_sun`: a kill while you are Burning restores 3 % of maximum life; you cannot be Sand-Blinded (`StatusController.apply` asks `blocks_status`) | Q19 |
| `unique_dawnbreaker` | two-handed mace (30–50 phys, adds 14–30 fire, 30 % inc. fire, 15 % burn chance) | `dawnbreaker`: every fifth attack hit erupts like a heat vent under the target: 150 % of the hit as fire to enemies within 2.5 m, with a Burn | the Sunswallower, 20 % |
| `unique_tyrant_anvil` | shield (190 armour, 26 % block, 45 life, 25 % fire res) | `tyrant_anvil`: a block applies the buff `anvil_heat` (4 s), and the next attack hit deals 20 + 4 × level added fire (`DamageService.apply_hit` asks `anvil_heat`, which spends it, without changing the hit) | Anvilheart, 20 % |

New status `anvil_heat` with its own icon. `UIKit.STAT_NAMES` names `added_fire_min/max`.

**Tests:** `tests/integration/test_ember_quests.gd` (10 tests) covers:
- the quest data and its real ids;
- the chain Q15–Q19 with its gating;
- S4 and the Sunforge recipe;
- the NPC lines and greetings;
- the unique data and drop rates;
- each of the three effects.

**Region driver:** `tests/integration/region4_driver.gd` (`REGION=4`; `REGION_LEVEL` 17, `REGION_SLOT` 9). It
extends the Region III driver.
- Start state:
  - Q1–Q14 and S3 are done, with the earlier regions' flags, quest items and waypoints;
  - the kit is the best of 40 item-level-15 rares, plus 4 life and 4 mana flasks.
- The route:
  - Saltmere (Q15) → the salt road → Emberrest (Q15 in, Q16, S4);
  - the dunes: the cache valve, the Red Wind, the wind-forge, the reward chest, the glass cache;
  - Emberrest (Q16 in, Q17, Q18);
  - the graveyard: the south valve, the cache valve, the east and north valves (`brass_storm_stilled`), the
    glass cache, Foreman Vask, the Sun Gear;
  - Emberrest (Q17 in);
  - the dunes' stair → the Underforge: the smelter and quench valves (`underforge_lock_ember`), the bellows
    and cache valves, the foundry valve (`underforge_lock_crucible`), the glass cache;
  - the Crucible Deep: Anvilheart, the Heart Ingot, the portal home (Q18 and S4 in, Q19);
  - the graveyard's temple road → the Sun Gate → the Sunswallower → home (Q19 in).
- Every boss and named fight has a respawn `_route`, and boss time is logged per boss.
- The final checks:
  - the Crown, the rare amulet and the Sunforge recipe are received;
  - the run ends at level 19 or above;
  - save/load gives a `SaveSnapshot` diff of "" with no repair notes;
  - after the load: 18 world flags, 6 quests, 6 waypoints, both quest items, the Crown and the recipe.

**Loop results** (assisted, `LOOP_SPEED=4`, level 17 →, on the tree merged with `claude/bold-knuth-ehkjew`
and the fixes below):

| Class | Result | Deaths | Assists | Vask | Anvilheart | Sunswallower | Kills | End level |
|---|---|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 29 | 62.4 s | 29.8 s | 150.4 s | 180 | 21 |
| arcanist | 0 failures | 0 | 0 | 16.7 s | 23.4 s | 31.5 s | 187 | 21 |
| ranger | 0 failures | 0 | 53 | 50.7 s | 17.2 s | 21.5 s | 194 | 21 |
| summoner | 0 failures | 0 | 2 | 24.4 s | 17.8 s | 19.9 s | 190 | 21 |
| bloodbinder ¹ | 0 failures | 0 | 9 | 34.7 s | 48.0 s | 47.7 s | 182 | 21 |

¹ Run before the last base merge and before the driver's step fix, under the local debugger (`-d`).

- Every class ends at level 21 from 17, as planned (20–21).
- **Game bug fixed: the Underforge glass cache was open to the rock.** `room(CACHE, {}, ["W"])` left the cache's
  whole west side unwalled; only the 7 m corridor mouth closed it, so about 2.5 m either side of the iron door
  led out of the dungeon. The bloodbinder walked out there and wandered outside the rooms. The room is now
  `room(CACHE, {"W": [0.0]})`, so it is walled either side of the door. `scenes/world/underforge.tscn` was
  recomposed: two wall pieces were added, and nothing else moved. `test_underforge` checks both walls.
- **Driver bug fixed: a one-frame infinite loop.** When an enemy stood exactly on a ranged-kit bot (`to` = 0, as
  seen in the debugger in the Crucible Deep), the back-off step returned without waiting a frame, and `_clear`
  spun forever inside one frame. The run then went quiet until the timeout. `_step_towards` now always takes at
  least one physics frame, and a zero offset backs off along +X.
- The driver also restarts the Red Wind's time cap after a death (the area resets, and the event starts
  over). A warden death at the bowl had run out the old cap.
- No other blocked path, unreachable switch, wrong flag, lost reward or softlock was found.
- A probe walked a body to every switch and chest from twelve sides. Every valve can be reached within the
  2.6 m interact range. The bot's own straight-line walk stops 3–4.7 m from some valves (the bellows valve is
  behind the pipes), a bot limit; the driver interacts from there.
- `R4_TRACE=1` prints the bot's position, route and the enemies near it every 20 game seconds.

**Open:**
- The Meshy models (Anvilheart, the Sunswallower, three placeholder enemies) are still pending.
- There is no "temple" ambience bed yet.
- The warden and the ranger lean on assists (29 and 53 refills), and the warden takes 2½ minutes for the
  Sunswallower.
