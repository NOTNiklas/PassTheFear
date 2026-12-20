"""City of Echoes region kit (FP-12b) -> assets/environment/ENV_Echo_<Piece>.glb (static, pivot on the ground).

Region V, the City of Echoes (documentation/gameplay/REGION_CITY_OF_ECHOES.md §8.1): Ostravel, an abandoned
marble metropolis of the Recorders. Pale dressed marble with dark veined trim, slate, verdigris bronze, black
iron lamps, the Archive's books and shelves, clockwork, broken mirrors and violet memory crystals.

    Echo    a townhouse facade and its ruin, a colonnade, a broken column, a street arch (the Archive Gate),
            grand stairs, a balustrade, a bridge span, a clock tower, a clockwork of gears (switch model),
            an archive shelf, a lectern, a faceless Recorder statue and its fallen head, a street lamp, a
            standing mirror (switch model) and its shards, a memory-crystal cluster, a dry fountain (shrine),
            rubble, and a stilled-time ring (ground dressing)

It reuses the Ashmark kit's helpers, conventions and shared material library (build_ashmark_kit.py,
KIT_REFERENCE.md): metres, pivot on the ground at the piece centre, the front faces -Y in Blender (+Z in
Godot). New materials are "AM_*" library materials too, so the kit post-import script swaps them for the
library .tres. Nothing here is copied from another game: the shapes, the clock medallion, the hooded
Recorder and the materials are the project's own. Run:
    .tools/bvenv/bin/python blender/environment/build_echo_kit.py [name-prefix ...]
then import and bake (KIT_REFERENCE.md §1).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402,F401
import bmesh  # noqa: E402  (after bpy: the bpy module provides it)
import numpy as np  # noqa: E402
from mathutils import Matrix  # noqa: E402

import build_ashmark_kit as ak  # noqa: E402  (also installs the one-segment kit bevel on dc.box)
import da_core as dc  # noqa: E402

M = dc.material
rock, rock_slab, export, arch_blocks, prism = ak.rock, ak.rock_slab, ak.export, ak.arch_blocks, ak.prism
plaster_panels = ak.plaster_panels
PIECES: dict = {}


def piece(name):
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def ec_mats():
    """The City of Echoes materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        marble=M("AM_EchoMarble", (0.34, 0.335, 0.35), "ashlar", roughness=0.55, seed=901),
        marble_dark=M("AM_EchoMarbleDark", (0.105, 0.1, 0.125), "plaster", roughness=0.45, seed=902),
        slate=M("AM_EchoSlate", (0.085, 0.09, 0.105), "stone", roughness=0.85, seed=903),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        bronze=M("AM_EchoBronze", (0.28, 0.34, 0.27), "metal", metallic=0.7, roughness=0.45, seed=904),
        iron=M("AM_EchoIron", (0.05, 0.05, 0.06), "metal", metallic=0.75, roughness=0.55, seed=905),
        paper=M("AM_EchoPaper", (0.38, 0.35, 0.29), "plaster", roughness=0.95, seed=906),
        leather=M("AM_EchoLeather", (0.17, 0.065, 0.06), "leather", roughness=0.75, seed=907),
        wood=M("AM_EchoWood", (0.075, 0.045, 0.035), "wood", roughness=0.7, seed=908),
        mirror=M("AM_EchoMirror", (0.42, 0.45, 0.55), "plain", metallic=0.55, roughness=0.12, emission=(0.3, 0.32, 0.45),
                 emission_strength=0.7, textured=False),  # faintly self-lit: reads as silvered glass without probes,
        memory=M("AM_EchoMemory", (0.42, 0.3, 1.0), "plain", roughness=0.2, emission=(0.5, 0.36, 1.0),
                 emission_strength=6.0, textured=False),
        lamp=M("AM_EchoLamp", (0.8, 0.85, 1.0), "plain", emission=(0.75, 0.82, 1.0), emission_strength=6.0,
               textured=False),
        dial=M("AM_EchoDial", (0.7, 0.68, 0.58), "plain", roughness=0.4, emission=(0.85, 0.8, 0.62),
               emission_strength=2.5, textured=False),
    )


# ============================================================================= helpers
def orient(parts, m4):
    for o in parts:
        o.data.transform(m4)
    return parts


def uv(o, s):
    dc.box_uv(o, s)
    return o


def half_disc(name, m, r, center, depth=0.1, segs=10):
    """A vertical half disc (an arch head or a fanlight) facing -Y, its flat edge at center's z."""
    cx, cy, cz = center
    pts = [(cx + math.cos(math.pi * k / segs) * r, cz + math.sin(math.pi * k / segs) * r) for k in range(segs + 1)]
    return prism(name, pts, cy - depth / 2, cy + depth / 2, m, uv=1.0)


def column(name, mm, height, r, seed, capital=True, flutes=12, m=None):
    """A fluted marble column on a square plinth and torus base, with entasis; an Ionic-style capital
    (scrolled volutes under a square abacus) when `capital`. Base at z = 0, returns parts."""
    m = m or mm["marble"]
    parts = [dc.box(name + "Plinth", (r * 2.9, r * 2.9, 0.32), (0, 0, 0.16), mm["marble_dark"], bevel=0.03),
             dc.lathe(name + "Base", [(r * 1.32, 0.32), (r * 1.36, 0.4), (r * 1.25, 0.5), (r * 1.12, 0.56),
                                      (r * 1.18, 0.64), (r * 1.02, 0.7)], m, segments=20)]
    top = height - (0.72 if capital else 0.0)
    prof = []
    rings = 6
    for k in range(rings + 1):
        t = k / rings
        prof.append((r * (1.0 - 0.12 * t * t + 0.03 * math.sin(math.pi * t)), 0.7 + (top - 0.7) * t))
    shaft = dc.lathe(name + "Shaft", prof, m, segments=flutes * 2, cap_top=not capital)
    for v in shaft.data.vertices:  # flutes: every other ring vertex pulled in
        a = math.atan2(v.co.y, v.co.x)
        k = round(a / (math.pi / flutes))
        if k % 2:
            v.co.x *= 0.9
            v.co.y *= 0.9
    uv(shaft, 0.9)
    parts.append(shaft)
    if capital:
        parts.append(dc.lathe(name + "Neck", [(r * 0.9, top), (r * 0.98, top + 0.06), (r * 0.95, top + 0.12),
                                               (r * 1.1, top + 0.3), (r * 1.25, top + 0.42)], m, segments=20))
        for s in (-1, 1):  # volutes: a scroll roll on each side, seen as spirals from front and back
            parts.append(dc.cone(name + "Volute", r * 0.34, r * 0.34, r * 1.9, (s * r * 1.02, 0, top + 0.3), m, segs=10,
                                 rot=(math.pi / 2, 0, 0)))
            parts.append(dc.cone(name + "VoluteEye", r * 0.12, r * 0.12, r * 2.0, (s * r * 1.02, 0, top + 0.3),
                                 mm["marble_dark"], segs=6, rot=(math.pi / 2, 0, 0)))
        parts.append(dc.box(name + "Echinus", (r * 2.2, r * 1.8, 0.16), (0, 0, top + 0.45), m, bevel=0.03))
        parts.append(dc.box(name + "Abacus", (r * 2.6, r * 2.6, 0.22), (0, 0, top + 0.62), mm["marble_dark"], bevel=0.03))
    return parts


def baluster(name, m, x, y, z, h=0.75, r=0.1):
    """One turned baluster (vase profile), standing at (x, y, z)."""
    p = [(r * 0.9, 0.0), (r * 0.9, 0.08), (r * 0.55, 0.13), (r * 1.15, h * 0.42), (r * 0.5, h * 0.78),
         (r * 0.75, h * 0.86), (r * 0.8, h)]
    return dc.lathe(name, p, m, segments=6, center=(x, y, z), cap_top=True)


