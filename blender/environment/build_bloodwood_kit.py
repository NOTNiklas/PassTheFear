"""Bloodwood region kit (FP-09b) -> assets/environment/ENV_<Set>_<Piece>.glb (static, pivot on the ground).

Region II, the Bloodwood (documentation/gameplay/REGION_BLOODWOOD.md §8.1):

    Blood   bloodwood trees (two sizes, giant border tree, the hollow tree), thorn thicket and thorn wall,
            surface roots, the Bloodbloom pod, glowing fungi, reeds, log, stump, mossy rock, boardwalk,
            cleansing lantern, warden standing stone
    Root    the Hollow Root dungeon: root-flesh wall, pillar, arch, heart sac, sphincter gate

It reuses the Ashmark kit's helpers, conventions and shared material library
(build_ashmark_kit.py, KIT_REFERENCE.md): metres, pivot on the ground at the piece centre, the front faces
-Y in Blender (+Z in Godot). New materials are "AM_*" library materials too, so the kit post-import
script swaps them for the library .tres. Run:
    .tools/bvenv/bin/python blender/environment/build_bloodwood_kit.py [name-prefix ...]
then import and bake (KIT_REFERENCE.md §1).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import build_ashmark_kit as ak  # noqa: E402  (also installs the one-segment kit bevel on dc.box)
import da_core as dc  # noqa: E402

M = dc.material
log, beam, rock, rock_slab, move, export = ak.log, ak.beam, ak.rock, ak.rock_slab, ak.move, ak.export
PIECES: dict = {}


def piece(name):
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def bw_mats():
    """The Bloodwood materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        blood_bark=M("AM_BloodBark", (0.045, 0.02, 0.019), "bark", roughness=0.88, seed=601),
        flesh=M("AM_RootFlesh", (0.11, 0.035, 0.033), "skin", roughness=0.55, seed=605),
        moss_rock=M("AM_MossRock", (0.12, 0.12, 0.1), "rock", roughness=0.92, seed=609),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        bark_pale=M("AM_BloodBarkPale", (0.09, 0.05, 0.04), "bark", roughness=0.85, seed=602),
        leaf=M("AM_BloodLeaf", (0.1, 0.012, 0.018), "fur", roughness=0.9, seed=603),
        moss=M("AM_Moss", (0.05, 0.075, 0.03), "fur", roughness=0.98, seed=604),
        thorn=M("AM_Thorn", (0.075, 0.055, 0.045), "bark", roughness=0.7, seed=606),
        fungus_cap=M("AM_FungusCap", (0.24, 0.17, 0.13), "skin", roughness=0.6, seed=607),
        petal=M("AM_BloomPetal", (0.3, 0.035, 0.05), "skin", roughness=0.5, seed=608),
        reed=M("AM_Reed", (0.19, 0.17, 0.085), "straw", roughness=0.95, seed=610),
        sap=M("AM_Sap", (0.32, 0.015, 0.02), "plain", roughness=0.12, emission=(0.22, 0.008, 0.012),
              emission_strength=0.6, textured=False),
        vein=M("AM_Vein", (0.5, 0.05, 0.08), "plain", roughness=0.3, emission=(0.9, 0.07, 0.12),
               emission_strength=4.0, textured=False),
        glow=M("AM_FungusGlow", (0.3, 0.75, 0.5), "plain", roughness=0.4, emission=(0.22, 0.95, 0.55),
               emission_strength=5.0, textured=False),
        lantern_glass=M("AM_LanternGlassCold", (0.32, 0.3, 0.26), "plain", roughness=0.2, textured=False),
    )


# ============================================================================= helpers
def skin_tree(name, m, seed, height, trunk_r=0.34, depth=2, lean=0.12, roots=5, root_reach=1.4, twist=0.28,
              branch_chance=0.7, start_z=0.4, force=False):
    """A branching trunk built from a skin-modifier skeleton (like the Ashmark charred tree).
    Returns (object, tips): tips are (position, direction, radius) of the branch ends, for canopy and thorns."""
    rng = np.random.default_rng(seed)
    verts, radii, edges, tips = [], [], [], []

    def add(p, r, parent=None):
        verts.append(Vector(p))
        radii.append(r)
        if parent is not None:
            edges.append((parent, len(verts) - 1))
        return len(verts) - 1

    def branch(start_i, d, length, r, lvl):
        cur = start_i
        p = verts[start_i]
        for k in range(4):
            d = (d + Vector(rng.normal(0, twist, 3))).normalized()
            d.z = max(d.z, -0.05)
            p = p + d * (length / 4)
            r *= 0.78
            cur = add(p, r, cur)
            if lvl > 0 and k in (1, 2, 3) and (rng.random() < branch_chance or (force and k != 2)):
                nd = (d + Vector((rng.normal(0, 1.1), rng.normal(0, 1.1), 0.35))).normalized()
                branch(cur, nd, length * 0.5, r * 0.75, lvl - 1)
        tips.append((Vector(p), Vector(d), r))

    root = add((0, 0, -0.25), trunk_r * 1.5)
    base = add((0, 0, start_z), trunk_r * 1.08, root)
    for k in range(roots):
        a = k * 2 * math.pi / roots + rng.normal(0, 0.3)
        ri = add((math.cos(a) * root_reach * 0.55, math.sin(a) * root_reach * 0.55, -0.02), trunk_r * 0.42, root)
        add((math.cos(a) * root_reach, math.sin(a) * root_reach, -0.14), trunk_r * 0.15, ri)
    d0 = Vector((rng.normal(0, lean), rng.normal(0, lean), 1)).normalized()
    branch(base, d0, height * 0.6, trunk_r, depth)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], edges, [])
    o = dc.link(bpy.data.objects.new(name, me))
    sk = o.modifiers.new("Skin", "SKIN")
    sk.use_smooth_shade = True
    for i, r in enumerate(radii):
        me.skin_vertices[0].data[i].radius = (r, r)
        me.skin_vertices[0].data[i].use_root = i == 0
    sub = o.modifiers.new("Sub", "SUBSURF")
    sub.levels = 1
    dc.apply_modifiers(o)
    dc.displace(o, 0.03 * trunk_r / 0.34, seed + 1, 6.0)
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 1.2)
    return o, tips


