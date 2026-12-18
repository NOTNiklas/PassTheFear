# Ground attack telegraphs (QA-03)

Every enemy, elite and boss attack that hits an area warns the player with a ground telegraph first.
The telegraph is drawn by one shader on one quad; the gameplay part (timing, hit test) is unchanged
from the old mesh telegraph, so no balance or AI timing moved.

| Piece | Path |
|---|---|
| Node and public API | `scripts/combat/telegraph.gd` (`class_name Telegraph`) |
| Shader | `shaders/fx/telegraph.gdshader` |
| Review stills | `tools/preview/telegraph_gallery.gd` (+ `.tscn`) |
| Tests | `tests/unit/test_telegraph.gd` |

## 1. Public API

```gdscript
var t := Telegraph.spawn(parent, position, forward, shape, duration_seconds, {
    "radius": 3.0, "damage_type": def.damage_type, "target_group": "player_team"})
t.resolved.connect(func(targets: Array): ...)   # fires once, after `duration`, with every target inside
t.cancel()                                       # attacker stunned/killed: quick fade, never resolves
```

| Shape | Parameters | Sweep (how the fill grows) |
|---|---|---|
| `circle` | `radius` | centre → rim |
| `ring` | `radius`, `inner_radius` (default radius / 2; the hole is safe) | inner edge → outer edge |
| `cone` | `radius`, `degrees` (apex at the spawn point, opening along `forward`) | apex → arc |
| `line` (alias `rect`) | `length`, `width` (starts at the spawn point, runs along `forward`) | start → far end |

Other parameters: `damage_type` (`physical`, `fire`, `cold`, `lightning`, `chaos`), `ally` (the player's
minions: dim green), `target_group`, and the legacy `color` (used only when no `damage_type` is given).
`progress()` returns 0..1. `contains(point, pad)` and `targets_inside()` are the hit test (cone keeps its
8° grace). `Telegraph.color_for(type)` gives the palette colour.

## 2. Look

Layers, bottom to top (all in the shader, all anti-aliased with `fwidth`, so edges stay clean at any
zoom and in GL Compatibility):

1. **Contrast stroke** – a thin dark band just outside the edge. Makes the rim pop on bright ground
   (Cinder Fields ash, Ramparts stone).
2. **Outer glow** – soft falloff, cut to zero before the quad border (no visible box).
3. **Under-fill** – a dark tint of the colour over the whole area: the danger zone reads even at 0 %.
4. **Idle ripple** (FX high only) – faint bands drifting outwards; on lines they are chevrons pointing
   the way the attack travels.
5. **Sweep fill** – grows from the origin to the edge with the windup; its opacity also rises.
6. **Leading front** – a bright band at the fill's edge, so the remaining time reads at a glance.
7. **Rim** – the bright, near-white edge. It pulses, and the pulse quickens towards impact (5 → 17 rad/s).
8. **Impact flash** – when the hit lands: the area flashes in its colour, the rim goes white, the quad
   swells 5 % and fades over ~0.3 s.

### Palette (hazard-tuned, one hue per damage type)

| Type | Colour | Note |
|---|---|---|
| physical | `#F2331F` blood red | the default |
| fire | `#FF801A` ember orange | clearly warmer/yellower than physical |
| cold | `#5CC2FF` ice blue | |
| lightning | `#FFE64D` pale yellow | |
| chaos | `#BD5CFF` violet | |
| ally | `#61F28F` green, 60 % strength | player minions' attacks |

The UI's damage colours (`assets/ui/palette.json`) are softer; telegraphs are more saturated because
they must read as danger on every ground set. Boss attacks use the boss's damage type (the boss accent
colour is no longer used for telegraphs). Elite death explosions use `death_explosion_type`.

### FX quality (`Settings` → Effects quality → `Vfx.quality`)

| Tier | Differences |
|---|---|
| 2 (high) | everything above |
| 1 (medium) | no idle ripple |
| 0 (low) | no ripple, glow or pulse, no spawn fade or swell, shorter flash |

The tier is read when the telegraph spawns (`detail` uniform).

## 3. Rendering notes

- Unshaded, `blend_mix`, `depth_draw_never`, `render_priority = 1` (above ground decals), no shadows, no
  fog. Lifted 6 cm over the ground.
- One `ShaderMaterial` per telegraph (uniforms change every frame); the shader compiles once, during the
  boot splash warm-up (`BootSplash._build_warmup`, see `documentation/production/LAUNCH.md`).
- The quad is the shape's bounds plus 0.4 m (`MARGIN`), so the fill rate cost is small even for boss
  lines.

## 4. Review

```bash
AREA=fields OUT=/tmp/tg xvfb-run -a -s "-screen 0 1600x900x24" \
  .tools/godot --rendering-driver opengl3 --path . res://tools/preview/telegraph_gallery.tscn
```

Writes `telegraphs_<area>.png` (staggered progress), `_late.png` (near impact) and `_flash.png`. Check
on one bright set (`fields`) and one dark set (`mines`, `glade`).
