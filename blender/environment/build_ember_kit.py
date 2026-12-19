"""Ember Waste region kit (FP-11b) -> assets/environment/ENV_Waste_<Piece>.glb (static, pivot on the ground).

Region IV, the Ember Waste (documentation/gameplay/REGION_EMBER_WASTE.md §8.1): a volcanic desert over the
buried forges of the Brasswright Concord. Wind-cut sandstone, black basalt and obsidian, sun-baked temple
masonry, the brass wrecks of the Concord's machines, its forges and pipes, lava channels and bleached bones.

    Waste   dunes, a wind-cut rock spire, basalt columns, obsidian shards, temple walls (whole and ruined),
            a temple column and a fallen one, the gate arch, temple stairs, the sun pillar, a brass machine
            wreck, a great gear, a scatter of gears, a pipe run, the forge valve (switch model), the forge
            anvil, the forge furnace (shrine), a lava channel and a lava pool, a wyrm ribcage and skull,
            and a heat vent

It reuses the Ashmark kit's helpers, conventions and shared material library (build_ashmark_kit.py,
KIT_REFERENCE.md): metres, pivot on the ground at the piece centre, the front faces -Y in Blender (+Z in
Godot). New materials are "AM_*" library materials too, so the kit post-import script swaps them for the
library .tres. Nothing here is copied from another game: the shapes, the sun-wheel emblem and the materials
are the project's own. Run:
    .tools/bvenv/bin/python blender/environment/build_ember_kit.py [name-prefix ...]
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
from mathutils import Matrix, Vector  # noqa: E402

import build_ashmark_kit as ak  # noqa: E402  (also installs the one-segment kit bevel on dc.box)
import da_core as dc  # noqa: E402

M = dc.material
rock, rock_slab, export, arch_blocks = ak.rock, ak.rock_slab, ak.export, ak.arch_blocks
PIECES: dict = {}


def piece(name):
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def ew_mats():
    """The Ember Waste materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        sandstone=M("AM_Sandstone", (0.34, 0.235, 0.145), "ashlar", roughness=0.9, seed=801),
        sand_rock=M("AM_SandRock", (0.3, 0.185, 0.105), "rock", roughness=0.92, seed=802),
        basalt=M("AM_Basalt", (0.075, 0.07, 0.07), "rock", roughness=0.85, seed=803),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        sand=M("AM_Sand", (0.26, 0.175, 0.098), "plaster", roughness=1.0, seed=804),
        obsidian=M("AM_Obsidian", (0.03, 0.026, 0.032), "stone", metallic=0.2, roughness=0.12, seed=805),
        brass_worn=M("AM_BrassWorn", (0.5, 0.34, 0.14), "metal", metallic=0.85, roughness=0.5, seed=806),
        soot_iron=M("AM_SootIron", (0.09, 0.085, 0.08), "metal", metallic=0.7, roughness=0.7, seed=807),
        bone=M("AM_SunBone", (0.36, 0.31, 0.24), "bone", roughness=0.8, seed=808),
        sun_cloth=M("AM_SunCloth", (0.42, 0.13, 0.06), "cloth", roughness=0.95, seed=809),
        sun_marble=M("AM_SunMarble", (0.42, 0.34, 0.25), "plaster", roughness=0.6, seed=810),
        lava=M("AM_Lava", (0.9, 0.22, 0.03), "plain", emission=(1.0, 0.2, 0.02), emission_strength=7.0,
               textured=False),
        lava_cool=M("AM_LavaCool", (0.12, 0.03, 0.015), "plain", roughness=0.6, emission=(0.42, 0.05, 0.005),
                    emission_strength=3.0, textured=False),
        sun_gold=M("AM_SunGlyph", (0.9, 0.62, 0.2), "plain", roughness=0.3, emission=(1.0, 0.62, 0.18),
                   emission_strength=5.0, textured=False),
    )


# ============================================================================= helpers
def sand_cap(obj, mm, thresh=0.72):
    """Wind-blown sand settles on the faces of `obj` that look up (a second material slot)."""
    obj.data.materials.append(mm["sand"])
    k = len(obj.data.materials) - 1
    for p in obj.data.polygons:
        if p.normal.z > thresh:
            p.material_index = k
    return obj


def mound(name, m, rx, ry, h, seed, nr=6, ns=16, skew=0.35):
    """A soft mound on a polar grid whose height falls smoothly to zero at its rim, so it melts into the
    ground; `skew` leans the crest towards -Y (wind-banked)."""
    rng = np.random.default_rng(seed)
    bm = bmesh.new()
    top = bm.verts.new((0, -skew * ry * 0.4, h))
    rings = []
    for i in range(1, nr + 1):
        t = i / nr
        ring = []
        for k in range(ns):
            a = 2 * math.pi * k / ns
            wob = 1.0 + 0.12 * math.sin(a * 3 + seed) + rng.normal(0, 0.03)
            x, y = math.cos(a) * rx * t * wob, math.sin(a) * ry * t * wob
            fall = (1 - t * t) ** 1.6
            z = h * fall * (1 + skew * (-math.sin(a)) * t) - 0.04 * t
            ring.append(bm.verts.new((x, y, max(z, -0.04))))
        rings.append(ring)
    for k in range(ns):
        bm.faces.new((top, rings[0][k], rings[0][(k + 1) % ns]))
    for a_r, b_r in zip(rings, rings[1:]):
        for k in range(ns):
            j = (k + 1) % ns
            bm.faces.new((a_r[k], b_r[k], b_r[j], a_r[j]))
    o = dc.mesh_object(name, bm, m)
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 0.8)
    return o


def drift(name, mm, x, y, rx, ry, h, seed, rot=0.0):
    """A low sand drift banked against something: a soft mound that melts into the ground."""
    d = mound(name, mm["sand"], rx, ry, h, seed)
    d.data.transform(Matrix.Translation((x, y, 0)) @ Matrix.Rotation(rot, 4, "Z"))
    return d


