"""The Heart Beneath the World region kit (FP-14b) -> assets/environment/ENV_Heart_<Piece>.glb (static, pivot on the ground).

Region VII, the Heart Beneath the World (documentation/gameplay/REGION_HEART_BENEATH.md §8.1): the hollow under the
crust where the first god sleeps. Primeval stone older than the land above, the fossil bones of the things that
walked before the world, ash crusts, and the god's own veins of ash-blood that glow through the rock and beat.
The Hearthbound, the order that kept the god's sleep, left gilt clamps, a vigil altar and standing stones.

    Heart   a primeval boulder and a strata wall with glowing vein seams, the heart-chamber wall (sinew over
            stone, veins between the ridges), a single fossil rib and a rib-cage passage, a fossil spine, a great
            primeval skull, a giant spiral fossil shell, an ash-vein pillar, a knot of vein roots (heart-vein
            dressing), a vein clamp (switch model), ember crystals, an ash mound, a Hearthbound standing stone, the
            vigil altar (hub shrine), the Heart Gate, descending stairs, an inversion ring (inversion dressing),
            heart pods and the heart itself

It reuses the Ashmark kit's helpers, conventions and shared material library (build_ashmark_kit.py,
KIT_REFERENCE.md), as the Rift kit does: metres, pivot on the ground at the piece centre, the front faces -Y in
Blender (+Z in Godot). New materials are "AM_*" library materials too, so the kit post-import script swaps them for
the library .tres. Nothing here is copied from another game: the shapes, the sigil and the materials are the
project's own. Run:
    .tools/bvenv/bin/python blender/environment/build_heart_kit.py [name-prefix ...]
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
rock, rock_slab, export, prism = ak.rock, ak.rock_slab, ak.export, ak.prism
PIECES: dict = {}


def piece(name):
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def heart_mats():
    """The Heart materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        pstone=M("AM_HeartStone", (0.115, 0.098, 0.088), "rock", roughness=0.86, seed=1601),
        pstone_dark=M("AM_HeartStoneDark", (0.052, 0.044, 0.042), "rock", roughness=0.82, seed=1602),
        bone=M("AM_HeartBone", (0.36, 0.315, 0.25), "bone", roughness=0.72, seed=1603),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        ash=M("AM_HeartAsh", (0.15, 0.14, 0.13), "plaster", roughness=0.96, seed=1604),
        basalt=M("AM_HeartBasalt", (0.03, 0.027, 0.028), "stone", metallic=0.1, roughness=0.35, seed=1605),
        sinew=M("AM_HeartSinew", (0.2, 0.045, 0.035), "leather", roughness=0.4, seed=1606),
        gilt=M("AM_HeartGilt", (0.42, 0.29, 0.11), "metal", metallic=0.85, roughness=0.36, seed=1607),
        ember=M("AM_HeartEmber", (1.0, 0.38, 0.1), "plain", roughness=0.3, emission=(1.0, 0.34, 0.08),
                emission_strength=3.0, textured=False),
        core=M("AM_HeartCore", (0.7, 0.08, 0.04), "plain", roughness=0.25, emission=(1.0, 0.13, 0.05),
               emission_strength=2.6, textured=False),
        pale=M("AM_HeartPale", (0.95, 0.88, 0.66), "plain", roughness=0.2, emission=(1.0, 0.9, 0.62),
               emission_strength=2.2, textured=False),
    )


# ============================================================================= helpers
def uv(o, s):
    dc.box_uv(o, s)
    return o


def at(o, pos, rot=(0, 0, 0)):
    """Moves (and turns, XYZ euler) one object's mesh data."""
    o.data.transform(Matrix.Translation(pos) @ dc._euler_m(rot))
    return o


def crystal(name, m, base, direction, length, radius, sides=6, seed=0, tip=0.3):
    """A crystal: a faceted prism from `base` along `direction`, closing in a point (the last `tip` of its length)."""
    rng = np.random.default_rng(seed)
    d = Vector(direction).normalized()
    bm = bmesh.new()
    twist = rng.uniform(0, math.pi)
    r_top = radius * rng.uniform(0.75, 1.0)
    rings = []
    for z, r in ((0.0, radius), (length * (1.0 - tip), r_top)):
        rings.append([bm.verts.new((math.cos(twist + 2 * math.pi * k / sides) * r,
                                    math.sin(twist + 2 * math.pi * k / sides) * r, z)) for k in range(sides)])
    apex = bm.verts.new((rng.normal(0, radius * 0.15), rng.normal(0, radius * 0.15), length))
    for k in range(sides):
        j = (k + 1) % sides
        bm.faces.new((rings[0][k], rings[0][j], rings[1][j], rings[1][k]))
        bm.faces.new((rings[1][k], rings[1][j], apex))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = dc.mesh_object(name, bm, m)
    for p in o.data.polygons:
        p.use_smooth = False
    q = Vector((0, 0, 1)).rotation_difference(d)
    o.data.transform(Matrix.Translation(base) @ q.to_matrix().to_4x4())
    return uv(o, 1.0)


def curve(fn, n):
    """n + 1 points of a parametric curve fn(t), t in [0, 1]."""
    return [fn(i / n) for i in range(n + 1)]


def vein(name, m, pts, r0, r1=None, sides=5):
    """A vein along `pts`, tapering from r0 to r1, its radius swelling a little along the way (a pulse frozen in it)."""
    r1 = r0 * 0.45 if r1 is None else r1
    n = len(pts)
    rad = [(r0 + (r1 - r0) * i / max(1, n - 1)) * (1.0 + 0.18 * math.sin(i * 2.1)) for i in range(n)]
    return dc.tube(name, pts, rad, m, sides=sides)


