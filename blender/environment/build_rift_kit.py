"""The Rift region kit (FP-13b) -> assets/environment/ENV_Rift_<Piece>.glb (static, pivot on the ground).

Region VI, the Rift (documentation/gameplay/REGION_THE_RIFT.md §8.1): the land round the Meridian Stair torn open
into a foreign dimension. Blue-black void rock veined with light, magenta and ice-blue crystal, black obsidian
cut with glowing runes, the Recorders' pale observatory stone and bronze, iron chains, and growths that are not
plants.

    Rift    a large and a small floating island, a crystal cluster and a crystal spire, a void obelisk, a bridge
            span and a broken one hanging over the abyss, an impossible arch, a rift portal, an alien spire, a
            fractured platform (crumbling-ground dressing), a rift anchor (switch model), floating debris, a
            gravity-well ring (ground dressing), a void-rock wall, a broken observatory column with its drums
            floating, the broken orrery, floating stairs, void tendrils, a wayfinder beacon and a void boulder

It reuses the Ashmark kit's helpers, conventions and shared material library (build_ashmark_kit.py,
KIT_REFERENCE.md), as the City of Echoes kit does: metres, pivot on the ground at the piece centre, the front
faces -Y in Blender (+Z in Godot). New materials are "AM_*" library materials too, so the kit post-import script
swaps them for the library .tres. Nothing here is copied from another game: the shapes, the anchor, the orrery
and the materials are the project's own. Run:
    .tools/bvenv/bin/python blender/environment/build_rift_kit.py [name-prefix ...]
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


def rift_mats():
    """The Rift materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        vrock=M("AM_RiftRock", (0.085, 0.08, 0.12), "rock", roughness=0.82, seed=1101),
        vrock_dark=M("AM_RiftRockDark", (0.04, 0.034, 0.06), "rock", roughness=0.78, seed=1102),
        stone=M("AM_RiftStone", (0.2, 0.21, 0.27), "plaster", roughness=0.7, seed=1103),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        obsidian=M("AM_RiftObsidian", (0.025, 0.022, 0.04), "stone", metallic=0.25, roughness=0.22, seed=1104),
        riron=M("AM_RiftIron", (0.06, 0.062, 0.08), "metal", metallic=0.8, roughness=0.5, seed=1105),
        rbronze=M("AM_RiftBronze", (0.34, 0.23, 0.12), "metal", metallic=0.85, roughness=0.38, seed=1106),
        tendril=M("AM_RiftTendril", (0.17, 0.07, 0.21), "leather", roughness=0.45, seed=1107),
        rcrystal=M("AM_RiftCrystal", (0.5, 0.1, 0.65), "plain", roughness=0.15, emission=(0.85, 0.18, 1.0),
                   emission_strength=2.4, textured=False),
        rcrystal_blue=M("AM_RiftCrystalBlue", (0.12, 0.3, 0.85), "plain", roughness=0.15, emission=(0.22, 0.5, 1.0),
                        emission_strength=2.4, textured=False),
        membrane=M("AM_RiftVoid", (0.03, 0.0, 0.06), "plain", roughness=0.1, emission=(0.4, 0.06, 0.7),
                   emission_strength=1.8, textured=False),
        rune=M("AM_RiftRune", (0.85, 0.55, 1.0), "plain", emission=(1.0, 0.5, 1.0), emission_strength=5.0,
               textured=False),
    )


# ============================================================================= helpers
def orient(parts, m4):
    for o in parts:
        o.data.transform(m4)
    return parts


def uv(o, s):
    dc.box_uv(o, s)
    return o


def at(o, pos, rot=(0, 0, 0)):
    """Moves (and turns, XYZ euler) one object's mesh data."""
    o.data.transform(Matrix.Translation(pos) @ dc._euler_m(rot))
    return o


def crystal(name, m, base, direction, length, radius, sides=6, seed=0, tip=0.3):
    """A crystal: a faceted prism from `base` along `direction`, `length` long, closing in a point (the last
    `tip` of its length). A little taper and twist so no two read the same."""
    rng = np.random.default_rng(seed)
    d = Vector(direction).normalized()
    bm = bmesh.new()
    twist = rng.uniform(0, math.pi)
    r_top = radius * rng.uniform(0.8, 1.0)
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


def cluster(name, mm, center, n, length, radius, seed, m=None, spread=0.55, up=1.0):
    """A cluster of crystals leaning out from `center`."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(n):
        a = 2 * math.pi * k / n + rng.uniform(-0.3, 0.3)
        lean = rng.uniform(0.15, spread)
        d = (math.cos(a) * lean, math.sin(a) * lean, up)
        ln = length * rng.uniform(0.45, 1.0) * (1.25 if k == 0 else 1.0)
        b = (center[0] + math.cos(a) * radius * 0.6, center[1] + math.sin(a) * radius * 0.6, center[2])
        parts.append(crystal(name, m or mm["rcrystal"], b, d if k else (0, 0, 1), ln, radius * rng.uniform(0.5, 0.9),
                             seed=seed + k))
    return parts


def island(name, mm, r, top_z, depth, seed, flat=0.18):
    """A floating island: a craggy, flattened top cap and a long rough root hanging under it, tapering to a
    point `depth` below the top. Returns parts (top cap first)."""
    rng = np.random.default_rng(seed)
    th = r * flat * 2.2
    cap = dc.cone(name + "Cap", r, r * 0.88, th, (0, 0, th / 2), mm["vrock"], segs=18, scale=(1.0, 0.86, 1.0))
    bm = bmesh.new()
    bm.from_mesh(cap.data)
    bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=2, use_grid_fill=True)
    bm.to_mesh(cap.data)
    bm.free()
    dc.displace(cap, r * 0.07, seed, 1.8 / r)
    for v in cap.data.vertices:  # a craggy rim, the top kept almost flat
        if v.co.z > th * 0.8:
            v.co.z = th * 0.92 + (v.co.z - th * 0.92) * 0.3
        else:
            v.co.x *= 1.0 + 0.08 * math.sin(math.atan2(v.co.y, v.co.x) * 7 + seed)
            v.co.y *= 1.0 + 0.08 * math.sin(math.atan2(v.co.y, v.co.x) * 7 + seed)
    uv(cap, 0.7)
    cap.data.transform(Matrix.Translation((0, 0, top_z - th)))
    parts = [cap]
    root = dc.cone(name + "Root", r * 0.92, r * 0.06, depth, (0, 0, top_z - depth / 2 - r * flat * 0.6), mm["vrock_dark"],
                   segs=12, scale=(1.0, 0.86, 1.0))
    bm = bmesh.new()
    bm.from_mesh(root.data)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.1], cuts=4)
    bm.to_mesh(root.data)
    bm.free()
    dc.displace(root, r * 0.16, seed + 1, 2.0 / r)
    for v in root.data.vertices:  # a ragged, spiralling root
        t = (top_z - v.co.z) / depth
        a = t * 1.3
        x, y = v.co.x, v.co.y
        v.co.x = x * math.cos(a) - y * math.sin(a) + rng.normal(0, 0.02)
        v.co.y = x * math.sin(a) + y * math.cos(a)
    uv(root, 0.8)
    parts.append(root)
    return parts


def chain(name, m, a, b, link=0.2, thick=0.035):
    """An iron chain from a to b: alternating flat ring links (4-sided loops)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    n = max(2, int(d.length / (link * 0.8)))
    parts = []
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for k in range(n):
        c = a + d * ((k + 0.5) / n)
        pts = [(math.cos(2 * math.pi * i / 8) * link * 0.28, 0, math.sin(2 * math.pi * i / 8) * link * 0.5) for i in range(9)]
        o = dc.tube(name, pts, [thick] * 9, m, sides=4, cap=False)
        o.data.transform(Matrix.Translation(c) @ q.to_matrix().to_4x4() @ Matrix.Rotation(math.pi / 2 * (k % 2), 4, "Z")
                         @ Matrix.Rotation(math.pi / 2, 4, "X"))
        parts.append(o)
    return parts