def strata_lathe(name, m, profile, seed, segs=14, band=0.09, freq=3.4, amount=0.06):
    """A wind-cut rock body: a lathe whose rings bulge and pinch in horizontal bands (hard and soft strata),
    then roughened."""
    o = dc.lathe(name, profile, m, segments=segs, cap_top=True)
    rng = np.random.default_rng(seed)
    ph = rng.uniform(0, 6.28)
    for v in o.data.vertices:
        z = v.co.z
        s = 1.0 + band * math.sin(z * freq + ph) + band * 0.5 * math.sin(z * freq * 2.3 + ph * 1.7)
        v.co.x *= s
        v.co.y *= s
    dc.displace(o, amount, seed + 1, 1.6)
    dc.box_uv(o, 0.5)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def ring_prism(name, m, outer, inner, z0, z1):
    """Extrudes an annulus (outer and inner outlines with the same point count, XY) from z0 to z1."""
    bm = bmesh.new()
    n = len(outer)
    ob = [bm.verts.new((x, y, z0)) for x, y in outer]
    ot = [bm.verts.new((x, y, z1)) for x, y in outer]
    ib = [bm.verts.new((x, y, z0)) for x, y in inner]
    it = [bm.verts.new((x, y, z1)) for x, y in inner]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ob[i], ob[j], ot[j], ot[i]))
        bm.faces.new((it[i], it[j], ib[j], ib[i]))
        bm.faces.new((ot[i], ot[j], it[j], it[i]))
        bm.faces.new((ib[i], ib[j], ob[j], ob[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = dc.mesh_object(name, bm, m)
    dc.box_uv(o, 1.0)
    return o


def gear(name, m, r, teeth, thick, hole=0.25, tooth=0.14, spokes=0, hub=None):
    """A gear wheel lying in the XY plane (axis Z, centred on z=0): toothed rim, optional spokes and hub.
    Returns a list of objects."""
    n = teeth * 4
    outer, inner = [], []
    rim_in = r - tooth - max(0.12, r * 0.16) if spokes else hole
    for i in range(n):
        a = 2 * math.pi * i / n
        rr = r if (i % 4) in (1, 2) else r - tooth
        outer.append((math.cos(a) * rr, math.sin(a) * rr))
        inner.append((math.cos(a) * rim_in, math.sin(a) * rim_in))
    parts = [ring_prism(name, m, outer, inner, -thick / 2, thick / 2)]
    if spokes:
        hr = hole + 0.12 if hub is None else hub
        for k in range(spokes):
            a = 2 * math.pi * k / spokes
            ln = rim_in - hr + 0.05
            c = (math.cos(a) * (hr + ln / 2), math.sin(a) * (hr + ln / 2), 0)
            parts.append(dc.box(name + "Spoke", (ln, max(0.08, r * 0.1), thick * 0.7), c, m, rot=(0, 0, a)))
        hub_o = dc.lathe(name + "Hub", [(hole, -thick * 0.6), (hr, -thick * 0.6), (hr, thick * 0.6), (hole, thick * 0.6)],
                         m, segments=12)
        parts.append(hub_o)
    return parts


def orient(parts, m4):
    for o in parts:
        o.data.transform(m4)
    return parts


def sun_wheel(name, m, r, center, segs=12, rays=8, y_face=True):
    """The Concord's sun-wheel emblem: a disc with a ring of tapering rays, facing -Y (glowing glyph)."""
    parts = []
    disc = dc.cone(name + "Disc", r * 0.45, r * 0.45, 0.06, (0, 0, 0), m, segs=segs)
    parts.append(disc)
    for k in range(rays):
        a = 2 * math.pi * k / rays
        parts.append(dc.box(name + "Ray", (r * 0.5, r * 0.12, 0.05), (math.cos(a) * r * 0.72, math.sin(a) * r * 0.72, 0), m,
                            rot=(0, 0, a), taper=None))
    rot = Matrix.Rotation(math.pi / 2, 4, "X") if y_face else Matrix.Identity(4)
    return orient(parts, Matrix.Translation(center) @ rot)


# ============================================================================= desert rock
@piece("Waste_Dune")
def waste_dune(mm):
    """A crescent dune bank, 9 × 5 m, 1.3 m at the crest (walk-over dressing: the ground continues under it)."""
    bm = bmesh.new()
    nx, ny = 18, 10
    rng = np.random.default_rng(1301)
    vs = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            u, v = i / nx * 2 - 1, j / ny * 2 - 1
            x, y = u * 4.5, v * 2.5 + 0.9 * (u * u)  # crescent: the horns bend back
            # windward slope rises gently from -Y, the slip face drops steeply behind the crest
            t = (v + 1) / 2
            prof = (t / 0.7) ** 1.4 if t < 0.7 else max(0.0, 1 - ((t - 0.7) / 0.3) ** 0.8)
            h = 1.3 * prof * max(0.0, 1 - u * u) ** 0.8 + rng.normal(0, 0.015)
            row.append(bm.verts.new((x, y, max(h, 0.0) - 0.04)))
        vs.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))  # counter-clockwise: faces up
    o = dc.mesh_object("WDune", bm, mm["sand"])
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 0.35)
    parts = [o]
    for k in range(3):  # a few stones poking through the windward slope
        s = rock("WDuneStone", mm["sand_rock"], 0.25 + 0.1 * k, 1302 + k, 0.5)
        s.data.transform(Matrix.Translation((-2.6 + k * 2.4, -1.6 + 0.3 * k, -0.06)))
        parts.append(s)
    return parts


@piece("Waste_Rock_Spire")
def waste_rock_spire(mm):
    """A wind-cut sandstone spire (hoodoo), 6.5 m: a banded column on a scree skirt, capped by a harder slab."""
    rng = np.random.default_rng(1313)
    parts = []
    # stacked strata, each a craggy block, narrowing up the waist and flaring at a harder cap band
    z = 0.0
    widths = [2.5, 2.2, 1.8, 1.45, 1.25, 1.2, 1.55, 1.75]
    for k, w in enumerate(widths):
        bh = 0.85 if k < len(widths) - 1 else 0.7
        sl = rock_slab("WSpire", mm["sand_rock"], (w * rng.uniform(0.92, 1.05), w * rng.uniform(0.8, 0.95), bh + 0.12),
                       1311 + k * 7, 0.12 + 0.03 * (k % 2), 1.5, levels=2)
        sl.data.transform(Matrix.Translation((rng.normal(0, 0.06) + 0.04 * k, rng.normal(0, 0.05), z)) @ Matrix.Rotation(rng.uniform(0, 3), 4, "Z"))
        parts.append(sand_cap(sl, mm, 0.8))
        z += bh
    for k in range(6):
        a = rng.uniform(0, 2 * math.pi)
        r = rock("WSpireScree", mm["sand_rock"], rng.uniform(0.28, 0.6), 1314 + k, 0.55)
        r.data.transform(Matrix.Translation((math.cos(a) * 1.9, math.sin(a) * 1.7, -0.05)))
        parts.append(r)
    parts.append(drift("WSpireDrift", mm, 0.4, -1.4, 2.4, 1.1, 0.45, 1320))
    return parts


@piece("Waste_Basalt_Columns")
def waste_basalt_columns(mm):
    """A cluster of hexagonal basalt columns, 1.2–4 m, tops dusted with sand; 3.6 × 3 m."""
    rng = np.random.default_rng(1331)
    parts = []
    spots = [(0, 0, 4.0), (0.85, 0.1, 3.3), (-0.8, 0.3, 3.6), (0.4, 0.8, 2.6), (-0.4, -0.75, 2.2), (0.5, -0.75, 1.6),
             (-1.4, -0.3, 1.3), (1.5, 0.75, 1.9), (-0.2, 1.4, 1.5)]
    for k, (x, y, h) in enumerate(spots):
        r = rng.uniform(0.42, 0.5)
        tilt = (rng.normal(0, 0.03), rng.normal(0, 0.03), rng.uniform(0, 1.0))
        c = dc.cone("WBasalt", r, r * 0.96, h, (0, 0, h / 2), mm["basalt"], segs=6)
        for v in c.data.vertices:  # a chipped, slanted top
            if v.co.z > h / 2 - 0.01:
                v.co.z = h + rng.uniform(-0.12, 0.05) + v.co.x * rng.uniform(-0.15, 0.15)
        dc.displace(c, 0.015, 1332 + k, 3.0)
        c.data.transform(Matrix.Translation((x, y, 0)) @ dc._euler_m(tilt))
        dc.box_uv(c, 0.7)
        parts.append(sand_cap(c, mm, 0.8))
    for k in range(4):
        r = rock("WBasaltRubble", mm["basalt"], rng.uniform(0.25, 0.45), 1345 + k, 0.6)
        a = rng.uniform(0, 6.28)
        r.data.transform(Matrix.Translation((math.cos(a) * 1.9, math.sin(a) * 1.6, -0.04)))
        parts.append(r)
    parts.append(drift("WBasaltDrift", mm, -0.6, -1.5, 1.8, 0.8, 0.35, 1350))
    return parts


