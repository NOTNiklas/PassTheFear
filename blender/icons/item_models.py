"""VS-05b: procedural icon models for every item base (STYLE_GUIDE §6.1).

Canonical frame: metres, Z up (a weapon's blade or head up), the item's front faces -Y (the camera).
Each builder returns (objects, pose); pose = {"rot": (x, y, z) radians, "margin": float}. `build(base)` picks the
bespoke builder for a base id, else a builder by item class, so a new item base always gets an icon.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "lib")))
sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "tools", "art")))
import da_core as dc  # noqa: E402
import palette as P  # noqa: E402
import sdf  # noqa: E402

M: dict = {}
TMP = os.environ.get("ICON_TMP", "/tmp")
DEG = math.pi / 180.0
YAW = -30 * DEG
HEX = [(1, 0), (0.72, 1), (-0.72, 1), (-1, 0), (-0.72, -1), (0.72, -1)]


# ----------------------------------------------------------------------------------------------- helpers
def xf(o, loc=(0, 0, 0), rot=(0, 0, 0), scale=None):
    m = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    if scale is not None:
        m = m @ Matrix.Diagonal((*scale, 1.0))
    o.data.transform(m)
    return o


def flat(o):
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def slab(name, pts, thick, mat, bevel=0.002, thin=None, smooth=False, uv_front=False):
    """2D polygon in the XZ plane extruded along Y (front at -Y)."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -thick / 2, z)) for x, z in pts]
    back = [bm.verts.new((x, thick / 2, z)) for x, z in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], front[j], back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if thin is not None:
        for v in bm.verts:
            v.co.y *= thin(v.co.x, v.co.z)
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.5,
                        clamp_overlap=True)
    o = dc.mesh_object(name, bm, mat)
    for p in o.data.polygons:
        p.use_smooth = smooth
    if uv_front:
        xs = [x for x, _ in pts]
        zs = [z for _, z in pts]
        x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
        me = o.data
        if not me.uv_layers:
            me.uv_layers.new(name="UVMap")
        uv = me.uv_layers.active.data
        for poly in me.polygons:
            for li in poly.loop_indices:
                co = me.vertices[me.loops[li].vertex_index].co
                uv[li].uv = ((co.x - x0) / (x1 - x0), (co.z - z0) / (z1 - z0))
    else:
        dc.box_uv(o, 4.0)
    return o


def torus(name, R, r, mat, loc=(0, 0, 0), rot=(0, 0, 0), seg=32, rseg=10, scale=None):
    prof = [(R + r * math.cos(2 * math.pi * i / rseg), r * math.sin(2 * math.pi * i / rseg)) for i in range(rseg + 1)]
    o = dc.lathe(name, prof, mat, segments=seg)
    return xf(o, loc, rot, scale)


def wrap(name, z0, z1, r, mat, x=0.0, y=0.0, bands=None):
    n = bands or max(4, int((z1 - z0) / 0.012))
    pts, rad = [], []
    for i in range(n * 2 + 1):
        pts.append((x, y, z0 + (z1 - z0) * i / (n * 2)))
        rad.append(r * (1.1 if i % 2 else 1.0))
    return dc.tube(name, pts, rad, mat, sides=10)


