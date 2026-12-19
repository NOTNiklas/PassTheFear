# Region III – The Sunken Crown (FP-10)

Master Plan §7 and §77 ("Region III produzieren"). *Theme: a sunken high civilisation. Drowned and
underwater architecture, ancient mages, ruins, currents, hidden treasure vaults. Main boss: the Drowned
Emperor.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the Bloodwood plan (REGION_BLOODWOOD.md) and reuses its systems: the layout composer, ground,
packs, waypoints, switches, doors, events, hazards, NPCs, quest objectives, the region driver, regional
hub respawn and the data-driven boss controller. Levels 11–15 (Region II ends at level 10).

## 1. Story frame (original)

The Ashfall did not burn the third fragment's land, nor make it grow. It made the sea *let go*.

- Long before the Ashfall, the **Tidecrown Dominion** ruled the coast from **Vael Ithra**, a city of
  tide-mages who bound the sea with runes. When their last sovereign tried to bind the tide forever, the
  sea took the city in a single night. For a thousand years it lay under forty fathoms.
- The third fragment fell into the bay. Its power, *the will to endure*, reached the drowned sovereign
  in his sealed sanctum. The sea drew back from the ruins in a vast trough, held open by the fragment's
  will: streets, palaces and vaults stand in the open air again, still dripping, still crowned with coral.
- The drowned court woke with it. The **Drowned Emperor** sits again on a throne of coral and believes
  his reign never ended. Every current in the trough flows at his command.
- After the Mother of the Thornheart falls, Grovekeeper Seren tells the Ash-born that the wardens' old
  coast road leads north to **Saltmere Landing**, a fishing village on the cliff above the bay, where
  the sea "stopped breathing" the night the Ashfall came.
- At Saltmere, the **Tide-Reader Oriel**, the last keeper of the Dominion's lore, says the Emperor's
  bargain with the fragment was offered to him, not taken: someone knew where the fragments would fall
  (the "planted" thread from Region II, continued for FP-15).

## 2. Area flow

```
  Thornwatch (Region II hub) ── coast road (after the Mother) ──┐
                                                                │
                       ┌────────────────────────────────────────▼┐
                       │        Saltmere Landing (hub III)       │  lvl 11  waypoint · trader · smith ·
                       │   a cliff-top fishing village           │          shrine · stash · Oriel
                       └──────────────────┬──────────────────────┘
                                          │ the cliff stair
                       ┌──────────────────▼──────────────────────┐
                       │  The Drowned Causeway (outdoor)          │  lvl 11–12  currents, tide pools,
                       │  waypoint · event "The Turning Tide"     │             wrecks, the Turning Tide
                       └───────┬───────────────────────┬─────────┘
                               │                       │
            ┌──────────────────▼─────────┐   ┌─────────▼──────────────────────┐
            │ The Coral Quarter (ruins)  │   │ The Tide Archive (dungeon)      │  lvl 13
            │ lvl 12–13, three sluices,  │   │ flooded library, rune locks,    │
            │ named Archivist Thessane   │   │ mini-boss Corallith →           │
            │ → the Tide Sigil           │   │ the Pearl Vaults (treasure)     │
            └──────────────────┬─────────┘   │ → the Pearl Seal                │
                               │             └─────────┬──────────────────────┘
                               │  needs the Tide Sigil + the Pearl Seal
                       ┌───────▼───────────────────────▼─────────┐
                       │ The Crown Sanctum (boss)                 │  lvl 15
                       │ the Drowned Emperor                      │
                       └──────────────────────────────────────────┘
```

**Area ids:** `saltmere`, `causeway`, `coral_quarter`, `tide_archive`, `pearl_vaults`, `crown_sanctum`.
`SceneRouter.AREAS` entries carry `"hub": "saltmere"` (regional respawn, as in Region II).

**Way in:** Thornwatch gets a coast road, a portal marked "Saltmere Landing". It needs the world flag
`thornheart_defeated` and shows "The coast road is choked with thorns while the Mother lives." until then.
It is composed last in `thornwatch.gd` so the outpost's other placements do not move (the FP-09e rule;
the Region II area files are otherwise untouched).

**Target time for a first play-through:** about 70–90 minutes.
- Saltmere Landing: 5 minutes;
- the Causeway: 20;
- the Coral Quarter: 20;
- the Tide Archive and the Pearl Vaults: 20;
- the Crown Sanctum: 10.

## 3. Regional mechanics

### 3.1 Currents (moving water) — built (FP-10a)
The trough is drained, but the water that is left still moves at the Emperor's will.
- **Current** (`Hazard.kind = "current"`, `LayoutHazard.kind = "current"`): a channel, round pool or
  rectangle of flowing water. It does no damage. Every physics frame it carries the player and every
  ordinary enemy standing in it along its forward axis (the node's −Z, so the marker's Y rotation aims it)
  at `flow` m/s. Default 3 m/s; a slow tidal flat 1.5, a mill-race 5.
- **Whirlpool** (`kind = "whirlpool"`): drags bodies towards its centre at `flow` m/s; the eye (0.35 m) is
  calm so bodies settle instead of jittering. A negative flow throws bodies out (a spring).
- Bodies move with `move_and_collide`: walls, columns and closed doors stop them. **Bosses stand fast.**
- **Wet:** standing in moving water soaks (status `wet`, refreshed every 0.5 s for 2 s). The existing
  reactions do the rest: lightning on a wet target makes **electrified ground**, fire on it a
  **steam burst**. Enemies in the water are soaked too, so a current that sweeps a pack together is a
  lightning build's best friend.
