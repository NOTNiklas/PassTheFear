# ASHMARK KIT REFERENCE (VS-01k)

The Ashmark region (REGION_ASHMARK.md) is built from one modular **kit**. It has four sets: a burned village, a
fortress, a mine and charred nature, plus the ground materials (REGION_SYSTEMS.md §3.1). Every piece is made
in code by `blender/environment/build_ashmark_kit.py` (Blender bpy). Nothing is hand-modelled or bought, and
nothing is copied from another game: the shapes, materials and the ember-crown emblem on the banners are the
project's own.

This document covers:
- what each piece is, how big it is, what it costs and how it collides;
- how the shared material library works;
- the lighting the kit is judged under;
- how to add or change a piece.

## 1. Pipeline

```
build_ashmark_kit.py ──► assets/environment/ENV_<Set>_<Piece>.glb       (geometry, no images)
        │           ──► assets/environment/materials/AM_*.tres + T_AM_*_{C,N}.png  (shared library)
        │           ──► partial .import files (texture mipmaps; GLB post-import script)
        ▼
Godot import ──► tools/import/kit_post_import.gd swaps every "AM_*" material for the library .tres
        ▼
bake_flat_meshes.gd ──► assets/environment/flat/ENV_*.res (one surface per material + LODs, VS-01b)
        ▼
KitCatalog (collider + camera fade) ──► AreaBase.kit_prop / LayoutProp (collider AUTO) ──► StaticBatcher
```

```bash
.tools/bvenv/bin/python blender/environment/build_ashmark_kit.py            # all pieces + library
.tools/bvenv/bin/python blender/environment/build_ashmark_kit.py Village_Well Fort_   # by name prefix
.tools/godot --headless --path . --import
.tools/godot --headless --path . -s res://tools/batching/bake_flat_meshes.gd
tools/run_tests.sh                                    # test_ashmark_kit checks the result
```

The script prints `PIECE <name> <triangles> <objects>` for every piece it exports. A full rebuild takes about
two minutes, most of it for texture generation.

### 1.1 Why a shared material library

The first export put every texture into every GLB. That gave 1–2.7 MB per piece, with the same stone texture
stored 20 times and imported 20 times. Now:

- The GLBs are exported **without images** (`export_glb(..., images=False)`, which sets
  `export_image_format="NONE"`). The materials in the GLB are only names (`AM_Stone`, `AM_Timber`, …).
- The script writes the library once: `assets/environment/materials/AM_<Name>.tres` (StandardMaterial3D)
  plus `T_AM_<Name>_C.png` (albedo, sRGB) and `T_AM_<Name>_N.png` (normal map).
- Every kit GLB's `.import` names the post-import script `tools/import/kit_post_import.gd`. On import it
  replaces each surface material whose name begins with `AM_` by the library `.tres` of that name (it warns
  about a name the library lacks).
- Result: the kit GLBs are 10 KB–1 MB (geometry only). A material is tuned once and every piece follows, and the StaticBatcher
  merges surfaces of different pieces that use the same material.

The `.import` files are written **partially** before the first import: Godot fills in every missing
parameter and keeps the given ones. This sets `mipmaps/generate=true` on the textures (which Godot would not
detect for textures used only by `.tres` materials or shaders) and `import_script/path` on the GLBs, so a
fresh checkout imports correctly without opening the editor.

### 1.2 Texture generation

Textures are procedural (numpy, `blender/lib/da_core.py::_pattern`), seamless, with a matching normal map
generated from a height field. Large-surface materials are 512 px, small ones 256 px. The patterns:

| Pattern | Used by | Look |
|---|---|---|
| `stone` | Stone, DarkStone | rough rubble masonry, irregular joints |
| `ashlar` | Ashlar, AshlarSoot | dressed blocks in 4 staggered courses, deep joints, per-block face tilt (tiles) |
| `plaster` | Plaster, PlasterSoot, AshCap | lime render with trowel marks and cracks |
| `rock` | Rock, RockDark | layered natural rock with fissures |
| `wood` | Timber, Planks, Shingle, ShingleDark | grain along U, knots |
| `char` | Char | alligatored charcoal (burned timber) |
| `straw` | Straw, StrawOld | thatch strands |
| `metal` | Iron, Rust, Bronze, Gold | hammered/pitted metal, rust blooms |
| `cloth`, `bark`, `fur` | Rope, Cloth, Banner / Bark / DeadLeaf | weave, bark ridges, fibre |
| `plain` (untextured) | Ember, LanternGlass, Interior, EmberCrystal | flat colour + emission |

All albedos are kept dark (linear 0.1–0.35). The region is ash and soot, and the lighting (§3) is warm and
low. Emission energy in the `.tres` is capped at 4 (Ember is authored at 7 for Blender previews).

## 2. Pieces

Sizes are the measured bounds in metres (X width × Y height × Z depth, front faces +Z, pivot on the ground at
the centre). The triangles are LOD 0. "Mats" counts the materials, which equals the surfaces after the bake
(one draw call per surface per batch). Collider and Fade come from `scripts/world/kit_catalog.gd`; Fade means
the camera fades the piece when it hides the player (VS-01a occluder fade).

