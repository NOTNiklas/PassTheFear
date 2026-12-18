# ASSET STANDARDS (Day 15)

Every 3D asset in `assets/` – procedural (Blender scripts in `blender/`) or generated (Meshy,
ADR-0003) – meets the standard of its kind before it is used by gameplay. The standard is code:
`scripts/assets/asset_check.gd` (`AssetCheck.STANDARDS`), run by tests and by the CLI.

```bash
.tools/godot --headless --path . -s tools/asset_check.gd -- character res://assets/characters/meshy/CHR_Warden_HQ.glb
```

## 1. Per-kind standards

| Kind | Tris | Materials | Max texture | Height (m, before `model_scale`) | Skeleton | Required clips |
|---|---|---|---|---|---|---|
| character | ≤ 25 000 | ≤ 8 | 2048 | 1.5–2.2 | yes | Idle, Run, Dodge, Attack, Attack2, Cast, Hit, Death |
| enemy | ≤ 15 000 | ≤ 8 | 2048 | 0.8–3.0 | yes | Idle, Run, Attack, Hit, Death |
| boss | ≤ 40 000 | ≤ 10 | 2048 | 2.0–6.0 | yes | Idle, Run, Attack, Attack2, Cast, Hit, Death |
| npc | ≤ 15 000 | ≤ 8 | 2048 | 1.4–2.2 | yes | Idle, Talk |
| weapon | ≤ 5 000 | ≤ 3 | 1024 | 0.3–2.5 | no | – |
| environment | ≤ 5 000 | ≤ 6 | 2048 | 0.05–12 | no | – |

Every mesh above 1 000 tris needs generated LODs (`meshes/generate_lods=true` in the `.import`).

**Environment models (VS-01b):**
- At runtime an `ENV_*.glb` is drawn as a baked merged mesh (`assets/environment/flat/ENV_*.res`, one surface per material, own LODs), batched with MultiMesh.
- After adding or changing one, run `.tools/godot --headless --path . -s res://tools/batching/bake_flat_meshes.gd`; `test_static_batcher` fails otherwise.
- Keep the number of **materials** low: each material is one surface, so one draw call per batch. The kit pieces may be many separate meshes; they are merged.
- Only static meshes can be batched. A model with lights, particles or animation stays a scene instance.

**Region kits (VS-01k, asset_pipeline/KIT_REFERENCE.md):**
- Modular kit pieces (`ENV_Village_*`, `ENV_Fort_*`, `ENV_Mine_*`, `ENV_Nature_*`) have their own budget:
  props/modules ≤ 3 000 triangles, buildings/cliffs/landmarks ≤ 20 000 (a building replaces 10–20 props).
- They use **only** the shared material library `assets/environment/materials/AM_*.tres`:
  - The GLB is exported without images.
  - Its `.import` names the post-import script `tools/import/kit_post_import.gd`, which swaps each `AM_*`
    material for the library resource.
  - Extracted per-model textures are a defect.
- Textures that Godot will not detect as 3D textures (used only by `.tres` or shader materials) get
  `mipmaps/generate=true` in their `.import`. The generator scripts write these partial `.import` files
  before the first import.
- Every kit piece has a `KitCatalog` entry (collider, camera fade). `test_ashmark_kit` checks it, together
  with the budget, the materials, the import script and the bake.

## 2. Conventions

- **Units and axes:** metres, Y up, the model faces **+Z** (CharacterVisual uses `atan2(x, z)`).
  The origin is at the feet (characters, enemies, props) or at the **grip** (weapons, blade
  along +Y).
- **Clip names** are the contract above, exactly. Looping clips: Idle and Run (set by
  `CharacterVisual`). Clips play **in place**: root motion on the hips is stripped horizontally
  (vertical kept), because the controller moves the body.
- **Names:** `CHR_<Class>`, `ENM_<Enemy>`, `BOS_<Boss>`, `WPN_<Weapon>`, `ENV_<Piece>`;
  generated replacements add `_HQ` and live in a `meshy/` subfolder of their kind.
- **Collisions** are gameplay capsules built in code, never mesh colliders: player
  r 0.4 × h 1.8 m, enemies from `EnemyDefinition.body_radius` (min height 1.6 m). An asset is
  scaled to fit its capsule, not the other way round. Weapons have no collision; hits come
  from ability shapes (`Hitbox`/`Hurtbox`).