def vein_over(name, mm, pts, r0, r1=None, sides=6, glow=True):
    """A sinew vein with a glowing core line along its crest (the ash-blood showing through)."""
    parts = [vein(name, mm["sinew"], pts, r0, r1, sides=sides)]
    if glow:
        crest = [(p[0], p[1], p[2] + r0 * 0.62) for p in pts]
        parts.append(vein(name + "Glow", mm["ember"], crest, r0 * 0.32, (r1 if r1 is not None else r0 * 0.45) * 0.3, sides=4))
    return parts


def rib(name, m, pts, r0, r1, flat=0.62):
    """A fossil rib: a flattened tube along `pts` (wider across than deep) with a ridge of growth lines."""
    n = len(pts)
    rad = []
    for i in range(n):
        r = r0 + (r1 - r0) * (i / (n - 1))
        rad.append((r, r * flat))
    o = dc.tube(name, pts, rad, m, sides=8)
    for v in o.data.vertices:  # growth rings
        v.co += v.normal * 0.025 * math.sin((v.co.x + v.co.y + v.co.z) * 9.0)
    return uv(o, 0.8)


def ash_patch(name, mm, r, seed, h=0.18):
    """A low drift of ash round a foot (a flattened displaced disc)."""
    o = dc.cone(name, r, r * 0.7, h, (0, 0, h / 2 - 0.04), mm["ash"], segs=14)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data)
    bm.free()
    dc.displace(o, r * 0.05, seed, 2.0 / r)
    return uv(o, 0.8)


def sigil(name, mm, z, y, s=1.0):
    """The Hearthbound sigil cut into a face at y (facing -Y): a ring round a vertical stroke, four short rays
    out of the ring and a dot under it (a heart that beats in four directions)."""
    m = mm["ember"]
    parts = []
    ring = [(math.cos(2 * math.pi * i / 16) * 0.32 * s, y, z + math.sin(2 * math.pi * i / 16) * 0.32 * s) for i in range(17)]
    parts.append(dc.tube(name, ring, [0.03 * s] * 17, m, sides=4, cap=False))
    parts.append(dc.box(name, (0.05 * s, 0.03, 0.5 * s), (0, y, z), m))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        parts.append(at(dc.box(name, (0.04 * s, 0.03, 0.16 * s), (0, 0, 0), m),
                        (math.cos(a) * 0.45 * s, y, z + math.sin(a) * 0.45 * s), (0, -a + math.pi / 2, 0)))
    parts.append(dc.box(name, (0.07 * s, 0.03, 0.07 * s), (0, y, z - 0.62 * s), m))
    return parts


# ============================================================================= stone
@piece("Heart_Rock")
def heart_rock(mm):
    """A primeval boulder, 2.6 m: dark stone older than the land above, split by glowing ash-veins, a fossil shell
    pressed into its flank, ash drifted round its foot."""
    rng = np.random.default_rng(1611)
    parts = [rock_slab("HRock", mm["pstone"], (2.6, 2.2, 2.0), 1612, 0.42, 1.0, levels=3)]
    r = rock("HRockB", mm["pstone_dark"], 0.85, 1613, 0.7)
    r.data.transform(Matrix.Translation((1.1, -0.6, 0)))
    parts.append(r)
    for k in range(4):  # veins running down the face and into the ground
        x = rng.uniform(-0.9, 0.9)
        pts = curve(lambda t, x=x, k=k: (x + 0.25 * math.sin(t * 4 + k), -1.08 + 0.05 * t, 1.75 - t * 1.75), 5)
        parts.append(vein("HRockVein", mm["ember"], pts, 0.05, 0.03, sides=4))
    shell = dc.lathe("HRockShell", curve(lambda t: (0.34 * (1 - t) + 0.02, 0.06 * math.sin(t * math.pi)), 4), mm["bone"],
                     segments=10)
    at(shell, (-0.6, -1.05, 1.0), (math.pi / 2, 0, 0))
    parts.append(uv(shell, 1.0))
    patch = ash_patch("HRockAsh", mm, 1.7, 1614)
    parts.append(patch)
    return parts


@piece("Heart_Wall")
def heart_wall(mm):
    """A primeval cliff, 6 m long, 5 m high, 1.8 m deep: strata of dark stone, a seam of ash-veins glowing across
    its face, a fossil rib caught between two layers, talus and ash at its foot (blocks, fades)."""
    rng = np.random.default_rng(1621)
    parts = []
    z = 0.0
    k = 0
    while z < 4.7:
        bh = min(rng.uniform(1.2, 1.9), 5.0 - z)
        o = rock_slab("HWallLayer", mm["pstone"] if k % 2 == 0 else mm["pstone_dark"],
                      (6.0 * rng.uniform(0.9, 1.0) - k * 0.2, 1.8 - k * 0.2, bh + 0.3), 1622 + k, 0.34, 0.9, levels=3)
        o.data.transform(Matrix.Translation((rng.uniform(-0.2, 0.2), k * 0.1, z)))
        parts.append(o)
        z += bh
        k += 1
    seam_z = 1.9
    pts = curve(lambda t: (-2.9 + t * 5.8, -0.93 + 0.05 * math.sin(t * 7), seam_z + 0.35 * math.sin(t * 5.0)), 10)
    parts.append(vein("HWallSeam", mm["ember"], pts, 0.07, 0.05, sides=4))
    for j in range(3):  # branches off the seam
        t0 = 0.2 + 0.3 * j
        x0 = -2.9 + t0 * 5.8
        z0 = seam_z + 0.35 * math.sin(t0 * 5.0)
        br = curve(lambda t, x0=x0, z0=z0, j=j: (x0 + t * 0.7 * (1 if j % 2 else -1), -0.95, z0 + t * (1.4 if j != 1 else -1.3)), 4)
        parts.append(vein("HWallBranch", mm["ember"], br, 0.045, 0.02, sides=4))
    parts.append(rib("HWallRib", mm["bone"], curve(lambda t: (-1.8 + t * 3.0, -0.95, 3.3 + 0.5 * math.sin(t * math.pi)), 6),
                     0.16, 0.08))
    for j in range(5):
        r = rock("HWallTalus", mm["pstone_dark"], rng.uniform(0.3, 0.6), 1630 + j, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-2.8, 2.8), -1.1 - rng.uniform(0, 0.4), 0)))
        parts.append(r)
    return parts