| Piece | Size (m) | Triangles | Mats | Materials | Collider | Fade |
|---|---|---|---|---|---|---|
| `Village_Barrel` | 0.7 x 1.0 x 0.7 | 672 | 2 | Iron, Planks | cylinder r 0.33 h 1.0 | – |
| `Village_BellTower` | 4.0 x 13.1 x 4.0 | 4 188 | 6 | Bronze, Iron, Planks, Shingle, Stone, Timber | box 3.9 × 13.0 × 3.9 | yes |
| `Village_Campfire` | 1.8 x 1.5 x 1.8 | 2 000 | 7 | Bark, Char, DarkStone, Ember, Iron, Stone, Timber | cylinder r 0.8 h 0.6 | – |
| `Village_Cart` | 2.0 x 1.6 x 4.6 | 2 368 | 4 | Iron, Planks, Straw, Timber | box 1.7 × 1.5 × 2.7 | – |
| `Village_Cart_Broken` | 3.2 x 1.9 x 4.6 | 2 368 | 4 | Iron, Planks, StrawOld, Timber | box 2.0 × 1.5 × 2.7 | – |
| `Village_Chapel_Ruin` | 11.8 x 8.8 x 18.6 | 12 224 | 7 | Ashlar, AshlarSoot, Char, Ember, Planks, Stone, Timber | 19 shapes | yes |
| `Village_Chimney` | 1.0 x 7.1 x 1.0 | 1 024 | 3 | DarkStone, Interior, Stone | box 1.0 × 7.0 × 1.0 | yes |
| `Village_Crate` | 0.8 x 0.8 x 0.9 | 628 | 2 | Planks, Timber | box 0.8 × 0.8 × 0.8 | – |
| `Village_Fence_Broken` | 2.5 x 1.1 x 0.8 | 220 | 2 | Char, Timber | box 2.2 × 1.0 × 0.3 | – |
| `Village_Gable` | 5.0 x 2.4 x 0.3 | 272 | 2 | Plaster, Timber | none (walk-through) | yes |
| `Village_Grave` | 1.5 x 1.6 x 2.6 | 1 136 | 5 | Banner, Planks, RockDark, Stone, Timber | box 1.2 × 0.5 × 2.2 | – |
| `Village_Haystack` | 2.7 x 2.9 x 2.3 | 1 356 | 3 | Straw, StrawOld, Timber | cylinder r 1.3 h 2.2 | – |
| `Village_House_Burned` | 6.9 x 7.3 x 7.5 | 11 648 | 6 | Char, DarkStone, Ember, Interior, PlasterSoot, Stone | box 6.2 × 4.0 × 5.2 | yes |
| `Village_House_Long` | 11.8 x 7.4 x 6.6 | 15 480 | 10 | Bark, DarkStone, Interior, Iron, Planks, Plaster, Shingle, ShingleDark, Stone, Timber | 2 shapes | yes |
| `Village_House_Small` | 7.2 x 7.1 x 6.1 | 12 192 | 9 | DarkStone, Interior, Iron, Planks, Plaster, Shingle, ShingleDark, Stone, Timber | box 6.2 × 7.0 × 5.2 | yes |
| `Village_Palisade` | 4.2 x 4.1 x 0.5 | 1 112 | 4 | Bark, Planks, Rope, Timber | box 4.1 × 3.6 × 0.5 | yes |
| `Village_Palisade_Gate` | 12.7 x 8.2 x 2.8 | 5 016 | 9 | Bark, Ember, Gold, Iron, Planks, Rope, Shingle, ShingleDark, Timber | 6 shapes | yes |
| `Village_Roof` | 4.3 x 2.9 x 5.2 | 1 708 | 4 | Planks, Shingle, ShingleDark, Timber | none (walk-through) | yes |
| `Village_Sacks` | 0.7 x 0.9 x 1.0 | 784 | 2 | Cloth, Rope | cylinder r 0.45 h 0.9 | – |
| `Village_Shrine_Altar` | 3.3 x 2.2 x 1.6 | 1 712 | 8 | Ashlar, Banner, Bronze, Ember, Gold, Iron, Plaster, Stone | box 2.4 × 1.3 × 1.4 | – |
| `Village_Signpost` | 2.5 x 2.6 x 0.7 | 148 | 2 | Planks, Timber | cylinder r 0.2 h 2.6 | – |
| `Village_Smithy` | 7.7 x 7.3 x 5.6 | 10 332 | 14 | Bark, Char, Cloth, DarkStone, Ember, Interior, Iron, Planks, Rope, Rust, Shingle, ShingleDark, Stone, Timber | 10 shapes | yes |
| `Village_Stall` | 2.9 x 2.7 x 2.0 | 1 212 | 8 | Bronze, Cloth, DeadLeaf, Planks, Rust, Straw, StrawOld, Timber | box 2.7 × 1.0 × 1.2 | – |
| `Village_Tent` | 4.0 x 1.9 x 4.1 | 1 020 | 6 | Banner, Cloth, Interior, Iron, Rope, Timber | box 2.4 × 1.8 × 2.9 | – |
| `Village_Tent_Command` | 7.3 x 4.3 x 10.1 | 3 006 | 11 | Banner, Bronze, Cloth, Ember, Gold, Interior, Iron, Planks, Plaster, Rope, Timber | 2 shapes | yes |
| `Village_Wagon_Trader` | 3.3 x 2.6 x 5.5 | 6 680 | 12 | Banner, Bronze, Cloth, DeadLeaf, Interior, Iron, LanternGlass, Planks, Plaster, Rope, Rust, Timber | 2 shapes | yes |
| `Village_Wall` | 4.1 x 3.2 x 0.5 | 1 244 | 4 | DarkStone, Plaster, Stone, Timber | box 4.0 × 3.2 × 0.45 | yes |
| `Village_Wall_Burned` | 4.1 x 3.2 x 0.6 | 1 540 | 5 | Char, DarkStone, Interior, PlasterSoot, Stone | box 4.0 × 3.2 × 0.45 | yes |
| `Village_Wall_Door` | 4.0 x 3.2 x 0.9 | 1 640 | 5 | Iron, Planks, Plaster, Stone, Timber | box 4.0 × 3.2 × 0.45 | yes |
| `Village_Wall_Window` | 4.1 x 3.2 x 0.5 | 1 692 | 6 | DarkStone, Interior, Planks, Plaster, Stone, Timber | box 4.0 × 3.2 × 0.45 | yes |
| `Village_Watchtower` | 3.7 x 8.8 x 4.3 | 2 676 | 4 | Bark, Planks, StrawOld, Timber | box 3.0 × 4.6 × 3.0 | yes |
| `Village_Well` | 2.8 x 3.2 x 2.4 | 2 244 | 8 | DarkStone, Interior, Iron, Planks, Rope, Shingle, Stone, Timber | cylinder r 1.25 h 1.1 | – |
| `Village_Woodpile` | 3.0 x 1.6 x 2.0 | 1 824 | 4 | Bark, Iron, Planks, Timber | box 3.0 × 1.5 × 1.3 | – |
| `Fort_Banner` | 1.7 x 4.0 x 0.1 | 404 | 3 | Banner, Gold, Iron | none (walk-through) | – |
| `Fort_Gatehouse` | 14.8 x 12.0 x 5.8 | 2 468 | 7 | Ashlar, AshlarSoot, Banner, Gold, Interior, Iron, Stone | 2 shapes | yes |
| `Fort_Stairs` | 3.4 x 3.3 x 3.4 | 472 | 2 | Ashlar, Stone | box 3.4 × 3.3 × 3.4 | – |
| `Fort_Tower` | 7.8 x 14.0 x 7.8 | 1 414 | 5 | Ashlar, Banner, Interior, Stone, Timber | cylinder r 3.4 h 11.0 | yes |
| `Fort_Wall` | 8.0 x 6.1 x 3.9 | 488 | 4 | Ashlar, DarkStone, Interior, Stone | box 8.0 × 6.1 × 3.6 | yes |
| `Fort_Wall_Breach` | 8.0 x 6.4 x 5.7 | 7 784 | 4 | Ashlar, AshlarSoot, Interior, Stone | 2 shapes | yes |
| `Mine_Cart` | 1.3 x 1.6 x 1.8 | 1 918 | 5 | EmberCrystal, Interior, Iron, RockDark, Rust | box 1.3 × 1.5 × 1.8 | – |
| `Mine_Crystal` | 1.3 x 2.1 x 1.3 | 1 274 | 2 | EmberCrystal, RockDark | cylinder r 0.6 h 1.5 | – |
| `Mine_Entrance` | 13.8 x 7.7 x 5.6 | 3 892 | 8 | Interior, Iron, LanternGlass, Planks, Rock, Rust, Stone, Timber | 3 shapes | yes |
| `Mine_Lantern` | 0.3 x 2.5 x 0.8 | 312 | 3 | Iron, LanternGlass, Timber | cylinder r 0.15 h 2.5 | – |
| `Mine_Ore` | 2.4 x 0.9 x 1.8 | 1 294 | 5 | EmberCrystal, Iron, Planks, RockDark, Rust | cylinder r 0.9 h 0.8 | – |
| `Mine_Rails` | 1.5 x 0.2 x 4.0 | 588 | 3 | Iron, Planks, Rust | none (walk-through) | – |
| `Mine_Support` | 4.6 x 4.1 x 1.6 | 632 | 4 | Iron, Planks, Stone, Timber | 2 shapes | – |
| `Mine_Wall` | 5.8 x 5.5 x 2.7 | 3 184 | 2 | Ember, RockDark | box 4.4 × 5.0 × 1.6 | yes |
| `Nature_Cliff_A` | 10.7 x 8.3 x 5.9 | 8 216 | 3 | AshCap, Rock, RockDark | box 10.2 × 8.0 × 4.2 | yes |
| `Nature_Cliff_B` | 13.3 x 5.9 x 5.8 | 6 680 | 3 | AshCap, Rock, RockDark | box 12.2 × 6.0 × 4.2 | yes |
| `Nature_Log` | 3.3 x 1.1 x 0.9 | 124 | 3 | Char, Ember, Planks | box 3.2 × 0.6 × 0.6 | – |
| `Nature_Rock_Ash` | 3.3 x 1.7 x 1.8 | 2 248 | 2 | AshCap, Rock | cylinder r 1.2 h 1.5 | – |
| `Nature_Shrub_Dead` | 1.0 x 1.0 x 1.1 | 372 | 3 | Bark, Char, DeadLeaf | none (walk-through) | – |
| `Nature_Stump` | 1.8 x 0.9 x 1.8 | 200 | 2 | Char, Planks | cylinder r 0.5 h 0.8 | – |
| `Nature_Tree_Charred_A` | 3.0 x 6.0 x 3.4 | 6 180 | 2 | Char, Ember | cylinder r 0.45 h 4.0 | – |
| `Nature_Tree_Charred_B` | 4.1 x 5.8 x 5.6 | 6 812 | 2 | Char, Ember | cylinder r 0.45 h 4.0 | – |

