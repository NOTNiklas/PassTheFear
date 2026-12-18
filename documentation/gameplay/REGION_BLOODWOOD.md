# Region II – The Bloodwood (FP-09)

Master Plan §7 and §77 ("Region II produzieren"). *Theme: an organic, mutated forest. Plant beings,
blood beasts, poisoned land, organic dungeons, mutated creatures. Main boss: the Mother of the Thornheart.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the Ashmark plan (REGION_ASHMARK.md) and reuses its systems: the layout composer, ground,
packs, waypoints, switches, doors, events, hazards, NPCs, quest objectives and the region driver.

## 1. Story frame (original)

The Ashfall did not burn the second fragment's land. It made it grow.

- The fragment fell into the roots of an old forest. Its power, *ever-growing life*, ran wild.
- Trees learned to drink blood. Thorns learned to hunt. The wardens of the wood were rooted where they
  stood.
- The forest's will gathered in one place: a giant heart of thorn and sap at its centre, and the being
  that grew around it, **the Mother of the Thornheart**. She does not hate the living. She wants them to
  stay, forever, as part of her.
- After the Ash King falls, Captain Marr learns that the woodcutters' outpost **Thornwatch** at the
  forest's edge still holds out. The Ash-born goes east to find the second fragment.
- The Grovekeeper at Thornwatch, the last of the wood's wardens who was not rooted, says the Ashfall
  was *planted*. The Mother was fed on purpose (a story thread for FP-15).

## 2. Area flow

```
  Ashfall Camp (Region I hub) ── east road (after the Ash King) ──┐
                                                                  │
                        ┌─────────────────────────────────────────▼┐
                        │        Thornwatch (hub II)               │  lvl 7   waypoint · trader · smith ·
                        │   a palisaded woodcutters' outpost       │          shrine · stash · Grovekeeper
                        └──────────────────┬───────────────────────┘
                                           │
                        ┌──────────────────▼───────────────────────┐
                        │        The Bleeding Glade (outdoor)      │  lvl 7–8  blood trees, thorn walls,
                        │   waypoint · event "The Bloodbloom"      │           the Bloodbloom event
                        └───────┬───────────────────────┬──────────┘
                                │                       │
              ┌─────────────────▼────────┐     ┌────────▼──────────────────────┐
              │ The Rotmire (poison bog) │     │ The Hollow Root (dungeon)     │  lvl 9
              │ lvl 8, Blight, 3 lanterns│     │ heart sacs → sphincter gate,  │
              │ named Mire Matron        │     │ mini-boss Gnarlmaw            │
              │ → Heartwood Ember        │     │ → Thornheart Seed             │
              └──────────────────────────┘     └────────┬──────────────────────┘
                                                        │ needs the Heartwood Ember + Thornheart Seed
                                               ┌────────▼──────────────────────┐
                                               │ The Thornheart (boss)          │  lvl 10
                                               │ the Mother of the Thornheart   │
                                               └────────────────────────────────┘
```

**Area ids:** `thornwatch`, `glade`, `rotmire`, `hollow_root`, `thornheart`.

**Way in:** Ashfall Camp gets an east road, a portal marked "Thornwatch". It needs the world flag
`ash_king_defeated` and shows "The east road is held by the dead until the Ash King falls." until then.

**FP-09e implementation:**
- `tools/layout/areas/thornwatch.gd` and `glade.gd` compose `scenes/world/thornwatch.tscn` and
  `glade.tscn`; `SceneRouter.AREAS` has `thornwatch` (level 7) and `glade` (level 8), both with
  `"hub": "thornwatch"`. `SceneRouter.hub_of()` sends a dead player in Region II back to Thornwatch;
  `is_hub()` keeps Thornwatch out of combat music. Ambience bed `canopy` for both.
- Ashfall Camp's east road: a portal right of the gate (`requires_flag` `ash_king_defeated`, locked text
  as above), composed last in `hub.gd` so the camp's other placements did not move.
- The Bloodbloom: event `glade_bloodbloom` (starts within 13 m; three waves from four root clusters),
  then the beacon-style switch "Burn the Bloodbloom" (`requires_flag` `glade_bloodbloom`, sets
  `glade_bloodbloom_burned`). The event's reward chest drops when the waves are cleared.
- The Rotmire and Hollow Root exits (boardwalk, hollow tree) are portals since FP-09f; they land at
  `from_glade` and come back to `from_rotmire` / `from_hollow_root`.
