"""Armour, clothing, hair and weapon generators fitted to a Humanoid."""
import math

import bmesh
import bpy
from mathutils import Vector

import da_core as dc
from da_humanoid import ARM_L, ARM_R, LEG_L, LEG_R


def _side_bones(side, kind):
    if kind == "arm":
        return ARM_L if side == "L" else ARM_R
    return LEG_L if side == "L" else LEG_R


# ------------------------------------------------------------------------- torso shells
def torso_shell(h, name, z0, z1, mat, scale=1.12, steps=8, bones=("Hips", "Spine", "Chest"),
                flare=0.0, front_only=False, open_bottom=True, extra_y=0.0):
    """Shell following the torso between heights z0..z1 (absolute, metres)."""
    s = h.p["height"]
    z0, z1 = z0 * s, z1 * s
    prof = []
    for i in range(steps + 1):
        z = z0 + (z1 - z0) * i / steps
        rx, ry, yc = h.torso_r(z)
        f = scale + flare * (1 - i / steps)
        prof.append((z, rx * f, ry * f + extra_y, yc))
    seg = 24
    bm = bmesh.new()
    rings = []
    arc = math.pi * 1.1 if front_only else 2 * math.pi
    n = seg if not front_only else seg // 2 + 1
    for (z, rx, ry, yc) in prof:
        ring = []
        for k in range(n):
            a = (-math.pi / 2 - arc / 2 + arc * k / (n - 1)) if front_only else 2 * math.pi * k / seg
            ring.append(bm.verts.new((math.cos(a) * rx, yc + math.sin(a) * ry, z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(n if not front_only else n - 1):
            k2 = (k + 1) % n
            bm.faces.new((a[k], a[k2], b[k2], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = dc.mesh_object(name, bm, mat)
    _solidify(obj, 0.012)
    dc.box_uv(obj, 3.0)
    return h.add(obj, list(bones))


def _solidify(obj, t):
    m = obj.modifiers.new("Solid", "SOLIDIFY")
    m.thickness = t
    m.offset = 1.0
    dc.apply_modifiers(obj)
    for p in obj.data.polygons:
        p.use_smooth = True


def skirt(h, name, z_top, z_bottom, mat, top_scale=1.15, bottom_flare=1.6, slits=0,
          bones=("Hips", "UpperLeg.L", "UpperLeg.R"), rows=8, back_extra=0.0):
    """Cone-like skirt / robe / coat tail hanging from z_top to z_bottom."""
    s = h.p["height"]
    zt, zb = z_top * s, z_bottom * s
    rx0, ry0, yc = h.torso_r(zt)
    seg = 28
    bm = bmesh.new()
    rings = []
    for i in range(rows + 1):
        t = i / rows
        z = zt + (zb - zt) * t
        f = top_scale + (bottom_flare - top_scale) * (t ** 0.8)
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            wob = 1 + 0.04 * math.sin(a * 7 + i) * t
            ry = ry0 * f * wob + (back_extra * t if math.sin(a) > 0 else 0)
            ring.append(bm.verts.new((math.cos(a) * rx0 * f * wob, yc + math.sin(a) * ry, z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            if slits and (k % (seg // slits) == 0) and a is not rings[0] and a is not rings[1]:
                continue
            k2 = (k + 1) % seg
            bm.faces.new((a[k], a[k2], b[k2], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = dc.mesh_object(name, bm, mat)
    _solidify(obj, 0.01)
    dc.box_uv(obj, 3.0)
    bl = list(bones)
    if z_bottom < 0.5 and "LowerLeg.L" not in bl:
        bl += ["LowerLeg.L", "LowerLeg.R"]
    return h.add(obj, bl)


def belt(h, name, z, mat, width=0.05, scale=1.18, buckle_mat=None):
    s = h.p["height"]
    zz = z * s
    rx, ry, yc = h.torso_r(zz)
    prof = [(1.0, -width / 2), (1.0, width / 2)]
    bm = bmesh.new()
    seg = 28
    rings = []
    for (_, dz) in prof:
        ring = [bm.verts.new((math.cos(2 * math.pi * k / seg) * rx * scale,
                              yc + math.sin(2 * math.pi * k / seg) * ry * scale, zz + dz * s))
                for k in range(seg)]
        rings.append(ring)
    for k in range(seg):
        k2 = (k + 1) % seg
        bm.faces.new((rings[0][k], rings[0][k2], rings[1][k2], rings[1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = dc.mesh_object(name, bm, mat)
    _solidify(obj, 0.012)
    dc.box_uv(obj)
    h.add(obj, ["Hips", "Spine"])
    if buckle_mat is not None:
        h.add(dc.box(name + "_Buckle", (0.06 * s, 0.015 * s, width * 1.3 * s),
                     (0, yc - ry * scale - 0.01 * s, zz), buckle_mat, bevel=0.004), ["Hips", "Spine"])
    return obj


def cloak(h, name, mat, z_top=1.46, z_bottom=0.35, width=1.0, rows=10, cols=14, hood=False):
    """Cape hanging from the shoulders down the back, flaring outward."""
    s = h.p["height"]
    bm = bmesh.new()
    grid = []
    for i in range(rows + 1):
        t = i / rows
        z = (z_top + (z_bottom - z_top) * t) * s
        rx, ry, yc = h.torso_r(max(z, h.torso_profile[0][0]))
        if z > h.torso_profile[-1][0]:
            rx, ry, yc = h.torso_r(h.torso_profile[-1][0])
        rx = max(rx, 0.17 * s * h.p["shoulder"]) * (1.25 + 0.5 * t) * width
        ry = ry * (1.3 + 0.9 * t) + 0.02 * s
        row = []
        span = math.radians(200 - 40 * t)
        for k in range(cols + 1):
            a = math.pi / 2 - span / 2 + span * k / cols
            wave = 0.012 * s * math.sin(k * 1.7 + i * 0.5) * t
            row.append(bm.verts.new((math.cos(a) * rx, yc + math.sin(a) * ry + wave + 0.01 * s, z)))
        grid.append(row)
    for a, b in zip(grid, grid[1:]):
        for k in range(cols):
            bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    obj = dc.mesh_object(name, bm, mat)
    _solidify(obj, 0.008)
    dc.box_uv(obj, 2.0)
    h.add(obj, ["Chest", "Spine", "Hips", "UpperLeg.L", "UpperLeg.R"] if z_bottom < 0.8
          else ["Chest", "Spine", "Shoulder.L", "Shoulder.R"])
    if hood:
        hood_down(h, name + "_Hood", mat)
    return obj


def hood_down(h, name, mat):
    s = h.p["height"]
    c = h.J["neck"] + Vector((0, 0.07, 0.04)) * s
    o = dc.sphere(name, 0.1 * s, c, mat, scale=(1.3, 0.8, 0.55), segs=16, rings=8)
    return h.add(o, ["Chest", "Neck"])


def hood_up(h, name, mat, size=1.0):
    """Hood over the head, open at the face."""
    s = h.p["height"] * h.p["head"] * size
    c = h.head_center() + Vector((0, 0.012, 0.01)) * s
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    kill = []
    for v in bm.verts:
        x, y, z = v.co
        if y < -0.35 and -0.75 < z < 0.6 and abs(x) < 0.8:
            kill.append(v)
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    for v in bm.verts:
        x, y, z = v.co
        if z > 0.6 and y < 0:  # pointed front peak
            y -= 0.15
        if z < -0.5:
            x *= 1.25
            y *= 1.15
        v.co = Vector((x * 0.115 * s, y * 0.13 * s, z * 0.145 * s)) + c
    obj = dc.mesh_object(name, bm, mat)
    _solidify(obj, 0.01)
    dc.box_uv(obj, 3.0)
    return h.add(obj, ["Head", "Neck"])


# ------------------------------------------------------------------------- limbs
def limb_wrap(h, name, a, b, r0, r1, mat, bones, t0=0.0, t1=1.0, sides=12, steps=4, bulge=0.0):
    s = h.p["height"] * h.p["bulk"]
    pa, pb = h.lerp(a, b, t0), h.lerp(a, b, t1)
    pts, radii = [], []
    for i in range(steps + 1):
        t = i / steps
        pts.append(pa.lerp(pb, t))
        r = (r0 + (r1 - r0) * t + bulge * math.sin(math.pi * t)) * s
        radii.append(r)
    o = dc.tube(name, pts, radii, mat, sides=sides, cap=False)
    _solidify(o, 0.006)
    return h.add(o, bones)


def boots(h, mat, top=0.45, cuff_mat=None, r=0.062):
    s = h.p["height"]
    for sd in ("L", "R"):
        legs = _side_bones(sd, "leg")
        limb_wrap(h, f"Boot_{sd}", f"knee.{sd}", f"ankle.{sd}", r, 0.05, mat, legs[1:3],
                  t0=1 - top, t1=1.05, steps=5)
        an, ba, to = h.J[f"ankle.{sd}"], h.J[f"ball.{sd}"], h.J[f"toe.{sd}"]
        foot = dc.tube(f"BootFoot_{sd}", [an + Vector((0, 0.05 * s, -0.05 * s)),
                                          an + Vector((0, 0.0, -0.04 * s)),
                                          ba + Vector((0, 0, -0.005 * s)),
                                          to + Vector((0, -0.02 * s, -0.005 * s))],
                       [(0.045 * s, 0.04 * s), (0.05 * s, 0.055 * s), (0.05 * s, 0.035 * s),
                        (0.035 * s, 0.025 * s)], mat, sides=10)
        h.add(foot, legs[1:4])
        if cuff_mat is not None:
            limb_wrap(h, f"BootCuff_{sd}", f"knee.{sd}", f"ankle.{sd}", r + 0.01, r + 0.008,
                      cuff_mat, legs[1:2], t0=1 - top - 0.02, t1=1 - top + 0.06, steps=1)


def gloves(h, mat, cuff=0.4, r=0.047):
    s = h.p["height"]
    for sd in ("L", "R"):
        arm = _side_bones(sd, "arm")
        limb_wrap(h, f"Glove_{sd}", f"elbow.{sd}", f"wrist.{sd}", r, 0.036, mat, arm[2:4],
                  t0=1 - cuff, t1=1.02, steps=3)
        hand = dc.tube(f"GloveHand_{sd}", [h.J[f"wrist.{sd}"], h.J[f"hand.{sd}"],
                                            h.J[f"fingers.{sd}"]],
                       [(0.036 * s, 0.025 * s), (0.05 * s, 0.025 * s), (0.04 * s, 0.02 * s)],
                       mat, sides=10)
        h.add(hand, arm[3])


def pauldrons(h, mat, size=1.0, layers=3, trim_mat=None):
    s = h.p["height"] * size * h.p["bulk"]
    for sd in ("L", "R"):
        sx = 1 if sd == "L" else -1
        sh = h.J[f"shoulder.{sd}"]
        for i in range(layers):
            c = sh + Vector((0.015 * sx * h.p["height"], 0, (0.035 - 0.04 * i) * h.p["height"]))
            o = dc.sphere(f"Pauldron_{sd}_{i}", (0.1 - 0.012 * i) * s, c, mat,
                          scale=(1.05, 1.0, 0.55), segs=18, rings=8,
                          rot=(0, math.radians(-25 * sx), 0))
            h.add(o, [f"Shoulder.{sd}", f"UpperArm.{sd}"])
        if trim_mat is not None:
            o = dc.sphere(f"PauldronRim_{sd}", 0.103 * s, sh + Vector((0.015 * sx, 0, 0.045)) * h.p["height"],
                          trim_mat, scale=(1.08, 1.03, 0.2), segs=18, rings=6,
                          rot=(0, math.radians(-25 * sx), 0))
            h.add(o, [f"Shoulder.{sd}", f"UpperArm.{sd}"])


def greaves(h, mat, knee_mat=None):
    s = h.p["height"]
    for sd in ("L", "R"):
        legs = _side_bones(sd, "leg")
        limb_wrap(h, f"Greave_{sd}", f"knee.{sd}", f"ankle.{sd}", 0.066, 0.052, mat, legs[1:2],
                  t0=0.05, t1=0.7, steps=4, bulge=0.008)
        limb_wrap(h, f"Cuisse_{sd}", f"hip.{sd}", f"knee.{sd}", 0.095, 0.07, mat, legs[0:1],
                  t0=0.25, t1=0.9, steps=4)
        kc = h.J[f"knee.{sd}"] + Vector((0, -0.05 * s, 0.0))
        h.add(dc.sphere(f"Knee_{sd}", 0.05 * s, kc, knee_mat or mat, scale=(1, 0.7, 1), segs=12,
                        rings=8), [legs[0], legs[1]])


def bracers(h, mat, r=0.05):
    for sd in ("L", "R"):
        arm = _side_bones(sd, "arm")
        limb_wrap(h, f"Bracer_{sd}", f"elbow.{sd}", f"wrist.{sd}", r, r * 0.85, mat, arm[2:3],
                  t0=0.25, t1=0.92, steps=3)


def wraps(h, mat, kind="arm"):
    """Cloth wrappings (bandage look) on forearms or shins."""
    for sd in ("L", "R"):
        if kind == "arm":
            limb_wrap(h, f"Wrap_{sd}", f"elbow.{sd}", f"wrist.{sd}", 0.049, 0.036, mat,
                      _side_bones(sd, "arm")[2:4], t0=0.1, t1=1.05, steps=6, sides=10)
        else:
            limb_wrap(h, f"ShinWrap_{sd}", f"knee.{sd}", f"ankle.{sd}", 0.062, 0.042, mat,
                      _side_bones(sd, "leg")[1:3], t0=0.35, t1=1.0, steps=6, sides=10)


def pants(h, mat, z_top=1.02, flare=1.25, to=0.85):
    """Loose trousers: two leg tubes + hip band."""
    s = h.p["height"]
    torso_shell(h, "PantsTop", 0.86, z_top, mat, scale=1.1, steps=3, bones=("Hips",))
    for sd in ("L", "R"):
        legs = _side_bones(sd, "leg")
        pts, rad = [], []
        for i in range(7):
            t = i / 6
            if t < 0.5:
                p = h.lerp(f"hip.{sd}", f"knee.{sd}", t * 2)
            else:
                p = h.lerp(f"knee.{sd}", f"ankle.{sd}", (t - 0.5) * 2 * to)
            pts.append(p)
            rad.append((0.1 - 0.035 * t + 0.025 * flare * math.sin(math.pi * t)) * s * h.p["bulk"])
        o = dc.tube(f"PantLeg_{sd}", pts, rad, mat, sides=14, cap=False)
        _solidify(o, 0.006)
        h.add(o, ["Hips"] + legs[:2])


# ------------------------------------------------------------------------- head gear
def hair_cap(h, mat, coverage=0.25, scale=1.06, back_len=0.0):
    s = h.p["height"] * h.p["head"]
    c = h.head_center()
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    kill = [v for v in bm.verts if v.co.z < -coverage + (0.55 if v.co.y < -0.2 else 0)
            - back_len * (1 if v.co.y > 0.3 else 0)]
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    for v in bm.verts:
        x, y, z = v.co
        v.co = Vector((x * 0.096 * s * scale, y * 0.118 * s * scale, z * 0.128 * s * scale)) + c \
            + Vector((0, 0.008 * s, 0.006 * s))
    obj = dc.mesh_object("Hair", bm, mat)
    _solidify(obj, 0.012)
    dc.box_uv(obj, 4.0)
    return h.add(obj, ["Head"])


def ponytail(h, mat):
    s = h.p["height"] * h.p["head"]
    c = h.head_center()
    pts = [c + Vector((0, 0.1, 0.04)) * s, c + Vector((0, 0.16, -0.04)) * s,
           c + Vector((0, 0.17, -0.18)) * s, c + Vector((0, 0.15, -0.32)) * s]
    o = dc.tube("Ponytail", pts, [0.03 * s, 0.035 * s, 0.028 * s, 0.008 * s], mat, sides=8)
    return h.add(o, ["Head", "Neck", "Chest"])


def beard(h, mat, length=1.0):
    s = h.p["height"] * h.p["head"]
    c = h.head_center()
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1.0)
    kill = [v for v in bm.verts if v.co.y > 0.15 or v.co.z > 0.35]
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    for v in bm.verts:
        x, y, z = v.co
        if z < 0:
            z *= 1 + 0.8 * length
            x *= 1 - 0.3 * min(1, -z)
        v.co = Vector((x * 0.078 * s, y * 0.1 * s - 0.01 * s, z * 0.07 * s - 0.06 * s)) + c
    obj = dc.mesh_object("Beard", bm, mat)
    _solidify(obj, 0.012)
    dc.box_uv(obj, 4.0)
    return h.add(obj, ["Head"])


def helmet(h, mat, trim_mat=None, kind="nasal"):
    s = h.p["height"] * h.p["head"]
    c = h.head_center() + Vector((0, 0.005, 0.02)) * s
    prof = [(0.0, 1.08), (0.35, 1.03), (0.65, 0.88), (0.88, 0.6), (1.0, 0.3), (1.02, 0.05),
            (1.02, -0.25)]
    if kind == "great":
        prof += [(1.02, -0.65), (0.95, -0.95)]
    o = dc.lathe("Helmet", [(r * 0.105 * s, z * 0.13 * s) for r, z in prof], mat, segments=24,
                 center=c, scale=(1.0, 1.12, 1.0))
    _solidify(o, 0.01)
    h.add(o, ["Head"])
    tm = trim_mat or mat
    h.add(dc.lathe("HelmetRim", [(1.04 * 0.105 * s, -0.2 * 0.13 * s), (1.07 * 0.105 * s, -0.2 * 0.13 * s),
                                 (1.07 * 0.105 * s, -0.05 * 0.13 * s), (1.04 * 0.105 * s, -0.05 * 0.13 * s)],
                   tm, segments=24, center=c, scale=(1.0, 1.12, 1.0)), ["Head"])
    if kind == "nasal":
        h.add(dc.box("NoseGuard", (0.016 * s, 0.012 * s, 0.09 * s),
                     c + Vector((0, -0.128 * s, -0.045 * s)), tm, bevel=0.003), ["Head"])
        for sx in (1, -1):
            h.add(dc.box("Cheek", (0.012 * s, 0.06 * s, 0.08 * s),
                         c + Vector((0.1 * sx * s, -0.045 * s, -0.08 * s)), mat, bevel=0.004,
                         rot=(0.1, 0, 0.25 * sx)), ["Head"])
    elif kind == "great":
        h.add(dc.box("Visor", (0.15 * s, 0.01 * s, 0.012 * s), c + Vector((0, -0.14 * s, 0.0)),
                     dc.material("VisorSlit", (0.01, 0.01, 0.01), "plain", textured=False)), ["Head"])
    # crest ridge
    h.add(dc.tube("Crest", [c + Vector((0, -0.12, 0.08)) * s, c + Vector((0, -0.02, 0.145)) * s,
                            c + Vector((0, 0.1, 0.1)) * s],
                  [0.012 * s, 0.014 * s, 0.01 * s], tm, sides=6), ["Head"])


def wide_hat(h, mat, band_mat=None):
    s = h.p["height"] * h.p["head"]
    c = h.head_center() + Vector((0, 0.01, 0.075)) * s
    prof = [(0.0, 0.17), (0.08, 0.165), (0.1, 0.06), (0.105, 0.0), (0.24, -0.005), (0.26, 0.02),
            (0.255, 0.03), (0.105, 0.012)]
    o = dc.lathe("Hat", [(r * s, z * s) for r, z in prof], mat, segments=28, center=c,
                 scale=(1.0, 1.1, 1.0))
    h.add(o, ["Head"])
    if band_mat:
        h.add(dc.lathe("HatBand", [(0.103 * s, 0.015 * s), (0.104 * s, 0.045 * s)], band_mat,
                       segments=28, center=c, scale=(1.0, 1.1, 1.0)), ["Head"])
    return o


def bone_crown(h, mat, antler_mat=None, count=7):
    s = h.p["height"] * h.p["head"]
    c = h.head_center() + Vector((0, 0.01, 0.09)) * s
    h.add(dc.lathe("Circlet", [(0.1 * s, -0.01 * s), (0.108 * s, -0.01 * s), (0.108 * s, 0.015 * s),
                               (0.1 * s, 0.015 * s), (0.1 * s, -0.01 * s)], mat, segments=24,
                   center=c, scale=(1, 1.12, 1)), ["Head"])
    for i in range(count):
        a = math.pi * (0.15 + 0.7 * i / (count - 1))
        base = c + Vector((math.cos(a) * 0.1, -math.sin(a) * 0.112, 0.01)) * s
        tip = base + Vector((math.cos(a) * 0.03, -math.sin(a) * 0.02, 0.07 + 0.05 * math.sin(a))) * s
        h.add(dc.tube("Spike", [base, tip], [0.011 * s, 0.002 * s], antler_mat or mat, sides=6), ["Head"])


def royal_crown(h, mat, gem_mat):
    s = h.p["height"] * h.p["head"]
    c = h.head_center() + Vector((0, 0.008, 0.085)) * s
    h.add(dc.lathe("Crown", [(0.1 * s, -0.01 * s), (0.112 * s, -0.01 * s), (0.118 * s, 0.035 * s),
                             (0.105 * s, 0.035 * s), (0.1 * s, -0.01 * s)], mat, segments=24,
                   center=c, scale=(1, 1.1, 1)), ["Head"])
    for i in range(8):
        a = 2 * math.pi * i / 8 + (0.3 if i % 2 else 0)
        base = c + Vector((math.cos(a) * 0.112, math.sin(a) * 0.123, 0.03)) * s
        h.add(dc.cone("CrownTine", 0.016 * s, 0.0, 0.07 * s * (1.0 if i % 2 == 0 else 0.6),
                      base + Vector((0, 0, 0.03 * s)), mat, segs=4, rot=(0, 0, a)), ["Head"])
    h.add(dc.sphere("CrownGem", 0.013 * s, c + Vector((0, -0.125 * s, 0.015 * s)), gem_mat,
                    segs=8, rings=6), ["Head"])


# ------------------------------------------------------------------------- weapons
# Canonical frame: grip centre at origin, main axis +Z, "front"/edge axis -Y.
def sword(name, blade_mat, guard_mat, grip_mat, length=0.85, width=0.055):
    parts = []
    bm = bmesh.new()
    pts = [(0.0, 0.10), (width / 2, 0.11), (width / 2 * 0.92, 0.1 + length * 0.75),
           (0.0, 0.1 + length)]
    # diamond cross-section blade
    rings = []
    for (w, z) in pts:
        ring = [bm.verts.new((w, 0, z)), bm.verts.new((0, -0.007, z)), bm.verts.new((-w, 0, z)),
                bm.verts.new((0, 0.007, z))]
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    obj = dc.mesh_object(name + "_Blade", bm, blade_mat)
    for p in obj.data.polygons:
        p.use_smooth = False
    dc.box_uv(obj, 3.0)
    parts.append(obj)
    parts.append(dc.box(name + "_Guard", (0.2, 0.03, 0.025), (0, 0, 0.095), guard_mat, bevel=0.006))
    parts.append(dc.tube(name + "_Grip", [(0, 0, -0.09), (0, 0, 0.09)], [0.016, 0.017], grip_mat,
                         sides=8))
    parts.append(dc.sphere(name + "_Pommel", 0.026, (0, 0, -0.105), guard_mat, segs=10, rings=6))
    return dc.join(parts, name)


def greatsword(name, blade_mat, guard_mat, grip_mat):
    return sword(name, blade_mat, guard_mat, grip_mat, length=1.45, width=0.09)


def shield(name, wood_mat, metal_mat, radius=0.3):
    parts = [dc.lathe(name + "_Face", [(0.0, 0.045), (radius * 0.5, 0.035), (radius, 0.0),
                                       (radius, -0.012), (0.0, -0.012)], wood_mat, segments=28)]
    parts.append(dc.lathe(name + "_Rim", [(radius - 0.02, 0.012), (radius + 0.012, 0.004),
                                          (radius + 0.012, -0.016), (radius - 0.02, -0.016),
                                          (radius - 0.02, 0.012)], metal_mat, segments=28))
    parts.append(dc.sphere(name + "_Boss", 0.075, (0, 0, 0.04), metal_mat, scale=(1, 1, 0.6),
                           segs=16, rings=8))
    for i in range(8):
        a = 2 * math.pi * i / 8
        parts.append(dc.sphere(name + "_Rivet", 0.012, (math.cos(a) * radius * 0.82,
                                                         math.sin(a) * radius * 0.82, 0.018),
                               metal_mat, segs=6, rings=4))
    sh = dc.join(parts, name)
    # face points along -Y in canonical frame (shield held in front), grip at back
    from mathutils import Matrix
    sh.data.transform(Matrix.Rotation(math.radians(90), 4, "X") @ Matrix.Translation((0, 0, 0.06)))
    return sh


def bow(name, wood_mat, string_mat, grip_mat, length=1.35):
    half = length / 2
    pts = [(0, 0.12 * t * t, half * t) for t in (-1.0, -0.7, -0.4, -0.12, 0.0, 0.12, 0.4, 0.7, 1.0)]
    rad = [0.008, 0.013, 0.017, 0.02, 0.022, 0.02, 0.017, 0.013, 0.008]
    parts = [dc.tube(name + "_Limbs", [(x, y, z) for x, y, z in pts],
                     [(r, r * 1.3) for r in rad], wood_mat, sides=8)]
    # bow curves forward (-Y); string at the back (+Y) behind the tips
    tip_y = 0.12
    parts.append(dc.tube(name + "_String", [(0, tip_y, -half), (0, tip_y, 0.0), (0, tip_y, half)],
                         [0.0025, 0.0025, 0.0025], string_mat, sides=4))
    parts.append(dc.tube(name + "_Grip", [(0, 0, -0.07), (0, 0, 0.07)], [0.026, 0.026], grip_mat,
                         sides=8))
    return dc.join(parts, name)


def staff(name, wood_mat, metal_mat, gem_mat, length=1.75, gem=0.05, grip_at=0.55):
    z0, z1 = -length * grip_at, length * (1 - grip_at)
    pts = [(0.008 * math.sin(i * 1.3), 0.008 * math.cos(i * 1.1), z0 + (z1 - z0) * i / 10)
           for i in range(11)]
    parts = [dc.tube(name + "_Shaft", pts, [0.02 + 0.006 * (i / 10) for i in range(11)], wood_mat,
                     sides=8)]
    top = Vector(pts[-1])
    for k in range(4):  # claw prongs holding the gem
        a = k * math.pi / 2
        parts.append(dc.tube(name + "_Prong", [top, top + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.06)),
                                               top + Vector((math.cos(a) * 0.025, math.sin(a) * 0.025, 0.14))],
                             [0.012, 0.009, 0.003], metal_mat, sides=6))
    parts.append(dc.sphere(name + "_Gem", gem, top + Vector((0, 0, 0.08)), gem_mat,
                           scale=(1, 1, 1.4), segs=8, rings=6))
    parts.append(dc.tube(name + "_Ferrule", [(0, 0, z0 - 0.02), (0, 0, z0 + 0.08)], [0.024, 0.024],
                         metal_mat, sides=8))
    return dc.join(parts, name)


def wand(name, bone_mat, gem_mat):
    parts = [dc.tube(name + "_Shaft", [(0, 0, -0.08), (0, -0.01, 0.15), (0, 0.0, 0.33)],
                     [0.014, 0.011, 0.007], bone_mat, sides=6)]
    parts.append(dc.sphere(name + "_Tip", 0.025, (0, 0, 0.35), gem_mat, segs=8, rings=6))
    return dc.join(parts, name)


def skull(name, bone_mat, eye_mat, size=0.07):
    parts = [dc.sphere(name + "_Cranium", size, (0, 0, 0.0), bone_mat, scale=(0.9, 1.05, 0.95),
                       segs=14, rings=10)]
    parts.append(dc.box(name + "_Jaw", (size * 1.1, size * 0.9, size * 0.5),
                        (0, -size * 0.45, -size * 0.75), bone_mat, bevel=size * 0.15))
    for sx in (1, -1):
        parts.append(dc.sphere(name + "_Socket", size * 0.22, (sx * size * 0.35, -size * 0.85, -size * 0.05),
                               eye_mat, segs=8, rings=6))
    return dc.join(parts, name)


def crossbow(name, wood_mat, metal_mat, string_mat):
    parts = [dc.box(name + "_Stock", (0.05, 0.62, 0.06), (0, -0.18, 0.02), wood_mat, bevel=0.01,
                    taper=(0.8, 1.0))]
    parts.append(dc.box(name + "_Butt", (0.06, 0.16, 0.11), (0, 0.17, -0.02), wood_mat, bevel=0.015))
    arms = [(-0.34, -0.42, 0.06), (-0.17, -0.47, 0.05), (0.0, -0.49, 0.05), (0.17, -0.47, 0.05),
            (0.34, -0.42, 0.06)]
    parts.append(dc.tube(name + "_Prod", arms, [0.008, 0.014, 0.018, 0.014, 0.008], metal_mat, sides=6))
    parts.append(dc.tube(name + "_String", [arms[0], (0, -0.3, 0.06), arms[-1]], [0.003] * 3,
                         string_mat, sides=4))
    parts.append(dc.box(name + "_Trigger", (0.012, 0.03, 0.06), (0, 0.0, -0.035), metal_mat))
    parts.append(dc.box(name + "_Bolt", (0.012, 0.42, 0.012), (0, -0.28, 0.06), metal_mat))
    cb = dc.join(parts, name)
    from mathutils import Matrix
    # canonical frame: main axis +Z = aim direction (stock), front -Y = up
    cb.data.transform(Matrix.Rotation(math.radians(-90), 4, "X"))
    return cb


def quiver(h, leather_mat, arrow_mat, fletch_mat):
    s = h.p["height"]
    rx, ry, yc = h.torso_r(1.25 * s)
    base = Vector((0.06 * s, yc + ry + 0.06 * s, 1.0 * s))
    top = Vector((-0.1 * s, yc + ry + 0.08 * s, 1.5 * s))
    h.add(dc.tube("Quiver", [base, top], [0.045 * s, 0.05 * s], leather_mat, sides=10), ["Chest", "Spine"])
    d = (top - base).normalized()
    for i in range(5):
        off = Vector(((i - 2) * 0.012 * s, (i % 2) * 0.012 * s, 0))
        a = top + off - d * 0.02
        b = a + d * 0.12 * s
        h.add(dc.tube("Arrow", [a, b], [0.004 * s, 0.004 * s], arrow_mat, sides=4), ["Chest"])
        h.add(dc.box("Fletch", (0.03 * s, 0.003 * s, 0.05 * s), b - d * 0.03, fletch_mat), ["Chest"])
    belt_strap(h, leather_mat)


def belt_strap(h, mat, sx=1):
    """Diagonal strap across the chest (bandolier / quiver strap)."""
    s = h.p["height"]
    pts = []
    for i in range(13):
        a = 2 * math.pi * i / 12
        z = 1.25 * s + 0.17 * s * math.cos(a) * sx
        rx, ry, yc = h.torso_r(z)
        pts.append(Vector((math.cos(a) * rx * 1.15 * 1.0, yc + math.sin(a) * ry * 1.25, z)))
    o = dc.tube("Strap", pts, [(0.024 * s, 0.006 * s)] * len(pts), mat, sides=4, cap=False)
    return h.add(o, ["Chest", "Spine"])


def beads(h, mat, count=18):
    s = h.p["height"]
    for i in range(count):
        a = 2 * math.pi * i / count
        z = h.J["neck"].z - 0.02 * s - 0.09 * s * max(0, -math.sin(a)) ** 1.5
        rx, ry, yc = h.torso_r(min(z, h.torso_profile[-1][0]))
        p = Vector((math.cos(a) * rx * 0.7, yc + math.sin(a) * ry * 1.15, z))
        h.add(dc.sphere("Bead", 0.014 * s, p, mat, segs=6, rings=4), ["Chest"])