def runes(name, mm, w, z0, z1, y, seed, n=4):
    """Glowing rune strokes cut into a face at y (facing -Y): short vertical and angled bars."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(n):
        z = z0 + (z1 - z0) * (k + 0.5) / n
        x = rng.uniform(-w * 0.25, w * 0.25)
        parts.append(dc.box(name, (0.05, 0.03, rng.uniform(0.25, 0.45)), (x, y, z), mm["rune"],
                            rot=(0, rng.choice([0.0, 0.5, -0.5]), 0)))
        parts.append(dc.box(name, (rng.uniform(0.18, 0.32), 0.03, 0.05), (x, y, z + rng.uniform(-0.15, 0.15)), mm["rune"]))
    return parts


def floating_ring(name, mm, r, z, n, seed, size=0.28, m=None):
    """A ring of small stones hanging in the air round the vertical axis."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(n):
        a = 2 * math.pi * k / n + rng.uniform(-0.15, 0.15)
        s = rock(name, m or mm["vrock"], size * rng.uniform(0.6, 1.2), seed + k, 0.75)
        s.data.transform(Matrix.Translation((math.cos(a) * r, math.sin(a) * r, z + rng.uniform(-0.3, 0.3)))
                         @ Matrix.Rotation(rng.uniform(0, 3), 4, "X"))
        parts.append(s)
    return parts


def drum(name, m, r, h, center, tilt=(0, 0, 0), flutes=10):
    """A fluted column drum (stacked or floating)."""
    o = dc.lathe(name, [(r, -h / 2), (r * 1.02, -h / 2 + 0.03), (r * 1.02, h / 2 - 0.03), (r, h / 2)], m,
                 segments=flutes * 2)
    for v in o.data.vertices:
        a = math.atan2(v.co.y, v.co.x)
        if round(a / (math.pi / flutes)) % 2:
            v.co.x *= 0.92
            v.co.y *= 0.92
    o.data.transform(Matrix.Translation(center) @ dc._euler_m(tilt))
    return uv(o, 0.9)


# ============================================================================= islands and rock
@piece("Rift_Island_Large")
def rift_island_large(mm):
    """A floating island 7 m across, its top 4.6 m up, its rough root hanging to a point 1.6 m off the ground:
    crystals on the cap and under it, a broken observatory drum, chains down to the ground, stones orbiting it."""
    rng = np.random.default_rng(1201)
    top = 4.6
    parts = island("RIsL", mm, 3.5, top, 3.0, 1202)
    parts += cluster("RIsLCry", mm, (1.2, -0.5, top - 0.1), 5, 1.6, 0.42, 1203)
    parts += cluster("RIsLCryB", mm, (-1.6, 0.8, top - 0.1), 3, 1.0, 0.28, 1204, m=mm["rcrystal_blue"])
    parts.append(drum("RIsLDrum", mm["stone"], 0.45, 1.1, (-0.4, 0.6, top + 0.5)))
    parts.append(drum("RIsLDrum2", mm["stone"], 0.45, 0.6, (0.4, 1.4, top + 0.25), tilt=(1.3, 0, 0.4)))
    for k in range(4):  # crystals growing down and out of the root, lit from inside
        a = 2 * math.pi * k / 4 + 0.5
        parts.append(crystal("RIsLHang", mm["rcrystal"] if k % 2 else mm["rcrystal_blue"],
                             (math.cos(a) * 1.5, math.sin(a) * 1.3, top - 1.3),
                             (math.cos(a) * 0.8, math.sin(a) * 0.8, -1.0), 1.3, 0.18, seed=1205 + k))
    parts += chain("RIsLChain", mm["riron"], (2.6, -0.4, top - 0.7), (3.4, -0.9, 0.0), link=0.26)
    parts += chain("RIsLChain2", mm["riron"], (-2.4, -1.2, top - 0.6), (-3.1, -1.9, 0.0), link=0.26)
    parts += floating_ring("RIsLOrbit", mm, 4.4, top - 1.0, 5, 1210, size=0.32)
    parts += cluster("RIsLCryC", mm, (-0.6, -1.9, top - 0.1), 3, 0.7, 0.16, 1206, spread=0.9)
    for k in range(3):  # a broken bit of observatory paving on the cap
        parts.append(at(dc.box("RIsLSlab", (0.9, 0.8, 0.14), (0, 0, 0), mm["stone"], bevel=0.02),
                        (-1.4 + k * 0.85, 1.6 - k * 0.2, top + 0.02), (rng.normal(0, 0.05), rng.normal(0, 0.05), rng.uniform(-0.2, 0.2))))
    for k in range(4):  # rocks lying on the cap
        r = rock("RIsLStone", mm["vrock_dark"], rng.uniform(0.2, 0.4), 1220 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-2, 2), rng.uniform(-1.8, 1.2), top - 0.15)))
        parts.append(r)
    return parts


@piece("Rift_Island_Small")
def rift_island_small(mm):
    """A small island adrift 2.4 m up (walk-through dressing): a craggy cap, a short root, blue crystals on top and
    a magenta one hanging under it."""
    parts = island("RIsS", mm, 1.3, 4.0, 1.6, 1231, flat=0.24)
    parts += cluster("RIsSCry", mm, (0.2, 0.0, 3.9), 3, 0.9, 0.2, 1232, m=mm["rcrystal_blue"])
    parts.append(crystal("RIsSHang", mm["rcrystal"], (0.3, -0.2, 3.1), (0.3, -0.2, -1.0), 0.8, 0.13, seed=1234))
    parts += floating_ring("RIsSOrbit", mm, 1.9, 3.4, 3, 1233, size=0.16)
    return parts