- NPC `seren` (Grovekeeper Seren, `data/npcs/seren.tres`) with greeting and lore topics; her quests are
  FP-09h. Old Tamsin trades at Thornwatch as well as at the camp.
- Tests: `tests/integration/test_bloodwood_areas.gd`. Perf: PERFORMANCE_BUDGETS.md "Region II areas".

**FP-09f implementation (2026-12-17):**
- `rotmire` (level 8) and `hollow_root` (level 9) in `SceneRouter.AREAS`, hub Thornwatch; area scripts
  `scripts/world/rotmire.gd` / `hollow_root.gd`; layouts `tools/layout/areas/rotmire.gd` / `hollow_root.gd`
  (scenes `scenes/world/rotmire.tscn`, 595 markers, and `hollow_root.tscn`, 276 markers). Ambience: canopy
  and mine.
- Rotmire: switches `rotmire_lantern_west/east/north` (LANTERN), three blight mires per lantern with its
  flag as `off_flag`, five deep-bog mires that never wither. The area script thins the fog by 20 % of the
  authored density per lit lantern and announces the count. The Matron's island is a ring of nine
  `Blood_Thorn_Wall` pieces and a new THORN gate (`LayoutDoor.Model.THORN`) that needs all three lantern
  flags. The Mire Matron is a named rare rootbound druid (encounter `mire_matron`, `defeat_flag`
  `rotmire_matron_defeated`) whose group drops the **Heartwood Ember** through the new
  `LayoutEncounter.drop_quest_item`. About 45 monsters in 10 packs, sporebloats in most.
- Hollow Root: six `Root_Wall` chambers (Mines geometry), heart sacs `hollow_sac_a` / `hollow_sac_b` (SAC
  switches), the Sphincter (SPHINCTER gate on both flags), the nursery ambush `hollow_nursery` (two waves,
  reward chest), sap pools, and **Gnarlmaw** (`LayoutBoss`, seal, `defeat_flag` `gnarlmaw_defeated`, drops
  the **Thornheart Seed**, opens a portal back to Thornwatch).
- Gnarlmaw: Meshy model `ENM_Gnarlmaw_HQ.glb` (9 clips, played at ×3.1), `data/enemies/gnarlmaw.tres`,
  `data/bosses/gnarlmaw.tres`, phases p1 (bite cleave, root slam with cracks) and p2 at 50 % (two blood
  ravagers, leap, follow-up slam).
- Quest items `heartwood_ember` and `thornheart_seed` (`data/quest_items/`).
- Tests: `tests/integration/test_bloodwood_dungeons.gd`, `test_gnarlmaw_boss_data`.

**Target time for a first play-through:** about 60–80 minutes.
- Thornwatch: 5 minutes;
- the Glade: 20;
- the Rotmire: 15;
- the Hollow Root: 15;
- the Thornheart: 10.

## 3. Regional mechanics

### 3.1 Blight (poisoned land)
- **Blight mire** areas (new hazard kind) put a stack of the new status **Blight** on the player every
  second they stand in them. Some enemies' hits also apply it.
- Each stack adds 4 % poison damage taken and removes 2 % of maximum life. Up to 10 stacks; each stack
  decays after 6 s outside the blight.
- At 10 stacks the player is **Overgrown**: rooted for 1.2 s, then all stacks clear.
- **Cleansing lanterns** are a new switch style. Lighting one sets its flag. Every blight hazard that
  names that flag shrinks away, and the area's fog thins. The Rotmire has three; lighting all three is the
  quest step that opens the Mire Matron's island.
- Fire skills burn Blight away: a fire hit the player deals removes one stack (at most one per 0.5 s).
- Status icons: `blight` (spore pods bursting from bark) and `overgrown` (roots pinning a boot), Meshy
  edits of the frost master, framed by `tools/art/frame_icons.py`.
- The fog thinning when a lantern is lit is done by the Rotmire's area script (FP-09f), not the switch.

### 3.2 Regrowth (plant beings)
- Plant enemies have the flag `regrow`. When one dies to anything but fire, a **sprout** stays for 4 s,
  then the enemy rises again at 50 % life. This happens once per enemy.
- Hitting the sprout destroys it (it has 1 life and takes no reflected effects). A fire kill leaves no
  sprout.