def leaf_clump(name, m, pos, size, seed, flat=0.55):
    """A loose canopy clump: a low-poly displaced ellipsoid."""
    o = dc.sphere(name, size, tuple(pos), m, scale=(1.0, 0.9, flat), segs=10, rings=6)
    dc.displace(o, 0.32 * size, seed, 1.8 / size)
    dc.box_uv(o, 1.0)
    return o


def thorns_along(name, m, a, b, r, count, seed, length=0.22):
    """Cone thorns pointing out of the segment a-b (radius r)."""
    rng = np.random.default_rng(seed)
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    x = d.orthogonal().normalized()
    y = d.cross(x)
    parts = []
    for k in range(count):
        t = rng.uniform(0.05, 0.95)
        ang = rng.uniform(0, 2 * math.pi)
        n = (x * math.cos(ang) + y * math.sin(ang) + d * 0.35).normalized()
        base = a.lerp(b, t) + n * r * 0.8
        ln = length * rng.uniform(0.7, 1.3)
        c = dc.cone(name, r * 0.38 + 0.01, 0.0, ln, (0, 0, ln / 2), m, segs=4)
        q = Vector((0, 0, 1)).rotation_difference(n)
        c.data.transform(Matrix.Translation(base) @ q.to_matrix().to_4x4())
        parts.append(c)
    return parts


def vine(name, m, pts, r, seed=0, sides=6):
    o = dc.tube(name, pts, [r * (1.0 - 0.55 * i / max(1, len(pts) - 1)) for i in range(len(pts))], m, sides=sides)
    dc.box_uv(o, 1.5)
    return o


