"""Environment kit -> assets/environment/ENV_*.glb (static meshes, pivot on the ground)."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402

import da_core as dc  # noqa: E402

M = dc.material
OUT = os.path.join(ROOT, "assets", "environment")


def mats():
    return dict(
        stone=M("Stone", (0.32, 0.31, 0.29), "stone", roughness=0.85, seed=201),
        moss=M("MossStone", (0.2, 0.25, 0.15), "stone", roughness=0.9, seed=202),
        dark=M("DarkStone", (0.15, 0.14, 0.14), "stone", roughness=0.9, seed=203),
        bark=M("Bark", (0.16, 0.12, 0.09), "bark", roughness=0.9, seed=204),
        wood=M("Planks", (0.3, 0.19, 0.1), "wood", roughness=0.75, seed=205),
        iron=M("Iron", (0.3, 0.3, 0.32), "metal", metallic=0.9, roughness=0.5, seed=206),
        gold=M("Gold", (0.7, 0.52, 0.18), "metal", metallic=0.95, roughness=0.3, seed=207),
        ember=M("Ember", (1.0, 0.45, 0.1), "plain", emission=(1.0, 0.4, 0.08), emission_strength=6.0,
                textured=False),
        cloth=M("TentCloth", (0.35, 0.28, 0.2), "cloth", roughness=0.95, seed=208),
        needles=M("Needles", (0.06, 0.11, 0.07), "fur", roughness=0.9, seed=209),
        ground=M("ForestGround", (0.12, 0.13, 0.08), "stone", roughness=0.95, seed=210),
        flag=M("Banner", (0.35, 0.05, 0.06), "cloth", roughness=0.9, seed=211),
        bone=M("Bone", (0.7, 0.64, 0.5), "bone", seed=212),
    )


def export(name, objs):
    dc.export_glb(os.path.join(OUT, name + ".glb"), selection=objs)
    for o in objs:
        bpy.data.objects.remove(o)


def rock(name, m, size=1.0, seed=0, squash=0.6):
    o = dc.sphere(name, size, (0, 0, size * squash * 0.55), m, scale=(1.0, 0.85, squash), segs=14,
                  rings=10)
    dc.subdivide(o, 1)
    dc.displace(o, 0.18 * size, seed, 2.2 / size)
    dc.box_uv(o, 1.0)
    return o


def dead_tree(name, m, seed=0, height=5.0):
    rng = np.random.default_rng(seed)
    verts, radii, edges = [], [], []

    def add(p, r, parent=None):
        verts.append(Vector(p))
        radii.append(r)
        if parent is not None:
            edges.append((parent, len(verts) - 1))
        return len(verts) - 1

    def branch(start_i, d, length, r, depth):
        cur = start_i
        p = verts[start_i]
        steps = 4
        for k in range(steps):
            d = (d + Vector(rng.normal(0, 0.25, 3))).normalized()
            d.z = max(d.z, -0.2)
            p = p + d * (length / steps)
            r *= 0.82
            cur = add(p, r, cur)
            if depth > 0 and k in (1, 3) and rng.random() < 0.85:
                nd = (d + Vector((rng.normal(0, 1), rng.normal(0, 1), 0.3))).normalized()
                branch(cur, nd, length * 0.55, r * 0.8, depth - 1)

    root = add((0, 0, -0.2), 0.45)
    base = add((0, 0, 0.3), 0.32, root)
    for k in range(4):  # roots
        a = k * math.pi / 2 + rng.normal(0, 0.3)
        ri = add((math.cos(a) * 0.7, math.sin(a) * 0.7, -0.05), 0.12, root)
        add((math.cos(a) * 1.1, math.sin(a) * 1.1, -0.15), 0.05, ri)
    branch(base, Vector((0, 0, 1)), height * 0.55, 0.3, 2)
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
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 1.5)
    return o


def pine(name, mm, seed=0, h=6.0):
    parts = [dc.tube(name + "_Trunk", [(0, 0, -0.1), (0, 0, h * 0.9)], [0.22, 0.06], mm["bark"], sides=8)]
    for i in range(5):
        z = h * (0.25 + 0.15 * i)
        r = 1.7 * (1 - i / 5.5)
        c = dc.cone(name + f"_L{i}", r, 0.05, h * 0.28, (0, 0, z), mm["needles"], segs=10)
        dc.displace(c, 0.08, seed + i, 3.0)
        parts.append(c)
    return parts


def wall(name, mm, length=4.0, height=3.0, broken=False, seed=0):
    rng = np.random.default_rng(seed)
    parts = []
    rows = int(height / 0.5)
    for r in range(rows):
        z = r * 0.5 + 0.25
        x = -length / 2 + (0.0 if r % 2 == 0 else -0.4)
        while x < length / 2:
            w = rng.uniform(0.6, 1.0)
            x0, x1 = max(x, -length / 2), min(x + w, length / 2)
            top_cut = broken and (z > height * 0.55) and rng.random() < (z / height) * 0.9
            if x1 - x0 > 0.1 and not top_cut:
                mat = mm["moss"] if rng.random() < 0.25 else mm["stone"]
                parts.append(dc.box(name + "_B", ((x1 - x0) - 0.03, 0.6 + rng.uniform(-0.04, 0.04), 0.47),
                                    ((x0 + x1) / 2, rng.uniform(-0.02, 0.02), z), mat, bevel=0.04))
            x += w
    return parts


def pillar(name, mm, height=4.0, broken=False):
    parts = [dc.box(name + "_Base", (1.0, 1.0, 0.35), (0, 0, 0.175), mm["stone"], bevel=0.05)]
    h = height * (0.55 if broken else 1.0)
    prof = []
    for i in range(9):
        z = 0.35 + (h - 0.35) * i / 8
        prof.append((0.36 - 0.03 * math.sin(i / 8 * math.pi), z))
    col = dc.lathe(name + "_Shaft", prof, mm["stone"], segments=16)
    parts.append(col)
    if not broken:
        parts.append(dc.box(name + "_Cap", (0.95, 0.95, 0.3), (0, 0, h + 0.15), mm["stone"], bevel=0.05))
    else:
        r = rock(name + "_Rubble", mm["stone"], 0.35, 4, 0.5)
        r.data.transform(dc.Matrix.Translation((0.7, 0.3, 0)))
        parts.append(r)
    return parts


def chest(name, mm):
    p = [dc.box(name + "_Body", (0.9, 0.55, 0.45), (0, 0, 0.225), mm["wood"], bevel=0.02)]
    semi = [(math.cos(math.pi * k / 10), math.sin(math.pi * k / 10)) for k in range(11)]
    p.append(dc.tube(name + "_Lid", [(-0.45, 0, 0.45), (0.45, 0, 0.45)], [(0.275, 0.2), (0.275, 0.2)],
                     mm["wood"], profile=semi))
    for x in (-0.3, 0.3):
        p.append(dc.box(name + "_Band", (0.06, 0.57, 0.47), (x, 0, 0.235), mm["iron"]))
    p.append(dc.box(name + "_Lock", (0.12, 0.04, 0.14), (0, -0.29, 0.42), mm["gold"], bevel=0.01))
    return p


def build():
    dc.reset_scene()
    mm = mats()
    # floor tiles (4 x 4 m)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=16, y_segments=16, size=2.0)
    o = dc.mesh_object("ENV_Floor_Forest", bm, mm["ground"])
    dc.displace(o, 0.03, 5, 4.0)
    dc.box_uv(o, 0.5)
    export("ENV_Floor_Forest", [o])
    slabs = []
    rng = np.random.default_rng(3)
    for ix in range(4):
        for iy in range(4):
            slabs.append(dc.box("Slab", (0.96, 0.96, 0.1), (-1.5 + ix, -1.5 + iy, -0.05 + rng.uniform(-0.015, 0.015)),
                                mm["dark"] if rng.random() < 0.3 else mm["stone"], bevel=0.02,
                                rot=(0, 0, rng.uniform(-0.03, 0.03))))
    export("ENV_Floor_Stone", slabs)
    export("ENV_Wall", wall("Wall", mm, seed=1))
    export("ENV_Wall_Broken", wall("WallB", mm, broken=True, seed=2))
    export("ENV_Pillar", pillar("Pillar", mm))
    export("ENV_Pillar_Broken", pillar("PillarB", mm, broken=True))
    export("ENV_Rock_A", [rock("RockA", mm["stone"], 1.0, 11)])
    export("ENV_Rock_B", [rock("RockB", mm["moss"], 1.6, 12, 0.45)])
    export("ENV_Tree_Dead_A", [dead_tree("TreeA", mm["bark"], 21, 5.5)])
    export("ENV_Tree_Dead_B", [dead_tree("TreeB", mm["bark"], 22, 7.0)])
    export("ENV_Tree_Pine", pine("Pine", mm, 23, 6.5))
    export("ENV_Chest", chest("Chest", mm))
    # crate / barrel / brazier
    export("ENV_Crate", [dc.box("Crate", (0.8, 0.8, 0.8), (0, 0, 0.4), mm["wood"], bevel=0.03),
                         dc.box("CrateBand", (0.84, 0.84, 0.08), (0, 0, 0.4), mm["iron"])])
    barrel = [dc.lathe("Barrel", [(0.0, 0.0), (0.3, 0.0), (0.36, 0.45), (0.3, 0.9), (0.0, 0.9)], mm["wood"],
                       segments=16)]
    for z in (0.15, 0.75):
        barrel.append(dc.lathe("Hoop", [(0.335, z - 0.03), (0.345, z), (0.335, z + 0.03)], mm["iron"],
                               segments=16))
    export("ENV_Barrel", barrel)
    braz = [dc.tube("BrazierLeg", [(0, 0, 0), (0, 0, 0.9)], [0.05, 0.04], mm["iron"], sides=8),
            dc.lathe("BrazierBowl", [(0.05, 0.85), (0.38, 1.0), (0.42, 1.12), (0.36, 1.12), (0.05, 0.95)],
                     mm["iron"], segments=16),
            dc.sphere("Coals", 0.32, (0, 0, 1.08), mm["ember"], scale=(1, 1, 0.3), segs=12, rings=6)]
    for k in range(3):
        a = k * 2 * math.pi / 3
        braz.append(dc.tube("Foot", [(0, 0, 0.3), (math.cos(a) * 0.35, math.sin(a) * 0.35, 0.0)],
                            [0.03, 0.03], mm["iron"], sides=6))
    export("ENV_Brazier", braz)
    # gravestone
    export("ENV_Gravestone", [dc.box("Grave", (0.6, 0.2, 0.9), (0, 0, 0.45), mm["moss"], bevel=0.06,
                                     rot=(0.08, 0.05, 0)),
                              dc.box("GraveBase", (0.8, 0.4, 0.12), (0, 0, 0.06), mm["stone"], bevel=0.02)])
    # tent for the hub camp
    tent = [dc.lathe("Tent", [(2.0, 0.0), (1.2, 1.4), (0.05, 2.6)], mm["cloth"], segments=8),
            dc.tube("TentPole", [(0, 0, 0), (0, 0, 2.9)], [0.05, 0.04], mm["wood"], sides=6)]
    export("ENV_Tent", tent)
    # banner pole
    export("ENV_Banner", [dc.tube("Pole", [(0, 0, 0), (0, 0, 3.2)], [0.05, 0.04], mm["wood"], sides=6),
                          dc.box("Flag", (0.7, 0.03, 1.2), (0.38, 0, 2.5), mm["flag"])])
    # fence segment (2 m)
    fence = [dc.box("Post", (0.12, 0.12, 1.1), (x, 0, 0.55), mm["wood"], bevel=0.02) for x in (-1, 1)]
    fence += [dc.box("Rail", (2.1, 0.06, 0.1), (0, 0, z), mm["wood"]) for z in (0.4, 0.85)]
    export("ENV_Fence", fence)
    # arch gate
    arch = pillar("ArchL", mm, 4.5)
    for o in arch:
        o.data.transform(dc.Matrix.Translation((-2.0, 0, 0)))
    arch2 = pillar("ArchR", mm, 4.5)
    for o in arch2:
        o.data.transform(dc.Matrix.Translation((2.0, 0, 0)))
    lint = dc.box("Lintel", (5.2, 1.0, 0.6), (0, 0, 5.1), mm["stone"], bevel=0.05)
    export("ENV_Arch", arch + arch2 + [lint])
    # throne
    throne = [dc.box("ThroneSeat", (1.6, 1.2, 0.8), (0, 0, 0.4), mm["dark"], bevel=0.05),
              dc.box("ThroneBack", (1.6, 0.3, 2.6), (0, 0.45, 1.3), mm["dark"], bevel=0.05, taper=(0.7, 1)),
              dc.box("ThroneStep", (2.4, 2.0, 0.25), (0, -0.2, 0.125), mm["stone"], bevel=0.03)]
    for x in (-0.75, 0.75):
        throne.append(dc.cone("ThroneSpike", 0.12, 0.0, 0.8, (x, 0.45, 2.9), mm["gold"], segs=6))
    export("ENV_Throne", throne)
    # bone pile
    bones = []
    rng = np.random.default_rng(9)
    for i in range(14):
        a, b_ = Vector(rng.uniform(-0.6, 0.6, 3)), None
        a.z = abs(a.z) * 0.2
        d = Vector((rng.normal(), rng.normal(), rng.normal() * 0.2)).normalized() * 0.35
        bones.append(dc.tube("BoneP", [a, a + d], [0.03, 0.03], mm["bone"], sides=6))
    bones.append(dc.sphere("SkullP", 0.1, (0.1, 0.1, 0.12), mm["bone"], scale=(0.9, 1.1, 0.9), segs=10,
                           rings=8))
    export("ENV_Bones", bones)


if __name__ == "__main__":
    build()