@piece("Waste_Obsidian_Shards")
def waste_obsidian_shards(mm):
    """Glassy obsidian shards bursting from a basalt mound, 2.6 m high; they catch the forge light."""
    rng = np.random.default_rng(1361)
    parts = [rock("WObsBase", mm["basalt"], 1.0, 1362, 0.45, amount=0.2)]
    for k in range(8):
        a = rng.uniform(0, 2 * math.pi)
        lean = rng.uniform(0.15, 0.6)
        h = rng.uniform(0.9, 2.5) * (1.0 if k else 1.1)
        r = rng.uniform(0.14, 0.3)
        c = dc.cone("WObsShard", r, 0.0, h, (0, 0, h / 2), mm["obsidian"], segs=5)
        for v in c.data.vertices:  # faceted, uneven
            v.co.x += rng.normal(0, r * 0.15)
            v.co.y += rng.normal(0, r * 0.15)
        d = rng.uniform(0.0, 0.6)
        c.data.transform(Matrix.Translation((math.cos(a) * d, math.sin(a) * d, 0.2)) @ Matrix.Rotation(a, 4, "Z")
                         @ Matrix.Rotation(lean, 4, "Y"))
        parts.append(c)
    return parts


# ============================================================================= sun-temple masonry
def temple_frieze(name, mm, x0, x1, z, y):
    """A frieze band of sun glyphs: small glowing discs between carved stone blocks."""
    parts = [dc.box(name + "Band", (x1 - x0, 0.2, 0.55), ((x0 + x1) / 2, y, z), mm["sun_marble"])]
    n = max(2, int((x1 - x0) / 1.2))
    for k in range(n):
        x = x0 + (k + 0.5) * (x1 - x0) / n
        parts.append(dc.cone(name + "Glyph", 0.16, 0.16, 0.04, (x, y - 0.11, z), mm["sun_gold"], segs=8,
                             rot=(math.pi / 2, 0, 0)))
    return parts


@piece("Waste_Temple_Wall")
def waste_temple_wall(mm):
    """A sun-temple wall, 6 m long, 4.2 m high, 1.2 m deep: sandstone courses, a sun-glyph frieze, a cornice and
    sand banked at its foot."""
    rng = np.random.default_rng(1401)
    parts = [dc.box("WTWall", (6.0, 1.2, 3.6), (0, 0, 1.8), mm["sandstone"])]
    dc.box_uv(parts[0], 0.5)
    parts.append(dc.box("WTWallPlinth", (6.2, 1.4, 0.5), (0, 0, 0.25), mm["sandstone"], bevel=0.04))
    parts += temple_frieze("WTWall", mm, -2.9, 2.9, 3.35, -0.62)
    parts.append(sand_cap(dc.box("WTWallCornice", (6.3, 1.5, 0.35), (0, 0, 3.85), mm["sandstone"], bevel=0.05), mm))
    for k in range(5):  # weathered blocks stand proud, a few chipped
        x = -2.4 + k * 1.2 + rng.normal(0, 0.1)
        z = rng.uniform(0.9, 2.6)
        parts.append(dc.box("WTWallBlock", (rng.uniform(0.6, 1.1), 0.12, rng.uniform(0.35, 0.5)), (x, -0.62, z),
                            mm["sandstone"], bevel=0.03))
    parts.append(drift("WTWallDrift", mm, 0.8, -0.9, 2.6, 0.9, 0.7, 1402))
    parts.append(drift("WTWallDrift", mm, -2.4, 0.8, 1.6, 0.7, 0.45, 1403))
    return parts


@piece("Waste_Temple_Wall_Ruin")
def waste_temple_wall_ruin(mm):
    """A broken temple wall 6 m long: a 3.2 m stub on the west, a 1.4 m stump on the east, a walkable 2 m gap
    choked with fallen blocks and sand."""
    rng = np.random.default_rng(1411)
    parts = []
    west = dc.box("WTRuin", (2.2, 1.2, 3.2), (-1.9, 0, 1.6), mm["sandstone"])
    for v in west.data.vertices:  # a broken, slanted top
        if v.co.z > 3.0:
            v.co.z -= (v.co.x + 1.9) * 0.6 + rng.uniform(0, 0.2)
    parts.append(west)
    east = dc.box("WTRuin", (1.6, 1.2, 1.4), (2.2, 0, 0.7), mm["sandstone"])
    parts.append(east)
    parts += temple_frieze("WTRuin", mm, -2.9, -1.0, 2.5, -0.62)[:2]
    for k in range(5):
        b = dc.box("WTRuinBlock", (rng.uniform(0.6, 0.9), rng.uniform(0.5, 0.8), rng.uniform(0.35, 0.5)),
                   (rng.uniform(-0.6, 1.2), rng.uniform(-1.8, -0.8), 0.22), mm["sandstone"], bevel=0.04,
                   rot=(rng.normal(0, 0.15), rng.normal(0, 0.15), rng.uniform(0, 3.0)))
        parts.append(b)
    for o in (west, east):
        sand_cap(o, mm)
        dc.box_uv(o, 0.5)
    parts.append(drift("WTRuinDrift", mm, 0.3, -0.4, 1.6, 1.4, 0.35, 1412))
    return parts