**Total:** 55 pieces, 170 322 triangles at LOD 0 (one of each). The 12 hub pieces (chapel ruin, shrine altar, smithy, command tent, refugee tent, trader wagon, palisade gate, campfire, barrel, crate, sacks, grave) were added for VS-01c.

Contact sheets (rendered with the Ashmark light, §3; `tools/preview/kit_gallery.gd`):

![Village](img/ashmark_kit_village.png)
![Hub pieces (VS-01c)](img/ashmark_kit_hub.png)
![Fortress and mine](img/ashmark_kit_fort_mine.png)
![Nature](img/ashmark_kit_nature.png)
![Ground materials](img/ashmark_ground.png)

### 2.1 What the pieces are for

- **Hub pieces** (VS-01c, Ashfall Camp):
  - `Chapel_Ruin` is the burned chapel: a roofless nave entered through a lancet door, a ruined apse, buttresses, fallen charred rafters, pews and rubble.
  - `Shrine_Altar` is the shrine model: an altar with a gold ember crown, candles and a bowl of embers.
  - `Smithy` is an open forge shed with hearth, hood and chimney, bellows, anvil, trough, grindstone and tool rack.
  - `Tent_Command` is the captain's wall tent with a map table and a weapon rack; `Tent` is a refugee tent.
  - `Wagon_Trader` is the covered trading wagon with goods.
  - `Palisade_Gate` is the timber gate towers around ENV_Gate; its wings meet the palisade line at x = ±6.1.
  - `Campfire`, `Barrel`, `Crate`, `Sacks` and `Grave` are camp dressing.
