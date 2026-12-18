"""Sunken Crown region kit (FP-10b) -> assets/environment/ENV_Sunk_<Piece>.glb (static, pivot on the ground).

Region III, the Sunken Crown (documentation/gameplay/REGION_SUNKEN_CROWN.md §8.1): the drowned capital of
the tide-mages, raised from the sea floor. Coral-crusted ashlar, verdigris bronze, kelp, shells and the
turquoise rune-light of the old mages.

    Sunk    columns (standing, broken, fallen), a broken arch, walls (whole and ruined), floor slab,
            stairs, the mage-king statue and its fallen head, a rune obelisk, a cold brazier, the pearl
            altar, the sluice wheel (the current's switch), the treasure-vault door, a heap of treasure,
            a wrecked boat, kelp, coral (branching and fan), shells and a barnacle rock

It reuses the Ashmark kit's helpers, conventions and shared material library (build_ashmark_kit.py,
KIT_REFERENCE.md): metres, pivot on the ground at the piece centre, the front faces -Y in Blender (+Z in
Godot). New materials are "AM_*" library materials too, so the kit post-import script swaps them for the
library .tres. Nothing here is copied from another game: the shapes, the wave-crown emblem and the
materials are the project's own. Run:
    .tools/bvenv/bin/python blender/environment/build_sunken_kit.py [name-prefix ...]
then import and bake (KIT_REFERENCE.md §1).
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402,F401
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import build_ashmark_kit as ak  # noqa: E402  (also installs the one-segment kit bevel on dc.box)
import da_core as dc  # noqa: E402

M = dc.material
rock, rock_slab, move, export, arch_blocks = ak.rock, ak.rock_slab, ak.move, ak.export, ak.arch_blocks
PIECES: dict = {}


def piece(name):
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def sc_mats():
    """The Sunken Crown materials (added to the shared library). Large surfaces 512 px, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        sunk_stone=M("AM_SunkStone", (0.14, 0.165, 0.16), "ashlar", roughness=0.8, seed=701),
        sunk_slab=M("AM_SunkSlab", (0.12, 0.145, 0.14), "stone", roughness=0.75, seed=702),
        sunk_rock=M("AM_SunkRock", (0.12, 0.14, 0.14), "rock", roughness=0.9, seed=703),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        marble=M("AM_SunkMarble", (0.25, 0.27, 0.25), "plaster", roughness=0.55, seed=704),
        coral=M("AM_CoralRed", (0.38, 0.1, 0.07), "skin", roughness=0.7, seed=705),
        coral_pale=M("AM_CoralBone", (0.42, 0.38, 0.32), "bone", roughness=0.75, seed=706),
        kelp=M("AM_Kelp", (0.06, 0.08, 0.025), "fur", roughness=0.6, seed=707),
        barnacle=M("AM_Barnacle", (0.3, 0.29, 0.26), "rock", roughness=0.95, seed=708),
        verdigris=M("AM_Verdigris", (0.12, 0.26, 0.21), "metal", metallic=0.6, roughness=0.6, seed=709),
        shell=M("AM_Shell", (0.45, 0.33, 0.3), "bone", roughness=0.4, seed=710),
        wet_wood=M("AM_SunkWood", (0.07, 0.06, 0.05), "wood", roughness=0.7, seed=711),
        pearl=M("AM_Pearl", (0.55, 0.58, 0.6), "plain", roughness=0.15, emission=(0.35, 0.55, 0.6),
                emission_strength=1.2, textured=False),
        rune=M("AM_RuneTide", (0.15, 0.6, 0.6), "plain", roughness=0.3, emission=(0.2, 0.95, 0.9),
               emission_strength=5.0, textured=False),
    )