- Plants also take 25 % more fire damage (resistance −25).
- So fire builds, and players who finish sprouts, are rewarded. Other builds stay viable at the price of
  some attention.

### 3.3 Bloodblooms (events)
Huge flower pods. The Glade's central bloom is the event "The Bloodbloom":
- three waves of plant beings and blood beasts rise around the pod;
- when they are cleared, the pod can be burned (a switch), which completes the event and opens the
  reward chest.

## 4. Areas

### 4.1 Thornwatch (hub II, level 7) — built (FP-09e)
A palisaded woodcutters' outpost in a clearing at the forest edge, about 50 × 50 m. It reuses the village
kit, overgrown and red-stained by the Bloodwood.

| Point | Content |
|---|---|
| Grove shrine (north) | the save shrine: a cut bloodwood stump circled by stones; **Grovekeeper Seren** beside it (quest giver) |
| Woodcutters' hall (east) | the smithy anvil (service) and a woodpile |
| Caravan (west) | **Old Tamsin**, who travelled east with the caravan (trader) |
| Watch fire (south) | stash chest; campfire; refugees |
| Waypoint (centre) | |
| South-west gate | the road back to Ashfall Camp |
| North-east gate | the road into the Bleeding Glade |

### 4.2 The Bleeding Glade (outdoor, levels 7–8) — built (FP-09e)
About 110 × 140 m. Blood-red trees with weeping sap, thorn thickets as walls, moss and blood-soaked earth.
- **Woodcutters' road** from Thornwatch north-east, past an overrun logging camp (a pack and a chest).
- **The Rooted Wardens:** a ring of standing stones where wardens of the wood grew into trees (lore, a
  chest).
- **The Bloodbloom** (centre): a giant pod in a clearing, the waypoint nearby, and the event (§3.3).
- **Sap pools:** blight mire patches (a first taste of §3.1) beside the north road.
- **Exits:**
  - south-west to Thornwatch;
  - north-west down into the Rotmire (a boardwalk into the bog);
  - north-east to the Hollow Root: a huge hollow tree whose roots open into a tunnel.
- **Monsters:** about 50 in 10 packs (thornlings, briar spitters, blood ravagers, rootbound druids),
  plus the event waves.

### 4.3 The Rotmire (poison bog, level 8) — built (FP-09f)
About 90 × 120 m of black water, reeds, sunken trees and glowing fungus on raised islands linked by
boardwalks.
- Large blight mires cover the low ground.
- **Three cleansing lanterns**, each on an island guarded by a pack.
- **Sporebloats:** slow fungal creatures that burst into a poison cloud when they die.
- **The Mire Matron:** a named rare rootbound druid on the central island, with her guard. Her island is
  closed by a thorn wall until all three lanterns burn. She drops the **Heartwood Ember** (quest item).
- A waypoint at the boardwalk's start; a shrine; the exit back to the Glade.

### 4.4 The Hollow Root (organic dungeon, level 9) — built (FP-09f)
The tunnels inside the giant hollow tree's roots: wood that has turned to something like flesh. About six
chambers joined by corridors, like the Smoldering Mines.

| Chamber | Content |
|---|---|
| Root gate | the waypoint; the first pack |
| Vein gallery | two packs; **heart sac A** (a switch: "Burst the heart sac") |
| Spore nursery | an ambush event (sporebloats and thornlings); blight mire; a chest |
| Sap well | **heart sac B**; sap pools (blight) |
| The Sphincter | an organic gate that opens when both heart sacs are burst |
| The Gorging Hall | the mini-boss **Gnarlmaw, the Root-Gorger** |

**Gnarlmaw** is a huge rooted beast, a blood ravager fused with the tree.
- Phase 1: bites and a root slam (ground cracks).
- Phase 2 at 50 %: it calls two blood ravagers and gains a burrow leap.
- The hall seals behind the player. Defeat drops the **Thornheart Seed** and opens a portal back to
  Thornwatch.

### 4.5 The Thornheart (boss, level 10) — built (FP-09g)
The heart of the forest. A short approach (two packs and a waypoint) climbs to a round clearing walled in
thorns. The Thornheart beats in the middle: a giant hero prop with a pulsing light.
- The entry is a thorn gate. It needs the Heartwood Ember (burns the thorns) **and** the Thornheart Seed
  (the gate knows its own).

**The Mother of the Thornheart** (boss, own model):