def temple_column(name, mm, height, seed, broken=False):
    """A temple column: square plinth, banded shaft of drums with a palm-leaf capital and the sun-wheel."""
    rng = np.random.default_rng(seed)
    parts = [dc.box(name + "Plinth", (1.6, 1.6, 0.5), (0, 0, 0.25), mm["sandstone"], bevel=0.05)]
    top = height - (0.0 if broken else 1.0)
    z = 0.5
    k = 0
    while z < top - 0.2:
        dh = min(rng.uniform(0.9, 1.2), top - z)
        r = 0.55 - 0.03 * k / 4
        d = dc.lathe(name + "Drum", [(r, 0), (r * 1.02, dh * 0.08), (r, dh * 0.14), (r * 0.98, dh - 0.04)],
                     mm["sandstone"], segments=16, center=(rng.normal(0, 0.02), rng.normal(0, 0.02), z), cap_top=True)
        dc.displace(d, 0.02, seed + k, 3.0)
        parts.append(d)
        z += dh
        k += 1
    if broken:
        cap = rock("WColBreak", mm["sandstone"], 0.55, seed + 9, 0.45)
        cap.data.transform(Matrix.Translation((0, 0, top - 0.2)))
        parts.append(sand_cap(cap, mm, 0.6))
    else:
        cap = dc.lathe(name + "Cap", [(0.5, 0), (0.58, 0.3), (0.74, 0.65), (0.78, 0.8)], mm["sandstone"], segments=16,
                       center=(0, 0, top), cap_top=True)
        parts.append(cap)
        for k in range(8):  # palm-leaf ribs round the capital
            a = 2 * math.pi * k / 8
            parts.append(dc.box(name + "Leaf", (0.12, 0.08, 0.6), (math.cos(a) * 0.62, math.sin(a) * 0.62, top + 0.4),
                                mm["sandstone"], rot=(math.sin(a) * 0.5, -math.cos(a) * 0.5, 0)))
        parts.append(sand_cap(dc.box(name + "Abacus", (1.45, 1.45, 0.2), (0, 0, top + 0.9), mm["sandstone"], bevel=0.03),
                              mm))
        parts += sun_wheel(name + "Sun", mm["sun_gold"], 0.42, (0, -0.68, top - 0.45))
    return parts


@piece("Waste_Temple_Column")
def waste_temple_column(mm):
    """A sun-temple column, 5.6 m: drums, palm-leaf capital, a glowing sun-wheel on its face."""
    parts = temple_column("WCol", mm, 5.6, 1421)
    parts.append(drift("WColDrift", mm, 0.3, -0.7, 1.3, 0.7, 0.4, 1422))
    return parts


@piece("Waste_Temple_Column_Fallen")
def waste_temple_column_fallen(mm):
    """A toppled column: three drums along X, half sunk in the sand, the capital at the east end; 6 m."""
    rng = np.random.default_rng(1431)
    parts = []
    x = -2.8
    for k in range(3):
        ln = rng.uniform(1.2, 1.5)
        d = dc.lathe("WColF", [(0.55, 0.0), (0.56, ln * 0.1), (0.54, ln)], mm["sandstone"], segments=16, cap_top=True)
        d.data.transform(Matrix.Translation((x, rng.normal(0, 0.1), 0.38)) @ Matrix.Rotation(math.pi / 2 + rng.normal(0, 0.06), 4, "Y")
                         @ Matrix.Rotation(rng.normal(0, 0.2), 4, "X"))
        parts.append(sand_cap(d, mm, 0.85))
        x += ln + 0.1
    cap = dc.lathe("WColFCap", [(0.5, 0), (0.62, 0.3), (0.9, 0.7), (0.95, 0.8)], mm["sandstone"], segments=16, cap_top=True)
    cap.data.transform(Matrix.Translation((x + 0.1, 0.1, 0.5)) @ Matrix.Rotation(math.pi / 2 + 0.25, 4, "Y"))
    parts.append(cap)
    parts.append(drift("WColFDrift", mm, -0.6, -0.55, 3.2, 0.8, 0.45, 1432))
    parts.append(drift("WColFDrift", mm, 0.8, 0.65, 2.4, 0.7, 0.35, 1433))
    return parts


@piece("Waste_Gate_Arch")
def waste_gate_arch(mm):
    """The sun-temple gateway: two massive pylons and a lintel with the sun-wheel, 5 m clear passage, 6.6 m high."""
    parts = []
    for x in (-3.6, 3.6):
        p = dc.box("WGatePylon", (2.2, 1.8, 5.0), (x, 0, 2.5), mm["sandstone"], taper=(0.85, 0.85))
        dc.box_uv(p, 0.5)
        parts.append(p)
        parts.append(dc.box("WGateBase", (2.5, 2.1, 0.5), (x, 0, 0.25), mm["sandstone"], bevel=0.05))
        parts += temple_frieze("WGate", mm, x - 0.8, x + 0.8, 3.9, -0.83)
    lintel = dc.box("WGateLintel", (9.4, 1.9, 1.1), (0, 0, 5.55), mm["sandstone"], bevel=0.05)
    dc.box_uv(lintel, 0.5)
    parts.append(lintel)
    parts.append(dc.box("WGateCornice", (9.9, 2.3, 0.3), (0, 0, 6.25), mm["sandstone"], bevel=0.05, taper=(0.97, 0.9)))
    parts.append(sand_cap(dc.box("WGateCrown", (5.0, 1.4, 0.45), (0, 0.1, 6.62), mm["sandstone"], bevel=0.04, taper=(0.8, 0.9)),
                          mm))
    for x in (-3.6, 3.6):  # recessed panels on the pylon faces
        parts.append(dc.box("WGatePanel", (1.1, 0.08, 2.6), (x, -0.86, 2.2), mm["sun_marble"], bevel=0.02))
    parts += sun_wheel("WGateSun", mm["sun_gold"], 0.75, (0, -1.04, 5.6))
    parts.append(drift("WGateDrift", mm, -3.9, -1.4, 1.8, 0.9, 0.55, 1441))
    parts.append(drift("WGateDrift", mm, 4.2, 1.2, 1.4, 0.8, 0.4, 1442))
    return parts


@piece("Waste_Temple_Stairs")
def waste_temple_stairs(mm):
    """Six broad temple steps, 5 m wide, rising 1.5 m over 3 m to the north (+Y in Blender, −Z in Godot), sand in
    the corners."""
    parts = []
    for k in range(6):
        s = dc.box("WStep", (5.0, 3.0 - k * 0.5, 0.25), (0, (k * 0.5) / 2, 0.125 + k * 0.25), mm["sandstone"], bevel=0.02)
        dc.box_uv(s, 0.6)
        parts.append(s)
    for x in (-2.7, 2.7):
        parts.append(sand_cap(dc.box("WStepCheek", (0.4, 3.0, 1.7), (x, 0, 0.85), mm["sandstone"], bevel=0.04), mm))
    parts.append(drift("WStepDrift", mm, -2.1, -1.2, 0.8, 0.6, 0.35, 1451))
    return parts