# ============================================================================= helpers
def crust(name, mm, objs_bounds, count, seed, z0=0.0, z1=2.0, r=0.6, pale=0.4, on_y=None):
    """Coral and barnacle growths scattered on a column-like body of radius r between z0 and z1."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(count):
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(z0, z1)
        x, y = math.cos(a) * r, math.sin(a) * r
        if on_y is not None:
            x, y = rng.uniform(-objs_bounds, objs_bounds), on_y
        m = mm["coral_pale"] if rng.random() < pale else mm["barnacle"]
        s = dc.sphere(name, rng.uniform(0.09, 0.2), (x, y, z), m, scale=(1.0, 1.0, 0.6), segs=6, rings=4)
        parts.append(s)
    return parts


def coral_branch(name, m, base, seed, height=1.0, branches=5, r=0.06):
    """A branching coral: a few forking tubes from `base`."""
    rng = np.random.default_rng(seed)
    parts = []
    base = Vector(base)
    for k in range(branches):
        a = k * 2 * math.pi / branches + rng.normal(0, 0.3)
        lean = rng.uniform(0.15, 0.45)
        h = height * rng.uniform(0.6, 1.0)
        mid = base + Vector((math.cos(a) * lean * h * 0.5, math.sin(a) * lean * h * 0.5, h * 0.5))
        top = base + Vector((math.cos(a) * lean * h, math.sin(a) * lean * h, h))
        parts.append(dc.tube(name, [base, mid, top], [r, r * 0.8, r * 0.35], m, sides=5))
        if rng.random() < 0.7:
            b = a + rng.choice([-0.8, 0.8])
            tip = mid + Vector((math.cos(b) * h * 0.3, math.sin(b) * h * 0.3, h * 0.35))
            parts.append(dc.tube(name, [mid, tip], [r * 0.6, r * 0.25], m, sides=5))
    for p in parts:
        dc.box_uv(p, 1.5)
    return parts


def kelp_strand(name, m, base, seed, height=3.0, width=0.16):
    """A flat, wavering kelp ribbon (a thin tube with an elliptic profile)."""
    rng = np.random.default_rng(seed)
    base = Vector(base)
    pts, radii = [], []
    n = 7
    for i in range(n):
        t = i / (n - 1)
        pts.append(base + Vector((math.sin(t * 5 + seed) * 0.25 * t, math.cos(t * 4 + seed) * 0.2 * t, t * height)))
        w = width * (1.0 - 0.6 * t) * rng.uniform(0.85, 1.15)
        radii.append((w, w * 0.18))
    o = dc.tube(name, pts, radii, m, sides=6)
    dc.box_uv(o, 1.0)
    return o


def drum_column(name, mm, height, r, seed, flutes=10, broken_top=False):
    """A fluted column of stacked drums, base and capital; crusted with coral and barnacles."""
    rng = np.random.default_rng(seed)
    parts = []
    prof = [(r * 1.45, 0.0), (r * 1.45, 0.32), (r * 1.2, 0.42), (r * 1.08, 0.55)]
    parts.append(dc.lathe(name + "Base", prof, mm["sunk_stone"], segments=flutes * 2, cap_top=True))
    shaft_top = height - (0.0 if broken_top else 0.7)
    drums = max(2, int((shaft_top - 0.55) / 1.3))
    z = 0.55
    dh = (shaft_top - 0.55) / drums
    for k in range(drums):
        tilt = rng.normal(0, 0.02)
        shift = (rng.normal(0, 0.03), rng.normal(0, 0.03), 0)
        prof = [(r * 1.0, 0.0), (r * 0.98, dh * 0.5), (r * 0.96, dh - 0.03)]
        d = dc.lathe(name + "Drum", prof, mm["sunk_stone"], segments=flutes * 2, center=(0, 0, 0), cap_top=True)
        for i, v in enumerate(d.data.vertices):  # flutes: every other vertex pushed in
            if i % 2 == 0:
                v.co.x *= 0.9
                v.co.y *= 0.9
        d.data.transform(Matrix.Translation((shift[0], shift[1], z)) @ Matrix.Rotation(tilt, 4, "X"))
        parts.append(d)
        z += dh
    if broken_top:
        cap = rock("SColBreak", mm["sunk_stone"], r * 1.1, seed + 3, squash=0.5)
        cap.data.transform(Matrix.Translation((0, 0, shaft_top - 0.15)))
        parts.append(cap)
    else:
        prof = [(r * 0.98, 0.0), (r * 1.25, 0.3), (r * 1.55, 0.5), (r * 1.55, 0.7)]
        cap = dc.lathe(name + "Cap", prof, mm["sunk_stone"], segments=flutes * 2, center=(0, 0, shaft_top), cap_top=True)
        parts.append(cap)
        # the wave-crown emblem: three verdigris crests on the capital
        for k in range(3):
            a = -math.pi / 2 + (k - 1) * 0.5
            parts.append(dc.cone("SColCrest", 0.12, 0.0, 0.35, (math.cos(a) * r * 1.5, math.sin(a) * r * 1.5, shaft_top + 0.85),
                                 mm["verdigris"], segs=5))
    parts += crust(name + "Crust", mm, 0, 14, seed + 11, 0.3, min(shaft_top, height) * 0.7, r * 1.02)
    parts += coral_branch(name + "Coral", mm["coral"], (r * 0.9, -r * 0.5, 0.45), seed + 21, 0.7, 4, 0.05)
    return parts


# ============================================================================= columns and arches
@piece("Sunk_Column")
def sunk_column(mm):
    """A drowned fluted column, 6.4 m high, 1.3 m across the shaft (2 m at the base)."""
    parts = drum_column("SCol", mm, 6.4, 0.62, 1001)
    parts.append(kelp_strand("SColKelp", mm["kelp"], (0.55, 0.45, 0.4), 1004, 2.8))
    return parts


@piece("Sunk_Column_Broken")
def sunk_column_broken(mm):
    """A column snapped at 2.8 m, a fallen drum beside it."""
    parts = drum_column("SColB", mm, 2.8, 0.62, 1011, broken_top=True)
    d = dc.lathe("SColBDrum", [(0.62, 0.0), (0.6, 0.6), (0.58, 1.2)], mm["sunk_stone"], segments=20, cap_top=True)
    d.data.transform(Matrix.Translation((1.6, -0.4, 0.6)) @ Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -0.6)))
    parts.append(d)
    parts += coral_branch("SColBCoral", mm["coral"], (1.5, -0.9, 0.1), 1014, 0.6, 3, 0.05)
    return parts


@piece("Sunk_Column_Fallen")
def sunk_column_fallen(mm):
    """A whole column lying in four drums along X, 6 m long, 1.3 m high."""
    rng = np.random.default_rng(1021)
    parts = []
    x = -3.0
    for k in range(4):
        ln = rng.uniform(1.25, 1.5)
        d = dc.lathe("SColF", [(0.62, 0.0), (0.6, ln * 0.5), (0.58, ln)], mm["sunk_stone"], segments=20, cap_top=True)
        d.data.transform(Matrix.Translation((x, rng.normal(0, 0.12), 0.6)) @ Matrix.Rotation(math.pi / 2 + rng.normal(0, 0.05), 4, "Y")
                         @ Matrix.Rotation(rng.normal(0, 0.15), 4, "X"))
        parts.append(d)
        x += ln + 0.08
    parts += crust("SColFCrust", mm, 2.8, 12, 1022, 1.0, 1.25, on_y=-0.45)
    parts.append(kelp_strand("SColFKelp", mm["kelp"], (-1.0, 0.7, 0.0), 1023, 1.8))
    return parts


@piece("Sunk_Arch")
def sunk_arch(mm):
    """A broken processional arch: two piers and a voussoir arc, 6 m clear span, 7.4 m high, 1.4 m deep.
    The east third of the arc has fallen; its blocks lie at the foot."""
    parts = []
    for x in (-3.9, 3.9):
        parts.append(dc.box("SArchPier", (1.6, 1.4, 4.2), (x, 0, 2.1), mm["sunk_stone"]))
        parts.append(dc.box("SArchPlinth", (1.9, 1.7, 0.5), (x, 0, 0.25), mm["sunk_stone"]))
        parts.append(dc.box("SArchImpost", (1.9, 1.6, 0.3), (x, 0, 4.35), mm["sunk_stone"]))
    blocks = arch_blocks("SArchV", mm["sunk_stone"], 3.1, 4.4, 1.4, 4.5, n=13, seed=1031)
    # the arc stands in the X/Z plane (block 0 springs from the east pier); the first three have fallen
    keep = blocks[3:]
    for b in blocks[:3]:
        bpy.data.objects.remove(b)
    for b in keep:
        dc.box_uv(b, 0.8)
    parts += keep
    rng = np.random.default_rng(1032)
    for k in range(3):
        r = dc.box("SArchFallen", (1.0, 1.3, 0.8), (2.0 + k * 0.9, rng.uniform(-1.6, -0.9), 0.4), mm["sunk_stone"],
                   rot=(0, 0, rng.uniform(-0.6, 0.6)))
        parts.append(r)
    parts += crust("SArchCrust", mm, 0, 10, 1033, 0.6, 3.8, 0.85)
    parts += coral_branch("SArchCoral", mm["coral"], (-3.2, -0.75, 4.5), 1034, 0.7, 4, 0.05)
    parts.append(kelp_strand("SArchKelp", mm["kelp"], (-4.6, -0.6, 0.4), 1035, 3.2))
    parts.append(kelp_strand("SArchKelp", mm["kelp"], (4.6, 0.5, 0.4), 1036, 2.6))
    return parts


# ============================================================================= walls, floors, stairs
@piece("Sunk_Wall")
def sunk_wall(mm):
    """A palace wall, 6 m long, 4.5 m high, 1.2 m deep: ashlar with a rune frieze and coral crust."""
    parts = [dc.box("SWall", (6.0, 1.2, 4.5), (0, 0, 2.25), mm["sunk_stone"])]
    dc.box_uv(parts[0], 0.5)
    parts.append(dc.box("SWallPlinth", (6.2, 1.4, 0.45), (0, 0, 0.22), mm["sunk_stone"]))
    parts.append(dc.box("SWallCornice", (6.2, 1.4, 0.3), (0, 0, 4.55), mm["sunk_stone"]))
    for k in range(5):  # rune frieze: glowing glyph slots
        x = -2.4 + k * 1.2
        parts.append(dc.box("SWallRune", (0.5, 0.06, 0.16), (x, -0.62, 3.6), mm["rune"]))
    parts += crust("SWallCrust", mm, 2.8, 22, 1041, 0.2, 2.6, on_y=-0.62)
    parts += coral_branch("SWallCoral", mm["coral"], (-2.2, -0.75, 0.45), 1042, 0.9, 4, 0.06)
    parts += coral_branch("SWallCoral", mm["coral"], (1.9, -0.75, 0.45), 1043, 0.7, 3, 0.05)
    parts.append(kelp_strand("SWallKelp", mm["kelp"], (0.6, -0.8, 0.0), 1044, 3.4))
    return parts


@piece("Sunk_Wall_Ruin")
def sunk_wall_ruin(mm):
    """A broken wall 6 m long: a 3.4 m stub on the west, a 1.6 m stump on the east, rubble between
    (walkable gap 1.8 m wide)."""
    rng = np.random.default_rng(1051)
    parts = [dc.box("SWallR", (2.4, 1.2, 3.4), (-1.8, 0, 1.7), mm["sunk_stone"]),
             dc.box("SWallR", (1.8, 1.2, 1.6), (2.1, 0, 0.8), mm["sunk_stone"])]
    for k in range(6):
        r = rock("SWallRRubble", mm["sunk_stone"], rng.uniform(0.25, 0.45), 1052 + k, 0.7)
        r.data.transform(Matrix.Translation((rng.uniform(-0.6, 1.0), rng.uniform(-1.4, -0.6), 0)))
        parts.append(r)
    parts += crust("SWallRCrust", mm, 2.5, 12, 1060, 0.2, 1.4, on_y=-0.62)
    parts += coral_branch("SWallRCoral", mm["coral_pale"], (2.6, -0.7, 1.6), 1061, 0.5, 3, 0.04)
    return parts


@piece("Sunk_Floor_Slab")
def sunk_floor_slab(mm):
    """A 4 × 4 m patch of water-stained floor: 2 × 2 slabs, slightly tilted, one cracked; walkable."""
    rng = np.random.default_rng(1071)
    parts = []
    for ix in range(2):
        for iy in range(2):
            h = 0.12 + rng.uniform(0.0, 0.06)
            s = dc.box("SSlab", (1.95, 1.95, h), (-1.0 + ix * 2.0, -1.0 + iy * 2.0, h / 2), mm["sunk_slab"],
                       rot=(rng.normal(0, 0.012), rng.normal(0, 0.012), rng.normal(0, 0.015)))
            dc.box_uv(s, 0.5)
            parts.append(s)
    parts.append(dc.box("SSlabInlay", (0.2, 3.6, 0.02), (0, 0, 0.17), mm["verdigris"]))
    parts += crust("SSlabCrust", mm, 1.8, 6, 1072, 0.16, 0.18, on_y=1.7)
    return parts


@piece("Sunk_Stairs")
def sunk_stairs(mm):
    """Five broad steps, 4 m wide, rising 1.5 m over 3 m to the north (+Y in Blender, −Z in Godot)."""
    parts = []
    for k in range(5):
        s = dc.box("SStep", (4.0, 3.0 - k * 0.6, 0.3), (0, (k * 0.6) / 2, 0.15 + k * 0.3), mm["sunk_slab"])
        dc.box_uv(s, 0.6)
        parts.append(s)
    for x in (-2.15, 2.15):
        parts.append(dc.box("SStepCheek", (0.3, 3.0, 1.7), (x, 0, 0.85), mm["sunk_stone"]))
    parts += crust("SStepCrust", mm, 1.8, 8, 1081, 0.3, 0.4, on_y=-1.45)
    return parts


# ============================================================================= statues and mage relics
@piece("Sunk_Statue_King")
def sunk_statue_king(mm):
    """A mage-king of the drowned empire on a plinth, 6.2 m high: robed, crowned with waves, both hands
    raised to hold up a (lost) orb; rune-lit eyes."""
    parts = [dc.box("SKingPlinth", (2.4, 2.4, 1.2), (0, 0, 0.6), mm["sunk_stone"]),
             dc.box("SKingPlinthTop", (2.1, 2.1, 0.2), (0, 0, 1.3), mm["sunk_stone"])]
    robe = dc.lathe("SKingRobe", [(0.85, 0.0), (0.8, 0.8), (0.62, 1.9), (0.5, 2.7), (0.38, 3.2)], mm["marble"],
                    segments=16, center=(0, 0, 1.4), cap_top=True)
    dc.displace(robe, 0.03, 1091, 4.0)
    parts.append(robe)
    parts.append(dc.sphere("SKingHead", 0.34, (0, 0, 4.95), mm["marble"], scale=(0.9, 0.95, 1.1), segs=12, rings=8))
    parts.append(dc.box("SKingBeard", (0.34, 0.2, 0.5), (0, -0.25, 4.6), mm["marble"]))
    for k in range(5):  # wave crown
        a = -math.pi / 2 + (k - 2) * 0.45
        parts.append(dc.cone("SKingCrown", 0.09, 0.0, 0.45, (math.cos(a) * 0.3, math.sin(a) * 0.3, 5.4), mm["verdigris"], segs=5))
    parts.append(dc.lathe("SKingCircle", [(0.33, 0.0), (0.35, 0.12)], mm["verdigris"], segments=12, center=(0, 0, 5.18)))
    for x in (-0.13, 0.13):
        parts.append(dc.box("SKingEye", (0.09, 0.04, 0.035), (x, -0.31, 5.0), mm["rune"]))
    for s in (-1, 1):  # raised arms
        sh = Vector((s * 0.45, 0, 4.4))
        el = Vector((s * 0.85, -0.15, 4.9))
        ha = Vector((s * 0.55, -0.35, 5.7))
        parts.append(dc.tube("SKingArm", [sh, el, ha], [0.17, 0.14, 0.11], mm["marble"], sides=8))
        parts.append(dc.sphere("SKingHand", 0.13, tuple(ha + Vector((0, 0, 0.08))), mm["marble"], segs=8, rings=6))
        parts.append(dc.tube("SKingSleeve", [sh + Vector((0, 0, -0.2)), el + Vector((0, 0, -0.35)), el + Vector((s * 0.1, 0, -1.1))],
                             [0.22, 0.25, 0.12], mm["marble"], sides=8))
    parts.append(dc.box("SKingStole", (0.3, 0.05, 2.0), (0, -0.62, 2.6), mm["verdigris"], rot=(0.18, 0, 0)))
    parts += crust("SKingCrust", mm, 0, 16, 1092, 1.5, 3.5, 0.72)
    parts += crust("SKingCrustP", mm, 1.1, 10, 1093, 0.1, 1.1, on_y=-1.22)
    parts += coral_branch("SKingCoral", mm["coral"], (0.9, -1.0, 1.4), 1094, 0.6, 4, 0.045)
    parts.append(kelp_strand("SKingKelp", mm["kelp"], (-1.0, -1.25, 0.0), 1095, 2.6))
    return parts


@piece("Sunk_Statue_Fallen")
def sunk_statue_fallen(mm):
    """The toppled head of a colossal mage-king, 2.6 m tall as it lies, its crown half buried."""
    head = dc.sphere("SFallHead", 1.3, (0, 0, 1.05), mm["marble"], scale=(1.0, 0.9, 1.05), segs=16, rings=10)
    dc.displace(head, 0.05, 1101, 2.0)
    for v in head.data.vertices:
        v.co.z = max(v.co.z, 0.0)
    head.data.transform(Matrix.Translation((0, 0, 0)) @ Matrix.Rotation(0.5, 4, "Y"))
    parts = [head]
    for k in range(6):  # the crown, tipped over
        a = k * 0.42 - 1.0
        parts.append(dc.cone("SFallCrown", 0.25, 0.0, 1.1, (1.3 + math.cos(a) * 0.2, math.sin(a) * 1.0, 0.5 + math.cos(a) * 0.4),
                             mm["verdigris"], segs=5, rot=(0, math.pi / 2 - 0.3, 0)))
    for x in (-0.38, 0.38):
        parts.append(dc.box("SFallEye", (0.3, 0.06, 0.1), (x * 0.9, -1.15, 1.25 + x * 0.3), mm["rune"], rot=(0, 0.5, 0)))
    parts += crust("SFallCrust", mm, 0, 14, 1102, 0.2, 1.8, 1.1)
    parts += coral_branch("SFallCoral", mm["coral"], (-0.6, 0.9, 1.6), 1103, 0.8, 5, 0.05)
    return parts


@piece("Sunk_Obelisk")
def sunk_obelisk(mm):
    """A rune obelisk of the tide-mages, 4.6 m high, glyph columns glowing turquoise."""
    parts = [dc.box("SObBase", (1.5, 1.5, 0.5), (0, 0, 0.25), mm["sunk_stone"])]
    shaft = dc.lathe("SObShaft", [(0.62, 0.0), (0.42, 3.6), (0.0, 4.15)], mm["sunk_stone"], segments=4, center=(0, 0, 0.5))
    shaft.data.transform(Matrix.Rotation(math.pi / 4, 4, "Z"))
    dc.box_uv(shaft, 0.8)
    parts.append(shaft)
    for k in range(6):
        z = 1.0 + k * 0.48
        w = 0.36 - k * 0.03
        face = (0.62 - 0.2 * (z - 0.5) / 3.6) * math.cos(math.pi / 4)  # half-width of the square shaft at z
        parts.append(dc.box("SObRune", (w, 0.05, 0.16), (0, -face - 0.01, z), mm["rune"]))
    parts += crust("SObCrust", mm, 0.7, 8, 1111, 0.55, 0.65, on_y=-0.74)
    return parts


@piece("Sunk_Brazier")
def sunk_brazier(mm):
    """A verdigris tripod brazier, 1.6 m, holding a cold turquoise flame (put a TIDE light near it)."""
    parts = []
    for k in range(3):
        a = k * 2 * math.pi / 3
        parts.append(dc.tube("SBrazLeg", [(math.cos(a) * 0.5, math.sin(a) * 0.5, 0), (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.8),
                                          (math.cos(a) * 0.38, math.sin(a) * 0.38, 1.25)], [0.05, 0.04, 0.04], mm["verdigris"], sides=6))
    bowl = dc.lathe("SBrazBowl", [(0.1, 1.15), (0.42, 1.25), (0.55, 1.45), (0.5, 1.5)], mm["verdigris"], segments=14)
    parts.append(bowl)
    flame = dc.cone("SBrazFlame", 0.36, 0.0, 0.6, (0, 0, 1.75), mm["rune"], segs=8)
    dc.displace(flame, 0.04, 1121, 5.0)
    parts.append(flame)
    return parts


@piece("Sunk_Pearl_Altar")
def sunk_pearl_altar(mm):
    """The drowned shrine: a shell-shaped basin on a stepped base holding a great glowing pearl, 2.1 m."""
    parts = [dc.box("SAltarStep", (2.6, 2.0, 0.3), (0, 0, 0.15), mm["sunk_stone"]),
             dc.box("SAltarStep", (2.0, 1.5, 0.3), (0, 0, 0.45), mm["sunk_stone"]),
             dc.lathe("SAltarStem", [(0.4, 0.6), (0.28, 0.9), (0.28, 1.2), (0.45, 1.35)], mm["marble"], segments=12)]
    for k in range(9):  # scallop shell basin: ribs fanned upward
        a = math.pi * (k + 0.5) / 9
        parts.append(dc.box("SAltarRib", (0.18, 0.9, 0.08), (math.cos(a) * 0.45, 0.05, 1.42 + math.sin(a) * 0.4), mm["shell"],
                            rot=(0.9, 0, a - math.pi / 2)))
    parts.append(dc.box("SAltarShellBack", (1.1, 0.12, 0.85), (0, 0.32, 1.75), mm["shell"]))
    parts.append(dc.sphere("SAltarPearl", 0.32, (0, -0.05, 1.75), mm["pearl"], segs=16, rings=10))
    parts += crust("SAltarCrust", mm, 1.2, 8, 1131, 0.1, 0.5, on_y=-1.02)
    return parts


@piece("Sunk_Sluice")
def sunk_sluice(mm):
    """The sluice wheel that closes a current (the switch model, "Close the sluice"): a verdigris gear
    wheel 1.6 m across on a stone housing, 2.4 m high."""
    parts = [dc.box("SSluiceHouse", (1.2, 1.0, 1.4), (0, 0.2, 0.7), mm["sunk_stone"])]
    wheel = dc.lathe("SSluiceWheel", [(0.62, -0.06), (0.8, -0.06), (0.8, 0.06), (0.62, 0.06)], mm["verdigris"], segments=20)
    wheel.data.transform(Matrix.Translation((0, -0.42, 1.7)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts.append(wheel)
    for k in range(10):  # teeth and spokes
        a = k * 2 * math.pi / 10
        parts.append(dc.box("SSluiceTooth", (0.14, 0.14, 0.16), (math.cos(a) * 0.86, -0.42, 1.7 + math.sin(a) * 0.86), mm["verdigris"],
                            rot=(0, -a, 0)))
        if k % 2 == 0:
            parts.append(dc.box("SSluiceSpoke", (0.65, 0.08, 0.08), (math.cos(a) * 0.32, -0.42, 1.7 + math.sin(a) * 0.32), mm["verdigris"],
                                rot=(0, -a, 0)))
    parts.append(dc.tube("SSluiceAxle", [(0, -0.5, 1.7), (0, 0.2, 1.7)], [0.1, 0.1], mm["verdigris"], sides=8))
    parts.append(dc.box("SSluiceRune", (0.5, 0.05, 0.12), (0, -0.32, 1.05), mm["rune"]))
    parts += crust("SSluiceCrust", mm, 0.55, 6, 1141, 0.1, 0.9, on_y=-0.32)
    return parts


# ============================================================================= the treasure vault
@piece("Sunk_Vault_Door")
def sunk_vault_door(mm):
    """The treasure-vault door (door model): a round verdigris door 3.6 m across with a rune lock, set in
    a stone frame 7.2 m wide and 5.4 m high, 1.6 m deep. The door blocks a 3.6 m opening."""
    parts = []
    for x in (-2.7, 2.7):
        parts.append(dc.box("SVaultPier", (1.8, 1.6, 5.4), (x, 0, 2.7), mm["sunk_stone"]))
    parts.append(dc.box("SVaultLintel", (7.2, 1.6, 1.0), (0, 0, 4.9), mm["sunk_stone"]))
    door = dc.lathe("SVaultDoor", [(0.0, -0.25), (1.75, -0.25), (1.8, -0.1), (1.8, 0.1), (1.75, 0.25), (0.0, 0.25)], mm["verdigris"],
                    segments=28)
    door.data.transform(Matrix.Translation((0, -0.2, 2.2)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts.append(door)
    for k in range(8):  # bolts round the rim and rune spokes to the lock
        a = k * 2 * math.pi / 8 + math.pi / 8
        parts.append(dc.sphere("SVaultBolt", 0.1, (math.cos(a) * 1.5, -0.47, 2.2 + math.sin(a) * 1.5), mm["verdigris"], segs=6, rings=4))
        parts.append(dc.box("SVaultSpoke", (1.0, 0.04, 0.06), (math.cos(a) * 0.8, -0.47, 2.2 + math.sin(a) * 0.8), mm["rune"],
                            rot=(0, -a, 0)))
    parts.append(dc.lathe("SVaultLock", [(0.0, 0.0), (0.42, 0.0), (0.42, 0.18), (0.0, 0.2)], mm["sunk_stone"], segments=16,
                          center=(0, 0, 0)))
    parts[-1].data.transform(Matrix.Translation((0, -0.45, 2.2)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    parts.append(dc.sphere("SVaultPearl", 0.18, (0, -0.68, 2.2), mm["pearl"], segs=10, rings=6))
    for k in range(5):  # wave crown over the door
        a = -math.pi / 2 + (k - 2) * 0.35
        parts.append(dc.cone("SVaultCrown", 0.16, 0.0, 0.6, (math.cos(a + math.pi / 2) * 1.0, -0.82, 4.7 + 0.25 - abs(k - 2) * 0.1),
                             mm["verdigris"], segs=5))
    parts += crust("SVaultCrust", mm, 3.4, 18, 1151, 0.2, 4.0, on_y=-0.82)
    parts += coral_branch("SVaultCoral", mm["coral"], (-3.3, -0.9, 0.0), 1152, 1.0, 5, 0.06)
    return parts


@piece("Sunk_Treasure")
def sunk_treasure(mm):
    """A spilled heap of the empire's treasure: coins, a tipped chest, pearls, a goblet; 2.4 m across."""
    rng = np.random.default_rng(1161)
    heap = dc.sphere("STreasHeap", 1.0, (0, 0, 0.0), mm["gold"], scale=(1.2, 1.0, 0.32), segs=14, rings=8)
    dc.displace(heap, 0.06, 1162, 6.0)
    for v in heap.data.vertices:
        v.co.z = max(v.co.z, 0.0)
    parts = [heap]
    parts.append(dc.box("STreasChest", (0.9, 0.6, 0.55), (0.7, 0.3, 0.35), mm["wet_wood"], rot=(0, 0.25, 0.4)))
    parts.append(dc.box("STreasChestBand", (0.95, 0.65, 0.08), (0.7, 0.3, 0.35), mm["verdigris"], rot=(0, 0.25, 0.4)))
    for k in range(7):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.3, 1.1)
        parts.append(dc.sphere("STreasPearl", rng.uniform(0.05, 0.09), (math.cos(a) * r, math.sin(a) * r, 0.25 * (1.1 - r) + 0.05),
                               mm["pearl"], segs=6, rings=4))
    parts.append(dc.lathe("STreasGoblet", [(0.12, 0.0), (0.03, 0.05), (0.03, 0.22), (0.13, 0.3), (0.15, 0.42)], mm["gold"],
                          segments=10, center=(-0.6, -0.4, 0.28)))
    return parts