| Phase | Life | Behaviour |
|---|---|---|
| 1 | 100–66 % | thorn lash combos, a poison spit volley, root spikes erupting under the player |
| 2 | 66–33 % | calls thornlings from the heart (regrowth applies), blight pools spread on the arena floor |
| 3 | < 33 % | the heart bleeds: faster attacks, a sap nova every 10 s, the arena edge turns to blight |

- Engaging seals the clearing.
- Defeat sets `thornheart_defeated`, drops a guaranteed rare-or-better item and opens the portal home to
  Thornwatch.

**As built (FP-09g):**
- `scenes/world/thornheart.tscn`, composed by `tools/layout/areas/thornheart.gd`; area script
  `scripts/world/thornheart.gd`.
  - The way in is a root tunnel from the Hollow Root's Gorging Hall (portal behind the heart sac,
    spawn `from_thornheart`).
  - Approach: waypoint, a shrine at the last bend, two packs (magic-or-better, about 11 monsters).
- **Thorn gate:** `Door.required_item` now takes a comma-separated list. The gate asks for
  `heartwood_ember,thornheart_seed`; one item alone keeps it shut.
- **The heart:** the Thornheart hero prop `prop:thornheart` (Meshy, 4.8k tris, 5 m × 1.3).
  - The area script hangs an OmniLight on it that beats lub-dub (`beat_energy`, period 1.6 s).
- **The Mother** (`thorn_mother`, Meshy model, `model_scale` 3.8, 3 phases):

  | Phase | Pattern | What it does |
  |---|---|---|
  | 1 | `volley` (new) | a fan of 5 thorn bolts behind a cone telegraph, at 55 % damage each |
  | 2 | `pool_interval` (new) | every 6 s a telegraphed blight pool (2.6 m, lasts 12 s) under the target, 4 thornlings, a 7-bolt volley |
  | 3 | `edge_kind = "blight"` (new) | the burning edge becomes a ring of blight hazards; nova every 10 s, 9-bolt volley, pools every 7 s |

- **Boss engine additions** (`BossPhaseData` group "Bloodwood"): `volley_count`, `volley_spread`,
  `pool_interval`, `pool_radius`, `pool_time`, `edge_kind`.

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `thornling` | Thornling | melee | plant being; regrow; bleed chance; −25 fire res | `ENM_Thornling_HQ` (Meshy) — done |
| `briar_spitter` | Briar Spitter | ranged | plant; regrow; poison spit, applies Blight | Thornling model ×1.15, `model_tint` olive — done |
| `blood_ravager` | Blood Ravager | ravager (`RavagerBrain`) | blood beast: fast, leap at 6–10 m, bleed | `ENM_BloodRavager_HQ` (Meshy, `Charge` = jump attack) — done |
| `sporebloat` | Sporebloat | melee (slow) | mutated fungus; bursts on death into a 3 s poison cloud (Blight) | `ENM_Sporebloat_HQ` (Meshy, spore emission) — done |
| `rootbound_druid` | Rootbound Druid | support | heals allies, wards; regrow | Cultist model, `model_tint` moss — done |
| `gnarlmaw` | Gnarlmaw, the Root-Gorger | boss (mini) | §4.4 | new (Meshy) |
| `thorn_mother` | Mother of the Thornheart | boss | §4.5 | new (Meshy) |

**FP-09d implementation:** data in `data/enemies/<id>.tres`; the Ravager's leap is `RavagerBrain`
(a `KnightBrain` with the guard off and the charge retuned: 6–10 m, 0.55 s windup, 17 m/s, ×1.35 hit,
4 s bleed instead of a stun). Reused models take `EnemyDefinition.model_tint` (base-colour multiply,
`CharacterVisual.set_albedo_mult`). Tests: `tests/integration/test_bloodwood_enemies.gd`.

**Resistances:**
- plants: fire −25, poison 40, cold 0;
- beasts: physical armour, poison 20;
- sporebloats: poison 75.