def wavy(a, b, n, amp, rng, up=0.0):
    """Points from a to b with random sideways wobble (and an optional arch `up`)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    side = d.orthogonal().normalized()
    pts = []
    for i in range(n + 1):
        t = i / n
        p = a.lerp(b, t) + side * rng.normal(0, amp) * math.sin(math.pi * t)
        p.z += up * math.sin(math.pi * t) + rng.normal(0, amp * 0.4) * math.sin(math.pi * t)
        pts.append(p)
    return pts


def sap_streaks(name, mm, trunk_r, seed, count=4, z0=0.6, z1=2.4):
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(count):
        a = rng.uniform(0, 2 * math.pi)
        top = rng.uniform(z0 + 0.6, z1)
        ln = rng.uniform(0.6, 1.4)
        pts = [Vector((math.cos(a) * trunk_r * 1.02, math.sin(a) * trunk_r * 1.02, top - ln * t)) for t in (0, 0.5, 1)]
        pts[1].x += rng.normal(0, 0.02)
        parts.append(dc.tube(name, pts, [0.03, 0.022, 0.012], mm["sap"], sides=5))
    return parts


def moss_cap(o, mm, threshold=0.65):
    """Second material on upward faces: moss on rocks and logs."""
    o.data.materials.append(mm["moss"])
    for p in o.data.polygons:
        if p.normal.z > threshold:
            p.material_index = len(o.data.materials) - 1


# ============================================================================= trees
def crown(name, mm, tips, seed, canopy=1.0, tendrils=8):
    """A sparse weeping crown: small leaf tufts at every branch end and dark tendrils hanging from the
    upper branches (no solid canopy blob: the camera looks down through the trees)."""
    rng = np.random.default_rng(seed)
    parts = []
    for k, (p, d, r) in enumerate(tips):
        for j in range(2):
            off = Vector(rng.normal(0, 0.35, 3)) * canopy
            parts.append(leaf_clump(name + "_Leaves", mm["leaf"], p + d * 0.25 + off, rng.uniform(0.35, 0.65) * canopy,
                                    seed + 10 + k * 2 + j, 0.6))
    high = sorted(tips, key=lambda t: -t[0].z)
    for k in range(min(tendrils, len(high))):
        p, d, r = high[k % len(high)]
        top = p - d * rng.uniform(0.2, 0.8)
        ln = rng.uniform(1.2, 2.6) * canopy
        pts = [top, top + Vector((rng.normal(0, 0.15), rng.normal(0, 0.15), -ln * 0.5)),
               top + Vector((rng.normal(0, 0.25), rng.normal(0, 0.25), -ln))]
        parts.append(dc.tube(name + "_Tendril", pts, [0.03, 0.02, 0.006], mm["leaf"], sides=4))
    return parts


def blood_tree(name, mm, seed, height, trunk_r, canopy=1.0, clumps=7):
    rng = np.random.default_rng(seed + 50)
    trunk, tips = skin_tree(name, mm["blood_bark"], seed, height, trunk_r, depth=2, lean=0.1)
    parts = [trunk]
    parts += crown(name, mm, tips, seed + 100, canopy, clumps + 3)
    # thorns on the lower branch ends
    low = sorted(tips, key=lambda t: t[0].z)
    for k, (p, d, r) in enumerate(low[:4]):
        parts += thorns_along(name + "_Thorn", mm["thorn"], p - d * 0.9, p, max(r, 0.04), 5, seed + 200 + k, 0.16)
    parts += sap_streaks(name + "_Sap", mm, trunk_r, seed + 300)
    # moss in the root crotches
    for k in range(3):
        a = rng.uniform(0, 2 * math.pi)
        m = dc.sphere(name + "_Moss", 0.35, (math.cos(a) * trunk_r * 1.3, math.sin(a) * trunk_r * 1.3, 0.05),
                      mm["moss"], scale=(1.3, 1.0, 0.3), segs=8, rings=5)
        dc.displace(m, 0.06, seed + 400 + k, 4.0)
        parts.append(m)
    return parts


@piece("Blood_Tree_A")
def blood_tree_a(mm):
    return blood_tree("BTreeA", mm, 611, 7.0, 0.34)


@piece("Blood_Tree_B")
def blood_tree_b(mm):
    return blood_tree("BTreeB", mm, 612, 9.5, 0.42, canopy=1.2, clumps=9)


@piece("Blood_Tree_Giant")
def blood_tree_giant(mm):
    """A huge border tree with buttress roots; blocks like a cliff."""
    rng = np.random.default_rng(613)
    trunk, tips = skin_tree("BTreeGiant", mm["blood_bark"], 613, 20.0, 1.7, depth=2, lean=0.04, roots=7,
                            root_reach=4.6, twist=0.12, start_z=3.0, force=True)
    parts = [trunk]
    parts += crown("BTreeGiant", mm, tips, 614, 2.0, 14)
    parts += sap_streaks("BTreeGiant_Sap", mm, 1.3, 640, count=8, z0=1.0, z1=5.0)
    for k in range(5):  # bracket fungi on the trunk
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(1.2, 4.5)
        parts.append(dc.sphere("BTreeGiant_Bracket", 0.45, (math.cos(a) * 1.35, math.sin(a) * 1.35, z), mm["fungus_cap"],
                               scale=(1.0, 1.0, 0.22), segs=10, rings=5, rot=(0, 0, a)))
    return parts


@piece("Blood_Tree_Hollow")
def blood_tree_hollow(mm):
    """The giant hollow tree over the Hollow Root: a ring of fused root-columns with an opening to the front
    (-Y), 5 m wide and 4 m high, a dark interior, and a crown above."""
    rng = np.random.default_rng(620)
    parts = []
    n = 11
    R = 4.2
    for k in range(n):
        a = -math.pi / 2 + (k + 0.5) * 2 * math.pi / (n + 1.6) + math.pi / (n + 1.6) * 0.8
        if abs(math.atan2(math.sin(a + math.pi / 2), math.cos(a + math.pi / 2))) < 0.55:
            continue  # the opening
        base = Vector((math.cos(a) * (R + 1.6), math.sin(a) * (R + 1.6), -0.2))
        mid = Vector((math.cos(a) * R, math.sin(a) * R, 3.0))
        top = Vector((math.cos(a) * (R - 1.0), math.sin(a) * (R - 1.0), 9.0))
        col = dc.tube("BHollowRoot", [base, base.lerp(mid, 0.5) + Vector((0, 0, 0.3)), mid, top],
                      [1.15, 1.0, 0.95, 0.9], mm["blood_bark"], sides=9)
        dc.subdivide(col, 1)
        dc.displace(col, 0.12, 621 + k, 1.6)
        dc.box_uv(col, 1.0)
        parts.append(col)
    # the trunk above the opening
    trunk = dc.lathe("BHollowTrunk", [(R + 0.4, 7.0), (R - 0.3, 9.0), (R - 0.9, 12.0), (R - 1.5, 15.0), (0.0, 15.6)],
                     mm["blood_bark"], segments=18)
    dc.subdivide(trunk, 1)
    dc.displace(trunk, 0.18, 640, 1.2)
    dc.box_uv(trunk, 1.0)
    parts.append(trunk)
    # lintel root across the opening
    parts.append(dc.tube("BHollowLintel", [(-3.2, -R - 0.4, 3.0), (-1.2, -R - 1.0, 4.7), (1.3, -R - 1.0, 4.6), (3.3, -R - 0.3, 3.1)],
                         [0.9, 0.75, 0.75, 0.9], mm["blood_bark"], sides=8))
    # the dark inside and a faint glow from the depths
    parts.append(dc.lathe("BHollowInside", [(R - 0.2, 0.01), (0.0, 0.01)], mm["flesh"], segments=18))
    parts.append(dc.box("BHollowVoid", (5.0, 0.2, 4.2), (0, -R + 1.8, 2.1), mm["void"]))
    for k in range(6):
        a = rng.uniform(-0.6, 0.6)
        z = rng.uniform(0.3, 3.5)
        parts.append(vine("BHollowVein", mm["vein"], wavy((a * 3, -R + 1.0, z), (a * 3 + rng.normal(0, 1), -R + 1.6, z + 1.2), 3, 0.2, rng), 0.05))
    # crown
    for k in range(22):
        a = k * 2 * math.pi / 22 + rng.normal(0, 0.2)
        p = Vector((math.cos(a) * rng.uniform(2.0, 6.5), math.sin(a) * rng.uniform(3.0, 6.0), rng.uniform(13.0, 17.0)))
        parts.append(leaf_clump("BHollowLeaves", mm["leaf"], p, rng.uniform(0.9, 1.5), 650 + k, 0.55))
    parts += sap_streaks("BHollowSap", mm, R, 660, count=6, z0=3.0, z1=7.0)
    return parts


# ============================================================================= thorns
def thorn_branch(name, mm, a, b, r, seed, up=0.4, n=5):
    rng = np.random.default_rng(seed)
    pts = wavy(a, b, n, 0.25, rng, up)
    parts = [vine(name, mm["thorn"], pts, r, seed)]
    for i in range(len(pts) - 1):
        parts += thorns_along(name + "_T", mm["thorn"], pts[i], pts[i + 1], r * (1 - 0.5 * i / n), 3, seed + i, 0.2)
    return parts


@piece("Blood_Thicket")
def blood_thicket(mm):
    """A dense, blocking thorn thicket, about 4.5 x 2.5 m and 2.4 m high (border piece)."""
    rng = np.random.default_rng(670)
    parts = []
    for k in range(22):
        a = Vector((rng.uniform(-2.2, 2.2), rng.uniform(-1.0, 1.0), 0.0))
        b = Vector((rng.uniform(-2.4, 2.4), rng.uniform(-1.2, 1.2), rng.uniform(0.6, 2.4)))
        parts += thorn_branch("BThicket", mm, a, b, rng.uniform(0.05, 0.09), 671 + k, rng.uniform(0.3, 0.9), 4)
    for k in range(6):  # a few dark-red leaf tufts
        p = Vector((rng.uniform(-2.0, 2.0), rng.uniform(-0.8, 0.8), rng.uniform(0.8, 2.0)))
        parts.append(leaf_clump("BThicketLeaves", mm["leaf"], p, rng.uniform(0.18, 0.32), 690 + k, 0.7))
    base = dc.sphere("BThicketBase", 1.0, (0, 0, 0.0), mm["moss"], scale=(2.4, 1.2, 0.35), segs=12, rings=6)
    dc.displace(base, 0.12, 699, 2.0)
    parts.append(base)
    return parts


@piece("Blood_Thorn_Wall")
def blood_thorn_wall(mm):
    """A gate-sized wall of woven thorn vines, 6 m wide, 4.2 m high, 1 m deep (closes paths; used by doors)."""
    rng = np.random.default_rng(700)
    parts = []
    for k in range(9):  # crossing vines
        z0 = rng.uniform(0.0, 1.0)
        z1 = rng.uniform(2.6, 4.2)
        s = 1 if k % 2 else -1
        parts += thorn_branch("BTWall", mm, (-3.0 * s, rng.uniform(-0.3, 0.3), z0), (3.0 * s, rng.uniform(-0.3, 0.3), z1),
                              rng.uniform(0.09, 0.14), 701 + k, rng.uniform(-0.4, 0.4), 6)
    for k in range(7):  # uprights from the ground
        x = -3.0 + k
        parts += thorn_branch("BTWallUp", mm, (x + rng.normal(0, 0.2), rng.uniform(-0.3, 0.3), -0.1),
                              (x + rng.normal(0, 0.5), rng.uniform(-0.3, 0.3), rng.uniform(3.2, 4.3)),
                              rng.uniform(0.1, 0.16), 720 + k, 0.0, 5)
    for k in range(5):
        p = Vector((rng.uniform(-2.6, 2.6), rng.uniform(-0.4, 0.4), rng.uniform(0.5, 3.6)))
        parts.append(leaf_clump("BTWallLeaves", mm["leaf"], p, rng.uniform(0.3, 0.55), 740 + k, 0.8))
    return parts


@piece("Blood_Roots")
def blood_roots(mm):
    """Surface roots crossing the ground, about 5 x 3 m, below knee height (walk-through dressing)."""
    rng = np.random.default_rng(750)
    parts = []
    for k in range(6):
        a = Vector((rng.uniform(-2.5, 2.5), rng.uniform(-1.5, 1.5), -0.05))
        d = Vector((rng.normal(), rng.normal() * 0.6, 0)).normalized() * rng.uniform(1.6, 3.0)
        pts = wavy(a, a + d, 4, 0.2, rng, 0.18)
        parts.append(vine("BRoots", mm["blood_bark"], pts, rng.uniform(0.09, 0.16), 751 + k, sides=7))
    return parts


# ============================================================================= the bloom
@piece("Blood_Bloom")
def blood_bloom(mm):
    """The giant Bloodbloom pod (event centrepiece): a 4 m bulb of closed petals with veins, on a root base."""
    rng = np.random.default_rng(760)
    parts = []
    bulb = dc.sphere("BBloomCore", 1.35, (0, 0, 2.2), mm["flesh"], scale=(1.0, 1.0, 1.35), segs=16, rings=12)
    dc.displace(bulb, 0.06, 761, 3.0)
    parts.append(bulb)
    for k in range(7):  # closed petals wrapping the core
        a = k * 2 * math.pi / 7
        p = dc.sphere("BBloomPetal", 1.0, (0, 0, 0), mm["petal"], scale=(0.75, 0.32, 1.9), segs=10, rings=8)
        p.data.transform(Matrix.Translation((math.cos(a) * 0.95, math.sin(a) * 0.95, 2.1))
                         @ Matrix.Rotation(a + math.pi / 2, 4, "Z") @ Matrix.Rotation(-0.18, 4, "X"))
        dc.displace(p, 0.04, 762 + k, 3.0)
        parts.append(p)
        # a vein along each petal
        top = Vector((math.cos(a) * 0.75, math.sin(a) * 0.75, 3.6))
        bot = Vector((math.cos(a) * 1.25, math.sin(a) * 1.25, 1.0))
        parts.append(vine("BBloomVein", mm["vein"], [bot, bot.lerp(top, 0.5) + Vector((math.cos(a), math.sin(a), 0)) * 0.4, top], 0.05))
    tip = dc.cone("BBloomTip", 0.35, 0.02, 0.8, (0, 0, 4.4), mm["petal"], segs=8)
    parts.append(tip)
    # the root base
    for k in range(8):
        a = k * 2 * math.pi / 8 + rng.normal(0, 0.2)
        pts = [Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 0.9)), Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, 0.35)),
               Vector((math.cos(a) * 2.8, math.sin(a) * 2.8, -0.05))]
        parts.append(vine("BBloomRoot", mm["blood_bark"], pts, 0.32, sides=8))
    stalk = dc.lathe("BBloomStalk", [(1.2, 0.0), (0.9, 0.5), (0.85, 1.0), (0.0, 1.05)], mm["blood_bark"], segments=14)
    parts.append(stalk)
    for k in range(10):  # sap pooling on the ground
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(1.2, 2.6)
        parts.append(dc.sphere("BBloomSap", rng.uniform(0.2, 0.45), (math.cos(a) * r, math.sin(a) * r, 0.0), mm["sap"],
                               scale=(1.0, 0.8, 0.08), segs=8, rings=4))
    return parts


# ============================================================================= fungi, reeds, small nature
def mushroom(name, mm, pos, h, cap_r, glow, seed):
    parts = [dc.cone(name + "_Stem", cap_r * 0.28, cap_r * 0.2, h, (pos[0], pos[1], pos[2] + h / 2), mm["fungus_cap"], segs=7)]
    cap = dc.sphere(name + "_Cap", cap_r, (pos[0], pos[1], pos[2] + h), mm["glow"] if glow else mm["fungus_cap"],
                    scale=(1.0, 1.0, 0.45), segs=10, rings=5)
    parts.append(cap)
    if not glow:  # glowing gills under a dark cap
        parts.append(dc.lathe(name + "_Gills", [(cap_r * 0.95, -0.01), (cap_r * 0.25, -0.04)], mm["glow"], segments=10,
                              center=(pos[0], pos[1], pos[2] + h)))
    return parts


@piece("Blood_Fungus_A")
def blood_fungus_a(mm):
    """A cluster of glowing mushrooms, about 1.2 m across (a light source in the areas)."""
    rng = np.random.default_rng(780)
    parts = []
    for k in range(9):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.0, 0.55)
        h = rng.uniform(0.12, 0.55)
        parts += mushroom("BFungA", mm, (math.cos(a) * r, math.sin(a) * r, 0), h, rng.uniform(0.07, 0.2), k % 3 == 0, 781 + k)
    return parts


@piece("Blood_Fungus_B")
def blood_fungus_b(mm):
    """A rotten stump overgrown with tall glowing fungi, about 1.6 m high."""
    rng = np.random.default_rng(790)
    stump = dc.lathe("BFungBStump", [(0.6, 0.0), (0.5, 0.2), (0.42, 0.6), (0.4, 0.9), (0.0, 0.95)], mm["bark_pale"], segments=12)
    dc.displace(stump, 0.05, 791, 5.0)
    parts = [stump]
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        parts += mushroom("BFungB", mm, (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.9), rng.uniform(0.3, 0.7),
                          rng.uniform(0.12, 0.26), k % 2 == 0, 792 + k)
    for k in range(4):
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(0.2, 0.7)
        parts.append(dc.sphere("BFungBBracket", 0.22, (math.cos(a) * 0.48, math.sin(a) * 0.48, z), mm["glow"],
                               scale=(1.0, 1.0, 0.2), segs=8, rings=4))
    return parts


@piece("Blood_Reeds")
def blood_reeds(mm):
    """A clump of bog reeds, about 1.4 m across and 1.8 m high (walk-through)."""
    rng = np.random.default_rng(800)
    parts = []
    for k in range(26):
        p0 = Vector((rng.normal(0, 0.35), rng.normal(0, 0.35), -0.05))
        h = rng.uniform(1.0, 1.9)
        d = Vector((rng.normal(0, 0.18), rng.normal(0, 0.18), 1)).normalized()
        p1 = p0 + d * h * 0.55
        p2 = p0 + (d + Vector((rng.normal(0, 0.25), rng.normal(0, 0.25), 0))).normalized() * h
        parts.append(dc.tube("BReed", [p0, p1, p2], [0.018, 0.012, 0.003], mm["reed"], sides=4, cap=False))
        if k % 5 == 0:  # seed heads
            parts.append(dc.sphere("BReedHead", 0.035, tuple(p2), mm["bark_pale"], scale=(1, 1, 3.0), segs=6, rings=4))
    return parts


@piece("Blood_Log")
def blood_log(mm):
    parts = [log("BLog", (-1.8, 0, 0.34), (1.8, 0.2, 0.28), 0.36, mm["blood_bark"], sides=12, r2=0.3)]
    dc.displace(parts[0], 0.035, 810, 4.0)
    moss_cap(parts[0], mm, 0.6)
    rng = np.random.default_rng(811)
    for k in range(4):
        x = rng.uniform(-1.4, 1.4)
        parts.append(dc.sphere("BLogBracket", 0.18, (x, -0.33, rng.uniform(0.25, 0.45)), mm["fungus_cap"], scale=(1, 0.8, 0.25),
                               segs=8, rings=4))
    parts += thorns_along("BLogThorn", mm["thorn"], (-1.6, 0, 0.34), (1.6, 0.2, 0.3), 0.33, 9, 812, 0.14)
    parts.append(log("BLogBranch", (0.5, 0.1, 0.55), (1.1, -0.6, 1.1), 0.08, mm["blood_bark"], sides=6, r2=0.02))
    return parts


@piece("Blood_Stump")
def blood_stump(mm):
    parts = [dc.lathe("BStump", [(0.65, 0.0), (0.52, 0.18), (0.45, 0.55), (0.43, 0.85), (0.0, 0.88)], mm["blood_bark"],
                      segments=12)]
    dc.displace(parts[0], 0.05, 820, 5.0)
    parts.append(dc.lathe("BStumpTop", [(0.0, 0.89), (0.4, 0.87)], mm["bark_pale"], segments=12))
    for k in range(4):
        a = k * math.pi / 2 + 0.5
        parts.append(log("BStumpRoot", (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.2), (math.cos(a) * 1.1, math.sin(a) * 1.1, -0.05),
                         0.14, mm["blood_bark"], sides=6, r2=0.04))
    parts.append(dc.sphere("BStumpMoss", 0.4, (0.2, -0.3, 0.05), mm["moss"], scale=(1.3, 1.0, 0.3), segs=8, rings=5))
    return parts


@piece("Blood_Rock_Moss")
def blood_rock_moss(mm):
    parts = []
    for k, (x, y, s) in enumerate(((0, 0, 1.15), (1.15, 0.45, 0.6), (-0.95, 0.55, 0.5))):
        r = rock("BRockMoss", mm["moss_rock"], s, 830 + k, 0.7, amount=0.22)
        r.data.transform(Matrix.Translation((x, y, 0)))
        moss_cap(r, mm, 0.55)
        parts.append(r)
    return parts


# ============================================================================= built pieces
@piece("Blood_Boardwalk")
def blood_boardwalk(mm):
    """A 4 m boardwalk segment, 1.9 m wide, deck at 0.35 m on posts (bog crossings; walkable)."""
    rng = np.random.default_rng(840)
    parts = []
    for k in range(13):
        x = -1.85 + k * 0.31
        parts.append(dc.box("BWalkPlank", (0.28, 1.9 + rng.uniform(-0.12, 0.12), 0.06),
                            (x, rng.uniform(-0.05, 0.05), 0.35 + rng.uniform(-0.015, 0.015)),
                            mm["timber"] if k % 4 == 0 else mm["planks"],
                            bevel=0.01, rot=(rng.uniform(-0.02, 0.02), 0, rng.uniform(-0.03, 0.03))))
    for y in (-0.85, 0.85):
        parts.append(beam("BWalkStringer", (-2.0, y, 0.27), (2.0, y, 0.27), 0.12, mm["timber"]))
        for x in (-1.7, 1.7):
            parts.append(log("BWalkPost", (x, y, -0.6), (x, y, 0.4), 0.08, mm["timber"], sides=6))
    parts.append(dc.sphere("BWalkMoss", 0.3, (1.2, -0.9, 0.35), mm["moss"], scale=(1.4, 0.6, 0.2), segs=8, rings=4))
    return parts


@piece("Blood_Lantern")
def blood_lantern(mm):
    """The cleansing lantern: a 2.6 m iron post with a caged brazier lamp. Unlit; the game adds the flame
    and its light when the lantern is lit (LayoutPoint SwitchStyle LANTERN)."""
    parts = [log("BLantPost", (0, 0, -0.2), (0, 0, 2.2), 0.08, mm["iron"], sides=8)]
    parts.append(dc.lathe("BLantFoot", [(0.45, 0.0), (0.4, 0.12), (0.12, 0.3), (0.0, 0.32)], mm["stone"], segments=10))
    for k in range(3):
        a = k * 2 * math.pi / 3
        parts.append(beam("BLantStrut", (math.cos(a) * 0.35, math.sin(a) * 0.35, 0.05), (0, 0, 0.9), 0.04, mm["iron"]))
    # the cage
    parts.append(dc.lathe("BLantBowl", [(0.0, 2.2), (0.2, 2.22), (0.28, 2.35), (0.3, 2.4)], mm["iron"], segments=10))
    for k in range(6):
        a = k * math.pi / 3
        parts.append(log("BLantBar", (math.cos(a) * 0.28, math.sin(a) * 0.28, 2.38), (math.cos(a) * 0.22, math.sin(a) * 0.22, 2.9),
                         0.018, mm["iron"], sides=4))
    parts.append(dc.cone("BLantRoof", 0.34, 0.04, 0.3, (0, 0, 3.02), mm["iron"], segs=6))
    parts.append(dc.sphere("BLantCoals", 0.2, (0, 0, 2.4), mm["lantern_glass"], scale=(1, 1, 0.4), segs=8, rings=4))
    parts.append(log("BLantRing", (0, 0, 3.15), (0, 0, 3.3), 0.05, mm["iron"], sides=6))
    # a ward of white cloth strips tied below the cage
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.4
        parts.append(dc.box("BLantRag", (0.06, 0.01, 0.45), (math.cos(a) * 0.1, math.sin(a) * 0.1, 1.85),
                            mm["cloth"], rot=(0.1, 0, a)))
    return parts


@piece("Blood_Standing_Stone")
def blood_standing_stone(mm):
    """A warden stone, 3.2 m high, with roots grown over it and a weathered carved face."""
    rng = np.random.default_rng(850)
    s = rock_slab("BStone", mm["moss_rock"], (1.3, 0.9, 3.2), 851, 0.12, 1.4, levels=3)
    s.data.transform(Matrix.Rotation(0.06, 4, "Y"))
    moss_cap(s, mm, 0.5)
    parts = [s]
    # carved face (brow, eyes, mouth as recessed dark boxes)
    void = mm["void"]
    for x in (-0.22, 0.22):
        parts.append(dc.box("BStoneEye", (0.18, 0.05, 0.08), (x, -0.46, 2.4), void))
    parts.append(dc.box("BStoneMouth", (0.34, 0.05, 0.06), (0, -0.46, 1.95), void))
    for k in range(5):  # roots climbing over it
        x0 = rng.uniform(-0.6, 0.6)
        pts = [Vector((x0 + rng.normal(0, 0.3), -0.9 - rng.uniform(0, 0.3), -0.05)), Vector((x0, -0.5, 0.9)),
               Vector((x0 + rng.normal(0, 0.2), -0.48, 1.8)), Vector((x0 + rng.normal(0, 0.3), -0.2, 3.1))]
        parts.append(vine("BStoneRoot", mm["blood_bark"], pts, rng.uniform(0.07, 0.11), sides=6))
    return parts


# ============================================================================= the Hollow Root (dungeon)
def root_cords(name, mm, w, h, d, seed, cords=9):
    """A mass of twisted root cords over a flesh core: the dungeon's wall material."""
    rng = np.random.default_rng(seed)
    core = rock_slab(name + "_Core", mm["flesh"], (w, d, h), seed, 0.22, 1.2, levels=3)
    parts = [core]
    for k in range(cords):
        x0 = rng.uniform(-w / 2, w / 2)
        pts = []
        for i in range(6):
            t = i / 5
            pts.append(Vector((x0 + math.sin(t * 3 + k) * 0.5 + rng.normal(0, 0.15), -d / 2 - 0.05 + rng.normal(0, 0.06), -0.1 + t * (h + 0.2))))
        parts.append(vine(name + "_Cord", mm["blood_bark"], pts, rng.uniform(0.16, 0.3), sides=7))
    for k in range(4):  # glowing veins across the flesh
        a = Vector((rng.uniform(-w / 2, w / 2), -d / 2 - 0.02, rng.uniform(0.5, h - 0.5)))
        parts.append(vine(name + "_Vein", mm["vein"], wavy(a, a + Vector((rng.normal(0, 1.2), 0, rng.normal(0, 1.0))), 3, 0.12, rng), 0.045, sides=5))
    for k in range(3):
        parts.append(dc.sphere(name + "_Sap", rng.uniform(0.2, 0.35), (rng.uniform(-w / 2, w / 2), -d / 2 - 0.1, rng.uniform(0.0, 0.1)),
                               mm["sap"], scale=(1.4, 0.8, 0.15), segs=8, rings=4))
    return parts