@piece("Sunk_Boat_Wreck")
def sunk_boat_wreck(mm):
    """Half a wrecked mage-barge on its side, 7 m long, 2.6 m high: ribs, planks and a broken mast."""
    rng = np.random.default_rng(1171)
    parts = []
    for k in range(8):  # ribs
        x = -3.2 + k * 0.9
        h = 1.0 + 0.7 * math.sin(math.pi * (k + 0.5) / 8)
        parts.append(dc.tube("SWreckRib", [(x, 0.9, 0.0), (x, 1.3, h * 0.7), (x, 0.8, h * 1.45)], [0.09, 0.08, 0.06], mm["wet_wood"], sides=6))
    for k in range(4):  # hull planks still in place on the lower side
        z = 0.25 + k * 0.35
        p = dc.box("SWreckPlank", (6.6 - k * 0.7, 0.08, 0.28), (rng.normal(0, 0.15), 1.05 + k * 0.08, z), mm["wet_wood"],
                   rot=(0.15 * k, 0, rng.normal(0, 0.02)))
        dc.box_uv(p, 1.0)
        parts.append(p)
    parts.append(dc.box("SWreckKeel", (7.0, 0.3, 0.3), (0, 0.8, 0.15), mm["wet_wood"]))
    parts.append(dc.tube("SWreckMast", [(-0.5, 0.2, 0.1), (1.4, -1.6, 0.25), (3.2, -2.9, 0.5)], [0.15, 0.13, 0.1], mm["wet_wood"], sides=7))
    parts += crust("SWreckCrust", mm, 3.0, 12, 1172, 0.1, 0.4, on_y=0.95)
    parts.append(kelp_strand("SWreckKelp", mm["kelp"], (-2.0, 1.2, 0.0), 1173, 2.4))
    return parts


