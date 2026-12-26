# Region VII – The Heart Beneath the World (FP-14)

Master Plan §7 and §77 ("Region VII produzieren"). *Theme: the origin of the Ashfall. Primeval creatures,
altered reality, multi-phase boss fights, endgame areas. Main boss: the First Deity.*

This is the region's production plan, as §77 asks for every region:
- area flow and layouts;
- enemies and bosses;
- dungeons, quests and NPCs;
- the regional mechanics;
- assets with sources and a credit budget;
- the build order and acceptance checks.

It follows the Rift plan (REGION_THE_RIFT.md) and reuses its systems: the layout composer, ground, packs,
waypoints, switches, doors, events, hazards (now with heart veins and inversions), NPCs, quest objectives, the
region driver, regional hub respawn and the data-driven boss controller (`pool_kind`, `edge_kind`). Levels
31–35 (Region VI ends at level 30). This is the last campaign region: its final boss is the campaign's end.

## 1. Story frame (original)

Six fragments fell in the Ashfall, and each did something different to the land it struck: it burned, grew,
drained, kindled, kept and tore. None of them was ever a star.

- Under the world sleeps **Kaerunis, Firstborn of the Ash**, a god older than the land, who lay down in the
  dark before there was a sky and let the world be built on its back. Its heart beats once in an age.
- The **Ashfall was that beat**. The heart's first beat in an age cracked the crust and threw six pieces of
  it up through the world and down onto it again as fire: the fragments are pieces of Kaerunis's heart. Each
  one did to its land what a heart does to a body: it burned it, grew it, drained it, kindled it, kept it and
  tore it open.
- Everything "planted" across Regions II–VI, the voice the Bloodwood heard, the bargain the Drowned Queen
  kept, the orders the Void Architect followed, was Kaerunis dreaming through its own pieces, calling them
  home. The Architect was building it a stair.
- The **Hearthbound**, an order older than any kingdom, kept the god's sleep for a thousand years: they bound
  its veins with gilt clamps and sang over the wound so it would not wake. The Ashfall broke them. Their last
  vigil is still lit at the bottom of the **Root Stair**, the way the Void Architect's frame opened down
  through Meridian Watch's cliff.
- Each fragment the player has broken or taken has gone back to the heart. With the Architect fallen, the
  heart is nearly whole, and its second beat will be the last of the world.
- **Keeper Yselde** is the last Hearthbound. She has kept the vigil alone since the Ashfall and is no longer
  sure whether she is keeping Kaerunis asleep or keeping it company.

## 2. Area flow

```
  Meridian Watch (Region VI hub) ── the Root Stair (after the Void Architect) ──┐
                                                                                │
                       ┌────────────────────────────────────────────────────────▼┐
                       │          Hearthdeep (hub VII)                          │  lvl 31  waypoint · trader · smith ·
                       │   the Hearthbound's last vigil in a hollow of stone     │          shrine · stash · Yselde · Brannoch
                       └───────────────────┬─────────────────────────────────────┘
                                           │ down through the fossil ribs
                       ┌───────────────────▼────────────────────────────────┐
                       │  The Ribwall Descent (outdoor)                     │  lvl 31–32  crawlers, veins,
                       │  waypoint · event "The First Beat"                 │             rib passages
                       └───────┬───────────────────────────────┬────────────┘
                               │                               │
            ┌──────────────────▼──────────┐   ┌────────────────▼─────────────────┐
            │ The Unmade Shallows         │   │ The Marrow Vaults (dungeon)      │  lvl 33
            │ (outdoor) lvl 32–33,        │   │ veins and inversions in bone     │
            │ inversions, three vein      │   │ halls → The Cradle of Ash        │
            │ clamps, named Ysolt the     │   │ (lvl 34) mini-boss Hesk the      │
            │ Twice-Born → the Ember Caul │   │ Ribkeeper → the Marrow Seal      │
            └──────────────────┬──────────┘   └────────────────┬─────────────────┘
                               │  needs the Ember Caul + the Marrow Seal
                       ┌───────▼───────────────────────────────▼────────────┐
                       │ The Heart Chamber (final boss)                      │  lvl 35
                       │ Kaerunis, Firstborn of the Ash (4 phases)           │
                       └─────────────────────────────────────────────────────┘
```

**Area ids:** `hearthdeep`, `ribwall_descent`, `unmade_shallows`, `marrow_vaults`, `cradle_of_ash`,
`heart_chamber`. `SceneRouter.AREAS` entries carry `"hub": "hearthdeep"` (regional respawn, as in Regions
II–VI).

**Way in:** Meridian Watch gets a portal marked "The Root Stair" (on a `Heart_Stairs` piece at the cliff
foot). It needs the world flag `void_architect_defeated` and shows "The stair down is still being built."
until then. It is composed last in the Meridian Watch area file (FP-14d), so the camp's other placements do
not move (the FP-09e rule). FP-14a/b do not touch the Region VI area files.

**Target time for a first play-through:** about 110–130 minutes.
- Hearthdeep: 5 minutes;
- the Ribwall Descent: 20;
- the Unmade Shallows: 25;
- the Marrow Vaults and the Cradle of Ash: 30;
- the Heart Chamber: 25 (a four-phase fight).

## 3. Regional mechanics