- **Village** (hub Ashfall Camp, Hollowbrook and the burned farms in the Cinder Fields):
  - `House_Small`, `House_Long` and `House_Burned` are complete buildings with timber frame, stone plinth,
    shingle roof and chimney. Use them for skylines.
  - `Wall*`, `Gable`, `Roof` and `Chimney` are the 4 m modules for custom shapes. They snap on a 4 m grid,
    and walls are 0.45 m thick.
  - `Palisade` (4 m) and `Watchtower` build the hub perimeter.
  - `BellTower` is the hub landmark.
  - Carts, `Woodpile`, `Haystack`, `Stall`, `Well` and `Signpost` are street dressing.
- **Fortress** (Ramparts, Keep):
  - `Wall` is an 8 m battlement module with a walkway on top.
  - `Wall_Breach` is the same module broken open; the rubble gap in the middle is walkable.
  - `Tower` is a round tower.
  - `Gatehouse` has two towers; its 5 m passage is open.
  - `Stairs` is a 3.4 m flight up to a walkway.
  - `Banner` carries the Covenant ember crown.
- **Mine** (Ashen Mines):
  - `Wall` is a 5.8 m rock face with ember veins.
  - `Support` is a timber frame; only its two posts block.
  - `Rails` is a 4 m track module.
  - `Cart`, `Ore` and `Crystal` are dressing; the crystal glows.
  - `Lantern` stands 2.5 m.
  - `Entrance` is the portal frame into the mountain: an open 4 m wide mouth with a back wall.
- **Nature** (everywhere outdoors):
  - two cliffs (8 m and 6 m high) mark the area bounds;
  - two charred trees with ember cracks;
  - `Stump`, `Log`, `Shrub_Dead` and `Rock_Ash`.

### 2.2 Budgets

| Class | Triangles (LOD 0) | Pieces |
|---|---|---|
| Landmark / building / cliff | ≤ 20 000 | houses, bell tower, watchtower, gatehouse, tower, breach, mine entrance and wall, cliffs, trees, well, carts, ash rock; hub: chapel ruin, smithy, command tent, trader wagon, palisade gate |
| Prop / module | ≤ 3 000 | everything else |

These budgets supersede the generic `environment` row of ASSET_STANDARDS §1 (≤ 5 000 tris, ≤ 6 materials)
for kit pieces. A kit building replaces 10–20 primitive props, and the bake merges it per material. The
largest piece (`House_Long`, 15 480 triangles, 10 materials) is still one draw call per material per batch.
The bake generates 2–4 LODs per piece.

`test_ashmark_kit` enforces the budgets.

## 2a. The Bloodwood kit (FP-09b)

`blender/environment/build_bloodwood_kit.py` builds Region II's pieces (REGION_BLOODWOOD.md §8.1). It reuses
this kit's helpers, conventions and material library. Its new materials are `AM_*` library materials too, so
the post-import swap, the bake and `test_ashmark_kit` treat them like the Ashmark pieces. The test lists the
`ENV_Blood_*` and `ENV_Root_*` files with the others.

```bash
.tools/bvenv/bin/python blender/environment/build_bloodwood_kit.py [prefix ...]   # 22 pieces, about 7 s
.tools/bvenv/bin/python blender/environment/build_ground.py moss bloodsoil bog sap flesh
```

| Piece | Tris | Collider | Use |
|---|---|---|---|
| Blood_Tree_A / _B | 6.1k / 9.4k | cylinder r 0.45 / 0.55 | bloodwood trees: skin-modifier trunk, tufted weeping crown, thorns, sap streaks |
| Blood_Tree_Giant | 7.5k | cylinder r 2.6, fades | border tree, 24 m |
| Blood_Tree_Hollow | 5.8k | three boxes, front open | the Hollow Root's entrance (opening to +Z, 5 m) |
| Blood_Thicket | 3.5k | box 4.6 × 2.4 × 2.2 | thorn border |
| Blood_Thorn_Wall | 3.3k | box 6.2 × 4 × 1.2, fades | thorn gate (doors) |
| Blood_Roots | 0.4k | none | surface roots |
| Blood_Bloom | 2.5k | cylinder r 1.6 | the Bloodbloom pod (event) |
| Blood_Fungus_A / _B | 1.1k / 0.7k | none / cylinder | glowing fungi (put a FUNGUS light near some) |
| Blood_Reeds, Blood_Log, Blood_Stump, Blood_Rock_Moss | 0.3–2.2k | none / box / cylinder | bog and forest dressing |
| Blood_Boardwalk | 0.8k | none (walkable) | 4 m bog crossing, deck at 0.35 m |
| Blood_Lantern | 0.5k | cylinder r 0.35 | cleansing lantern (unlit; the switch adds flame and light) |
| Blood_Standing_Stone | 1.0k | box | the rooted wardens' stones |
| Root_Wall | 1.8k | box 4.4 × 5 × 1.6, fades | dungeon wall (like Mine_Wall) |
| Root_Pillar, Root_Arch | 0.7k / 0.6k | cylinder / two boxes | chamber columns, corridor arches (7 m span) |
| Root_Heart_Sac | 0.9k | cylinder r 0.85 | switch model "Burst the heart sac" |
| Root_Sphincter | 1.4k | two side boxes | the organic gate (door model) |

**New library materials (14):**
- BloodBark, BloodBarkPale, BloodLeaf;
- Moss, MossRock;
- Thorn, RootFlesh, FungusCap, BloomPetal, Reed;
- emissive: Sap, Vein, FungusGlow;
- LanternGlassCold.

