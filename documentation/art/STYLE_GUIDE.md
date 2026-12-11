# ASHEN COVENANT – UI AND ICON STYLE GUIDE (VS-05)

Binding for every UI element, icon and item image in the game. It extends the world's material
language (asset_pipeline/KIT_REFERENCE.md, the Ashmark kit) to the interface, so the screen and the
world look like one place. Everything here is the project's own: no frame, icon, emblem or font is
taken from another game.

| Part | Section | Made by |
|---|---|---|
| Palette, damage accents, rarity | §2–§3 | `tools/art/palette.py` (single source) → `assets/ui/palette.json` → `UIPalette` |
| Materials | §4 | Blender icon library (`blender/icons/icon_materials.py`) |
| Frames and chrome | §5 | `tools/art/build_ui_chrome.py` → `assets/ui/chrome/`, theme `assets/ui/theme/ashen_theme.tres` |
| Item icons | §6.1 | `blender/icons/render_item_icons.py` → `assets/ui/icons/items/` |
| Skill, support, status icons | §6.2 | generated masters + `tools/art/frame_icons.py` → `assets/ui/icons/{skills,supports,statuses}/` |
| Typography | §7 | `assets/ui/fonts/` (OFL), `assets/ui/fonts/*.tres` |

## 1. The look in one sentence

**A reliquary forged in a burned land:** surfaces are soot-black leather and blackened iron plates, frames
are tarnished bronze with chamfered corners, ember light marks what matters right now, and the crimson of the
Covenant banner is the one colour that says "this is ours".

Three pillars, in priority order:

1. **Readable first.** The player reads a number, a rarity or a cooldown in a quarter second. Contrast and
   silhouette beat ornament. Ornament lives on corners and edges, never behind text.
2. **Made objects, not flat screens.** Every frame looks cast, riveted or stitched; every icon is lit like an
   object on a table. Light always comes from the top left.
3. **Ember is attention.** Warm orange light is spent only on focus, the active state and things the player
   must act on. A screen where everything glows has nothing that matters.

## 2. Palette

![Palette](img/style_palette.png)

The single source is `tools/art/palette.py`; `python3 tools/art/palette.py` writes `assets/ui/palette.json`, and
the Godot constants in `scripts/ui/ui_palette.gd` must match it (checked by `tests/unit/test_ui_art.gd`).

| Role | Swatches | Share of a screen |
|---|---|---|
| Surfaces | `soot_900` tooltip body, `soot_800` panel body, `soot_700` slot floor, `soot_600` hover | ~70 % |
| Structure, secondary text | `ash_500` separators, `ash_400` disabled, `ash_300` dim text | ~15 % |
| Frames | `bronze_700` shadow side, `bronze_500` frame, `bronze_300` lit edge, `gold_200` titles | ~10 % |
| Text | `bone_200` body, `bone_100` numbers and emphasis | as needed |
| Attention | `ember_500` focus, active, `ember_300` glow core | ≤ 3 % |
| Identity | `crimson_500` / `crimson_700` banner cloth, life, title flourishes | ≤ 2 % |
| Patina | `verdigris_500` worn bronze in icons and chrome noise | accents only |

Rules:
- **No pure black, no pure white.** The darkest value is `soot_900`, the brightest text `bone_100`. Pure white
  is reserved for the brightest specular pixels inside icons.
- **Warm neutrals only.** Greys lean brown (ash), never blue. Cool colours appear only as damage accents
  (cold, lightning), the mana resource and magic rarity.
- **Value before hue.** A screen must still read in greyscale: text ≥ 7:1 against its surface (`bone_200` on
  `soot_800` is 12.8:1), dim text ≥ 4.5:1 (`ash_300` on `soot_800` is 5.1:1).
- **Gameplay colours are contracts.** Rarity colours (ItemInstance.RARITY_COLORS), damage colours
  (TooltipText.TYPE_COLORS, VFX) and resource colours are not restyled per screen.

## 3. Damage types, rarity and resources

**One accent per damage type.** An icon, a tooltip word or a VFX that belongs to a damage type carries exactly
that type's accent and no other saturated hue. Everything else in the image stays in the ash / bronze / bone
range, so five icons side by side sort themselves by colour.