Exactly two new mechanics: **heart veins** and **inversions**. Both are built in FP-14a. (Living walls that
close, a heartbeat that slows time and ash that buries the player were considered and left out: two
mechanics per region. The god's body is dressing, not a new system.)

**Rule for both:** the god's body throws and turns the player, never an enemy. Enemies are not thrown by a
beat and never folded; bosses stand fast. This keeps the AI, the pathing and the pack logic untouched.

### 3.1 Heart veins — built (FP-14a)
The god's ash-blood runs close under the stone. It feeds whatever stands on it, until the heart beats.
- **Heart vein** (`Hazard.kind = "heart_vein"`, `LayoutHazard.kind = "heart_vein"`): a round or rectangular
  patch of glowing, branching veins on a beat (`period`, `phase`):
  - **between beats** it **mends** everyone standing on it, player and enemies alike: 2 % of maximum life per
    tick (`VEIN_MEND`, `Hazard.mend_all`; the total is counted in `mended`). A pack on a vein outlasts a
    player who does not pull it off;
  - **the swell** (the last `VEIN_WARN` 0.8 s): the veins brighten, the light ramps up, a telegraph sound;
    mending stops;
  - **the beat**: the player standing on it takes `BEAT_MULT` 2.2 × `dps` **fire** damage (less fire
    resistance; nothing while invulnerable) and is **thrown** `VEIN_THROW` 3 m off it (straight out from the
    centre, or toward `return_point` if set; a wall stops the throw).
- **Enemies are never thrown** (they keep mending between beats). `off_flag` clamps the vein for good: it
  goes dark (a Hearthbound vein clamp, FP-14c).
- **The Ash Clot** (`death_hazard = "heart_vein"`) bursts into a short-lived vein where it dies; its first
  beat comes soon after (at most `VEIN_WARN` + 0.6 s).
- **Look:** branching additive red-orange vein lines, rising embers, a warm red light that swells before the
  beat.
- **Design use:** a choice on a beat: stand on the vein to heal and step off before it beats; pull packs off
  their veins; a vein across a corridor must be crossed between beats.

### 3.2 Inversions — built (FP-14a)
Where the god dreams, the world forgets which way it faces.
- **Inversion** (`Hazard.kind = "inversion"`, `LayoutHazard.kind = "inversion"`): a pale circle on a beat
  (`period`, `phase`):
  - **the gathering** (the last `FOLD_WARN` 1 s): the rim tightens and brightens, a telegraph sound;
  - **the fold**: the player inside comes out at their **mirror point** through the centre (`mirror_point`;
    a wall on the way stops them `FOLD_CLEAR` 0.6 m short of it, so a fold never puts anyone inside a wall),
    with "The world turns inside out."; every projectile inside is mirrored too and **turned back** (the
    player's bolts and the enemies' alike).
  - No damage: an inversion moves the fight, it does not hurt.
- **Enemies are never folded**; bosses stand fast. `off_flag` closes it.
- **Look:** a pale gold rim, two rings of stone slivers hanging point-down over it, turning against each
  other, dark motes.
- **Design use:** the player who stands in a fold is put on the far side of a pack or a caster; archers'
  volleys come back at them; a kiting player has to read the beat.

**Implementation:** `scripts/world/hazard.gd` (`heart_vein`, `inversion`, `vein_step`, `vein_warning`,
`mend_all`, `beat`, `throw_dir`, `throw_off`, `fold_step`, `fold_warning`, `fold`, `mirror_point`),
`scripts/combat/projectile.gd` (joins the "projectile" group), `LayoutHazard.kind` enum + preview,
`Boss.build_edge` / `spawn_pool` for `"heart_vein"` and `"inversion"`, `Enemy._death_hazard` look.
Tests: `tests/integration/test_heart_systems.gd`.

### 3.3 Vein clamps (switch style, FP-14c)
The Hearthbound's gilt clamps (`Heart_Vein_Clamp`): a switch style that turns the clamp's screw wheel down.
Each clamped flag puts out the veins and closes the inversions that share it. No new door logic.

### 3.4 The First Beat (event)
The Ribwall Descent's rib hall wakes. Event `ribwall_descent_first_beat` (like the Unmooring): the hall's
veins open and beat, two inversions open between the ribs, three waves of marrow crawlers, vein hounds and
ashen augurs come up from below, then the switch "Clamp the vein" stills the hall and opens the reward chest.

## 4. Areas

### 4.1 Hearthdeep (hub VII, level 31)
The Hearthbound's last vigil, in a hollow of primeval stone at the foot of the Root Stair: the vigil altar
(`Heart_Altar`, hub shrine) burning in a ring of standing stones (`Heart_Obelisk`), clamped veins dark in the
walls, fossil bones as benches. Waypoint, trader (Old Tamsin's caravan came down the stair), smith, shrine,
stash, Keeper Yselde, Brannoch the bone-carver. Ground: `heart_flagstone` round the altar, `heart_fossil` and
`heart_ashvein` beyond.

### 4.2 The Ribwall Descent (outdoor, levels 31–32)
A slope down through the ribs of a thing that walked before the world: rib passages (`Heart_Ribcage`), lone
ribs, ash mounds, the first live veins. Waypoint, the First Beat. Two exits: the Unmade Shallows (east) and the
Marrow Vaults (down through a skull, north). One hidden ledge for S7. Ground: `heart_ashvein`, `heart_fossil`.

### 4.3 The Unmade Shallows (outdoor, levels 32–33)
A flat of ash and standing stones where the god's dreaming is strongest: inversions in rings, veins between
them, pods and ember crystals. Three **vein clamps** (switches, FP-14c clamp style) put out the veins round
the central circle and close its inversions. **Ysolt the Twice-Born** (named rare Inverted Cantor, +life, an
inversion opens under the player each time she mends) drops **the Ember Caul** (quest item). One S7 ledge.
Ground: `heart_ashvein`, `heart_flagstone` round the clamps.

### 4.4 The Marrow Vaults (dungeon, level 33)
Halls hollowed out of a fossil spine: bone walls, veins in the floors, inversions in the junctions, stairs
down into the marrow. Packs of rib wardens, ash clots and inverted cantors. One S7 ledge. Ground:
`heart_fossil`, `heart_ashvein`.

### 4.5 The Cradle of Ash (mini-boss, level 34)
The vault's deepest hall, where the god's first creatures were born: pods along the walls, a great skull
over the floor. **Hesk the Ribkeeper** (`hesk`, mini-boss, two phases): P1 `cleave`, `slam`, `leap`; P2:
heart-vein pools under the player (`pool_kind = "heart_vein"`), summons 3 marrow crawlers, `volley` of 7
bone shards. Drops **the Marrow Seal** (quest item). Placeholder model until its Meshy model exists.

### 4.6 The Heart Chamber (final boss, level 35)
The hollow round the god's heart (`Heart_Core`), walled by the chamber wall (`Heart_Chamber_Wall`), arteries
rooting it into the floor. The approach: two packs, a waypoint. The entry is the **Heart Gate**
(`Heart_Gate`): it needs **the Ember Caul** **and** **the Marrow Seal**:
`required_item = "ember_caul,marrow_seal"`.

**Kaerunis, Firstborn of the Ash** (`kaerunis`, boss, own model, accent colour ember-red):

| Phase | Life | Patterns (existing) | Arena |
|---|---|---|---|
| 1 | 100–75 % | `cleave`, `cleave`, `slam`; `volley` (7 embers, 60°) at range | – |
| 2 | 75–50 % | `cleave`, `slam`, `volley`, `rifts` (4); `leap` at range | summons 2 **Vein Hounds** at r 6; `pool_interval` 7 s: **heart-vein** pools under the player (`pool_kind = "heart_vein"`) |
| 3 | 50–25 % | `cleave`, `slam`, `volley` (9, 80°), `rifts` (5); `leap` at range | `edge_kind = "heart_vein"`, `edge_radius` 12: **the Heartwall**, the arena's rim beats in three turns and throws the player inward; `pool_kind = "inversion"`: folds under the player; summons 3 marrow crawlers; `nova_interval` 10 s (r 7, "the heart beats") |
| 4 | < 25 % | `cleave`, `slam`, `volley` (13, 120°), `rifts` (7); `leap`; `speed_mult` 0.7 | **the Unbeing**: `edge_kind = "crumble"` (reused from the Rift: the floor falls away into the dark under the world in turns); faster heart-vein pools (`pool_interval` 4.5 s); `nova_interval` 7 s |

- Engaging seals the chamber. Defeat sets `kaerunis_defeated` (the campaign's end, FP-15 picks it up),
  drops a guaranteed rare-or-better item and the unique of Q34, and opens the way back to Hearthdeep.
- **The Heartwall and the heart-vein and inversion pools are built** (FP-14a):
  `BossPhaseData.edge_kind = "heart_vein"` → `Boss.build_edge()` puts 18 veins (4.6 m) round the ring on
  `EDGE_TURNS` (3) staggered beats (`HEARTWALL_PERIOD` 4.5 s), each throwing a player on it toward the arena
  centre; `pool_kind = "heart_vein"` beats right after its swell, then every `VEIN_PERIOD` 3 s;
  `pool_kind = "inversion"` folds right after its gathering, then every `FOLD_PERIOD` 4 s. Tested. The
  phase-4 crumble edge is the Rift's, unchanged.
- A four-phase `BossDefinition` needs no new data code: the controller reads any number of `BossPhaseData`
  (checked in FP-14g). One fix was needed: a later phase's edge now replaces the earlier one (`Boss.edge_generation`, §14).

## 5. Enemies

| id | Name | Archetype | Notes | Model |
|---|---|---|---|---|
| `marrow_crawler` | Marrow Crawler | melee (fast) | a pale many-legged thing born in the marrow; swarms; bleeding bites | reuse: Thornling HQ ×1.0, bone tint — placeholder, own Meshy model pending |
| `vein_hound` | Vein Hound | ravager (`RavagerBrain`) | a skinless hound with ash-blood in its veins; leaps at 6–10 m, burns | reuse: Blood Ravager HQ ×1.05, raw red tint — placeholder, own Meshy model pending |
| `ashen_augur` | Ashen Augur | ranged | a hooded Hearthbound who listened too long; fire bolts that burn | reuse: Tidecaller HQ ×1.9, ash-orange tint — placeholder, own Meshy model pending |
| `rib_warden` | Rib Warden | knight (`KnightBrain`) | a guardian grown from fossil bone; shield and charge; heavy armour | reuse: Ashbound Knight HQ ×1.15, bone tint — placeholder, own Meshy model pending |
| `ash_clot` | Ash Clot | melee (slow, area) | a swollen clot of ash-blood; slow circle slam; **bursts into a heart vein** when it dies (r 3, 6 s) | reuse: Sporebloat HQ ×1.3, ember-red tint — placeholder, own Meshy model pending |
| `inverted_cantor` | Inverted Cantor | support | a Hearthbound singer whose song turned inside out; chaos; mends (22 %) and wards | reuse: Drowned Courtier HQ ×1.95, pale tint — placeholder, own Meshy model pending |
| `ysolt` | Ysolt the Twice-Born | named rare | §4.3 (an Inverted Cantor with modifiers, FP-14e) | – |
| `hesk` | Hesk the Ribkeeper | boss (mini) | §4.5 | reuse: Gnarlmaw HQ ×3.3, pale fossil-bone tint (FP-14f) — placeholder, own Meshy model pending |
| `kaerunis` | Kaerunis, Firstborn of the Ash | boss (final) | §4.6 | reuse: Mother of the Thornheart HQ ×5.8 (about 5.5 m, the largest boss), deep ember-red tint (FP-14g) — placeholder, own Meshy model pending |

**FP-14a implementation:** data in `data/enemies/<id>.tres`. No new models were generated (the brief forbids
Meshy in FP-14a/b): every regular enemy reuses a rigged model with `model_tint` and `model_scale`. Their
registry entries list the new ids as extra `targets` with the `target_notes` "placeholder, own Meshy model
pending (REGION_HEART_BENEATH 8.2)": unlike the Rift, all six want their own model, because these are the
campaign's last and strangest creatures. Tests: `tests/integration/test_heart_enemies.gd`.

**Resistances** (things born of the god's ash-blood shrug off fire; cold stops their blood):
- marrow crawlers: armour 20, fire 50, chaos 30, cold −25;
- vein hounds: armour 100, fire 55, chaos 30, cold −25;
- ashen augurs: armour 15, fire 60, chaos 30, cold −20;
- rib wardens: armour 250, fire 45, chaos 35, cold −20;
- ash clots: armour 30, fire 70, chaos 30, cold −30;
- inverted cantors: armour 45, fire 45, chaos 40, cold −20.

Stats are a step above their Rift counterparts (life and damage base higher, the per-level growth too).
Fire builds that carried the player through the Rift meet a wall here; cold is the answer.

## 6. Quests

| Quest | Giver | Objectives | Reward |
|---|---|---|---|
| Q30 The Root Stair | Wayfinder Sabeth (after the Architect) | enter Hearthdeep; talk to Keeper Yselde | xp, flask |
| Q31 The First Beat | Yselde | enter the Ribwall Descent; survive the First Beat and clamp the vein (event) | xp, ash shards |
| Q32 Still the Dreaming | Yselde | clamp the three veins of the Unmade Shallows; defeat Ysolt the Twice-Born; hold the Ember Caul | xp, passive point |
| Q33 The Cradle | Yselde | enter the Marrow Vaults; defeat Hesk the Ribkeeper; hold the Marrow Seal | xp, crafting recipe |
| Q34 The Second Beat | Yselde | enter the Heart Chamber; defeat Kaerunis, Firstborn of the Ash | xp, passive point, unique item |
| S7 The Bone Choir (side) | Brannoch the bone-carver | recover the three Hearthbound bone flutes (Descent, Shallows, Vaults) | gold, a support gem, a rare amulet |

**NPCs:**
- **Keeper Yselde** (`yselde`, new `NpcDefinition`): the last Hearthbound, a gilt clamp-key on a chain, ash in
  her hair. Greeting, lore topics (the Hearthbound, the first beat, the fragments as pieces of the heart, the
  dreaming that "planted" the other regions, whether she keeps the god asleep or keeps it company), quest
  lines Q30–Q34.
- **Brannoch the bone-carver** (`brannoch`): carves the order's flutes from fossil bone and gives S7.
- **Old Tamsin** trades at Hearthdeep; **Sabeth** gets a farewell line pointing down the stair (Q30 giver).

**New unique items:**
- Q34 reward: **The Second Beat**, a body armour. Adds life and fire resistance; heart veins mend you twice
  as much and their beat does not throw you.
- Rare Kaerunis drop: **Firstborn's Ember**, a sceptre. Fire spell damage; every fourth cast beats: a ring of
  fire round you that throws enemies back.
- Rare Hesk drop: **Ribkeeper's Clasp**, a belt. Armour; when you are hit, a fossil rib rises at your feet and
  blocks the next projectile.

## 7. New systems and changes

| System | Purpose | Where | Status |
|---|---|---|---|
| Heart veins | mend everyone on them between beats; the beat burns the player and throws them off; enemies never thrown; `off_flag` | `Hazard.kind` "heart_vein", `vein_step`/`mend_all`/`beat`/`throw_off`, `return_point`; `LayoutHazard.kind` | done (FP-14a) |
| Inversions | fold the player through the centre on a beat (wall-safe) and turn projectiles back; enemies never folded; `off_flag` | `Hazard.kind` "inversion", `fold_step`/`fold`/`mirror_point`; `Projectile` group "projectile"; `LayoutHazard.kind` | done (FP-14a) |
| Vein on death | the Ash Clot bursts into a heart vein | `EnemyDefinition.death_hazard = "heart_vein"` | done (FP-14a) |
| The Heartwall | the boss arena rim is a ring of veins that beat on three staggered beats and throw the player inward | `BossPhaseData.edge_kind = "heart_vein"`, `Boss.build_edge()` | done (FP-14a) |
| Vein and inversion pools | the boss's timed pools as veins or folds | `BossPhaseData.pool_kind = "heart_vein"` / `"inversion"`, `Boss.spawn_pool` | done (FP-14a) |
| Region lighting preset | no sky; dim ember key light, warm ambient off the ash, red-brown haze | `RegionComposition.HEARTDEEP` (+ `HEARTGLOW`, `FOLDLIGHT`), `kit_gallery.gd` `LIGHT=heart` | done (FP-14b) |
| Ground materials | primeval stone with glowing veins, fossil strata, warm flagstone | `GroundKit` ids, `build_ground.py` | done (FP-14b) |
| Clamp switch | a switch style that screws a `Heart_Vein_Clamp` shut | `LayoutPoint.SwitchStyle`, `Interactable` | done (FP-14c) |
| Heart gate | the final gate opens on two items | `LayoutDoor.Model` on `Heart_Gate`, `Door` | done (FP-14c) |
| Four-phase boss | the controller with four `BossPhaseData`; a later phase's edge replaces the earlier one | data, `Boss.edge_generation` | done (FP-14g) |
| Ambience and music | "hollow", "heartbeat" beds | `MusicDirector.AMBIENCE` | done ("hollow" FP-14e, "heartbeat" FP-14g) |

## 8. Assets

### 8.1 Procedural (Blender scripts, free): `blender/environment/build_heart_kit.py` — built (FP-14b)

20 pieces, each within the 5,000-triangle prop budget:

| Piece | Description | Collision |
|---|---|---|
| `Heart_Rock`, `Heart_Wall` | a primeval boulder split by glowing veins, a fossil shell in its flank; a strata cliff with a vein seam and a fossil rib caught in it | blocks; blocks, occluder |
| `Heart_Chamber_Wall` | the heart chamber's wall: stone overgrown by ridges of sinew, glowing veins in the furrows, a stone crust on top, curving in at both ends | blocks, occluder |
| `Heart_Rib`, `Heart_Ribcage` | one fossil rib arching 6.6 m out of the ash; a rib-cage passage with a spine on top | blocks the root only; blocks the four feet, passage open |
| `Heart_Spine`, `Heart_Skull`, `Heart_Fossil_Shell` | a fossil spine half sunk in the ash; a great primeval skull with embers in its sockets and swept horns; a giant spiral shell standing on its edge | blocks; blocks, occluder; blocks |
| `Heart_Vein_Pillar` | a primeval column wrapped by four spiralling veins | blocks |
| `Heart_Vein_Root` | a knot of veins crawling out of the stone (heart-vein dressing) | walk-through |
| `Heart_Vein_Clamp` | a Hearthbound gilt clamp on a vein, a screw wheel on top (clamp switch, FP-14c) | blocks |
| `Heart_Ember_Crystal` | a clutch of ember-orange and blood-red crystals on basalt | blocks |
| `Heart_Ash_Mound` | a low heap of ash over embers and old bones | walk-through |
| `Heart_Obelisk` | a Hearthbound standing stone with the order's glowing sigil and a gilt band | blocks |
| `Heart_Altar` | the vigil altar: a gilt bowl of embers on a stepped dais, four posts (hub shrine) | blocks |
| `Heart_Gate` | two great ribs leaning into a pointed arch, a sinew membrane with a glowing seam (the Heart Gate model) | blocks the piers |
| `Heart_Stairs` | primeval stairs with a vein in every riser (the Root Stair) | blocks |
| `Heart_Inversion` | a ring of standing stones round a pale circle, and the same ring hanging upside down 3.6 m above it (inversion dressing) | walk-through |
| `Heart_Pod` | a clutch of sinew pods split by glowing slits | blocks |
| `Heart_Core` | the god's heart: four sinew chambers armoured with stone plates, glowing cracks, a raw wound, arteries rooting it into the floor (the final arena's centrepiece) | blocks, occluder |

- **Materials** (new library materials): HeartStone and HeartStoneDark (512 px rock), HeartBone (512 px),
  HeartAsh, HeartBasalt, HeartSinew, HeartGilt (metal); emissive HeartEmber (orange), HeartCore (blood-red)
  and HeartPale (pale gold).
- **Ground** (`build_ground.py`): `ashvein` (with an emission map) and `fossilbed` are new; `GroundKit` ids
  `heart_ashvein`, `heart_fossil`, `heart_flagstone`.
- **Tests:** `tests/integration/test_heart_kit.gd`; the generic kit checks in `test_ashmark_kit.gd` include
  `Heart_` with the 5k prop budget.

### 8.2 Generated (Meshy) — none in FP-14a/b

| Asset | Kind | Pipeline | Credits |
|---|---|---|---|
| Marrow Crawler | enemy | text-to-image reference → image_to_3d t2.5 (t-pose, 12k) → texture n1 → rig → 4 clips | ~38 (pending; placeholder reuse) |
| Vein Hound | enemy (quadruped) | same, quadruped rig | ~38 (pending; placeholder reuse) |
| Ashen Augur | enemy | same (`Attack` = charged cast) | ~38 (pending; placeholder reuse) |
| Rib Warden | enemy | same | ~41 (pending; placeholder reuse) |
| Ash Clot | enemy | same | ~38 (pending; placeholder reuse) |
| Inverted Cantor | enemy | same | ~38 (pending; placeholder reuse) |
| Hesk the Ribkeeper | mini-boss | same, 6 clips | ~44 (pending, FP-14f) |
| Kaerunis, Firstborn of the Ash | final boss | same, 6 clips, 4 phase looks by tint and scale | ~50 (pending, FP-14g) |
| Keeper Yselde | NPC (idle, talk) | same, 2 clips | ~27 (optional) |
| Ability, status and item icons | 2D | image-to-image | ~15 |
| **Region total** | | | **~370–400** |

FP-14a/b spent no credits. The model step is the "Meshy model part" the Rift also left pending; it can run
in any later block.

## 9. Build order (FP-14 sub-blocks)

1. **FP-14a:** this plan; heart veins (mend, swell, beat, throw), inversions (gather, fold, wall-safe mirror,
   projectiles turned back); boss `edge_kind "heart_vein"` (the Heartwall), `pool_kind
   "heart_vein"`/`"inversion"`; the six regular enemies (reuses, registry targets). Tests.
2. **FP-14b:** the Heart kit (Blender, 20 pieces), the library materials, ground types, the light preset,
   catalog colliders, bake, gallery, tests.
3. **FP-14c:** the clamp switch style, the Heart Gate, the hub shrine on the altar.
4. **FP-14d:** the hub Hearthdeep and the Root Stair from Meridian Watch; Yselde, Brannoch.
5. **FP-14e:** the Ribwall Descent (the First Beat event) and the Unmade Shallows (three clamps, Ysolt → the
   Ember Caul); ambience beds.
6. **FP-14f:** the Marrow Vaults and the Cradle of Ash + Hesk (2 phases → the Marrow Seal); Meshy models for
   the placeholder enemies.
7. **FP-14g:** the Heart Chamber and Kaerunis (Meshy, 4 phases: volley; vein pools and hound summons; the
   Heartwall and inversion pools; the Unbeing).
8. **FP-14h:** quests Q30–Q34 and S7, NPC lines, the uniques. The region driver from Meridian Watch through
   the Heart Chamber for every class. Perf, save round trip, renders, docs.

## 10. Performance budget per area
The Ashmark budget applies (REGION_ASHMARK.md §7):
- at most 60 enemies at once (crawler swarms count);
- at most 2,000 rendered draw calls and 5,000 nodes;
- AI at most 2 ms per physics frame;
- an area loads in at most 2 s headless.

A heart vein's mend walks `_bodies()` once per tick (0.5 s) and its beat checks only the player; an
inversion's fold walks the "projectile" group once per beat (not per frame). Keep at most 12 veins and 8
inversions per area (the Heartwall's 18 veins exist only during phase 3 of the final fight, the Unbeing's 18
tiles only in phase 4, never both). Each vein is one line mesh, one light and one ember emitter; each
inversion a torus and 12 slivers. Veins, embers and the heart use emissive materials; at most 12 dynamic
lights per area.

## 11. Acceptance
- [ ] All six areas authored as layouts; the marker tests pass; every area passes the perf driver.
- [ ] The main line Q30–Q34 can be completed by the region driver from a character who has beaten the Void
  Architect, for every class.
- [x] Heart veins (mend, swell, beat damage, throw, return point, walls stop the throw, enemies never thrown,
  `off_flag`) and inversions (gather, fold through the centre, wall-safe, projectiles turned back, enemies
  never folded, `off_flag`, the Heartwall, vein and inversion pools) work and are tested.
- [x] The six regular enemies exist as data with region resistances and play on reused rigged models.
- [x] The Heart kit (20 pieces), its materials, ground types and light preset are built, baked, tested and
  rendered.
- [x] The dungeon plays through: veins and inversions, Hesk, the Marrow Seal (FP-14f; tested, not yet driven by the region driver).
- [x] The final fight works: four phases, seal, reward, return, `kaerunis_defeated` (FP-14g; tested; the Q34 unique is FP-14h).
- [ ] Flags, waypoints, quest items and NPC state survive a save round trip.
- [ ] Every area has been rendered and checked by eye; no critical bugs are open.

## 12. As built (FP-14a/b, 2026-12-25)

**FP-14a – systems and enemies.**
- **Heart veins** (`Hazard` kind `heart_vein`):
  - `_build_veins` draws branching additive red-orange lines (an `ImmediateMesh` "Veins") over the patch;
    embers rise, a warm light;
  - `vein_step` counts down to the beat on `period`/`phase`; during the swell (`vein_warning()`, the last
    `VEIN_WARN` 0.8 s) the veins and light ramp up and a "telegraph" sound plays; otherwise `mend_all()` runs
    every tick and heals every body inside (`_bodies()`: the player and ordinary enemies) by 2 % of its max
    life (`VEIN_MEND`, summed in `mended`);
  - `beat()` (counted in `beats`/`beat_hits`): the player inside takes `dps × BEAT_MULT` (2.2) fire damage,
    scaled by fire resistance and damage-taken, nothing while invulnerable, then `throw_off` moves them 3 m
    (`VEIN_THROW`) with `move_and_collide` (walls stop it) along `throw_dir` (toward `return_point` if set,
    else out from the centre) and zeroes velocity;
  - enemies are healed but never damaged or thrown by the beat; `off_flag` hides the veins (a grey flash).
- **Inversions** (`Hazard` kind `inversion`):
  - `_build_mirror` builds a pale gold rim ("Rim" torus) and two counter-rotating rings of point-down stone
    slivers ("Mirror");
  - `fold_step` gathers for `FOLD_WARN` 1 s (rim tightens and brightens, light ramps, a "telegraph" sound),
    then `fold()` (counted in `folds`/`player_folds`);
  - `fold()` mirrors every node in the new "projectile" group that is inside (position through the centre,
    direction reversed, mesh re-aimed), then the player inside to `mirror_point()` (2 × centre − position at
    the same height; a mask-1 ray from the centre stops them `FOLD_CLEAR` 0.6 m short of a wall), zeroes
    velocity and shows "The world turns inside out.";
  - enemies are never folded; `off_flag` closes it with a ripple.
- `Projectile` joins the group "projectile" in `_ready` (one group scan per fold, not per frame).
- `LayoutHazard` gains the two kinds (period, phase and the first beat applied in `apply()`) and editor
  previews ("heart vein", "inversion").
- **Boss:**
  - `pool_kind "heart_vein"` spawns a vein whose first beat follows its swell (`VEIN_PERIOD` 3 s after);
    `pool_kind "inversion"` spawns an inversion that folds after its gathering (`FOLD_PERIOD` 4 s after);
  - `edge_kind "heart_vein"` builds the Heartwall: 18 veins of 4.6 m round the ring, `HEARTWALL_PERIOD`
    4.5 s, on `EDGE_TURNS` 3 staggered beats, each with `return_point = arena_center` (a beat throws inward);
  - bosses are never thrown or folded.
- **Enemies** (`data/enemies/`, table in §5): `marrow_crawler`, `vein_hound`, `ashen_augur`, `rib_warden`,
  `ash_clot`, `inverted_cantor`.
  - All resist fire (≥ 45 %) and chaos (≥ 30 %) and are weak to cold (≤ −20 %); all tints lean warm (red
    over blue).
  - The Ash Clot bursts into a 6 s heart vein (r 3) when it dies, its first beat within 1.4 s; the augur's
    bolts burn; the hound burns; the cantor mends 22 % and wards.
  - All play tinted reuses (`model_tint`/`model_scale`). The registry targets, each with the note
    "placeholder, own Meshy model pending (REGION_HEART_BENEATH 8.2)", are:
    - `enm_thornling_hq` → marrow crawler;
    - `enm_blood_ravager_hq` → vein hound;
    - `enm_tidecaller_hq` → ashen augur;
    - `enm_ashbound_knight_hq` → rib warden;
    - `enm_sporebloat_hq` → ash clot;
    - `enm_drowned_courtier_hq` → inverted cantor.
  - No Meshy calls were made.
- Tests: `test_heart_systems` (5) and `test_heart_enemies` (4).

**FP-14b – kit, ground, light.**
- `blender/environment/build_heart_kit.py` builds:
  - 20 `Heart_` pieces (§8.1, table in KIT_REFERENCE.md §2f), up to 4,916 triangles each (the wall), all
    within the 5k prop budget;
  - 10 library materials: HeartStone, HeartStoneDark and HeartBone (512 px), HeartAsh, HeartBasalt,
    HeartSinew, HeartGilt, and emissive HeartEmber, HeartCore and HeartPale.
- Colliders, walk-throughs (vein root, ash mound, inversion) and occluders (wall, chamber wall, skull, heart)
  are in `KitCatalog`. The rib blocks only at its root, the rib cage at its four feet and the Heart Gate at
  its piers; their passages stay open. The flat meshes were baked; the other regions' bakes are unchanged.
- **Ground:**
  - `build_ground.py` textures: `ashvein` (colour, normal and emission: dark primeval stone plates, ash
    drifts, thin branching veins glowing through in a few places, dimmed under the ash) and `fossilbed`
    (colour and normal: wavy fossil strata with ribs, spiral shells and vertebrae pressed flat, fine cracks);
  - `GroundKit` ids: `heart_ashvein` (emissive, slow heartbeat pulse), `heart_fossil` and `heart_flagstone`
    (the old cobble in warm ash-brown).
- **Light:**
  - `RegionComposition.HEARTDEEP` (not `HEART`: an existing area script uses `HEART` as an enum value, and
    area scripts extend `RegionComposition`) is a dim ember key light at −42° (0.72), a warm ambient 0.42, a
    near-black warm background and red-brown fog 0.014;
  - `HEARTGLOW` (ember-red) and `FOLDLIGHT` (pale gold) are the light colours;
  - `kit_gallery.gd` renders with it under `LIGHT=heart`, on `heart_ashvein`.
- **Visual review** (contact sheet `documentation/asset_pipeline/img/heart_kit.jpg`, three rounds). Fixed:
  - the ash-vein ground glowed like a lava net everywhere: the veins are thinner and masked to a few runs;
  - the heart's arteries splayed out like spider legs: four thick, low arteries rooting it into the floor;
  - the vein root read as a spider: five irregular veins that split and sink, under a crack of ash;
  - the inversion's rings were thick white hoops and the upside-down stones were turned inside out (flipped
    normals after a half-turn): thin rings with seams, only the stones mirrored, normals kept;
  - the Heart Gate's membrane was one-sided (now two-sided), its ribs were thin;
  - the pod's roots stuck out like spikes (shorter, lower); the ash mound was a flat disc (taller heap).

  Still open:
  - the bone material reads warm-grey under the ember light rather than pale; fine at play distance;
  - the ground textures are tile-repetitive from high cameras (like the other regions').
- Tests: `test_heart_kit` (3). `test_ashmark_kit` now includes `ENV_Heart_*` with the 5k budget.

## 13. As built (FP-14c/d/e, 2026-12-26)

No Meshy calls were made. FP-14c/d/e did not touch `data/quests`. Yselde and Brannoch have greetings and topics
but no quest lines; FP-14h adds those.

**FP-14c, the pieces.**
- *Clamp switch.* `LayoutPoint.SwitchStyle.CLAMP` ("clamp") wears `Heart_Vein_Clamp`, with the prompt "Clamp the vein"
  and the kit collider.
  - `Interactable.rig_clamp` puts the screw, wheel and spokes under one "Screw" pivot and each jaw under a "Jaw" pivot.
  - Open (`prepare_clamp`): the screw stands 0.32 m proud, the jaws gape, the vein's crest glows and an ember light beats.
  - Clamping it (`_shut_clamp`) turns the wheel two turns down onto the ring and closes the jaws. The vein crest
    (HVCVeinGlow*) goes dark and the light turns steady gilt (`clamp_shut()`).
  - Its flag puts out every heart vein and closes every inversion with that `off_flag`. A rebuilt clamp starts shut.
- *Heart Gate.* `LayoutDoor.Model.HEART` uses `Heart_Gate`.
  - Shut: the membrane (HGMembrane*) hangs over the passage, the seam is dark and a dim ember light glows.
  - Opening draws the membrane up into the arch and hides it, lights the seam gilt and raises the light to 2.4
    (`Door.heart_parted()`).
  - It opens on flag(s) plus items, like the Rift Gate. It is meant for FP-14g with `required_item = "ember_caul,marrow_seal"`.
- *Vigil-altar shrine.* Any `Heart_*` shrine look gets a beating ember light (`AreaBase.HEART_GLOW`) at 2.1 m over the bowl.
  `AreaBase.HEART_GLOW` and `HEART_GILT` are the runtime colours.

**FP-14d, the hub and the stair.**
- *Hearthdeep* (`hearthdeep`, level 31, hub of Region VII, `scripts/world/hearthdeep.gd`).
  - A walled hollow, 60 × 62 m. The vigil altar (`Heart_Altar`, the shrine) stands at screen (0, 2) in a ring of six
    obelisks; the vigil stone (sign) is beside it.
  - Also: the waypoint, the stash, Brannoch's bone-bench smithy (west), Old Tamsin's wagon (trader).
  - NPCs: Keeper Yselde (`yselde`) by the altar, Brannoch the bone-carver (`brannoch`) at the smithy, Old Tamsin (`tamsin`).
  - The Root Stair (`Heart_Stairs`) climbs out of the north-east wall to `meridian_watch/from_hearthdeep`.
  - A rib passage leads south to a walled niche and the way down to `ribwall_descent/from_hearthdeep`.
  - Spawns: `default`, `from_meridian`, `from_descent`; waypoint. No monsters, no hazards. Lights: 6.
- *Meridian Watch's Root Stair.* `_root_stair()` is the last call in `meridian_watch.gd`.
  - A `Heart_Stairs` going down at the camp's south rim (screen (4.6, -24.2)), between two vein pillars, with an ember light.
  - Its portal goes to `hearthdeep/from_meridian`. It needs `void_architect_defeated`; until then it says "The stair down
    is still being built."
  - Spawn `from_hearthdeep` at screen (3.6, -18.2).
  - The scene diff only adds nodes (the `RootStair` group, 47 lines); the existing nodes keep their unique ids.
- *Routing and the rest.*
  - `SceneRouter`: `hearthdeep` (31), `ribwall_descent` (31), `unmade_shallows` (32), all with hub `hearthdeep`.
  - The loading line "Region VII · The Heart Beneath the World", and loading art for all three areas.
  - The "hollow" ambience bed (`amb_hollow`): a lub-dub twice a loop, a low rumble, ember ticks and a creak of bone.
  - New data: `data/npcs/yselde.tres`, `data/npcs/brannoch.tres`, `data/quest_items/ember_caul.tres` ("The Ember Caul").

**FP-14e, the areas.** Both run on `HeartArea` (`scripts/world/heart_area.gd`).
- `aim_beats()` points every road vein's `return_point` at the nearest road point, so a beat throws the player along
  the road, not into a wall.
- `heart_hazard()` raises a vein or fold at runtime.
- The layouts use `tools/layout/heart_hollow.gd`:
  - `cavern()` walls a polygon with `Heart_Wall` (faded when in front of the camera) and `Heart_Rock` corners, with openings;
  - `exit_niche()`, `rib_passage()`;
  - `vein()` and `inversion()` (each a dressing prop plus a `LayoutHazard`);
  - `clamp_switch()`.

- *The Ribwall Descent* (`ribwall_descent`, level 31; 120 × 140 m; 48 monsters in 11 packs).
  - The entry is at the south, from the Hearthdeep niche (spawns `default`/`from_hearthdeep` at screen (0, -58)), with
    the waypoint and a Hearthbound marker (sign).
  - Six road veins at load. None of them hang on a flag; the Descent's live veins stay live.
  - *The rib hall* (screen (0, 0), r 16): a ring of ribs arching inward. *The First Beat* (`ribwall_descent_first_beat`,
    radius 12, 3 waves of 7/8/9 marrow crawlers, vein hounds and ashen augurs, from the west, north and east roads).
    - Its first wave raises four veins (r 7.5, size 5, period 4, two turns) that throw the player into the hall.
    - It also opens two inversions between the ribs (r 11.5, period 5).
    - All of them hang on `ribwall_descent_clamped`.
  - The clamp at the hall's south-west (`requires_flag` = the event flag) sets `ribwall_descent_clamped`. That stills the
    hall and drops the reward chest. A won but unclamped hall beats again when the area is reloaded.
  - The east road goes on to `unmade_shallows/from_descent` (spawn `from_shallows`).
  - The hidden ledge (S7): a chest at screen (-50, 31) behind a cleft in the west lobe's far wall, with a 3-monster guard.
- *The Unmade Shallows* (`unmade_shallows`, level 32; 128 × 116 m; 51 monsters in 12 packs, Ysolt among them).
  - The entry is at the west (spawns `default`/`from_descent` at screen (-54, 0)), with the waypoint and a Hearthbound
    marker (sign). The portal leads back to `ribwall_descent/from_shallows`.
  - *The central circle* (screen (6, 2), r 15): a ring of obelisks; two inversions at (6 ± 7.5, 2) and three veins at r 9,
    all off `unmade_shallows_stilled`.
  - Three clamps on flagstones, each with its own vein (off its own flag) and an obelisk:
    - `unmade_shallows_clamp_north` (4, 44);
    - `unmade_shallows_clamp_east` (34, -36);
    - `unmade_shallows_clamp_west` (-26, -38).
    The area counts them ("1 / 3"…). The third sets `unmade_shallows_stilled`.
  - Outside the circle: three inversions in stone rings at (-30, 24), (36, 24) and (4, -26), and two more road veins.
    In the layout: 8 veins and 5 inversions.
  - *Ysolt the Twice-Born* (encounter `ysolt`) at the circle's heart: a rare Inverted Cantor with +1 modifier and +70 % more
    life, and a 4-monster choir.
    - Each time she mends (`SupportBrain.heals_done` rises), a 5 m inversion ("YsoltFold", period 4, 2.4 s) opens
      under the player.
    - She sets `unmade_shallows_ysolt_defeated` and drops `ember_caul`.
  - The hidden ledge (S7): a chest at screen (44, 45) in the north-east nook behind a cleft wall, with a 3-monster guard.

**Placeholders for FP-14f/g** (both are portals since FP-14f/g, §14).
- *The Marrow Vaults:* the skull (`Heart_Skull`) at the north end of the Descent, with a SIGN at screen (4, 55.5) next to
  spawn `from_vaults` (0, 53). Swap the SIGN for a PORTAL to `marrow_vaults`.
- *The Heart Chamber road:* the east end of the Shallows, with a SIGN at screen (55.5, -2) next to spawn
  `from_heart_chamber` (52.5, 0). Swap the SIGN for a PORTAL, or for a HEART door on `ember_caul,marrow_seal`.

**Budgets.**
- Lights per area: Hearthdeep 6, the Descent 7, the Shallows 7.
- Veins and inversions in the layout: 0/0, 6/0 and 8/5. The First Beat adds 4 veins and 2 inversions at runtime, and
  Ysolt adds short-lived folds.
- Performance: PERFORMANCE_BUDGETS.md, "Region VII hub and first areas".
- `tests/integration/test_heart_areas.gd` (6 tests) covers all of the above.

**Visual review.** Top and game shots for all three areas and the Root Stair, plus the loading art. The veins read as
glowing red patches with ember motes; the inversions read as pale rings over standing stones.
Still open:
- From high cameras, the fossil ground outside the Hearthdeep walls looks walkable (there is no collider beyond the walls).
- The back wall of the Hearthdeep south niche fades in front of the camera at the portal.

## 14. As built (FP-14f/g, 2026-12-26)

No Meshy calls were made. FP-14f/g did not touch `data/quests`; the quest lines Q33/Q34, the uniques and the region driver
through these areas are FP-14h.

**Shared pieces.**
- `tools/layout/marrow_halls.gd` (as `rift_halls.gd` for the Rift): rooms and corridors from `forge_dungeon.gd`, walled with
  `Heart_Wall` (camera fade) and `Heart_Rock` at the joints; `vein()`, `inversion()` (each a dressing prop plus a
  `LayoutHazard`, dressing kept off them) and `pod()`.
- `heart_hollow.gd`'s `cavern(pts, pieces)` takes an optional map of edge index → wall piece (the Heart Chamber's circle is
  `Heart_Chamber_Wall`); existing callers are unchanged.
- All three areas run on `HeartArea`; road veins are aimed with `aim_beats()`.
- `Boss.edge_generation`: a phase with its own arena edge clears the previous phase's edge and stops its damage loop, so
  Kaerunis's Heartwall (phase 3) and the Unbeing (phase 4) are never up together (§10). Earlier bosses have at most one
  edge phase and are unaffected.
- Routing: `marrow_vaults` (33), `cradle_of_ash` (34), `heart_chamber` (35), all with hub `hearthdeep`. Ambience: the Vaults
  and the Cradle use "hollow"; the Heart Chamber has the new "heartbeat" bed (`amb_heartbeat`: a deep lub-dub four times a
  loop over a warm drone that swells after each beat, a hiss of blood). Loading art for all three areas.

**FP-14f, the Marrow Vaults** (`marrow_vaults`, level 33; 84 × 130 m; `scripts/world/marrow_vaults.gd`,
`tools/layout/areas/marrow_vaults.gd`). Five halls one under the other (screen north = deeper):
- *The skull stair's foot* (screen (0, 0)): spawns `default`/`from_descent` at (0, -3.5); the stair up through a rib cage to
  `ribwall_descent/from_vaults`; waypoint; shrine (`Heart_Obelisk`); a Hearthbound marker (sign); 3 crawlers.
- A vein (4.5 m, period 4) lies across each of the three stairs between the halls; they throw along the stair.
- *The Spine Hall* (0, 30): four veins in its floor (4.6 m, period 4.4, two turns), two fossil spines along its sides, three
  packs.
- *The hidden ledge* (S7) (-31, 30): the side passage west folds (an inversion, 5 m, period 4.6, in its middle carries the
  player across); the chest at `LEDGE_CHEST` (-33.5, 31.5); a 3-monster guard.
- *The Junction* (0, 66): a vein in its heart (5.5 m), three inversions round it (5 m, period 5), four packs, pods.
- *The Marrow Stair* (0, 99): two veins, the vaults' guard (6) and watch (4), and the stair down to
  `cradle_of_ash/from_vaults`; spawn `from_cradle` at (0, 104.5).
- 10 veins and 4 inversions in the layout; 49 monsters in 11 packs (rib wardens, ash clots, inverted cantors, marrow
  crawlers, vein hounds, ashen augurs); 7 lights.

**FP-14f, the Cradle of Ash** (`cradle_of_ash`, level 34; 60 × 82 m; `scripts/world/cradle_of_ash.gd`,
`tools/layout/areas/cradle_of_ash.gd`), as the Bound Orbit:
- South: spawns `default`/`from_vaults` at (0, -3.5); the marrow stair up to `marrow_vaults/from_cradle`; waypoint; shrine;
  a gilt plate (sign); the hall-mouth pack (5).
- The hall (`HALL` (0, 38), `RING_R` 18): a ring of 17 strata walls with its mouth at the south, eight sinew pods along the
  walls, the great skull (`Heart_Skull` ×1.7) over the north of the floor; 6 lights.
- **Hesk the Ribkeeper** (`hesk`, mini-boss, level 34 + 1):
  - Phase 1: `cleave`, `slam`, `leap`; leap at range.
  - Phase 2 (below 50 %): `cleave`, `slam`, `volley` (7 bone shards, 60°); heart-vein pools under the player (every 6.5 s,
    r 2.4, 7 s); 3 marrow crawlers at 4.5 m; speed ×0.85.
  - Data: `data/enemies/hesk.tres`, `data/bosses/hesk.tres`, `data/boss_phases/hesk_p1/p2.tres`. Resists fire 50 and
    chaos 40, cold −25.
  - Engaging seals the hall's mouth. The defeat sets **`hesk_defeated`**, emits `boss_defeated` `hesk`, leaves **the Marrow
    Seal** (`marrow_seal`, new `data/quest_items/marrow_seal.tres`) and opens the portal to `hearthdeep/default`.

**FP-14g, the Heart Chamber** (`heart_chamber`, level 35; 68 × 104 m; `scripts/world/heart_chamber.gd`,
`tools/layout/areas/heart_chamber.gd`). One cavern: the approach and the chamber joined by a 7.2 m neck.
- *The entry* (`ENTRY` (0, -48)): spawns `default`/`from_shallows` at (0, -50); the road back up to
  `unmade_shallows/from_heart_chamber`; waypoint; a road vein.
- *The approach* (`APPROACH` (0, -24)): two packs (6 + 6), the shrine (`Heart_Obelisk`), the last Hearthbound marker (sign),
  a second road vein, pods.
- *The Heart Gate* (`LayoutDoor.Model.HEART`) in the neck at (0, -6.6): `required_item = "ember_caul,marrow_seal"`; neither
  item alone opens it. `HeartChamber.gate_ready()` says whether both are held.
- *The chamber* (`CHAMBER` (0, 16), `CHAMBER_R` 22): `Heart_Chamber_Wall` all round, the god's heart (`Heart_Core` ×1.4) at
  the north rim, burst Hearthbound clamps on its arteries, vein pillars and obelisks; 5 lights in the area.
- **Kaerunis, Firstborn of the Ash** (`kaerunis`, final boss, level 35 + 1), per the §4.6 table:
  - Phase 1: `cleave`, `cleave`, `slam`; a 7-ember volley (60°) at range.
  - Phase 2 (75 %): adds `volley` and `rifts` (4); leap at range; 2 vein hounds at 6 m; heart-vein pools every 7 s.
  - Phase 3 (50 %): the Heartwall (`edge_kind` "heart_vein", `edge_radius` 12); inversion pools every 6 s; 3 marrow
    crawlers; nova every 10 s (r 7); a 9-ember volley (80°); rifts (5).
  - Phase 4 (25 %): the Unbeing (`edge_kind` "crumble", the Rift's, `edge_radius` 12) replaces the Heartwall; heart-vein
    pools every 4.5 s; nova every 7 s; a 13-ember volley (120°); rifts (7); speed ×0.7.
  - Data: `data/enemies/kaerunis.tres` (fire damage, resists fire 70 and chaos 50, cold −30), `data/bosses/kaerunis.tres`
    (12 loot rolls, 2 guaranteed rares, immune to taunt and burn), `data/boss_phases/kaerunis_p1..p4.tres`.
  - Engaging seals the gate. The defeat sets **`kaerunis_defeated`**, emits `boss_defeated` `kaerunis` and opens the
    portal to `hearthdeep/default`.
- **The epilogue hook (FP-15/16).** `HeartChamber` emits the signal `campaign_ended` once when Kaerunis falls (and on entry
  while `kaerunis_defeated` is set). `open_epilogue(target, spawn, label)` raises one portal at screen `EPILOGUE_POINT`
  (6, 7), beside the way home. With `EPILOGUE_AREA` empty (as built) nothing more happens; FP-15/16 set `EPILOGUE_AREA`
  (and `EPILOGUE_SPAWN`, `EPILOGUE_LABEL`) to the epilogue or endgame entry, or connect to `campaign_ended` and call
  `open_epilogue()` themselves.

**The FP-14e placeholders are gone.**
- The Ribwall Descent's skull SIGN at (4, 55.5) is a portal to `marrow_vaults/from_descent` (back: `from_vaults`).
- The Unmade Shallows' road SIGN at (55.5, -2) is a portal to `heart_chamber/from_shallows` (back: `from_heart_chamber`). The
  Heart Gate stands in the chamber, not on the Shallows.
- Both areas were recomposed `--fresh`; their scene diffs are the sign→portal swap and new node unique ids.

**Placeholder models** (registry `target_notes` "placeholder, own Meshy model pending (REGION_HEART_BENEATH 8.2)"):
- Hesk: `enm_gnarlmaw_hq` at `model_scale` 3.3 with a pale fossil-bone tint (about 2.9 m).
- Kaerunis: `enm_thorn_mother_hq` at `model_scale` 5.8 with a deep ember-red tint: about 5.5 m, the largest scale and the
  tallest of all bosses (the tests measure it against every boss).

**Ids for FP-14h.**
- Flags: `hesk_defeated`, `kaerunis_defeated`. `boss_defeated` events: `hesk`, `kaerunis`.
- Quest items: `marrow_seal` (new), `ember_caul` (FP-14e).
- Spawns: marrow_vaults `default`, `from_descent`, `from_cradle`; cradle_of_ash `default`, `from_vaults`; heart_chamber
  `default`, `from_shallows`. Waypoints in all three areas.
- The S7 Vaults flute chest: `MarrowVaults.LEDGE_CHEST` (-33.5, 31.5).

**Tests.** `tests/integration/test_heart_depths.gd` (7 tests): routing, markers and budgets; the two new portals; the Vaults;
Hesk's data and fight; the Heart Gate; Kaerunis's data (four phases, the largest boss) and fight (every phase, the Heartwall
replaced by the Unbeing, the defeat, the portal home, the epilogue hook). `test_heart_areas` now expects the portals.

**Budgets.** PERFORMANCE_BUDGETS.md, "Region VII depths". Enemies 49 / 6 / 13.

**Visual review.** High overviews, game shots and the loading art for all three areas. Fixed:
- loose vein-root dressing read as live veins: removed (only real veins wear `Heart_Vein_Root`);
- the fossil floor squares stuck out past the round walls of the hall and the chamber: smaller, and the centre flagstone is
  three turned squares instead of one;
- Hesk read small and dark next to the player: ×3.3 and a paler tint;
- the Heart Chamber's loading still looked into the back of the entry niche: re-aimed up the approach at the gate.

Still open:
- Hesk's tint brightens Gnarlmaw's crimson bark rather than making it bone-pale; it reads as its own boss, not as bone.
- Kaerunis's tint makes a flat, saturated red figure; it reads as the god at play distance, but its own model is the fix.
- The fossil spines in the Spine Hall are thin from the game camera.