def crystal(name, r, h_up, h_down, mat, sides=6, loc=(0, 0, 0), rot=(0, 0, 0), mid=0.0):
    """Bipyramid (gem / shard), flat shaded."""
    bm = bmesh.new()
    ring = [bm.verts.new((r * math.cos(2 * math.pi * i / sides), r * math.sin(2 * math.pi * i / sides), 0))
            for i in range(sides)]
    ring2 = [bm.verts.new((v.co.x, v.co.y, mid)) for v in ring] if mid > 0 else ring
    top = bm.verts.new((0, 0, h_up + mid))
    bot = bm.verts.new((0, 0, -h_down))
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((ring2[i], ring2[j], top))
        bm.faces.new((ring[j], ring[i], bot))
        if mid > 0:
            bm.faces.new((ring[i], ring[j], ring2[j], ring2[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = flat(dc.mesh_object(name, bm, mat))
    return xf(o, loc, rot)


def rivets(name, pts, r, mat):
    return [dc.sphere(name, r, p, mat, segs=8, rings=5) for p in pts]


def crown_pts(w=0.05, h=0.045, base=0.014):
    """The Covenant ember crown (banner emblem): band + three points, centre tallest."""
    return [(-w, 0), (w, 0), (w, base), (w * 0.95, h * 0.78), (w * 0.55, base * 1.6), (0, h), (-w * 0.55, base * 1.6),
            (-w * 0.95, h * 0.78), (-w, base)]


# ----------------------------------------------------------------------------------------------- weapons
def blade(length, width, thick, mat, notches=0, seed=1):
    zs = [0.0, 0.04, length * 0.5, length * 0.8, length * 0.94, length]
    ws = [width * 0.5, width * 0.5, width * 0.47, width * 0.4, width * 0.18, 0.0015]
    if notches:
        import random
        rnd = random.Random(seed)
        zs2, ws2 = [], []
        for i in range(len(zs) - 1):
            zs2.append(zs[i])
            ws2.append(ws[i])
            if 0 < i < len(zs) - 2:
                zm = (zs[i] + zs[i + 1]) / 2
                zs2.append(zm)
                ws2.append((ws[i] + ws[i + 1]) / 2 * rnd.uniform(0.7, 0.85))
        zs, ws = zs2 + [zs[-1]], ws2 + [ws[-1]]
    o = dc.tube("Blade", [(0, 0, z) for z in zs], [(w, thick / 2) for w in ws], mat, profile=HEX, sides=6)
    return flat(o)


def sword(variant="knight"):
    p = []
    if variant == "knight":
        L = 0.84
        p.append(blade(L, 0.06, 0.012, M["steel"]))
        p.append(dc.box("Fuller", (0.012, 0.0128, L * 0.55), (0, 0, 0.03 + L * 0.28), M["iron_dark"]))
        guard = [(-0.12, 0, -0.022), (-0.07, 0, -0.004), (0, 0, 0.004), (0.07, 0, -0.004), (0.12, 0, -0.022)]
        p.append(dc.tube("Guard", guard, [0.009, 0.011, 0.013, 0.011, 0.009], M["bronze"], sides=8))
        p += [dc.sphere("Q", 0.014, g, M["bronze"], segs=10, rings=6) for g in (guard[0], guard[-1])]
        p.append(dc.box("Langet", (0.034, 0.03, 0.04), (0, 0, 0.0), M["bronze"], bevel=0.006))
        p.append(wrap("Grip", -0.2, -0.02, 0.016, M["leather"]))
        pom = dc.lathe("Pommel", [(0.0, -0.014), (0.028, -0.012), (0.032, 0.0), (0.028, 0.012), (0.0, 0.014)],
                       M["bronze"], segments=20)
        p.append(xf(pom, (0, 0, -0.235), (90 * DEG, 0, 0)))
        p.append(dc.sphere("PomGem", 0.011, (0, -0.013, -0.235), M["ember"], segs=10, rings=6))
    else:  # rusted
        L = 0.72
        p.append(blade(L, 0.055, 0.012, M["rust"], notches=1, seed=4))
        p.append(dc.box("Guard", (0.17, 0.025, 0.022), (0, 0, -0.005), M["iron_dark"], bevel=0.004))
        p.append(wrap("Grip", -0.17, -0.016, 0.015, M["rope"]))
        p.append(dc.sphere("Pommel", 0.022, (0, 0, -0.19), M["iron_dark"], scale=(1, 0.8, 1.1), segs=12, rings=8))
    return p, {"rot": (0, 8 * DEG, -22 * DEG)}


def battle_axe():
    p = [dc.tube("Haft", [(0, 0, 0), (0.004, 0, 0.55), (0, 0, 1.12)], [0.019, 0.017, 0.016], M["wood_char"], sides=10)]
    p.append(wrap("Grip", 0.05, 0.34, 0.021, M["leather"]))
    p.append(dc.cone("Butt", 0.022, 0.012, 0.05, (0, 0, 0.0), M["iron_dark"], segs=10))
    bit = [(0.02, 1.0), (-0.06, 1.02), (-0.17, 1.1), (-0.27, 1.16), (-0.3, 1.06), (-0.315, 0.94), (-0.3, 0.82),
           (-0.26, 0.72), (-0.16, 0.79), (-0.06, 0.87), (0.02, 0.88)]
    p.append(slab("Bit", bit, 0.034, M["iron"], 0.003, thin=lambda x, z: max(0.12, 1 - max(0.0, -x - 0.05) / 0.27 * 0.9)))
    spike = [(0.0, 0.97), (0.12, 0.955), (0.2, 0.94), (0.12, 0.925), (0.0, 0.905)]
    p.append(slab("Spike", spike, 0.026, M["iron_dark"], 0.003, thin=lambda x, z: max(0.2, 1 - x / 0.2 * 0.8)))
    p.append(dc.tube("Collar", [(0, 0, 0.86), (0, 0, 1.02)], [0.026, 0.026], M["bronze"], sides=10))
    p += rivets("R", [(0, -0.026, 0.9), (0, -0.026, 0.98)], 0.007, M["bronze"])
    p.append(dc.cone("Top", 0.02, 0.004, 0.08, (0, 0, 1.06), M["iron_dark"], segs=8))
    return p, {"rot": (0, -6 * DEG, YAW)}


def war_maul():
    p = [dc.tube("Haft", [(0, 0, 0), (0, 0, 1.2)], [0.02, 0.018], M["wood"], sides=10)]
    for z in (0.35, 0.75):
        p.append(dc.tube("Band", [(0, 0, z), (0, 0, z + 0.03)], [0.022, 0.022], M["iron_dark"], sides=10))
    p.append(wrap("Grip", 0.04, 0.3, 0.023, M["leather_dark"]))
    p.append(dc.sphere("Knob", 0.03, (0, 0, 0.0), M["iron_dark"], segs=10, rings=6))
    p.append(dc.box("Head", (0.36, 0.17, 0.18), (0, 0, 1.2), M["iron_dark"], bevel=0.018))
    for x in (-0.1, 0.1):
        p.append(dc.box("HBand", (0.04, 0.185, 0.195), (x, 0, 1.2), M["bronze"], bevel=0.006))
    for sx in (-1, 1):
        face = dc.box("Face", (0.03, 0.15, 0.16), (sx * 0.19, 0, 1.2), M["iron"], bevel=0.01)
        p.append(face)
        for dy in (-0.04, 0.04):
            for dz in (-0.04, 0.04):
                p.append(xf(dc.cone("Stud", 0.022, 0.0, 0.035, (0, 0, 0), M["iron"], segs=4),
                            (sx * 0.215, dy, 1.2 + dz), (0, sx * 90 * DEG, 45 * DEG)))
    p.append(dc.cone("Spike", 0.035, 0.0, 0.12, (0, 0, 1.34), M["iron"], segs=6))
    for sx in (-1, 1):
        p.append(dc.box("Langet", (0.012, 0.045, 0.24), (sx * 0.021, 0, 1.0), M["iron_dark"], bevel=0.003))
    return p, {"rot": (0, -4 * DEG, YAW)}


def staff(variant):
    p = []
    if variant == "quarterstaff":
        pts = [(0.006 * math.sin(i * 1.7), 0.004 * math.cos(i * 1.3), -0.9 + 1.8 * i / 12) for i in range(13)]
        p.append(dc.tube("Shaft", pts, [0.021] * 13, M["wood_pale"], sides=10))
        for z in (-0.9, 0.82):
            p.append(dc.tube("Ferrule", [(0, 0, z), (0, 0, z + 0.08)], [0.024, 0.024], M["iron"], sides=10))
            p += rivets("R", [(0, -0.024, z + 0.04)], 0.005, M["bronze"])
        for z in (-0.28, 0.16):
            p.append(wrap("Wrap", z, z + 0.13, 0.0235, M["leather"]))
        return p, {"rot": (0, 3 * DEG, YAW)}
    if variant == "ash":
        pts = [(0.012 * math.sin(i * 1.1), 0.01 * math.cos(i * 0.9), -0.85 + 1.62 * i / 14) for i in range(15)]
        rad = [0.019 + 0.006 * (math.sin(i * 2.3) ** 2) + 0.004 * i / 14 for i in range(15)]
        p.append(dc.tube("Shaft", pts, rad, M["wood_char"], sides=9))
        top = Vector(pts[-1])
        p.append(dc.tube("Collar", [top - Vector((0, 0, 0.03)), top + Vector((0, 0, 0.02))], [0.03, 0.028],
                         M["bronze"], sides=12))
        for k in range(4):
            a = k * math.pi / 2 + 0.3
            c, s = math.cos(a), math.sin(a)
            p.append(dc.tube("Prong", [top, top + Vector((c * 0.055, s * 0.055, 0.06)), top + Vector((c * 0.045, s * 0.045, 0.15)),
                                       top + Vector((c * 0.012, s * 0.012, 0.2))], [0.011, 0.009, 0.007, 0.003],
                             M["bronze"], sides=6))
        p.append(crystal("Gem", 0.036, 0.085, 0.05, M["ember"], loc=tuple(top + Vector((0, 0, 0.1)))))
        p.append(dc.tube("Ribbon", [top - Vector((0.02, 0.02, 0.06)), top + Vector((-0.06, -0.03, -0.16)),
                                    top + Vector((-0.05, -0.02, -0.3))], [(0.012, 0.003)] * 3, M["cloth_crimson"],
                         sides=4))
        return p, {"rot": (0, 4 * DEG, YAW)}
    # storm
    p.append(dc.tube("Shaft", [(0, 0, -0.85), (0, 0, 0.72)], [0.02, 0.019], M["wood_char"], sides=10))
    for z in (-0.5, -0.1, 0.3):
        p.append(dc.tube("Band", [(0, 0, z), (0, 0, z + 0.025)], [0.0225, 0.0225], M["iron_dark"], sides=10))
    helix = [(0.023 * math.cos(t), 0.023 * math.sin(t), 0.42 + t * 0.01) for t in [i * 0.5 for i in range(56)]]
    p.append(dc.tube("Coil", helix, [0.004] * len(helix), M["bronze"], sides=5))
    for sx in (-1, 1):
        p.append(dc.tube("Fork", [(0, 0, 0.7), (sx * 0.06, 0, 0.76), (sx * 0.085, 0, 0.86), (sx * 0.06, 0, 0.98),
                                  (sx * 0.035, 0, 1.03)], [0.016, 0.014, 0.012, 0.008, 0.003], M["iron"], sides=7))
    p.append(crystal("Gem", 0.03, 0.06, 0.06, M["lightning"], loc=(0, 0, 0.87), rot=(0, 0, 0.4)))
    for k in range(3):
        a = k * 2.1
        p.append(dc.tube("Arc", [(0, 0, 0.87), (0.03 * math.cos(a), -0.02, 0.87 + 0.02 * math.sin(a)),
                                 (0.07 * math.cos(a + 0.3), -0.01, 0.87 + 0.06 * math.sin(a + 0.4))],
                         [0.003, 0.002, 0.001], M["lightning"], sides=4))
    return p, {"rot": (0, 4 * DEG, YAW)}


def wand():
    zs = [i * 0.03 for i in range(12)]
    rad = [0.012 - 0.004 * i / 11 + (0.0025 if i in (3, 6, 9) else 0.0) for i in range(12)]
    p = [dc.tube("Shaft", [(0.002 * math.sin(i), 0, z) for i, z in enumerate(zs)], rad, M["bone"], sides=10)]
    p.append(wrap("Grip", -0.005, 0.085, 0.0135, M["leather_dark"]))
    p.append(dc.sphere("Pommel", 0.016, (0, 0, -0.012), M["bone"], segs=12, rings=8))
    top = Vector((0.0, 0, zs[-1]))
    for k in range(3):
        a = k * 2 * math.pi / 3
        c, s = math.cos(a), math.sin(a)
        p.append(dc.tube("Claw", [top, top + Vector((c * 0.02, s * 0.02, 0.025)), top + Vector((c * 0.012, s * 0.012, 0.055))],
                         [0.005, 0.004, 0.0015], M["bone"], sides=6))
    p.append(dc.sphere("Gem", 0.016, tuple(top + Vector((0, 0, 0.033))), M["chaos"], scale=(1, 1, 1.25), segs=14, rings=10))
    return p, {"rot": (0, 10 * DEG, YAW)}


def dagger(variant="shade"):
    """VS-02 daggers: shade (blackened steel, crimson wrap) and nightglass (dark glass blade, silver)."""
    p = []
    if variant == "nightglass":
        L = 0.36
        p.append(blade(L, 0.05, 0.011, M["dark"]))
        p.append(dc.box("Edge", (0.006, 0.0118, L * 0.7), (0, 0, 0.03 + L * 0.35), M["chaos"]))
        guard = [(-0.06, 0, 0.012), (0, 0, 0.0), (0.06, 0, 0.012)]
        p.append(dc.tube("Guard", guard, [0.006, 0.01, 0.006], M["silver"], sides=8))
        p.append(wrap("Grip", -0.11, -0.012, 0.013, M["leather_dark"]))
        p.append(dc.sphere("Pommel", 0.016, (0, 0, -0.125), M["silver"], scale=(1, 1, 1.3), segs=12, rings=8))
    else:
        L = 0.32
        p.append(blade(L, 0.045, 0.01, M["iron"]))
        p.append(dc.box("Guard", (0.1, 0.02, 0.016), (0, 0, -0.004), M["iron_dark"], bevel=0.004))
        p.append(wrap("Grip", -0.11, -0.012, 0.013, M["leather_red"]))
        p.append(dc.sphere("Pommel", 0.015, (0, 0, -0.124), M["iron"], segs=12, rings=8))
    return p, {"rot": (0, 8 * DEG, -22 * DEG)}


def rod():
    """VS-02 Resonant Rod: a bronze rod with resonance rings and a cold crystal."""
    zs = [i * 0.032 for i in range(11)]
    p = [dc.tube("Shaft", [(0, 0, z) for z in zs], [0.011] * len(zs), M["bronze_dark"], sides=10)]
    p.append(wrap("Grip", -0.005, 0.09, 0.0135, M["leather_dark"]))
    for z in (0.14, 0.2, 0.26):
        p.append(torus("Ring", 0.022, 0.004, M["bronze"], loc=(0, 0, z)))
    top = zs[-1]
    p.append(dc.sphere("Cap", 0.017, (0, 0, top), M["bronze"], segs=12, rings=8))
    p.append(crystal("Gem", 0.016, 0.05, 0.012, M["cold"], loc=(0, 0, top + 0.02)))
    return p, {"rot": (0, 10 * DEG, YAW)}


def knuckles():
    p = []
    for i in range(4):
        z = i * 0.034
        p.append(torus("Ring", 0.0125, 0.0045, M["iron"], (0, 0, z), (90 * DEG, 0, 0), seg=20, rseg=8))
    p.append(dc.box("Bar", (0.016, 0.016, 0.13), (-0.019, 0, 0.051), M["iron_dark"], bevel=0.004))
    for i in range(4):
        p.append(xf(dc.cone("Spike", 0.008, 0.0, 0.03, (0, 0, 0), M["steel"], segs=5), (-0.04, 0, i * 0.034),
                    (0, -90 * DEG, 0)))
    p.append(dc.tube("Grip", [(0.02, 0, -0.008), (0.032, 0, 0.03), (0.034, 0, 0.075), (0.02, 0, 0.11)],
                     [0.007, 0.009, 0.009, 0.007], M["leather"], sides=8))
    p.append(dc.tube("Strap", [(0.02, 0.0, -0.01), (0.03, 0.0, -0.05), (0.022, 0.002, -0.09)], [(0.006, 0.0015)] * 3,
                     M["leather_dark"], sides=4))
    return p, {"rot": (0, 0, -40 * DEG)}


def bow(variant):
    p = []
    n = 25
    if variant == "hunting":
        H, depth = 0.62, 0.17
        pts = [(-depth * (1 - (z / H) ** 2), 0, z) for z in [H * (2 * i / (n - 1) - 1) for i in range(n)]]
        rad = [(0.009 + 0.012 * (1 - abs(pt[2]) / H), 0.012 + 0.014 * (1 - abs(pt[2]) / H)) for pt in pts]
        p.append(dc.tube("Limbs", pts, rad, M["wood"], sides=8))
        tips = [pts[0], pts[-1]]
        p.append(dc.tube("Grip", [(-depth, 0, -0.06), (-depth, 0, 0.06)], [0.017, 0.017], M["leather"], sides=8))
        p += [dc.sphere("Nock", 0.008, t, M["bone"], segs=8, rings=5) for t in tips]
    else:
        H, depth = 0.56, 0.12
        pts = []
        for i in range(n):
            z = H * (2 * i / (n - 1) - 1)
            x = -depth * (1 - (z / H) ** 2)
            if abs(z) > 0.4:
                x += 0.11 * ((abs(z) - 0.4) / 0.16) ** 2
            pts.append((x, 0, z * (1 + 0.08 * max(0, abs(z) - 0.4))))
        rad = [(0.009 + 0.013 * (1 - abs(pt[2]) / H), 0.012 + 0.015 * (1 - abs(pt[2]) / H)) for pt in pts]
        p.append(dc.tube("Limbs", pts, rad, M["wood_char"], sides=8))
        p.append(dc.tube("Grip", [(-depth, 0, -0.07), (-depth, 0, 0.07)], [0.018, 0.018], M["leather_red"], sides=8))
        for z in (-0.075, 0.075):
            p.append(dc.tube("Fit", [(-depth, 0, z - 0.008), (-depth, 0, z + 0.008)], [0.02, 0.02], M["bronze"], sides=8))
        for t in (pts[0], pts[-1]):
            p.append(dc.cone("Tip", 0.01, 0.003, 0.05, t, M["bone"], segs=6))
        tips = [pts[2], pts[-3]]
    p.append(dc.tube("String", [tips[0], tips[1]], [0.0035, 0.0035], M["string"], sides=4))
    return p, {"rot": (0, 0, -35 * DEG)}


def crossbow(variant):
    p = []
    iron = variant == "iron"
    p.append(dc.box("Stock", (0.045, 0.05, 0.6), (0, 0, -0.02), M["wood_char" if iron else "wood"], bevel=0.008))
    p.append(dc.box("Butt", (0.06, 0.09, 0.16), (0, 0.02, -0.32), M["wood_char" if iron else "wood"], bevel=0.015,
                    taper=(0.8, 0.6)))
    arms = []
    for i in range(9):
        t = i / 8 * 2 - 1
        x = t * 0.32
        z = 0.24 - 0.07 * t * t + (0.03 * (abs(t) - 0.75) / 0.25 if iron and abs(t) > 0.75 else 0)
        arms.append((x, 0, z))
    rads = [0.007 + 0.01 * (1 - abs(i / 8 * 2 - 1)) for i in range(9)]
    p.append(dc.tube("Prod", arms, rads, M["steel" if iron else "wood_pale"], sides=7))
    p.append(dc.tube("String", [arms[0], (0, -0.005, 0.02), arms[-1]], [0.0025] * 3, M["string" if iron else "rope"],
                     sides=4))
    p.append(dc.box("Nut", (0.03, 0.03, 0.03), (0, -0.02, 0.02), M["bronze" if iron else "iron_dark"], bevel=0.005))
    p.append(dc.tube("Bolt", [(0, -0.032, 0.02), (0, -0.032, 0.3)], [0.005, 0.005], M["wood_pale"], sides=6))
    p.append(dc.cone("BoltTip", 0.009, 0.0, 0.035, (0, -0.032, 0.315), M["steel"], segs=4))
    for sx in (-1, 1):
        p.append(dc.box("Fletch", (0.002, 0.012, 0.04), (sx * 0.006, -0.032, 0.045), M["cloth_crimson"]))
    p.append(dc.box("Trigger", (0.012, 0.05, 0.012), (0, 0.045, -0.06), M["iron_dark"], bevel=0.003))
    if iron:
        p.append(torus("Stirrup", 0.045, 0.006, M["iron"], (0, 0, 0.33), (90 * DEG, 0, 0), seg=20, scale=(1, 1.3, 1)))
        for z in (-0.18, 0.12):
            p.append(dc.box("Band", (0.05, 0.056, 0.02), (0, 0, z), M["bronze"], bevel=0.003))
    else:
        for z in (-0.15, 0.1):
            p.append(dc.box("Band", (0.05, 0.056, 0.018), (0, 0, z), M["iron_dark"], bevel=0.003))
        p.append(dc.tube("Lash", [(-0.03, -0.03, 0.24), (0.03, -0.03, 0.24)], [0.006, 0.006], M["rope"], sides=6))
    return p, {"rot": (0, 0, -32 * DEG)}


# ----------------------------------------------------------------------------------------------- offhand
def kite_shield():
    outline = [(-0.23, 0.56), (-0.12, 0.6), (0.0, 0.615), (0.12, 0.6), (0.23, 0.56), (0.245, 0.35), (0.21, 0.08),
               (0.13, -0.22), (0.0, -0.5), (-0.13, -0.22), (-0.21, 0.08), (-0.245, 0.35)]

    def bend(o, k=0.07):
        for v in o.data.vertices:
            v.co.y += (v.co.x / 0.245) ** 2 * k
        return o
    p = [bend(slab("Face", outline, 0.03, M["cloth_crimson"], 0.006, smooth=True))]
    rim = [(x * 1.02, -0.018, z) for x, z in outline] + [(outline[0][0] * 1.02, -0.018, outline[0][1])]
    r = dc.tube("Rim", rim, [0.011] * len(rim), M["bronze"], sides=6, cap=False)
    p.append(bend(r))
    cp = crown_pts(0.11, 0.12, 0.035)
    p.append(bend(xf(slab("Crown", cp, 0.012, M["gold"], 0.003), (0, -0.026, 0.22))))
    p += [bend(dc.sphere("Gem", 0.013, (x, -0.034, 0.22 + z), M["ember"], segs=10, rings=6))
          for x, z in ((0, 0.1), (-0.098, 0.08), (0.098, 0.08))]
    p.append(bend(xf(slab("Band", [(-0.11, 0), (0.11, 0), (0.11, 0.018), (-0.11, 0.018)], 0.01, M["gold"], 0.002),
                     (0, -0.03, 0.17))))
    p += [bend(o) for o in rivets("R", [(x * 0.92, -0.026, z * 0.97 + 0.01) for x, z in outline[::2]], 0.009,
                                  M["bronze"])]
    return p, {"rot": (0, 0, YAW)}


def round_shield():
    face = dc.lathe("Face", [(0.0, 0.03), (0.15, 0.024), (0.3, 0.0), (0.3, -0.012), (0.0, -0.012)], M["wood"],
                    segments=40)
    p = [xf(face, rot=(90 * DEG, 0, 0))]
    for x in (-0.15, -0.05, 0.05, 0.15):
        p.append(dc.box("Gap", (0.004, 0.03, 0.56 * math.sqrt(max(0.05, 1 - (x / 0.3) ** 2))), (x, -0.012, 0),
                        M["dark"]))
    p.append(torus("Rim", 0.3, 0.014, M["iron"], rot=(90 * DEG, 0, 0), seg=48))
    boss = dc.lathe("Boss", [(0.0, 0.085), (0.04, 0.078), (0.07, 0.05), (0.085, 0.02), (0.1, 0.0)], M["iron"],
                    segments=32)
    p.append(xf(boss, rot=(90 * DEG, 0, 0)))
    for a in (40 * DEG, -40 * DEG):
        st = dc.box("Strap", (0.5, 0.02, 0.035), (0, -0.02, 0), M["iron_dark"], bevel=0.004)
        p.append(xf(st, rot=(0, a, 0)))
    p += rivets("R", [(0.26 * math.cos(a), -0.012, 0.26 * math.sin(a)) for a in [i * math.pi / 6 for i in range(12)]],
                0.011, M["bronze"])
    return p, {"rot": (0, 0, YAW)}


def skull(eye="chaos", s=1.0):
    S = 0.1 * s
    p = [dc.sphere("Cranium", S, (0, 0.012 * s, 0.03 * s), M["bone"], scale=(0.86, 1.0, 0.92), segs=24, rings=16)]
    p.append(dc.sphere("Face", S * 0.62, (0, -0.045 * s, -0.012 * s), M["bone"], scale=(1.05, 0.9, 0.95), segs=18,
                       rings=12))
    for sx in (-1, 1):
        p.append(dc.sphere("Cheek", S * 0.26, (sx * 0.05 * s, -0.06 * s, -0.025 * s), M["bone"], segs=12, rings=8))
        p.append(dc.sphere("Socket", S * 0.245, (sx * 0.034 * s, -0.08 * s, 0.002 * s), M["dark"], scale=(1, 0.7, 0.9),
                           segs=12, rings=8))
        p.append(dc.sphere("Eye", S * 0.085, (sx * 0.034 * s, -0.093 * s, 0.0), M[eye], segs=10, rings=6))
    p.append(xf(dc.cone("Nose", S * 0.11, 0.0, S * 0.22, (0, 0, 0), M["dark"], segs=3), (0, -0.094 * s, -0.035 * s),
                (90 * DEG, 0, 0)))
    p.append(dc.box("Jaw", (S * 0.95, S * 0.75, S * 0.32), (0, -0.04 * s, -0.082 * s), M["bone"], bevel=S * 0.1,
                    taper=(1.1, 1.0)))
    for i in range(6):
        x = (i - 2.5) * S * 0.13
        p.append(dc.box("Tooth", (S * 0.1, S * 0.08, S * 0.12), (x, -0.087 * s, -0.062 * s), M["bone"], bevel=S * 0.02))
    return p


def skull_focus():
    p = skull("chaos")
    p.append(torus("Band", 0.088, 0.008, M["bronze"], (0, 0.012, 0.06), (8 * DEG, 0, 0), seg=32, scale=(0.9, 1.05, 1)))
    p += rivets("R", [(0, -0.088, 0.062), (-0.07, -0.05, 0.06), (0.07, -0.05, 0.06)], 0.009, M["bronze"])
    p.append(dc.tube("Handle", [(0, 0.01, -0.1), (0, 0.012, -0.2)], [0.02, 0.016], M["bone"], sides=10))
    p.append(wrap("Wrap", -0.19, -0.12, 0.021, M["leather_dark"]))
    p.append(dc.sphere("Knob", 0.022, (0, 0.012, -0.21), M["bronze"], segs=10, rings=6))
    return p, {"rot": (0, 0, -24 * DEG)}


def bone_pact():
    p = skull("life")
    for k in range(7):
        a = (k - 3) * 0.33
        base = Vector((math.sin(a) * 0.05, 0.05, 0.0))
        tip = Vector((math.sin(a) * 0.19, 0.075, 0.03 + math.cos(a) * 0.16))
        mid = (base + tip) * 0.5 + Vector((math.sin(a) * 0.04, 0.01, 0.05))
        p.append(dc.tube("Rib", [base, mid, tip], [0.011, 0.009, 0.004], M["bone"], sides=7))
    p.append(torus("Chain", 0.09, 0.006, M["iron_dark"], (0, 0.0, -0.03), (70 * DEG, 0, 0), seg=28, scale=(1, 1, 1)))
    p.append(dc.tube("Ribbon", [(-0.06, -0.04, -0.09), (0.0, -0.075, -0.12), (0.07, -0.05, -0.17), (0.05, -0.04, -0.23)],
                     [(0.015, 0.003)] * 4, M["cloth_crimson"], sides=4))
    return p, {"rot": (0, 0, -22 * DEG)}


# ----------------------------------------------------------------------------------------------- armour
def iron_cap():
    prof = [(0.106, 0.0), (0.107, 0.025), (0.1, 0.065), (0.084, 0.1), (0.056, 0.128), (0.025, 0.142), (0.0, 0.146)]
    p = [dc.lathe("Dome", prof, M["iron"], segments=40, scale=(1, 1.1, 1))]
    p.append(torus("Brim", 0.108, 0.009, M["bronze_dark"], (0, 0, 0.012), seg=40, scale=(1, 1.1, 1)))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        pts = [(math.cos(a) * (r + 0.004), math.sin(a) * (r + 0.004) * 1.1, z) for r, z in prof]
        p.append(dc.tube("Strap", pts, [(0.009, 0.004)] * len(pts), M["bronze"], sides=6))
    p.append(dc.sphere("Knob", 0.014, (0, 0, 0.15), M["bronze"], segs=10, rings=6))
    p.append(dc.box("Nasal", (0.022, 0.01, 0.075), (0, -0.118, -0.02), M["iron"], bevel=0.004, taper=(1.3, 1)))
    p += rivets("R", [(0.11 * math.cos(a), 0.121 * math.sin(a), 0.014) for a in [i * math.pi / 5 for i in range(10)]],
                0.006, M["bronze"])
    p.append(dc.lathe("Inner", [(0.0, 0.005), (0.1, 0.005)], M["dark"], segments=24, scale=(1, 1.1, 1)))
    return p, {"rot": (0, 0, YAW)}


def great_helm():
    prof = [(0.118, 0.0), (0.121, 0.05), (0.121, 0.16), (0.112, 0.2), (0.085, 0.232), (0.0, 0.244)]
    p = [dc.lathe("Shell", prof, M["iron"], segments=40, scale=(1, 1.08, 1))]
    for sx in (-1, 1):
        a0, a1 = -math.pi / 2 + sx * 0.12, -math.pi / 2 + sx * 0.95
        pts = [(math.cos(a0 + (a1 - a0) * i / 10) * 0.124, math.sin(a0 + (a1 - a0) * i / 10) * 0.124 * 1.08, 0.148)
               for i in range(11)]
        p.append(dc.tube("Slit", pts, [(0.004, 0.009)] * len(pts), M["dark"], sides=6))
    p.append(dc.tube("Cross", [(0, -0.131, 0.02), (0, -0.131, 0.16), (0, -0.124, 0.2), (0, -0.095, 0.23)],
                     [(0.012, 0.004)] * 4, M["bronze"], sides=6))
    band = [(math.cos(a) * 0.125, math.sin(a) * 0.125 * 1.08, 0.172) for a in [-math.pi / 2 + (i - 10) * 0.1 for i in range(21)]]
    p.append(dc.tube("Brow", band, [(0.004, 0.007)] * len(band), M["bronze"], sides=6))
    for i in range(4):
        for j in range(3):
            a = -math.pi / 2 + 0.35 + i * 0.12
            p.append(dc.sphere("Hole", 0.0055, (math.cos(a) * 0.123, math.sin(a) * 0.123 * 1.08, 0.06 + j * 0.025),
                               M["dark"], segs=8, rings=5))
    p += rivets("R", [(0.123 * math.cos(a), 0.133 * math.sin(a), 0.012) for a in [i * math.pi / 6 for i in range(12)]],
                0.006, M["bronze"])
    p.append(dc.lathe("Inner", [(0.0, 0.004), (0.115, 0.004)], M["dark"], segments=24, scale=(1, 1.08, 1)))
    return p, {"rot": (0, 0, YAW)}


def hood():
    p = [dc.sphere("Shell", 0.125, (0, 0.01, 0.12), M["leather_dark"], scale=(0.92, 1.05, 1.15), segs=28, rings=18)]
    p.append(dc.sphere("Face", 0.075, (0, -0.088, 0.105), M["dark"], scale=(0.85, 0.55, 1.1), segs=20, rings=14))
    p.append(torus("Trim", 0.07, 0.011, M["leather"], (0, -0.098, 0.108), (80 * DEG, 0, 0), seg=28,
                   scale=(0.92, 1.25, 1)))
    p.append(xf(dc.cone("Peak", 0.06, 0.0, 0.13, (0, 0, 0), M["leather_dark"], segs=16), (0, 0.09, 0.22),
                (-120 * DEG, 0, 0)))
    cape = dc.lathe("Cape", [(0.1, 0.04), (0.14, 0.0), (0.2, -0.05), (0.215, -0.07)], M["cloth_dark"], segments=36,
                    scale=(1, 0.85, 1))
    p.append(cape)
    p.append(dc.sphere("Clasp", 0.014, (0, -0.118, 0.03), M["bronze"], segs=10, rings=6))
    return p, {"rot": (0, 0, YAW)}


def hollow_crown():
    p = [dc.lathe("Band", [(0.1, 0.0), (0.103, 0.01), (0.103, 0.045), (0.1, 0.055)], M["iron_dark"], segments=48)]
    for z in (0.004, 0.052):
        p.append(torus("Edge", 0.104, 0.005, M["gold"], (0, 0, z), seg=48))
    for k in range(10):
        a = k * 2 * math.pi / 10
        h = 0.11 if k % 2 == 0 else 0.065
        base = Vector((math.cos(a) * 0.098, math.sin(a) * 0.098, 0.05))
        tip = Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.05 + h))
        p.append(dc.tube("Tine", [base, (base + tip) / 2 + Vector((math.cos(a) * 0.004, math.sin(a) * 0.004, 0)), tip],
                         [0.013, 0.008, 0.0015], M["iron_dark"], sides=5))
        if k % 2 == 0:
            p.append(dc.sphere("Gem", 0.011, (math.cos(a) * 0.106, math.sin(a) * 0.106, 0.028), M["life"], segs=10,
                               rings=6))
    p.append(dc.lathe("Void", [(0.0, 0.0), (0.097, 0.0)], M["dark"], segments=24))
    return p, {"rot": (22 * DEG, 0, YAW)}


# FP-10h: the Sunken Crown uniques
def tide_diadem():
    p = [dc.lathe("Band", [(0.1, 0.0), (0.103, 0.01), (0.103, 0.04), (0.1, 0.05)], M["bronze"], segments=48)]
    for z in (0.004, 0.047):
        p.append(torus("Edge", 0.104, 0.004, M["gold"], (0, 0, z), seg=48))
    for k in range(12):
        a = k * 2 * math.pi / 12
        h = 0.1 if k % 3 == 0 else 0.05
        base = Vector((math.cos(a) * 0.1, math.sin(a) * 0.1, 0.045))
        tip = Vector((math.cos(a) * 0.115, math.sin(a) * 0.115, 0.045 + h))
        curl = Vector((math.cos(a + 0.25) * 0.112, math.sin(a + 0.25) * 0.112, 0.045 + h * 0.6))
        p.append(dc.tube("Wave", [base, curl, tip], [0.011, 0.007, 0.0015], M["bronze"], sides=5))
        if k % 3 == 0:
            p.append(dc.sphere("Pearl", 0.012, tuple(tip + Vector((0, 0, 0.006))), M["pearl"], segs=12, rings=8))
    front = Vector((0, -0.106, 0.026))
    p.append(crystal("Gem", 0.02, 0.03, 0.03, M["soul"], loc=tuple(front), rot=(90 * DEG, 0, 0)))
    p.append(dc.lathe("Void", [(0.0, 0.0), (0.097, 0.0)], M["dark"], segments=24))
    return p, {"rot": (22 * DEG, 0, YAW)}


def undertow_staff():
    pts = [(0.01 * math.sin(i * 1.4), 0.008 * math.cos(i * 1.1), -0.85 + 1.6 * i / 14) for i in range(15)]
    rad = [0.018 + 0.005 * (math.sin(i * 2.1) ** 2) for i in range(15)]
    p = [dc.tube("Shaft", pts, rad, M["wood_pale"], sides=9)]
    top = Vector(pts[-1])
    p.append(dc.tube("Collar", [top - Vector((0, 0, 0.04)), top + Vector((0, 0, 0.02))], [0.028, 0.026], M["bronze"],
                     sides=12))
    for sx in (-1, 0, 1):
        p.append(dc.tube("Tine", [top, top + Vector((sx * 0.05, 0, 0.08)), top + Vector((sx * 0.06, 0, 0.2))],
                         [0.012, 0.009, 0.002], M["bronze"], sides=6))
    p.append(dc.sphere("Pearl", 0.03, tuple(top + Vector((0, 0, 0.1))), M["pearl"], segs=16, rings=10))
    for k in range(4):
        a = k * 1.6
        p.append(dc.tube("Arc", [top + Vector((0, 0, 0.1)), top + Vector((0.04 * math.cos(a), -0.02, 0.1 + 0.03 * math.sin(a))),
                                 top + Vector((0.08 * math.cos(a + 0.3), -0.01, 0.1 + 0.07 * math.sin(a + 0.4)))],
                         [0.003, 0.002, 0.001], M["soul"], sides=4))
    for z in (-0.4, 0.1):
        p.append(dc.tube("Kelp", [(0.02, 0, z), (0.03, -0.01, z - 0.1), (0.02, -0.02, z - 0.22)], [0.006, 0.005, 0.002],
                         M["verdigris_glow"], sides=4))
    return p, {"rot": (0, 4 * DEG, YAW)}


def coral_bulwark():
    face = dc.lathe("Face", [(0.0, 0.03), (0.15, 0.024), (0.3, 0.0), (0.3, -0.012), (0.0, -0.012)], M["stone_dark"],
                    segments=40)
    p = [xf(face, rot=(90 * DEG, 0, 0))]
    p.append(torus("Rim", 0.3, 0.016, M["bronze"], rot=(90 * DEG, 0, 0), seg=48))
    for k in range(7):
        a = 0.4 + k * 2 * math.pi / 7
        c, s = math.cos(a), math.sin(a)
        branch = [(c * 0.08, -0.03, s * 0.08), (c * 0.15, -0.045, s * 0.15 + 0.02), (c * 0.24, -0.04, s * 0.24)]
        p.append(dc.tube("Coral", branch, [0.02, 0.014, 0.004], M["coral"], sides=6))
        p.append(dc.tube("Twig", [branch[1], (c * 0.17 - s * 0.05, -0.05, s * 0.17 + c * 0.05)], [0.01, 0.003],
                         M["coral"], sides=5))
    p.append(dc.sphere("Pearl", 0.06, (0, -0.04, 0), M["pearl"], segs=20, rings=12))
    p += rivets("R", [(0.27 * math.cos(a), -0.012, 0.27 * math.sin(a)) for a in [i * math.pi / 6 for i in range(12)]],
                0.011, M["bronze"])
    return p, {"rot": (0, 0, YAW)}


# FP-11h: the Ember Waste uniques
def sun_crown():
    p = [dc.lathe("Band", [(0.1, 0.0), (0.104, 0.01), (0.104, 0.045), (0.1, 0.055)], M["bronze_dark"], segments=48)]
    for z in (0.004, 0.052):
        p.append(torus("Edge", 0.105, 0.005, M["gold"], (0, 0, z), seg=48))
    for k in range(16):
        a = k * 2 * math.pi / 16
        h = 0.11 if k % 2 == 0 else 0.06
        base = Vector((math.cos(a) * 0.1, math.sin(a) * 0.1, 0.05))
        tip = Vector((math.cos(a) * 0.135, math.sin(a) * 0.135, 0.05 + h))
        p.append(dc.tube("Ray", [base, (base + tip) / 2, tip], [0.012, 0.008, 0.0015],
                         M["gold"] if k % 2 == 0 else M["bronze"], sides=4))
    front = Vector((0, -0.11, 0.03))
    p.append(xf(dc.lathe("Disc", [(0.0, 0.006), (0.034, 0.004), (0.036, -0.004), (0.0, -0.004)], M["gold"], segments=24),
                tuple(front), (90 * DEG, 0, 0)))
    p.append(dc.sphere("Sun", 0.022, tuple(front + Vector((0, -0.008, 0))), M["ember"], segs=14, rings=8))
    p.append(dc.lathe("Void", [(0.0, 0.0), (0.097, 0.0)], M["dark"], segments=24))
    return p, {"rot": (22 * DEG, 0, YAW)}


def dawnbreaker():
    p = [dc.tube("Haft", [(0, 0, 0), (0, 0, 1.15)], [0.021, 0.019], M["iron_dark"], sides=10)]
    for z in (0.3, 0.62, 0.95):
        p.append(dc.tube("Band", [(0, 0, z), (0, 0, z + 0.03)], [0.024, 0.024], M["gold"], sides=10))
    p.append(wrap("Grip", 0.04, 0.28, 0.024, M["leather_red"]))
    p.append(dc.sphere("Knob", 0.032, (0, 0, 0.0), M["bronze"], segs=10, rings=6))
    head = dc.lathe("Head", [(0.0, -0.12), (0.07, -0.11), (0.11, -0.05), (0.12, 0.0), (0.11, 0.05), (0.07, 0.11),
                             (0.0, 0.12)], M["bronze_dark"], segments=24)
    p.append(xf(head, (0, 0, 1.25), (90 * DEG, 0, 0), (1.0, 1.0, 0.75)))
    p.append(xf(torus("Ring", 0.118, 0.012, M["gold"], seg=40), (0, 0, 1.25), (90 * DEG, 0, 0)))
    for k in range(12):
        a = k * 2 * math.pi / 12
        c, s = math.cos(a), math.sin(a)
        p.append(xf(dc.cone("Flange", 0.03, 0.0, 0.09, (0, 0, 0), M["gold"] if k % 2 == 0 else M["bronze"], segs=4),
                    (c * 0.12, 0, 1.25 + s * 0.12), (0, math.atan2(c, s), 0)))
    p.append(dc.sphere("Core", 0.05, (0, -0.07, 1.25), M["ember"], segs=16, rings=10))
    p.append(dc.cone("Spike", 0.035, 0.0, 0.12, (0, 0, 1.37), M["gold"], segs=6))
    return p, {"rot": (0, -4 * DEG, YAW)}


def tyrant_anvil():
    face = dc.lathe("Face", [(0.0, 0.035), (0.15, 0.028), (0.3, 0.0), (0.3, -0.012), (0.0, -0.012)], M["stone_dark"],
                    segments=40)
    p = [xf(face, rot=(90 * DEG, 0, 0))]
    p.append(torus("Rim", 0.3, 0.018, M["bronze_dark"], rot=(90 * DEG, 0, 0), seg=48))
    y = -0.06
    p.append(dc.box("Top", (0.28, 0.06, 0.05), (-0.02, y, 0.07), M["silver"], bevel=0.008))
    p.append(xf(dc.cone("Horn", 0.03, 0.004, 0.12, (0, 0, 0), M["silver"], segs=10), (0.12, y, 0.07), (0, 90 * DEG, 0)))
    p.append(dc.box("Waist", (0.1, 0.05, 0.11), (-0.03, y, -0.01), M["steel"], bevel=0.006))
    p.append(dc.box("Foot", (0.22, 0.06, 0.04), (-0.03, y, -0.08), M["steel"], bevel=0.008))
    p.append(dc.box("Glow", (0.26, 0.01, 0.012), (-0.02, y - 0.032, 0.088), M["ember"], bevel=0.002))
    for k in range(5):
        x = -0.12 + k * 0.06
        p.append(dc.sphere("Spark", 0.009, (x, -0.06, 0.15 + 0.03 * math.sin(k * 1.7)), M["ember"], segs=8, rings=5))
    p += rivets("R", [(0.27 * math.cos(a), -0.012, 0.27 * math.sin(a)) for a in [i * math.pi / 6 for i in range(12)]],
                0.012, M["bronze"])
    return p, {"rot": (0, 0, YAW)}


# FP-12h: the City of Echoes uniques
def unwritten_locket():
    """The Unwritten Name: an empty silver locket, open, a violet memory where the portrait should be."""
    p = [torus("Chain", 0.045, 0.0026, M["silver"], (0, 0, 0.055), (90 * DEG, 0, 0), seg=36, scale=(0.85, 1, 1))]
    case = dc.lathe("Case", [(0.0, 0.006), (0.026, 0.005), (0.03, 0.0), (0.026, -0.005), (0.0, -0.006)], M["silver"],
                    segments=32)
    p.append(xf(case, (0, 0, 0.0), (90 * DEG, 0, 0), (1.0, 1.0, 1.12)))
    p.append(xf(torus("Bezel", 0.027, 0.0025, M["gold"], seg=32), (0, -0.006, 0.0), (90 * DEG, 0, 0), (1.0, 1.0, 1.12)))
    p.append(xf(dc.lathe("Glass", [(0.0, 0.002), (0.023, 0.001), (0.0, 0.0)], M["chaos"], segments=24),
                (0, -0.006, 0.0), (90 * DEG, 0, 0), (1.0, 1.0, 1.12)))
    lid = dc.lathe("Lid", [(0.0, 0.004), (0.026, 0.003), (0.028, 0.0), (0.0, 0.0)], M["silver"], segments=32)
    p.append(xf(lid, (-0.036, -0.016, 0.0), (90 * DEG, 0, -55 * DEG), (1.0, 1.0, 1.12)))
    p.append(dc.sphere("Bail", 0.006, (0, 0, 0.033), M["silver"], segs=8, rings=5))
    for k in range(5):
        a = k * 1.3
        p.append(dc.sphere("Mote", 0.0035, (0.01 * math.cos(a), -0.012 - 0.004 * k, 0.012 * math.sin(a)), M["soul"],
                           segs=6, rings=4))
    return p, {"rot": (0, 0, -18 * DEG), "margin": 0.08}


def last_page():
    """Last Page: a silver rod with a scroll of parchment wound round its head and a cold crystal tip."""
    zs = [i * 0.034 for i in range(11)]
    p = [dc.tube("Rod", [(0, 0, z) for z in zs], [0.01] * len(zs), M["silver"], sides=10)]
    p.append(wrap("Grip", -0.005, 0.1, 0.0128, M["leather_dark"]))
    p.append(dc.sphere("Pommel", 0.015, (0, 0, -0.012), M["silver"], segs=12, rings=8))
    scroll = dc.lathe("Scroll", [(0.012, 0.18), (0.032, 0.185), (0.034, 0.3), (0.012, 0.305)], M["parchment"],
                      segments=28)
    p.append(scroll)
    p.append(dc.box("Edge", (0.05, 0.002, 0.11), (0.024, -0.03, 0.245), M["parchment"], bevel=0.001))
    for z in (0.2, 0.232, 0.264):
        p.append(dc.box("Line", (0.036, 0.0025, 0.0028), (0.022, -0.0325, z), M["dark"], bevel=0.0))
    for z in (0.178, 0.307):
        p.append(torus("Band", 0.035, 0.003, M["gold"], loc=(0, 0, z)))
    top = zs[-1]
    p.append(dc.sphere("Cap", 0.015, (0, 0, top), M["silver"], segs=12, rings=8))
    p.append(crystal("Gem", 0.017, 0.055, 0.012, M["cold"], loc=(0, 0, top + 0.02)))
    return p, {"rot": (0, 10 * DEG, YAW)}


def dukes_reflection():
    """The Duke's Reflection: a small round buckler faced with mirror-glass in a silver rim."""
    face = dc.lathe("Face", [(0.0, 0.026), (0.12, 0.02), (0.24, 0.0), (0.24, -0.012), (0.0, -0.012)], M["silver"],
                    segments=40)
    p = [xf(face, rot=(90 * DEG, 0, 0))]
    glass = dc.lathe("Mirror", [(0.0, 0.03), (0.2, 0.022), (0.2, 0.018), (0.0, 0.026)], M["glass"], segments=40)
    p.append(xf(glass, rot=(90 * DEG, 0, 0)))
    p.append(torus("Rim", 0.24, 0.014, M["silver"], rot=(90 * DEG, 0, 0), seg=48))
    p.append(torus("Inner", 0.2, 0.006, M["gold"], loc=(0, -0.022, 0), rot=(90 * DEG, 0, 0), seg=48))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        c, s = math.cos(a), math.sin(a)
        p.append(dc.tube("Crack", [(c * 0.03, -0.031, s * 0.03), (c * 0.09 + s * 0.02, -0.03, s * 0.09 - c * 0.02),
                                   (c * 0.16, -0.026, s * 0.16)], [0.002, 0.0015, 0.001], M["pale_glow"], sides=4))
    p.append(dc.sphere("Eye", 0.03, (0, -0.03, 0), M["pale_glow"], scale=(1.4, 0.5, 0.8), segs=16, rings=10))
    p.append(dc.sphere("Pupil", 0.012, (0, -0.044, 0), M["dark"], scale=(1, 0.5, 1), segs=10, rings=6))
    p += rivets("R", [(0.215 * math.cos(a), -0.014, 0.215 * math.sin(a)) for a in [i * math.pi / 4 for i in range(8)]],
                0.009, M["gold"])
    return p, {"rot": (0, 0, YAW)}



# FP-13h: the Rift uniques
def architects_plumb():
    """The Architect's Plumb: a dark-brass surveyor's plumb-bob on a fine chain, hanging askew, a void eye in its body."""
    p = [torus("Chain", 0.045, 0.0024, M["bronze_dark"], (0, 0, 0.07), (90 * DEG, 0, 0), seg=36, scale=(0.85, 1, 1))]
    tilt = (0, 14 * DEG, 0)
    bob = dc.lathe("Bob", [(0.0, 0.03), (0.006, 0.03), (0.012, 0.02), (0.022, 0.0), (0.02, -0.02), (0.012, -0.04),
                           (0.004, -0.058), (0.0, -0.066)], M["bronze_dark"], segments=32)
    p.append(xf(bob, (0.006, 0, 0.0), tilt))
    p.append(xf(torus("Band", 0.0222, 0.0022, M["gold"], seg=32), (0.006, 0, 0.0), tilt))
    p.append(xf(dc.tube("Stem", [(0, 0, 0.03), (0, 0, 0.045)], [0.004, 0.004], M["bronze"], sides=8), (0.006, 0, 0.0), tilt))
    p.append(dc.sphere("Bail", 0.0055, (0.0, 0, 0.048), M["gold"], segs=8, rings=5))
    p.append(dc.sphere("Eye", 0.009, (0.004, -0.02, -0.012), M["chaos"], scale=(1, 0.5, 1), segs=14, rings=8))
    p.append(dc.sphere("Pupil", 0.004, (0.004, -0.025, -0.012), M["dark"], scale=(1, 0.5, 1), segs=8, rings=5))
    for k in range(6):
        a = k * 1.05
        r = 0.03 + 0.004 * k
        p.append(dc.sphere("Mote", 0.0028, (0.004 + r * math.cos(a), -0.012, -0.012 + r * math.sin(a) * 0.7), M["chaos"],
                           segs=6, rings=4))
    return p, {"rot": (0, 0, -18 * DEG), "margin": 0.08}


def meridian_staff():
    """Meridian: an observatory sighting-rod of brass and dark wood, a lens of the deep at its head in a ring."""
    pts = [(0.004 * math.sin(i * 1.3), 0.003 * math.cos(i * 1.1), -0.85 + 1.6 * i / 14) for i in range(15)]
    p = [dc.tube("Shaft", pts, [0.018] * 15, M["wood_char"], sides=10)]
    for z in (-0.55, -0.2, 0.15, 0.5):
        p.append(dc.tube("Band", [(0, 0, z), (0, 0, z + 0.03)], [0.021, 0.021], M["bronze"], sides=10))
    p.append(wrap("Grip", -0.1, 0.1, 0.02, M["leather_dark"]))
    top = Vector(pts[-1])
    p.append(dc.tube("Collar", [top - Vector((0, 0, 0.04)), top + Vector((0, 0, 0.03))], [0.026, 0.03], M["bronze"],
                     sides=12))
    ctr = top + Vector((0, 0, 0.13))
    p.append(xf(torus("Ring", 0.085, 0.009, M["bronze"], seg=48), tuple(ctr), (90 * DEG, 0, 0)))
    p.append(xf(torus("Scale", 0.072, 0.003, M["gold"], seg=48), tuple(ctr + Vector((0, -0.006, 0))), (90 * DEG, 0, 0)))
    for k in range(12):
        a = k * math.pi / 6
        p.append(dc.box("Tick", (0.004, 0.004, 0.014), tuple(ctr + Vector((0.078 * math.cos(a), -0.01, 0.078 * math.sin(a)))),
                        M["gold"], rot=(0, -a + math.pi / 2, 0)))
    p.append(xf(dc.lathe("Lens", [(0.0, 0.008), (0.066, 0.003), (0.066, -0.003), (0.0, -0.008)], M["chaos"], segments=32),
                tuple(ctr), (90 * DEG, 0, 0)))
    p.append(dc.sphere("Eye", 0.022, tuple(ctr + Vector((0, -0.01, 0))), M["dark"], scale=(1, 0.4, 1), segs=16, rings=8))
    p.append(dc.tube("Neck", [top + Vector((0, 0, 0.03)), ctr - Vector((0, 0, 0.085))], [0.012, 0.01], M["bronze"], sides=8))
    for sx in (-1, 1):
        p.append(dc.tube("Arm", [ctr + Vector((sx * 0.094, 0, 0)), ctr + Vector((sx * 0.12, 0, 0.03)),
                                 ctr + Vector((sx * 0.105, 0, 0.07))], [0.006, 0.004, 0.002], M["bronze"], sides=6))
    p.append(crystal("Tip", 0.012, 0.05, 0.01, M["chaos"], loc=tuple(ctr + Vector((0, 0, 0.1)))))
    return p, {"rot": (0, 4 * DEG, YAW)}


def bound_orbit_ring():
    """Bound Orbit: a brass orrery ring with three blue shards circling it on a fine wire."""
    prof = [(0.0095, -0.0035), (0.0125, -0.0035), (0.013, 0.0), (0.0125, 0.0035), (0.0095, 0.0035), (0.0095, -0.0035)]
    p = [xf(dc.lathe("Band", prof, M["bronze"], segments=32), rot=(90 * DEG, 0, 0))]
    p.append(xf(dc.lathe("Inlay", [(0.0131, -0.001), (0.0134, 0.0), (0.0131, 0.001)], M["gold"], segments=32),
                rot=(90 * DEG, 0, 0)))
    p.append(dc.sphere("Sun", 0.0042, (0, 0, 0.0158), M["cold"], segs=12, rings=8))
    p.append(xf(torus("Bezel", 0.005, 0.0011, M["gold"], seg=20), (0, 0, 0.0158), (0, 0, 0)))
    orbit = (0, 0, 0.0158)
    p.append(xf(torus("Wire", 0.016, 0.0005, M["silver"], seg=48), orbit, (70 * DEG, 0, 20 * DEG)))
    tilt = Euler((70 * DEG, 0, 20 * DEG), "XYZ").to_matrix()
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.4
        local = tilt @ Vector((0.016 * math.cos(a), 0.016 * math.sin(a), 0))
        p.append(crystal("Shard", 0.0022, 0.0045, 0.0035, M["cold"], sides=5, loc=tuple(Vector(orbit) + local),
                         rot=(0.3 * k, 0.8, a)))
    return p, {"rot": (28 * DEG, 0, -38 * DEG), "margin": 0.1}

def torso(mat, keel=0.0, h=1.0):
    prof = [(0.17, 0.0), (0.165, 0.1), (0.19, 0.28), (0.215, 0.42), (0.21, 0.5), (0.17, 0.56), (0.1, 0.6), (0.075, 0.62)]
    o = dc.lathe("Torso", [(r, z * h) for r, z in prof], mat, segments=40, scale=(1, 0.66, 1))
    if keel:
        for v in o.data.vertices:
            if v.co.y < 0:
                r = max(0.01, math.hypot(v.co.x, v.co.y / 0.66))
                v.co.y -= keel * max(0.0, 1 - abs(v.co.x) / r * 1.4)
    return o


def body_armour(kind):
    p = []
    if kind == "plate":
        p.append(torso(M["iron"], keel=0.035))
        p.append(torus("Gorget", 0.085, 0.016, M["bronze_dark"], (0, 0, 0.6), scale=(1, 0.8, 1)))
        for sx in (-1, 1):
            for k in range(3):
                p.append(dc.sphere("Pauldron", 0.11 - k * 0.012, (sx * (0.2 + k * 0.022), 0, 0.53 - k * 0.04),
                                   M["iron"], scale=(1, 0.85, 0.62), segs=24, rings=12))
            p.append(torus("PTrim", 0.085, 0.007, M["bronze"], (sx * 0.24, 0, 0.47), (0, sx * 30 * DEG, 0), seg=28,
                           scale=(1, 0.85, 1)))
        for k in range(3):
            z = -0.03 - k * 0.055
            p.append(dc.lathe("Lame", [(0.18 + k * 0.01, z + 0.06), (0.19 + k * 0.012, z)], M["iron"], segments=40,
                              scale=(1, 0.68, 1)))
        p.append(torus("Belt", 0.172, 0.014, M["leather_dark"], (0, 0, 0.05), seg=40, scale=(1, 0.68, 1)))
        p.append(dc.box("Buckle", (0.05, 0.02, 0.04), (0, -0.12, 0.05), M["bronze"], bevel=0.005))
        p.append(xf(slab("Crest", crown_pts(0.06, 0.06, 0.018), 0.01, M["gold"], 0.002), (0, -0.165, 0.33)))
        p += rivets("R", [(sx * 0.14, -0.13, z) for sx in (-1, 1) for z in (0.2, 0.32, 0.44)], 0.008, M["bronze"])
    elif kind == "chain":
        p.append(torso(M["chain"]))
        for sx in (-1, 1):
            p.append(dc.tube("Sleeve", [(sx * 0.17, 0, 0.5), (sx * 0.25, 0, 0.36), (sx * 0.28, 0, 0.26)],
                             [0.07, 0.065, 0.06], M["chain"], sides=16))
            p.append(torus("Cuff", 0.06, 0.012, M["leather"], (sx * 0.28, 0, 0.26), (0, sx * 20 * DEG, 0), seg=24))
        p.append(torus("Collar", 0.085, 0.016, M["leather"], (0, 0, 0.6), scale=(1, 0.8, 1)))
        p.append(torus("Hem", 0.17, 0.012, M["leather"], (0, 0, 0.0), seg=40, scale=(1, 0.67, 1)))
        p.append(torus("Belt", 0.168, 0.015, M["leather_dark"], (0, 0, 0.12), seg=40, scale=(1, 0.68, 1)))
        p.append(dc.box("Buckle", (0.045, 0.02, 0.04), (0, -0.118, 0.12), M["iron"], bevel=0.005))
    elif kind == "leather":
        p.append(torso(M["leather"]))
        for x in (-0.09, 0.09):
            pts = [(x * (0.95 + 0.1 * z), -0.135 + 0.0, z) for z in (0.02, 0.2, 0.36, 0.5)]
            p.append(dc.tube("Seam", pts, [0.004] * 4, M["leather_dark"], sides=5))
        lace = []
        for i in range(9):
            z = 0.16 + i * 0.045
            lace.append((0.025 if i % 2 else -0.025, -0.145, z))
        p.append(dc.tube("Lace", lace, [0.0035] * len(lace), M["string"], sides=4))
        for sx in (-1, 1):
            p.append(dc.sphere("Pad", 0.1, (sx * 0.2, 0, 0.52), M["leather_dark"], scale=(1, 0.8, 0.55), segs=20, rings=10))
            p += rivets("R", [(sx * 0.2, -0.07, 0.535)], 0.009, M["bronze"])
        p.append(dc.lathe("Collar", [(0.08, 0.6), (0.1, 0.66)], M["leather_dark"], segments=32, scale=(1, 0.8, 1)))
        p.append(torus("Belt", 0.17, 0.016, M["leather_dark"], (0, 0, 0.1), seg=40, scale=(1, 0.68, 1)))
        p.append(dc.box("Buckle", (0.045, 0.02, 0.04), (0, -0.12, 0.1), M["bronze"], bevel=0.005))
    else:  # robe
        p.append(torso(M["cloth_robe"], h=1.0))
        skirt = dc.lathe("Skirt", [(0.17, 0.02), (0.2, -0.25), (0.25, -0.5), (0.28, -0.62)], M["cloth_robe"], segments=40,
                         scale=(1, 0.7, 1))
        p.append(skirt)
        p.append(torus("HemTrim", 0.28, 0.01, M["gold"], (0, 0, -0.62), seg=48, scale=(1, 0.7, 1)))
        for sx in (-1, 1):
            p.append(dc.lathe("Sleeve", [(0.05, 0.0), (0.07, -0.12), (0.1, -0.26)], M["cloth_robe"], segments=24))
            p[-1] = xf(p[-1], (sx * 0.2, 0, 0.53), (0, sx * 28 * DEG, 0))
            p.append(torus("Cuff", 0.1, 0.008, M["gold"], (0, 0, -0.26), seg=28))
            p[-1] = xf(p[-1], (sx * 0.2, 0, 0.53), (0, sx * 28 * DEG, 0))
        p.append(torus("Sash", 0.17, 0.022, M["cloth_crimson"], (0, 0, 0.1), seg=40, scale=(1, 0.7, 1)))
        p.append(dc.tube("Tail", [(0.05, -0.12, 0.1), (0.06, -0.135, -0.05), (0.075, -0.15, -0.2)], [(0.03, 0.006)] * 3,
                         M["cloth_crimson"], sides=4))
        p.append(dc.sphere("Hood", 0.12, (0, 0.06, 0.6), M["cloth_robe"], scale=(1.1, 0.7, 0.55), segs=20, rings=10))
        p.append(torus("Collar", 0.085, 0.01, M["gold"], (0, 0, 0.615), scale=(1, 0.75, 1)))
        p.append(dc.sphere("Clasp", 0.018, (0, -0.07, 0.6), M["gold"], segs=10, rings=6))
        p.append(dc.sphere("ClaspGem", 0.009, (0, -0.086, 0.6), M["chaos"], segs=8, rings=5))
    return p, {"rot": (0, 0, -24 * DEG)}


def glove(plated, fur=False):
    p = []
    hand = M["iron"] if plated else M["leather"]
    cuff = dc.lathe("Cuff", [(0.07, -0.02), (0.064, 0.04), (0.05, 0.1)], M["iron"] if plated else M["leather_dark"],
                    segments=28, scale=(1, 0.78, 1))
    p.append(cuff)
    p.append(torus("CuffTrim", 0.07, 0.006, M["bronze"], (0, 0, -0.02), seg=28, scale=(1, 0.78, 1)))
    p.append(dc.box("Hand", (0.1, 0.045, 0.1), (0, 0, 0.15), hand, bevel=0.018))
    lens = (0.072, 0.082, 0.078, 0.062)
    for i, x in enumerate((-0.034, -0.0115, 0.0115, 0.034)):
        L = lens[i]
        pts = [(x * (1 + 0.15 * t), 0.012 * t + 0.02 * t * t, 0.195 + L * t) for t in (0.0, 0.35, 0.7, 1.0)]
        rad = [0.0125, 0.0118, 0.011, 0.0095]
        if plated:
            for k in range(3):
                a, b = pts[k], pts[k + 1]
                p.append(dc.tube("Lame", [a, b], [rad[k] * 1.08, rad[k + 1]], M["iron"], sides=8))
        else:
            p.append(dc.tube("Finger", pts, rad, M["leather"], sides=8))
    p.append(dc.tube("Thumb", [(0.045, 0.0, 0.13), (0.075, -0.008, 0.175), (0.088, 0.004, 0.215)], [0.014, 0.013, 0.011],
                     hand, sides=8))
    if plated:
        p.append(dc.box("Knuckle", (0.105, 0.03, 0.025), (0, -0.016, 0.2), M["iron"], bevel=0.008))
        p += rivets("R", [(x, -0.034, 0.2) for x in (-0.033, -0.011, 0.011, 0.033)], 0.0055, M["bronze"])
        p.append(dc.box("Back", (0.085, 0.02, 0.07), (0, -0.022, 0.14), M["iron"], bevel=0.01))
    else:
        p.append(torus("Strap", 0.058, 0.007, M["leather_red"], (0, 0, 0.06), seg=28, scale=(1, 0.8, 1)))
        p.append(dc.box("Buckle", (0.025, 0.012, 0.022), (0, -0.047, 0.06), M["bronze"], bevel=0.003))
        for i in range(5):
            p.append(dc.box("Stitch", (0.004, 0.004, 0.012), (-0.03 + i * 0.015, -0.023, 0.11), M["string"]))
    return p, {"rot": (0, 6 * DEG, -26 * DEG)}


def boot(kind):
    p = []
    mat = {"leather": M["leather"], "iron": M["leather_dark"], "mist": M["cloth_linen"]}[kind]
    p.append(dc.tube("Shaft", [(0, 0.02, 0.07), (0, 0.01, 0.2), (0, 0.0, 0.34)], [(0.05, 0.056), (0.049, 0.053),
                                                                                    (0.056, 0.06)], mat, sides=18))
    p.append(dc.tube("Foot", [(0, 0.055, 0.055), (0, 0.0, 0.05), (0, -0.09, 0.042), (0, -0.165, 0.034)],
                     [(0.045, 0.052), (0.05, 0.048), (0.046, 0.034), (0.03, 0.022)], mat, sides=18))
    p.append(dc.box("Sole", (0.1, 0.27, 0.02), (0, -0.045, 0.006), M["leather_dark"], bevel=0.008))
    p.append(dc.box("Heel", (0.085, 0.07, 0.035), (0, 0.055, 0.012), M["leather_dark"], bevel=0.006))
    if kind == "leather":
        p.append(dc.lathe("Fold", [(0.058, 0.3), (0.066, 0.34), (0.064, 0.37)], M["leather_dark"], segments=28,
                          scale=(1, 1.08, 1)))
        for z in (0.12, 0.2):
            p.append(torus("Strap", 0.054, 0.006, M["leather_dark"], (0, 0.012, z), seg=28, scale=(1, 1.08, 1)))
            p.append(dc.box("Buckle", (0.02, 0.01, 0.018), (0.054, 0.012, z), M["bronze"], bevel=0.003))
    elif kind == "iron":
        p.append(dc.tube("Greave", [(0, -0.012, 0.1), (0, -0.018, 0.22), (0, -0.02, 0.36)], [(0.054, 0.05), (0.053, 0.05),
                                                                                         (0.06, 0.055)], M["iron"],
                         sides=18))
        p.append(dc.sphere("Knee", 0.05, (0, -0.045, 0.37), M["iron"], scale=(1, 0.7, 0.8), segs=20, rings=10))
        for k in range(4):
            y = -0.02 - k * 0.04
            p.append(dc.sphere("Sabaton", 0.05 - k * 0.004, (0, y, 0.05 - k * 0.003), M["iron"], scale=(1.0, 0.5, 0.6),
                               segs=20, rings=10))
        p.append(torus("Trim", 0.062, 0.006, M["bronze"], (0, -0.022, 0.36), seg=28, scale=(1, 0.95, 1)))
        p += rivets("R", [(sx * 0.05, -0.035, z) for sx in (-1, 1) for z in (0.16, 0.28)], 0.006, M["bronze"])
    else:  # mistwalker
        p.append(torus("Fur", 0.062, 0.022, M["fur"], (0, 0.0, 0.345), seg=28, rseg=10, scale=(1, 1.08, 1)))
        helix = [(0.064 * math.cos(t), 0.068 * math.sin(t), 0.06 + t * 0.022) for t in [i * 0.25 for i in range(48)]]
        p.append(dc.tube("Wisp", helix, [0.0035] * len(helix), M["cold"], sides=5))
        p.append(dc.tube("Wisp2", [(-0.05, -0.12, 0.03), (-0.11, -0.16, 0.08), (-0.16, -0.14, 0.16)], [0.004, 0.003, 0.001],
                         M["cold"], sides=5))
        p += rivets("R", [(0.056, 0.0, z) for z in (0.12, 0.2, 0.28)], 0.007, M["silver"])
    return p, {"rot": (0, 0, 62 * DEG)}


def belt():
    band = dc.lathe("Band", [(0.17, -0.02), (0.176, -0.018), (0.176, 0.018), (0.17, 0.02), (0.17, -0.02)], M["leather"],
                    segments=48, scale=(1, 0.75, 1))
    p = [band]
    for x in (-0.03, 0.03):
        p.append(dc.box("BuckleSide", (0.008, 0.012, 0.06), (x, -0.135, 0), M["bronze"], bevel=0.002))
    for z in (-0.026, 0.026):
        p.append(dc.box("BuckleTop", (0.068, 0.012, 0.009), (0, -0.135, z), M["bronze"], bevel=0.002))
    p.append(dc.box("Prong", (0.034, 0.008, 0.005), (0.0, -0.14, 0), M["bronze"]))
    p.append(dc.box("Pouch", (0.07, 0.045, 0.075), (0.12, -0.1, -0.035), M["leather_dark"], bevel=0.012))
    p.append(dc.box("Flap", (0.072, 0.05, 0.03), (0.12, -0.103, 0.0), M["leather"], bevel=0.008))
    p.append(dc.sphere("Stud", 0.007, (0.12, -0.13, -0.01), M["bronze"], segs=8, rings=5))
    p += rivets("R", [(0.172 * math.cos(a), 0.129 * math.sin(a), 0) for a in (3.6, 4.0, 5.4, 5.8)], 0.008, M["bronze"])
    p.append(dc.tube("Tongue", [(0.035, -0.132, 0.0), (0.07, -0.124, -0.01), (0.09, -0.115, -0.05)], [(0.017, 0.003)] * 3,
                     M["leather"], sides=4))
    return p, {"rot": (0, 0, -8 * DEG), "margin": 0.04}


# ----------------------------------------------------------------------------------------------- jewellery, artifacts
def ring(kind):
    if kind == "gold":
        p = [torus("Band", 0.01, 0.0026, M["gold"], seg=32, rseg=10, rot=(90 * DEG, 0, 0))]
        p.append(dc.lathe("Bezel", [(0.0, 0.0), (0.0055, 0.0), (0.0062, 0.003), (0.0, 0.003)], M["gold"], segments=16))
        p[-1] = xf(p[-1], (0, 0, 0.0115))
        p.append(crystal("Gem", 0.0055, 0.004, 0.0035, M["life"], sides=8, loc=(0, 0, 0.0155)))
        for sx in (-1, 1):
            p.append(dc.sphere("Claw", 0.0015, (sx * 0.005, 0, 0.0145), M["gold"], segs=6, rings=4))
    else:
        prof = [(0.0095, -0.004), (0.0125, -0.004), (0.0132, 0.0), (0.0125, 0.004), (0.0095, 0.004), (0.0095, -0.004)]
        p = [xf(dc.lathe("Band", prof, M["iron"], segments=32), rot=(90 * DEG, 0, 0))]
        p.append(xf(dc.lathe("Inlay", [(0.0133, -0.0012), (0.0136, 0.0), (0.0133, 0.0012)], M["bronze"], segments=32),
                    rot=(90 * DEG, 0, 0)))
        p.append(dc.box("Signet", (0.011, 0.009, 0.004), (0, 0, 0.0135), M["iron"], bevel=0.0012))
        p.append(dc.box("Seal", (0.006, 0.0094, 0.0012), (0, 0, 0.0158), M["ember"]))
    return p, {"rot": (28 * DEG, 0, -38 * DEG), "margin": 0.1}


def amulet(kind):
    p = []
    if kind == "bone":
        p.append(torus("Cord", 0.05, 0.0028, M["leather_dark"], (0, 0, 0.045), (90 * DEG, 0, 0), seg=36, scale=(0.8, 1, 1)))
        p.append(dc.tube("Fang", [(0, 0, 0.0), (0.004, -0.002, -0.025), (0.012, -0.004, -0.055), (0.024, -0.004, -0.075)],
                         [0.011, 0.01, 0.006, 0.0015], M["bone"], sides=10))
        p.append(dc.tube("Bind", [(0, 0, -0.004), (0, 0, 0.006)], [0.0125, 0.0125], M["bronze"], sides=10))
        p += [dc.sphere("Bead", 0.0055, (x, 0, 0.012 + abs(x) * 0.25), M[m], segs=8, rings=6)
              for x, m in ((-0.016, "bone"), (0.016, "bone"), (-0.028, "life"), (0.028, "life"))]
        return p, {"rot": (0, 0, -20 * DEG), "margin": 0.08}
    chain = M["gold"] if kind == "king" else M["bronze"]
    p.append(torus("Chain", 0.045, 0.0026, chain, (0, 0, 0.05), (90 * DEG, 0, 0), seg=36, scale=(0.85, 1, 1)))
    heart = M["life"] if kind == "king" else M["ember"]
    p.append(dc.sphere("HL", 0.016, (-0.011, 0, 0.0), heart, segs=16, rings=10))
    p.append(dc.sphere("HR", 0.016, (0.011, 0, 0.0), heart, segs=16, rings=10))
    p.append(xf(dc.cone("HB", 0.024, 0.0, 0.035, (0, 0, 0), heart, segs=16), (0, 0, -0.019), (math.pi, 0, 0),
                scale=(1, 0.65, 1)))
    if kind == "king":
        p.append(xf(slab("Crown", crown_pts(0.017, 0.02, 0.006), 0.006, M["gold"], 0.0012), (0, 0, 0.016)))
        p.append(torus("Bezel", 0.026, 0.0028, M["gold"], (0, 0, -0.006), (90 * DEG, 0, 0), seg=32, scale=(1.05, 1, 1.12)))
    else:
        for k in range(4):
            a = k * math.pi / 4
            p.append(torus("Cage", 0.027, 0.0018, M["bronze"], (0, 0, -0.006), (math.pi / 2, a, 0), seg=28))
        p.append(dc.sphere("Bail", 0.006, (0, 0, 0.022), M["bronze"], segs=8, rings=5))
    return p, {"rot": (0, 0, -18 * DEG), "margin": 0.08}


def ashen_idol():
    p = [dc.box("Plinth", (0.07, 0.07, 0.02), (0, 0, 0.0), M["stone_dark"], bevel=0.004)]
    p.append(dc.lathe("Body", [(0.028, 0.01), (0.027, 0.04), (0.02, 0.075), (0.012, 0.09)], M["ash"], segments=20))
    p.append(dc.sphere("Head", 0.017, (0, 0, 0.1), M["ash"], scale=(1, 1.05, 1.15), segs=16, rings=10))
    p.append(dc.sphere("Hollow", 0.011, (0, -0.012, 0.098), M["dark"], scale=(0.85, 0.5, 1), segs=12, rings=8))
    for sx in (-1, 1):
        p.append(dc.sphere("Eye", 0.0022, (sx * 0.004, -0.0165, 0.1), M["ember"], segs=6, rings=4))
    p.append(dc.tube("Arms", [(-0.022, -0.012, 0.06), (0, -0.026, 0.05), (0.022, -0.012, 0.06)], [0.007, 0.008, 0.007],
                     M["ash"], sides=8))
    p.append(dc.sphere("Ember", 0.007, (0, -0.032, 0.052), M["ember"], segs=10, rings=6))
    for k in range(5):
        p.append(dc.sphere("Fleck", 0.0014, (0.02 * math.cos(k * 1.3), -0.02, 0.03 + k * 0.012), M["ember"], segs=5, rings=3))
    return p, {"rot": (0, 0, -24 * DEG), "margin": 0.08}


def reliquary():
    p = [dc.box("Base", (0.08, 0.055, 0.012), (0, 0, 0.0), M["bronze"], bevel=0.003)]
    p.append(dc.box("Body", (0.07, 0.046, 0.05), (0, 0, 0.031), M["bone"], bevel=0.003))
    p.append(dc.box("Window", (0.036, 0.05, 0.032), (0, 0, 0.032), M["glass"]))
    p.append(dc.sphere("Relic", 0.011, (0, 0, 0.032), M["soul"], segs=12, rings=8))
    for x in (-0.034, 0.034):
        for y in (-0.022, 0.022):
            p.append(dc.box("Post", (0.007, 0.007, 0.062), (x, y, 0.032), M["bronze"], bevel=0.0015))
    roof = [(-0.042, 0.0), (0.042, 0.0), (0.0, 0.03)]
    p.append(xf(slab("Roof", roof, 0.056, M["bronze_dark"], 0.002), (0, 0, 0.058)))
    p.append(xf(slab("Crown", crown_pts(0.012, 0.016, 0.005), 0.004, M["gold"], 0.0008), (0, 0, 0.088)))
    return p, {"rot": (0, 0, -28 * DEG), "margin": 0.08}


def ember_sigil():
    disc = dc.lathe("Disc", [(0.0, 0.004), (0.045, 0.004), (0.05, 0.0), (0.045, -0.004), (0.0, -0.004)], M["bronze"],
                    segments=36)
    p = [xf(disc, rot=(90 * DEG, 0, 0))]
    p.append(torus("Rim", 0.05, 0.0035, M["bronze_dark"], rot=(90 * DEG, 0, 0), seg=36))
    for k in range(12):
        a = k * math.pi / 6
        p.append(xf(dc.box("Ray", (0.004, 0.004, 0.016), (0, 0, 0), M["gold"]), (math.cos(a) * 0.036, -0.005,
                                                                               math.sin(a) * 0.036), (0, -a + math.pi / 2, 0)))
    p.append(xf(slab("Crown", crown_pts(0.02, 0.022, 0.006), 0.004, M["gold"], 0.001), (0, -0.006, 0.005)))
    p.append(dc.sphere("Core", 0.011, (0, -0.006, -0.01), M["ember"], scale=(1, 0.5, 1), segs=14, rings=8))
    return p, {"rot": (0, 0, -26 * DEG), "margin": 0.08}


# ----------------------------------------------------------------------------------------------- currency, materials, flasks
def shard(kind):
    p = []
    if kind == "ascension":
        p.append(crystal("Shard", 0.016, 0.07, 0.03, M["gold_glow"], sides=6, mid=0.02))
        p.append(dc.tube("Band", [(0, 0, -0.004), (0, 0, 0.008)], [0.0175, 0.0175], M["bronze"], sides=6))
        for k in range(3):
            a = k * 2.1
            p.append(crystal("Spark", 0.004, 0.009, 0.004, M["gold_glow"], loc=(0.03 * math.cos(a), -0.01, 0.06 + k * 0.012)))
        return p, {"rot": (0, 10 * DEG, -20 * DEG), "margin": 0.08}
    if kind == "fortune":
        gem = dc.lathe("Gem", [(0.0, 0.012), (0.022, 0.012), (0.034, 0.003), (0.034, -0.002), (0.0, -0.03)],
                       M["gold_glow"], segments=8)
        p.append(flat(xf(gem, rot=(90 * DEG, 0, 0))))
        p.append(torus("Bezel", 0.035, 0.0045, M["bronze"], rot=(90 * DEG, 0, 0), seg=32))
        for k in range(4):
            a = k * math.pi / 2 + math.pi / 4
            p.append(dc.sphere("Prong", 0.005, (0.034 * math.cos(a), -0.004, 0.034 * math.sin(a)), M["bronze"], segs=8,
                               rings=5))
        return p, {"rot": (0, 0, -28 * DEG), "margin": 0.08}
    # renewal
    p.append(flat(dc.sphere("Base", 0.03, (0, 0, -0.01), M["stone_dark"], scale=(1.2, 1.0, 0.55), segs=7, rings=4)))
    for x, h, tilt in ((-0.016, 0.05, -0.35), (0.004, 0.072, 0.05), (0.022, 0.042, 0.4)):
        p.append(crystal("Shard", 0.009, h * 0.35, 0.004, M["verdigris_glow"], sides=6, mid=h * 0.65,
                         loc=(x, 0, 0.002), rot=(0, tilt, 0)))
    return p, {"rot": (0, 0, -24 * DEG), "margin": 0.08}


def material_item(kind):
    p = []
    if kind == "ash_shard":
        o = flat(dc.sphere("Flake", 0.04, (0, 0, 0), M["ash"], scale=(0.8, 0.35, 1.2), segs=7, rings=5))
        dc.displace(o, 0.006, seed=5, freq=30.0)
        p.append(o)
        for k in range(6):
            p.append(dc.sphere("Ember", 0.0035, (0.02 * math.sin(k * 2.1), -0.014, 0.035 * math.cos(k * 1.7)), M["ember"],
                               segs=6, rings=4))
        return p, {"rot": (0, 18 * DEG, -20 * DEG), "margin": 0.1}
    if kind == "rune_dust":
        p.append(dc.sphere("Pouch", 0.04, (0.01, 0.01, 0.035), M["leather"], scale=(1, 0.95, 0.85), segs=18, rings=12))
        p.append(dc.lathe("Neck", [(0.012, 0.062), (0.016, 0.075), (0.028, 0.09)], M["leather"], segments=16))
        p[-1] = xf(p[-1], (0.01, 0.01, 0.0))
        p.append(torus("Tie", 0.015, 0.0035, M["rope"], (0.01, 0.01, 0.068), seg=20))
        pile = dc.sphere("Dust", 0.04, (-0.03, -0.035, 0.0), M["pale_glow"], scale=(1, 0.8, 0.25), segs=18, rings=10)
        dc.displace(pile, 0.003, seed=2, freq=60.0)
        p.append(pile)
        for k in range(8):
            p.append(dc.sphere("Mote", 0.0022, (-0.05 + k * 0.009, -0.05, 0.01 + (k % 3) * 0.008), M["pale_glow"], segs=5,
                               rings=3))
        return p, {"rot": (0, 0, -18 * DEG), "margin": 0.08}
    if kind == "soul_essence":
        prof = [(0.0, 0.0), (0.02, 0.002), (0.024, 0.02), (0.02, 0.045), (0.009, 0.06), (0.009, 0.075), (0.012, 0.08)]
        p.append(dc.lathe("Vial", prof, M["glass"], segments=24))
        p.append(dc.lathe("Liquid", [(0.0, 0.004), (0.018, 0.006), (0.021, 0.02), (0.017, 0.042), (0.0, 0.042)],
                          M["soul"], segments=20))
        p.append(dc.tube("Cork", [(0, 0, 0.072), (0, 0, 0.095)], [0.008, 0.0095], M["cork"], sides=12))
        p.append(dc.lathe("Wax", [(0.013, 0.074), (0.012, 0.084), (0.0, 0.086)], M["wax"], segments=16))
        p.append(dc.tube("Wisp", [(0.0, -0.01, 0.03), (0.006, -0.015, 0.05), (-0.004, -0.01, 0.07)], [0.002, 0.003, 0.001],
                         M["soul"], sides=5))
        return p, {"rot": (0, 8 * DEG, -20 * DEG), "margin": 0.1}
    if kind == "elemental_core":
        for i, m in enumerate(("fire", "cold", "lightning")):
            a = i * 2 * math.pi / 3 + math.pi / 2
            p.append(dc.sphere("Core", 0.013, (math.cos(a) * 0.014, -0.004, math.sin(a) * 0.014), M[m], segs=14, rings=10))
        for rot in ((90 * DEG, 0, 0), (90 * DEG, 0, 60 * DEG), (30 * DEG, 0, 0)):
            p.append(torus("Ring", 0.038, 0.0028, M["bronze"], rot=rot, seg=36))
        p.append(dc.sphere("Pin", 0.005, (0, 0, 0.04), M["bronze"], segs=8, rings=5))
        return p, {"rot": (0, 0, -18 * DEG), "margin": 0.08}
    if kind == "lost_memory":
        scroll = dc.tube("Scroll", [(-0.05, 0, 0), (0.05, 0, 0)], [0.016, 0.016], M["parchment"], sides=16)
        p.append(xf(scroll, rot=(0, 0, 0)))
        for x in (-0.052, 0.052):
            p.append(xf(torus("Curl", 0.011, 0.0055, M["parchment"], rot=(0, 90 * DEG, 0), seg=16, rseg=8), (x, 0, 0)))
        p.append(dc.tube("Sheet", [(0.03, -0.015, -0.005), (0.04, -0.028, -0.03), (0.035, -0.03, -0.055)],
                         [(0.035, 0.0015)] * 3, M["parchment"], sides=4))
        p.append(dc.tube("Ribbon", [(-0.008, -0.017, 0.012), (-0.01, -0.02, -0.02), (-0.004, -0.018, -0.045)],
                         [(0.006, 0.0012)] * 3, M["cloth_crimson"], sides=4))
        seal = dc.lathe("Seal", [(0.0, 0.003), (0.011, 0.003), (0.013, 0.0), (0.011, -0.002), (0.0, -0.002)], M["wax"],
                        segments=16)
        p.append(xf(seal, (-0.006, -0.02, -0.012), (90 * DEG, 0, 0)))
        for k in range(3):
            p.append(dc.tube("Wisp", [(0.0 + k * 0.02 - 0.02, -0.01, 0.015), (0.004 + k * 0.02 - 0.02, -0.012, 0.035),
                                      (-0.006 + k * 0.02 - 0.02, -0.01, 0.055)], [0.0018, 0.0022, 0.0008], M["pale_glow"],
                             sides=5))
        return p, {"rot": (0, -25 * DEG, -22 * DEG), "margin": 0.08}
    # primal_fragment
    o = flat(dc.sphere("Rock", 0.04, (0, 0, 0), M["stone_dark"], scale=(1.0, 0.8, 0.85), segs=8, rings=6))
    dc.displace(o, 0.008, seed=9, freq=25.0)
    p.append(o)
    for a, h in ((0.3, 0.05), (1.6, 0.038), (2.6, 0.045), (4.2, 0.035), (5.3, 0.04)):
        d = Vector((math.cos(a) * 0.7, -0.5, math.sin(a) * 0.8)).normalized()
        q = d.to_track_quat("Z", "Y").to_euler()
        p.append(crystal("Spike", 0.008, h * 0.6, 0.004, M["chaos"], sides=5, loc=tuple(d * 0.026), rot=tuple(q)))
    return p, {"rot": (0, 0, -20 * DEG), "margin": 0.08}


def flask(kind):
    liquid = M["life"] if kind == "life" else M["mana"]
    prof = [(0.0, 0.0), (0.03, 0.004), (0.048, 0.025), (0.052, 0.05), (0.045, 0.078), (0.02, 0.098), (0.016, 0.12),
            (0.016, 0.15), (0.021, 0.156), (0.02, 0.162)]
    p = [dc.lathe("Glass", prof, M["glass"], segments=32)]
    p.append(dc.lathe("Liquid", [(0.0, 0.005), (0.027, 0.008), (0.044, 0.026), (0.048, 0.05), (0.042, 0.075), (0.0, 0.075)],
                      liquid, segments=28))
    p.append(dc.tube("Cork", [(0, 0, 0.148), (0, 0, 0.182)], [0.0145, 0.017], M["cork"], sides=14))
    p.append(dc.tube("Collar", [(0, 0, 0.112), (0, 0, 0.128)], [0.0195, 0.0195], M["bronze"], sides=16))
    p.append(torus("Strap", 0.05, 0.0045, M["leather_dark"], (0, 0, 0.05), seg=32))
    p.append(dc.tube("Cord", [(0.018, -0.006, 0.12), (0.035, -0.02, 0.1), (0.045, -0.03, 0.07)], [0.003, 0.003, 0.003],
                     M["rope"], sides=5))
    tag = slab("Tag", [(-0.008, 0.0), (0.008, 0.0), (0.008, 0.014), (0.0, 0.02), (-0.008, 0.014)], 0.003, M["bronze"],
               0.0008)
    p.append(xf(tag, (0.046, -0.032, 0.05)))
    for k in range(4):
        p.append(dc.sphere("Bubble", 0.0035 - k * 0.0005, (-0.02 + k * 0.012, -0.03, 0.04 + k * 0.008), M["glass"], segs=8,
                           rings=5))
    return p, {"rot": (0, 0, -20 * DEG), "margin": 0.08}


# ----------------------------------------------------------------------------------------------- supports (rune stones)
SUPPORT_MOTIF = {
    "blood_tithe": "blade_drop", "chain_reaction": "chain", "cinder_infusion": "flame", "festering": "drip",
    "focused_bolt": "bolt_line", "forking_path": "fork", "greater_impact": "hammer", "lingering_flame": "flame",
    "nova_conversion": "nova", "opportunist": "eye", "quick_channel": "speed", "reapers_call": "skull",
    "storm_infusion": "bolt", "tidal_infusion": "drop", "twin_echo": "arcs", "volley": "volley",
    "widened_reach": "reach",
    # FP-08 skill variants
    "sundering_wave": "arcs", "grounded_slam": "hammer", "close_eruption": "nova", "frost_infusion": "snow",
    "umbral_infusion": "spiral", "riposte": "blade_drop", "bloodlust": "blade_drop", "last_stand": "chevrons",
    "lasting_resolve": "spiral", "blood_oath": "drip", "afterimage": "speed", "fleet_step": "speed",
    "grave_swarm": "skull", "feral_bond": "chain", "grave_call": "skull", "blood_effigy": "drip",
    "cluster_trap": "crosshair", "volcanic_rift": "flame", "black_flame": "flame", "wandering_rift": "fork",
    "burning_ground": "flame", "sacrificial_flame": "blade_drop", "tectonic_leap": "hammer",
    "rallying_shout": "chevrons", "glacial_tomb": "snow", "missile_storm": "volley", "viper_spread": "volley",
    "spreading_mark": "eye", "marrow_burst": "nova", "phalanx": "chevrons", "storm_of_shafts": "volley",
    "cluster_charge": "crosshair", "widening_circle": "reach", "runic_echo": "arcs", "lingering_miasma": "drip",
    "crimson_tide": "drop",
}


def sigil_image(support_id: str, size: int = 256) -> str:
    import numpy as np
    cv = sdf.Canvas(size)
    cv.ring((0, 0), 0.86, 0.05)
    n = 6 + (sum(map(ord, support_id)) % 3) * 2
    for k in range(n):
        a = math.pi / 2 + k * 2 * math.pi / n
        cv.line(sdf.rot((0, 0.86), a), sdf.rot((0, 0.98), a), 0.04)
    sdf.motif(cv, SUPPORT_MOTIF.get(support_id, "star"), 0.92)
    img = np.repeat(cv.mask[..., None], 3, axis=2)
    path = os.path.join(TMP, f"sigil_{support_id}.png")
    im = bpy.data.images.new(f"sigil_{support_id}", size, size, alpha=False)
    rgba = np.concatenate([img, np.ones_like(img[..., :1])], -1)[::-1]
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)
    return path