**New ground ids (GroundKit):** `moss`, `bloodsoil`, `bog` (wet, roughness 0.35), `sap` (faint pulse), `flesh`
(Hollow Root floor, glowing veins) and `leaf_path`.

**The Bloodwood light** (`RegionComposition.BLOODWOOD`):
- a dimmer, higher red-tinted sun from the Ashmark side;
- green ambient light;
- denser green-grey fog.

`kit_gallery.gd` renders with it under `LIGHT=bloodwood`, on moss.

![Bloodwood kit under the Bloodwood light](img/bloodwood_kit.jpg)

## 2b. The Sunken Crown kit (FP-10b)

`blender/environment/build_sunken_kit.py` builds Region III's pieces (REGION_SUNKEN_CROWN.md §8.1) the same
way: Ashmark helpers and conventions, `AM_*` library materials, post-import swap, bake. `test_ashmark_kit`
lists the `ENV_Sunk_*` files with the others; `test_sunken_kit` checks the set and its passages.

```bash
.tools/bvenv/bin/python blender/environment/build_sunken_kit.py [prefix ...]   # 23 pieces, about 8 s
```

| Piece | Triangles | Collider (KitCatalog) | Notes |
|---|---|---|---|
| Sunk_Column / _Broken / _Fallen | 1.3k / 2.3k / 0.9k | cylinder r 0.9 (fades) / cylinder + fallen drum box / box 6 × 1.25 × 1.3 | drum columns with wave-crest capitals, coral and barnacle crust |
| Sunk_Arch | 0.9k | two pier boxes, passage open | 6 m clear span; east third fallen |
| Sunk_Wall, Sunk_Wall_Ruin | 1.2k / 1.3k | box 6 × 4.5 × 1.2 (fades) / two stub boxes, 1.8 m gap | rune frieze glows (RuneTide) |
| Sunk_Floor_Slab, Sunk_Stairs | 0.3k / 0.4k | none (walkable) / box 4.3 × 1.6 × 3 | stairs rise towards −Z |
| Sunk_Statue_King, Sunk_Statue_Fallen | 2.0k / 1.0k | box 2.4 × 6 × 2.4 (fades) / cylinder r 1.4 | mage-king; colossal toppled head |
| Sunk_Obelisk, Sunk_Brazier, Sunk_Pearl_Altar | 0.4k / 0.2k / 0.8k | box / cylinder / box | rune obelisk switch model; cold brazier (put a TIDE light near it); shrine |
| Sunk_Sluice | 0.6k | box 1.2 × 2.4 × 1 | sluice wheel switch model (stills a current) |
| Sunk_Vault_Door | 1.8k | two pier boxes (fades) | door model: the Door adds its own block across the 3.6 m opening |
| Sunk_Treasure, Sunk_Boat_Wreck | 0.6k / 0.9k | cylinder r 1.1 / box 7 × 2.4 × 1.6 | vault dressing; wreck on its side |
| Sunk_Kelp_A / _B, Sunk_Shells | 0.7k / 0.6k / 0.4k | none | walk-through dressing |
| Sunk_Coral_A, Sunk_Coral_Fan, Sunk_Rock_Barnacle | 1.4k / 0.5k / 1.3k | cylinders | sea-floor dressing |

**New library materials:** SunkStone, SunkSlab, SunkRock (512 px); SunkMarble, CoralRed, CoralBone, Kelp,
Barnacle, Verdigris, Shell, SunkWood (256 px); emissive Pearl and RuneTide (turquoise).

**The Sunken light** (`RegionComposition.SUNKEN`): a pale cold sun from the usual side, teal ambient,
thin sea-mist; `TIDE` is the rune and brazier light colour. `kit_gallery.gd` renders with it under
`LIGHT=sunken`, on stone.

![Sunken Crown kit under the Sunken light](img/sunken_kit.jpg)

## 2c. The Ember Waste kit (FP-11b)

`blender/environment/build_ember_kit.py` builds Region IV's pieces (REGION_EMBER_WASTE.md §8.1) the same
way: Ashmark helpers and conventions, `AM_*` library materials, post-import swap, bake. `test_ashmark_kit`
lists the `ENV_Waste_*` files with the others (prop budget 5k triangles for `Waste_`); `test_ember_kit`
checks the set, its materials, colliders, passages, ground ids and the light preset.

```bash
.tools/bvenv/bin/python blender/environment/build_ember_kit.py [prefix ...]   # 23 pieces
```

| Piece | Triangles | Collider (KitCatalog) | Notes |
|---|---|---|---|
| Waste_Dune | 0.7k | none (walkable) | low dune with ripple ridges, falls to zero at the rim |
| Waste_Rock_Spire, Waste_Basalt_Columns, Waste_Obsidian_Shards | 3.4k / 0.8k / 1.1k | cylinder r 1.3 (fades) / cylinder r 1.4 / cylinder r 1.0 | stacked sandstone slabs; hex columns; black glass |
| Waste_Temple_Wall, Waste_Temple_Wall_Ruin | 0.8k / 0.5k | box 6 × 4.2 × 1.2 (fades) / stub boxes with a walkable gap | sun-glyph frieze glows (SunGlyph) |
| Waste_Temple_Column / _Fallen | 1.1k / 0.7k | cylinder r 0.8 (fades) / box 6 × 1 × 1.2 | fluted, gold band |
| Waste_Gate_Arch, Waste_Temple_Stairs | 1.0k / 0.5k | two pylon boxes, passage open / box 5.4 × 1.6 × 3 | the Sun Gate; broad steps |
| Waste_Sun_Pillar | 1.2k | box 1.6 × 5.4 × 1.6 | marble obelisk with a glowing sun wheel |
| Waste_Brass_Wreck, Waste_Gear_Giant, Waste_Gears_Scatter | 3.1k / 1.1k / 2.8k | box / box / none | brass machine hull; standing gear; walk-through scatter |
| Waste_Pipes, Waste_Valve | 1.2k / 1.0k | box / box 1.2 × 2.2 × 1 | the valve is the forge-valve switch model (FP-11c) |
| Waste_Forge_Anvil, Waste_Forge_Furnace | 0.5k / 1.2k | box / cylinder r 1.3 | furnace mouth glows (Lava): put a FORGEFIRE light near it |
| Waste_Lava_Channel, Waste_Lava_Pool, Waste_Heat_Vent | 2.5k / 2.4k / 2.0k | none | put a `burn` / `heat_vent` hazard on top |
| Waste_Wyrm_Ribs, Waste_Wyrm_Skull | 1.5k / 1.1k | none (walk under) / cylinder r 1.4 | sand-wyrm bones |