@piece("Rift_Rock")
def rift_rock(mm):
    """A void boulder, 2.6 m: blue-black rock veined with light, a crystal clutch breaking out of its flank."""
    rng = np.random.default_rng(1241)
    parts = [rock_slab("RRock", mm["vrock"], (2.6, 2.1, 2.0), 1242, 0.4, 1.1, levels=3)]
    r = rock("RRockB", mm["vrock_dark"], 0.8, 1243, 0.7)
    r.data.transform(Matrix.Translation((1.2, -0.7, 0)))
    parts.append(r)
    for k in range(4):  # glowing veins
        a = Vector((rng.uniform(-1.0, 1.0), -1.05, rng.uniform(0.4, 1.6)))
        d = Vector((rng.normal(), 0, rng.normal())).normalized() * rng.uniform(0.5, 0.9)
        parts.append(ak.log("RRockVein", a, a + d, 0.035, mm["rcrystal"], sides=5))
    parts += cluster("RRockCry", mm, (-0.7, -0.6, 1.3), 4, 1.0, 0.24, 1244, spread=0.9, up=0.6)
    return parts


@piece("Rift_Wall")
def rift_wall(mm):
    """A void-rock cliff, 6 m long, 5 m high, 1.8 m deep: strata of blue-black rock, a seam of crystal
    breaking out across its face, talus at its foot (blocks, fades)."""
    rng = np.random.default_rng(1251)
    parts = []
    z = 0.0
    k = 0
    while z < 4.7:
        bh = min(rng.uniform(1.3, 2.0), 5.0 - z)
        o = rock_slab("RWallLayer", mm["vrock"] if k % 2 == 0 else mm["vrock_dark"],
                      (6.0 * rng.uniform(0.9, 1.0) - k * 0.2, 1.8 - k * 0.2, bh + 0.3), 1252 + k, 0.36, 0.9, levels=3)
        o.data.transform(Matrix.Translation((rng.uniform(-0.2, 0.2), k * 0.1, z)))
        parts.append(o)
        z += bh
        k += 1
    for j in range(4):  # the crystal seam
        x = -2.2 + j * 1.4 + rng.uniform(-0.2, 0.2)
        parts += cluster("RWallCry", mm, (x, -0.85, 1.6 + j * 0.45), 3, 0.8, 0.18, 1260 + j, spread=1.2, up=0.25)
    for j in range(5):
        r = rock("RWallTalus", mm["vrock_dark"], rng.uniform(0.3, 0.6), 1270 + j, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-2.8, 2.8), -1.1 - rng.uniform(0, 0.4), 0)))
        parts.append(r)
    return parts


@piece("Rift_Debris")
def rift_debris(mm):
    """Debris hanging still in the air, 4 m across (walk-through): rock shards, dressed blocks and a column
    drum turning slowly at 1.6–4 m."""
    rng = np.random.default_rng(1281)
    parts = []
    for k in range(7):
        r = rock("RDebRock", mm["vrock"] if k % 2 else mm["vrock_dark"], rng.uniform(0.18, 0.5), 1282 + k, 0.7)
        r.data.transform(Matrix.Translation((rng.uniform(-1.9, 1.9), rng.uniform(-1.9, 1.9), rng.uniform(1.6, 4.0)))
                         @ Matrix.Rotation(rng.uniform(0, 3), 4, "Y"))
        parts.append(r)
    for k in range(4):
        parts.append(at(dc.box("RDebBlock", (rng.uniform(0.4, 0.7), rng.uniform(0.3, 0.5), rng.uniform(0.25, 0.4)),
                               (0, 0, 0), mm["stone"], bevel=0.03),
                        (rng.uniform(-1.8, 1.8), rng.uniform(-1.8, 1.8), rng.uniform(2.0, 3.8)),
                        (rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(0, 3))))
    parts.append(drum("RDebDrum", mm["stone"], 0.4, 0.5, (0.6, -0.4, 2.9), tilt=(0.9, 0.3, 0)))
    for k in range(3):
        parts.append(crystal("RDebShard", mm["rcrystal"], (rng.uniform(-1.5, 1.5), rng.uniform(-1.5, 1.5), rng.uniform(2.0, 3.5)),
                             (rng.normal(), rng.normal(), rng.normal()), 0.5, 0.09, seed=1295 + k, tip=0.5))
    return parts


# ============================================================================= crystals, obelisk, spire, tendrils
@piece("Rift_Crystal_Cluster")
def rift_crystal_cluster(mm):
    """A clutch of magenta crystals, 2.2 m high, out of a cracked void-rock mound, with a few ice-blue ones."""
    parts = [rock_slab("RCCMound", mm["vrock_dark"], (1.9, 1.7, 0.6), 1301, 0.25, 1.5, levels=2)]
    parts += cluster("RCC", mm, (0, 0, 0.35), 7, 2.0, 0.42, 1302)
    parts += cluster("RCCB", mm, (0.7, -0.5, 0.25), 3, 0.8, 0.18, 1303, m=mm["rcrystal_blue"], spread=0.9)
    parts += cluster("RCCS", mm, (-0.8, 0.4, 0.2), 3, 0.6, 0.14, 1304, spread=1.0)
    return parts


@piece("Rift_Crystal_Spire")
def rift_crystal_spire(mm):
    """One great ice-blue crystal, 5.2 m, leaning a little, magenta crystals at its foot and three shards
    orbiting its middle."""
    parts = [rock_slab("RCSBase", mm["vrock"], (2.0, 1.8, 0.7), 1311, 0.28, 1.4, levels=2)]
    parts.append(crystal("RCSMain", mm["rcrystal_blue"], (0, 0, 0.3), (0.12, 0.05, 1.0), 5.2, 0.55, sides=6, seed=1312, tip=0.22))
    parts.append(crystal("RCSSide", mm["rcrystal_blue"], (0.45, 0.2, 0.3), (0.5, 0.2, 1.0), 2.6, 0.3, seed=1313))
    parts += cluster("RCSFoot", mm, (-0.4, -0.3, 0.4), 4, 1.1, 0.22, 1314, spread=0.9)
    for k in range(3):
        a = 2 * math.pi * k / 3
        parts.append(crystal("RCSOrbit", mm["rcrystal"], (math.cos(a) * 1.4, math.sin(a) * 1.4, 2.6 + k * 0.4),
                             (math.cos(a + 1.6), math.sin(a + 1.6), 0.4), 0.7, 0.12, seed=1315 + k, tip=0.4))
    return parts