- **Sluices:** a current with an `off_flag` stills when the flag is set (a lever now, the **sluice wheel**
  switch style from FP-10c later). Lowering three sluices in the Coral Quarter drains the way to Archivist
  Thessane's reading hall.
- **Design use:** currents are terrain, not traps. They speed the player down the causeway, push packs into
  chokepoints, cut a straight route into a longer dry one, and in the boss fight sweep the player round
  the arena. They never push the player off the map: every water hazard sits on walkable ground bounded by
  colliders.
- **Brine Bloats** burst into a 3 s whirlpool on death (`death_hazard = "whirlpool"`): a short pull towards
  the corpse.

**Implementation:** `scripts/world/hazard.gd` (`WATER_KINDS`, `DEFAULT_FLOW`, `flow`, `flow_at()`,
`carry_all()`, `carry()`), `AreaBase.hazard(..., kind, flow)` (flow `NAN` = the kind's default),
`LayoutHazard.kind` enum + `flow` export with an arrow preview, death-burst colour in `Enemy`. Tests:
`tests/integration/test_sunken_systems.gd` (7 tests).

### 3.2 The tide-mages' locks (dungeon puzzle)
Doors in the Archive and the Vaults are sealed by rune locks: a door with two or three flags, each set by
a **rune obelisk** switch (the existing beacon switch on the `Sunk_Obelisk` model). The sluice wheel
(`Sunk_Sluice`) and the rune obelisk are the region's two switch models. No new door logic: `LayoutDoor`
with flags, plus a new model `VAULT` (the round door rolls aside, FP-10c).

### 3.3 Hidden treasure vaults
The Dominion hid its wealth in sealed vaults. Each outdoor area hides one **vault alcove** behind a
breakable or switch-opened wall, guarded by a rare pack, with a `Sunk_Treasure` heap and a chest that rolls
at +100 % rarity. The Pearl Vaults are the big one (§4.5). The area map shows a vault only once found.

### 3.4 The Turning Tide (event)
The Causeway's central plaza is a dry basin. Event `causeway_turning_tide` (like the Bloodbloom): the sea
pours back in through three culverts as whirlpools open, three waves of drowned rise from the water, then
the switch "Seal the culverts" (a sluice wheel) stills the water and opens the reward chest.

## 4. Areas

### 4.1 Saltmere Landing (hub III, level 11)
A cliff-top fishing village, about 50 × 50 m, reusing the village kit (houses, carts, fences, palisade)
with nets, boats on blocks and the Sunken dressing (shells, kelp drying on racks). The cliff edge looks
down into the drained bay: the ruins of Vael Ithra in mist below.

| Point | Content |
|---|---|
| Lighthouse (north) | the save shrine: a cold brazier (`Sunk_Brazier`) in a ruined lighthouse base; **Tide-Reader Oriel** beside it (quest giver) |
| Net sheds (east) | the smithy (service) |
| Harbour wall (west) | **Old Tamsin** (trader; the caravan came north) |
| Fish market (south) | stash; campfire; refugees |
| Waypoint (centre) | |
| South gate | the coast road back to Thornwatch |
| Cliff stair (north-east) | down into the Drowned Causeway |

### 4.2 The Drowned Causeway (outdoor, levels 11–12)
About 110 × 150 m. A processional causeway across the exposed sea floor from the cliff foot to the city
gate: wet flagstones, tide pools, wrecked barges, kelp beds, toppled colossi.
- **The cliff foot:** the waypoint, a wreck with a chest.
- **The tidal flats:** a wide slow current (1.5 m/s) across the causeway, two packs.
- **The broken colossus:** the fallen head of a mage-king (`Sunk_Statue_Fallen`) beside the road (lore
  sign, a vault alcove behind its crown).
- **The Plaza of Tides** (centre): the Turning Tide event (§3.4), the second waypoint.
- **Exits:** south to Saltmere (the cliff stair), north-west to the Coral Quarter through a broken arch,
  north-east to the Tide Archive (a stair down into a half-flooded portico).
- **Monsters:** about 50 in 10 packs (courtiers, reef stalkers, tidecallers, brine bloats), plus the event.

### 4.3 The Coral Quarter (ruined city, levels 12–13)
About 100 × 120 m of palace streets overgrown with coral, with mill-races (5 m/s currents) running down
the old canals.
- **Three sluice wheels**, each at a canal head guarded by a pack. Each stills one canal; all three still
  the moat round the reading hall.
- **Pearl Archivists** heal and ward the packs here (kill them first).
- **Archivist Thessane:** a named rare Tidecaller with her guard of Crownguards in the reading hall. She
  drops the **Tide Sigil** (quest item).
- A waypoint at the arch; a shrine; a vault alcove behind a ruined wall.

### 4.1–4.3 As built (FP-10c/d/e, 2026-12-18)
Compositions `tools/layout/areas/{saltmere,causeway,coral_quarter}.gd`, scripts
`scripts/world/{saltmere,causeway,coral_quarter}.gd`, tests `tests/integration/test_sunken_areas.gd`.

- **Levels (SceneRouter):** saltmere 11, causeway 11, coral_quarter 12, all with hub `saltmere`. Music
  ambience: the three areas use `tide`; `tide_archive` → `archive`, `pearl_vaults` → `vault`,
  `crown_sanctum` → `sanctum` (loops already in `MusicDirector`).
- **Coast road (Thornwatch):** a third palisade gate at screen angle 118° (up-left, `_coast_road()` clears the palisade
  and towers along the road) with a portal to `saltmere` / `from_thornwatch`, locked until
  `thornheart_defeated`. Saltmere's coast road portal leads back to Thornwatch's `from_saltmere`.
- **Saltmere:** as planned (§4.1). The shrine is a `Sunk_Brazier` with a breathing turquoise light; the cliff
  stair is a `Sunk_Arch` portal (`causeway` / `from_saltmere`). Oriel: `data/npcs/oriel.tres`, `quest_lines`
  empty (Q10 is the tides block's); her greetings change on `causeway_turning_tide` and
  `coral_thessane_defeated`.
- **Causeway:** about 100 × 140 m. One waypoint, at the Plaza of Tides (not at the cliff foot: the cliff
  stair portal is 25 m away). The Turning Tide (`causeway_turning_tide`, radius 12, 3 waves) spawns each
  wave from three culverts; when it starts, the culverts open into whirlpools (flow 2.6). The sluice
  switch beside the plaza ("Seal the culverts", needs the event) sets `causeway_culverts_sealed`, stills
  them and leaves a chest. The colossus has its lore sign; the vault alcove behind it is a VAULT door
  opened by a rune obelisk (`causeway_vault`), with a guard pack and two chests. The north-east portico
  to the Tide Archive is a sign ("too deep to pass") and the spawn `from_archive` until FP-10f.
- **Coral Quarter:** about 100 × 120 m. Three canals (5 m/s), each with a sluice switch and a guard pack
  at its head: flags `coral_sluice_west`, `coral_sluice_north`, `coral_sluice_east`. Each stills its canal
  and one side of the moat (4 m/s). The reading hall's IRON gate needs all three flags; a counter
  message shows "Sluices closed: n / 3". **Archivist Thessane** is a FIXED encounter (tidecaller, rare,
  +1 modifier) with a guard pack: `defeat_flag` `coral_thessane_defeated`, drops the quest item
  `tide_sigil` (`data/quest_items/tide_sigil.tres`). Waypoint and the pearl-altar shrine at the entry
  arch; a VAULT alcove with a rune obelisk (`coral_vault`) in the south-east.
- **Quest hooks for FP-10g:** Q10 enter `saltmere` + talk `oriel`; Q11 event `causeway_turning_tide` +
  interact `causeway_culverts_sealed`; Q12 interact the three `coral_sluice_*` flags, kill flag
  `coral_thessane_defeated`, item `tide_sigil`; S3 the vault flags `causeway_vault` / `coral_vault`.

### 4.4 The Tide Archive (dungeon, level 13)
The flooded library of the tide-mages under the Causeway: about six chambers joined by corridors.

| Chamber | Content |
|---|---|
| Portico | the waypoint; the first pack |
| Stacks | two packs among shelves; **rune obelisk A** |
| The Reading Pool | a whirlpool room: three whirlpools between islands of floor; an ambush event (brine bloats, reef stalkers) |
| Scriptorium | **rune obelisk B**; a chest; currents along the aisles |
| The Sealed Stair | a rune-locked door (both obelisks) down to the Pearl Vaults |
| — | the Pearl Vaults (§4.5) |

### 4.5 The Pearl Vaults (treasure dungeon, level 14)
Three vault halls behind the Sealed Stair, heaped with the Dominion's treasure.
- **Vault halls:** treasure heaps (`Sunk_Treasure`), two packs of Crownguards, two bonus chests.
- **The Warden's Hall:** the mini-boss **Corallith, the Vault Warden**, a coral-grown guardian construct
  of the tide-mages. Behind it the great vault door (`Sunk_Vault_Door`).
- Defeat drops the **Pearl Seal** (quest item) and opens the vault door: the reward room (a guaranteed
  rare chest) and a portal back to Saltmere.

**Corallith** (`corallith`, mini-boss, own model):

| Phase | Life | Behaviour |
|---|---|---|
| 1 | 100–50 % | `cleave`, `slam` with `cracks_on_slam` (coral shards); `rifts` (3) at range |
| 2 | < 50 % | `leap` at range; summons 2 Crownguards (`summon_enemy_id`); `nova_interval` 10 s (r 6, "the vault-lock pulses"); faster (`speed_mult` 0.85) |

### 4.4–4.5 As built (FP-10f, 2026-12-18)
Compositions `tools/layout/areas/{tide_archive,pearl_vaults}.gd` on a shared helper
`tools/layout/sunken_dungeon.gd` (rooms and corridors walled with `Sunk_Wall`, frieze inward; braziers and
treasure heaps with gold lights), scripts `scripts/world/{tide_archive,pearl_vaults}.gd`, tests
`tests/integration/test_tide_archive.gd` (5 tests).

- **Levels (SceneRouter):** `tide_archive` 13, `pearl_vaults` 14, both with hub `saltmere`. Ambience
  `archive` and `vault` (already mapped). Loading art `assets/ui/loading/{tide_archive,pearl_vaults}.jpg`
  (the Reading Pool; the west vault hall's gold).
- **Way in:** the Causeway's north-east portico sign ("too deep to pass") is now a portal
  (`tide_archive` / `from_causeway`); the archive's portico stair leads back to `causeway` / `from_archive`.
  Only that marker changed in `causeway.gd`.
- **Tide Archive** (about 110 × 85 m, 6 chambers):
  - Portico: the waypoint, a lintel sign with the hint ("two locks, two keys"), a pack.
  - Stacks: toppled shelving, two packs, **rune obelisk A** (`archive_obelisk_a`).
  - Reading Pool: three whirlpools (flow 2.2) between islands of floor; the ambush event
    `archive_reading_pool` (2 waves of brine bloats, reef stalkers and courtiers, reward chest).
  - Scriptorium: two aisle currents (3 m/s, opposite directions), a chest, braziers, a pack,
    **rune obelisk B** (`archive_obelisk_b`).
  - Sealed Stair: a VAULT door needing both obelisk flags; a guard pack in front of it; beyond it the
    portal `pearl_vaults` / `from_archive` and the spawn `from_vaults`. A "Rune locks woken: n / 2"
    counter message.
  - Rune vault (S3): a VAULT door in the Reading Pool's west wall (`archive_vault`), its obelisk hidden in a
    niche off the Scriptorium's north wall; a treasure heap and two chests inside.
  - 22 enemies in packs plus 11 in the ambush; 5 water hazards; 6 dynamic lights.
- **Pearl Vaults** (about 90 × 105 m):
  - Landing: the portal back to the archive (`tide_archive` / `from_vaults`), the waypoint, a sign.
  - Three vault halls: 8 treasure heaps (`Sunk_Treasure`; 12 in the area) in gold brazier light. The
    west and east halls each hold a Crownguard pack (`crownguard_west`, `crownguard_east`; crownguards
    and a pearl archivist) and a bonus chest. The centre hall has a mage-king statue and a small pack.
  - The Warden's Hall: a ring of drowned columns and four braziers. The `LayoutBoss` **Corallith**
    (level 14 + 1) seals the gate behind the player. `defeat_flag` `corallith_defeated`; it drops the quest
    item `pearl_seal` (`data/quest_items/pearl_seal.tres`).
  - The great VAULT door (flag `corallith_defeated`) opens onto the reward room. The area script puts a
    chest there with `Interactable.guaranteed_rare = 1` (a rare-or-better roll on top of the usual drops,
    new in FP-10f). The return portal to `saltmere` / `default` appears there 3 s after the defeat.
  - 14 enemies plus Corallith and its 2 summons; 10 dynamic lights.
- **Corallith:** `data/enemies/corallith.tres` (archetype boss, life 760 + 110/level, armour 160, cold 40,
  fire 20, lightning −15, chaos 30, bleed on hit); `data/bosses/corallith.tres` (5 loot rolls, 1
  guaranteed rare, coral accent); phases `data/boss_phases/corallith_p1/p2.tres` exactly per the table
  above. The phase-2 message carries "the vault-lock pulses"; novas have no own message.
  - **Model:** reuse placeholder, own Meshy model pending. It uses the rigged Slag Overseer HQ
    (`bos_slag_overseer_hq`, target `enemy:corallith` added; 2.6 m) at `model_scale` 1.2 with a coral
    `model_tint`. The overseer's sledgehammer attachment comes with it.
- **Quest hooks for FP-10g/h:** Q13 enter `tide_archive`; interact `archive_obelisk_a`,
  `archive_obelisk_b`; kill flag `corallith_defeated`; item `pearl_seal`. S3 vault flag `archive_vault`.

### 4.6 The Crown Sanctum (boss, level 15)
The Emperor's throne hall at the bottom of the trough: a round hall of drowned columns open to the sky,
water streaming down its walls. The approach: two packs, a waypoint, the statues of the mage-kings.
- The entry is the **Crown Gate** (`LayoutDoor` VAULT model): it needs the **Tide Sigil** (flag) **and**
  the **Pearl Seal** (item).

**The Drowned Emperor** (`drowned_emperor`, boss, own model, accent colour turquoise):

| Phase | Life | Patterns (existing) | Arena |
|---|---|---|---|
| 1 | 100–66 % | `cleave`, `cleave`, `slam`; `volley` (7 tide bolts, 60°) at range | – |
| 2 | 66–33 % | `cleave`, `slam`, `volley`, `rifts` (4); `leap` at range | summons 2 Drowned Courtiers at r 5; `pool_interval` 8 s: telegraphed **whirlpools** under the player (`pool_kind`, new, see below) |
| 3 | < 33 % | `cleave`, `slam`, `volley` (11, 100°), `rifts` (6); `leap` at range; `speed_mult` 0.75 | `nova_interval` 11 s (r 7, "the tide breaks"); `edge_kind = "current"`, `edge_radius` 12: **the maelstrom**, a ring of current that sweeps the player round the arena edge while its edge damage (×0.15) punishes staying out there |

- Engaging seals the hall. Defeat sets `drowned_emperor_defeated`, drops a guaranteed rare-or-better
  item, the unique of Q14 and opens the portal home to Saltmere.
- **The maelstrom is built** (FP-10a): `BossPhaseData.edge_kind = "current"` → `Boss.build_edge()` puts 18
  current pieces round the ring, each turned so it flows along the tangent. Tested.

**New mechanics (at most two):**
1. **Water hazards** (current, whirlpool, the maelstrom edge) — built in FP-10a (§3.1).
2. **`BossPhaseData.pool_kind`** (built in FP-10g, see 4.6.1): the pools `pool_interval` spawns are blight today;
   `pool_kind = "whirlpool"` would spawn a whirlpool (pull 2.6 m/s, 8 s) instead of blight mire. A
   five-line change in `Boss._spawn_pool` plus a test.

### 4.6.1 As built (FP-10g, 2026-12-18)
Composition `tools/layout/areas/crown_sanctum.gd`, script `scripts/world/crown_sanctum.gd`, tests
`tests/integration/test_crown_sanctum.gd`, loading art `assets/ui/loading/crown_sanctum.jpg`.

- **Routing:** `crown_sanctum`, level 15, hub `saltmere`, ambience `sanctum`. About 60 × 96 m.
- **Way in:** Saltmere's **drowned stair** (north-west, a `Sunk_Arch` against the cliff, composed last in
  `saltmere.gd` so the village keeps its placements): portal `crown_sanctum` / `from_saltmere`, locked until
  `corallith_defeated`, the Thornwatch coast-road pattern. Saltmere has the spawn `from_sanctum`; the
  Sanctum's entry arch leads back to it.
- **Approach:** a waypoint by the entry arch; the **Way of the Mage-Kings**, three pairs of `Sunk_Statue_King`
  facing each other across a flagstone road, with a lore sign; two packs (`approach_low` ×5,
  `approach_high` ×6); a pearl-altar shrine before the gate.
- **The throne hall:** a ring of 17 `Sunk_Wall` (radius 18.5 m) with drowned columns, shallows on the rim,
  the dais (`Sunk_Stairs`) under a great mage-king statue, two braziers with **warm** lights, and treasure.
  The **Crown Gate** is the gap in the ring: a `LayoutDoor` VAULT with `flags` `coral_thessane_defeated` (the
  Tide Sigil) and `required_item` `pearl_seal`, and warm lamps either side. `gate_ready()` in
  `scripts/world/crown_sanctum.gd` reports both.
- **The Emperor:** `LayoutBoss` `drowned_emperor` (level 16) before the throne, a seal across the gate,
  `defeat_flag` `drowned_emperor_defeated`, and a return portal `saltmere` / `from_sanctum` 3 s after the defeat.
- **Data:** `data/enemies/drowned_emperor.tres`, `data/bosses/drowned_emperor.tres`,
  `data/boss_phases/drowned_emperor_p1..p3.tres`, all as in the table above.
- **Whirlpool pools:** `BossPhaseData.pool_kind` ("" = blight, "whirlpool"). `Boss.spread_pool` telegraphs
  in turquoise, and `Boss.spawn_pool` leaves a `Hazard` of kind "whirlpool" with pull `Boss.WHIRLPOOL_PULL`
  (2.6 m/s) for `pool_time` (8 s). The live pools are kept in `Boss.pools`.
- **Model (placeholder):** the Ash King's rigged HQ model, through the registry target `enemy:drowned_emperor`
  (in entry `bos_ash_king_hq`, with `target_notes` "placeholder, own Meshy model pending"). It plays at
  `model_scale` 1.3 with a turquoise `model_tint` and keeps the Ash King's greatsword. The Emperor's own
  model (§8.2) is still to do.
- **Perf:** 11 enemies plus the Emperor at start; 0.32 ms AI, 1 672 nodes, 482 draw calls
  (PERFORMANCE_BUDGETS.md).

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `drowned_courtier` | Drowned Courtier | melee | the drowned court; soaks (Wet 40 %) | `ENM_DrownedCourtier_HQ` (Meshy) — done |
| `tidecaller` | Tidecaller | ranged | drowned sea-mage; cold bolts that chill | `ENM_Tidecaller_HQ` (Meshy, `Attack` = charged spell cast) — done |
| `reef_stalker` | Reef Stalker | ravager (`RavagerBrain`) | eel-and-crab predator; leap at 6–10 m, bleed; armoured | `ENM_ReefStalker_HQ` (Meshy, `Charge` = jump) — done |
| `crownguard` | Sunken Crownguard | knight (`KnightBrain`) | the Emperor's guard; shield and charge; soaks | Ashbound Knight model, `model_tint` sea-green — done |
| `brine_bloat` | Brine Bloat | melee (slow) | bloated drowned; bursts into a 3 s whirlpool on death | Sporebloat model, `model_tint` sea-blue — done |
| `pearl_archivist` | Pearl Archivist | support | heals and wards allies, chill bolts | Cultist model, `model_tint` pale blue — done |
| `corallith` | Corallith, the Vault Warden | boss (mini) | §4.5 | model: reuse placeholder, own Meshy model pending (Slag Overseer HQ ×1.2, coral tint) — data done (FP-10f) |
| `drowned_emperor` | The Drowned Emperor | boss | §4.6 | new (Meshy) |

**FP-10a implementation:** data in `data/enemies/<id>.tres`. The three new Meshy models are about 0.95 m
tall as generated and are played at `model_scale` 1.9–2.0 (the same value is in the registry entry, which
the asset test multiplies in). Reused models carry `model_tint`; their registry entries list the new ids
as extra targets (`enm_ashbound_knight_hq` → `enemy:crownguard`, `enm_sporebloat_hq` →
`enemy:brine_bloat`). Tests: `tests/integration/test_sunken_enemies.gd`.

**Resistances** (the drowned resist cold and conduct lightning):
- the drowned (courtier, tidecaller, archivist): cold 40–50, lightning −20, chaos 20;
- reef stalkers: armour 70, cold 30, lightning −20;
- crownguards: armour 140, cold 40, fire 20, lightning −20;
- brine bloats: cold 60, chaos 30, lightning −30.

Stats are a step above their Bloodwood counterparts (life ×1.15–1.25 base; damage +0.5–1 base) on top of
the per-level growth.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q10 The Coast Road | Seren (after the Mother) | enter Saltmere Landing; talk to Tide-Reader Oriel | xp, flask |
| Q11 The Turning Tide | Oriel | enter the Causeway; survive the Turning Tide and seal the culverts (event) | xp, ash shards |
| Q12 Sluice and Sigil | Oriel | lower the three sluices; defeat Archivist Thessane; hold the Tide Sigil | xp, passive point |
| Q13 The Pearl Vaults | Oriel | enter the Tide Archive; wake both rune obelisks; defeat Corallith; hold the Pearl Seal | xp, crafting recipe |
| Q14 The Drowned Emperor | Oriel | enter the Crown Sanctum; defeat the Drowned Emperor | xp, passive point, unique item |
| S3 What the Sea Kept (side) | Old Tamsin | find the three hidden vault alcoves (Causeway, Coral Quarter, Archive) | gold, a support gem, a rare ring |

**NPCs:**
- **Tide-Reader Oriel** (`oriel`, new `NpcDefinition`): the last keeper of the Dominion's lore, blind,
  reads the tide by sound. Greeting, lore topics (the Dominion, the night of the drowning, the fragment's
  bargain), quest lines Q10–Q14. Model: the villager NPC set with a sea-blue tint, or a Meshy NPC if the
  budget allows (§8.2).
- **Old Tamsin** trades at Saltmere as well (her caravan came north) and gives S3.
- **Seren** gets a farewell line pointing north (Q10 giver).

**New unique items:**
- Q14 reward: **The Tidebound Diadem**, a helmet. Adds cold resistance and maximum mana; while you stand
  in water (any current) your skills cost no mana for 2 s after a kill, and you are immune to being
  carried.
- Rare Emperor drop: **Undertow**, a staff. Lightning damage; hits on Wet enemies chain to a second Wet
  enemy within 6 m.
- Rare Corallith drop: **Vaultwarden's Bulwark**, a shield with high armour; blocking a hit grows a coral
  ward (+armour) for 3 s.

### 6.1 As built (FP-10h quests, NPCs and uniques, 2026-12-18)
Tests: `tests/integration/test_sunken_quests.gd`.

| Quest id | Giver → turn-in | Objectives (type:target) | Reward |
|---|---|---|---|
| `q10_coast_road` | seren (after `q9_thornheart`) → oriel | enter:saltmere, talk:oriel | 4 600 xp, a life and a mana flask |
| `q11_turning_tide` | oriel | enter:causeway, event:causeway_turning_tide, interact:causeway_culverts_sealed | 4 900 xp, 3 ash shards |
| `q12_sluice_and_sigil` | oriel (after Q11) | interact:coral_sluice_west/north/east, event:coral_thessane_defeated, item:tide_sigil | 5 200 xp, 1 passive point |
| `q13_pearl_vaults` | oriel (after Q11) | enter:tide_archive, interact:archive_obelisk_a/b, event:corallith_defeated, item:pearl_seal | 5 500 xp, recipe `smith_pearlforge` |
| `q14_drowned_emperor` | oriel (after Q12 and Q13) | enter:crown_sanctum, kill_boss:drowned_emperor | 7 000 xp, 1 passive point, `unique_tidebound_diadem` |
| `s3_what_the_sea_kept` (side) | tamsin (after Q10) | interact:causeway_vault, coral_vault, archive_vault | 3 000 xp; 2 Shards of Fortune and 1 of Ascension in place of "gold" (the game has no gold); the Tidal Infusion gem; a **rare** Gold Ring |

- **New quest field:** `QuestDefinition.reward_rare_items`. These bases are rolled at Rare on hand-in and
  listed as "Rare <name>".
- **New recipe:** `smith_pearlforge` (locked, unlocked by Q13): +9 item levels, then a reroll at Rare–Epic.
  It costs a Primal Fragment and two Elemental Cores.
- **NPC lines:** Seren offers Q10, has a farewell line, and after `thornheart_defeated` greets with "the road
  north is open". Oriel has lines for Q10–Q14 and greetings after `corallith_defeated` and
  `drowned_emperor_defeated`. Tamsin gives S3.
- **Uniques.** Icons are rendered with `blender/icons/`, using bespoke models in `item_models.py`.

| Id | Item | Effect (`LegendaryEffects`) | Source |
|---|---|---|---|
| `unique_tidebound_diadem` | helmet | `tidebound`: a kill while Wet grants `tide_surge` for 2 s, during which skills cost no mana (`AbilityRunner.cost_of`). Water cannot carry the wearer (`Hazard.carry_all` asks `stands_fast`), but it still soaks them | Q14 |
| `unique_undertow` | staff | `undertow`: a hit on a Wet enemy chains 60 % of its damage as lightning to the nearest other Wet enemy within 6 m. The chained hit does not chain again | Emperor, 20 % |
| `unique_vaultwarden_bulwark` | shield | `coral_ward`: a blocked hit grants the `coral_ward` status, +300 armour for 3 s (`DamageService` adds `extra_armor`) | Corallith, 20 % |

- **Rare boss uniques:** `ItemBase.boss_drop` and `boss_drop_chance` are rolled by `LootGenerator.boss_uniques`
  in the boss loot (`Enemy`). Because the item names its boss, Corallith's data did not need to change.
- New statuses: `tide_surge` and `coral_ward`.

### 6.2 The region loop (FP-10h, 2026-12-19)
`tests/integration/region3_driver.gd` (extends `region2_driver.gd`) plays the region end to end through the
real NPCs, portals, switches, doors, events and bosses. Run:
`REGION=3 LOOP_CLASSES=warden LOOP_SPEED=4 godot --headless --path . res://tests/smoke.tscn`
(`REGION_LEVEL` default 13, `REGION_SLOT` default 8).

- **Start:** Q1–Q9 done, the Region I and II world flags set (`ash_king_defeated`, `thornheart_defeated`, …),
  the earlier waypoints known. A kit "carried from earlier regions": the best of 40 item-level-12 rares, four
  life and four mana flasks.
- **Route:** Thornwatch (Seren: Q10) → the coast road → Saltmere (Oriel: Q10 in, Q11; Tamsin: S3) → the
  Causeway: the Turning Tide, the culvert sluice, the plaza chest; S3's colossus vault (obelisk among the
  western wrecks) → waypoint home (Q11 in, Q12 + Q13) → the Coral Quarter: S3's vault, the west, north and
  east sluices, the water-gate, Archivist Thessane, the Tide Sigil → the Causeway → the Tide Archive:
  obelisks A and B, the niche obelisk and S3's vault behind the Reading Pool (with its ambush), the Sealed
  Stair → the Pearl Vaults: Corallith, the Pearl Seal, the reward room's chest, the portal home (Q12, Q13,
  S3 in, Q14) → the drowned stair → the Crown Sanctum: the Crown Gate, the Drowned Emperor → the portal home
  (Q14 in, the Tidebound Diadem checked) → save, load, `SaveSnapshot` diff, and every Region III flag, quest,
  waypoint and quest item checked after the load.