@piece("Root_Wall")
def root_wall(mm):
    """Dungeon wall, 4.4 m long, 5 m high, 1.6 m deep: root cords over flesh, veins (like Mine_Wall)."""
    return root_cords("RWall", mm, 4.4, 5.0, 1.6, 860)


@piece("Root_Pillar")
def root_pillar(mm):
    """A thick twisted column of roots, 1.6 m across, 5.5 m high."""
    rng = np.random.default_rng(870)
    parts = []
    for k in range(5):
        a = k * 2 * math.pi / 5
        pts = [Vector((math.cos(a + t * 2.2) * (0.55 + 0.25 * abs(math.sin(t * 3.1))), math.sin(a + t * 2.2) * (0.55 + 0.25 * abs(math.sin(t * 3.1))),
                       -0.2 + t * 5.7)) for t in [i / 7 for i in range(8)]]
        pts[0] *= 1.6
        pts[0].z = -0.2
        pts[-1] *= 1.5
        pts[-1].z = 5.6
        parts.append(vine("RPillarCord", mm["blood_bark"], pts, 0.38, sides=8))
    core = dc.tube("RPillarCore", [(0, 0, -0.1), (0, 0, 5.6)], [0.5, 0.5], mm["flesh"], sides=10)
    parts.append(core)
    for k in range(3):
        z = rng.uniform(0.8, 4.5)
        a = rng.uniform(0, 2 * math.pi)
        parts.append(vine("RPillarVein", mm["vein"], [(math.cos(a) * 0.52, math.sin(a) * 0.52, z), (math.cos(a + 0.5) * 0.52, math.sin(a + 0.5) * 0.52, z + 0.7),
                                                      (math.cos(a + 0.9) * 0.52, math.sin(a + 0.9) * 0.52, z + 1.2)], 0.04, sides=5))
    return parts