The bosses use the Day 12 boss data (phases, patterns, seal). New boss patterns:
- `root_spikes`: delayed circles under the target;
- `spit_volley`: a fan of poison projectiles;
- `summon_from` a point;
- `blight_pools`: hazards that spawn during the fight;
- `sap_nova`: like the Ash King's ember nova.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q5 The East Road | Captain Marr (after the Ash King) | enter Thornwatch; talk to Grovekeeper Seren | xp, flask |
| Q6 The Bleeding Glade | Seren | enter the Glade; burn the Bloodbloom (event) | xp, ash shards |
| Q7 Rot and Lantern | Seren | light the three cleansing lanterns; defeat the Mire Matron; hold the Heartwood Ember | xp, passive point |
| Q8 The Hollow Root | Seren | enter the Hollow Root; burst both heart sacs; defeat Gnarlmaw; hold the Thornheart Seed | xp, crafting recipe |
| Q9 Mother of the Thornheart | Seren | enter the Thornheart; defeat the Mother | xp, passive point, unique item |
| S2 Sap for the Caravan (side) | Old Tamsin | collect 5 bloodsap clusters (dropped by sporebloats and plants in the Rotmire) | gold, a support gem |

**As built (FP-09h, v0.100014):**
- Quest data: `data/quests/q5_east_road … q9_thornheart.tres`, `s2_sap_caravan.tres`.
- Quest lines are written for Marr (Q5), Seren (Q5 hand-in and Q6–Q9) and Tamsin (S2).
- Q7 and Q8 both open after Q6; Q9 needs both.
- Q7 counts the Matron through her defeat flag (`event`) and the Ember through the quest bag.
- Systems pass (FP-09h systems agent) closed the earlier gaps:
  - Q8 teaches the locked smithy recipe **Rootgraft** (`reward_recipes`).
  - S2 is a real `collect` objective: 5 bloodsap clusters (`data/quest_items/bloodsap_cluster.tres`) dropped
    at 50 % by sporebloats, thornlings, briar spitters and rootbound druids in the Rotmire while the quest
    needs them. It pays a Shard of Ascension and two Shards of Renewal plus the **Festering** support gem
    (`reward_gems`).
  - Remaining deviation: "gold" is paid in shards — the game has no gold counter by design.
- Uniques:
  - Thornmother's Embrace: armour, life, life regeneration, 50 % poison resistance (new stat `res_poison`)
    and 15 % chaos resistance; legendary effect `thorn_bloom` (a kill grants Thorns for 3 s: melee hits
    taken return 40 % of their damage).
  - Rootsplitter: drop level 9, more physical and damage-over-time damage, leech; legendary effect
    `root_splitter` (40 % more damage to Rooted or Poisoned enemies).
  - Both have Blender-rendered icons.

**New unique items:**
- Q9 reward: **Thornmother's Embrace**, a body armour. It regenerates life and gives poison resistance;
  each kill grows a thorn that returns damage for 3 s.