def balustrade(name, mm, x0, x1, y, z, h=1.0, n=None, along_y=False):
    """A marble balustrade from x0 to x1 (along X at y, or along Y at x = y when along_y): plinth, turned
    balusters, a rail, square posts at the ends."""
    ln = x1 - x0
    n = n or max(3, int(ln / 0.34))
    parts = [dc.box(name + "Plinth", (ln, 0.34, 0.16), ((x0 + x1) / 2, y, z + 0.08), mm["marble"], bevel=0.02),
             dc.box(name + "Rail", (ln + 0.04, 0.38, 0.14), ((x0 + x1) / 2, y, z + h - 0.07), mm["marble"], bevel=0.025)]
    for k in range(n):
        x = x0 + 0.22 + (ln - 0.44) * k / max(1, n - 1)
        parts.append(baluster(name + "Bal", mm["marble"], x, y, z + 0.16, h - 0.3, 0.09))
    for x in (x0, x1):
        parts.append(dc.box(name + "Post", (0.34, 0.42, h + 0.12), (x, y, z + (h + 0.12) / 2), mm["marble"], bevel=0.03))
        parts.append(dc.box(name + "PostCap", (0.42, 0.5, 0.08), (x, y, z + h + 0.16), mm["marble_dark"], bevel=0.02))
    if along_y:  # built along X at y, then turned so the run lies along Y at x = y
        orient(parts, Matrix.Translation((y, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z") @ Matrix.Translation((0, -y, 0)))
    return parts


def window(name, mm, x, z0, z1, w, y, pediment=False, arched=False):
    """A window opening's dressing on a wall whose front face is at y: dark interior, a marble surround, a
    projecting sill, mullion and transom in iron, and a triangular pediment or a keystone arch head."""
    parts = [dc.box(name + "Glass", (w, 0.06, z1 - z0), (x, y + 0.35, (z0 + z1) / 2), mm["void"])]
    parts.append(dc.box(name + "Mull", (0.05, 0.05, z1 - z0), (x, y + 0.3, (z0 + z1) / 2), mm["iron"]))
    parts.append(dc.box(name + "Trans", (w, 0.05, 0.05), (x, y + 0.3, z0 + (z1 - z0) * 0.68), mm["iron"]))
    for s in (-1, 1):
        parts.append(dc.box(name + "Jamb", (0.14, 0.12, z1 - z0 + 0.14), (x + s * (w / 2 + 0.07), y - 0.04, (z0 + z1) / 2),
                            mm["marble_dark"], bevel=0.015))
    parts.append(dc.box(name + "Sill", (w + 0.5, 0.26, 0.1), (x, y - 0.1, z0 - 0.05), mm["marble_dark"], bevel=0.02))
    for s in (-0.35, 0.35):  # sill brackets
        parts.append(dc.box(name + "Bracket", (0.12, 0.16, 0.2), (x + s * w, y - 0.08, z0 - 0.2), mm["marble"]))
    if pediment:
        parts.append(dc.box(name + "Lintel", (w + 0.42, 0.2, 0.14), (x, y - 0.07, z1 + 0.1), mm["marble_dark"], bevel=0.015))
        p = prism(name + "Pediment", [(x - w / 2 - 0.25, z1 + 0.17), (x + w / 2 + 0.25, z1 + 0.17), (x, z1 + 0.62)],
                  y - 0.18, y + 0.02, mm["marble"])
        parts.append(p)
    elif arched:
        parts.append(dc.box(name + "Head", (w + 0.32, 0.16, 0.24), (x, y - 0.06, z1 + 0.12), mm["marble_dark"], bevel=0.015))
        parts.append(dc.box(name + "Key", (0.2, 0.2, 0.36), (x, y - 0.1, z1 + 0.2), mm["marble"], bevel=0.02, taper=(1.3, 1.0)))
    else:
        parts.append(dc.box(name + "Lintel", (w + 0.3, 0.16, 0.16), (x, y - 0.06, z1 + 0.08), mm["marble_dark"], bevel=0.015))
    return parts


def dentils(name, m, x0, x1, z, y, size=0.11, gap=0.09):
    parts = []
    x = x0
    while x < x1 - size:
        parts.append(dc.box(name, (size, 0.12, size * 1.2), (x + size / 2, y, z), m))
        x += size + gap
    return parts


def dial(name, mm, r, center, hours=(10, 2)):
    """A clock face facing -Y at `center`: glowing dial glass, an iron bezel, twelve hour marks and two
    bronze hands stopped at `hours` (hour hand, minute hand in twelfths)."""
    cx, cy, cz = center
    rot = (math.pi / 2, 0, 0)
    parts = [dc.cone(name + "Dial", r, r, 0.04, (cx, cy, cz), mm["dial"], segs=20, rot=rot),
             dc.lathe(name + "Bezel", [(r, -0.05), (r + 0.1, -0.05), (r + 0.12, 0.05), (r, 0.06)], mm["iron"], segments=20)]
    parts[-1].data.transform(Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for k in range(12):
        a = 2 * math.pi * k / 12
        ln = 0.18 if k % 3 == 0 else 0.1
        parts.append(dc.box(name + "Mark", (0.035, 0.02, ln), (cx + math.sin(a) * (r - 0.06 - ln / 2), cy - 0.03,
                                                                cz + math.cos(a) * (r - 0.06 - ln / 2)), mm["iron"],
                            rot=(0, a, 0)))
    for k, (hh, ln, w) in enumerate(((hours[0], r * 0.5, 0.06), (hours[1], r * 0.78, 0.04))):
        a = 2 * math.pi * hh / 12
        parts.append(dc.box(name + "Hand", (w, 0.025, ln), (cx + math.sin(a) * ln / 2, cy - 0.05 - 0.02 * k,
                                                             cz + math.cos(a) * ln / 2), mm["bronze"], rot=(0, a, 0)))
    parts.append(dc.cone(name + "Boss", 0.06, 0.06, 0.06, (cx, cy - 0.08, cz), mm["bronze"], segs=8, rot=rot))
    return parts


def gear(name, m, r, teeth, thick, hole=0.25, tooth=0.14, spokes=0, hub=None):
    """A gear wheel in the XY plane (axis Z, centred on z = 0) – the Ember kit's gear, here in bronze."""
    n = teeth * 4
    outer, inner = [], []
    rim_in = r - tooth - max(0.1, r * 0.16) if spokes else hole
    for i in range(n):
        a = 2 * math.pi * i / n
        rr = r if (i % 4) in (1, 2) else r - tooth
        outer.append((math.cos(a) * rr, math.sin(a) * rr))
        inner.append((math.cos(a) * rim_in, math.sin(a) * rim_in))
    bm = bmesh.new()
    ob = [bm.verts.new((x, y, -thick / 2)) for x, y in outer]
    ot = [bm.verts.new((x, y, thick / 2)) for x, y in outer]
    ib = [bm.verts.new((x, y, -thick / 2)) for x, y in inner]
    it = [bm.verts.new((x, y, thick / 2)) for x, y in inner]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ob[i], ob[j], ot[j], ot[i]))
        bm.faces.new((it[i], it[j], ib[j], ib[i]))
        bm.faces.new((ot[i], ot[j], it[j], it[i]))
        bm.faces.new((ib[i], ib[j], ob[j], ob[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    parts = [uv(dc.mesh_object(name, bm, m), 1.0)]
    if spokes:
        hr = hole + 0.1 if hub is None else hub
        for k in range(spokes):
            a = 2 * math.pi * k / spokes
            ln = rim_in - hr + 0.05
            parts.append(dc.box(name + "Spoke", (ln, max(0.07, r * 0.1), thick * 0.7),
                                (math.cos(a) * (hr + ln / 2), math.sin(a) * (hr + ln / 2), 0), m, rot=(0, 0, a)))
        parts.append(dc.lathe(name + "Hub", [(hole, -thick * 0.6), (hr, -thick * 0.6), (hr, thick * 0.6), (hole, thick * 0.6)],
                              m, segments=12))
    return parts


def slab_ring(name, mm, r0, r1, n, seed, m=None, lift=0.0):
    """A ring of cracked paving slabs between radii r0 and r1, each a little tilted."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(n):
        a0 = 2 * math.pi * k / n + 0.02
        a1 = 2 * math.pi * (k + 1) / n - 0.02
        pts = [(math.cos(a0) * r0, math.sin(a0) * r0), (math.cos(a0) * r1, math.sin(a0) * r1),
               (math.cos(a1) * r1, math.sin(a1) * r1), (math.cos(a1) * r0, math.sin(a1) * r0)]
        bm = bmesh.new()
        h = 0.12
        bot = [bm.verts.new((x, y, -0.02)) for x, y in pts]
        top = [bm.verts.new((x, y, h)) for x, y in pts]
        bm.faces.new(list(reversed(bot)))
        bm.faces.new(top)
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((bot[i], bot[j], top[j], top[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = uv(dc.mesh_object(name, bm, m or mm["marble"]), 0.8)
        tilt = Matrix.Rotation(rng.normal(0, 0.05), 4, "X") @ Matrix.Rotation(rng.normal(0, 0.05), 4, "Y")
        o.data.transform(Matrix.Translation((0, 0, lift * rng.uniform(0, 1))) @ tilt)
        parts.append(o)
    return parts


def figure(name, mm, h, seed, m=None, book=True):
    """A hooded Recorder in long robes (no face: the hood holds only shadow), hands together over a book.
    Feet at z = 0, faces -Y; `h` is the height to the top of the hood."""
    m = m or mm["marble"]
    s = h / 2.0
    robe = dc.lathe(name + "Robe", [(0.42 * s, 0.0), (0.4 * s, 0.25 * s), (0.33 * s, 0.75 * s), (0.27 * s, 1.15 * s),
                                    (0.3 * s, 1.42 * s), (0.26 * s, 1.55 * s), (0.12 * s, 1.62 * s)], m, segments=16,
                    cap_top=True, scale=(1.0, 0.78, 1.0))
    for v in robe.data.vertices:  # deep vertical folds
        a = math.atan2(v.co.y, v.co.x)
        f = 1.0 + 0.07 * math.sin(a * 7 + seed) * min(1.0, (1.6 * s - v.co.z) / s)
        v.co.x *= f
        v.co.y *= f
    uv(robe, 1.2)
    parts = [robe]
    hood = dc.sphere(name + "Hood", 0.24 * s, (0, 0.02 * s, 1.72 * s), m, scale=(1.0, 1.15, 1.2), segs=12, rings=8)
    for v in hood.data.vertices:  # the hood peaks and opens forward
        if v.co.z > 1.85 * s:
            v.co.y += 0.06 * s
    parts.append(hood)
    parts.append(dc.sphere(name + "Shadow", 0.15 * s, (0, -0.12 * s, 1.68 * s), mm["void"], scale=(1.0, 0.6, 1.25),
                           segs=10, rings=6))
    parts.append(dc.tube(name + "Mantle", [(-0.3 * s, -0.05 * s, 1.5 * s), (0, -0.2 * s, 1.38 * s), (0.3 * s, -0.05 * s, 1.5 * s)],
                         [0.08 * s, 0.1 * s, 0.08 * s], m, sides=6))
    for sx in (-1, 1):  # sleeves meeting at the book
        parts.append(dc.tube(name + "Sleeve", [(sx * 0.3 * s, 0.0, 1.38 * s), (sx * 0.28 * s, -0.18 * s, 1.08 * s),
                                               (sx * 0.1 * s, -0.33 * s, 1.02 * s)], [0.1 * s, 0.11 * s, 0.09 * s], m, sides=7))
    if book:
        parts.append(dc.box(name + "Book", (0.36 * s, 0.07 * s, 0.46 * s), (0, -0.38 * s, 1.08 * s), mm["marble_dark"],
                            bevel=0.01, rot=(0.35, 0, 0)))
    return parts


# ============================================================================= streets: facades and colonnades
@piece("Echo_Facade")
def echo_facade(mm):
    """A Recorders' townhouse front, 6 m wide, 7.6 m high, 1 m deep: a dark plinth, two storeys of tall windows
    (pediments below, keystones above), a central door with a fanlight, pilasters, a string course, a
    balcony, a dentilled cornice and a slate attic with urns."""
    parts = []
    y = -0.5  # the front face
    parts.append(dc.box("EFPlinth", (6.2, 1.2, 0.7), (0, 0.05, 0.35), mm["marble_dark"], bevel=0.03))
    holes = [(-2.15, -1.15, 1.35, 3.3), (1.15, 2.15, 1.35, 3.3), (-0.6, 0.6, 0.7, 3.5),
             (-2.15, -1.15, 4.35, 6.2), (1.15, 2.15, 4.35, 6.2), (-0.5, 0.5, 4.35, 6.4)]
    for o in plaster_panels("EFWall", mm["marble"], -3.0, 3.0, 0.7, 7.0, holes, depth=1.0, y=0.0):
        uv(o, 0.42)
        parts.append(o)
    for x in (-1.65, 1.65):
        parts += window("EFWinL", mm, x, 1.35, 3.3, 1.0, y, pediment=True)
        parts += window("EFWinU", mm, x, 4.35, 6.2, 1.0, y, arched=True)
    parts += window("EFWinC", mm, 0.0, 4.35, 6.4, 1.0, y, arched=True)
    # the door: dark leaves, a fanlight, a surround with little pilasters and an entablature
    parts.append(dc.box("EFDoor", (1.2, 0.08, 2.3), (0, y + 0.4, 1.85), mm["wood"]))
    for x in (-0.3, 0.3):
        parts.append(dc.box("EFDoorPanel", (0.44, 0.04, 0.8), (x, y + 0.35, 1.35), mm["wood"], bevel=0.01))
        parts.append(dc.box("EFDoorPanel", (0.44, 0.04, 0.7), (x, y + 0.35, 2.35), mm["wood"], bevel=0.01))
    parts.append(half_disc("EFFan", mm["lamp"], 0.5, (0, y + 0.42, 3.0), 0.05))
    for s in (-1, 1):
        parts.append(dc.box("EFDoorPil", (0.18, 0.16, 2.8), (s * 0.72, y - 0.06, 2.1), mm["marble_dark"], bevel=0.015))
    parts.append(dc.box("EFDoorEnt", (1.8, 0.26, 0.24), (0, y - 0.1, 3.62), mm["marble_dark"], bevel=0.02))
    parts.append(dc.box("EFDoorStep", (1.6, 0.5, 0.14), (0, y - 0.25, 0.77), mm["marble_dark"], bevel=0.02))
    # pilasters, string course and balcony
    for x in (-2.85, -0.9, 0.9, 2.85):
        parts.append(dc.box("EFPilaster", (0.36, 0.16, 6.1), (x, y - 0.07, 3.75), mm["marble"], bevel=0.02))
        parts.append(dc.box("EFPilCap", (0.48, 0.24, 0.18), (x, y - 0.1, 6.85), mm["marble_dark"], bevel=0.02))
        parts.append(dc.box("EFPilBase", (0.48, 0.24, 0.2), (x, y - 0.1, 0.8), mm["marble_dark"], bevel=0.02))
    parts.append(dc.box("EFString", (6.3, 1.25, 0.24), (0, 0.0, 3.85), mm["marble_dark"], bevel=0.03))
    parts.append(dc.box("EFBalcony", (1.9, 0.7, 0.14), (0, y - 0.32, 4.28), mm["marble_dark"], bevel=0.02))
    parts += balustrade("EFBal", mm, -0.9, 0.9, y - 0.55, 4.35, h=0.85, n=6)
    # cornice: frieze, dentils, the crowning moulding and an attic
    parts.append(dc.box("EFFrieze", (6.3, 1.1, 0.42), (0, 0.0, 7.2), mm["marble"], bevel=0.02))
    parts += dentils("EFDentil", mm["marble_dark"], -3.1, 3.1, 7.48, y - 0.13)
    parts.append(dc.box("EFCornice", (6.7, 1.5, 0.26), (0, -0.05, 7.66), mm["marble_dark"], bevel=0.05, taper=(1.03, 1.08)))
    parts.append(uv(dc.box("EFAttic", (6.0, 0.9, 0.7), (0, 0.15, 8.1), mm["marble"]), 0.45))
    parts.append(dc.box("EFAtticCap", (6.2, 1.0, 0.12), (0, 0.15, 8.5), mm["marble_dark"], bevel=0.02))
    roof = prism("EFRoof", [(-3.0, 8.5), (3.0, 8.5), (2.2, 9.6), (-2.2, 9.6)], 0.0, 0.6, mm["slate"])
    parts.append(roof)
    for x in (-2.85, 2.85):  # urns on the attic corners
        parts.append(dc.lathe("EFUrn", [(0.12, 0.0), (0.2, 0.1), (0.24, 0.3), (0.12, 0.48), (0.16, 0.55), (0.0, 0.6)],
                              mm["bronze"], segments=10, center=(x, -0.2, 8.56)))
    return parts


@piece("Echo_Facade_Ruin")
def echo_facade_ruin(mm):
    """A broken townhouse front 6 m wide: the west bay still stands two storeys with a ragged top; the east bay
    has fallen to a 1.4 m stump; a 2.2 m walkable breach between them is strewn with blocks."""
    rng = np.random.default_rng(1811)
    parts = []
    y = -0.5
    parts.append(dc.box("EFRPlinth", (2.4, 1.2, 0.7), (-1.9, 0.05, 0.35), mm["marble_dark"], bevel=0.03))
    parts.append(dc.box("EFRPlinth", (1.7, 1.2, 0.7), (2.15, 0.05, 0.35), mm["marble_dark"], bevel=0.03))
    west = plaster_panels("EFRWall", mm["marble"], -3.0, -0.8, 0.7, 6.4, [(-2.15, -1.15, 1.35, 3.3), (-2.15, -1.15, 4.35, 6.2)],
                          depth=1.0)
    for o in west:
        for v in o.data.vertices:  # a ragged, broken top falling towards the breach
            if v.co.z > 6.0:
                v.co.z -= (v.co.x + 3.0) * 0.55 + rng.uniform(0.0, 0.25)
        uv(o, 0.42)
    parts += west
    parts += window("EFRWin", mm, -1.65, 1.35, 3.3, 1.0, y, pediment=True)
    parts += window("EFRWinU", mm, -1.65, 4.35, 6.2, 1.0, y, arched=True)[:6]
    parts.append(dc.box("EFRPil", (0.36, 0.16, 5.4), (-2.85, y - 0.07, 3.4), mm["marble"], bevel=0.02))
    parts.append(dc.box("EFRString", (2.3, 1.25, 0.24), (-1.95, 0.0, 3.85), mm["marble_dark"], bevel=0.03))
    east = uv(dc.box("EFRStub", (1.6, 1.0, 1.4), (2.2, 0.0, 1.4), mm["marble"]), 0.42)
    for v in east.data.vertices:
        if v.co.z > 2.0:
            v.co.z -= rng.uniform(0.0, 0.5) + (3.0 - v.co.x) * 0.2
    parts.append(east)
    for k in range(7):  # fallen blocks, a cornice piece and a pilaster drum in front and in the breach
        b = dc.box("EFRBlock", (rng.uniform(0.5, 0.9), rng.uniform(0.4, 0.7), rng.uniform(0.3, 0.45)),
                   (rng.uniform(-0.6, 2.6), rng.uniform(-1.9, -0.7), 0.2), mm["marble"] if k % 3 else mm["marble_dark"],
                   bevel=0.04, rot=(rng.normal(0, 0.18), rng.normal(0, 0.18), rng.uniform(0, 3.0)))
        parts.append(b)
    parts.append(dc.box("EFRCornice", (1.8, 0.9, 0.3), (1.2, -1.4, 0.16), mm["marble_dark"], bevel=0.04, rot=(0, 0.12, 0.5)))
    parts += dentils("EFRDent", mm["marble_dark"], 0.5, 1.8, 0.36, -1.0)[:5]
    for k in range(4):
        r = rock("EFRChip", mm["marble"], rng.uniform(0.15, 0.3), 1812 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-0.5, 1.4), rng.uniform(-1.2, 0.4), -0.02)))
        parts.append(r)
    for k in range(5):  # scattered pages
        parts.append(dc.box("EFRPage", (0.22, 0.3, 0.01), (rng.uniform(-1.5, 2.5), rng.uniform(-2.0, -0.8), 0.01), mm["paper"],
                            rot=(0, 0, rng.uniform(0, 3.0))))
    return parts


@piece("Echo_Colonnade")
def echo_colonnade(mm):
    """Three fluted columns, 6.2 m, under a marble entablature 7 m long (architrave, frieze with clock
    roundels, cornice); walk between the columns."""
    parts = []
    for x in (-2.6, 0.0, 2.6):
        parts += orient(column("ECol", mm, 5.6, 0.42, 1820), Matrix.Translation((x, 0, 0)))
    parts.append(dc.box("EColArch", (7.0, 1.1, 0.45), (0, 0, 5.85), mm["marble"], bevel=0.02))
    parts.append(dc.box("EColFrieze", (6.9, 1.0, 0.5), (0, 0, 6.32), mm["marble_dark"], bevel=0.02))
    for x in (-1.3, 1.3):
        parts.append(dc.cone("EColRoundel", 0.18, 0.18, 0.06, (x, -0.52, 6.32), mm["bronze"], segs=12, rot=(math.pi / 2, 0, 0)))
    parts += dentils("EColDent", mm["marble"], -3.4, 3.4, 6.64, -0.55)
    parts.append(dc.box("EColCornice", (7.4, 1.4, 0.24), (0, 0, 6.82), mm["marble"], bevel=0.04, taper=(1.02, 1.06)))
    return parts


@piece("Echo_Column_Broken")
def echo_column_broken(mm):
    """A column snapped at 2.6 m: its stump on the plinth, two fallen drums and the capital in the dust."""
    rng = np.random.default_rng(1831)
    parts = column("EColB", mm, 2.6, 0.42, 1831, capital=False)
    for p in parts:
        if p.name.startswith("EColBShaft"):
            for v in p.data.vertices:
                if v.co.z > 2.4:
                    v.co.z = 2.6 - rng.uniform(0.0, 0.45) - max(0.0, v.co.x) * 0.5
    x = 0.9
    for k in range(2):
        d = dc.lathe("EColBDrum", [(0.4, 0.0), (0.41, 0.5), (0.4, 1.0)], mm["marble"], segments=16, cap_top=True)
        d.data.transform(Matrix.Translation((x, -0.6 - 0.5 * k, 0.4)) @ Matrix.Rotation(rng.uniform(0.3, 0.9), 4, "Z")
                         @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        parts.append(d)
        x += 0.6
    cap = dc.box("EColBAbacus", (1.1, 1.1, 0.22), (-1.4, -0.7, 0.3), mm["marble_dark"], bevel=0.03, rot=(0.4, 0.1, 0.6))
    parts.append(cap)
    for k in range(3):
        r = rock("EColBChip", mm["marble"], rng.uniform(0.12, 0.25), 1832 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-1.0, 1.4), rng.uniform(-1.4, 0.8), -0.02)))
        parts.append(r)
    return parts


@piece("Echo_Arch")
def echo_arch(mm):
    """A triumphal street arch (the Archive Gate model): two piers with engaged columns, a coffered arch of
    voussoirs, an attic with a great stopped clock medallion; 4.4 m clear passage, 8.6 m high."""
    parts = []
    for x in (-3.2, 3.2):
        parts.append(uv(dc.box("EArchPier", (2.0, 2.2, 4.0), (x, 0, 2.0), mm["marble"]), 0.42))
        parts.append(dc.box("EArchPlinth", (2.3, 2.5, 0.6), (x, 0, 0.3), mm["marble_dark"], bevel=0.04))
        parts.append(dc.box("EArchImpost", (2.2, 2.4, 0.26), (x, 0, 4.1), mm["marble_dark"], bevel=0.03))
        for s in (-1, 1):  # engaged columns on the outer faces
            parts += orient(column("EArchCol", mm, 6.3, 0.26, 1841, flutes=6),
                            Matrix.Translation((x + s * 0.62, -1.18, 0.0)))
        parts.append(dc.box("EArchNiche", (0.7, 0.08, 1.6), (x, -1.12, 2.1), mm["void"]))
        parts.append(half_disc("EArchNicheHead", mm["void"], 0.35, (x, -1.12, 2.9), 0.08))
        parts.append(dc.box("EArchNicheSill", (0.9, 0.22, 0.1), (x, -1.18, 1.27), mm["marble_dark"]))
    # the arch and its spandrels
    for b in arch_blocks("EArchV", mm["marble"], 2.2, 2.9, 2.2, 4.2, n=11, seed=1842):
        parts.append(uv(b, 0.8))
    parts.append(dc.box("EArchKey", (0.5, 2.4, 0.7), (0, 0, 6.85), mm["marble_dark"], bevel=0.03, taper=(1.25, 1.0)))
    for sx in (-1, 1):  # spandrels: the wall between the arch's outer curve and the entablature
        curve = [(sx * math.sin(math.pi / 2 * k / 6) * 2.9, 4.2 + math.cos(math.pi / 2 * k / 6) * 2.9) for k in range(1, 7)]
        pts = [(sx * 4.2, 4.2), (sx * 4.2, 7.1), (0.0, 7.1)] + curve
        parts.append(prism("EArchSpandrel", pts, -0.95, 0.95, mm["marble"], uv=0.42))
    parts.append(dc.box("EArchEntab", (8.6, 2.5, 0.5), (0, 0, 7.35), mm["marble_dark"], bevel=0.03))
    parts += dentils("EArchDent", mm["marble"], -4.2, 4.2, 7.66, -1.27)
    parts.append(uv(dc.box("EArchAttic", (7.2, 2.0, 1.4), (0, 0, 8.3), mm["marble"]), 0.42))
    parts.append(dc.box("EArchAtticCap", (7.6, 2.3, 0.2), (0, 0, 9.1), mm["marble_dark"], bevel=0.03))
    parts += dial("EArchClock", mm, 0.62, (0, -1.04, 8.32), hours=(11, 9))
    parts.append(dc.lathe("EArchClockRim", [(0.74, -0.08), (0.86, -0.08), (0.88, 0.04), (0.74, 0.06)], mm["bronze"], segments=20))
    parts[-1].data.transform(Matrix.Translation((0, -1.02, 8.32)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for s in (-1, 1):  # bronze laurels beside the dial
        for k in range(4):
            parts.append(dc.sphere("EArchLaurel", 0.12, (s * (1.0 + k * 0.32), -1.04, 8.1 + 0.1 * math.sin(k)), mm["bronze"],
                                   scale=(1.6, 0.5, 0.8), segs=6, rings=4, rot=(0, s * 0.4, 0)))
    return parts


@piece("Echo_Stairs")
def echo_stairs(mm):
    """Seven broad marble steps, 5 m wide, rising 1.5 m over 3 m to the north (+Y in Blender, -Z in Godot),
    between balustraded cheeks with newel posts and bronze lamps."""
    parts = []
    n = 7
    for k in range(n):
        d = 3.0 - k * 3.0 / n
        s = dc.box("EStep", (5.0, d, 1.5 / n), (0, (3.0 - d) / 2, 0.75 / n + k * 1.5 / n), mm["marble"], bevel=0.02)
        parts.append(uv(s, 0.6))
        parts.append(dc.box("EStepNose", (5.0, 0.06, 0.04), (0, (3.0 - d) / 2 - d / 2 + 0.02, (k + 1) * 1.5 / n - 0.02),
                            mm["marble_dark"]))
    for x in (-2.7, 2.7):
        parts.append(uv(dc.box("EStepCheek", (0.42, 3.0, 1.6), (x, 0, 0.8), mm["marble"], bevel=0.03), 0.6))
        parts.append(dc.box("EStepNewel", (0.56, 0.56, 1.9), (x, -1.3, 0.95), mm["marble_dark"], bevel=0.03))
        parts.append(dc.lathe("EStepLampPost", [(0.08, 1.9), (0.06, 2.4), (0.12, 2.45)], mm["iron"], segments=8, center=(x, -1.3, 0)))
        parts.append(dc.sphere("EStepLamp", 0.16, (x, -1.3, 2.62), mm["lamp"], segs=10, rings=6))
        parts.append(dc.cone("EStepLampHat", 0.2, 0.02, 0.16, (x, -1.3, 2.84), mm["iron"], segs=8))
        rail = balustrade("EStepBal", mm, -1.2, 1.4, x, 1.6, h=0.7, n=5, along_y=True)
        parts += rail
    return parts


@piece("Echo_Balustrade")
def echo_balustrade(mm):
    """A run of marble balustrade, 4 m along X: plinth, eleven turned balusters, rail, end posts with urns."""
    parts = balustrade("EBal", mm, -2.0, 2.0, 0.0, 0.0, h=1.05, n=11)
    for x in (-2.0, 2.0):
        parts.append(dc.lathe("EBalUrn", [(0.1, 0.0), (0.17, 0.08), (0.2, 0.26), (0.1, 0.4), (0.13, 0.45), (0.0, 0.5)],
                              mm["marble_dark"], segments=10, center=(x, 0, 1.2)))
    return parts


@piece("Echo_Bridge")
def echo_bridge(mm):
    """A stone bridge span 9 m long (along Y) and 4.4 m wide over the dry river: a low arched deck dressed
    with slabs, balustraded parapets, pier caps with lamps at each end. Walk the deck between the parapets."""
    rng = np.random.default_rng(1871)
    parts = []
    # the deck: slabs along Y, rising a little at the crown
    for k in range(9):
        y0 = -4.5 + k
        z = 0.12 + 0.12 * math.sin(math.pi * (k + 0.5) / 9)
        parts.append(uv(dc.box("EBrDeck", (3.8, 0.98, 0.14), (0, y0 + 0.5, z), mm["marble"], bevel=0.015,
                               rot=(rng.normal(0, 0.008), 0, 0)), 0.6))
    for x in (-2.05, 2.05):
        parts.append(uv(dc.box("EBrFascia", (0.5, 9.0, 0.6), (x, 0, 0.0), mm["marble_dark"], bevel=0.02), 0.5))
        side_parts = balustrade("EBrBal", mm, -4.05, 4.05, x, 0.3, h=0.95, n=16, along_y=True)
        parts += side_parts
        for y in (-4.4, 4.4):
            parts.append(dc.box("EBrPier", (0.7, 0.7, 1.6), (x, y, 0.8), mm["marble"], bevel=0.03))
            parts.append(dc.box("EBrPierCap", (0.84, 0.84, 0.14), (x, y, 1.67), mm["marble_dark"], bevel=0.02))
    # string course under the deck edge
    for x in (-1.95, 1.95):
        parts.append(dc.box("EBrString", (0.3, 9.0, 0.16), (x, 0, 0.12), mm["marble_dark"]))
    # lamps on two piers
    for x, y in ((-2.05, -4.4), (2.05, 4.4)):
        parts.append(dc.lathe("EBrLampPost", [(0.07, 1.74), (0.05, 2.6), (0.1, 2.65)], mm["iron"], segments=8, center=(x, y, 0)))
        parts.append(dc.sphere("EBrLamp", 0.16, (x, y, 2.82), mm["lamp"], segs=10, rings=6))
        parts.append(dc.cone("EBrLampHat", 0.22, 0.02, 0.16, (x, y, 3.04), mm["iron"], segs=8))
    for k in range(4):  # pages blown across the deck
        parts.append(dc.box("EBrPage", (0.22, 0.3, 0.01), (rng.uniform(-1.4, 1.4), rng.uniform(-3.5, 3.5), 0.33), mm["paper"],
                            rot=(0, 0, rng.uniform(0, 3.0))))
    return parts


# ============================================================================= clocks and the Archive
@piece("Echo_Clock_Tower")
def echo_clock_tower(mm):
    """A slender clock tower, 12 m: a rusticated base, a marble shaft with corner pilasters, the clock stage
    with four glowing dials stopped at the same minute, an open belfry with a bronze bell and a slate spire."""
    parts = [dc.box("ETowPlinth", (3.2, 3.2, 0.6), (0, 0, 0.3), mm["marble_dark"], bevel=0.04),
             uv(dc.box("ETowBase", (2.9, 2.9, 2.4), (0, 0, 1.8), mm["marble"]), 0.5)]
    parts.append(dc.box("ETowDoor", (0.9, 0.08, 1.7), (0, -1.47, 1.45), mm["wood"]))
    parts.append(half_disc("ETowDoorHead", mm["wood"], 0.45, (0, -1.47, 2.3), 0.08))
    parts.append(dc.box("ETowString", (3.1, 3.1, 0.22), (0, 0, 3.1), mm["marble_dark"], bevel=0.03))
    parts.append(uv(dc.box("ETowShaft", (2.5, 2.5, 4.0), (0, 0, 5.2), mm["marble"]), 0.5))
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(dc.box("ETowPil", (0.34, 0.34, 4.0), (sx * 1.2, sy * 1.2, 5.2), mm["marble"], bevel=0.02))
    for a in range(4):  # a narrow lancet on each face of the shaft
        rot = Matrix.Rotation(a * math.pi / 2, 4, "Z")
        lancet = [dc.box("ETowSlit", (0.34, 0.06, 1.5), (0, -1.24, 5.0), mm["void"]),
                  dc.box("ETowSlitHead", (0.5, 0.12, 0.14), (0, -1.28, 5.82), mm["marble_dark"])]
        parts += orient(lancet, rot)
    parts.append(dc.box("ETowCornice", (2.9, 2.9, 0.24), (0, 0, 7.3), mm["marble_dark"], bevel=0.03))
    # the clock stage
    parts.append(uv(dc.box("ETowClock", (2.7, 2.7, 2.3), (0, 0, 8.55), mm["marble"]), 0.5))
    for a in range(4):
        rot = Matrix.Rotation(a * math.pi / 2, 4, "Z")
        parts += orient(dial("ETowDial", mm, 0.82, (0, -1.37, 8.55), hours=(11, 11.4)), rot)
        parts += orient([dc.box("ETowDialHood", (2.0, 0.24, 0.16), (0, -1.38, 9.6), mm["marble_dark"], bevel=0.02)], rot)
    parts.append(dc.box("ETowClockCap", (3.0, 3.0, 0.22), (0, 0, 9.8), mm["marble_dark"], bevel=0.03))
    # belfry: four corner piers, a bell
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(dc.box("ETowBelfry", (0.5, 0.5, 1.5), (sx * 1.05, sy * 1.05, 10.65), mm["marble"], bevel=0.02))
    parts.append(dc.lathe("ETowBell", [(0.06, 0.0), (0.5, 0.0), (0.46, 0.12), (0.36, 0.55), (0.3, 0.85), (0.12, 0.95), (0.0, 0.96)],
                          mm["bronze"], segments=14, center=(0, 0, 10.05)))
    parts.append(dc.box("ETowBeam", (2.2, 0.18, 0.18), (0, 0, 11.1), mm["wood"]))
    parts.append(dc.box("ETowBelfryCap", (2.8, 2.8, 0.24), (0, 0, 11.5), mm["marble_dark"], bevel=0.03))
    # the spire: a four-sided slate cone with a bronze finial
    spire = dc.cone("ETowSpire", 1.75, 0.05, 2.6, (0, 0, 12.92), mm["slate"], segs=4, rot=(0, 0, math.pi / 4))
    parts.append(uv(spire, 0.7))
    parts.append(dc.lathe("ETowFinial", [(0.05, 0.0), (0.12, 0.1), (0.05, 0.3), (0.08, 0.5), (0.0, 0.85)], mm["bronze"],
                          segments=8, center=(0, 0, 14.15)))
    return parts


@piece("Echo_Clock_Gears")
def echo_clock_gears(mm):
    """A clockmaker's great movement (the clock switch model): three meshed bronze wheels on iron arbors in an
    iron frame on a marble block, an escapement and a stopped pendulum; 3.2 m wide, 2.8 m high."""
    parts = [dc.box("EGearBlock", (3.2, 1.2, 0.5), (0, 0, 0.25), mm["marble_dark"], bevel=0.04)]
    for x in (-1.45, 1.45):  # the A-frames
        parts.append(dc.box("EGearLeg", (0.14, 0.14, 2.6), (x - 0.2, -0.4, 1.5), mm["iron"], rot=(0, 0.15, 0)))
        parts.append(dc.box("EGearLeg", (0.14, 0.14, 2.6), (x + 0.2, -0.4, 1.5), mm["iron"], rot=(0, -0.15, 0)))
        parts.append(dc.box("EGearLeg", (0.14, 0.14, 2.6), (x - 0.2, 0.4, 1.5), mm["iron"], rot=(0, 0.15, 0)))
        parts.append(dc.box("EGearLeg", (0.14, 0.14, 2.6), (x + 0.2, 0.4, 1.5), mm["iron"], rot=(0, -0.15, 0)))
    parts.append(dc.box("EGearTop", (3.2, 0.16, 0.16), (0, -0.4, 2.78), mm["iron"]))
    parts.append(dc.box("EGearTop", (3.2, 0.16, 0.16), (0, 0.4, 2.78), mm["iron"]))
    wheels = ((-0.7, 1.55, 0.95, 24, 6), (0.62, 1.35, 0.62, 16, 4), (0.75, 2.27, 0.34, 10, 0))
    for k, (x, z, r, teeth, spokes) in enumerate(wheels):
        g = gear("EGearWheel", mm["bronze"], r, teeth, 0.1, hole=0.06, tooth=0.08 if r < 0.5 else 0.11, spokes=spokes,
                 hub=0.14)
        orient(g, Matrix.Translation((x, -0.05 + 0.12 * (k % 2), z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
               @ Matrix.Rotation(0.13 * k, 4, "Z"))
        parts += g
        parts.append(dc.tube("EGearArbor", [(x, -0.5, z), (x, 0.5, z)], [0.05, 0.05], mm["iron"], sides=8))
    # the escapement anchor and the pendulum, stopped off-centre
    parts.append(dc.box("EGearAnchor", (0.7, 0.06, 0.12), (0.75, -0.28, 2.6), mm["iron"], rot=(0, 0.3, 0)))
    parts.append(dc.tube("EGearRod", [(0.75, -0.32, 2.55), (1.0, -0.32, 0.95)], [0.03, 0.03], mm["iron"], sides=6))
    parts.append(dc.cone("EGearBob", 0.26, 0.26, 0.08, (1.0, -0.33, 0.9), mm["bronze"], segs=14, rot=(math.pi / 2, 0, 0)))
    parts.append(dc.box("EGearLever", (0.1, 0.1, 0.9), (-1.6, -0.62, 1.1), mm["bronze"], rot=(0.0, -0.4, 0)))
    parts.append(dc.sphere("EGearKnob", 0.1, (-1.78, -0.62, 1.52), mm["iron"], segs=8, rings=5))
    return parts


@piece("Echo_Archive_Shelf")
def echo_archive_shelf(mm):
    """A tall archive bookcase, 3.2 m wide, 4.2 m high, 0.8 m deep: a dark wooden carcass with a moulded crown,
    six shelves of leather and vellum volumes, rolled scrolls and a leaning library ladder."""
    rng = np.random.default_rng(1911)
    parts = [dc.box("EShelfBack", (3.2, 0.06, 4.0), (0, 0.37, 2.0), mm["wood"])]
    for x in (-1.58, 0.0, 1.58):
        parts.append(dc.box("EShelfSide", (0.08 if x else 0.06, 0.8, 4.0), (x, 0.0, 2.0), mm["wood"], bevel=0.01))
    parts.append(dc.box("EShelfPlinth", (3.3, 0.86, 0.22), (0, 0, 0.11), mm["wood"], bevel=0.02))
    parts.append(dc.box("EShelfCrown", (3.4, 0.95, 0.24), (0, 0.0, 4.12), mm["wood"], bevel=0.03, taper=(1.04, 1.08)))
    parts.append(dc.box("EShelfLabel", (0.5, 0.03, 0.14), (0, -0.42, 3.86), mm["bronze"]))
    shelves = [0.22 + k * 0.62 for k in range(6)]
    leathers = [mm["leather"], mm["leather"], mm["paper"], mm["wood"]]
    for z in shelves:
        parts.append(dc.box("EShelfBoard", (3.1, 0.76, 0.05), (0, 0.0, z), mm["wood"]))
        for bay in (-1, 1):
            x = -1.52 if bay < 0 else 0.06
            end = -0.06 if bay < 0 else 1.52
            while x < end - 0.1:
                if rng.random() < 0.07:  # a gap, or a fallen volume lying flat
                    if rng.random() < 0.5:
                        parts.append(dc.box("EShelfFlat", (0.36, 0.26, 0.07), (x + 0.2, -0.1, z + 0.06), rng.choice(leathers),
                                            rot=(0, 0, rng.uniform(-0.3, 0.3))))
                    x += 0.4
                    continue
                w = rng.uniform(0.05, 0.11)
                h = rng.uniform(0.34, 0.52)
                lean = rng.normal(0, 0.04)
                b = dc.box("EShelfBook", (w, rng.uniform(0.24, 0.32), h), (x + w / 2, -0.12, z + 0.025 + h / 2),
                           leathers[int(rng.integers(0, len(leathers)))], rot=(0, lean, 0))
                parts.append(b)
                x += w + 0.008
        if rng.random() < 0.6:  # rolled scrolls on some shelves
            for k in range(3):
                parts.append(dc.tube("EShelfScroll", [(1.0 + k * 0.08, -0.35, z + 0.07 + k * 0.03), (1.0 + k * 0.08, 0.15, z + 0.07 + k * 0.03)],
                                     [0.04, 0.04], mm["paper"], sides=6))
    # the ladder, leaning from the floor to the fifth shelf
    for x in (-0.95, -0.55):
        parts.append(dc.tube("EShelfLadder", [(x, -1.05, 0.0), (x, -0.5, 3.6)], [0.035, 0.035], mm["wood"], sides=6))
    for k in range(9):
        t = (k + 1) / 10
        parts.append(dc.tube("EShelfRung", [(-0.95, -1.05 + 0.55 * t, 3.6 * t), (-0.55, -1.05 + 0.55 * t, 3.6 * t)],
                             [0.025, 0.025], mm["wood"], sides=5))
    parts.append(dc.box("EShelfRail", (3.1, 0.05, 0.05), (0, -0.48, 3.62), mm["bronze"]))
    return parts


@piece("Echo_Lectern")
def echo_lectern(mm):
    """A Recorder's reading lectern (lore and switch model): a turned marble pedestal, a sloped bronze-bound
    desk with an open book, a violet memory candle, papers at its foot; 1.4 m."""
    rng = np.random.default_rng(1921)
    parts = [dc.box("ELectBase", (0.8, 0.8, 0.16), (0, 0, 0.08), mm["marble_dark"], bevel=0.02),
             dc.lathe("ELectStem", [(0.0, 0.16), (0.24, 0.16), (0.16, 0.3), (0.12, 0.55), (0.15, 0.8), (0.11, 0.95), (0.2, 1.02), (0.0, 1.03)],
                      mm["marble"], segments=12)]
    desk = dc.box("ELectDesk", (0.9, 0.62, 0.08), (0, 0, 1.12), mm["wood"], bevel=0.015, rot=(0.35, 0, 0))
    parts.append(desk)
    parts.append(dc.box("ELectLip", (0.9, 0.05, 0.06), (0, -0.3, 1.04), mm["bronze"], rot=(0.35, 0, 0)))
    for s in (-1, 1):  # the open book: two pages curving up from the spine
        pg = dc.box("ELectPage", (0.36, 0.46, 0.04), (s * 0.19, 0.0, 1.19), mm["paper"], rot=(0.35, s * 0.12, 0))
        parts.append(pg)
        parts.append(dc.box("ELectCover", (0.4, 0.5, 0.02), (s * 0.2, 0.01, 1.165), mm["leather"], rot=(0.35, s * 0.1, 0)))
    parts.append(dc.tube("ELectRibbon", [(0.05, -0.1, 1.2), (0.08, -0.32, 1.06), (0.07, -0.36, 0.9)], [0.012, 0.012, 0.012],
                         mm["leather"], sides=4))
    parts.append(dc.lathe("ELectCandle", [(0.05, 0.0), (0.05, 0.22), (0.04, 0.24)], mm["paper"], segments=8, center=(0.38, 0.22, 1.2)))
    parts.append(dc.sphere("ELectFlame", 0.04, (0.38, 0.22, 1.5), mm["memory"], scale=(1.0, 1.0, 1.8), segs=6, rings=4))
    parts.append(dc.lathe("ELectDish", [(0.0, 0.0), (0.1, 0.0), (0.11, 0.03)], mm["bronze"], segments=10, center=(0.38, 0.22, 1.18)))
    for k in range(6):
        parts.append(dc.box("ELectPaper", (0.22, 0.3, 0.01), (rng.uniform(-0.8, 0.8), rng.uniform(-0.9, 0.5), 0.01 + 0.004 * k),
                            mm["paper"], rot=(0, 0, rng.uniform(0, 3.0))))
    return parts


@piece("Echo_Statue")
def echo_statue(mm):
    """A Recorder on a tall plinth, 5.4 m: a hooded robed figure with no face, holding a closed book; the
    plinth bears a bronze plaque whose name has been scraped away."""
    parts = [dc.box("EStatBase", (1.9, 1.9, 0.4), (0, 0, 0.2), mm["marble_dark"], bevel=0.04),
             uv(dc.box("EStatPlinth", (1.5, 1.5, 1.3), (0, 0, 1.05), mm["marble"], bevel=0.03), 0.6),
             dc.box("EStatPlinthCap", (1.75, 1.75, 0.2), (0, 0, 1.8), mm["marble_dark"], bevel=0.03),
             dc.box("EStatPlaque", (0.8, 0.04, 0.4), (0, -0.77, 1.1), mm["bronze"], bevel=0.01)]
    for k in range(3):  # the scraped-out name
        parts.append(dc.box("EStatScrape", (0.55 - k * 0.1, 0.02, 0.04), (0.02 * k, -0.8, 1.2 - k * 0.09), mm["iron"]))
    parts += orient(figure("EStatFig", mm, 3.5, 1931), Matrix.Translation((0, 0, 1.9)))
    return parts


@piece("Echo_Statue_Fallen")
def echo_statue_fallen(mm):
    """A Recorder statue toppled from its plinth, 3 m long: the robed figure lies on its back, the empty hood to
    the sky, snapped through at the knees; its plinth's cap stone and the stone book lie beside it."""
    rng = np.random.default_rng(1941)
    fig = figure("EStatF", mm, 2.8, 1941, book=False)
    s = 1.4
    for p in fig:
        if p.name.startswith("EStatFRobe"):  # snap the robe: the feet part slides away from the body
            for v in p.data.vertices:
                if v.co.z < 0.62 * s:
                    v.co.z -= 0.18
    lie = Matrix.Translation((0.0, -0.4, 0.36 * s)) @ Matrix.Rotation(0.12, 4, "Y") @ Matrix.Rotation(-math.pi / 2, 4, "X")
    orient(fig, Matrix.Rotation(0.5, 4, "Z") @ lie @ Matrix.Translation((0, 0, -0.9 * s)))
    parts = fig
    parts.append(dc.box("EStatFCap", (1.75, 1.75, 0.2), (1.6, 1.0, 0.25), mm["marble_dark"], bevel=0.03, rot=(0.12, -0.08, 0.3)))
    parts.append(dc.box("EStatFBook", (0.6, 0.45, 0.14), (-1.2, -0.9, 0.08), mm["marble_dark"], bevel=0.02, rot=(0, 0.1, 0.5)))
    for k in range(4):
        r = rock("EStatFChip", mm["marble"], rng.uniform(0.12, 0.26), 1942 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-1.6, 1.8), rng.uniform(-1.6, 1.2), -0.02)))
        parts.append(r)
    return parts


@piece("Echo_Street_Lamp")
def echo_street_lamp(mm):
    """An iron street lamp of the lamplighters, 4.3 m: a fluted foot, a ringed shaft, a scrolled bracket and a
    caged lantern lit cool white, a ladder bar for the lamplighter's pole."""
    parts = [dc.lathe("ELampFoot", [(0.32, 0.0), (0.3, 0.12), (0.2, 0.2), (0.16, 0.5), (0.12, 0.62), (0.09, 0.7)], mm["iron"],
                      segments=10),
             dc.tube("ELampShaft", [(0, 0, 0.7), (0, 0, 3.6)], [0.07, 0.055], mm["iron"], sides=8)]
    for z in (1.2, 2.3, 3.3):
        parts.append(dc.lathe("ELampRing", [(0.08, z - 0.04), (0.1, z), (0.08, z + 0.04)], mm["iron"], segments=8))
    parts.append(dc.box("ELampBar", (0.5, 0.05, 0.05), (0, 0, 2.9), mm["iron"]))
    # the bracket: a scrolled arm out to the lantern
    parts.append(dc.tube("ELampArm", [(0, 0, 3.6), (0.15, 0, 3.85), (0.45, 0, 3.9), (0.62, 0, 3.78)], [0.04, 0.04, 0.035, 0.03],
                         mm["iron"], sides=6))
    parts.append(dc.tube("ELampScroll", [(0.05, 0, 3.4), (0.25, 0, 3.55), (0.32, 0, 3.75), (0.22, 0, 3.82)], [0.025] * 4, mm["iron"], sides=5))
    lx, lz = 0.62, 3.2
    parts.append(dc.cone("ELampBase", 0.1, 0.18, 0.08, (lx, 0, lz - 0.32), mm["iron"], segs=8))
    parts.append(dc.lathe("ELampGlass", [(0.0, -0.28), (0.14, -0.28), (0.18, 0.0), (0.16, 0.24), (0.0, 0.26)], mm["lamp"],
                          segments=8, center=(lx, 0, lz)))
    for k in range(4):  # the cage
        a = 2 * math.pi * k / 4 + math.pi / 4
        parts.append(dc.box("ELampCage", (0.03, 0.03, 0.58), (lx + math.cos(a) * 0.19, math.sin(a) * 0.19, lz), mm["iron"]))
    parts.append(dc.cone("ELampHat", 0.26, 0.03, 0.22, (lx, 0, lz + 0.4), mm["iron"], segs=8))
    parts.append(dc.sphere("ELampTop", 0.05, (lx, 0, lz + 0.55), mm["iron"], segs=6, rings=4))
    parts.append(dc.tube("ELampHook", [(lx, 0, lz + 0.55), (lx, 0, 3.78)], [0.02, 0.02], mm["iron"], sides=4))
    return parts


@piece("Echo_Mirror")
def echo_mirror(mm):
    """A tall standing mirror of the Recorders' galleries (the mirror switch model): an arch-topped bronze
    frame, 1.6 × 3 m, on a pivot between two marble posts; the glass is cracked into offset shards."""
    rng = np.random.default_rng(1961)
    parts = [dc.box("EMirBase", (2.2, 0.9, 0.22), (0, 0, 0.11), mm["marble_dark"], bevel=0.03)]
    for x in (-1.0, 1.0):
        parts.append(dc.box("EMirPost", (0.22, 0.3, 2.0), (x, 0, 1.2), mm["marble"], bevel=0.02))
        parts.append(dc.sphere("EMirPostCap", 0.15, (x, 0, 2.3), mm["bronze"], segs=8, rings=5))
        parts.append(dc.tube("EMirPivot", [(x * 0.95, 0, 1.75), (x * 0.78, 0, 1.75)], [0.05, 0.05], mm["iron"], sides=6))
    # the frame: an arch-topped outline of bronze tube
    w, h0, z0 = 0.75, 2.2, 0.35
    outline = [(-w, z0), (-w, h0)]
    for k in range(1, 8):
        a = math.pi * k / 8
        outline.append((-math.cos(a) * w, h0 + math.sin(a) * w))
    outline += [(w, h0), (w, z0), (-w, z0)]
    parts.append(dc.tube("EMirFrame", [(x, -0.02, z) for x, z in outline], [0.07] * len(outline), mm["bronze"], sides=6))
    parts.append(dc.box("EMirBack", (1.5, 0.05, 1.9), (0, 0.06, 1.3), mm["wood"]))
    parts.append(half_disc("EMirBackTop", mm["wood"], 0.75, (0, 0.06, 2.25), 0.05))
    # shards: a fan of triangles from an impact point, each a little tilted
    cx, cz = 0.2, 1.6
    ring = []
    for k in range(9):
        a = 2 * math.pi * k / 9 + rng.uniform(-0.15, 0.15)
        r = 2.0
        x, z = cx + math.cos(a) * r, cz + math.sin(a) * r
        x = max(-0.7, min(0.7, x))
        top = h0 + math.sqrt(max(0.0, 0.7 ** 2 - min(abs(x), 0.69) ** 2)) - 0.02
        z = max(z0 + 0.04, min(top, z))
        ring.append((x, z))
    for k in range(9):
        a, b = ring[k], ring[(k + 1) % 9]
        o = prism("EMirShard", [(cx, cz), a, b], -0.03, -0.01, mm["mirror"], uv=1.0)
        tilt = rng.normal(0, 0.035)
        o.data.transform(Matrix.Translation((cx, -0.012 * (k % 3), cz)) @ Matrix.Rotation(tilt, 4, "Z")
                         @ Matrix.Rotation(tilt * 0.7, 4, "X") @ Matrix.Translation((-cx, 0, -cz)))
        parts.append(o)
    parts.append(dc.sphere("EMirCrack", 0.05, (cx, -0.03, cz), mm["memory"], segs=6, rings=4))
    for k in range(3):  # a few fragments on the floor
        p = [(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)) for _ in range(3)]
        o = prism("EMirFloor", p, -0.006, 0.006, mm["mirror"], uv=1.0)
        o.data.transform(Matrix.Translation((rng.uniform(-0.8, 0.8), rng.uniform(-0.9, -0.5), 0.24))
                         @ Matrix.Rotation(math.pi / 2, 4, "X"))
        parts.append(o)
    return parts


@piece("Echo_Mirror_Shards")
def echo_mirror_shards(mm):
    """Shards of a shattered gallery mirror and pieces of its bronze frame, 2.4 m across (walk-through)."""
    rng = np.random.default_rng(1971)
    parts = []
    for k in range(16):
        sz = rng.uniform(0.12, 0.38)
        p = [(rng.uniform(-sz, sz), rng.uniform(-sz, sz)) for _ in range(3)]
        o = prism("EShard", p, -0.008, 0.008, mm["mirror"], uv=1.0)
        o.data.transform(Matrix.Translation((rng.uniform(-1.1, 1.1), rng.uniform(-1.1, 1.1), 0.02))
                         @ Matrix.Rotation(rng.normal(0, 0.12), 4, "Y") @ Matrix.Rotation(rng.uniform(0, 6.28), 4, "Z")
                         @ Matrix.Rotation(math.pi / 2, 4, "X"))
        parts.append(o)
    for k in range(3):  # bent pieces of the frame
        a0 = rng.uniform(0, 6.28)
        pts = [(math.cos(a0 + t * 0.5) * 0.5 + rng.uniform(-0.6, 0.6), math.sin(a0 + t * 0.5) * 0.5 + rng.uniform(-0.6, 0.6) * 0.3,
                0.06) for t in range(4)]
        parts.append(dc.tube("EShardFrame", pts, [0.06] * 4, mm["bronze"], sides=6))
    parts.append(dc.box("EShardBack", (0.7, 0.9, 0.04), (0.6, 0.5, 0.03), mm["wood"], rot=(0.05, 0, 0.6)))
    return parts


@piece("Echo_Memory_Crystal")
def echo_memory_crystal(mm):
    """A cluster of violet memory crystals, 2.4 m, bursting through broken paving: hexagonal prisms with
    pointed tips, the slabs heaved up round them."""
    rng = np.random.default_rng(1981)
    parts = []
    for k in range(9):
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(0.0, 0.55) if k else 0.0
        h = rng.uniform(0.7, 1.6) * (1.45 if k == 0 else 1.0)
        r = rng.uniform(0.12, 0.22) * (1.35 if k == 0 else 1.0)
        shaft = dc.cone("ECrys", r, r * 0.9, h, (0, 0, h / 2), mm["memory"], segs=6)
        tip = dc.cone("ECrysTip", r * 0.9, 0.0, r * 2.2, (0, 0, h + r * 1.1), mm["memory"], segs=6)
        lean = rng.uniform(0.1, 0.55) if k else 0.06
        orient([shaft, tip], Matrix.Translation((math.cos(a) * d, math.sin(a) * d, 0.0)) @ Matrix.Rotation(a, 4, "Z")
               @ Matrix.Rotation(lean, 4, "Y"))
        parts += [shaft, tip]
    for k in range(7):  # heaved slabs
        a = 2 * math.pi * k / 7 + rng.normal(0, 0.15)
        s = dc.box("ECrysSlab", (rng.uniform(0.6, 0.9), rng.uniform(0.5, 0.8), 0.14),
                   (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.12), mm["marble"] if k % 2 else mm["marble_dark"], bevel=0.02,
                   rot=(math.sin(a) * 0.3, -math.cos(a) * 0.3, a))
        parts.append(uv(s, 0.8))
    for k in range(4):
        r = rock("ECrysChip", mm["marble"], rng.uniform(0.1, 0.2), 1982 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-1.3, 1.3), rng.uniform(-1.3, 1.3), -0.02)))
        parts.append(r)
    return parts