@piece("Waste_Sun_Pillar")
def waste_sun_pillar(mm):
    """The sun pillar of the Concord's temple (the region's switch and lore model): a tapering four-sided pillar
    of pale stone, glyph columns glowing gold, crowned by a brass sun-wheel; 5.4 m."""
    parts = [dc.box("WSunBase", (1.8, 1.8, 0.4), (0, 0, 0.2), mm["sandstone"], bevel=0.05),
             dc.box("WSunBase2", (1.4, 1.4, 0.3), (0, 0, 0.55), mm["sandstone"], bevel=0.04)]
    shaft = dc.box("WSunShaft", (0.95, 0.95, 3.6), (0, 0, 2.5), mm["sun_marble"], taper=(0.72, 0.72))
    dc.box_uv(shaft, 0.8)
    parts.append(shaft)
    for k in range(6):
        z = 1.1 + k * 0.5
        half = 0.475 - (z - 0.7) / 3.6 * 0.133
        parts.append(dc.box("WSunGlyph", (0.36 - k * 0.025, 0.04, 0.16), (0, -half - 0.01, z), mm["sun_gold"]))
        parts.append(dc.box("WSunGlyph", (0.04, 0.36 - k * 0.025, 0.16), (half + 0.01, 0, z), mm["sun_gold"]))
    parts.append(dc.box("WSunCollar", (0.8, 0.8, 0.18), (0, 0, 4.36), mm["brass_worn"], bevel=0.03))
    wheel = gear("WSunWheel", mm["brass_worn"], 0.75, 12, 0.12, hole=0.1, tooth=0.12, spokes=6, hub=0.22)
    orient(wheel, Matrix.Translation((0, 0, 4.95)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts += wheel
    parts.append(dc.sphere("WSunOrb", 0.2, (0, -0.02, 4.95), mm["sun_gold"], segs=12, rings=8))
    parts.append(drift("WSunDrift", mm, 0.6, -0.9, 1.1, 0.6, 0.3, 1461))
    return parts


# ============================================================================= the Concord's machines
@piece("Waste_Brass_Wreck")
def waste_brass_wreck(mm):
    """The wreck of a Concord walker-engine half buried in sand: a riveted brass boiler-body on its side, a
    snapped leg, a gear train spilling from a torn panel and a dead furnace eye; 5.5 × 3 m, 2.6 m high."""
    rng = np.random.default_rng(1501)
    parts = []
    # the boiler-body, built along its own axis (Z) and then laid on its side: the bands, the rivets and the
    # furnace eye follow it
    shell = []
    body = dc.lathe("WWreckBody", [(0.0, -1.8), (0.9, -1.75), (1.25, -1.2), (1.3, 0.6), (1.15, 1.4), (0.7, 1.8), (0.0, 1.85)],
                    mm["brass_worn"], segments=16)
    dc.displace(body, 0.025, 1502, 1.5)  # dented plates
    for p in body.data.polygons:
        p.use_smooth = True
    shell.append(body)
    for k, z in enumerate((-1.25, -0.4, 0.45, 1.3)):  # riveted iron straps
        r = 1.31 if z < 1.0 else 1.2
        shell.append(dc.lathe("WWreckBand", [(r, z - 0.08), (r + 0.05, z), (r, z + 0.08)], mm["soot_iron"], segments=16))
        for j in range(8):
            a = 2 * math.pi * (j + 0.5 * (k % 2)) / 8
            shell.append(dc.sphere("WWreckRivet", 0.045, (math.cos(a) * (r + 0.05), math.sin(a) * (r + 0.05), z), mm["soot_iron"],
                                   segs=5, rings=3))
    # the furnace eye at the head end: a soot-iron port with a last ember
    shell.append(dc.lathe("WWreckPort", [(0.0, 1.8), (0.48, 1.8), (0.5, 1.95), (0.4, 2.0)], mm["soot_iron"], segments=14))
    shell.append(dc.cone("WWreckEmber", 0.32, 0.32, 0.03, (0, 0, 2.0), mm["lava"], segs=10))
    orient(shell, Matrix.Translation((0, 0, 1.05)) @ Matrix.Rotation(0.2, 4, "X") @ Matrix.Rotation(math.pi / 2 - 0.12, 4, "Y"))
    parts += shell
    # a torn panel spilling gears
    for k, (x, y, z, r) in enumerate(((0.1, -1.4, 0.55, 0.5), (0.8, -1.55, 0.3, 0.35), (-0.5, -1.7, 0.2, 0.3))):
        g = gear("WWreckGear", mm["brass_worn"] if k != 1 else mm["soot_iron"], r, 10 + k * 2, 0.1, hole=0.07,
                 tooth=0.08, spokes=4 if r > 0.4 else 0)
        orient(g, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rng.uniform(0.6, 1.3), 4, "X") @ Matrix.Rotation(rng.uniform(0, 1), 4, "Z"))
        parts += g
    # the snapped leg: thigh piston, knee joint, foot
    parts.append(dc.tube("WWreckThigh", [(-1.5, 0.9, 1.1), (-2.2, 1.4, 0.6)], [0.24, 0.2], mm["brass_worn"], sides=10))
    parts.append(dc.sphere("WWreckKnee", 0.3, (-2.25, 1.45, 0.55), mm["soot_iron"], segs=10, rings=6))
    parts.append(dc.tube("WWreckShin", [(-2.3, 1.5, 0.5), (-2.4, 2.4, 0.25)], [0.16, 0.14], mm["soot_iron"], sides=8))
    parts.append(dc.box("WWreckFoot", (0.8, 0.5, 0.25), (-2.45, 2.55, 0.12), mm["brass_worn"], bevel=0.04, rot=(0, 0, 0.3)))
    parts.append(dc.tube("WWreckPipe", [(1.2, 0.8, 2.0), (1.7, 1.2, 2.4), (2.4, 1.3, 1.9)], [0.09, 0.09, 0.09], mm["soot_iron"],
                         sides=8))
    parts.append(drift("WWreckDrift", mm, -0.4, 0.4, 2.8, 1.6, 0.6, 1503))
    parts.append(drift("WWreckDrift", mm, 1.9, 1.1, 1.3, 1.0, 0.45, 1504, 0.5))
    return parts


@piece("Waste_Gear_Giant")
def waste_gear_giant(mm):
    """A giant brass gear-wheel, 4.4 m across, stood on edge and half sunk in the sand, an iron axle through it."""
    parts = gear("WGear", mm["brass_worn"], 2.2, 22, 0.42, hole=0.3, tooth=0.26, spokes=6, hub=0.55)
    orient(parts, Matrix.Translation((0, 0, 1.6)) @ Matrix.Rotation(0.12, 4, "Y") @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts.append(dc.tube("WGearAxle", [(0.2, -0.9, 1.62), (-0.1, 0.9, 1.55)], [0.26, 0.26], mm["soot_iron"], sides=10))
    parts.append(drift("WGearDrift", mm, 0, -0.1, 2.7, 1.3, 0.75, 1511))
    return parts


@piece("Waste_Gears_Scatter")
def waste_gears_scatter(mm):
    """Gears, plates and bolts strewn on the sand, 2.4 m across (walk-through dressing)."""
    rng = np.random.default_rng(1521)
    parts = []
    for k in range(6):
        r = rng.uniform(0.18, 0.45)
        g = gear("WScatGear", mm["brass_worn"] if k % 3 else mm["soot_iron"], r, int(8 + r * 20), 0.06, hole=r * 0.25,
                 tooth=r * 0.18, spokes=4 if r > 0.35 else 0)
        orient(g, Matrix.Translation((rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0), 0.04 + rng.uniform(0, 0.08)))
               @ Matrix.Rotation(rng.normal(0, 0.25), 4, "X") @ Matrix.Rotation(rng.uniform(0, 6.28), 4, "Z"))
        parts += g
    for k in range(3):
        parts.append(dc.box("WScatPlate", (rng.uniform(0.4, 0.7), rng.uniform(0.3, 0.5), 0.03),
                            (rng.uniform(-1.0, 1.0), rng.uniform(-1.0, 1.0), 0.03), mm["brass_worn"],
                            rot=(rng.normal(0, 0.2), rng.normal(0, 0.2), rng.uniform(0, 6.28))))
    parts.append(drift("WScatDrift", mm, 0.3, 0.2, 1.1, 0.7, 0.15, 1522))
    return parts


@piece("Waste_Pipes")
def waste_pipes(mm):
    """A run of the Concord's steam pipes, 6 m along X on iron trestles: two brass mains with flanges and an
    elbow diving into the ground."""
    parts = []
    for k, (y, z, r) in enumerate(((-0.25, 1.1, 0.24), (0.35, 1.35, 0.17))):
        m = mm["brass_worn"] if k == 0 else mm["soot_iron"]
        parts.append(dc.tube("WPipeMain", [(-3.0, y, z), (2.4, y, z)], [r, r], m, sides=12))
        for x in (-2.4, -0.8, 0.8, 2.2):
            parts.append(dc.tube("WPipeFlange", [(x - 0.06, y, z), (x + 0.06, y, z)], [r * 1.3, r * 1.3], mm["soot_iron"], sides=12))
        # an elbow into the ground at the east end
        parts.append(dc.tube("WPipeElbow", [(2.4, y, z), (2.85, y, z - 0.15), (3.0, y, z - 0.6), (3.0, y, -0.1)],
                             [r, r, r, r], m, sides=12))
    for x in (-2.2, 0.0, 2.0):  # trestles
        for y in (-0.55, 0.65):
            parts.append(dc.box("WPipeLeg", (0.12, 0.12, 1.4), (x, y, 0.7), mm["soot_iron"], rot=(0.15 if y < 0 else -0.15, 0, 0)))
        parts.append(dc.box("WPipeSaddle", (0.18, 1.4, 0.12), (x, 0.05, 0.86), mm["soot_iron"]))
    # a little valve wheel on top of the main and a jet of escaping steam stain
    wheel = gear("WPipeWheel", mm["soot_iron"], 0.22, 6, 0.04, hole=0.03, tooth=0.03, spokes=3, hub=0.05)
    orient(wheel, Matrix.Translation((-1.6, -0.25, 1.58)))
    parts += wheel
    parts.append(dc.tube("WPipeStem", [(-1.6, -0.25, 1.32), (-1.6, -0.25, 1.56)], [0.03, 0.03], mm["soot_iron"], sides=6))
    parts.append(drift("WPipeDrift", mm, 0.6, -0.8, 2.2, 0.7, 0.35, 1531))
    return parts


@piece("Waste_Valve")
def waste_valve(mm):
    """The forge valve (the switch model, "Close the valve"): a great iron hand-wheel on a brass standpipe that
    dives into the ground, with a gauge and a glowing pressure glass; 2.3 m."""
    parts = [dc.box("WValveBase", (1.2, 1.0, 0.3), (0, 0, 0.15), mm["sandstone"], bevel=0.04),
             dc.lathe("WValvePipe", [(0.26, 0.3), (0.26, 1.4), (0.34, 1.45), (0.34, 1.6), (0.2, 1.65)], mm["brass_worn"],
                      segments=14, cap_top=True)]
    parts.append(dc.lathe("WValveFlange", [(0.38, 0.3), (0.38, 0.42), (0.26, 0.44)], mm["soot_iron"], segments=14))
    wheel = gear("WValveWheel", mm["soot_iron"], 0.62, 8, 0.08, hole=0.05, tooth=0.05, spokes=4, hub=0.1)
    orient(wheel, Matrix.Translation((0, 0, 1.92)))  # the wheel lies flat on the spindle top
    parts += wheel
    parts.append(dc.tube("WValveSpindle", [(0, 0, 1.6), (0, 0, 2.0)], [0.05, 0.05], mm["brass_worn"], sides=8))
    parts.append(dc.lathe("WValveGauge", [(0.0, 0.0), (0.17, 0.0), (0.17, 0.08), (0.0, 0.09)], mm["brass_worn"], segments=12))
    parts[-1].data.transform(Matrix.Translation((0, -0.28, 1.1)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts.append(dc.cone("WValveGlass", 0.12, 0.12, 0.02, (0, -0.37, 1.1), mm["sun_gold"], segs=10, rot=(math.pi / 2, 0, 0)))
    parts.append(dc.tube("WValveSide", [(0.25, 0, 0.8), (0.6, 0, 0.8), (0.7, 0, 0.4), (0.7, 0, -0.05)], [0.1, 0.1, 0.1, 0.1],
                         mm["brass_worn"], sides=8))
    parts.append(drift("WValveDrift", mm, -0.5, -0.6, 0.8, 0.5, 0.25, 1541))
    return parts


@piece("Waste_Forge_Anvil")
def waste_forge_anvil(mm):
    """The forge anvil of the Underforge: a horned soot-iron anvil on a basalt block, a sledge leaning on it and
    tongs; 2.2 × 1.4 m, 1.5 m high."""
    parts = [rock_slab("WAnvilBlock", mm["basalt"], (1.4, 1.0, 0.75), 1551, 0.06, 2.0, levels=2)]
    a = 0.75
    parts.append(dc.box("WAnvilFoot", (1.0, 0.6, 0.18), (0, 0, a + 0.09), mm["soot_iron"], bevel=0.03, taper=(0.75, 0.8)))
    parts.append(dc.box("WAnvilWaist", (0.5, 0.36, 0.3), (0, 0, a + 0.33), mm["soot_iron"], bevel=0.03))
    parts.append(dc.box("WAnvilFace", (1.0, 0.44, 0.22), (0.05, 0, a + 0.59), mm["soot_iron"], bevel=0.03))
    horn = dc.cone("WAnvilHorn", 0.2, 0.02, 0.6, (0.82, 0, a + 0.6), mm["soot_iron"], segs=10, rot=(0, math.pi / 2, 0))
    horn.data.transform(Matrix.Translation((0, 0, 0)))
    parts.append(horn)
    parts.append(dc.box("WAnvilHeel", (0.2, 0.36, 0.16), (-0.52, 0, a + 0.62), mm["soot_iron"], bevel=0.02))
    # a glowing billet on the face
    parts.append(dc.box("WAnvilBillet", (0.42, 0.1, 0.06), (0.05, 0.02, a + 0.73), mm["lava"]))
    # the sledge leaning against the block
    parts.append(dc.tube("WAnvilHaft", [(-0.9, -0.62, 0.0), (-0.75, -0.55, 1.15)], [0.04, 0.035], mm["timber"], sides=6))
    parts.append(dc.box("WAnvilHammer", (0.36, 0.18, 0.18), (-0.75, -0.55, 1.2), mm["soot_iron"], bevel=0.03))
    parts.append(dc.tube("WAnvilTongs", [(0.4, -0.55, 0.76), (0.0, -0.4, 0.77), (-0.4, -0.3, 0.76)], [0.025, 0.02, 0.02],
                         mm["soot_iron"], sides=5))
    return parts


@piece("Waste_Forge_Furnace")
def waste_forge_furnace(mm):
    """A Concord forge furnace (the hub shrine): a domed basalt-and-brick kiln with a glowing mouth, a brass hood
    and flue, bellows at its side; 2.8 m, 2.4 m across. Put a FORGE light at its mouth."""
    parts = []
    body = dc.lathe("WFurnBody", [(1.2, 0.0), (1.2, 0.9), (1.05, 1.6), (0.7, 2.1), (0.35, 2.3)], mm["basalt"], segments=16,
                    cap_top=True)
    dc.displace(body, 0.03, 1561, 2.5)
    parts.append(body)
    parts.append(dc.lathe("WFurnBand", [(1.23, 0.85), (1.27, 0.9), (1.23, 0.95)], mm["brass_worn"], segments=16))
    parts.append(dc.lathe("WFurnBand", [(1.08, 1.5), (1.12, 1.55), (1.08, 1.6)], mm["brass_worn"], segments=16))
    # the mouth: an arched opening with a glowing bed of coals
    parts.append(dc.box("WFurnMouthRim", (0.95, 0.25, 0.85), (0, -1.12, 0.62), mm["sandstone"], bevel=0.04))
    parts.append(dc.box("WFurnMouth", (0.7, 0.06, 0.55), (0, -1.25, 0.58), mm["lava"]))
    parts.append(dc.box("WFurnSill", (1.1, 0.5, 0.15), (0, -1.25, 0.24), mm["sandstone"], bevel=0.03))
    parts.append(dc.lathe("WFurnFlue", [(0.32, 2.25), (0.25, 2.5), (0.25, 3.1), (0.33, 3.15), (0.33, 3.25)], mm["brass_worn"],
                          segments=12))
    parts += sun_wheel("WFurnSun", mm["sun_gold"], 0.32, (0, -1.08, 1.4))
    # bellows: two boards and a leather bag, nozzle into the side
    parts.append(dc.box("WFurnBellowsA", (0.9, 0.5, 0.06), (1.75, 0.1, 0.55), mm["timber"], rot=(0, 0.1, 0)))
    parts.append(dc.box("WFurnBellowsB", (0.9, 0.5, 0.06), (1.75, 0.1, 0.85), mm["timber"], rot=(0, -0.12, 0)))
    parts.append(dc.sphere("WFurnBag", 0.36, (1.8, 0.1, 0.7), mm["sun_cloth"], scale=(1.2, 0.75, 0.4), segs=10, rings=6))
    parts.append(dc.tube("WFurnNozzle", [(1.3, 0.1, 0.7), (1.05, 0.1, 0.72)], [0.06, 0.04], mm["brass_worn"], sides=6))
    for k in range(3):  # coal sacks and ingots
        parts.append(rock("WFurnCoal", mm["basalt"], 0.22, 1562 + k, 0.6))
        parts[-1].data.transform(Matrix.Translation((-1.3 + k * 0.25, -1.0 - k * 0.15, 0)))
    for k in range(3):
        parts.append(dc.box("WFurnIngot", (0.32, 0.14, 0.09), (-1.1 + k * 0.08, -1.45, 0.05 + k * 0.09), mm["brass_worn"],
                            bevel=0.02, taper=(0.85, 0.8), rot=(0, 0, k * 0.4)))
    return parts


# ============================================================================= lava
def lava_bank(name, mm, x0, x1, y, seed):
    """A crusted basalt bank along X at y: a row of low craggy blocks."""
    rng = np.random.default_rng(seed)
    parts = []
    x = x0
    while x < x1 - 0.3:
        w = rng.uniform(0.9, 1.4)
        b = rock_slab(name, mm["basalt"], (w, rng.uniform(0.6, 0.9), rng.uniform(0.25, 0.45)), seed + int(x * 10) + 50,
                      0.08, 2.0, levels=2)
        b.data.transform(Matrix.Translation((x + w / 2, y + rng.normal(0, 0.06), -0.05)))
        parts.append(b)
        x += w * 0.92
    return parts


@piece("Waste_Lava_Channel")
def waste_lava_channel(mm):
    """A straight lava channel 6 m long (along X), 1.6 m of glowing flow between crusted basalt banks; crust
    floes drift on it. Walk-through (lay a burn hazard on it)."""
    rng = np.random.default_rng(1601)
    flow = dc.box("WLavaFlow", (6.0, 1.7, 0.04), (0, 0, 0.03), mm["lava"])
    parts = [flow]
    parts += lava_bank("WLavaBank", mm, -3.0, 3.0, -1.2, 1602)
    parts += lava_bank("WLavaBank", mm, -3.0, 3.0, 1.2, 1603)
    for k in range(8):  # cooling skins, darker red, drifting near the banks
        c = mound("WLavaSkin", mm["lava_cool"], rng.uniform(0.6, 1.1), rng.uniform(0.15, 0.25), 0.03, 1620 + k, nr=2, ns=8, skew=0)
        c.data.transform(Matrix.Translation((rng.uniform(-2.6, 2.6), rng.choice([-0.55, 0.55]) + rng.normal(0, 0.1), 0.055)))
        parts.append(c)
    for k in range(12):  # crust floes
        f = dc.box("WLavaFloe", (rng.uniform(0.2, 0.6), rng.uniform(0.15, 0.4), 0.06),
                   (rng.uniform(-2.7, 2.7), rng.uniform(-0.6, 0.6), 0.07), mm["basalt"],
                   rot=(0, 0, rng.uniform(0, 3.1)))
        dc.displace(f, 0.015, 1604 + k, 6.0)
        parts.append(f)
    return parts


@piece("Waste_Lava_Pool")
def waste_lava_pool(mm):
    """A round lava pool 3.6 m across in a ring of cooled crust and obsidian. Walk-through (lay a burn hazard)."""
    rng = np.random.default_rng(1611)
    parts = [dc.cone("WPoolLava", 1.6, 1.6, 0.04, (0, 0, 0.03), mm["lava"], segs=20)]
    for k in range(11):
        a = 2 * math.pi * k / 11 + rng.normal(0, 0.12)
        r = rock_slab("WPoolRim", mm["basalt"], (rng.uniform(0.8, 1.2), rng.uniform(0.6, 0.8), rng.uniform(0.25, 0.4)),
                      1612 + k, 0.08, 2.0, levels=2)
        r.data.transform(Matrix.Translation((math.cos(a) * 1.85, math.sin(a) * 1.85, -0.05)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
        parts.append(r)
    for k in range(3):
        a = rng.uniform(0, 6.28)
        c = dc.cone("WPoolShard", 0.14, 0.0, rng.uniform(0.5, 0.9), (0, 0, 0.3), mm["obsidian"], segs=5)
        c.data.transform(Matrix.Translation((math.cos(a) * 2.2, math.sin(a) * 2.2, 0)) @ Matrix.Rotation(rng.uniform(0.2, 0.5), 4, "Y"))
        parts.append(c)
    for k in range(6):  # a ring of cooling skin round the rim, floes in the middle
        a = 2 * math.pi * k / 6 + 0.3
        c = mound("WPoolSkin", mm["lava_cool"], 0.6, 0.3, 0.03, 1630 + k, nr=2, ns=8, skew=0)
        c.data.transform(Matrix.Translation((math.cos(a) * 1.2, math.sin(a) * 1.2, 0.055)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
        parts.append(c)
    for k in range(7):
        f = dc.box("WPoolFloe", (rng.uniform(0.2, 0.5), rng.uniform(0.15, 0.4), 0.06),
                   (rng.uniform(-0.9, 0.9), rng.uniform(-0.9, 0.9), 0.07), mm["basalt"], rot=(0, 0, rng.uniform(0, 3.1)))
        dc.displace(f, 0.015, 1640 + k, 6.0)
        parts.append(f)
    return parts


@piece("Waste_Heat_Vent")
def waste_heat_vent(mm):
    """A forge vent in the ground: a cracked basalt collar round a soot-iron grate over a glowing throat, 2.4 m
    across (walk-over; the Hazard "heat_vent" erupts from it)."""
    rng = np.random.default_rng(1621)
    parts = [dc.cone("WVentThroat", 0.75, 0.75, 0.03, (0, 0, 0.02), mm["lava"], segs=16)]
    for k in range(9):
        a = 2 * math.pi * k / 9 + rng.normal(0, 0.1)
        r = rock_slab("WVentCollar", mm["basalt"], (rng.uniform(0.6, 0.8), 0.45, rng.uniform(0.18, 0.28)), 1622 + k,
                      0.05, 2.5, levels=2)
        r.data.transform(Matrix.Translation((math.cos(a) * 1.0, math.sin(a) * 1.0, -0.04)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
        parts.append(r)
    ring = dc.lathe("WVentRing", [(0.78, 0.08), (0.86, 0.12), (0.86, 0.16), (0.78, 0.17)], mm["soot_iron"], segments=16)
    parts.append(ring)
    for k in range(5):  # grate bars
        x = -0.6 + k * 0.3
        ln = 2 * math.sqrt(max(0.0, 0.78 ** 2 - x * x))
        parts.append(dc.box("WVentBar", (0.06, ln, 0.06), (x, 0, 0.13), mm["soot_iron"]))
    parts.append(dc.box("WVentBar", (1.5, 0.06, 0.06), (0, 0, 0.15), mm["soot_iron"]))
    return parts


# ============================================================================= bones
@piece("Waste_Wyrm_Ribs")
def waste_wyrm_ribs(mm):
    """The bleached ribcage of a great sand-wyrm, 7 m along X, ribs arching 3 m over the sand; the spine half
    buried (walk-through: the ribs stand clear of the path)."""
    rng = np.random.default_rng(1701)
    parts = []
    spine = []
    for k in range(9):
        x = -3.4 + k * 0.85
        z = 0.15 + 0.1 * math.sin(k * 0.6)
        spine.append((x, 0.0, z))
        parts.append(dc.sphere("WRibVert", 0.24, (x, 0, z), mm["bone"], scale=(1.0, 0.9, 0.8), segs=8, rings=5))
    for k in range(1, 8):
        x = -3.4 + k * 0.85
        h = 2.6 * math.sin(math.pi * k / 8) + 0.5
        for s in (-1, 1):
            pts = [(x, 0.0, 0.25), (x + 0.1, s * 1.0, h * 0.8), (x + 0.2, s * 1.6, h * 0.55), (x + 0.25, s * 1.9, 0.0)]
            if rng.random() < 0.2:
                pts = pts[:3]  # a snapped rib
            parts.append(dc.tube("WRib", pts, [0.12, 0.1, 0.08, 0.06][:len(pts)], mm["bone"], sides=6))
    parts.append(drift("WRibDrift", mm, -0.2, 0.0, 3.8, 1.2, 0.35, 1702))
    parts.append(drift("WRibDrift", mm, 2.2, -1.4, 1.4, 0.8, 0.4, 1703))
    return parts


@piece("Waste_Wyrm_Skull")
def waste_wyrm_skull(mm):
    """The skull of a sand-wyrm, 3.6 m long, facing -Y: a broad armoured cranium with a crest ridge, a long
    toothed snout, the lower jaw dropped open, two horns curling up and back; half sunk in a drift."""
    parts = []
    cran = dc.sphere("WSkullCran", 1.0, (0, 0.5, 0.7), mm["bone"], scale=(0.95, 1.05, 0.7), segs=14, rings=9)
    dc.displace(cran, 0.05, 1711, 2.2)
    parts.append(cran)
    parts.append(dc.tube("WSkullCrest", [(0, -0.3, 1.25), (0, 0.5, 1.45), (0, 1.3, 1.1)], [(0.12, 0.2), (0.14, 0.28), (0.08, 0.12)],
                         mm["bone"], sides=6))
    snout = dc.tube("WSkullSnout", [(0, -0.2, 0.75), (0, -1.1, 0.6), (0, -1.9, 0.45), (0, -2.2, 0.4)],
                    [(0.7, 0.45), (0.55, 0.36), (0.4, 0.26), (0.3, 0.2)], mm["bone"], sides=10)
    parts.append(snout)
    jaw = dc.tube("WSkullJaw", [(0, 0.2, 0.15), (0, -0.9, 0.08), (0, -1.8, 0.06)], [(0.62, 0.14), (0.48, 0.12), (0.3, 0.1)],
                  mm["bone"], sides=8)
    parts.append(jaw)
    for s_ in (-1, 1):
        # deep eye sockets and the nostril pits
        parts.append(dc.sphere("WSkullEye", 0.24, (s_ * 0.6, -0.25, 1.0), mm["basalt"], scale=(0.8, 1.0, 0.7), segs=8, rings=5))
        parts.append(dc.sphere("WSkullNose", 0.1, (s_ * 0.18, -2.05, 0.62), mm["basalt"], segs=6, rings=4))
        # horns: up from behind the eyes, curling back over the neck
        parts.append(dc.tube("WSkullHorn", [(s_ * 0.6, 0.3, 1.1), (s_ * 0.85, 0.6, 1.8), (s_ * 0.8, 1.3, 2.2), (s_ * 0.65, 2.0, 1.95),
                                            (s_ * 0.55, 2.3, 1.5)], [0.24, 0.19, 0.14, 0.08, 0.02], mm["bone"], sides=7))
        for k in range(6):  # fangs along both jaws
            y = -2.0 + k * 0.3
            w = 0.25 + k * 0.05
            parts.append(dc.cone("WSkullFang", 0.06, 0.0, 0.3, (s_ * w, y, 0.32), mm["bone"], segs=5, rot=(math.pi, 0, 0)))
            parts.append(dc.cone("WSkullFang", 0.05, 0.0, 0.22, (s_ * w * 0.9, y + 0.12, 0.2), mm["bone"], segs=5))
    parts.append(drift("WSkullDrift", mm, 0.2, 1.0, 2.0, 1.6, 0.6, 1712))
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = ew_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