**New library materials:** Sandstone, SandRock, Basalt, Sand, Obsidian, BrassWorn, SootIron, SunBone,
SunCloth, SunMarble; emissive Lava (red-orange), LavaCool (dark cooled skins) and SunGlyph (gold).

**Ground** (`build_ground.py` + `GroundKit`): `dune_sand`, `waste_ash`, `basalt`, `lava_crust` (emissive,
pulsing), `sun_flagstone`.

**The Ember light** (`RegionComposition.WASTE`): a low red-gold sun, brown haze, warm ambient;
`FORGEFIRE` is the furnace and lava light colour. (Named so because some area scripts already define
`EMBER` and `FORGE` constants.) `kit_gallery.gd` renders with it under `LIGHT=ember`, on dune sand.

![Ember Waste kit under the Ember light](img/ember_kit.jpg)

## 2d. The City of Echoes kit (FP-12b)

`blender/environment/build_echo_kit.py` builds Region V's pieces (REGION_CITY_OF_ECHOES.md §8.1) the same
way: Ashmark helpers and conventions, `AM_*` library materials, post-import swap, bake. `test_ashmark_kit`
lists the `ENV_Echo_*` files with the others (prop budget 5k triangles for `Echo_`); `test_echo_kit`
checks the set, its materials, colliders, passages, ground ids and the light preset.

```bash
.tools/bvenv/bin/python blender/environment/build_echo_kit.py [prefix ...]   # 21 pieces
```

| Piece | Triangles | Collider (KitCatalog) | Notes |
|---|---|---|---|
| Echo_Facade, Echo_Facade_Ruin | 4.0k / 1.6k | box 6.2 × 8.6 × 1.2 (fades) / standing bay + stub, a 2.2 m breach open (fades) | townhouse front, 2 storeys, door with fanlight, balcony, dentil cornice |
| Echo_Colonnade, Echo_Column_Broken | 3.3k / 1.1k | one box per column, the bays open (fades) / cylinder r 0.65 | fluted columns with scroll capitals under an entablature |
| Echo_Arch, Echo_Stairs, Echo_Balustrade | 5.0k / 2.2k / 1.3k | pier boxes, 4.4 m passage open / box 5.8 × 1.6 × 3 / box 4.4 × 1.2 × 0.5 | the Archive Gate model with a stopped clock; steps with lamp newels |
| Echo_Bridge | 4.2k | the two parapets only (deck walkable) | 9 m along Godot Z, 4.4 m wide, lamps on two piers |
| Echo_Clock_Tower, Echo_Clock_Gears | 2.8k / 2.3k | box 3.2 × 12 × 3.2 (fades) / box | four lit dials stopped at the same minute; the gears are the clock switch model (FP-12c) |
| Echo_Archive_Shelf, Echo_Lectern | 2.6k / 0.5k | box 3.4 × 4.3 × 0.9 (fades) / cylinder r 0.45 | leather and vellum volumes, ladder; open book and violet candle |
| Echo_Statue, Echo_Statue_Fallen | 0.8k / 1.2k | box / cylinder r 1.0 | the faceless hooded Recorder; toppled on its back |
| Echo_Street_Lamp | 0.5k | cylinder r 0.3 | caged lantern (Lamp): put a LAMPLIGHT light near it |
| Echo_Mirror, Echo_Mirror_Shards | 0.6k / 0.3k | box / none | the mirror switch model (FP-12c), cracked glass; walk-through shards |
| Echo_Memory_Crystal, Echo_Fountain | 1.1k / 2.0k | cylinder r 0.9 / cylinder r 2.4 | violet crystals (Memory); the dry fountain is the hub shrine (FP-12c) |
| Echo_Rubble, Echo_Time_Rift | 1.3k / 1.2k | none | the rift is the dressing under a `time_slow` hazard (stones and pages hang in the air) |

**New library materials:** EchoMarble (512 px), EchoMarbleDark, EchoSlate, EchoBronze, EchoIron, EchoPaper,
EchoLeather, EchoWood, EchoMirror (faintly self-lit: the gl_compatibility renderer has no probes to reflect);
emissive EchoMemory (violet), EchoLamp (cool white) and EchoDial (warm ivory).

**Ground** (`build_ground.py` + `GroundKit`): `echo_cobble` (granite setts), `echo_marble` (veined slabs with
slate corners), `echo_dust` (grey dust with lost pages), `echo_flagstone` (the cobble in cool grey).

**The Echoes light** (`RegionComposition.ECHOES`): a low blue-white dusk sun, violet-grey ambient, thin grey
haze; `MEMORY` is the crystal, echo and stilled-time light colour, `LAMPLIGHT` the street lamps'.
`kit_gallery.gd` renders with it under `LIGHT=echoes`, on the setts.

![City of Echoes kit under the Echoes light](img/echo_kit.jpg)

## 2e. The Rift kit (FP-13b)