@piece("Echo_Fountain")
def echo_fountain(mm):
    """The dry city fountain (the hub shrine): a moulded marble basin 4.4 m across, a fluted pedestal with an
    upper bowl, and a small hooded Recorder holding up a lamp; dust and pages in the basin."""
    rng = np.random.default_rng(1991)
    parts = [dc.lathe("EFouBasin", [(2.2, 0.0), (2.28, 0.1), (2.22, 0.2), (2.25, 0.55), (2.35, 0.62), (2.35, 0.72), (1.95, 0.72),
                                    (1.95, 0.2), (0.0, 0.2)], mm["marble"], segments=24),
             dc.lathe("EFouStep", [(2.55, 0.0), (2.55, 0.12), (2.3, 0.14)], mm["marble_dark"], segments=24)]
    uv(parts[0], 0.5)
    parts.append(dc.lathe("EFouDust", [(1.95, 0.24), (1.2, 0.26), (0.0, 0.3)], mm["paper"], segments=16))
    parts += column("EFouPed", mm, 1.7, 0.26, 1992, capital=False, flutes=8)[1:]
    parts.append(dc.lathe("EFouBowl", [(0.15, 1.7), (0.5, 1.78), (0.95, 1.95), (1.05, 2.05), (0.9, 2.05), (0.0, 1.95)],
                          mm["marble"], segments=20))
    for k in range(8):  # spouts round the bowl rim, dry
        a = 2 * math.pi * k / 8
        parts.append(dc.box("EFouSpout", (0.14, 0.24, 0.08), (math.cos(a) * 1.0, math.sin(a) * 1.0, 1.98), mm["bronze"],
                            rot=(0, 0, a + math.pi / 2)))
    fig = figure("EFouFig", mm, 1.5, 1993, book=False)
    orient(fig, Matrix.Translation((0, 0, 2.02)))
    parts += fig
    parts.append(dc.tube("EFouArm", [(0.12, -0.12, 3.05), (0.22, -0.18, 3.45), (0.24, -0.2, 3.7)], [0.06, 0.05, 0.045],
                         mm["marble"], sides=6))
    parts.append(dc.lathe("EFouLamp", [(0.0, 0.0), (0.12, 0.02), (0.15, 0.16), (0.08, 0.28), (0.0, 0.3)], mm["lamp"], segments=8,
                          center=(0.24, -0.2, 3.72)))
    for k in range(6):
        parts.append(dc.box("EFouPage", (0.22, 0.3, 0.01), (math.cos(k) * rng.uniform(0.6, 1.7), math.sin(k) * rng.uniform(0.6, 1.7),
                                                            0.32), mm["paper"], rot=(0, 0, rng.uniform(0, 3.0))))
    return parts


