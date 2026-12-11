"""Interactive world objects (VS-01s) -> assets/environment/ENV_*.glb.

Each model has its moving part as a separate, named object whose origin is the pivot. The game
animates that node, so these models are never batched (see StaticBatcher, Interactable, Door):

    ENV_Lever       Handle   rotates about X (pulled: leans the other way)
    ENV_Bell        Bell     swings about X from its yoke
    ENV_Beacon      Fire     hidden until the beacon is lit
    ENV_Waypoint    Runes    hidden until the waypoint is discovered
    ENV_Gate        DoorL, DoorR   swing about Z at the jambs (wooden fortress gate)
    ENV_Gate_Iron   DoorL, DoorR   same frame with iron grille leaves (mine gate)
    ENV_Sigil       Sigil    a quest item that floats and spins where it lies

Pivot on the ground, +Y in Blender is the back side (Godot -Z). Run:
    .tools/bvenv/bin/python blender/environment/build_interactives.py
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import da_core as dc  # noqa: E402

M = dc.material
OUT = os.path.join(ROOT, "assets", "environment")


def mats():
    return dict(
        stone=M("Stone", (0.32, 0.31, 0.29), "stone", roughness=0.85, seed=201),
        dark=M("DarkStone", (0.15, 0.14, 0.14), "stone", roughness=0.9, seed=203),
        wood=M("Planks", (0.3, 0.19, 0.1), "wood", roughness=0.75, seed=205),
        iron=M("Iron", (0.3, 0.3, 0.32), "metal", metallic=0.9, roughness=0.5, seed=206),
        bronze=M("Bronze", (0.42, 0.28, 0.13), "metal", metallic=0.9, roughness=0.42, seed=213),
        rope=M("Rope", (0.42, 0.34, 0.22), "cloth", roughness=0.95, seed=214),
        ember=M("Ember", (1.0, 0.45, 0.1), "plain", emission=(1.0, 0.4, 0.08), emission_strength=6.0,
                textured=False),
        rune=M("RuneGlow", (0.35, 0.65, 1.0), "plain", emission=(0.3, 0.6, 1.0), emission_strength=5.0,
               textured=False),
    )


def export(name, objs):
    dc.export_glb(os.path.join(OUT, name + ".glb"), selection=objs)
    for o in objs:
        bpy.data.objects.remove(o)


def pivot_part(name, parts, pivot):
    """Joins `parts` into one object called `name` whose origin sits at `pivot` (world space)."""
    o = dc.join(parts, name)
    p = Vector(pivot)
    o.data.transform(Matrix.Translation(-p))
    o.location = p
    return o


def lever(mm):
    base = [dc.box("LeverBase", (0.9, 0.6, 0.5), (0, 0, 0.25), mm["stone"], bevel=0.05),
            dc.box("LeverPlate", (0.62, 0.34, 0.05), (0, 0, 0.52), mm["iron"], bevel=0.01)]
    for x in (-0.13, 0.13):
        base.append(dc.box("LeverCheek", (0.05, 0.26, 0.24), (x, 0, 0.64), mm["iron"], bevel=0.01))
    for x in (-0.36, 0.36):
        for y in (-0.22, 0.22):
            base.append(dc.sphere("Rivet", 0.03, (x * 0.8, y, 0.55), mm["iron"], segs=8, rings=5))
    pv = (0, 0, 0.66)
    handle = [dc.tube("Rod", [(0, 0, 0.66), (0, 0, 1.38)], [0.035, 0.03], mm["iron"], sides=8),
              dc.tube("Axle", [(-0.16, 0, 0.66), (0.16, 0, 0.66)], [0.045, 0.045], mm["iron"], sides=10),
              dc.tube("Grip", [(0, 0, 1.12), (0, 0, 1.4)], [0.06, 0.055], mm["wood"], sides=10),
              dc.sphere("Pommel", 0.07, (0, 0, 1.45), mm["iron"], segs=10, rings=6),
              dc.box("Counterweight", (0.16, 0.16, 0.14), (0, 0, 0.52), mm["iron"], bevel=0.02)]
    return base + [pivot_part("Handle", handle, pv)]


def bell(mm):
    frame = [dc.box("BellPlinth", (2.2, 1.4, 0.3), (0, 0, 0.15), mm["stone"], bevel=0.04)]
    for x in (-0.9, 0.9):
        frame.append(dc.box("BellPost", (0.24, 0.24, 3.0), (x, 0, 1.8), mm["wood"], bevel=0.02))
        frame.append(dc.tube("Brace", [(x, 0, 2.5), (x * 0.45, 0, 3.15)], [0.06, 0.06], mm["wood"], sides=6))
        frame.append(dc.box("PostFoot", (0.4, 0.4, 0.2), (x, 0, 0.4), mm["stone"], bevel=0.03))
    frame.append(dc.box("CrossBeam", (2.3, 0.28, 0.28), (0, 0, 3.3), mm["wood"], bevel=0.02))
    for side in (-1, 1):
        frame.append(dc.box("Roof", (2.6, 0.9, 0.08), (0, side * 0.36, 3.72), mm["wood"],
                            rot=(side * 0.55, 0, 0)))
    pv = (0, 0, 3.14)
    prof = [(0.0, 3.1), (0.12, 3.1), (0.2, 3.02), (0.24, 2.85), (0.27, 2.65), (0.33, 2.5),
            (0.42, 2.4), (0.44, 2.36), (0.4, 2.36)]
    body = [dc.lathe("BellBody", prof, mm["bronze"], segments=20),
            dc.box("Yoke", (0.5, 0.16, 0.12), (0, 0, 3.12), mm["wood"], bevel=0.02),
            dc.tube("Clapper", [(0, 0, 3.0), (0, 0, 2.5)], [0.025, 0.02], mm["iron"], sides=6),
            dc.sphere("ClapperBall", 0.07, (0, 0, 2.47), mm["iron"], segs=8, rings=6),
            dc.lathe("BellLip", [(0.44, 2.43), (0.46, 2.4), (0.44, 2.37)], mm["bronze"], segments=20),
            dc.tube("BellRope", [(0.22, 0, 3.0), (0.36, 0.05, 2.0), (0.4, 0.08, 1.1)], [0.018, 0.018, 0.018],
                    mm["rope"], sides=6)]
    return frame + [pivot_part("Bell", body, pv)]


def beacon(mm):
    col = [dc.lathe("BeaconColumn", [(0.75, 0.0), (0.72, 0.3), (0.58, 0.4), (0.5, 1.9), (0.62, 2.05),
                                    (0.62, 2.2), (0.0, 2.2)], mm["stone"], segments=16),
           dc.lathe("BeaconBase", [(0.95, 0.0), (0.95, 0.25), (0.75, 0.3), (0.0, 0.3)], mm["dark"], segments=16),
           dc.lathe("Basket", [(0.12, 2.2), (0.55, 2.3), (0.68, 2.45), (0.62, 2.45), (0.12, 2.28)], mm["iron"],
                    segments=16)]
    for k in range(8):
        a = k * math.pi / 4
        x, y = math.cos(a), math.sin(a)
        col.append(dc.tube("Cage", [(x * 0.62, y * 0.62, 2.4), (x * 0.72, y * 0.72, 2.95)], [0.025, 0.02],
                           mm["iron"], sides=6))
    col.append(dc.lathe("CageRing", [(0.7, 2.9), (0.74, 2.93), (0.7, 2.96)], mm["iron"], segments=16))
    for k in range(4):
        a = k * math.pi / 4
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.45
        col.append(dc.tube("Log", [Vector((0, 0, 2.5)) - d, Vector((0, 0, 2.5)) + d], [0.07, 0.07],
                           mm["wood"], sides=7))
    fire = [dc.sphere("Coals", 0.42, (0, 0, 2.52), mm["ember"], scale=(1, 1, 0.35), segs=12, rings=6)]
    # flame tongues of different heights and leans; the game adds particles and a light on top
    for k, (r, h, lean) in enumerate([(0.0, 0.75, 0.0), (0.22, 0.5, 0.25), (0.24, 0.42, 0.3), (0.2, 0.55, 0.2),
                                      (0.26, 0.35, 0.35), (0.12, 0.62, 0.12)]):
        a = k * 2.1
        fire.append(dc.cone("Tongue", 0.13 if k else 0.18, 0.0, h,
                            (math.cos(a) * r, math.sin(a) * r, 2.6 + h * 0.5), mm["ember"], segs=7,
                            rot=(math.sin(a) * lean, -math.cos(a) * lean, a)))
    return col + [pivot_part("Fire", fire, (0, 0, 2.5))]


def waypoint(mm):
    dais = [dc.lathe("Dais", [(1.9, 0.0), (1.9, 0.18), (1.75, 0.25), (1.3, 0.25), (1.25, 0.38), (0.0, 0.38)],
                     mm["stone"], segments=24),
            dc.box("Obelisk", (0.55, 0.55, 2.3), (0, 0, 1.53), mm["dark"], bevel=0.04, taper=(0.65, 0.65)),
            dc.cone("ObeliskCap", 0.27, 0.0, 0.45, (0, 0, 2.9), mm["dark"], segs=4, rot=(0, 0, math.pi / 4))]
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.4
        dais.append(dc.box("Standing", (0.32, 0.22, 0.9), (math.cos(a) * 1.55, math.sin(a) * 1.55, 0.6),
                           mm["stone"], bevel=0.04, rot=(0.06, -0.05, a)))
    runes = []
    for face in range(4):
        a = face * math.pi / 2
        n = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-n.y, n.x, 0))
        for i, (h, w) in enumerate([(0.9, 0.18), (1.3, 0.12), (1.7, 0.2), (2.05, 0.1)]):
            r = 0.255 - 0.05 * (h - 0.6) / 1.6  # follows the taper
            c = n * (r + 0.005) + Vector((0, 0, h)) + t * (0.04 if i % 2 else -0.04)
            runes.append(dc.box("Rune", (w if abs(n.y) > 0.5 else 0.02, 0.02 if abs(n.y) > 0.5 else w, 0.07),
                                tuple(c), mm["rune"]))
    for k in range(12):
        a = k * math.pi / 6
        runes.append(dc.box("RuneStud", (0.12, 0.05, 0.02), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.26),
                            mm["rune"], rot=(0, 0, a + math.pi / 2)))
    return dais + [pivot_part("Runes", runes, (0, 0, 0))]


def gate_frame(mm, prefix):
    f = []
    for x in (-2.55, 2.55):
        f.append(dc.box(prefix + "Jamb", (1.0, 1.2, 5.1), (x, 0, 2.55), mm["stone"], bevel=0.05))
        f.append(dc.box(prefix + "JambCap", (1.2, 1.4, 0.25), (x, 0, 5.2), mm["dark"], bevel=0.04))
        f.append(dc.box(prefix + "JambFoot", (1.2, 1.4, 0.4), (x, 0, 0.2), mm["dark"], bevel=0.04))
    f.append(dc.box(prefix + "Lintel", (6.2, 1.3, 1.0), (0, 0, 4.3), mm["stone"], bevel=0.05))
    f.append(dc.box(prefix + "Crown", (2.0, 1.36, 0.6), (0, 0, 5.0), mm["dark"], bevel=0.05, taper=(0.6, 1.0)))
    f.append(dc.box(prefix + "Sill", (4.2, 0.5, 0.06), (0, 0, 0.03), mm["dark"]))
    return f


def gate_leaf(mm, side, iron):
    """One 2 m leaf, hinge at x = side * 2.0, closed across the opening."""
    hx = side * 2.0
    cx = side * 1.0
    p = []
    if iron:
        for k in range(5):
            x = hx - side * (0.2 + k * 0.4)
            p.append(dc.tube("Bar", [(x, 0, 0.05), (x, 0, 3.55)], [0.035, 0.035], mm["iron"], sides=6))
            p.append(dc.cone("Spike", 0.06, 0.0, 0.18, (x, 0, 3.64), mm["iron"], segs=6))
        for z in (0.35, 1.8, 3.3):
            p.append(dc.box("Rail", (1.95, 0.08, 0.1), (cx, 0, z), mm["iron"], bevel=0.01))
        p.append(dc.tube("Brace", [(hx, 0, 0.35), (hx - side * 1.9, 0, 3.3)], [0.03, 0.03], mm["iron"], sides=6))
    else:
        for k in range(5):
            x = hx - side * (0.2 + k * 0.4)
            p.append(dc.box("Plank", (0.39, 0.14, 3.5), (x, 0, 1.8), mm["wood"], bevel=0.015))
        for z in (0.5, 1.8, 3.1):
            p.append(dc.box("Band", (1.98, 0.18, 0.12), (cx, 0, z), mm["iron"], bevel=0.01))
            for k in range(4):
                p.append(dc.sphere("Stud", 0.035, (hx - side * (0.3 + k * 0.45), -0.1, z), mm["iron"],
                                   segs=6, rings=4))
        p.append(dc.box("Ring", (0.04, 0.2, 0.22), (hx - side * 1.75, -0.12, 1.6), mm["iron"]))
    return pivot_part("DoorL" if side < 0 else "DoorR", p, (hx, 0, 0))


def sigil(mm):
    parts = [dc.lathe("SigilDisc", [(0.0, -0.03), (0.3, -0.03), (0.34, 0.0), (0.3, 0.03), (0.0, 0.03)],
                      mm["bronze"], segments=24, center=(0, 0, 0)),
             dc.lathe("SigilInlay", [(0.18, 0.031), (0.24, 0.031), (0.24, 0.036), (0.18, 0.036)], mm["ember"],
                      segments=24),
             dc.sphere("SigilGem", 0.07, (0, 0, 0.04), mm["ember"], scale=(1, 1, 0.6), segs=10, rings=6)]
    for k in range(6):
        a = k * math.pi / 3
        parts.append(dc.cone("SigilRay", 0.05, 0.0, 0.14, (math.cos(a) * 0.4, math.sin(a) * 0.4, 0), mm["bronze"],
                             segs=6, rot=(0, math.pi / 2, a)))
    s = pivot_part("Sigil", parts, (0, 0, 0))
    s.rotation_euler = (math.pi / 2, 0, 0)  # stands upright, faces the camera side
    return [s]


def build():
    dc.reset_scene()
    mm = mats()
    export("ENV_Lever", lever(mm))
    export("ENV_Bell", bell(mm))
    export("ENV_Beacon", beacon(mm))
    export("ENV_Waypoint", waypoint(mm))
    export("ENV_Gate", gate_frame(mm, "Gate") + [gate_leaf(mm, -1, False), gate_leaf(mm, 1, False)])
    export("ENV_Gate_Iron", gate_frame(mm, "GateI") + [gate_leaf(mm, -1, True), gate_leaf(mm, 1, True)])
    export("ENV_Sigil", sigil(mm))


if __name__ == "__main__":
    build()