@piece("Root_Arch")
def root_arch(mm):
    """A corridor arch of roots, 7 m span, 5.5 m high (the timbered supports of the Hollow Root)."""
    rng = np.random.default_rng(880)
    parts = []
    for k in range(4):
        y = rng.uniform(-0.4, 0.4)
        pts = [Vector((-3.6 - rng.uniform(0, 0.4), y, -0.2)), Vector((-3.4, y, 2.5)), Vector((-2.2, y, 4.6)), Vector((0.0, y, 5.4 + rng.uniform(-0.2, 0.3))),
               Vector((2.2, y, 4.6)), Vector((3.4, y, 2.5)), Vector((3.6 + rng.uniform(0, 0.4), y, -0.2))]
        parts.append(dc.tube("RArchCord", pts, [0.45, 0.35, 0.28, 0.25, 0.28, 0.35, 0.45], mm["blood_bark"], sides=8))
    for x in (-3.5, 3.5):
        parts.append(dc.tube("RArchFoot", [(x, 0, -0.1), (x, 0, 3.0)], [0.55, 0.42], mm["flesh"], sides=9))
    for k in range(5):  # hanging tendrils
        x = rng.uniform(-2.0, 2.0)
        z = 5.0 - abs(x) * 0.5
        parts.append(vine("RArchTendril", mm["blood_bark"], [(x, 0, z), (x + rng.normal(0, 0.1), rng.normal(0, 0.1), z - 0.8), (x, 0, z - rng.uniform(1.2, 2.0))],
                          0.06, sides=5))
    return parts