`blender/environment/build_rift_kit.py` builds Region VI's pieces (REGION_THE_RIFT.md §8.1) the same way:
Ashmark helpers and conventions, `AM_*` library materials, post-import swap, bake. `test_ashmark_kit` lists
the `ENV_Rift_*` files with the others (prop budget 5k triangles for `Rift_`); `test_rift_kit` checks the
set, its materials, colliders, passages, ground ids and the light preset.

```bash
.tools/bvenv/bin/python blender/environment/build_rift_kit.py [prefix ...]   # 21 pieces
```

| Piece | Triangles | Collider (KitCatalog) | Notes |
|---|---|---|---|
| Rift_Island_Large, Rift_Island_Small | 4.8k / 1.0k | cylinder r 1.2 under the root (fades) / none | domed displaced rock cap on a twisted root, hanging crystals, chains to the ground; a small drifting shard |
| Rift_Rock, Rift_Wall, Rift_Debris | 2.0k / 3.9k / 1.2k | cylinder r 1.3 / box 6 × 5 × 1.8 (fades) / none | void rock with lit fissures; a broken cliff face; floating shards |
| Rift_Crystal_Cluster, Rift_Crystal_Spire | 0.5k / 0.4k | cylinder r 0.9 / r 0.85 | magenta and blue faceted crystal (RiftCrystal, RiftCrystalBlue) |
| Rift_Obelisk, Rift_Spire_Alien, Rift_Tendrils | 1.5k / 1.3k / 1.2k | box 2.2 × 4.2 × 2.2 / cylinder r 1.1 (fades) / cylinder r 0.9 | rune-cut obelisk with a floating cap; a twisted spire with glowing veins; tendrils from a crack |
| Rift_Bridge, Rift_Bridge_Broken | 5.0k / 2.1k | the two parapets only (deck walkable) / parapets + a box over the 2.4 m gap | 9 m along Godot Z, 3.2 m deck between the parapets |
| Rift_Arch_Impossible, Rift_Stairs | 1.9k / 0.9k | pier boxes at ±2.8, passage open / box 3.2 × 1.5 × 3 | the arch twists through itself, keystone floating; stairs that end in the air |
| Rift_Platform_Fractured, Rift_Gravity_Well | 1.0k / 2.3k | none | dressing under `crumble` and `gravity_well` hazards |
| Rift_Portal | 1.8k | frame boxes at ±2.0, ring open | obsidian and bronze ring, swirling void membrane (RiftVoid); the Rift Gate model (FP-13c) |
| Rift_Anchor, Rift_Beacon | 3.9k / 0.5k | cylinder r 0.7 / r 0.45 | the Wayfinders' iron anchor (switch, FP-13c); an open cage burning blue (hub shrine) |
| Rift_Orrery, Rift_Column_Ruin | 2.4k / 1.3k | cylinder r 1.4 / r 0.6 | brass rings round a crystal sun (the Bound Orbit); a broken column with a lathe capital |

**New library materials:** RiftRock and RiftRockDark (512 px), RiftStone (512 px plaster-cut), RiftObsidian,
RiftIron, RiftBronze, RiftTendril; emissive RiftCrystal (magenta), RiftCrystalBlue, RiftVoid and RiftRune.

**Ground** (`build_ground.py` + `GroundKit`, each with an emission map): `rift_rock` (void-rock plates, some
seams lit magenta), `rift_crystal` (rock with crystal clumps), `rift_abyss` (a dark star-field for the void
beyond the islands; vivid up close, keep it out of the play space), `rift_flagstone` (the cobble in cold
blue-grey).

**The Rift light** (`RegionComposition.RIFT`): a cold blue-white starlight, deep blue ambient, near-black
background, thin violet fog; `VOIDLIGHT` (magenta) is the crystal, well and rune light colour, `RIFTBLUE` the
anchors' and beacons'. `kit_gallery.gd` renders with it under `LIGHT=rift`, on `rift_rock`.

![Rift kit under the Rift light](img/rift_kit.jpg)

## 2f. The Heart kit (FP-14b)

`blender/environment/build_heart_kit.py` builds Region VII's pieces (REGION_HEART_BENEATH.md §8.1) the same
way: Ashmark helpers and conventions, `AM_*` library materials, post-import swap, bake. `test_ashmark_kit`
lists the `ENV_Heart_*` files with the others (prop budget 5k triangles for `Heart_`); `test_heart_kit` checks
the set, its materials, colliders, passages, ground ids and the light preset.

```bash
.tools/bvenv/bin/python blender/environment/build_heart_kit.py [prefix ...]   # 20 pieces
```

| Piece | Triangles | Collider (KitCatalog) | Notes |
|---|---|---|---|
| Heart_Rock, Heart_Wall | 2.3k / 4.9k | cylinder r 1.3 / box 6 × 5 × 1.8 (fades) | primeval boulder with vein cracks; strata cliff with a vein seam and a fossil rib |
| Heart_Chamber_Wall | 2.2k | box 6 × 6 × 1.8 (fades) | sinew ridges over stone, glowing veins in the furrows, curves in at both ends (ring it round `Heart_Core`) |
| Heart_Rib, Heart_Ribcage | 1.7k / 1.7k | root box at Godot x −2.5 only / four foot boxes at (±2.55, ±1.3), path open | a 6.6 m arch out of the ash; a 4.4 m-wide rib passage with a spine on top |
| Heart_Spine, Heart_Skull, Heart_Fossil_Shell | 1.0k / 1.3k / 0.9k | box 7 × 1.4 × 1.4 / cranium + snout boxes (fades) / box 3.2 × 3 × 1.4 | 7 m along X; snout faces +Z; the shell stands on its edge across X |
| Heart_Vein_Pillar, Heart_Ember_Crystal, Heart_Pod | 1.3k / 0.4k / 1.3k | cylinder r 0.95 / r 0.9 / r 1.0 | spiralling veins; ember and blood-red crystal; sinew pods |
| Heart_Vein_Root, Heart_Ash_Mound, Heart_Inversion | 1.6k / 0.4k / 2.2k | none | dressing under `heart_vein` hazards; ash heap; dressing under `inversion` hazards (the stones repeat upside down 3.6 m up) |
| Heart_Vein_Clamp | 0.9k | box 2.8 × 2.4 × 1.2 | the Hearthbound gilt clamp with a screw wheel (clamp switch, FP-14c) |
| Heart_Obelisk, Heart_Altar | 0.5k / 1.1k | box 2 × 4.6 × 1.4 / cylinder r 1.3 | standing stone with the glowing sigil; the vigil altar (hub shrine; put a `HEARTGLOW` light over its bowl) |
| Heart_Gate, Heart_Stairs | 0.9k / 0.8k | pier boxes at ±2.45, passage open / box 3.2 × 1.5 × 3 | two ribs into a pointed arch, two-sided sinew membrane (the Heart Gate, FP-14c); stairs rising along +Z |
| Heart_Core | 4.6k | cylinder r 2.2 h 5.6 (fades) | the god's heart, the final arena's centrepiece |