@piece("Echo_Rubble")
def echo_rubble(mm):
    """A spill of fallen masonry, a broken pilaster capital, books and loose pages, 3 m across (walk-through)."""
    rng = np.random.default_rng(2001)
    parts = []
    for k in range(9):
        b = dc.box("ERubBlock", (rng.uniform(0.35, 0.8), rng.uniform(0.3, 0.6), rng.uniform(0.18, 0.35)),
                   (rng.uniform(-1.2, 1.2), rng.uniform(-1.0, 1.0), 0.1), mm["marble"] if k % 3 else mm["marble_dark"],
                   bevel=0.03, rot=(rng.normal(0, 0.2), rng.normal(0, 0.2), rng.uniform(0, 3.0)))
        parts.append(uv(b, 0.6))
    for k in range(6):
        r = rock("ERubChip", mm["marble"], rng.uniform(0.1, 0.22), 2002 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-1.4, 1.4), rng.uniform(-1.2, 1.2), -0.02)))
        parts.append(r)
    for k in range(5):
        parts.append(dc.box("ERubBook", (0.3, 0.22, 0.07), (rng.uniform(-1.1, 1.1), rng.uniform(-1.1, 1.1), 0.05 + 0.04 * (k % 2)),
                            mm["leather"] if k % 2 else mm["paper"], rot=(rng.normal(0, 0.2), 0, rng.uniform(0, 3.0))))
    for k in range(8):
        parts.append(dc.box("ERubPage", (0.22, 0.3, 0.01), (rng.uniform(-1.5, 1.5), rng.uniform(-1.3, 1.3), 0.012), mm["paper"],
                            rot=(rng.normal(0, 0.05), 0, rng.uniform(0, 3.0))))
    return parts