@piece("Heart_Chamber_Wall")
def heart_chamber_wall(mm):
    """A section of the heart chamber's wall, 6 m wide, 6 m high, curving in at both ends round the heart: stone
    overgrown by ridges of sinew that rise like muscle fibres, veins of ash-blood glowing between them, a crust of
    stone plates over the top (blocks, fades)."""
    rng = np.random.default_rng(1641)
    parts = []
    body = rock_slab("HCWStone", mm["pstone_dark"], (6.0, 1.4, 6.0), 1642, 0.25, 0.8, levels=3)
    parts.append(body)
    for k in range(7):  # sinew ridges
        x = -2.6 + k * 0.87 + rng.uniform(-0.1, 0.1)
        pts = curve(lambda t, x=x, k=k: (x + 0.18 * math.sin(t * 3.5 + k), -0.78 - 0.12 * math.sin(t * math.pi), 0.1 + t * 5.6), 7)
        parts.append(vein("HCWRidge", mm["sinew"], pts, 0.28, 0.18, sides=6))
    for k in range(6):  # glowing veins in the furrows, branching
        x = -2.2 + k * 0.87
        pts = curve(lambda t, x=x, k=k: (x + 0.25 * math.sin(t * 5 + k * 1.3), -0.72, 0.3 + t * 5.2), 8)
        parts.append(vein("HCWVein", mm["core"], pts, 0.07, 0.04, sides=4))
    for k in range(5):  # the stone crust along the top
        parts.append(at(dc.box("HCWCrust", (rng.uniform(1.2, 1.6), 1.6, 0.45), (0, 0, 0), mm["pstone"], bevel=0.05),
                        (-2.4 + k * 1.2, 0.0, 5.9 + rng.uniform(-0.1, 0.1)), (rng.normal(0, 0.06), rng.normal(0, 0.08), 0)))
    for o in parts:  # curve round the heart: the ends come forward (−Y)
        for v in o.data.vertices:
            v.co.y -= 0.09 * v.co.x * v.co.x
    parts.append(ash_patch("HCWAsh", mm, 2.0, 1643, h=0.14))
    return parts


# ============================================================================= fossil bones
@piece("Heart_Rib")
def heart_rib(mm):
    """One fossil rib of a thing that walked before the world: it rises out of the ash at -2.6 m, arches 6.6 m
    high and comes down broken off 2.9 m above the far side (walk under it; blocks at its root)."""
    pts = curve(lambda t: (-2.6 + t * 5.6, 0.25 * math.sin(t * math.pi), 6.6 * math.sin(t * math.pi * 0.82) ** 0.8), 12)
    parts = [rib("HRib", mm["bone"], pts, 0.55, 0.26)]
    parts.append(at(dc.cone("HRibBreak", 0.27, 0.12, 0.3, (0, 0, 0), mm["bone"], segs=8), pts[-1], (0.0, 1.9, 0.0)))
    parts.append(ash_patch("HRibAsh", mm, 1.3, 1651))
    parts[-1].data.transform(Matrix.Translation((-2.6, 0, 0)))
    for k in range(3):
        r = rock("HRibStone", mm["pstone_dark"], 0.35 + 0.1 * k, 1652 + k, 0.6)
        r.data.transform(Matrix.Translation((-2.6 + math.cos(k * 2.1) * 0.9, math.sin(k * 2.1) * 0.9, 0)))
        parts.append(r)
    return parts


@piece("Heart_Ribcage")
def heart_ribcage(mm):
    """A rib-cage passage, 6.4 m high and 4 m deep: two pairs of ribs rise from both sides and almost meet over a
    4.4 m path, a length of spine lying along the top, veins of ash-blood climbing the ribs (blocks at the feet)."""
    parts = []
    for y in (-1.3, 1.3):
        for s in (-1, 1):
            pts = curve(lambda t, s=s, y=y: (s * (2.6 - 2.3 * t ** 1.4), y + 0.15 * t, 6.2 * math.sin(t * math.pi / 2) ** 0.9), 9)
            parts.append(rib("HRCRib", mm["bone"], pts, 0.42, 0.2))
            g = [(p[0] * 0.98, p[1] - 0.3, p[2] + 0.05) for p in pts[:6]]
            parts.append(vein("HRCVein", mm["ember"], g, 0.05, 0.025, sides=4))
        for s in (-1, 1):
            parts.append(ash_patch("HRCAsh", mm, 0.9, 1661 + int(y * 10) + s))
            parts[-1].data.transform(Matrix.Translation((s * 2.6, y, 0)))
    for k in range(7):  # the spine on top
        yy = -2.0 + k * 0.66
        parts.append(dc.cone("HRCVert", 0.34, 0.3, 0.4, (0, yy, 6.4), mm["bone"], segs=8, rot=(math.pi / 2, 0, 0)))
        parts.append(prism("HRCSpike", [(-0.1, 6.55), (0.1, 6.55), (0.0, 7.05 + 0.08 * (k % 2))], yy - 0.08, yy + 0.08, mm["bone"]))
    return parts