| Type | Accent | Motif language in icons |
|---|---|---|
| Physical | `#d8cfc0` bone-iron | steel edges, impact cracks, dust; the only "colourless" type, so it relies on value contrast |
| Fire | `#ff8a4a` ember | embers, licking flame, glowing cracks; dark smoke silhouette around the light |
| Cold | `#7fc8ff` frost | faceted ice, rime crystals, breath mist; hard angular shapes |
| Lightning | `#ffe066` storm | forked branching lines, sparks, charged metal; thin bright strokes on dark |
| Chaos | `#c07aff` void | smoke curling into itself, rot, eyes in darkness; soft edges, inverted light |

**Rarity** is shown by the frame, never by recolouring the icon: item slot rim and the tooltip title take the
rarity colour, the icon keeps its materials. Legendary and Mythic add an inner ember glow to the slot.

**Resources:** life `crimson`-red `#b3141b`, mana `#2a4fd6`, experience `#bf9940` (dull gold), class resource
(Combat Focus) `#f28c26`.

**Support families** (rune-stone sigils and support icons): amplify gold, morph verdigris-teal, element takes
the damage type it adds, trigger blood red, echo pale blue, sacrifice crimson.

## 4. Materials

Icons and chrome use the same materials as the world (KIT_REFERENCE §1.2), seen closer:

| Material | Where | Look |
|---|---|---|
| **Tarnished bronze** | frames, guards, buckles, artifact metal | `bronze_500` base, `bronze_300` on raised edges (edge wear), `verdigris_500` in cavities, satin roughness 0.45 |
| **Blackened iron** | plate armour, blades' flats, rivets | near-black blue-grey, bright bevelled edges, fine scratches, roughness 0.35–0.55 |
| **Bright steel** | cutting edges only | a 1–2 px bright line along the edge so the blade reads at 48 px |
| **Soot leather** | panel bodies, grips, boots, belts | dark umber, pebbled grain, stitched seams, edges darker |
| **Charred wood** | staves, bows, hafts | dark grain, char cracks near the ends |
| **Ash-bleached bone** | wands, focus, amulets, reliquaries | warm off-white `bone_200`, never pure white, cavities brown |
| **Ember glass / crystal** | gems, flasks' liquid, shards | emissive core in the item's accent, dark rim; the only glowing material |
| **Covenant cloth** | robes, sashes, banner tabs | `crimson_500` wool, dull, roughness 0.9 |

## 5. Frames and chrome

![UI chrome](img/style_chrome.png)

All chrome is 9-slice textures generated by script (`tools/art/build_ui_chrome.py`) from the palette, so a palette
change regenerates the whole UI. One shape language:

- **Chamfered corners (45°), never rounded.** Rounded corners read as modern apps; cut corners read as cast
  metal plates.
- **Bronze frame, soot body.** A 2–3 px tarnished bronze frame, lit edge top-left (`bronze_300`), shadow edge
  bottom-right (`bronze_700`). The body is soot with a faint leather grain and a darker vignette towards the edges.
- **Corner brackets** on panels: small cast L-brackets with one rivet; the panel title sits on a crimson-backed
  header plate on the top edge for the big windows.
- **Slots are recessed:** a darker floor (`soot_900`) with an inner shadow at the top, a 1 px `ash_500` rim.
  Hover lifts the rim to `bronze_300`; a held item that fits turns it `gold_200`; rarity tints the rim.
- **Buttons are plates:** raised (light top edge), hover adds an ember rim light, pressed inverts the bevel,
  disabled drops to `ash_400` with no bevel.
- **Gamepad / keyboard focus is an ember ring:** 2 px `ember_500` outline with a soft outer glow, visible on
  every focusable element. Focus never relies on colour of the fill alone.
- **Bars** (experience, class resource, boss life) sit in a bronze cartouche with capped ends; fills are flat
  colour with a bright top line and a darker bottom third, so they read as liquid in a tube.
- **Tooltips** are the darkest surface (`soot_900`, 97 % opaque) with a thin bronze frame; item tooltips carry a
  rarity-coloured rule under the title and the item's icon at the top left.

Sizes: panel frame margin 14 px, slot rim 1 px plus 3 px inner shadow, button frame 6 px, tooltip 10 px padding,
separator 1 px `ash_500` with a bronze diamond in the middle.

## 6. Icons

### 6.1 Item icons (rendered from 3D)

![Item icons](img/item_icons_sheet.png)