- **Materials:** one PBR material per texture set. Generated assets are mostly one material
  (base colour only, or base colour + metallic-roughness + normal).

## 3. Generated-asset pipeline (Meshy)

Budget rule (ADR-0003): cheap drafts first (smart-topology `meshy-t2` / `meshy-t2.5`, 5 credits);
texture, rig and animate only drafts that look right; always keep ≥ 500 credits.

| Step | Tool | Cost | Notes |
|---|---|---|---|
| Draft | `text_to_3d_preview` `meshy-t2.5` (characters, `pose_mode t-pose`, `target_polycount`) or `meshy-t2` (props/weapons) | 5 | judged from the thumbnail |
| Texture | `text_to_3d_refine` / `texture_model` `meshy-6-lite` 2k | 10 | re-texture with a stricter prompt if paint lands on the wrong part |
| Rig check | `check_rigging` | 1 | gives `animation_type` |
| Rig | `rig_model` biped, `height_meters` = target height | 5 | Mixamo-style 28-bone skeleton; includes a running clip |
| Clips | `animate_model`, one call per contract clip | 3 each | action ids from `list_animations` |
| Merge | `blender/meshy/merge_meshy_clips.py` | – | one GLB, contract clip names, root motion stripped, helper `Icosphere` removed, optional `--texture` downsize, optional `--emissive` ember map |
| Weapon prep | `blender/meshy/prepare_meshy_weapon.py` | – | grip to origin, blade +Y, textures ≤ 1024; `--grip top\|bottom\|centre`, `--offset`, `--length`, `--flip`, `--emissive` |
| Validate | `tools/asset_check.gd` | – | must report `0 failing` |
| Register | `assets/asset_registry.json` | – | see §4 |

Downloads need `assets.meshy.ai` and `api.meshy.ai` on the environment's network allowlist
(the PassTheFear cloud environment has both).

## 4. Registry (`assets/asset_registry.json`)

One entry per generated asset, with the §46 metadata: `id`, `name`, `kind`, `region`,
`quality_tier`, `status` (`draft` | `approved` | `rejected`), `source`, `path`, `targets`
(gameplay keys such as `class:warden`, `enemy:skeleton`), `fallback` (the procedural asset),
`textures`, `poly_budget`, `lod`, `rigging`, `animation`, `import_status`, `pipeline`, `prompt`,
`clips`, `meshy_task_ids`, `credits_spent`, `validated` (the AssetCheck numbers) and optional
`attachments` (`path`, `bone`, `position`, `rotation_degrees`, `scale`) and `model_scale` (the in-game
scale from `EnemyDefinition.model_scale`; the height standard is checked after it, e.g. Gnarlmaw is
generated ~0.9 m tall and played at ×3.1).

`AssetRegistry.resolve(target, fallback)` returns the registered path only when the entry is
`approved`, its GLB exists and generated assets are enabled; otherwise the procedural asset.
`PROCEDURAL_ASSETS=1` turns every generated asset off (perf comparison, asset-off smoke runs).
`CharacterVisual.load_model(path, scale, target)` uses the registry and falls back to the
procedural model if the generated one fails to load.

Targets are gameplay keys, not file paths, because classes share procedural GLBs: Warden and
Warrior both use `CHR_Warrior.glb`, but only `class:warden` gets the HQ knight.

## 5. Registered assets (Day 15)

| id | Replaces | Tris | Tex | Clips | Credits |
|---|---|---|---|---|---|
| `chr_warden_hq` | `class:warden` (was CHR_Warrior) | 15 843 | 2048 | 8/8 | 42 |
| `enm_skeleton_hq` | `enemy:skeleton` (`enemy:skeleton_archer` keeps the procedural model until it gets a ranged clip set) | 9 440 | 1024 | 5/5 | 36 |
| `wpn_ashblade_hq` | attachment of `chr_warden_hq` (right hand) | 3 143 | 3 × 1024 | – | 25 |

Total spent: **103 credits** (3 100 → 2 997), checked against `get_balance`.

### Region I – The Ashmark (characters package)