- Every boss and named fight has a respawn route, so a death leads back to the fight.

**Results** (assisted bot, `LOOP_SPEED=4`, one seed per class):

| Class | Result | Deaths | Assists | Corallith | Emperor | Kills | Level 13 → | Route (game s) |
|---|---|---|---|---|---|---|---|---|
| warden | 0 failures | 0 | 17 | 15.9 s | 11.7 s | 178 | 19 | 1 487 |
| arcanist | 0 failures | 1 (Coral Quarter, west canal, level 15) | 2 | 17.4 s | 102.9 s | 184 | 19 | 1 560 |
| ranger | 0 failures | 0 | 51 | 16.4 s | 15.4 s | 176 | 19 | 1 390 |

**Balance signals:**
- **XP overshoot.** Q10–Q14 and S3 pay 30 200 xp, about five levels at level 13 (Region II's chain paid about
  15 000). With the kills, every class ends the region at level 19; the region is planned for 11–15. The
  bosses fall in 12–17 s (the Emperor, level 16, took the arcanist 103 s). Halving the Region III quest xp,
  or starting the loop lower, would put the bosses back in range. Not changed here: a balance call.
- The ranger leans on assists (51 refills, mostly in the outdoor packs); the warden needs 17, the arcanist 2.
- Bugs fixed on the way: the vault door's disc and the sluice wheel reparented model meshes without
  clearing their owner, so each VAULT door and sluice printed ~20 engine warnings when an area loaded
  (254 per region run). `door.gd` and `interactable.gd` now clear the owner first.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Water hazards | current (carry along −Z) and whirlpool (pull to centre); soak (Wet); walls stop; bosses stand fast; sluice `off_flag` | `Hazard.kind` "current"/"whirlpool", `flow`, `flow_at`, `carry`; `AreaBase.hazard(..., flow)`; `LayoutHazard.kind`/`flow` | done (FP-10a) |
