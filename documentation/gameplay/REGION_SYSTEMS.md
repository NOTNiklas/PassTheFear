# Region Systems (VS-01s)

The Ashmark areas (REGION_ASHMARK.md) need more than packs and portals:
- levers that open gates;
- a bell that starts a fight;
- a sigil that unlocks the keep;
- waypoints to travel back;
- people to take quests from.

VS-01s builds these systems once, as layout markers, before any region area is built. Every region
area is then plain authoring work in the editor (VS-01c–g).

## 1. Lasting world state

Areas reset on entry: enemies, chests and ground loot are built fresh every time. Anything that must
stay done lives in `GameState.world` and is saved (SAVE_SYSTEM.md):

| Group | API | Written by | Read by |
|---|---|---|---|
| `flags` `{id: true}` | `set_flag(id, on)`, `has_flag(id)` → `EventBus.world_flag_changed` | switches, events, `LayoutBoss.defeat_flag` | gates, portals, hazards, events (`start_flag`), quests (`interact`, `event`) |
| `waypoints` `[area id]` | `discover_waypoint(area)`, `has_waypoint(area)` → `EventBus.waypoint_discovered` | waypoint stones (walking within 7 m) | the travel panel |
| `quest_items` `[id]` | `give_quest_item(id)`, `has_quest_item(id)`, `take_quest_item(id)` → `EventBus.quest_item_changed` | quest items lying in the world (boss drops) | gates, portals, quests (`item`), quest log |

Rules:
- `has_flag("")` is true, so an empty requirement is no requirement.
- The camp waypoint is always known.
- Quest items cannot be dropped, sold or stashed: they are not inventory items at all.
- Flag names are area-prefixed by convention: `mines_lever_a`, `fields_bell`, `ramparts_beacon`.

## 2. Quest flow

```
locked ──prerequisites done──► available ──accepted from the giver──► active
active ──every objective done──► ready ──handed in to the turn-in NPC──► done (rewards)
```