| id | Targets | Tris | Tex | Clips | Credits |
|---|---|---|---|---|---|
| `enm_ashbound_knight_hq` | `enemy:ashbound_knight` (fallback ENM_Skeleton) | 10 967 | 1024 + emission | 8 (5 contract + Walk, Block, Charge) | 48 |
| `bos_slag_overseer_hq` | `boss:slag_overseer`, `enemy:slag_overseer` (fallback BOS_HollowKing) | 25 222 | 2048 + emission | 8 (7 contract + Walk) | 48 |
| `bos_ash_king_hq` | `boss:ash_king`, `enemy:ash_king` (fallback BOS_HollowKing) | 24 948 | 2048 + emission | 8 (7 contract + Walk) | 48 |
| `npc_captain_marr_hq` | `npc:captain_marr` (fallback CHR_Warrior) | 12 174 | 1024 | Idle, Talk | 36 |
| `npc_hesk_hq` | `npc:hesk` (fallback CHR_Warrior) | 12 623 | 1024 | Idle, Talk | 39 |
| `npc_tamsin_hq` | `npc:tamsin` (fallback CHR_Witch) | 12 681 | 1024 | Idle, Talk | 36 |
| `npc_caddoc_hq` | `npc:caddoc` (fallback CHR_Monk) | 12 221 | 1024 | Idle, Talk | 36 |
| `wpn_ashbound_sword_hq` | knight, right hand | 2 662 | 1024 PBR | – | 15 |
| `wpn_ashbound_shield_hq` | knight, left forearm | 2 086 | 1024 PBR | – | 20 |
| `wpn_slag_hammer_hq` | Slag Overseer, right hand | 2 744 | 1024 PBR | – | 20 |
| `wpn_ash_king_greatsword_hq` | Ash King, right hand | 2 716 | 1024 PBR | – | 15 |
| `env_ash_king_statue_hq` | `prop:ash_king_statue` (static hero prop, 3.2 m) | 4 625 | 1024 PBR + emission | – | 15 |
| `env_funeral_pyre_hq` | `prop:funeral_pyre` (static hero prop, 1.3 m) | 4 663 | 1024 PBR + emission | – | 15 |

Package total: **391 credits** (registry total 494).
- Hero props live in `assets/environment/meshy/` (`PROP_*`, not `ENV_*`, so the static batcher's
  `ENV_*` bake check does not apply); place them as scene instances. Notes:
- Characters come from a reference picture (`text_to_image`) → `image_to_3d` (`meshy-t2.5`, t-pose)
  → `texture_model` (`meshy-n1` from the picture). The t-pose strips held weapons, so weapons are
  separate GLBs mounted as registry `attachments`.
- Bosses register both `boss:<id>` and `enemy:<id>`, because `Enemy` loads its visual with
  `"enemy:" + enemy_id` for every enemy, bosses included.
- `--emissive` derives an emission map from the bright ember-orange pixels of the base colour
  (glowing visor, cracks, molten seams); strength 2.0 (hammer 2.5).
- **NPC models (A-10):** `AreaBase.npc()` looks for an approved `npc:<npc_id>` entry first and
  otherwise uses the model of `NpcDefinition.look_class`. The NPC idles; when the player talks to
  it (`Interactable.used`) it turns to the speaker and plays `Talk`, then returns to `Idle`.

![Ashbound Knight](img/chars_ashbound_knight.png)
![Slag Overseer](img/chars_slag_overseer.png)
![The Ash King](img/chars_ash_king.png)
![NPCs: Marr, Hesk, Tamsin, Caddoc (Idle / Talk)](img/chars_npcs.png)
![Hero props: Ash King statue, funeral pyre](img/chars_hero_props.png)

## 6. Checks

- `tests/unit/test_asset_check.gd` – the validator measures and reports problems.
- `tests/integration/test_asset_registry.gd` – every registry entry meets its standard, has the
  §46 fields and a fallback, the spend keeps the reserve, resolve/fallback rules, and the
  Warden loads the HQ model with 8 clips and the sword attachment (procedural when disabled).
- `tests/integration/test_region_characters.gd` – the Region I enemies/bosses resolve with their
  clips and weapons (procedural when disabled), the NPC models meet the `npc` standard, and the NPC
  hook plays Talk and falls back to the class model.
- Contact sheets: `tools/preview/clip_sheet.gd` (Xvfb, several clips of one model side by side).
- Visual check: `tools/asset_preview.gd` renders GLBs or `target@fallback` visuals in a pose.