Every item base is rendered in Blender from a procedural model (`blender/icons/`), so icons match the in-world
item and cost no credits.

- **Canvas = inventory footprint.** 128 px per grid cell: a 1×1 ring is 128×128, a 2×2 helmet 256×256, a 1×4
  staff 128×512, a 2×3 bow 256×384. The image fills the item's grid rectangle exactly, so tall weapons are not
  shrunk into squares. Transparent background (RGBA PNG).
- **Camera:** orthographic, 20° above the horizon, object turned 30° (a 3/4 view). Long items stand upright
  (blade or head up) and lean 8–12° so the silhouette is not a plain bar.
- **Light rig (fixed for every icon):** warm key light top left (45° up, 35° left of the camera), cool rim light
  from behind right (the brightest edge on the right silhouette), dim fill from the lower right, dark warm
  environment. Exposure fixed; no per-icon tweaks except emission strength.
- **Framing:** the object's bounding box fills the canvas minus a 6 % margin on the long side; centred on the
  bounding box. A 2 px soft dark outline (`soot_900`, 70 %) separates the silhouette from any background.
- **Silhouette first.** At 48 px, in black on white, the item class must still be recognisable (sword vs axe
  vs mace, cap vs helm). Details that do not survive 48 px are cut, not painted smaller.
- **Materials from §4**, accent colour only where the item has a damage or magic identity (gems, flask
  liquid, ember cores). Unique (Legendary) items get one distinctive shape and an ember or accent glow.
- **No text, no numbers, no background plates.** Stack counts and rarity are drawn by the UI.

### 6.2 Skill, support and status icons (2D, generated + framed)

![Skill, support and status icons](img/ability_icons_sheet.png)

- **One style for the whole set:** a single bold motif painted in tarnished bronze and ash under a hard
  top-left light, with exactly one glowing accent colour, on a flat grey ground that the framing script keys
  out. Made with Meshy: one style master (`text_to_image`, fixed prompt), every other icon an
  `image_to_image` edit of that master with the same style sentence and a new subject line. Prompts:
  `tools/art/ability_icon_prompts.py`; the 256 px sources: `assets/ui/icons/_source/` (not imported, `.gdignore`).
- **Grading** (`tools/art/frame_icons.py`): neutral pixels are pulled towards warm ash/bronze, saturated pixels
  keep their hue and are nudged to the accent of the skill's damage type / support family; an S-curve and a
  mid-tone lift keep the motif readable on the 56 px bar.
- **Frames by kind** (128 px, mipmapped):
  - skills: chamfered bronze plate, backdrop glow in the damage colour;
  - supports: deeper cut corners and an inner line in the family colour (element supports: their damage colour);
  - statuses: round medallion, crimson rim for debuffs, verdigris rim for buffs.
- **One accent per damage type** (§3): a fire skill may only glow ember; a physical skill uses bone-white light.
- **Readable at 48 px** (skill bar 56 px, tooltips 40–44 px, status medallions 32 px): one motif, centred,
  filling ~84 % of the plate.
- **No holes:** an id without a source gets a scripted emblem (`tools/art/sdf.py` motif) in the same frame, so
  new data never shows a letter. Re-run `frame_icons.py` after adding a source.

### 6.3 State treatments (drawn by the UI, never baked)

| State | Treatment |
|---|---|
| Cooldown | dark sweep (65 %) clockwise from 12 o'clock + seconds in `bone_100` |
| Not enough mana | blue wash `mana` 35 % over the icon |
| Requirement not met (items) | crimson wash 25 % + red requirement line in the tooltip |
| Disabled | icon desaturated 80 %, darkened 40 % |
| Missing icon | the old letter glyph on the class colour (fallback, logged in tests) |

## 7. Typography

![Typography](img/style_typography.png)

| Use | Font | Size (1600×900) | Colour |
|---|---|---|---|
| Screen titles | Grenze, weight 650 | 40–48 | `gold_200` |
| Panel titles | Grenze 650 | 22–24 | `gold_200` |
| Section heads | Grenze 650 | 18–20 | `gold_200` |
| Item names (tooltips, labels) | Grenze 650 | 20–22 | rarity colour |
| Body, rows, buttons | Alegreya Sans Medium | 15–17 (min 13) | `bone_200` |
| Numbers | Alegreya Sans Medium, lining figures | same as row | `bone_100` |
| Hints, secondary | Alegreya Sans Medium | 13–14 | `ash_300` |
| Emphasis | Alegreya Sans Bold | as row | as row |
| Flavour text | Alegreya Sans Medium Italic | 15 | `#b08a50` (aged gold) |
| Symbols, box drawing | Noto Sans Symbols 2 / Noto Sans Mono (subsets) | fallback only | – |