@piece("Heart_Spine")
def heart_spine(mm):
    """A fossil spine half sunk in the ash, 7 m along X: vertebrae with tall dorsal spikes and side processes, the
    last few scattered (blocks)."""
    rng = np.random.default_rng(1671)
    parts = []
    for k in range(9):
        x = -3.3 + k * 0.8
        sink = 0.25 + 0.15 * math.sin(k * 0.9)
        lost = k >= 7
        dx = rng.uniform(-0.3, 0.3) if lost else 0.0
        tilt = rng.uniform(-0.5, 0.5) if lost else 0.05 * math.sin(k)
        parts.append(at(dc.cone("HSpVert", 0.42 - 0.02 * k, 0.38 - 0.02 * k, 0.55, (0, 0, 0), mm["bone"], segs=10,
                                rot=(0, math.pi / 2, 0)), (x + dx, rng.uniform(-0.1, 0.1), 0.45 - sink), (tilt, 0, tilt * 0.5)))
        h = 1.3 - 0.08 * k
        parts.append(at(prism("HSpSpike", [(-0.14, 0.0), (0.14, 0.0), (0.05, h), (-0.03, h * 0.95)], -0.07, 0.07, mm["bone"]),
                        (x + dx, 0, 0.75 - sink), (tilt, 0, 0)))
        for s in (-1, 1):
            parts.append(at(dc.cone("HSpProc", 0.1, 0.04, 0.7, (0, 0, 0), mm["bone"], segs=6,
                                    rot=(s * 1.25, 0, 0)), (x + dx, s * 0.5, 0.5 - sink), (tilt, 0, 0)))
    o = ash_patch("HSpAsh", mm, 1.0, 1672, h=0.22)
    o.data.transform(Matrix.Diagonal((3.9, 1.2, 1.0, 1.0)))
    parts.append(o)
    return parts


@piece("Heart_Skull")
def heart_skull(mm):
    """A primeval skull, 4.8 m long, sunk to the jaw in ash: a heavy domed cranium, deep sockets with embers
    still burning far inside, a long snout of teeth, two horns sweeping back (blocks, fades)."""
    parts = []
    cran = dc.sphere("HSkCran", 1.5, (0, 0.6, 1.3), mm["bone"], scale=(1.0, 1.1, 0.85), segs=16, rings=10)
    dc.displace(cran, 0.06, 1681, 1.4)
    parts.append(uv(cran, 0.7))
    snout = dc.cone("HSkSnout", 0.95, 0.45, 2.4, (0, 0, 0), mm["bone"], segs=10, rot=(math.pi / 2, 0, 0),
                    scale=(1.0, 0.75, 1.0))
    at(snout, (0, -1.6, 0.9))
    parts.append(uv(snout, 0.7))
    for s in (-1, 1):
        parts.append(dc.sphere("HSkSocket", 0.42, (s * 0.72, -0.62, 1.75), mm["pstone_dark"], scale=(1.0, 0.7, 0.85), segs=10, rings=6))
        parts.append(dc.sphere("HSkEye", 0.13, (s * 0.72, -0.78, 1.72), mm["ember"], segs=8, rings=5))
        parts.append(dc.box("HSkBrow", (0.95, 0.5, 0.25), (s * 0.7, -0.5, 2.2), mm["bone"], bevel=0.08, rot=(0.2, s * 0.25, 0)))
        horn = curve(lambda t, s=s: (s * (1.1 + 0.9 * t), 0.9 + 1.6 * t, 2.1 + 1.1 * math.sin(t * 2.2)), 8)
        parts.append(dc.tube("HSkHorn", horn, [0.32 * (1 - t / 9) + 0.03 for t in range(9)], mm["bone"], sides=7))
        for k in range(5):  # teeth along the snout
            parts.append(dc.cone("HSkTooth", 0.09, 0.0, 0.42, (s * 0.55, -2.5 + k * 0.38, 0.28), mm["bone"], segs=5,
                                 rot=(math.pi, 0, 0)))
    parts.append(dc.sphere("HSkNose", 0.2, (0, -2.75, 1.1), mm["pstone_dark"], scale=(1.4, 0.6, 0.8), segs=8, rings=5))
    o = ash_patch("HSkAsh", mm, 2.4, 1682, h=0.5)
    o.data.transform(Matrix.Diagonal((1.0, 1.35, 1.0, 1.0)))
    parts.append(o)
    return parts


@piece("Heart_Fossil_Shell")
def heart_fossil_shell(mm):
    """A giant spiral fossil shell, 3.4 m, standing on its edge half sunk in the ash: three and a half whorls of
    ribbed bone narrowing into its heart, the mouth facing out, a glow of ash-blood deep inside (blocks)."""
    pts = []
    rad = []
    n = 40
    for i in range(n + 1):
        t = i / n
        a = t * 3.5 * 2 * math.pi
        r = 1.6 * math.exp(-0.34 * a)
        pts.append((math.cos(a) * r, 0.0, 1.55 + math.sin(a) * r))
        rad.append(max(0.04, 0.62 * math.exp(-0.34 * a)))
    pts.reverse()
    rad.reverse()
    o = dc.tube("HFSWhorl", pts, rad, mm["bone"], sides=8)
    for v in o.data.vertices:  # the ribbing across the whorl
        a = math.atan2(v.co.z - 1.55, v.co.x)
        v.co += v.normal * 0.035 * math.sin(a * 14.0)
    parts = [uv(o, 0.8)]
    parts.append(dc.sphere("HFSGlow", 0.38, (pts[0][0] * 0.98, 0.0, pts[0][2]), mm["core"], scale=(1.0, 0.6, 1.0), segs=8, rings=5))
    parts.append(ash_patch("HFSAsh", mm, 1.5, 1691, h=0.3))
    return parts