@piece("Rift_Obelisk")
def rift_obelisk(mm):
    """A void obelisk, 5.4 m: a tapered black obsidian shaft cut with glowing runes on a stepped plinth, its
    capstone hanging free above it, ringed by small stones."""
    parts = [dc.box("ROPlinth", (2.2, 2.2, 0.35), (0, 0, 0.175), mm["stone"], bevel=0.04),
             dc.box("ROPlinth2", (1.6, 1.6, 0.3), (0, 0, 0.5), mm["stone"], bevel=0.04)]
    parts.append(dc.box("ROShaft", (0.95, 0.95, 3.6), (0, 0, 2.45), mm["obsidian"], bevel=0.03, taper=(0.72, 0.72)))
    for s in range(4):  # runes down every face
        f = runes("RORune", mm, 0.7, 1.1, 3.8, -0.47 + 0.02 * 0, 1321 + s, n=5)
        orient(f, Matrix.Rotation(math.pi / 2 * s, 4, "Z") @ Matrix.Translation((0, 0.0 + 0.012 * (1), 0)))
        for o in f:  # lean the strokes back onto the tapering face
            for v in o.data.vertices:
                k = (v.co.z - 0.65) / 3.6
                v.co.x *= 1.0 - 0.28 * k * 0.5
                v.co.y *= 1.0 - 0.28 * k * 0.5
        parts += f
    cap = dc.cone("ROCap", 0.5, 0.0, 0.8, (0, 0, 4.95), mm["obsidian"], segs=4, rot=(0, 0, math.pi / 4))
    parts.append(cap)
    parts.append(dc.cone("ROCapBase", 0.36, 0.5, 0.18, (0, 0, 4.47), mm["obsidian"], segs=4, rot=(0, 0, math.pi / 4)))
    parts.append(dc.lathe("ROHalo", [(0.7, 4.38), (0.76, 4.38), (0.76, 4.41), (0.7, 4.41)], mm["rune"], segments=24))
    parts += floating_ring("ROOrbit", mm, 1.5, 2.2, 6, 1330, size=0.16, m=mm["obsidian"])
    return parts


@piece("Rift_Spire_Alien")
def rift_spire_alien(mm):
    """An alien spire, 7.5 m: a ribbed, twisting horn of dark growth on a root flare, its ribs spiralling up
    to a glowing tip, pods along its flanks (blocks, fades)."""
    parts = []
    prof = [(1.3, 0.0), (1.0, 0.3), (0.75, 1.2), (0.6, 2.6), (0.45, 4.2), (0.3, 5.6), (0.16, 6.7), (0.03, 7.4)]
    core = dc.lathe("RSACore", prof, mm["tendril"], segments=12)
    for v in core.data.vertices:  # the horn bends and twists as it rises
        t = v.co.z / 7.4
        a = t * 1.8
        x, y = v.co.x, v.co.y
        v.co.x = x * math.cos(a) - y * math.sin(a) + 0.7 * t * t
        v.co.y = x * math.sin(a) + y * math.cos(a)
    parts.append(uv(core, 1.2))
    for k in range(5):  # ribs spiralling up
        pts, rad = [], []
        for i in range(9):
            t = i / 8
            z = 0.2 + t * 6.6
            r = np.interp(z, [p[1] for p in prof], [p[0] for p in prof]) + 0.06
            a = 2 * math.pi * k / 5 + t * 3.4 + t * 1.8
            pts.append((math.cos(a) * r + 0.7 * (z / 7.4) ** 2, math.sin(a) * r, z))
            rad.append(0.11 * (1.0 - 0.7 * t))
        parts.append(dc.tube("RSARib", pts, rad, mm["vrock_dark"], sides=5))
    parts.append(crystal("RSATip", mm["rcrystal"], (0.7, 0, 7.2), (0.25, 0, 1.0), 1.1, 0.12, seed=1341))
    for k in range(3):  # glowing veins between the ribs
        pts = []
        for i in range(8):
            t = i / 7
            z = 0.4 + t * 5.8
            r = np.interp(z, [p[1] for p in prof], [p[0] for p in prof]) + 0.015
            a = 2 * math.pi * k / 3 + 0.6 + t * 5.2
            pts.append((math.cos(a) * r + 0.7 * (z / 7.4) ** 2, math.sin(a) * r, z))
        parts.append(dc.tube("RSAVein", pts, [0.035] * 8, mm["rcrystal"], sides=4))
    for k in range(4):  # pods
        a = 2 * math.pi * k / 4 + 0.4
        z = 1.4 + k * 1.1
        r = np.interp(z, [p[1] for p in prof], [p[0] for p in prof])
        parts.append(dc.sphere("RSAPod", 0.2, (math.cos(a) * (r + 0.1) + 0.7 * (z / 7.4) ** 2, math.sin(a) * (r + 0.1), z),
                               mm["rcrystal"], scale=(1.0, 1.0, 1.4), segs=8, rings=6))
    for k in range(6):  # root flare
        a = 2 * math.pi * k / 6
        parts.append(dc.tube("RSARoot", [(math.cos(a) * 0.9, math.sin(a) * 0.9, 0.5), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.2),
                                         (math.cos(a) * 1.9, math.sin(a) * 1.9, 0.0)], [0.22, 0.15, 0.06], mm["tendril"], sides=6))
    return parts


@piece("Rift_Tendrils")
def rift_tendrils(mm):
    """Void tendrils, 2.8 m: ribbed stalks curling up out of a cracked mound, each tipped with a glowing bulb."""
    rng = np.random.default_rng(1351)
    parts = [rock_slab("RTenMound", mm["vrock_dark"], (1.8, 1.6, 0.5), 1352, 0.25, 1.5, levels=2)]
    for k in range(6):
        a = 2 * math.pi * k / 6 + rng.uniform(-0.3, 0.3)
        h = rng.uniform(1.6, 2.8)
        bend = rng.uniform(0.4, 0.9)
        pts = []
        for i in range(7):
            t = i / 6
            pts.append((math.cos(a) * (0.3 + bend * math.sin(t * 2.6)), math.sin(a) * (0.3 + bend * math.sin(t * 2.6)),
                        0.3 + t * h))
        rad = [0.14 * (1.0 - 0.6 * i / 6) for i in range(7)]
        tube = dc.tube("RTen", pts, rad, mm["tendril"], sides=6)
        for v in tube.data.vertices:  # ribbing
            v.co.x *= 1.0 + 0.08 * math.sin(v.co.z * 18.0)
            v.co.y *= 1.0 + 0.08 * math.sin(v.co.z * 18.0)
        parts.append(tube)
        parts.append(dc.sphere("RTenBulb", 0.13, pts[-1], mm["rcrystal"] if k % 2 else mm["rcrystal_blue"],
                               scale=(1.0, 1.0, 1.3), segs=8, rings=6))
    return parts