# ============================================================================= dressing
@piece("Sunk_Kelp_A")
def sunk_kelp_a(mm):
    """A kelp bed, 2.5 m across, strands 2.5–4 m high."""
    rng = np.random.default_rng(1181)
    return [kelp_strand("SKelpA", mm["kelp"], (rng.uniform(-1.1, 1.1), rng.uniform(-1.1, 1.1), -0.05), 1182 + k, rng.uniform(2.5, 4.0),
                        rng.uniform(0.12, 0.2)) for k in range(9)]


@piece("Sunk_Kelp_B")
def sunk_kelp_b(mm):
    """A low kelp clump, 1.5 m across, strands up to 1.8 m, with a rock at its foot."""
    rng = np.random.default_rng(1191)
    parts = [kelp_strand("SKelpB", mm["kelp"], (rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), -0.05), 1192 + k, rng.uniform(1.0, 1.8),
                         rng.uniform(0.1, 0.16)) for k in range(6)]
    parts.append(rock("SKelpBRock", mm["sunk_rock"], 0.5, 1199, 0.6))
    return parts


@piece("Sunk_Coral_A")
def sunk_coral_a(mm):
    """A branching coral cluster, red and bone-pale, 1.6 m high."""
    parts = [rock("SCoralRock", mm["sunk_rock"], 0.6, 1201, 0.5)]
    parts += coral_branch("SCoralA", mm["coral"], (0, 0, 0.2), 1202, 1.4, 6, 0.07)
    parts += coral_branch("SCoralA", mm["coral_pale"], (0.45, -0.3, 0.05), 1203, 0.8, 4, 0.05)
    return parts