# ============================================================================= veins
@piece("Heart_Vein_Pillar")
def heart_vein_pillar(mm):
    """An ash-vein pillar, 6.6 m: a column of primeval stone that holds up the hollow, wrapped by four veins of
    ash-blood spiralling up into the dark, bands of sinew where they cross, an ash crust at its foot (blocks)."""
    prof = [(1.0, 0.0), (0.82, 0.4), (0.7, 1.5), (0.62, 3.0), (0.6, 4.6), (0.7, 5.8), (0.95, 6.6)]
    col = dc.lathe("HVPColumn", prof, mm["pstone"], segments=12)
    dc.displace(col, 0.08, 1701, 1.6)
    parts = [uv(col, 0.7)]
    for k in range(4):
        pts = []
        for i in range(13):
            t = i / 12
            z = 0.2 + t * 6.2
            r = float(np.interp(z, [p[1] for p in prof], [p[0] for p in prof])) + 0.05
            a = 2 * math.pi * k / 4 + t * 4.4
            pts.append((math.cos(a) * r, math.sin(a) * r, z))
        parts.append(vein("HVPVein", mm["sinew"], pts, 0.13, 0.08, sides=5))
        parts.append(vein("HVPGlow", mm["ember"], [(p[0] * 1.06, p[1] * 1.06, p[2]) for p in pts], 0.045, 0.03, sides=4))
    for z in (1.4, 3.9):
        parts.append(dc.lathe("HVPBand", [(0.76, z - 0.12), (0.84, z), (0.76, z + 0.12)], mm["sinew"], segments=12))
    parts.append(ash_patch("HVPAsh", mm, 1.5, 1702))
    return parts


@piece("Heart_Vein_Root")
def heart_vein_root(mm):
    """A knot of veins breaking the ground, 5 m across (walk-through dressing under a `heart_vein` hazard): six
    thick veins crawl out of a cracked swelling, split and sink back into the stone, their crests glowing, pods
    where they meet; all of it under knee height."""
    rng = np.random.default_rng(1711)
    parts = []
    parts.append(ash_patch("HVRCrack", mm, 1.3, 1713, h=0.12))
    mound = dc.sphere("HVRMound", 0.75, (0, 0, -0.05), mm["sinew"], scale=(1.0, 0.85, 0.3), segs=12, rings=6)
    dc.displace(mound, 0.05, 1712, 2.4)
    parts.append(uv(mound, 1.0))
    for k in range(5):
        a = 2 * math.pi * k / 5 + rng.uniform(-0.45, 0.45)
        ln = rng.uniform(1.3, 2.4)
        bend = rng.uniform(-0.9, 0.9)
        pts = curve(lambda t, a=a, ln=ln, bend=bend: (math.cos(a + bend * t) * (0.5 + ln * t), math.sin(a + bend * t) * (0.5 + ln * t),
                                                      0.16 * math.sin(t * math.pi * 1.4) - 0.04 - 0.1 * t), 7)
        parts += vein_over("HVRVein", mm, pts, 0.2, 0.06)
        for j in range(2):  # thinner veins split off and sink back into the stone
            t0 = 0.35 + 0.3 * j
            p0 = pts[int(t0 * 7)]
            b = a + bend * t0 + (0.9 if j else -0.9)
            br = curve(lambda t, p0=p0, b=b: (p0[0] + math.cos(b) * 0.9 * t, p0[1] + math.sin(b) * 0.9 * t, p0[2] + 0.05 - 0.18 * t), 3)
            parts.append(vein("HVRTwig", mm["sinew"], br, 0.08, 0.03, sides=4))
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.6, 1.6)
        parts.append(dc.sphere("HVRPod", 0.14, (math.cos(a) * r, math.sin(a) * r, 0.08), mm["core"], scale=(1.0, 1.0, 0.7), segs=8, rings=5))
    return parts


@piece("Heart_Vein_Clamp")
def heart_vein_clamp(mm):
    """A Hearthbound vein clamp (switch model, FP-14c), 2.6 m: a vein arches out of the ground through a stone
    collar, a gilt clamp ring round it with a screw wheel on top; turning the wheel shuts the vein (blocks)."""
    parts = [dc.lathe("HVCBase", [(1.0, 0.0), (1.0, 0.2), (0.8, 0.28), (0.72, 0.5), (0.0, 0.52)], mm["pstone"], segments=10)]
    uv(parts[0], 0.6)
    pts = curve(lambda t: (-1.4 + 2.8 * t, 0.0, 0.15 + 1.25 * math.sin(t * math.pi)), 10)
    parts += vein_over("HVCVein", mm, pts, 0.24, 0.24)
    c = (0, 0, 1.4)
    parts.append(dc.lathe("HVCRing", [(0.38, -0.22), (0.44, -0.18), (0.44, 0.18), (0.38, 0.22)], mm["gilt"], segments=12,
                          center=(0, 0, 0)))
    at(parts[-1], c, (0, math.pi / 2, 0))
    for s in (-1, 1):  # the clamp jaws
        parts.append(dc.box("HVCJaw", (0.5, 0.18, 0.5), (0, s * 0.42, 1.4), mm["gilt"], bevel=0.03))
    parts.append(dc.box("HVCScrew", (0.08, 0.08, 0.7), (0, 0, 2.0), mm["gilt"]))
    wheel = [(math.cos(2 * math.pi * i / 12) * 0.42, math.sin(2 * math.pi * i / 12) * 0.42, 2.38) for i in range(13)]
    parts.append(dc.tube("HVCWheel", wheel, [0.04] * 13, mm["gilt"], sides=4, cap=False))
    for k in range(4):
        a = k * math.pi / 2
        parts.append(ak.beam("HVCSpoke", (0, 0, 2.38), (math.cos(a) * 0.42, math.sin(a) * 0.42, 2.38), 0.04, mm["gilt"]))
    parts += sigil("HVCSigil", mm, 0.34, -0.81, 0.3)
    return parts