@piece("Root_Heart_Sac")
def root_heart_sac(mm):
    """A pulsing heart sac on root stalks, 1.9 m high (the Hollow Root's switch: "Burst the heart sac")."""
    rng = np.random.default_rng(890)
    sac = dc.sphere("RSac", 0.75, (0, 0, 1.15), mm["flesh"], scale=(1.0, 0.95, 1.15), segs=16, rings=10)
    dc.displace(sac, 0.05, 891, 3.0)
    parts = [sac]
    for k in range(7):
        a = k * 2 * math.pi / 7
        top = Vector((math.cos(a) * 0.5, math.sin(a) * 0.48, 1.85))
        bot = Vector((math.cos(a + 0.4) * 0.62, math.sin(a + 0.4) * 0.6, 0.45))
        parts.append(vine("RSacVein", mm["vein"], [top, (top + bot) * 0.5 + Vector((math.cos(a), math.sin(a), 0)) * 0.3, bot], 0.05, sides=5))
    for k in range(4):
        a = k * math.pi / 2 + 0.3
        parts.append(vine("RSacStalk", mm["blood_bark"], [(math.cos(a) * 0.4, math.sin(a) * 0.4, 0.7), (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.3),
                                                          (math.cos(a) * 1.2, math.sin(a) * 1.2, -0.05)], 0.16, sides=7))
    for k in range(5):
        a = rng.uniform(0, 2 * math.pi)
        parts.append(dc.sphere("RSacSap", 0.2, (math.cos(a) * 0.9, math.sin(a) * 0.9, 0.0), mm["sap"], scale=(1.4, 1.0, 0.1), segs=8, rings=4))
    return parts