- **Why these fonts.** Grenze is a hybrid of a roman and a blackletter: it reads like a chiselled inscription
  without the illegibility of real blackletter, and it is not the "default fantasy" display face. Alegreya Sans
  is a humanist sans with calligraphic stress: warm at small sizes, wide language coverage (Latin extended,
  Greek, Cyrillic, Vietnamese, 1 235 glyphs). All four families are under the SIL Open Font License 1.1, with
  their licence files in `assets/ui/fonts/licenses/`.
- **B-08 fixed:** the fallback chain (display → body → symbols → box drawing) is set on the font resources, so
  ♥ ♦ ✔ ◆ ✕ ★ ▲ and box-drawing lines draw in the web build, which has no system fallback.
- Text always has a 4 px `soot_900` outline when it sits on the 3D world (HUD labels, loot labels), none inside
  panels.
- Sentence case everywhere except screen titles; no all-caps body text.

## 8. Originality

- Shapes come from the project's own world: the **ember crown** of the Covenant banner (KIT_REFERENCE), the
  tarnished bronze of the shrine, the charred wood of the Ashmark. No frame, rune or icon is traced from another
  game; the generated icon prompts never name a game, studio or artist.
- Item names, icon motifs and the support sigils are original; sigils are drawn by a seeded script, not taken
  from real-world occult symbols.

## 9. Pipelines and commands

```bash
python3 tools/art/palette.py                    # palette.json from the single source
python3 tools/art/style_sheets.py               # palette + typography sheets (this document)
.tools/bvenv/bin/python blender/icons/render_item_icons.py [base_id ...]   # item icons (all when no ids)
python3 tools/art/contact_sheet.py              # item / ability icon sheets for this document
python3 tools/art/build_ui_chrome.py sheet      # 9-slice chrome textures + chrome.json margins + style_chrome.png
python3 tools/art/frame_icons.py                # grade + frame skill/support/status icons (scripted fallback for new ids)
OUT=/tmp/ui TAG=after xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . res://tools/preview/ui_gallery.tscn   # UI screenshots
```

Godot side:
- `scripts/ui/ui_palette.gd` (`UIPalette`) mirrors the palette; `UIKit.GOLD/TEXT/DIM/EDGE` point at it.
- `scripts/ui/ui_theme.gd` (`UITheme`) builds the Theme in code from the chrome and fonts and installs it once
  (Tooltips autoload): merged into the engine default theme, so Controls under CanvasLayers inherit it too, and
  set as `ThemeDB.fallback_font`. No `.tres` to keep in sync and no `project.godot` change. `UITheme.box(piece)`
  gives a 9-slice StyleBoxTexture for custom `_draw()` code, `UITheme.font(role)` the body/bold/italic/display
  fonts with their fallback chain. In rich text, `[b]` is the display face (titles), `[i]` the body italic.
- `scripts/ui/icon_library.gd` (`IconLibrary`) resolves and draws icons (§6, UI_AND_MENUS.md §9).

Before / after (1600×900, same save and camera):

![Inventory](img/before_after_inventory.jpg)
![Item tooltip](img/before_after_tooltip.jpg)
![Character](img/before_after_character.jpg)
![Trader](img/before_after_vendor.jpg)
![HUD](img/before_after_hud.jpg)
![Settings, gamepad focus](img/before_after_settings.jpg)
![Passive tree (after; the old gallery shot had no tree)](img/after_passives.jpg)

Adding content:
- **New item base:** run the item renderer with its id. Its `item_class` picks a model family; give it a
  bespoke variant in `blender/icons/item_models.py` when the default does not fit. `test_ui_art` fails until the
  icon exists.
- **New skill, support or status:** run `tools/art/frame_icons.py`. It frames a generated source image from
  `assets/ui/icons/_source/` when there is one, and otherwise draws a scripted emblem in the same frame, so the
  set never has holes. Generate a source image later (§6.2) and run it again.