| Whirlpool death burst | Brine Bloats leave a 3 s whirlpool | `EnemyDefinition.death_hazard = "whirlpool"` (existing field) | done (FP-10a) |
| Maelstrom edge | the boss arena edge becomes a ring of current | `BossPhaseData.edge_kind = "current"`, `Boss.build_edge()` | done (FP-10a) |
| Whirlpool pools | the boss's timed pools as whirlpools | `BossPhaseData.pool_kind`, `Boss.spawn_pool` | done (FP-10g) |
| Rare boss uniques | a unique a boss drops at a chance | `ItemBase.boss_drop`, `LootGenerator.boss_uniques` | done (FP-10h) |
| Rare quest rewards | equipment rewards rolled at Rare | `QuestDefinition.reward_rare_items` | done (FP-10h) |
| Sluice wheel switch | a switch style that turns its wheel and stills a current | `LayoutPoint.SwitchStyle.SLUICE` on `Sunk_Sluice` | FP-10c |
| Rune obelisk switch | the beacon style on the obelisk model, runes light up | `SwitchStyle.RUNE` on `Sunk_Obelisk` | FP-10c |
| Vault door | the round door rolls aside into the frame | `LayoutDoor.Model.VAULT` on `Sunk_Vault_Door` | FP-10c |
| Region lighting preset | pale cold sun, teal ambient, sea-mist | `RegionComposition.SUNKEN` (+ `TIDE` light colour), `kit_gallery.gd` `LIGHT=sunken` | done (FP-10b) |
| Ground materials | wet flagstone, tidal sand, kelp mat, shallow water (glossy) | `GroundKit` ids | FP-10c |
| Ambience and music | "tide", "archive", "vault" and "sanctum" beds | `MusicDirector.AMBIENCE` | FP-10e |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_sunken_kit.py` — built (FP-10b)

23 pieces, all within the 3k-triangle prop budget (KIT_REFERENCE.md §2b):

| Piece | Description |
|---|---|
| `Sunk_Column`, `Sunk_Column_Broken`, `Sunk_Column_Fallen` | drowned fluted columns of stacked drums, wave-crest capitals, coral and barnacle crust; standing (6.4 m), snapped with a fallen drum, lying in four drums |
| `Sunk_Arch` | a broken processional arch, 6 m clear span; the east third of its voussoirs lies at the foot |
| `Sunk_Wall`, `Sunk_Wall_Ruin` | palace wall with a glowing rune frieze; a ruined wall with a 1.8 m walkable gap |
| `Sunk_Floor_Slab`, `Sunk_Stairs` | water-stained floor slabs with a verdigris inlay (walkable); five broad steps |
| `Sunk_Statue_King` | a mage-king of the Dominion on a plinth, arms raised, wave crown, rune-lit eyes |
| `Sunk_Statue_Fallen` | the toppled colossal head of a mage-king |
| `Sunk_Obelisk` | a rune obelisk (switch model, §3.2) |
| `Sunk_Brazier` | a verdigris tripod brazier with a cold turquoise flame (the hub shrine) |
| `Sunk_Pearl_Altar` | a shell basin holding a great glowing pearl |
| `Sunk_Sluice` | the sluice wheel (switch model for currents) |
| `Sunk_Vault_Door` | the round treasure-vault door in its stone frame (door model; the frame blocks, the door is the Door's own block) |
| `Sunk_Treasure` | a spilled heap of gold, pearls, a tipped chest and a goblet |
| `Sunk_Boat_Wreck` | half a wrecked mage-barge: ribs, planks, a broken mast |
| `Sunk_Kelp_A`, `Sunk_Kelp_B` | kelp beds (walk-through) |
| `Sunk_Coral_A`, `Sunk_Coral_Fan` | branching coral; fan corals on a rock |
| `Sunk_Shells` | a giant clam and a scatter of shells (walk-through) |
| `Sunk_Rock_Barnacle` | a barnacled sea-floor boulder |

- **Materials** (13 new library materials): SunkStone, SunkSlab, SunkRock, SunkMarble, CoralRed,
  CoralBone, Kelp, Barnacle, Verdigris, Shell, SunkWood; emissive Pearl and RuneTide.
- **Saltmere** reuses the village kit with the Sunken dressing.
- **Tests:** `tests/integration/test_sunken_kit.gd` (the set, its materials, passages through the arch,
  ruined wall and vault frame); the generic kit checks in `test_ashmark_kit.gd` now include `Sunk_`.
- Contact sheet under the Sunken light: `documentation/asset_pipeline/img/sunken_kit.jpg`.

### 8.2 Generated (Meshy)

| Asset | Kind | Pipeline | Credits |
|---|---|---|---|
| Drowned Courtier | enemy | text-to-image reference → image_to_3d t2.5 (t-pose, 12k) → texture n1 → rig → 4 clips (+ rig walk/run) | 38 (done) |
| Tidecaller | enemy | same | 38 (done) |
| Reef Stalker | enemy | same, +Charge clip | 41 (done) |
| Corallith | mini-boss | same, 6 clips (Attack, Attack2, Cast, Charge, Hit, Death) | ~44 (pending; placeholder reuse in FP-10f) |
| The Drowned Emperor | boss | same, 6 clips | ~44 |
| Tide-Reader Oriel | NPC (idle, talk) | same, 2 clips | ~27 (optional) |
| The Emperor's throne | hero prop | text-to-3D → PBR texture | ~30 (optional) |
| Ability, status and item icons | 2D | image-to-image | ~15 |
| **Region total** | | | **~250–280** |

Balance before FP-10: 1,678. After FP-10a: 1,561 (117 spent). The region total keeps the balance well
above the 900 floor and leaves room for the regions still to come.

## 9. Build order (FP-10 sub-blocks)

1. **FP-10a:** this plan; the water hazards (current, whirlpool, maelstrom edge); the six regular
   enemies (three Meshy models, three reuses). Tests. — done
2. **FP-10b:** the Sunken Crown kit (Blender, 23 pieces), the library materials, the Sunken light preset,
   catalog colliders, bake, gallery, tests. — done
3. **FP-10c:** the switches and door: sluice wheel and rune obelisk switch styles, the VAULT door model;
   the ground materials; the hub shrine on the brazier.
4. **FP-10d:** the hub Saltmere Landing and the coast road from Thornwatch; Oriel.
5. **FP-10e:** the Drowned Causeway (currents, the Turning Tide event) and the Coral Quarter (three sluices,
   Archivist Thessane → Tide Sigil); ambience beds.
6. **FP-10f:** the Tide Archive and the Pearl Vaults (rune locks, whirlpool room) + Corallith (Meshy,
   2 phases → Pearl Seal). — done (placeholder model; §4.4–4.5 as built)
7. **FP-10g:** the Crown Sanctum and the Drowned Emperor (Meshy, 3 phases: volley, whirlpool pools via
   `pool_kind`, the maelstrom edge).
8. **FP-10h:** quests Q10–Q14 and S3, NPC lines, the uniques. The region driver goes from Thornwatch
   through the Crown Sanctum for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once;
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

Water hazards cost one `move_and_collide` per body inside them per frame and a group scan per hazard per
frame: keep at most 12 water hazards per area (the maelstrom's 18 pieces exist only during phase 3 of the
boss fight, in an area with few enemies). Runes and braziers are capped at 12 dynamic lights per area; the
rest use the emissive material without a light.

## 11. Acceptance
- [ ] All six areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q10–Q14 can be completed by the region driver from a character who has beaten the
  Mother of the Thornheart, for every class. (FP-10h: done for the warden, arcanist and ranger, §6.2; the
  other classes are not yet run.)
- [x] Currents, whirlpools, sluices (`off_flag`), the whirlpool death burst and the maelstrom edge work and
  are tested.
- [x] The dungeon plays through: rune obelisks, the Sealed Stair, Corallith, the Pearl Seal, the vault.
- [x] The boss fight works: three phases, seal, reward, return (FP-10g).
- [x] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.