@piece("Root_Sphincter")
def root_sphincter(mm):
    """The organic gate of the Hollow Root: a ring of root and flesh, 7 m wide, 5.5 m high, closed by
    overlapping flesh petals (the door model; the opening is 4 m wide)."""
    parts = []
    ring = dc.tube("RSphRing", [(-3.3, 0, -0.2), (-3.2, 0, 2.8), (-2.2, 0, 4.8), (0, 0, 5.5), (2.2, 0, 4.8), (3.2, 0, 2.8), (3.3, 0, -0.2)],
                   [0.7, 0.6, 0.55, 0.55, 0.55, 0.6, 0.7], mm["blood_bark"], sides=10)
    parts.append(ring)
    for k in range(7):
        a = k * 2 * math.pi / 7
        p = dc.sphere("RSphPetal", 1.0, (0, 0, 0), mm["flesh"], scale=(1.15, 0.22, 1.9), segs=10, rings=8)
        p.data.transform(Matrix.Translation((math.cos(a) * 0.9, 0.05 * (k % 2), 2.4 + math.sin(a) * 0.9))
                         @ Matrix.Rotation(a + math.pi / 2, 4, "Y"))
        dc.displace(p, 0.04, 900 + k, 3.0)
        parts.append(p)
        parts.append(vine("RSphVein", mm["vein"], [(math.cos(a) * 0.2, -0.24, 2.4 + math.sin(a) * 0.2),
                                                   (math.cos(a) * 1.0, -0.28, 2.4 + math.sin(a) * 1.0),
                                                   (math.cos(a) * 1.8, -0.22, 2.4 + math.sin(a) * 1.8)], 0.05, sides=5))
    parts.append(dc.sphere("RSphCentre", 0.35, (0, -0.15, 2.4), mm["vein"], scale=(1, 0.5, 1), segs=10, rings=6))
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = bw_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