# ============================================================================= bridges, arch, stairs, platform
def deck(name, mm, length, width, y0, y1, seed, z=0.26):
    """A run of dressed slabs along Y from y0 to y1 (deck top at z), each a little out of true."""
    rng = np.random.default_rng(seed)
    parts = []
    n = max(1, int((y1 - y0) / 0.9))
    for k in range(n):
        a = y0 + (y1 - y0) * k / n
        b = y0 + (y1 - y0) * (k + 1) / n
        parts.append(at(dc.box(name, (width, b - a - 0.04, 0.3), (0, 0, 0), mm["stone"], bevel=0.03),
                        (rng.uniform(-0.03, 0.03), (a + b) / 2, z - 0.15 + rng.uniform(-0.02, 0.02)),
                        (rng.normal(0, 0.01), rng.normal(0, 0.015), rng.normal(0, 0.01))))
    return parts


def parapet(name, mm, x, y0, y1, seed):
    """Low parapet blocks along Y at x with gaps between, a rune stroke on every other."""
    rng = np.random.default_rng(seed)
    parts = []
    y = y0
    k = 0
    while y < y1 - 0.4:
        ln = min(rng.uniform(0.9, 1.4), y1 - y)
        parts.append(dc.box(name, (0.42, ln - 0.08, 0.7), (x, y + ln / 2, 0.6), mm["stone"], bevel=0.04))
        if k % 2 == 0:
            parts.append(dc.box(name + "Rune", (0.03, 0.3, 0.06), (x - math.copysign(0.215, x), y + ln / 2, 0.62), mm["rune"]))
        y += ln
        k += 1
    return parts


@piece("Rift_Bridge")
def rift_bridge(mm):
    """A bridge span hanging in space, 9 m along Y (Godot Z), 3.6 m wide: a slab deck at 0.26 m, parapets,
    a rough rock keel under it with crystals, and the chains that hold it to nothing."""
    parts = deck("RBrDeck", mm, 9.0, 3.2, -4.5, 4.5, 1401)
    parts += parapet("RBrPar", mm, -1.7, -4.5, 4.5, 1402)
    parts += parapet("RBrPar", mm, 1.7, -4.5, 4.5, 1403)
    for s in (-1, 1):  # the fascia: an edge of dark rock under each parapet
        o = rock_slab("RBrKeel", mm["vrock_dark"], (0.6, 9.0, 0.35), 1404 + s, 0.12, 2.0, levels=2)
        o.data.transform(Matrix.Translation((s * 1.75, 0, -0.1)))
        parts.append(o)
    for y in (-4.2, 4.2):
        for s in (-1, 1):
            parts.append(dc.box("RBrPost", (0.5, 0.5, 1.5), (s * 1.7, y, 0.75), mm["obsidian"], bevel=0.04, taper=(0.7, 0.7)))
            parts.append(crystal("RBrPostCry", mm["rcrystal_blue"], (s * 1.7, y, 1.5), (0, 0, 1), 0.45, 0.12, seed=1410 + int(y)))
            parts += chain("RBrChain", mm["riron"], (s * 1.7, y, 1.35), (s * 2.6, y + 0.2 * s, 3.4), link=0.22)
    return parts


@piece("Rift_Bridge_Broken")
def rift_bridge_broken(mm):
    """The same span broken in the middle: a 2.4 m gap where slabs drift apart in the air, jagged ends, a
    parapet block fallen across (the gap blocks; the ends are walkable)."""
    rng = np.random.default_rng(1421)
    parts = deck("RBBDeck", mm, 3.3, 3.2, -4.5, -1.2, 1422) + deck("RBBDeck", mm, 3.3, 3.2, 1.2, 4.5, 1423)
    parts += parapet("RBBPar", mm, -1.7, -4.5, -1.3, 1424) + parapet("RBBPar", mm, 1.7, 1.3, 4.5, 1425)
    parts += parapet("RBBPar", mm, 1.7, -4.5, -1.8, 1426) + parapet("RBBPar", mm, -1.7, 1.8, 4.5, 1427)
    for s in (-1, 1):
        o = rock_slab("RBBKeel", mm["vrock_dark"], (3.6, 3.3, 0.35), 1428 + s, 0.16, 1.6, levels=2)
        o.data.transform(Matrix.Translation((0, s * 2.85, -0.1)))
        parts.append(o)
    for k in range(6):  # slabs and blocks adrift in the gap
        parts.append(at(dc.box("RBBDrift", (rng.uniform(0.7, 1.2), rng.uniform(0.5, 0.8), 0.3), (0, 0, 0), mm["stone"], bevel=0.03),
                        (rng.uniform(-1.4, 1.4), rng.uniform(-0.9, 0.9), rng.uniform(0.5, 2.6)),
                        (rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0, 3))))
    for k in range(4):
        r = rock("RBBGrit", mm["vrock"], rng.uniform(0.12, 0.25), 1440 + k, 0.7)
        r.data.transform(Matrix.Translation((rng.uniform(-1.5, 1.5), rng.uniform(-1.0, 1.0), rng.uniform(0.8, 3.2))))
        parts.append(r)
    parts += cluster("RBBCry", mm, (1.2, -1.4, 0.2), 3, 0.9, 0.16, 1445, spread=1.0, up=0.4)
    parts += cluster("RBBCryB", mm, (-1.1, 1.4, 0.2), 3, 0.7, 0.14, 1446, m=mm["rcrystal_blue"], spread=1.0, up=0.4)
    return parts


@piece("Rift_Arch_Impossible")
def rift_arch_impossible(mm):
    """An impossible arch, 6.4 m: two obelisk piers whose lintel twists a quarter turn as it crosses (it meets
    the right pier on its side), a second lintel hanging behind it at the wrong height, glowing joints; a 4 m
    passage between the piers."""
    parts = []
    for s in (-1, 1):
        parts.append(dc.box("RAIPlinth", (1.6, 1.6, 0.4), (s * 2.8, 0, 0.2), mm["stone"], bevel=0.04))
        for k in range(5):  # stacked pier blocks, each turned a little more
            z = 0.4 + k * 0.95
            parts.append(at(dc.box("RAIPier", (1.15, 1.15, 0.88), (0, 0, 0), mm["stone"], bevel=0.04),
                            (s * 2.8, 0, z + 0.44), (0, 0, s * k * 0.12)))
            parts.append(dc.box("RAIJoint", (1.0, 1.0, 0.06), (s * 2.8, 0, z + 0.9), mm["rune"]))
    n = 11
    for k in range(n):  # the twisting lintel: blocks along X, rolled about X a little more each
        t = k / (n - 1)
        x = -3.3 + t * 6.6
        roll = t * math.pi / 2
        parts.append(at(dc.box("RAILintel", (0.56, 0.95, 0.75), (0, 0, 0), mm["stone"] if k % 2 else mm["vrock"], bevel=0.03),
                        (x, 0, 5.55 + 0.15 * math.sin(t * math.pi)), (roll, 0, 0)))
    for k in range(7):  # the second, wrong lintel hanging behind, lower, broken mid-way
        t = k / 6
        if k == 3:
            continue
        parts.append(at(dc.box("RAIGhost", (0.82, 0.6, 0.5), (0, 0, 0), mm["obsidian"], bevel=0.03),
                        (-2.4 + t * 4.8, 1.0, 4.4 - 0.35 * t), (0, 0.08 * (k - 3), 0)))
    parts.append(crystal("RAIKey", mm["rcrystal"], (0, 0, 6.0), (0, 0, 1), 0.9, 0.22, seed=1461))
    parts.append(crystal("RAIKeyDown", mm["rcrystal"], (0, 0, 5.1), (0, 0, -1), 0.6, 0.16, seed=1462))
    parts += floating_ring("RAIOrbit", mm, 0.9, 5.6, 4, 1463, size=0.12, m=mm["obsidian"])
    return parts