def support_stone(support_id: str, family: str, element: str):
    from icon_materials import sigil
    colour = P.FAMILY.get(family, P.FAMILY["amplify"])
    if family == "element":
        colour = P.DAMAGE.get(element, "#7fc8ff") if element else "#7fc8ff"
    mat = sigil(f"I_Sigil_{support_id}", sigil_image(support_id), "#4a4239", "#1d1914", colour, 7.0)
    hexa = [(0.055 * math.cos(math.pi / 2 + k * math.pi / 3), 0.055 * math.sin(math.pi / 2 + k * math.pi / 3)) for k in range(6)]
    pts = [(x, z) for x, z in hexa]
    stone = slab("Stone", pts, 0.022, mat, 0.004, uv_front=True)
    # the front face carries the sigil; inset it slightly so the engraving sits in a frame
    frame = torus("Frame", 0.058, 0.0035, M["bronze_dark"], rot=(90 * DEG, 0, 0), seg=6, rseg=6)
    xf(frame, rot=(0, math.pi / 6, 0))
    return [stone, frame], {"rot": (0, 0, -24 * DEG), "margin": 0.07}


# ----------------------------------------------------------------------------------------------- registry
BESPOKE = {
    "knight_sword": lambda b: sword("knight"), "rusted_blade": lambda b: sword("rusted"),
    "battle_axe": lambda b: battle_axe(), "war_maul": lambda b: war_maul(),
    "quarterstaff": lambda b: staff("quarterstaff"), "ash_staff": lambda b: staff("ash"),
    "storm_staff": lambda b: staff("storm"), "bone_wand": lambda b: wand(), "iron_knuckles": lambda b: knuckles(),
    "shade_dagger": lambda b: dagger("shade"), "nightglass_dirk": lambda b: dagger("nightglass"),
    "resonant_rod": lambda b: rod(),
    "hunting_bow": lambda b: bow("hunting"), "recurve_bow": lambda b: bow("recurve"),
    "crude_crossbow": lambda b: crossbow("crude"), "iron_crossbow": lambda b: crossbow("iron"),
    "kite_shield": lambda b: kite_shield(), "round_shield": lambda b: round_shield(),
    "skull_focus": lambda b: skull_focus(), "unique_bone_pact": lambda b: bone_pact(),
    "iron_cap": lambda b: iron_cap(), "plate_helm": lambda b: great_helm(), "leather_hood": lambda b: hood(),
    "unique_hollow_crown": lambda b: hollow_crown(),
    "unique_tidebound_diadem": lambda b: tide_diadem(), "unique_undertow": lambda b: undertow_staff(),
    "unique_vaultwarden_bulwark": lambda b: coral_bulwark(),
    "unique_crown_devoured_sun": lambda b: sun_crown(), "unique_dawnbreaker": lambda b: dawnbreaker(),
    "unique_tyrant_anvil": lambda b: tyrant_anvil(),
    "unique_unwritten_name": lambda b: unwritten_locket(), "unique_last_page": lambda b: last_page(),
    "unique_dukes_reflection": lambda b: dukes_reflection(),
    "unique_architects_plumb": lambda b: architects_plumb(), "unique_meridian": lambda b: meridian_staff(),
    "unique_bound_orbit": lambda b: bound_orbit_ring(),
    "plate_cuirass": lambda b: body_armour("plate"), "chain_vest": lambda b: body_armour("chain"),
    "leather_jerkin": lambda b: body_armour("leather"), "silk_robe": lambda b: body_armour("robe"),
    "iron_gauntlets": lambda b: glove(True), "leather_gloves": lambda b: glove(False),
    "iron_greaves": lambda b: boot("iron"), "leather_boots": lambda b: boot("leather"),
    "unique_mistwalker": lambda b: boot("mist"), "leather_belt": lambda b: belt(),
    "gold_ring": lambda b: ring("gold"), "iron_ring": lambda b: ring("iron"), "bone_amulet": lambda b: amulet("bone"),
    "unique_ember_heart": lambda b: amulet("ember"), "unique_last_king_heart": lambda b: amulet("king"),
    "ashen_idol": lambda b: ashen_idol(), "bone_reliquary": lambda b: reliquary(), "ember_sigil": lambda b: ember_sigil(),
    "shard_ascension": lambda b: shard("ascension"), "shard_fortune": lambda b: shard("fortune"),
    "shard_renewal": lambda b: shard("renewal"),
    "ash_shard": lambda b: material_item("ash_shard"), "rune_dust": lambda b: material_item("rune_dust"),
    "soul_essence": lambda b: material_item("soul_essence"), "elemental_core": lambda b: material_item("elemental_core"),
    "lost_memory": lambda b: material_item("lost_memory"), "primal_fragment": lambda b: material_item("primal_fragment"),
    "life_flask": lambda b: flask("life"), "mana_flask": lambda b: flask("mana"),
}