@piece("Heart_Ember_Crystal")
def heart_ember_crystal(mm):
    """A clutch of ember crystals, 2.1 m: ash-blood that cooled into glass, orange and blood-red points out of a
    basalt mound, flecks of ash on them (blocks)."""
    rng = np.random.default_rng(1721)
    parts = [rock_slab("HECMound", mm["basalt"], (1.9, 1.7, 0.55), 1722, 0.25, 1.5, levels=2)]
    for k in range(7):
        a = 2 * math.pi * k / 7 + rng.uniform(-0.3, 0.3)
        lean = rng.uniform(0.15, 0.55)
        ln = 2.0 * rng.uniform(0.45, 1.0) * (1.2 if k == 0 else 1.0)
        b = (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.35)
        parts.append(crystal("HECCry", mm["ember"] if k % 3 else mm["core"], b,
                             (math.cos(a) * lean, math.sin(a) * lean, 1.0) if k else (0, 0, 1), ln, 0.35 * rng.uniform(0.5, 0.9),
                             seed=1723 + k))
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        parts.append(crystal("HECSmall", mm["ember"], (math.cos(a) * 0.8, math.sin(a) * 0.7, 0.15),
                             (math.cos(a), math.sin(a), 0.6), 0.5, 0.1, seed=1735 + k))
    return parts


@piece("Heart_Ash_Mound")
def heart_ash_mound(mm):
    """An ash mound, 4 m across, under knee height (walk-through): grey ash heaped over smouldering embers, bones
    and a vertebra half buried, a few embers showing through."""
    rng = np.random.default_rng(1741)
    o = dc.sphere("HAMHeap", 2.0, (0, 0, -0.25), mm["ash"], scale=(1.0, 0.85, 0.36), segs=14, rings=7)
    dc.displace(o, 0.12, 1742, 1.4)
    parts = [uv(o, 0.6)]
    for k in range(6):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.3, 1.5)
        parts.append(dc.sphere("HAMEmber", rng.uniform(0.06, 0.12), (math.cos(a) * r, math.sin(a) * r * 0.85, 0.34 - 0.12 * r),
                               mm["ember"], scale=(1.0, 1.0, 0.5), segs=6, rings=4))
    for k in range(3):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.6, 1.4)
        parts.append(ak.log("HAMBone", (math.cos(a) * r, math.sin(a) * r, 0.2),
                            (math.cos(a + 0.6) * (r + 0.6), math.sin(a + 0.6) * (r + 0.6), 0.05), 0.07, mm["bone"], sides=6))
    return parts


# ============================================================================= the Hearthbound
@piece("Heart_Obelisk")
def heart_obelisk(mm):
    """A Hearthbound standing stone, 4.6 m: a tapered basalt slab on a stepped plinth, the order's sigil cut into
    its face and glowing, a gilt band round its waist, ash at its foot (blocks)."""
    parts = [dc.box("HObPlinth", (2.0, 1.4, 0.35), (0, 0, 0.175), mm["pstone"], bevel=0.04),
             dc.box("HObPlinth2", (1.5, 1.0, 0.3), (0, 0, 0.5), mm["pstone"], bevel=0.04)]
    parts.append(dc.box("HObShaft", (1.15, 0.6, 3.7), (0, 0, 2.5), mm["basalt"], bevel=0.03, taper=(0.7, 0.75)))
    parts.append(dc.cone("HObCap", 0.48, 0.0, 0.5, (0, 0, 4.6), mm["basalt"], segs=4, rot=(0, 0, math.pi / 4), scale=(1.0, 0.55, 1.0)))
    parts += sigil("HObSigil", mm, 2.9, -0.27, 0.75)
    parts.append(dc.box("HObBand", (1.06, 0.58, 0.14), (0, 0, 1.5), mm["gilt"], bevel=0.02))
    parts.append(ash_patch("HObAsh", mm, 1.4, 1751))
    return parts


@piece("Heart_Altar")
def heart_altar(mm):
    """The Hearthbound vigil altar (hub shrine), 1.7 m: a round stepped dais, a stone pedestal holding a gilt bowl
    of embers that never go out, four short posts with gilt caps, old bone offerings at its foot (blocks; put a
    HEARTGLOW light over the bowl)."""
    parts = [dc.lathe("HAlDais", [(1.4, 0.0), (1.4, 0.2), (1.1, 0.22), (1.1, 0.4), (0.0, 0.42)], mm["pstone"], segments=16)]
    uv(parts[0], 0.6)
    parts.append(dc.lathe("HAlPed", [(0.45, 0.4), (0.32, 0.6), (0.28, 1.1), (0.4, 1.25), (0.0, 1.26)], mm["basalt"], segments=10))
    parts.append(dc.lathe("HAlBowl", [(0.25, 1.22), (0.55, 1.35), (0.68, 1.58), (0.62, 1.6), (0.5, 1.42), (0.0, 1.38)], mm["gilt"],
                          segments=14))
    rng = np.random.default_rng(1761)
    for k in range(7):  # the coals
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0, 0.38)
        parts.append(dc.sphere("HAlCoal", rng.uniform(0.07, 0.13), (math.cos(a) * r, math.sin(a) * r, 1.48), mm["ember"],
                               segs=6, rings=4))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        x, y = math.cos(a) * 1.0, math.sin(a) * 1.0
        parts.append(dc.box("HAlPost", (0.2, 0.2, 0.7), (x, y, 0.75), mm["pstone"], bevel=0.03))
        parts.append(dc.cone("HAlPostCap", 0.15, 0.04, 0.16, (x, y, 1.18), mm["gilt"], segs=6))
    for k in range(3):
        a = 4.2 + k * 0.5
        parts.append(ak.log("HAlBone", (math.cos(a) * 1.2, math.sin(a) * 1.2, 0.48), (math.cos(a + 0.3) * 1.25, math.sin(a + 0.3) * 1.25, 0.46),
                            0.05, mm["bone"], sides=5))
    parts += sigil("HAlSigil", mm, 0.28, -1.13, 0.22)
    return parts