@piece("Rift_Stairs")
def rift_stairs(mm):
    """Floating stairs, 3.2 m wide, rising 1.5 m over 3 m along -Y: five slabs hanging apart with stones and
    crystals under each (walkable)."""
    rng = np.random.default_rng(1471)
    parts = []
    for k in range(5):
        y = 1.2 - k * 0.6
        z = 0.3 * (k + 1)
        parts.append(at(dc.box("RStStep", (3.2, 0.62, 0.22), (0, 0, 0), mm["stone"], bevel=0.03),
                        (rng.uniform(-0.04, 0.04), y, z - 0.11), (0, 0, rng.normal(0, 0.015))))
        parts.append(dc.box("RStRune", (2.4, 0.03, 0.04), (0, y - 0.32, z - 0.12), mm["rune"]))
        r = rock("RStUnder", mm["vrock_dark"], rng.uniform(0.25, 0.4), 1472 + k, 0.9, stretch=(2.2, 0.6))
        r.data.transform(Matrix.Translation((rng.uniform(-0.5, 0.5), y, max(0.0, z - 0.6))))
        parts.append(r)
    parts += cluster("RStCry", mm, (-1.4, 1.2, 0.0), 3, 0.8, 0.16, 1480, m=mm["rcrystal_blue"])
    return parts