BY_CLASS = {
    "weapon_1h": lambda b: sword("knight"), "weapon_2h": lambda b: battle_axe(), "staff": lambda b: staff("ash"),
    "wand": lambda b: wand(), "claw": lambda b: knuckles(), "dagger": lambda b: dagger("shade"), "bow": lambda b: bow("hunting"),
    "crossbow": lambda b: crossbow("crude"), "shield": lambda b: round_shield(), "focus": lambda b: skull_focus(),
    "quiver": lambda b: belt(), "helmet": lambda b: iron_cap(), "body": lambda b: body_armour("leather"),
    "gloves": lambda b: glove(False), "boots": lambda b: boot("leather"), "belt": lambda b: belt(),
    "ring": lambda b: ring("iron"), "amulet": lambda b: amulet("bone"), "artifact": lambda b: ember_sigil(),
    "currency": lambda b: shard("ascension"), "material": lambda b: material_item("ash_shard"),
    "potion": lambda b: flask("life"),
}


def build(base: dict):
    """base: parsed ItemBase fields (base_id, item_class, tags, support data). Returns (objects, pose)."""
    bid = base["base_id"]
    if bid in BESPOKE:
        return BESPOKE[bid](base)
    if base.get("item_class") == "support" or bid.startswith("support_"):
        sid = bid[len("support_"):]
        return support_stone(sid, base.get("family", "amplify"), base.get("element", ""))
    fn = BY_CLASS.get(base.get("item_class", ""))
    if fn is None:
        return material_item("ash_shard")
    return fn(base)