@piece("Echo_Time_Rift")
def echo_time_rift(mm):
    """Ground where time has stuck, 4.4 m across (walk-through dressing under a stilled-time hazard): a ring of
    cracked paving lifted a little, a glowing crack ring, and stones and pages hanging in the air."""
    rng = np.random.default_rng(2011)
    parts = slab_ring("ERiftSlab", mm, 1.3, 2.2, 10, 2012, lift=0.08)
    parts += slab_ring("ERiftInner", mm, 0.1, 1.22, 5, 2013, m=mm["marble_dark"])
    ring = dc.lathe("ERiftGlow", [(1.22, 0.02), (1.3, 0.02), (1.3, 0.05), (1.22, 0.05)], mm["memory"], segments=24)
    parts.append(ring)
    for k in range(7):  # stones hanging still
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(0.4, 2.0)
        r = rock("ERiftStone", mm["marble"], rng.uniform(0.1, 0.24), 2014 + k, 0.7)
        r.data.transform(Matrix.Translation((math.cos(a) * d, math.sin(a) * d, rng.uniform(0.4, 1.8)))
                         @ Matrix.Rotation(rng.uniform(0, 3), 4, "X"))
        parts.append(r)
    for k in range(5):  # pages frozen in mid-fall
        a = rng.uniform(0, 2 * math.pi)
        d = rng.uniform(0.3, 1.8)
        parts.append(dc.box("ERiftPage", (0.22, 0.3, 0.01), (math.cos(a) * d, math.sin(a) * d, rng.uniform(0.5, 2.2)), mm["paper"],
                            rot=(rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(0, 3.0))))
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = ec_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