- Rare boss drop: **Rootsplitter**, a two-handed axe that deals more damage to rooted or poisoned enemies.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Blight status | stacking corruption with an Overgrown root at 10 stacks | `status_effects` data (`decay_one_stack`, `max_life_loss_per_stack`, `on_max_status`, `cleansed_by_fire`) + `StatusController` | done (FP-09c) |
| Blight hazard kind | applies Blight; can be disabled by a world flag | `LayoutHazard.kind = "blight"`, `off_flag`; `Hazard.lifetime` for temporary clouds | done (FP-09c) |
| Cleansing lantern | switch style that sets its flag and lights up | `LayoutPoint.SwitchStyle.LANTERN` | done (FP-09c) |
| Heart sac | switch style "burst" with a wet burst VFX | `LayoutPoint.SwitchStyle.SAC` | done (FP-09c) |
| Sphincter gate | organic gate whose petals withdraw into the ring | `LayoutDoor.Model.SPHINCTER` | done (FP-09c) |
| Regrowth | plant enemies rise once from a sprout unless killed by fire | `EnemyDefinition.regrow`, `regrow_time`, `regrow_life` + `Enemy` (state `sprout`) | done (FP-09c) |
| Death burst | sporebloats leave a poison cloud on death | `EnemyDefinition.death_hazard`, `death_hazard_radius`, `death_hazard_time` | done (FP-09c) |
| Region lighting presets | Bloodwood look (green-red canopy, dense fog) | `RegionComposition.BLOODWOOD` |
| Ambience and music | "canopy", "bog", "root" and "heart" beds | `MusicDirector.AMBIENCE` |
| Boss patterns | root_spikes, spit_volley, blight_pools, sap_nova | `BossBrain` |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_bloodwood_kit.py`

| Piece | Description |
|---|---|
| `Blood_Tree_A`, `Blood_Tree_B` | twisted bloodwood trees with red-black bark, weeping sap streaks, sparse dark-red canopy |
| `Blood_Tree_Giant` | a huge border tree with buttress roots (border, blocks) |
| `Blood_Tree_Hollow` | the giant hollow tree: the Hollow Root's entrance |
| `Blood_Thicket` | a dense thorn thicket (border, blocks) |
| `Blood_Thorn_Wall` | a gate-sized thorn wall (the doors of §4.3 and §4.5) |
| `Blood_Roots` | surface roots crossing the ground (dressing) |
| `Blood_Bloom` | the giant flower pod (event centrepiece) |
| `Blood_Fungus_A`, `Blood_Fungus_B` | glowing fungus clusters (light sources) |
| `Blood_Reeds` | bog reeds |
| `Blood_Log`, `Blood_Stump` | fallen trunk and stump with bracket fungi |
| `Blood_Rock_Moss` | mossy rocks |
| `Blood_Boardwalk` | a 4 m boardwalk segment on posts |
| `Blood_Lantern` | the cleansing lantern (iron cage on a post, white-gold flame) |
| `Blood_Standing_Stone` | a warden stone with a root-grown face |
| `Root_Wall`, `Root_Pillar`, `Root_Arch` | dungeon walls of flesh-like wood with veins |
| `Root_Heart_Sac` | a pulsing sac on root stalks (switch model) |
| `Root_Sphincter` | the organic gate |

- **Ground materials:** moss, blood soil, leaf litter, bog (dark wet), sap (glossy red, faint glow), root
  flesh (dungeon floor).
- **Thornwatch** reuses the village kit (palisade, houses, carts, woodpile) with moss on the ground.

### 8.2 Generated (Meshy)

| Asset | Kind | Pipeline | Credits (estimate) |
|---|---|---|---|
| Thornling | enemy | text-to-image reference → image_to_3d t2.5 (t-pose) → texture n1 → rig → 5 clips | 39 (done) |
| Blood Ravager | enemy | same (hunched biped), +Charge clip | 42 (done) |
| Sporebloat | enemy | same | 39 (done) |
| Gnarlmaw | mini-boss | same, 7 clips | ~48 |
| Mother of the Thornheart | boss | same, 7 clips | ~48 |
| Grovekeeper Seren | NPC (idle, talk) | same, 2 clips | ~36 |
| The Thornheart | hero prop | text-to-3D t2 → PBR texture | ~15 |
| Bloodbloom pod | hero prop (if the procedural one reads poorly) | same | ~15 (optional) |
| Ability, status and item icons | 2D | image-to-image (3 each) | ~15 |
| **Region total** | | | **~280–300** |

The balance before FP-09 is about 1,930. After the region it is about 1,640, which keeps the 500 reserve
with room for the five regions still to come at about 230 each.

## 9. Build order (FP-09 sub-blocks)

1. **FP-09a:** this plan.
2. **FP-09b:** the Bloodwood kit (Blender) and the ground materials; contact sheets; the light preset.
3. **FP-09c:** the regional systems: Blight, the blight hazard, the lantern and sac switches, regrowth,
   death bursts. Tests.
4. **FP-09d:** the enemies. Data, brains and Meshy models: Thornling, Blood Ravager and Sporebloat, plus
   the reuses (Briar Spitter, Rootbound Druid). Tests.
5. **FP-09e:** the areas, Thornwatch and the Glade, with the east road from Ashfall Camp.
6. **FP-09f:** the Rotmire and the Hollow Root with Gnarlmaw.
7. **FP-09g:** the Thornheart and the Mother of the Thornheart.
8. **FP-09h:** quests Q5–Q9 and S2, NPCs, dialogue, the uniques. The region driver goes from Ashfall Camp
   through the Thornheart for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once;
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

Fog and glowing fungi are capped at 12 dynamic lights per area. The rest use the emissive material
without a light.

## 11. Acceptance
- [ ] All five areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q5–Q9 can be completed by the region driver from a character who has beaten the Ash
  King, for every class.
- [ ] Blight, lanterns, regrowth and death bursts work and are tested.
- [ ] The dungeon plays through: heart sacs, the sphincter, Gnarlmaw, the Seed.
- [ ] The boss fight works: three phases, seal, reward, return.
- [ ] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.