- A quest without `giver` skips *available* and starts by itself (the old quests work unchanged).
- A quest without `turn_in` skips *ready* and pays out at once.
- Objective types:
  - `kill`, `kill_boss`, `reach`, `collect` (spike);
  - `talk` (npc id);
  - `interact` (a switch's flag);
  - `event` (an event's flag);
  - `item` (a quest item held).
- `interact`, `event` and `item` read the world state. A lever pulled or a sigil found before the
  quest was taken counts the moment the quest starts, and again after a load (`_sync_world`).
- `QuestManager.npc_topics(npc)` lists what an NPC has to say about each quest: `offer`, `turn_in`,
  `active`, `done`. The dialogue panel and the quest marker above the NPC read it.
- `tracked_quests()` (active + ready) feeds the HUD tracker. A ready quest shows "Return to <NPC>".

## 3. World objects

| Object | Marker | Built by | Behaviour |
|---|---|---|---|
| Ground patch | `LayoutGround` (ground id, size, layer) | `AreaBase.ground_patch` | One quad with a `GroundKit` material, projected in world space so patches tile seamlessly. `layer` stacks patches 1 cm apart (road over ash). Ids: `ash`, `scorch`, `embers`, `dirt`, `road`, `cobble`, `stone`, `gravel`, `forest` (§3.1). Never rename an id; add a new one. |
| Waypoint | `LayoutPoint` WAYPOINT | `AreaBase.waypoint` | Rune stone (`ENV_Waypoint`). Runes and light come on when discovered (7 m trigger). Using it opens the travel panel. Registers spawn point `waypoint` 3 m in front. |
| Switch | `LayoutPoint` SWITCH (style LEVER/BELL/BEACON/LANTERN/SAC, flag, text) | `AreaBase.switch` | One-shot. Sets its flag, animates (handle throw, bell swing, beacon fire with light and sparks), plays its sound, saves. Built in its used state when the flag is already set. FP-09c: LANTERN (`ENV_Blood_Lantern`) gets a pale flame and a steady light, and withers the spore ground that shares its flag; SAC (`ENV_Root_Heart_Sac`) swells, bursts in a spray of sap and sags to a husk. FP-10c: SLUICE (`Sunk_Sluice`) turns its spoked wheel two full turns about a `Wheel` pivot (rigged at build time by `Interactable.rig_sluice`), lights its rune and a turquoise light; RUNE (`Sunk_Obelisk`) wakes its glyphs one by one, bottom to top, with a light pillar. Glyphs are hidden while dark (visibility, not a material swap). Models per style: `AreaBase.SWITCH_MODELS`. |
| Chest | `LayoutPoint` CHEST | `AreaBase.chest` | Opens once: 2–4 rolls at +60 % rarity. FP-10f: `Interactable.guaranteed_rare` adds that many rare-or-better equipment drops (`LootGenerator.roll_rare_or_better`); set by an area script (the Pearl Vaults' reward chest). |
| Quest item | `LayoutPoint` QUEST_ITEM or `LayoutBoss.drop_quest_item` | `AreaBase.quest_item_drop` | Floating, turning model with a light pillar. Picking it up puts it in the quest bag. Not placed again while held. |
| Sign | `LayoutPoint` SIGN (label, text) | inline | Shows its text (lore plaques, notices). |
| Locked portal | `LayoutPoint` PORTAL + `requires_flag` / `requires_item` / `locked_text` | `AreaBase.portal` | Glows dim red and refuses travel until the requirement is met, then turns blue at once. |
| Gate | `LayoutDoor` (WOOD/IRON/SPHINCTER, flags, required_item, locked_text, open_text) | `AreaBase.door` → `Door` | Built in the build pass. A shut gate blocks the navigation bake; a `NavigationLink3D` across it switches on when it opens. Opens (leaves swing 90° away from its front, gate sound) once all flags are set and the item is held. While shut, "Examine the gate" explains why. A gate already open at build time adds no blocking body. FP-09f THORN (`ENV_Blood_Thorn_Wall`) withers the same way. FP-09c SPHINCTER (`ENV_Root_Sphincter`) has no leaves: its flesh petals shrink back into the root ring, each towards its own point on the rim (1.6 s, a wet burst). FP-10c VAULT (`Sunk_Vault_Door`): the round stone disc with its bolts, spokes, lock and pearl rolls 3.5 m sideways into the wall, turning as it rolls (2.2 s, stone grind). |
| Event | `LayoutEvent` (+ LayoutEncounter children = waves) | `AreaEvent` | Starts when `start_flag` is set and the player is within `radius`. Spawns the waves in order; the next comes `wave_delay` s after the last enemy falls. Then sets its flag, shows `done_text` and drops a reward chest. A won event stays won; one left half-way restarts on return. |
| Burning ground | `LayoutHazard` (circle/size, off_flag, kind) | `AreaBase.hazard` → `Hazard` | Glowing ground with embers and light. The player standing in it gets `burn`, refreshed every 0.5 s. dps = 4 + 2.5 × area level. `off_flag` puts it out for good. FP-09c `kind` "blight" (spore ground): a dark green stain with slow spores; it poisons (0.6 × dps, chaos) and adds a **Blight** stack at once and then every second. `lifetime` > 0 makes a temporary hazard (a sporebloat's death cloud) that withers and is removed. FP-10 water kinds (REGION_SUNKEN_CROWN.md §3.1): "current" carries the player and ordinary enemies along the node's −Z at `flow` m/s, "whirlpool" drags them to its centre (negative `flow` throws out); no damage, Wet while carried, walls stop bodies, bosses stand fast, `off_flag` stills the water. FP-11 kinds (REGION_EMBER_WASTE.md §3.1–3.2): "sandstorm" pushes like a current (2 m/s) and Sand-Blinds (status `sandblind`: attacks miss 30 %); "heat_vent" erupts every `period` s (offset by `phase`) after a 1.2 s glowing telegraph, hitting the player only for dps × 2.5 fire plus burn; `off_flag` stills or closes both. FP-12 kind (REGION_CITY_OF_ECHOES.md §3.2): "time_slow" (stilled time) Time-Slows the player and ordinary enemies inside (status `timeslow`, 40 % slower) and slows projectiles crossing it to 35 % speed (`Hazard.time_scale_at`); no damage, bosses unaffected, `off_flag` stills it. FP-13 kinds (REGION_THE_RIFT.md §3.1–3.2): "gravity_well" pulls the player only toward its centre (`flow` m/s, 0.5× at the rim to 1.5× at the eye), its inner 30 % crushes for `dps` chaos, and projectiles crossing it bend toward the eye (`Hazard.bend`); "crumble" (crumbling ground) runs solid → warn (1.4 s cracks) → open (`open_time`) on `period`/`phase`, and a player on open ground falls: back to the rim (toward `return_point` if set) for 12 % of max life; enemies are never pulled and never fall, bosses stand fast, `off_flag` collapses a well or makes the ground solid. FP-14 kinds (REGION_HEART_BENEATH.md §3.1–3.2): "heart_vein" (a vein of ash-blood) mends everyone standing on it (player and enemies, 2 % of max life per tick) between beats, swells for 0.8 s (`VEIN_WARN`, mending stops), then **beats** on `period`/`phase`: the player on it takes 2.2 × `dps` fire and is thrown 3 m off (toward `return_point` if set; walls stop the throw); "inversion" gathers for 1 s (`FOLD_WARN`) and then **folds** on `period`/`phase`: the player inside comes out at their mirror point through the centre (a wall on the way stops them 0.6 m short) and every projectile inside is mirrored and turned back; no damage. Enemies are never thrown or folded, bosses stand fast, `off_flag` clamps a vein or closes an inversion. |
| NPC | `LayoutNPC` (npc id) | `AreaBase.npc` | Character model (the `look_class` until VS-03 models), name plate, "!" / "?" quest marker. Talking opens the dialogue and counts for `talk` objectives. |
| Random pack | `LayoutEncounter` mode PACK (rare_chance, magic_chance, min_magic) | `AreaBase.pack` | Random ids from the list, the first maybe rare, one maybe magic, `min_magic` always magic (elite areas). Returns the enemies. |
| Named group drop | `LayoutEncounter` `defeat_flag`, `drop_quest_item` (FP-09f) | `LayoutEncounter._watch_defeat` | When the last enemy of the group falls: sets `defeat_flag` and drops the quest item where it fell (the Mire Matron → Heartwood Ember). |
| Boss flag/drop | `LayoutBoss.defeat_flag`, `drop_quest_item` | `LayoutBoss.apply` | Sets the flag and leaves the quest item where the boss falls. |

### Models (`blender/environment/build_interactives.py`)
- `ENV_Lever`, `ENV_Bell`, `ENV_Beacon`, `ENV_Waypoint`, `ENV_Gate`, `ENV_Gate_Iron`, `ENV_Sigil`.
- Each one keeps its moving part as a named node with the pivot as origin: `Handle`, `Bell`, `Fire`, `Runes`, `DoorL`/`DoorR`, `Sigil`.
- `StaticBatcher.ANIMATED` lists them: they are never flattened, baked or instanced. The bake tool and its test skip them.

![Interactive models](img/region_interactives.png)

### Sounds (procedural, `Sfx`)
- `bell`: struck bronze, inharmonic partials;
- `lever`: ratchet and clunk;
- `gate`: hinge creak over a rumble;
- `waypoint`: rising chord;
- `beacon`: fire whoosh.

### 3.1 Ground materials and the ground shader
Ground patches use `shaders/ground.gdshader` through `GroundKit` (one shared ShaderMaterial per id).

| Id | Texture | Tile | Use |
|---|---|---|---|
| `ash` | ash | 8 m | Cinder Fields: grey ash with charcoal chunks and drifts |
| `scorch` | scorch | 8 m | burned grass over dark earth |
| `embers` | embers (+ emission, pulsing) | 6 m | ember pits; pair with `LayoutHazard` for damage |
| `dirt` | dirt | 8 m | packed earth, yards |
| `road` | dirt (darker, stronger normals) | 6 m | roads and paths |
| `cobble` | cobble | 8 m | village square, keep yard |
| `stone` | cobble (grey, 10 m) | 10 m | the spike's stone floor id |
| `gravel` | gravel | 6 m | mine floors |
| `forest` | scorch (green tint) | 7 m | outskirts where grass survived (the spike's forest id) |
| `wet_flagstone` | wetstone | 8 m | FP-10c: Sunken Crown paving, glossy (roughness 0.5) |
| `tidal_sand` | tidesand | 8 m | FP-10c: rippled sea-floor sand (tint 0.7) |
| `kelp_mat` | kelpmat | 8 m | FP-10c: drying kelp over sand |
| `shallows` | shallows | 8 m | FP-10c: standing water over stone (roughness 0.08); lay it under currents and pools |
| `cliff_turf` | scorch (grey-green tint) | 8 m | FP-10c: salt-bitten cliff grass (Saltmere) |
| `salt_lane` | dirt (cool tint) | 8 m | FP-10c: Saltmere's lanes |

- **Textures:** `blender/environment/build_ground.py` writes seamless 512 px tiles: 8 m per tile, 64 px per metre.
  - Each id has a colour map (`T_Ground_<texture>_C`) and a normal map (`_N`) from one height field; embers also has an emission map (`_E`).
  - All noise is periodic (FFT noise, wrapped Voronoi), and the lowest frequency band is removed, so no blotch repeats every tile.
  - `T_Ground_macro.png` holds three channels: R brightness, G blend weight, B pulse phase.
- **Anti-tiling:** the detail texture is sampled twice, the second time rotated by 33°, scaled ×0.83 and offset. The macro map (one tile = 64 m) blends the two samples and varies the brightness by ±22 %. A 2 × 2 repeat of the raw tile shows the pattern; on the ground it does not.
- **Normals:** the two normal samples become height gradients, and the rotated one is rotated back (chain rule). The world normal (−dh/dx, 1, −dh/dz) goes to `NORMAL` in view space. Patches can be rotated freely without wrong lighting, and the shader does not need mesh tangents.
- **Import:** the ground PNGs are imported lossless with mipmaps on (set in their `.import` files, because a ShaderMaterial does not trigger Godot's 3D detection). Normal maps have `normal_map=2` (no RG conversion; the shader reads x and y).
- **Review:** `tools/preview/kit_gallery.gd` with `GALLERY=ground` renders every id with the area lighting and game camera (rendered run, Xvfb). `GALLERY=calib` checks the shader against StandardMaterial3D.

## 4. Interface
- **Waypoint panel** (`scripts/ui/waypoint_panel.gd`): discovered waypoints in area order with their level. The current area is disabled. Travel arrives at the target's `waypoint` spawn (or its default spawn). The panel closes when the player walks 4 m away.
- **Dialogue panel** (`scripts/ui/dialogue_panel.gd`):
  - name, title and greeting;
  - one topic per quest: `[!]` offer, `[?]` hand in, plain = running, `(done)`;
  - Accept / Complete / Back / Farewell.

  Lines come from `NpcDefinition.quest_lines` and fall back to the quest text. It closes when the player walks away. VS-03 adds branching dialogue and voice on top of this.
- **Quest log:** available quests show "(speak to <giver>)"; ready quests show "Return to <NPC>"; the quest bag lists held quest items with their description.
- Both panels are in the gamepad cursor's panel list and close with Escape / B like every other panel.

## 5. Tests (`tests/integration/test_region_systems.gd`)
1. **Region data:** 4 NPCs with existing look classes; the Keep Sigil with its model; all interactive models; every ground material; the 5 new sounds.
2. **World state:** flags signal once, clear, empty = met; waypoint discovery once, unknown areas refused; quest bag give/take, no duplicates, unknown refused; JSON save round trip with unknown waypoints and items dropped and noted, false flags dropped; a save without the new groups loads.
3. **Quest flow:** available → accept → a lever pulled earlier counts; event, item, talk and kill objectives; ready with "Return to"; a save round trip in *ready*; turn-in pays out; a follow-up without giver starts by itself and one without turn-in completes at once; topics offer/turn_in/done.
4. **Panels:** the dialogue offers, accepts and completes a quest; the waypoint panel lists discovered waypoints in order with one button each.
5. **Markers on a stub area** (14 markers):
   - event waves are not general markers;
   - waypoint spawn 3 m in front;
   - two ground patches stacked;
   - the gate shut with body, link off and prompt;
   - every point kind built;
   - an NPC with a model;
   - event idle without spawning;
   - an elite pack of 5 with at least 2 magic;
   - the batcher keeps lever handle and gate leaves.
6. **Switches, gates, portals, items:**
   - the locked portal glows red and refuses travel;
   - the gate explains itself;
   - the lever sets its flag and opens the gate (link on, body and prompt gone, leaves swung);
   - the beacon lights;
   - the sigil is picked up and removed, and the portal turns blue;
   - the sign shows its text;
   - a rebuild with the flags set has the gate open, the lever pulled and the item gone.
7. **Event:** idle until the bell flag; two waves in order (2 + 3); done flag and reward chest; a won event stays won.
8. **Hazard:** round and rectangular coverage; dps by level; a real player burns, and the off flag puts it out.
9. **Waypoint discovery:** not from afar; on approach, with runes and light on.

10. **Bloodwood systems** (`tests/integration/test_bloodwood_systems.gd`, FP-09c):
    - Blight data;
    - stacks: +4 % chaos taken and −2 % maximum life each, life clamped, one stack shed per 6 s;
    - a fire hit dealt burns a stack (not twice in 0.5 s, cold does not), and ten stacks burst into Overgrown (rooted 1.2 s, `status_burst` event);
    - spore ground poisons and blights, the lantern lights and withers it, and both are rebuilt in their used state;
    - two heart sacs open the sphincter, the petals withdraw, and it is rebuilt open;
    - Regrowth: a sprout is no kill, it rises at half life once, a struck sprout dies, and fire stops it;
    - a sporebloat cloud blights, withers and is removed.

## 6. Limits and follow-ups
- Interactables with colliders (bell, beacon, waypoint obelisk, NPCs) are built in the populate pass, after the navigation bake. Enemies path through them and slide around them physically. This is fine for small objects; large ones belong in the build pass as props.
- Events in the stub test are started directly. In the game they start when the player walks in (checked every 0.25 s).
- NPCs wear class models until VS-03 gives them their own (Meshy, REGION_ASHMARK §6.2).