@piece("Heart_Gate")
def heart_gate(mm):
    """The Heart Gate, 6.4 m: two great ribs rise from gilt-clamped stone feet and lean together into a pointed
    arch over a 4 m passage, a sinew membrane stretched between them, split by a glowing seam (the gate model for
    FP-14c; the passage blocks only at the piers)."""
    parts = []
    for s in (-1, 1):
        parts.append(dc.box("HGFoot", (1.3, 1.5, 0.5), (s * 2.5, 0, 0.25), mm["pstone"], bevel=0.05))
        pts = curve(lambda t, s=s: (s * (2.5 - 2.35 * t ** 1.8), 0.0, 0.4 + 5.9 * t), 10)
        parts.append(rib("HGRib", mm["bone"], pts, 0.62, 0.24, flat=0.8))
        for z in (0.9, 2.4):
            parts.append(dc.lathe("HGClamp", [(0.5, z - 0.12), (0.56, z), (0.5, z + 0.12)], mm["gilt"], segments=10,
                                  center=(s * (2.5 - 2.35 * ((z - 0.4) / 5.9) ** 1.8), 0, 0)))
    bm = bmesh.new()  # the membrane: a pointed-arch panel between the ribs, a little behind them
    rows = 9
    left, right = [], []
    for i in range(rows + 1):
        t = i / rows
        x = 2.5 - 2.35 * t ** 1.8 - 0.3
        z = 0.5 + 5.7 * t
        left.append(bm.verts.new((-max(x, 0.05), 0.25, z)))
        right.append(bm.verts.new((max(x, 0.05), 0.25, z)))
    for i in range(rows):
        bm.faces.new((left[i], right[i], right[i + 1], left[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mem = dc.mesh_object("HGMembrane", bm, mm["sinew"])
    for v in mem.data.vertices:  # it sags back and has folds
        v.co.y += 0.25 * math.sin(v.co.z / 6.2 * math.pi) * (1.0 - abs(v.co.x) / 2.5) + 0.05 * math.sin(v.co.x * 5.0)
    parts.append(uv(mem, 0.8))
    back = mem.copy()
    back.data = mem.data.copy()
    bpy.context.collection.objects.link(back)
    back.data.flip_normals()
    back.name = "HGMembraneBack"
    parts.append(back)
    parts.append(vein("HGSeam", mm["core"], [(0.0, 0.12, 0.5 + 5.5 * i / 8) for i in range(9)], 0.06, 0.04, sides=4))
    parts += sigil("HGSigil", mm, 6.7, -0.05, 0.4)
    return parts


@piece("Heart_Stairs")
def heart_stairs(mm):
    """Primeval stairs, 3.2 m wide, rising 1.5 m over 3 m along -Y: five rough slabs cut into the stone, a vein
    glowing in every riser, rock cheeks on both sides (walkable)."""
    rng = np.random.default_rng(1771)
    parts = []
    for k in range(5):
        y = 1.2 - k * 0.6
        z = 0.3 * (k + 1)
        parts.append(at(dc.box("HStStep", (3.0, 0.64, z), (0, 0, 0), mm["pstone"], bevel=0.04),
                        (rng.uniform(-0.03, 0.03), y, z / 2), (0, 0, rng.normal(0, 0.012))))
        parts.append(vein("HStVein", mm["ember"], curve(lambda t, y=y, z=z: (-1.3 + 2.6 * t, y - 0.33, z - 0.12 + 0.04 * math.sin(t * 9)), 5),
                          0.03, 0.02, sides=4))
    for s in (-1, 1):
        o = rock_slab("HStCheek", mm["pstone_dark"], (0.5, 3.2, 1.7), 1772 + s, 0.2, 1.2, levels=2)
        o.data.transform(Matrix.Translation((s * 1.75, 0.0, 0)))
        parts.append(o)
    return parts


@piece("Heart_Inversion")
def heart_inversion(mm):
    """Ground where reality turns inside out, 5 m across (walk-through dressing under an `inversion` hazard): a
    ring of eight standing stones round a pale circle cut in the floor, and above it, 3.6 m up, the same stones
    and circle hanging upside down, as if the floor had a reflection in the air."""
    parts = []
    stones = []
    for k in range(8):
        a = 2 * math.pi * k / 8
        h = 0.7 + 0.3 * (k % 3)
        stones.append(at(dc.box("HInStone", (0.32, 0.26, h), (0, 0, h / 2), mm["pstone"], bevel=0.03, taper=(0.7, 0.7)),
                         (math.cos(a) * 2.2, math.sin(a) * 2.2, 0), (0, 0, a)))
    parts += stones
    mirror = Matrix.Translation((0, 0, 3.6)) @ Matrix.Diagonal((1.0, -1.0, -1.0, 1.0))  # turned over through the X axis
    for o in list(stones):
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.collection.objects.link(c)
        c.data.transform(mirror)  # a half turn: the normals stay outward
        c.name = o.name + "Up"
        parts.append(c)
    parts.append(dc.lathe("HInRing", [(1.88, 0.01), (1.92, 0.01), (1.92, 0.025), (1.88, 0.025)], mm["pale"], segments=28))
    parts.append(dc.lathe("HInRing2", [(0.72, 0.01), (0.75, 0.01), (0.75, 0.025), (0.72, 0.025)], mm["pale"], segments=20))
    parts.append(dc.lathe("HInRingUp", [(1.88, 3.575), (1.92, 3.575), (1.92, 3.59), (1.88, 3.59)], mm["pale"], segments=28))
    for k in range(8):  # pale seams from the inner to the outer ring
        a = 2 * math.pi * k / 8 + math.pi / 8
        parts.append(ak.beam("HInSeam", (math.cos(a) * 0.75, math.sin(a) * 0.75, 0.015), (math.cos(a) * 1.88, math.sin(a) * 1.88, 0.015),
                             0.03, mm["pale"], h=0.012))
    for k in range(6):  # grit falling upwards between them
        parts.append(rock("HInGrit", mm["pstone_dark"], 0.08 + 0.02 * (k % 3), 1781 + k, 0.8))
        parts[-1].data.transform(Matrix.Translation((math.cos(k * 1.1) * 1.3, math.sin(k * 1.1) * 1.3, 0.9 + k * 0.4)))
    return parts


@piece("Heart_Pod")
def heart_pod(mm):
    """A clutch of heart pods, 1.9 m: four swollen sacs of sinew on a vein root, each split by a glowing slit
    where something primeval stirs inside (blocks)."""
    rng = np.random.default_rng(1791)
    parts = []
    mound = dc.sphere("HPoMound", 1.0, (0, 0, 0), mm["sinew"], scale=(1.0, 1.0, 0.3), segs=12, rings=6)
    dc.displace(mound, 0.05, 1792, 2.0)
    parts.append(uv(mound, 1.0))
    for k in range(4):
        a = 2 * math.pi * k / 4 + rng.uniform(-0.3, 0.3)
        r = 0.45 if k else 0.0
        s = rng.uniform(0.42, 0.6) * (1.3 if k == 0 else 1.0)
        c = (math.cos(a) * r, math.sin(a) * r, s * 1.25)
        pod = dc.sphere("HPoSac", s, c, mm["sinew"], scale=(0.85, 0.85, 1.3), segs=12, rings=8)
        dc.displace(pod, 0.03, 1793 + k, 3.0)
        parts.append(uv(pod, 1.0))
        slit = curve(lambda t, c=c, s=s, a=a: (c[0] - math.cos(a + 0.3) * s * 0.86, c[1] - math.sin(a + 0.3) * s * 0.86,
                                              c[2] - s * 0.8 + t * s * 1.6), 4)
        parts.append(vein("HPoSlit", mm["core"], slit, 0.05, 0.05, sides=4))
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        pts = curve(lambda t, a=a: (math.cos(a) * (0.7 + 0.5 * t), math.sin(a) * (0.7 + 0.5 * t), 0.12 * math.sin(t * math.pi) - 0.05 * t), 4)
        parts += vein_over("HPoVein", mm, pts, 0.12, 0.05)
    return parts


@piece("Heart_Core")
def heart_core(mm):
    """The heart of the first god, 5.6 m: a great swollen mass of sinew in four chambers, armoured with plates of
    primeval stone, split by glowing cracks of ash-blood, a raw glowing wound at its front, and great arteries
    rooting it into the ground (the final arena's centrepiece; blocks, fades)."""
    rng = np.random.default_rng(1801)
    parts = []
    lobes = [((0.0, 0.0, 2.6), 1.9, (1.0, 0.9, 1.25)), ((-0.9, 0.3, 3.4), 1.25, (1.0, 1.0, 1.0)),
             ((0.95, 0.2, 3.5), 1.15, (1.0, 1.0, 1.05)), ((0.1, 0.5, 1.2), 1.4, (1.1, 1.0, 0.7))]
    for k, (c, r, sc) in enumerate(lobes):
        o = dc.sphere("HCoLobe", r, c, mm["sinew"], scale=sc, segs=16, rings=10)
        dc.displace(o, 0.09, 1802 + k, 1.3)
        parts.append(uv(o, 0.6))
    for k in range(9):  # stone plates on its hide
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(1.2, 4.4)
        rr = 1.75 if z < 3.6 else 1.3
        plate = rock_slab("HCoPlate", mm["pstone"] if k % 2 else mm["pstone_dark"], (1.0, 0.8, 0.3), 1810 + k, 0.12, 2.0, levels=2)
        q = Vector((0, 0, 1)).rotation_difference(Vector((math.cos(a), math.sin(a), 0.25)))
        plate.data.transform(Matrix.Translation((math.cos(a) * rr, math.sin(a) * rr, z)) @ q.to_matrix().to_4x4())
        parts.append(plate)
    for k in range(7):  # glowing cracks
        a = 2 * math.pi * k / 7 + 0.3
        pts = []
        for i in range(8):
            t = i / 7
            z = 0.9 + t * 3.6
            rr = 1.88 * (1.0 - 0.25 * abs(t - 0.45)) + 0.02
            aa = a + 0.4 * math.sin(t * 5 + k)
            pts.append((math.cos(aa) * rr, math.sin(aa) * rr * 0.92, z))
        parts.append(vein("HCoCrack", mm["core"], pts, 0.06, 0.035, sides=4))
    wound = dc.sphere("HCoWound", 0.62, (0.0, -1.62, 2.7), mm["core"], scale=(0.8, 0.5, 1.15), segs=12, rings=8)
    parts.append(wound)
    parts.append(dc.sphere("HCoWoundCore", 0.32, (0.0, -1.85, 2.7), mm["ember"], scale=(0.8, 0.5, 1.2), segs=8, rings=6))
    for k in range(4):  # arteries: thick, out of its flanks low down and straight into the ground
        a = 2 * math.pi * k / 4 + 0.8
        pts = curve(lambda t, a=a: (math.cos(a + 0.3 * t) * (1.5 + 1.1 * t), math.sin(a + 0.3 * t) * (1.4 + 1.1 * t),
                                    1.7 - 2.0 * t + 0.35 * math.sin(t * math.pi)), 7)
        parts += vein_over("HCoArtery", mm, pts, 0.55, 0.42, sides=8)
    for k in range(2):  # two great vessels rising out of its crown into the dark
        x = -0.5 + k * 1.0
        pts = curve(lambda t, x=x, k=k: (x + 0.4 * math.sin(t * 2 + k), 0.4 * t, 4.4 + t * 1.3), 4)
        parts.append(vein("HCoCrown", mm["sinew"], pts, 0.42, 0.3, sides=8))
    parts.append(ash_patch("HCoAsh", mm, 3.0, 1820, h=0.2))
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = heart_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