@piece("Sunk_Coral_Fan")
def sunk_coral_fan(mm):
    """Two fan corals (flat lattices) on a rock, 1.8 m high."""
    parts = [rock("SFanRock", mm["sunk_rock"], 0.5, 1211, 0.5)]
    for k, (x, rz, s) in enumerate([(-0.15, 0.2, 1.0), (0.35, -0.5, 0.7)]):
        fan = dc.sphere("SFan", 0.8 * s, (0, 0, 0), mm["coral"], scale=(1.0, 0.04, 0.9), segs=12, rings=8)
        for v in fan.data.vertices:
            v.co.z = max(v.co.z, -0.1 * s)
        fan.data.transform(Matrix.Translation((x, 0, 0.35)) @ Matrix.Rotation(rz, 4, "Z"))
        dc.displace(fan, 0.03, 1212 + k, 6.0)
        parts.append(fan)
    return parts


@piece("Sunk_Shells")
def sunk_shells(mm):
    """A scatter of shells and a giant clam, 1.6 m across (walk-through dressing)."""
    rng = np.random.default_rng(1221)
    parts = []
    for half in (0, 1):  # the clam: two ribbed half-shells, mouth ajar
        c = dc.sphere("SClam", 0.45, (0, 0, 0.0), mm["shell"], scale=(1.0, 0.8, 0.35), segs=12, rings=6)
        for v in c.data.vertices:
            v.co.z = max(v.co.z, 0.0) if half == 0 else min(v.co.z, 0.0)
        c.data.transform(Matrix.Translation((0, 0, 0.18)) @ Matrix.Rotation(0.35 if half else 0.0, 4, "X"))
        parts.append(c)
    parts.append(dc.sphere("SClamPearl", 0.09, (0, -0.1, 0.2), mm["pearl"], segs=8, rings=5))
    for k in range(9):
        a = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(0.5, 0.8)
        s = dc.cone("SShell", rng.uniform(0.06, 0.12), 0.0, rng.uniform(0.12, 0.25), (math.cos(a) * r, math.sin(a) * r, 0.05),
                    mm["shell"] if k % 3 else mm["coral_pale"], segs=6, rot=(rng.uniform(1.0, 1.6), 0, rng.uniform(0, 6.28)))
        parts.append(s)
    return parts


@piece("Sunk_Rock_Barnacle")
def sunk_rock_barnacle(mm):
    """A sea-floor boulder crusted with barnacles, 2.2 m across, 1.4 m high."""
    r = rock("SBRock", mm["sunk_rock"], 1.1, 1231, 0.6, detail=1)
    parts = [r]
    rng = np.random.default_rng(1232)
    for k in range(14):
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(0.2, 0.6)
        rr = 1.0 * math.sqrt(max(0.05, 1 - ((z - 0.33) / 0.4) ** 2))
        parts.append(dc.cone("SBarn", 0.1, 0.04, 0.1, (math.cos(a) * rr, math.sin(a) * rr * 0.85, z), mm["barnacle"], segs=6,
                             rot=(0, math.pi / 2, a)))
    return parts


# ============================================================================= main
def build(prefixes):
    dc.reset_scene()
    mm = ak.mats()
    new = sc_mats()
    ak.write_library(new)
    mm.update(new)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