**New library materials:** HeartStone, HeartStoneDark and HeartBone (512 px), HeartAsh, HeartBasalt,
HeartSinew, HeartGilt (metal); emissive HeartEmber (orange), HeartCore (blood-red) and HeartPale (pale gold).

**Ground** (`build_ground.py` + `GroundKit`): `heart_ashvein` (dark stone plates, ash drifts, a few runs of
glowing veins; emission map, slow pulse), `heart_fossil` (fossil strata with bones and shells pressed flat),
`heart_flagstone` (the cobble in warm ash-brown).

**The Heart light** (`RegionComposition.HEARTDEEP`): no sky, a dim ember key light, warm ambient off the ash,
near-black background, thin red-brown fog; `HEARTGLOW` (ember-red) is the vein, ember and heart light colour,
`FOLDLIGHT` (pale gold) the inversions' and the gilt's. `kit_gallery.gd` renders with it under `LIGHT=heart`,
on `heart_ashvein`.

![Heart kit under the Heart light](img/heart_kit.jpg)

## 3. Lighting: the Ashmark look

The default AreaBase sun (rotation −52°, 35°, 0) shines from almost the camera direction (camera pitch −55°,
yaw 45°). That lights every wall head-on, so the masonry looks flat and white. The kit is designed and
reviewed under the **Ashmark light**, which every Ashmark area uses:

| Setting | Value |
|---|---|
| Sun rotation | (−38°, −50°, 0): low, from the left of the camera, long shadows across the play space |
| Sun colour / energy | (1.0, 0.8, 0.62) / 1.0 |
| Ambient colour / energy | (0.36, 0.33, 0.38) / 0.5 |
| Fog colour / density | (0.16, 0.12, 0.1) / 0.012 |
| Background | (0.05, 0.04, 0.035) |

An `AreaLayout` sets the sun with its `sun_rotation` export (default the old −52°, 35°, 0, so existing
areas are unchanged). The other values belong to the area's environment.

`kit_gallery.gd` renders with `LIGHT=ashmark` (default) or `LIGHT=default`:

```bash
GALLERY=Village_,Fort_ OUT=/tmp/gal xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . -s res://tools/preview/kit_gallery.gd
GALLERY=ground  ...   # ground patches, overview + close-ups at game camera distance
GALLERY=calib   ...   # calibration: ground shader vs StandardMaterial3D under the same light
```

## 4. Placing pieces

- **In code:** `AreaBase.kit_prop("Village_House_Small", pos, rot_y, scl)` loads
  `ENV_Village_House_Small.glb` and adds the catalogued collider and fade, then the StaticBatcher batches it.
- **In a layout scene** (AREA_LAYOUT.md): add a `LayoutProp` with `env_name = "Village_House_Small"` and
  `collider = AUTO`. AUTO reads the catalog, and the catalog's occluder flag decides the fade. You can still
  override the collider: `BOX` with `box_size` and `box_offset`, `CYLINDER`, or `NONE`.
- Colliders are simple boxes and cylinders, never mesh colliders; a shape may turn about Y (`"ry"`, the chapel apse). Compound colliders (`"shapes": [...]`, each
  with an `"at"` centre) keep openings walkable: the gatehouse passage, the breach gap, the space between the
  mine-support posts and the mine mouth. Rotation and scale apply to the whole compound
  (`AreaBase._prop_shape`).
- The colliders are part of the navigation bake when they are placed before the nav bake, as layout props
  are. Props from a populate pass are not (TECH_DEBT A-09).

## 5. Adding or changing a piece

1. Add a function with `@piece("Set_Name")` in `build_ashmark_kit.py`. Build it from the helpers:
   - `box`, `beam`, `log`, `rock`, `rock_slab`, `stone_course`, `frame_wall`, `roof`, `house`, `rampart`,
     `arch_blocks`, `cliff`, `charred_tree`, …;
   - materials only from `mats()`.
   Keep the pivot on the ground and the front facing +Y in Blender (+Z in Godot).
2. Run the script for that piece, then import and bake (§1).
3. Add the piece to `KitCatalog.PIECES` with a collider measured from its bounds and an occluder flag.
   Big pieces go into `BIG` in `test_ashmark_kit.gd`.
4. Render it with `kit_gallery.gd` under the Ashmark light and compare it with its neighbours in the contact
   sheet (scale, value, wear).
5. `tools/run_tests.sh`: `test_ashmark_kit` checks:
   - catalog ↔ disk;
   - library-only materials;
   - the budget;
   - no extracted textures;
   - the post-import script;
   - the bake;
   - the collider behaviour of the key pieces.

A new material is added in `mats()`. The library then gains its `.tres` and textures on the next run, and
the test requires at least 28 library materials, with normal maps on all textured ones.