@piece("Rift_Platform_Fractured")
def rift_platform_fractured(mm):
    """A round platform of dressed stone, 5 m across, fractured into seven shards, a few lifted and tilted over
    the glowing void showing through the cracks (crumbling-ground dressing, walk-through)."""
    rng = np.random.default_rng(1491)
    parts = []
    n = 7
    for k in range(n):
        a0 = 2 * math.pi * k / n + rng.uniform(-0.12, 0.12)
        a1 = 2 * math.pi * (k + 1) / n + rng.uniform(-0.12, 0.12)
        pts = [(0.0, 0.0)]
        for i in range(5):
            a = a0 + (a1 - a0) * i / 4
            r = 2.5 * rng.uniform(0.93, 1.0)
            pts.append((math.cos(a) * r, math.sin(a) * r))
        cx = sum(p[0] for p in pts) / len(pts)
        cy = sum(p[1] for p in pts) / len(pts)
        pts = [(cx + (x - cx) * 0.94, cy + (y - cy) * 0.94) for x, y in pts]
        bm = bmesh.new()
        bot = [bm.verts.new((x, y, -0.05)) for x, y in pts]
        top = [bm.verts.new((x, y, 0.16)) for x, y in pts]
        bm.faces.new(list(reversed(bot)))
        bm.faces.new(top)
        m = len(pts)
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((bot[i], bot[j], top[j], top[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = uv(dc.mesh_object("RPFShard", bm, mm["stone"]), 0.7)
        for p in o.data.polygons:
            p.use_smooth = False
        lift = 0.0 if k % 3 else rng.uniform(0.25, 0.6)
        tilt = Matrix.Rotation(rng.normal(0, 0.05 + lift * 0.15), 4, "X") @ Matrix.Rotation(rng.normal(0, 0.05 + lift * 0.15), 4, "Y")
        o.data.transform(Matrix.Translation((cx * 0.08 * (1 + lift), cy * 0.08 * (1 + lift), lift)) @ tilt)
        parts.append(o)
    parts.append(dc.cone("RPFVoid", 2.45, 2.45, 0.02, (0, 0, -0.04), mm["membrane"], segs=24))
    parts.append(dc.lathe("RPFRing", [(2.5, 0.0), (2.62, 0.0), (2.62, 0.1), (2.5, 0.1)], mm["rune"], segments=28))
    for k in range(5):  # grit lifting off the cracks
        r = rock("RPFGrit", mm["vrock"], rng.uniform(0.08, 0.16), 1500 + k, 0.7)
        a = rng.uniform(0, 2 * math.pi)
        r.data.transform(Matrix.Translation((math.cos(a) * rng.uniform(0.5, 2.0), math.sin(a) * rng.uniform(0.5, 2.0),
                                             rng.uniform(0.5, 1.6))))
        parts.append(r)
    return parts


# ============================================================================= portal, anchor, orrery, beacon
@piece("Rift_Portal")
def rift_portal(mm):
    """A rift portal, 4.6 m: a torn oval of void membrane standing on a stepped dais, ringed by fourteen dark
    stones hanging in an oval round it, an inner ring of light, crystals at its feet (the passage blocks only
    at the side stones)."""
    parts = [dc.box("RPDais", (4.4, 2.2, 0.3), (0, 0, 0.15), mm["stone"], bevel=0.04),
             dc.box("RPDais2", (3.4, 1.6, 0.25), (0, 0, 0.42), mm["stone"], bevel=0.04)]
    cy, cz, rx, rz = 0.0, 2.6, 1.35, 2.0
    mem = dc.cone("RPMembrane", 1.0, 1.0, 0.06, (0, 0, 0), mm["membrane"], segs=28, rot=(math.pi / 2, 0, 0))
    mem.data.transform(Matrix.Translation((0, cy, cz)) @ Matrix.Diagonal((rx, 1.0, rz, 1.0)))
    parts.append(mem)
    ring = []
    for i in range(29):
        a = 2 * math.pi * i / 28
        ring.append((math.cos(a) * (rx + 0.05), cy - 0.02, cz + math.sin(a) * (rz + 0.05)))
    parts.append(dc.tube("RPRim", ring, [0.06] * 29, mm["rune"], sides=5, cap=False))
    inner = []
    for i in range(25):
        a = 2 * math.pi * i / 24
        inner.append((math.cos(a) * rx * 0.55, cy - 0.05, cz + math.sin(a) * rz * 0.55))
    parts.append(dc.tube("RPInner", inner, [0.025] * 25, mm["rcrystal_blue"], sides=4, cap=False))
    for arm in range(3):  # the torn light spirals in towards a dark eye
        pts = []
        for i in range(12):
            t = i / 11
            a = arm * 2 * math.pi / 3 + t * 3.8
            rr = 0.95 - 0.82 * t
            pts.append((math.cos(a) * rx * rr, cy - 0.04, cz + math.sin(a) * rz * rr))
        parts.append(dc.tube("RPSwirl", pts, [0.05 - 0.035 * i / 11 for i in range(12)], mm["rune"] if arm else mm["rcrystal"],
                             sides=4))
    eye = dc.cone("RPEye", 0.32, 0.32, 0.03, (0, 0, 0), mm["void"], segs=16, rot=(math.pi / 2, 0, 0))
    eye.data.transform(Matrix.Translation((0, cy - 0.05, cz)) @ Matrix.Diagonal((1.0, 1.0, rz / rx, 1.0)))
    parts.append(eye)
    rng = np.random.default_rng(1511)
    for k in range(14):
        a = 2 * math.pi * k / 14 + 0.11
        p = (math.cos(a) * (rx + 0.55), cy + rng.uniform(-0.15, 0.15), cz + math.sin(a) * (rz + 0.55))
        parts.append(at(dc.box("RPStone", (0.42, 0.5, 0.62), (0, 0, 0), mm["obsidian"] if k % 3 else mm["vrock"], bevel=0.04,
                               taper=(0.7, 0.8)), p, (0, -a + math.pi / 2, 0)))
        if k % 4 == 0:
            parts.append(dc.box("RPStoneRune", (0.05, 0.03, 0.3), (p[0], p[1] - 0.26, p[2]), mm["rune"]))
    for s in (-1, 1):
        parts += cluster("RPCry", mm, (s * 1.9, -0.3, 0.3), 3, 1.0, 0.2, 1520 + s, spread=0.7)
    return parts


@piece("Rift_Anchor")
def rift_anchor(mm):
    """A rift anchor (switch model, FP-13c), 3.4 m: a lodestone of blue crystal held in an iron cage on four
    posts over a stone plinth, four chains staked out into the ground round it."""
    parts = [dc.lathe("RAnPlinth", [(1.0, 0.0), (1.0, 0.25), (0.8, 0.32), (0.75, 0.6), (0.0, 0.62)], mm["stone"], segments=8)]
    uv(parts[0], 0.6)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        x, y = math.cos(a) * 0.55, math.sin(a) * 0.55
        parts.append(dc.box("RAnPost", (0.14, 0.14, 2.5), (x, y, 1.85), mm["riron"], bevel=0.02))
        parts.append(dc.cone("RAnFinial", 0.1, 0.0, 0.3, (x, y, 3.25), mm["riron"], segs=4))
        sx, sy = math.cos(a) * 2.2, math.sin(a) * 2.2
        parts.append(dc.box("RAnStake", (0.12, 0.12, 0.6), (sx, sy, 0.2), mm["riron"], rot=(0.3 * math.sin(a), -0.3 * math.cos(a), 0)))
        parts.append(dc.lathe("RAnStakeRing", [(0.12, 0.42), (0.18, 0.46), (0.12, 0.5)], mm["riron"], segments=6, center=(sx, sy, 0)))
        parts += chain("RAnChain", mm["riron"], (sx, sy, 0.45), (x * 0.9, y * 0.9, 2.3), link=0.24)
    for z in (0.85, 2.0, 3.05):  # cage bands
        parts.append(dc.lathe("RAnBand", [(0.6, z - 0.04), (0.62, z), (0.6, z + 0.04)], mm["riron"], segments=8))
    parts.append(crystal("RAnStone", mm["rcrystal_blue"], (0, 0, 1.05), (0, 0, 1), 1.7, 0.32, sides=6, seed=1531, tip=0.3))
    parts.append(crystal("RAnStoneDown", mm["rcrystal_blue"], (0, 0, 1.6), (0, 0, -1), 0.6, 0.26, sides=6, seed=1532, tip=0.6))
    parts += runes("RAnRune", mm, 1.0, 0.1, 0.25, -0.98, 1533, n=1)
    return parts


@piece("Rift_Orrery")
def rift_orrery(mm):
    """The broken orrery of the Meridian observatory, 4.6 m: bronze armillary rings tilted every way round a
    glowing core, two rings snapped and hanging open, a fluted stone pedestal, little planets on their arms."""
    parts = [dc.lathe("ROrBase", [(1.3, 0.0), (1.3, 0.3), (1.05, 0.38), (0.5, 0.5), (0.36, 0.6), (0.3, 1.3), (0.55, 1.45),
                                  (0.6, 1.55), (0.0, 1.56)], mm["stone"], segments=16)]
    uv(parts[0], 0.6)
    parts.append(drum("ROrNeck", mm["stone"], 0.32, 0.8, (0, 0, 0.95)))
    core_z = 3.0
    parts.append(dc.sphere("ROrCore", 0.42, (0, 0, core_z), mm["rcrystal"], segs=14, rings=8))
    parts.append(dc.tube("ROrAxis", [(0, 0, 1.5), (0, 0, core_z - 0.4)], [0.07, 0.05], mm["rbronze"], sides=6))
    rings = [(1.5, (0.0, 0.0, 0.0), 2 * math.pi), (1.3, (1.2, 0.0, 0.4), 2 * math.pi), (1.15, (0.4, 1.1, 0.0), 2 * math.pi),
             (1.7, (0.25, -0.5, 0.8), 1.4 * math.pi), (0.95, (1.57, 0.3, 0.0), 1.2 * math.pi)]
    for k, (r, rot, span) in enumerate(rings):
        n = 28 if span > 6 else 20
        pts = [(math.cos(span * i / n) * r, math.sin(span * i / n) * r, 0) for i in range(n + 1)]
        o = dc.tube("ROrRing", pts, [(0.05, 0.09)] * (n + 1), mm["rbronze"], sides=4, cap=span < 6)
        o.data.transform(Matrix.Translation((0, 0, core_z)) @ dc._euler_m(rot))
        parts.append(o)
        # a little planet on every other ring
        if k % 2 == 0:
            a = 0.9 + k
            p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
            p = dc._euler_m(rot) @ p
            parts.append(dc.sphere("ROrPlanet", 0.14 + 0.04 * k, (p.x, p.y, p.z + core_z),
                                   mm["rcrystal_blue"] if k else mm["obsidian"], segs=10, rings=6))
    for k in range(6):  # the zodiac ring of the pedestal top: bronze teeth
        a = 2 * math.pi * k / 6
        parts.append(dc.box("ROrTooth", (0.08, 0.2, 0.12), (math.cos(a) * 0.55, math.sin(a) * 0.55, 1.6), mm["rbronze"],
                            rot=(0, 0, a)))
    parts += floating_ring("ROrDebris", mm, 2.1, 1.3, 4, 1541, size=0.14, m=mm["rbronze"])
    return parts


@piece("Rift_Beacon")
def rift_beacon(mm):
    """A wayfinder beacon, 3.6 m: an iron tripod mast with guy chains, a caged ice-blue lamp crystal at the top
    and torn signal pennants (the Wayfinders' camp light; put a RIFTBLUE light near it)."""
    parts = []
    for k in range(3):
        a = 2 * math.pi * k / 3
        parts.append(ak.beam("RBeLeg", (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.0), (0, 0, 3.0), 0.1, mm["riron"]))
        parts.append(dc.box("RBeFoot", (0.3, 0.3, 0.12), (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.06), mm["stone"], bevel=0.02))
    for z, r in ((3.0, 0.3), (3.6, 0.26)):  # the cage: two bands and a cap, open between the bars
        parts.append(dc.lathe("RBeBand", [(r, z - 0.03), (r + 0.03, z), (r, z + 0.03)], mm["riron"], segments=6))
    parts.append(dc.cone("RBeCap", 0.3, 0.05, 0.22, (0, 0, 3.72), mm["riron"], segs=6))
    for k in range(6):  # cage bars (the lathe is the frame; the light shows between the bars)
        a = 2 * math.pi * k / 6
        parts.append(dc.box("RBeBar", (0.04, 0.04, 0.55), (math.cos(a) * 0.33, math.sin(a) * 0.33, 3.3), mm["riron"]))
    parts.append(crystal("RBeLamp", mm["rcrystal_blue"], (0, 0, 3.02), (0, 0, 1), 0.55, 0.16, seed=1551, tip=0.4))
    parts.append(crystal("RBeLampB", mm["rcrystal_blue"], (0, 0, 3.12), (0, 0, -1), 0.12, 0.16, seed=1552, tip=1.0))
    for k in range(2):  # pennants on a cross-arm
        parts.append(dc.box("RBeArm", (1.0, 0.05, 0.05), (0, 0, 2.55 - k * 0.4), mm["riron"], rot=(0, 0, k * 1.2)))
        p = prism("RBePennant", [(0.0, 0.0), (0.55, -0.12), (0.0, -0.4)], -0.01, 0.01, mm["tendril"])
        p.data.transform(Matrix.Translation((0.5, 0, 2.53 - k * 0.4)) @ Matrix.Rotation(k * 1.2, 4, "Z"))
        parts.append(p)
    return parts


# ============================================================================= gravity well, column ruin
@piece("Rift_Gravity_Well")
def rift_gravity_well(mm):
    """Ground torn into a gravity well, 5 m across (walk-through dressing under a `gravity_well` hazard): paving
    stones drawn into a spiral that sinks towards a black eye ringed with light, pebbles lifted along the swirl."""
    rng = np.random.default_rng(1561)
    parts = []
    for k in range(22):  # stones along two spiral arms, smaller and tilted towards the eye
        arm = k % 2
        t = (k // 2) / 11
        a = arm * math.pi + t * 3.6
        r = 2.4 * (1.0 - t * 0.82)
        s = 0.55 - 0.3 * t
        o = dc.box("RGWStone", (s * 1.4, s, 0.14), (0, 0, 0), mm["stone"] if k % 3 else mm["vrock"], bevel=0.02)
        at(o, (math.cos(a) * r, math.sin(a) * r, 0.04 - 0.12 * t), (0.25 * t, 0.0, a + 1.2))
        parts.append(o)
    parts.append(dc.sphere("RGWEye", 0.38, (0, 0, 0.05), mm["void"], scale=(1.0, 1.0, 0.3), segs=12, rings=6))
    parts.append(dc.lathe("RGWHalo", [(0.42, 0.06), (0.5, 0.06), (0.5, 0.09), (0.42, 0.09)], mm["rcrystal"], segments=20))
    parts.append(dc.lathe("RGWHalo2", [(1.25, 0.02), (1.3, 0.02), (1.3, 0.04), (1.25, 0.04)], mm["rune"], segments=28))
    for k in range(8):  # lifted pebbles
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.6, 2.2)
        s = rock("RGWPebble", mm["vrock"], rng.uniform(0.07, 0.15), 1570 + k, 0.8)
        s.data.transform(Matrix.Translation((math.cos(a) * r, math.sin(a) * r, rng.uniform(0.3, 1.4))))
        parts.append(s)
    return parts


@piece("Rift_Column_Ruin")
def rift_column_ruin(mm):
    """A broken column of the Meridian observatory: a fluted stump on its plinth, the upper drums and the
    capital floating apart above it in a crooked stack, crystals growing from the break."""
    parts = [dc.box("RCRPlinth", (1.5, 1.5, 0.35), (0, 0, 0.175), mm["stone"], bevel=0.04),
             drum("RCRStump", mm["stone"], 0.48, 1.6, (0, 0, 1.15))]
    tops = [(0.08, 0.05, 2.55, 0.12), (-0.1, 0.12, 3.5, -0.2), (0.15, -0.05, 4.4, 0.3)]
    for k, (x, y, z, tilt) in enumerate(tops):
        parts.append(drum("RCRDrum", mm["stone"], 0.46 - 0.02 * k, 0.8, (x, y, z), tilt=(tilt, tilt * 0.5, k)))
    cap = dc.lathe("RCRCap", [(0.42, -0.25), (0.5, -0.18), (0.48, -0.1), (0.68, 0.05), (0.8, 0.12), (0.8, 0.26), (0.0, 0.27)],
                   mm["stone"], segments=16)
    parts.append(at(uv(cap, 0.7), (0.2, 0.1, 5.15), (0.25, -0.15, 0.4)))
    parts.append(at(dc.box("RCRAbacus", (1.25, 1.25, 0.16), (0, 0, 0), mm["stone"], bevel=0.03), (0.24, 0.12, 5.42), (0.25, -0.15, 0.4)))
    parts += cluster("RCRCry", mm, (0, 0, 1.9), 4, 0.8, 0.22, 1581, spread=0.9, up=0.7)
    for k in range(4):
        r = rock("RCRChip", mm["stone"], 0.12, 1585 + k, 0.6)
        r.data.transform(Matrix.Translation((math.cos(k * 1.7) * 0.7, math.sin(k * 1.7) * 0.7, 2.0 + k * 0.5)))
        parts.append(r)
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = rift_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
