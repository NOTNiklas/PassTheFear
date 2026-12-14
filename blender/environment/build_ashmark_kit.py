"""Ashmark region kit (VS-01k) -> assets/environment/ENV_<Kit>_<Piece>.glb (static, pivot on the ground).

Four kits for the Ashmark vertical-slice region (documentation/gameplay/REGION_ASHMARK.md §6.1):

    Village   timber-frame walls (plain, window, door, burned), gable, roof, chimney, whole houses
              (small, long, burned), palisade + watchtower, well, bell tower, fences, hay, carts,
              woodpile, market stall, signpost
    Fort      rampart wall (intact, breached), round tower, gatehouse (fits ENV_Gate), stairs, banner
    Mine      rock tunnel wall, timber support, rails, ore cart, lantern, ember crystals, ore pile,
              mine entrance
    Nature    cliffs (region border), charred trees, stump, dead shrub, fallen log, ash rocks

Conventions (same as build_environment.py): metres, pivot on the ground at the piece centre, the
front faces -Y in Blender (+Z in Godot), modules on a 4 m grid. Static pieces are batched
(StaticBatcher) and baked by tools/batching/bake_flat_meshes.gd. Run:
    .tools/bvenv/bin/python blender/environment/build_ashmark_kit.py [name-prefix ...]
With prefixes (e.g. "Village_House" "Fort_"), only the matching pieces are rebuilt.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import da_core as dc  # noqa: E402

M = dc.material
OUT = os.path.join(ROOT, "assets", "environment")
_box = dc.box


def _kit_box(*args, bevel_segments=1, **kw):
    """Kit boxes chamfer with one bevel segment (a third of the vertices of the default two)."""
    return _box(*args, bevel_segments=bevel_segments, **kw)


dc.box = _kit_box
LIB = os.path.join(OUT, "materials")
LIB_RES = "res://assets/environment/materials/"
POST_IMPORT = "res://tools/import/kit_post_import.gd"
PIECES: dict = {}


def piece(name):
    """Registers a builder: fn(mm) -> list of objects, exported as ENV_<name>.glb."""
    def deco(fn):
        PIECES[name] = fn
        return fn
    return deco


def mats():
    """The kit's material library. Large-surface materials get 512 px textures, the rest 256 px."""
    dc.TEX_SIZE = 512
    big = dict(
        stone=M("AM_Stone", (0.22, 0.21, 0.195), "stone", roughness=0.88, seed=301),
        dark=M("AM_DarkStone", (0.17, 0.16, 0.15), "stone", roughness=0.9, seed=302),
        ashlar=M("AM_Ashlar", (0.27, 0.255, 0.235), "ashlar", roughness=0.85, seed=303),
        ashlar_dark=M("AM_AshlarSoot", (0.2, 0.19, 0.18), "ashlar", roughness=0.9, seed=304),
        plaster=M("AM_Plaster", (0.3, 0.27, 0.215), "plaster", roughness=0.92, seed=305),
        plaster_soot=M("AM_PlasterSoot", (0.27, 0.24, 0.21), "plaster", roughness=0.95, seed=306),
        rock=M("AM_Rock", (0.19, 0.18, 0.17), "rock", roughness=0.92, seed=320),
        rock_dark=M("AM_RockDark", (0.11, 0.104, 0.1), "rock", roughness=0.92, seed=321),
    )
    dc.TEX_SIZE = 256
    return dict(
        **big,
        timber=M("AM_Timber", (0.16, 0.1, 0.065), "wood", roughness=0.8, seed=307),
        planks=M("AM_Planks", (0.26, 0.17, 0.1), "wood", roughness=0.8, seed=308),
        shingle=M("AM_Shingle", (0.16, 0.12, 0.095), "wood", roughness=0.85, seed=309),
        shingle_dark=M("AM_ShingleDark", (0.09, 0.075, 0.065), "wood", roughness=0.9, seed=325),
        char=M("AM_Char", (0.045, 0.04, 0.035), "char", roughness=0.95, seed=310),
        straw=M("AM_Straw", (0.34, 0.27, 0.14), "straw", roughness=0.95, seed=311),
        straw_old=M("AM_StrawOld", (0.2, 0.165, 0.11), "straw", roughness=0.95, seed=312),
        iron=M("AM_Iron", (0.26, 0.26, 0.27), "metal", metallic=0.85, roughness=0.55, seed=313),
        rust=M("AM_Rust", (0.16, 0.1, 0.065), "metal", metallic=0.5, roughness=0.8, seed=314),
        brass=M("AM_Bronze", (0.45, 0.3, 0.14), "metal", metallic=0.9, roughness=0.4, seed=315),
        rope=M("AM_Rope", (0.42, 0.34, 0.22), "cloth", roughness=0.95, seed=316),
        cloth=M("AM_Cloth", (0.3, 0.23, 0.15), "cloth", roughness=0.95, seed=317),
        banner=M("AM_Banner", (0.28, 0.04, 0.05), "cloth", roughness=0.9, seed=318),
        gold=M("AM_Gold", (0.72, 0.52, 0.18), "metal", metallic=0.95, roughness=0.32, seed=319),
        ash=M("AM_AshCap", (0.3, 0.29, 0.28), "plaster", roughness=1.0, seed=322),
        bark=M("AM_Bark", (0.14, 0.11, 0.085), "bark", roughness=0.9, seed=323),
        ember=M("AM_Ember", (1.0, 0.42, 0.08), "plain", emission=(1.0, 0.38, 0.06), emission_strength=7.0,
                textured=False),
        glass=M("AM_LanternGlass", (1.0, 0.7, 0.35), "plain", emission=(1.0, 0.62, 0.25), emission_strength=5.0,
                textured=False),
        void=M("AM_Interior", (0.015, 0.012, 0.01), "plain", roughness=1.0, textured=False),
        crystal=M("AM_EmberCrystal", (0.6, 0.2, 0.05), "plain", emission=(1.0, 0.33, 0.05), emission_strength=2.2,
                  roughness=0.25, textured=False),
        leaf=M("AM_DeadLeaf", (0.2, 0.14, 0.07), "fur", roughness=0.95, seed=324),
    )


# ============================================================================= material library
def _srgb(c):
    return [12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055 for v in c]


def _write_import(path, params):
    """Writes a partial Godot .import file (Godot fills in the rest on import), or updates the given
    params in an existing one."""
    imp = path + ".import"
    if not os.path.exists(imp):
        importer, typ = ("scene", "PackedScene") if path.endswith(".glb") else ("texture", "CompressedTexture2D")
        lines = ["[remap]", "", 'importer="%s"' % importer, 'type="%s"' % typ, "", "[params]", ""]
        lines += ["%s=%s" % kv for kv in params.items()]
        with open(imp, "w") as f:
            f.write("\n".join(lines) + "\n")
        return
    with open(imp) as f:
        text = f.read().split("\n")
    for k, v in params.items():
        found = False
        for i, line in enumerate(text):
            if line.startswith(k + "="):
                text[i] = "%s=%s" % (k, v)
                found = True
        if not found:
            text.insert(text.index("[params]") + 2, "%s=%s" % (k, v))
    with open(imp, "w") as f:
        f.write("\n".join(text))


def _save_png(img, path):
    """Copies a (packed, generated) Blender image to a PNG file, pixel for pixel."""
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    out = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    out.pixels.foreach_set(px)
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    bpy.data.images.remove(out)
    _write_import(path, {"mipmaps/generate": "true"})


def write_library(mm):
    """assets/environment/materials/: T_AM_<Name>_{C,N}.png + AM_<Name>.tres (StandardMaterial3D)."""
    os.makedirs(LIB, exist_ok=True)
    for mat in {m.name: m for m in mm.values()}.values():
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        col_img = nrm_img = None
        for n in nt.nodes:
            if n.type != "TEX_IMAGE":
                continue
            if any(l.to_node == bsdf for l in n.outputs["Color"].links):
                col_img = n.image
            else:
                nrm_img = n.image
        ext, props = [], ['resource_name = "%s"' % mat.name]
        if col_img is not None:
            _save_png(col_img, os.path.join(LIB, "T_%s_C.png" % mat.name))
            ext.append('[ext_resource type="Texture2D" path="%sT_%s_C.png" id="1_c"]' % (LIB_RES, mat.name))
            props.append('albedo_texture = ExtResource("1_c")')
        else:
            c = _srgb(bsdf.inputs["Base Color"].default_value[:3])
            props.append("albedo_color = Color(%.4f, %.4f, %.4f, 1)" % tuple(c))
        props.append("metallic = %.3f" % bsdf.inputs["Metallic"].default_value)
        props.append("roughness = %.3f" % bsdf.inputs["Roughness"].default_value)
        if nrm_img is not None:
            _save_png(nrm_img, os.path.join(LIB, "T_%s_N.png" % mat.name))
            ext.append('[ext_resource type="Texture2D" path="%sT_%s_N.png" id="2_n"]' % (LIB_RES, mat.name))
            props += ["normal_enabled = true", "normal_scale = 0.8", 'normal_texture = ExtResource("2_n")']
        strength = bsdf.inputs["Emission Strength"].default_value
        if strength > 0 and max(bsdf.inputs["Emission Color"].default_value[:3]) > 0:
            # Linear colour on purpose: the sRGB conversion washes saturated embers out to yellow.
            e = tuple(bsdf.inputs["Emission Color"].default_value[:3])
            # VS-01e: the Compatibility renderer has no tonemapping, so Cycles strengths clip to white in game:
            # a fifth of the strength (max 1.4) and a darker base colour keep embers orange.
            props += ["emission_enabled = true", "emission = Color(%.4f, %.4f, %.4f, 1)" % tuple(e),
                      "emission_energy_multiplier = %.2f" % max(0.8, min(strength * 0.2, 1.4))]
            props = [("albedo_color = Color(%.4f, %.4f, %.4f, 1)" % tuple(v * 0.55 for v in c))
                     if q.startswith("albedo_color") and col_img is None else q for q in props]
        head = '[gd_resource type="StandardMaterial3D" load_steps=%d format=3]' % (len(ext) + 1)
        text = "\n\n".join([head] + ext + ["[resource]\n" + "\n".join(props)]) + "\n"
        with open(os.path.join(LIB, mat.name + ".tres"), "w") as f:
            f.write(text)
    print("material library:", len({m.name for m in mm.values()}), "materials ->", LIB)


# ============================================================================= helpers
def export(name, objs):
    objs = [o for o in objs if o is not None]
    path = os.path.join(OUT, "ENV_" + name + ".glb")
    tris = sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons)
    print("PIECE %-28s %6d triangles %3d objects" % (name, tris, len(objs)))
    dc.export_glb(path, selection=objs, images=False)
    _write_import(path, {"import_script/path": '"%s"' % POST_IMPORT})
    for o in objs:
        bpy.data.objects.remove(o)


def move(objs, offset=(0, 0, 0), rot_z=0.0):
    """Transforms the mesh data of `objs` (rotation about Z, then offset)."""
    m = Matrix.Translation(offset) @ Matrix.Rotation(rot_z, 4, "Z")
    for o in objs:
        o.data.transform(m)
    return objs


def beam(name, a, b, w, m, h=None, bevel=None, uv=2.0):
    """Square (w x h) timber between points a and b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    h = w if h is None else h
    o = dc.box(name, (d.length, w, h), (0, 0, 0), m, bevel=min(w, h) * 0.1 if bevel is None else bevel)
    q = Vector((1, 0, 0)).rotation_difference(d.normalized())
    o.data.transform(Matrix.Translation((a + b) * 0.5) @ q.to_matrix().to_4x4())
    dc.box_uv(o, uv)
    return o


def log(name, a, b, r, m, sides=8, r2=None, uv=1.5):
    o = dc.tube(name, [a, b], [r, r if r2 is None else r2], m, sides=sides)
    dc.box_uv(o, uv)
    return o


def rock(name, m, size=1.0, seed=0, squash=0.6, stretch=(1.0, 0.85), detail=1, amount=0.18):
    """Displaced boulder. Small stones (< 0.55 m) skip the subdivision: 260 instead of 1,100 triangles."""
    small = size < 0.55
    o = dc.sphere(name, size, (0, 0, size * squash * 0.5), m, scale=(stretch[0], stretch[1], squash),
                  segs=10 if small else 14, rings=7 if small else 10)
    if not small and detail > 0:
        dc.subdivide(o, detail)
    dc.displace(o, amount * size, seed, 2.2 / size)
    dc.box_uv(o, 1.0)
    return o


def stone_course(name, mm, length, z0, height, depth, seed, rows=2, soot=0.0, y=0.0, jag=0.0):
    """Rows of irregular rubble stones (house plinths, well rings, ruins)."""
    rng = np.random.default_rng(seed)
    parts = []
    rh = height / rows
    for r in range(rows):
        x = -length / 2 - (rng.uniform(0, 0.3) if r % 2 else 0.0)
        z = z0 + r * rh + rh / 2
        while x < length / 2 - 0.05:
            w = rng.uniform(0.38, 0.7)
            x0, x1 = max(x, -length / 2), min(x + w, length / 2)
            if x1 - x0 > 0.08 and not (jag > 0 and rng.random() < jag * (r + 1) / rows):
                m = mm["dark"] if rng.random() < soot else mm["stone"]
                parts.append(dc.box(name, (x1 - x0 - 0.025, depth + rng.uniform(-0.03, 0.03), rh - 0.02),
                                    ((x0 + x1) / 2, y + rng.uniform(-0.015, 0.015), z + rng.uniform(-0.01, 0.01)),
                                    m, bevel=0.035, rot=(rng.uniform(-0.02, 0.02), 0, rng.uniform(-0.03, 0.03))))
            x += w
    return parts


def prism(name, pts2d, y0, y1, m, uv=2.0):
    """Extrudes a polygon given in the XZ plane between y0 and y1 (gables, wedges)."""
    bm = bmesh.new()
    front = [bm.verts.new((x, y0, z)) for x, z in pts2d]
    back = [bm.verts.new((x, y1, z)) for x, z in pts2d]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(pts2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = dc.mesh_object(name, bm, m)
    for p in o.data.polygons:
        p.use_smooth = False
    dc.box_uv(o, uv)
    return o


def flat(objs):
    for o in objs:
        for p in o.data.polygons:
            p.use_smooth = False
    return objs


# ============================================================================= village: walls
def plaster_panels(name, m, x0, x1, z0, z1, holes, depth=0.2, y=0.0):
    """Plaster infill covering the rectangle minus rectangular `holes` (x0, x1, z0, z1)."""
    xs = sorted({x0, x1, *[h[0] for h in holes], *[h[1] for h in holes]})
    zs = sorted({z0, z1, *[h[2] for h in holes], *[h[3] for h in holes]})
    parts = []
    for i in range(len(xs) - 1):
        # merge vertical runs of cells that are not inside a hole
        run = None
        for k in range(len(zs) - 1):
            cx, cz = (xs[i] + xs[i + 1]) / 2, (zs[k] + zs[k + 1]) / 2
            inside = any(h[0] <= cx <= h[1] and h[2] <= cz <= h[3] for h in holes)
            if not inside:
                run = (zs[k] if run is None else run[0], zs[k + 1])
            if (inside or k == len(zs) - 2) and run is not None:
                parts.append(dc.box(name, (xs[i + 1] - xs[i], depth, run[1] - run[0]),
                                    ((xs[i] + xs[i + 1]) / 2, y, (run[0] + run[1]) / 2), m))
                run = None
    return flat(parts)


def frame_wall(name, mm, length=4.0, height=3.2, window=None, door=None, burned=False, seed=0, plinth=0.6,
               posts=None):
    """Timber-frame wall on a rubble plinth, centred on x = 0, front face at y = -0.15.

    window / door: (x_centre, width) of an opening. burned: charred, broken frame with holes."""
    rng = np.random.default_rng(seed)
    wood = mm["char"] if burned else mm["timber"]
    daub = mm["plaster_soot"] if burned else mm["plaster"]
    parts = []
    half = length / 2
    top = height
    sill_z = plinth + 0.2
    # plinth (interrupted by the door)
    if door is None:
        parts += stone_course(name + "_Plinth", mm, length + 0.1, 0.0, plinth, 0.42, seed, soot=0.6 if burned else 0.12)
    else:
        dx, dw = door
        left = (dx - dw / 2) - (-half)
        right = half - (dx + dw / 2)
        for seg_len, cx in ((left, -half + left / 2), (right, half - right / 2)):
            if seg_len > 0.15:
                ps = stone_course(name + "_Plinth", mm, seg_len, 0.0, plinth, 0.42, seed + abs(int(cx * 10)) + 7, soot=0.12)
                parts += move(ps, (cx, 0, 0))
        parts.append(dc.box(name + "_Step", (dw + 0.5, 0.7, 0.18), (dx, -0.3, 0.09), mm["stone"], bevel=0.03))
    # frame: sill, plate, posts, rail, braces
    if posts is None:
        bays = max(2, round(length / 1.6))
        posts = [-half + 0.1 + i * (length - 0.2) / bays for i in range(bays + 1)]
    holes = []
    if window is not None:
        wx, ww = window
        holes.append((wx - ww / 2, wx + ww / 2, 1.45, 2.35))
    if door is not None:
        dx, dw = door
        holes.append((dx - dw / 2, dx + dw / 2, 0.0, 2.25))

    def blocked(x):
        return any(h[0] - 0.05 < x < h[1] + 0.05 for h in holes)

    if door is None:
        parts.append(beam(name + "_Sill", (-half, 0, sill_z - 0.1), (half, 0, sill_z - 0.1), 0.3, wood, h=0.2))
    else:
        dx, dw = door
        for a, b in ((-half, dx - dw / 2 - 0.12), (dx + dw / 2 + 0.12, half)):
            if b - a > 0.1:
                parts.append(beam(name + "_Sill", (a, 0, sill_z - 0.1), (b, 0, sill_z - 0.1), 0.3, wood, h=0.2))
    plate_end = half
    if burned:
        plate_end = half - rng.uniform(0.6, 1.6)
    parts.append(beam(name + "_Plate", (-half, 0, top - 0.1), (plate_end, 0, top - 0.1 - (0.25 if burned else 0)),
                      0.3, wood, h=0.2))
    rail_z = 1.4
    for i, x in enumerate(posts):
        broken = burned and rng.random() < 0.35
        ztop = top - 0.2 if not broken else rng.uniform(1.4, 2.4)
        parts.append(beam(name + "_Post", (x, 0, sill_z), (x, 0, ztop), 0.3, wood, h=0.24))
        if i < len(posts) - 1:
            xn = posts[i + 1]
            mid = (x + xn) / 2
            if not blocked(mid):
                parts.append(beam(name + "_Rail", (x + 0.12, 0, rail_z), (xn - 0.12, 0, rail_z), 0.28, wood, h=0.16))
                if not (burned and rng.random() < 0.4):
                    if i % 2 == 0:
                        parts.append(beam(name + "_Brace", (x + 0.1, 0, sill_z + 0.05), (mid, 0, rail_z), 0.28, wood,
                                          h=0.14))
                        parts.append(beam(name + "_Brace", (mid, 0, rail_z + 0.08), (xn - 0.1, 0, top - 0.25), 0.28,
                                          wood, h=0.14))
                    else:
                        parts.append(beam(name + "_Brace", (xn - 0.1, 0, sill_z + 0.05), (mid, 0, rail_z), 0.28, wood,
                                          h=0.14))
                        parts.append(beam(name + "_Brace", (mid, 0, rail_z + 0.08), (x + 0.1, 0, top - 0.25), 0.28,
                                          wood, h=0.14))
    # openings: frame, sill and contents
    if window is not None:
        wx, ww = window
        x0, x1, z0, z1 = wx - ww / 2, wx + ww / 2, 1.45, 2.35
        for x in (x0 - 0.08, x1 + 0.08):
            parts.append(beam(name + "_WinJamb", (x, 0, sill_z), (x, 0, top - 0.2), 0.16, wood, h=0.32))
        parts.append(beam(name + "_WinHead", (x0 - 0.16, 0, z1 + 0.08), (x1 + 0.16, 0, z1 + 0.08), 0.32, wood, h=0.16))
        parts.append(beam(name + "_WinSill", (x0 - 0.22, -0.04, z0 - 0.07), (x1 + 0.22, -0.04, z0 - 0.07), 0.4, wood,
                          h=0.12))
        parts.append(dc.box(name + "_WinDark", (ww, 0.04, z1 - z0), (wx, 0.06, (z0 + z1) / 2), mm["void"]))
        # mullion cross
        parts.append(beam(name + "_Mullion", (wx, -0.02, z0), (wx, -0.02, z1), 0.05, wood, h=0.06))
        parts.append(beam(name + "_Mullion", (x0, -0.02, (z0 + z1) / 2), (x1, -0.02, (z0 + z1) / 2), 0.05, wood, h=0.06))
        if not burned:  # shutters swung open against the wall
            for side, x in ((-1, x0 - 0.1), (1, x1 + 0.1)):
                sw = ww / 2
                for k in range(3):
                    parts.append(dc.box(name + "_Shutter", (sw / 3 - 0.01, 0.035, z1 - z0 - 0.04),
                                        (x + side * (k + 0.5) * sw / 3, -0.21, (z0 + z1) / 2), mm["planks"], bevel=0.008))
                parts.append(dc.box(name + "_ShutterBatten", (sw - 0.04, 0.03, 0.08), (x + side * sw / 2, -0.235, z0 + 0.15),
                                    mm["planks"]))
                parts.append(dc.box(name + "_ShutterBatten", (sw - 0.04, 0.03, 0.08), (x + side * sw / 2, -0.235, z1 - 0.15),
                                    mm["planks"]))
        else:
            parts.append(dc.box(name + "_ShutterHanging", (ww / 2 - 0.02, 0.035, z1 - z0 - 0.1),
                                (x1 + 0.2, -0.25, (z0 + z1) / 2 - 0.15), mm["char"], bevel=0.008, rot=(0.2, 0.3, 0.5)))
    if door is not None:
        dx, dw = door
        x0, x1 = dx - dw / 2, dx + dw / 2
        for x in (x0 - 0.09, x1 + 0.09):
            parts.append(beam(name + "_DoorPost", (x, 0, 0.0), (x, 0, top - 0.2), 0.18, wood, h=0.32))
        parts.append(beam(name + "_Lintel", (x0 - 0.2, 0, 2.34), (x1 + 0.2, 0, 2.34), 0.32, wood, h=0.2))
        if not burned:
            n = 5
            for k in range(n):
                parts.append(dc.box(name + "_DoorPlank", (dw / n - 0.012, 0.06, 2.2),
                                    (x0 + (k + 0.5) * dw / n, 0.02, 1.12 + 0.06), mm["planks"], bevel=0.01))
            for z in (0.55, 1.75):
                parts.append(dc.box(name + "_DoorBand", (dw - 0.06, 0.03, 0.07), (dx, -0.025, z), mm["iron"]))
            parts.append(dc.lathe(name + "_DoorRing", [(0.06, -0.012), (0.075, 0.0), (0.06, 0.012)], mm["iron"],
                                  segments=10, center=(0, 0, 0)))
            ring = parts[-1]
            ring.data.transform(Matrix.Translation((dx + dw * 0.3, -0.06, 1.15)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
        else:
            parts.append(dc.box(name + "_DoorDark", (dw, 0.04, 2.25), (dx, 0.08, 1.125), mm["void"]))
            parts.append(dc.box(name + "_DoorFallen", (dw * 0.9, 0.06, 2.0), (dx + 0.2, -1.05, 0.16), mm["char"],
                                bevel=0.01, rot=(1.45, 0, 0.25)))
    # infill
    holes_daub = list(holes)
    if burned:  # a few burned-through panels
        for _ in range(2):
            hx = rng.uniform(-half + 0.5, half - 0.5)
            holes_daub.append((hx - 0.35, hx + 0.35, rng.uniform(1.6, 2.0), top))
    parts += plaster_panels(name + "_Daub", daub, -half, half, sill_z, top - 0.2, holes_daub, 0.16)
    if burned:
        for hx0, hx1, hz0, hz1 in holes_daub[len(holes):]:
            parts.append(dc.box(name + "_HoleDark", (hx1 - hx0, 0.03, hz1 - hz0), ((hx0 + hx1) / 2, 0.0, (hz0 + hz1) / 2),
                                mm["void"]))
    return parts


def gable(name, mm, width=5.0, rise=2.5, burned=False, seed=0):
    """Triangular gable on top of a side wall (base at z = 0), plaster with a king post."""
    wood = mm["char"] if burned else mm["timber"]
    daub = mm["plaster_soot"] if burned else mm["plaster"]
    half = width / 2
    parts = [prism(name + "_Daub", [(-half + 0.1, 0.0), (half - 0.1, 0.0), (0.0, rise - 0.12)], -0.1, 0.1, daub)]
    parts.append(beam(name + "_Tie", (-half, 0, 0.1), (half, 0, 0.1), 0.3, wood, h=0.2))
    parts.append(beam(name + "_KingPost", (0, 0, 0.2), (0, 0, rise - 0.1), 0.22, wood))
    for s in (-1, 1):
        parts.append(beam(name + "_Strut", (s * 0.12, 0, 0.6), (s * half * 0.55, 0, 0.2), 0.18, wood, h=0.14))
        parts.append(beam(name + "_Strut", (s * 0.12, 0, rise * 0.55), (s * half * 0.5, 0, rise * 0.25), 0.18, wood,
                          h=0.14))
    return parts


def roof(name, mm, length=6.0, span=5.0, pitch=45.0, overhang=0.45, eave_z=3.2, seed=0, burned=False,
         chimney_x=None):
    """Gable roof along X: rafters, ridge, barge boards and overlapping shingle courses."""
    rng = np.random.default_rng(seed)
    t = math.tan(math.radians(pitch))
    half = span / 2
    rise = half * t
    ridge_z = eave_z + rise
    slope_len = (half + overhang) / math.cos(math.radians(pitch))
    parts = []
    wood = mm["char"] if burned else mm["timber"]
    shingle = mm["char"] if burned else mm["shingle"]
    lx = length / 2 + overhang
    parts.append(beam(name + "_Ridge", (-lx, 0, ridge_z + 0.02), (lx, 0, ridge_z + 0.02), 0.22, wood))
    nraft = int(length / 0.9) + 1
    for i in range(nraft):
        x = -length / 2 + i * length / (nraft - 1)
        if burned and rng.random() < 0.3:
            continue
        for s in (-1, 1):
            a = (x, 0.0, ridge_z)
            b = (x, s * (half + overhang), eave_z - overhang * t)
            if burned and rng.random() < 0.5:  # snapped rafter
                f = rng.uniform(0.35, 0.7)
                b = (x, s * (half + overhang) * f, ridge_z - (ridge_z - b[2]) * f)
            parts.append(beam(name + "_Rafter", a, b, 0.14, wood, h=0.18))
    if burned:
        keep_from = rng.uniform(0.25, 0.45)  # only one end keeps its shingles
    rows = int(slope_len / 0.26)
    for s in (-1, 1):
        for r in range(rows):
            f = (r + 0.5) / rows
            y = s * (half + overhang) * (1 - f)
            z = (eave_z - overhang * t) + (ridge_z - (eave_z - overhang * t)) * f + 0.12
            x0, x1 = -lx, lx
            if burned:
                x1 = -lx + 2 * lx * keep_from * rng.uniform(0.8, 1.2)
                if r > rows * 0.8:
                    continue
            if chimney_x is not None and not burned:
                pass
            tilt = math.radians(pitch) + math.radians(rng.uniform(5.0, 9.0))
            # each course is split into 2-4 runs of slightly different tone, like re-laid patches
            cuts = sorted(rng.uniform(x0 + 0.6, x1 - 0.6, rng.integers(1, 4)))
            edges = [x0] + list(cuts) + [x1]
            for a, b in zip(edges, edges[1:]):
                m = shingle if burned or rng.random() < 0.7 else mm["shingle_dark"]
                parts.append(dc.box(name + "_Course", (b - a - 0.01, 0.36, 0.05),
                                    ((a + b) / 2, y + rng.uniform(-0.015, 0.015), z + rng.uniform(-0.01, 0.01)),
                                    m, rot=(-s * tilt, 0, rng.uniform(-0.01, 0.01))))
    if not burned:  # ridge cap and barge boards
        for s in (-1, 1):
            parts.append(dc.box(name + "_Cap", (2 * lx + 0.1, 0.26, 0.05), (0, s * 0.09, ridge_z + 0.2), shingle,
                                bevel=0.01, rot=(-s * math.radians(pitch), 0, 0)))
            for e in (-1, 1):
                a = (e * (lx + 0.02), 0.0, ridge_z + 0.12)
                b = (e * (lx + 0.02), s * (half + overhang + 0.05), eave_z - overhang * t + 0.05)
                parts.append(beam(name + "_Barge", a, b, 0.06, mm["planks"], h=0.26))
    return parts


def chimney(name, mm, height=7.0, seed=0, soot=False):
    rng = np.random.default_rng(seed)
    parts = []
    z = 0.0
    k = 0
    while z < height - 0.3:
        h = rng.uniform(0.28, 0.36)
        m = mm["dark"] if (soot or z > height - 1.0) and rng.random() < 0.7 else mm["stone"]
        parts.append(dc.box(name, (0.86 + rng.uniform(-0.03, 0.03), 0.86 + rng.uniform(-0.03, 0.03), h - 0.015),
                            (rng.uniform(-0.015, 0.015), rng.uniform(-0.015, 0.015), z + h / 2), m, bevel=0.03,
                            rot=(0, 0, (k % 2) * 0.03)))
        z += h
        k += 1
    parts.append(dc.box(name + "_Cap", (1.05, 1.05, 0.12), (0, 0, z + 0.06), mm["dark"], bevel=0.02))
    parts.append(dc.box(name + "_Flue", (0.5, 0.5, 0.06), (0, 0, z + 0.1), mm["void"]))
    return parts


def house(name, mm, length, depth=5.0, height=3.2, burned=False, seed=0, door_x=0.0, windows_front=(),
          windows_back=(), windows_side=(), chimney_side=1):
    """A closed timber-frame house: 4 walls, 2 gables, roof, chimney. Pivot at the footprint centre."""
    rng = np.random.default_rng(seed)
    parts = []
    hd = depth / 2
    hl = length / 2
    # front (-Y) and back (+Y) long walls
    front_win = windows_front[0] if windows_front else None
    w = frame_wall(name + "_Front", mm, length, height, window=front_win, door=(door_x, 1.1), burned=burned,
                   seed=seed + 1)
    for extra in windows_front[1:]:
        w += frame_wall_window_only(name, mm, extra, height, burned)
    parts += move(w, (0, -hd + 0.15, 0))
    back_win = windows_back[0] if windows_back else None
    w = frame_wall(name + "_Back", mm, length, height, window=back_win, burned=burned, seed=seed + 2)
    parts += move(w, (0, hd - 0.15, 0), math.pi)
    # side walls (between the long walls) + gables
    for s in (-1, 1):
        win = windows_side[0] if (windows_side and s == 1) else None
        w = frame_wall(name + "_Side", mm, depth - 0.3, height, window=win, burned=burned, seed=seed + 3 + s)
        if not burned or s == -1:
            w += move(gable(name + "_Gable", mm, depth, depth / 2, burned, seed + 5), (0, 0, height))
        parts += move(w, (s * (hl - 0.15), 0, 0), s * math.pi / 2)
    parts += roof(name + "_Roof", mm, length, depth, 45.0, 0.45, height, seed + 7, burned)
    if chimney_side != 0:
        cx = chimney_side * (hl - 1.1)
        parts += move(chimney(name + "_Chimney", mm, height + depth / 2 + 1.4, seed + 9, soot=burned),
                      (cx, hd * 0.35, 0))
    return parts


def frame_wall_window_only(name, mm, window, height, burned):
    return []


# ----------------------------------------------------------------------------- village pieces
@piece("Village_Wall")
def village_wall(mm):
    return frame_wall("VWall", mm, 4.0, 3.2, seed=11)


@piece("Village_Wall_Window")
def village_wall_window(mm):
    return frame_wall("VWallWin", mm, 4.0, 3.2, window=(0.9, 0.9), seed=12)


@piece("Village_Wall_Door")
def village_wall_door(mm):
    return frame_wall("VWallDoor", mm, 4.0, 3.2, door=(0.0, 1.1), seed=13)


@piece("Village_Wall_Burned")
def village_wall_burned(mm):
    return frame_wall("VWallBurn", mm, 4.0, 3.2, window=(-0.9, 0.9), burned=True, seed=14)


@piece("Village_Gable")
def village_gable(mm):
    return gable("VGable", mm, 5.0, 2.5, seed=15)


@piece("Village_Roof")
def village_roof(mm):
    return roof("VRoof", mm, 4.0, 5.0, 45.0, 0.0, 0.0, seed=16)


@piece("Village_Chimney")
def village_chimney(mm):
    return chimney("VChimney", mm, 7.0, 17)


@piece("Village_House_Small")
def village_house_small(mm):
    return house("VHouseS", mm, 6.0, 5.0, seed=21, door_x=-0.9, windows_front=[(1.4, 0.9)],
                 windows_back=[(-1.0, 0.9)], windows_side=[(0.0, 0.8)])


@piece("Village_House_Long")
def village_house_long(mm):
    parts = house("VHouseL", mm, 10.0, 5.5, seed=31, door_x=-2.2, windows_front=[(2.2, 1.0)],
                  windows_back=[(1.5, 1.0)], windows_side=[(0.0, 0.8)], chimney_side=-1)
    # lean-to woodstore on the right gable
    parts += [beam("VLeanPost", (5.9, y, 0), (5.9, y, 2.0), 0.16, mm["timber"]) for y in (-1.8, 1.8)]
    parts += [dc.box("VLeanRoof", (1.4, 4.2, 0.05), (5.55, 0, 2.15), mm["shingle"], bevel=0.01, rot=(0, 0.35, 0))]
    for k in range(5):
        for j in range(3):
            parts.append(log("VLeanLog", (5.3 + j * 0.22, -1.6, 0.12 + k * 0.21), (5.3 + j * 0.22, 1.6, 0.12 + k * 0.21),
                             0.1, mm["bark"] if (k + j) % 2 else mm["planks"], sides=7))
    return parts


@piece("Village_House_Burned")
def village_house_burned(mm):
    parts = house("VHouseB", mm, 6.0, 5.0, burned=True, seed=41, door_x=0.6, windows_front=[(-1.4, 0.9)],
                  windows_back=[(1.0, 0.9)], chimney_side=-1)
    rng = np.random.default_rng(42)
    for k in range(9):  # fallen charred beams and rubble inside
        a = Vector((rng.uniform(-2.2, 2.2), rng.uniform(-1.8, 1.8), rng.uniform(0.1, 0.5)))
        d = Vector((rng.normal(), rng.normal(), rng.uniform(0.1, 0.6))).normalized() * rng.uniform(1.2, 2.6)
        parts.append(beam("VBDebris", a, a + d, 0.2, mm["char"]))
    for k in range(7):
        r = rock("VBRubble", mm["dark"], rng.uniform(0.25, 0.5), 43 + k, 0.5)
        r.data.transform(Matrix.Translation((rng.uniform(-2.2, 2.2), rng.uniform(-1.8, 1.8), 0)))
        parts.append(r)
    for k in range(6):
        e = dc.sphere("VBEmber", rng.uniform(0.08, 0.16), (rng.uniform(-2, 2), rng.uniform(-1.6, 1.6), 0.05),
                      mm["ember"], scale=(1.4, 1.0, 0.4), segs=8, rings=5)
        parts.append(e)
    return parts


@piece("Village_Palisade")
def village_palisade(mm):
    rng = np.random.default_rng(51)
    parts = []
    x = -2.0
    while x < 2.0:
        r = rng.uniform(0.12, 0.16)
        h = rng.uniform(3.1, 3.7)
        lean = rng.uniform(-0.04, 0.04)
        top = (x + 0.0, lean, h)
        parts.append(log("PalLog", (x + r, 0, -0.3), (x + r, lean, h - 0.35), r, mm["bark"], sides=8, r2=r * 0.92))
        parts.append(dc.cone("PalTip", r * 0.92, 0.01, 0.5, (x + r, lean, h - 0.1), mm["planks"], segs=8))
        x += 2 * r + 0.015
    for z in (0.9, 2.4):
        parts.append(beam("PalRail", (-2.05, 0.24, z), (2.05, 0.24, z), 0.16, mm["timber"], h=0.2))
        for xx in (-1.3, 0.1, 1.5):
            parts.append(dc.lathe("PalRope", [(0.17, -0.06), (0.2, 0.0), (0.17, 0.06)], mm["rope"], segments=10,
                                  center=(xx, 0.08, z)))
    return parts


@piece("Village_Watchtower")
def village_watchtower(mm):
    parts = []
    h = 7.0
    for sx in (-1.3, 1.3):
        for sy in (-1.3, 1.3):
            parts.append(log("WTPost", (sx * 1.08, sy * 1.08, 0), (sx, sy, h), 0.16, mm["bark"], sides=8))
    for z in (1.5, 3.2):
        for a, b in (((-1.3, -1.3), (1.3, -1.3)), ((1.3, -1.3), (1.3, 1.3)), ((1.3, 1.3), (-1.3, 1.3)),
                     ((-1.3, 1.3), (-1.3, -1.3))):
            parts.append(beam("WTBrace", (a[0], a[1], z), (b[0], b[1], z + 1.4), 0.12, mm["timber"]))
    parts.append(dc.box("WTFloor", (3.2, 3.2, 0.14), (0, 0, 4.6), mm["planks"], bevel=0.01))
    for side in range(4):
        rot = side * math.pi / 2
        rail = [beam("WTRail", (-1.5, -1.5, 5.6), (1.5, -1.5, 5.6), 0.1, mm["timber"])]
        for k in range(8):
            rail.append(dc.box("WTBoard", (0.33, 0.04, 0.9), (-1.35 + k * 0.385, -1.55, 5.05), mm["planks"], bevel=0.005))
        parts += move(rail, (0, 0, 0), rot)
    # pyramid roof
    parts.append(dc.cone("WTRoof", 2.6, 0.05, 1.8, (0, 0, h + 0.9), mm["straw_old"], segs=4,
                         rot=(0, 0, math.pi / 4)))
    # ladder
    for x in (-0.25, 0.25):
        parts.append(beam("WTLadder", (x, -2.4, 0), (x, -1.45, 4.6), 0.07, mm["timber"]))
    for k in range(11):
        f = (k + 0.5) / 11
        parts.append(beam("WTRung", (-0.25, -2.4 + 0.95 * f, 4.6 * f), (0.25, -2.4 + 0.95 * f, 4.6 * f), 0.04,
                          mm["timber"]))
    return parts


@piece("Village_Well")
def village_well(mm):
    parts = []
    n = 12
    for row in range(3):
        for k in range(n):
            a = (k + 0.5 * (row % 2)) * 2 * math.pi / n
            o = dc.box("WellStone", (0.6, 0.36, 0.28), (0, 0, 0), mm["stone"] if (k + row) % 4 else mm["dark"],
                       bevel=0.035)
            o.data.transform(Matrix.Translation((math.cos(a) * 0.95, math.sin(a) * 0.95, 0.15 + row * 0.29))
                             @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
            dc.box_uv(o, 2.0)
            parts.append(o)
    parts.append(dc.lathe("WellRim", [(0.78, 0.95), (1.2, 0.95), (1.2, 1.02), (0.78, 1.02)], mm["stone"], segments=24))
    parts.append(dc.lathe("WellWater", [(0.0, 0.5), (0.8, 0.5)], mm["void"], segments=16))
    for x in (-1.05, 1.05):
        parts.append(beam("WellPost", (x, 0, 0.3), (x, 0, 2.5), 0.16, mm["timber"]))
    parts.append(log("WellWinch", (-1.15, 0, 2.0), (1.15, 0, 2.0), 0.09, mm["planks"], sides=10))
    parts.append(dc.lathe("WellRopeCoil", [(0.13, -0.25), (0.14, 0.0), (0.13, 0.25)], mm["rope"], segments=12,
                          center=(0, 0, 0)))
    parts[-1].data.transform(Matrix.Translation((0, 0, 2.0)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    parts.append(log("WellRope", (0.1, 0, 1.92), (0.1, 0, 1.25), 0.015, mm["rope"], sides=5))
    parts.append(dc.lathe("WellBucket", [(0.0, 0.0), (0.16, 0.0), (0.2, 0.32), (0.18, 0.32), (0.14, 0.03), (0.0, 0.03)],
                          mm["planks"], segments=12, center=(0.1, 0, 0.95)))
    parts.append(beam("WellCrank", (1.2, 0, 2.0), (1.35, 0, 1.75), 0.04, mm["iron"]))
    for s in (-1, 1):
        parts.append(dc.box("WellRoof", (2.8, 1.2, 0.05), (0, s * 0.5, 2.85), mm["shingle"], bevel=0.01,
                            rot=(-s * 0.6, 0, 0)))
    parts.append(beam("WellRidge", (-1.4, 0, 3.17), (1.4, 0, 3.17), 0.1, mm["timber"]))
    return parts


@piece("Village_BellTower")
def village_belltower(mm):
    parts = []
    h = 9.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(beam("BTPost", (sx * 1.6, sy * 1.6, 0.6), (sx * 1.3, sy * 1.3, h), 0.3, mm["timber"]))
    parts += stone_course("BTBase", mm, 3.8, 0.0, 0.6, 3.8, 61, rows=2)
    for z0, z1 in ((0.8, 3.6), (3.6, 6.4)):
        f0 = 1.6 - 0.3 * (z0 - 0.6) / (h - 0.6)
        f1 = 1.6 - 0.3 * (z1 - 0.6) / (h - 0.6)
        for side in range(4):
            br = [beam("BTBrace", (-f0, -f0, z0), (f1, -f1, z1), 0.18, mm["timber"]),
                  beam("BTBrace", (f0, -f0, z0), (-f1, -f1, z1), 0.18, mm["timber"]),
                  beam("BTGirt", (-f1, -f1, z1), (f1, -f1, z1), 0.24, mm["timber"])]
            parts += move(br, (0, 0, 0), side * math.pi / 2)
    # boarded lower storey
    for side in range(4):
        boards = []
        for k in range(11):
            x = -1.45 + k * 0.29
            boards.append(dc.box("BTBoard", (0.27, 0.04, 2.8), (x, -1.52, 2.2), mm["planks"], bevel=0.006,
                                 rot=(0.035, 0, 0)))
        parts += move(boards, (0, 0, 0), side * math.pi / 2)
    # belfry floor, bell and roof
    parts.append(dc.box("BTFloor", (2.9, 2.9, 0.12), (0, 0, 6.5), mm["planks"], bevel=0.01))
    parts.append(beam("BTYoke", (-1.3, 0, 8.3), (1.3, 0, 8.3), 0.22, mm["timber"]))
    parts.append(dc.lathe("BTBell", [(0.0, 0.0), (0.62, 0.0), (0.6, 0.12), (0.48, 0.5), (0.36, 0.9), (0.3, 1.05),
                                     (0.0, 1.08)], mm["brass"], segments=20, center=(0, 0, 7.05)))
    parts.append(dc.box("BTRoofBase", (3.4, 3.4, 0.15), (0, 0, h + 0.05), mm["timber"], bevel=0.02))
    parts.append(dc.cone("BTRoof", 2.85, 0.06, 3.2, (0, 0, h + 1.7), mm["shingle"], segs=4, rot=(0, 0, math.pi / 4)))
    parts.append(dc.tube("BTSpire", [(0, 0, h + 3.2), (0, 0, h + 4.1)], [0.05, 0.02], mm["iron"], sides=6))
    return parts


@piece("Village_Fence_Broken")
def village_fence_broken(mm):
    parts = [beam("FBPost", (-1, 0, 0), (-1, 0, 1.1), 0.13, mm["timber"]),
             beam("FBPost", (1, 0, 0), (1.05, 0.1, 0.85), 0.13, mm["char"])]
    parts.append(beam("FBRail", (-1.05, 0, 0.85), (0.4, 0, 0.75), 0.1, mm["timber"], h=0.08))
    parts.append(beam("FBRail", (-1.05, 0, 0.4), (1.05, 0.02, 0.38), 0.1, mm["timber"], h=0.08))
    parts.append(beam("FBRail", (0.3, -0.3, 0.05), (1.4, -0.55, 0.3), 0.1, mm["char"], h=0.08))
    return parts


@piece("Village_Haystack")
def village_haystack(mm):
    o = dc.sphere("Hay", 1.3, (0, 0, 0.55), mm["straw"], scale=(1.0, 0.95, 1.1), segs=16, rings=10)
    dc.subdivide(o, 1)
    for v in o.data.vertices:
        if v.co.z < 0:
            v.co.z *= 0.15
    dc.displace(o, 0.08, 71, 3.0)
    dc.box_uv(o, 1.0)
    parts = [o, log("HayPole", (0, 0, 0.4), (0.05, 0, 2.6), 0.04, mm["timber"], sides=6)]
    cap = dc.sphere("HayCap", 0.55, (0, 0, 1.95), mm["straw_old"], scale=(1.0, 1.0, 0.6), segs=12, rings=6)
    dc.displace(cap, 0.04, 72, 4.0)
    parts.append(cap)
    return parts


def wheel(name, mm, r=0.55, spokes=10, width=0.1):
    parts = [dc.lathe(name + "_Rim", [(r - 0.06, -width / 2), (r, -width / 2), (r, width / 2), (r - 0.06, width / 2)],
                      mm["planks"], segments=24),
             dc.lathe(name + "_Tyre", [(r, -width / 2), (r + 0.015, -width / 2), (r + 0.015, width / 2), (r, width / 2)],
                      mm["iron"], segments=24),
             dc.lathe(name + "_Hub", [(0.0, -0.12), (0.09, -0.12), (0.11, 0.0), (0.09, 0.12), (0.0, 0.12)], mm["planks"],
                      segments=10)]
    for k in range(spokes):
        a = k * 2 * math.pi / spokes
        parts.append(beam(name + "_Spoke", (math.cos(a) * 0.08, math.sin(a) * 0.08, 0),
                          (math.cos(a) * (r - 0.05), math.sin(a) * (r - 0.05), 0), 0.035, mm["planks"]))
    return parts


def oriented(parts, pos, axis_rot):
    m = Matrix.Translation(pos) @ axis_rot
    for o in parts:
        o.data.transform(m)
    return parts


@piece("Village_Cart")
def village_cart(mm):
    parts = [dc.box("CartBed", (1.5, 2.6, 0.08), (0, 0, 0.75), mm["planks"], bevel=0.01)]
    for s in (-1, 1):
        parts.append(dc.box("CartSide", (0.05, 2.6, 0.45), (s * 0.73, 0, 1.0), mm["planks"], bevel=0.01))
        for y in (-1.1, 0.0, 1.1):
            parts.append(beam("CartStake", (s * 0.77, y, 0.7), (s * 0.82, y, 1.3), 0.06, mm["timber"]))
        parts.append(beam("CartShaft", (s * 0.5, -1.2, 0.68), (s * 0.45, -3.2, 0.62), 0.08, mm["timber"]))
    parts.append(dc.box("CartBack", (1.5, 0.05, 0.4), (0, 1.3, 0.97), mm["planks"], bevel=0.01))
    parts.append(log("CartAxle", (-0.95, 0.2, 0.56), (0.95, 0.2, 0.56), 0.05, mm["iron"], sides=8))
    for s in (-1, 1):
        parts += oriented(wheel("CartWheel", mm), (s * 0.9, 0.2, 0.56), Matrix.Rotation(math.pi / 2, 4, "Y"))
    hay = dc.sphere("CartHay", 0.9, (0, 0.1, 1.15), mm["straw"], scale=(0.8, 1.45, 0.45), segs=14, rings=8)
    dc.displace(hay, 0.07, 81, 3.0)
    parts.append(hay)
    return parts


@piece("Village_Cart_Broken")
def village_cart_broken(mm):
    parts = village_cart(mm)
    # tip the whole cart onto its left side wheel-less corner, one wheel lying in front
    tilt = Matrix.Translation((0, 0, -0.25)) @ Matrix.Rotation(0.32, 4, "Y")
    keep = []
    for o in parts:
        if o.name.startswith("CartWheel") and o.data.vertices[0].co.x < 0:
            bpy.data.objects.remove(o)
            continue
        o.data.transform(tilt)
        if o.name.startswith("CartHay"):
            o.data.materials[0] = mm["straw_old"]
        keep.append(o)
    keep += oriented(wheel("CartWheelLoose", mm), (-1.4, -0.9, 0.06), Matrix.Rotation(0.05, 4, "X"))
    return keep


@piece("Village_Woodpile")
def village_woodpile(mm):
    parts = []
    rng = np.random.default_rng(91)
    for row in range(5):
        n = 8 - (row % 2)
        for k in range(n):
            x = -1.2 + (k + 0.5 * (row % 2)) * 0.32
            r = rng.uniform(0.12, 0.15)
            parts.append(log("WPLog", (x, -0.6, 0.14 + row * 0.26), (x + rng.uniform(-0.03, 0.03), 0.6, 0.14 + row * 0.26),
                             r, mm["bark"], sides=8))
            parts.append(dc.lathe("WPEnd", [(0.0, 0.0), (r * 0.95, 0.0)], mm["planks"], segments=8,
                                  center=(0, 0, 0)))
            parts[-1].data.transform(Matrix.Translation((x, -0.605, 0.14 + row * 0.26)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for x in (-1.45, 1.45):
        parts.append(beam("WPPost", (x, 0, 0), (x, 0, 1.6), 0.12, mm["timber"]))
    parts.append(log("WPAxeHandle", (0.9, -0.8, 0.05), (1.4, -1.3, 0.35), 0.03, mm["planks"], sides=6))
    parts.append(dc.box("WPAxeHead", (0.08, 0.2, 0.14), (1.42, -1.32, 0.38), mm["iron"], bevel=0.01, rot=(0.6, 0, 0.8)))
    return parts


@piece("Village_Stall")
def village_stall(mm):
    parts = [dc.box("StallTable", (2.6, 1.1, 0.08), (0, 0, 0.95), mm["planks"], bevel=0.01),
             dc.box("StallFront", (2.6, 0.04, 0.8), (0, -0.53, 0.52), mm["planks"], bevel=0.005)]
    for x in (-1.25, 1.25):
        parts.append(beam("StallPost", (x, -0.5, 0), (x, -0.5, 2.2), 0.1, mm["timber"]))
        parts.append(beam("StallPost", (x, 0.5, 0), (x, 0.5, 2.6), 0.1, mm["timber"]))
    awning = dc.box("StallAwning", (2.9, 1.6, 0.03), (0, -0.05, 2.45), mm["cloth"], rot=(-0.3, 0, 0))
    parts.append(awning)
    rng = np.random.default_rng(95)
    for k in range(4):  # baskets and sacks
        parts.append(dc.lathe("StallBasket", [(0.0, 0.0), (0.2, 0.0), (0.25, 0.22), (0.22, 0.22), (0.0, 0.04)],
                              mm["straw_old"], segments=10, center=(-0.9 + k * 0.6, 0.05, 0.99)))
        parts.append(dc.sphere("StallGoods", 0.16, (-0.9 + k * 0.6, 0.05, 1.18),
                               [mm["brass"], mm["straw"], mm["rust"], mm["leaf"]][k], scale=(1, 1, 0.45), segs=8, rings=5))
    for k in range(3):
        parts.append(dc.sphere("StallSack", 0.3, (-0.8 + k * 0.7, 0.9, 0.3), mm["cloth"], scale=(1, 0.85, 1.1), segs=10,
                               rings=7))
    return parts


@piece("Village_Signpost")
def village_signpost(mm):
    parts = [beam("SignPost", (0, 0, 0), (0, 0, 2.6), 0.13, mm["timber"])]
    for z, a, d in ((2.2, 0.35, 1), (1.8, -0.5, -1)):
        board = [dc.box("SignBoard", (1.1, 0.04, 0.26), (d * 0.6, 0, z), mm["planks"], bevel=0.01),
                 prism("SignTip", [(d * 1.15, z - 0.13), (d * 1.35, z), (d * 1.15, z + 0.13)], -0.02, 0.02, mm["planks"])]
        parts += move(board, (0, 0, 0), a)
    return parts


# ============================================================================= fortress
def merlons(name, mm, length, z, thick, y, m, width=0.9, gap=0.6, h=1.0, slit=True):
    parts = []
    n = int((length + gap) / (width + gap))
    span = n * width + (n - 1) * gap
    for k in range(n):
        x = -span / 2 + width / 2 + k * (width + gap)
        parts.append(dc.box(name, (width, thick, h), (x, y, z + h / 2), m, bevel=0.03))
        if slit and k % 2 == 0:
            parts.append(dc.box(name + "_Slit", (0.1, 0.02, 0.5), (x, y - thick / 2 - 0.005, z + 0.5), mm["void"]))
    return parts


def rampart(name, mm, length=8.0, height=6.0, thick=3.0, breach=False, seed=0):
    rng = np.random.default_rng(seed)
    parts = []
    m = mm["ashlar"]
    # sloped base (batter) on the front; a breach splits it so the gap can be walked through
    walk = height - 0.9
    if not breach:
        parts.append(dc.box(name + "_Batter", (length, thick + 0.8, 1.4), (0, 0.4, 0.7), m, bevel=0.04, taper=(1.0, 0.77)))
    else:
        for s in (-1, 1):
            seg = length / 2 - 1.2
            parts.append(dc.box(name + "_Batter", (seg, thick + 0.8, 1.4), (s * (length / 2 - seg / 2), 0.4, 0.7), m,
                                bevel=0.04, taper=(1.0, 0.77)))
    if not breach:
        parts.append(dc.box(name + "_Core", (length, thick, walk - 1.4), (0, 0, 1.4 + (walk - 1.4) / 2), m, bevel=0.04))
        parts.append(dc.box(name + "_String", (length + 0.02, thick + 0.25, 0.22), (0, 0, walk - 0.11), mm["stone"],
                            bevel=0.03))
        parts.append(dc.box(name + "_Walk", (length, thick - 0.9, 0.1), (0, 0.2, walk + 0.05), mm["dark"]))
        parts += merlons(name + "_Merlon", mm, length, walk, 0.55, -thick / 2 + 0.3, m)
        parts.append(dc.box(name + "_Parapet", (length, 0.55, 0.45), (0, -thick / 2 + 0.3, walk + 0.2), m, bevel=0.03))
        parts.append(dc.box(name + "_BackLip", (length, 0.35, 0.5), (0, thick / 2 - 0.2, walk + 0.25), m, bevel=0.03))
    else:
        # two standing halves with jagged tops and a rubble cone in the gap
        for s in (-1, 1):
            seg = length / 2 - 1.2
            cx = s * (length / 2 - seg / 2)
            parts.append(dc.box(name + "_Core", (seg, thick, walk - 1.4), (cx, 0, 1.4 + (walk - 1.4) / 2), m, bevel=0.04))
            parts.append(dc.box(name + "_String", (seg, thick + 0.25, 0.22), (cx, 0, walk - 0.11), mm["stone"], bevel=0.03))
            for k in range(5):
                bx = cx - s * seg / 2 + s * (k * 0.45 + 0.2)
                bh = rng.uniform(0.3, 1.6) * (k + 1) / 5
                parts.append(dc.box(name + "_Jag", (0.6, thick * rng.uniform(0.6, 1.0), bh),
                                    (bx, rng.uniform(-0.2, 0.2), walk - 0.4 - (1.5 - bh)), mm["ashlar_dark"], bevel=0.04,
                                    rot=(0, rng.uniform(-0.1, 0.1), 0)))
            mer = merlons(name + "_Merlon", mm, seg, walk, 0.55, -thick / 2 + 0.3, m)
            parts += move(mer, (cx, 0, 0))
        # rubble spills out of the gap on both sides; the middle 1.6 m stays low enough to walk over
        for k in range(18):
            side = -1 if k % 2 else 1
            x = rng.uniform(1.0, 2.2) * side if k < 12 else rng.uniform(-0.8, 0.8)
            size = rng.uniform(0.35, 0.75) if k < 12 else rng.uniform(0.2, 0.32)
            r = rock(name + "_Rubble", mm["stone"] if k % 3 else mm["ashlar_dark"], size, seed + k, 0.5)
            r.data.transform(Matrix.Translation((x, rng.uniform(-2.8, 2.0), 0.0)))
            parts.append(r)
    return parts


@piece("Fort_Wall")
def fort_wall(mm):
    return rampart("FWall", mm, 8.0, 6.0, 3.0, seed=101)


@piece("Fort_Wall_Breach")
def fort_wall_breach(mm):
    return rampart("FWallB", mm, 8.0, 6.0, 3.0, breach=True, seed=102)


@piece("Fort_Tower")
def fort_tower(mm):
    r = 3.2
    h = 10.0
    parts = [dc.lathe("FTowerBody", [(r + 0.7, 0.0), (r, 1.6), (r, h), (0.0, h)], mm["ashlar"], segments=32, cap_top=True)]
    dc.box_uv(parts[0], 0.5)
    for z in (5.0, h - 0.15):
        parts.append(dc.lathe("FTowerBand", [(r - 0.02, z - 0.12), (r + 0.16, z - 0.1), (r + 0.16, z + 0.1),
                                             (r - 0.02, z + 0.12)], mm["stone"], segments=32))
    n = 12
    for k in range(n):
        a = k * 2 * math.pi / n
        o = dc.box("FTowerMerlon", (1.0, 0.55, 1.1), (0, 0, 0), mm["ashlar"], bevel=0.03)
        o.data.transform(Matrix.Translation((math.cos(a) * (r - 0.2), math.sin(a) * (r - 0.2), h + 0.55))
                         @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
        dc.box_uv(o, 2.0)
        parts.append(o)
    for k, z in ((0, 3.2), (3, 6.6), (5, 3.8), (8, 7.2), (10, 4.6)):  # arrow slits
        a = k * 2 * math.pi / n + 0.26
        o = dc.box("FTowerSlit", (0.14, 0.1, 0.9), (0, 0, 0), mm["void"])
        o.data.transform(Matrix.Translation((math.cos(a) * (r + 0.02), math.sin(a) * (r + 0.02), z))
                         @ Matrix.Rotation(a + math.pi / 2, 4, "Z"))
        parts.append(o)
    parts.append(log("FTowerPole", (0, 0, h), (0, 0, h + 4.0), 0.07, mm["timber"], sides=8))
    flag = dc.box("FTowerFlag", (1.6, 0.03, 1.0), (0.85, 0, h + 3.35), mm["banner"])
    dc.subdivide(flag, 2)
    for v in flag.data.vertices:
        v.co.y += 0.12 * math.sin(v.co.x * 3.0)
    parts.append(flag)
    return parts


def arch_blocks(name, m, r_in, r_out, depth, z0, n=13, seed=0):
    parts = []
    rng = np.random.default_rng(seed)
    for k in range(n):
        a0 = math.pi * k / n
        a1 = math.pi * (k + 1) / n
        am = (a0 + a1) / 2
        pts = [(math.cos(a0) * r_in, z0 + math.sin(a0) * r_in), (math.cos(a0) * r_out, z0 + math.sin(a0) * r_out),
               (math.cos(a1) * r_out, z0 + math.sin(a1) * r_out), (math.cos(a1) * r_in, z0 + math.sin(a1) * r_in)]
        # shrink a hair for joints
        cx = math.cos(am) * (r_in + r_out) / 2
        cz = z0 + math.sin(am) * (r_in + r_out) / 2
        pts = [(cx + (x - cx) * 0.97, cz + (z - cz) * 0.97) for x, z in pts]
        parts.append(prism(name, pts, -depth / 2 - rng.uniform(0, 0.04), depth / 2, m))
    return parts


@piece("Fort_Gatehouse")
def fort_gatehouse(mm):
    """Two square towers flanking a 5.4 m passage (ENV_Gate fits at y = 0)."""
    parts = []
    m = mm["ashlar"]
    pw = 2.7  # half passage width
    for s in (-1, 1):
        cx = s * (pw + 2.2)
        parts.append(dc.box("FGTower", (4.4, 5.0, 11.0), (cx, 0.5, 5.5), m, bevel=0.05))
        parts.append(dc.box("FGTowerBatter", (5.0, 5.6, 1.4), (cx, 0.5, 0.7), m, bevel=0.04, taper=(0.88, 0.89)))
        parts.append(dc.box("FGString", (4.6, 5.2, 0.22), (cx, 0.5, 10.0), mm["stone"], bevel=0.03))
        mer = merlons("FGMerlon", mm, 4.4, 11.0, 0.5, 0.0, m)
        parts += move(mer, (cx, -2.0 + 0.25, 0))
        mer = merlons("FGMerlon", mm, 4.4, 11.0, 0.5, 0.0, m, slit=False)
        parts += move(mer, (cx, 3.0 - 0.25, 0))
        for y, z in ((-1.95, 4.0), (-1.95, 7.5)):
            parts.append(dc.box("FGSlit", (0.14, 0.04, 1.0), (cx, y, z), mm["void"]))
    # wall above the passage with an arch
    parts.append(dc.box("FGAbove", (2 * pw, 4.0, 3.0), (0, 0.5, 8.5), m, bevel=0.04))
    parts += arch_blocks("FGArch", m, pw, pw + 0.6, 4.2, 5.2, seed=111)
    parts.append(dc.box("FGArchFill", (2 * pw, 3.8, 0.4), (0, 0.5, 7.9), m))
    for s in (-1, 1):  # spandrels between the arch and the towers
        pts = [(s * pw, 5.2), (s * pw, 8.0), (s * 0.4, 8.0)]
        pts += [(s * math.cos(math.pi * k / 12) * (pw + 0.6), 5.2 + math.sin(math.pi * k / 12) * (pw + 0.6))
                for k in range(6, -1, -1)][::-1] if False else []
    parts.append(lathe_half_vault(mm, pw, 4.0, 5.2))
    mer = merlons("FGMerlon", mm, 2 * pw, 10.0, 0.5, 0.0, m)
    parts += move(mer, (0, -1.25, 0))
    # machicolation corbels over the gate
    for k in range(7):
        x = -pw + 0.4 + k * (2 * pw - 0.8) / 6
        parts.append(dc.box("FGCorbel", (0.3, 0.6, 0.5), (x, -1.75, 9.3), mm["stone"], bevel=0.03, taper=(1.0, 0.5)))
    # portcullis grooves and the gate's stone jambs
    for s in (-1, 1):
        parts.append(dc.box("FGGroove", (0.12, 0.2, 5.2), (s * (pw - 0.02), -1.2, 2.6), mm["void"]))
    # banners on the towers
    for s in (-1, 1):
        parts += move(banner_cloth("FGBanner", mm, 1.3, 3.6), (s * (pw + 2.2), -2.02, 5.6))
    return parts


def lathe_half_vault(mm, r, depth, z0):
    """Half-cylinder ceiling of the passage (barrel vault), axis along Y."""
    bm = bmesh.new()
    segs = 14
    rings = []
    for y in (-depth / 2 - 0.5, depth / 2 + 1.0):
        ring = []
        for k in range(segs + 1):
            a = math.pi * k / segs
            ring.append(bm.verts.new((math.cos(a) * r, y + 0.5, z0 + math.sin(a) * r)))
        rings.append(ring)
    for k in range(segs):
        bm.faces.new((rings[0][k], rings[0][k + 1], rings[1][k + 1], rings[1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # the vault is seen from below: point the normals down/inwards
    for f in bm.faces:
        if f.normal.z > 0:
            f.normal_flip()
    o = dc.mesh_object("FGVault", bm, mm["ashlar_dark"])
    dc.box_uv(o, 0.5)
    return o


def banner_cloth(name, mm, w, h, seed=0):
    """Hanging Ashmark banner: crimson cloth with a pointed tail and the ember crown in gold."""
    parts = [beam(name + "_Rod", (-w / 2 - 0.15, 0, 0), (w / 2 + 0.15, 0, 0), 0.06, mm["iron"])]
    pts = [(-w / 2, -0.05), (w / 2, -0.05), (w / 2, -h + 0.5), (0.0, -h), (-w / 2, -h + 0.5)]
    cloth = prism(name + "_Cloth", pts, -0.015, 0.015, mm["banner"], uv=1.0)
    parts.append(cloth)
    trim = []
    for (x0, z0), (x1, z1) in zip(pts, pts[1:] + pts[:1]):
        if z0 == z1 == -0.05:
            continue
        trim.append(beam(name + "_Trim", (x0, -0.02, z0), (x1, -0.02, z1), 0.04, mm["gold"], h=0.02))
    parts += trim
    # emblem: ember crown = a ring with three flame points above it
    cz = -h * 0.42
    parts.append(dc.lathe(name + "_Ring", [(0.22, -0.01), (0.28, -0.01), (0.28, 0.01), (0.22, 0.01)], mm["gold"],
                          segments=20))
    parts[-1].data.transform(Matrix.Translation((0, -0.025, cz)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for k, (x, hh) in enumerate(((-0.2, 0.32), (0.0, 0.48), (0.2, 0.32))):
        parts.append(prism(name + "_Flame", [(x - 0.09, cz + 0.22), (x + 0.09, cz + 0.22), (x + 0.02, cz + 0.22 + hh * 0.6),
                                            (x, cz + 0.22 + hh), (x - 0.04, cz + 0.22 + hh * 0.5)],
                           -0.03, -0.018, mm["gold"]))
    return parts


@piece("Fort_Banner")
def fort_banner(mm):
    parts = banner_cloth("FBanner", mm, 1.4, 4.0)
    return move(parts, (0, 0, 5.0))


@piece("Fort_Stairs")
def fort_stairs(mm):
    parts = []
    n = 10
    for k in range(n):
        parts.append(dc.box("FStep", (2.4, 0.32, 0.3 * (k + 1)), (0, -1.6 + k * 0.32 + 0.16, 0.15 * (k + 1)),
                            mm["stone"] if k % 3 else mm["ashlar"], bevel=0.025))
    for s in (-1, 1):
        parts.append(prism("FStairCheek", [(-1.8, 0.0), (1.6, 0.0), (1.6, 3.3), (1.3, 3.3), (-1.8, 0.4)], -0.25, 0.25,
                           mm["ashlar"]))
        parts[-1].data.transform(Matrix.Translation((s * 1.45, 0, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "Z"))
    return parts


# ============================================================================= mine
def subdivide_simple(obj, levels):
    """Subdivides without rounding (a box stays a box), so displacement makes craggy blocks."""
    mod = obj.modifiers.new("Simple", "SUBSURF")
    mod.subdivision_type = "SIMPLE"
    mod.levels = levels
    mod.render_levels = levels
    dc.apply_modifiers(obj)


def rock_slab(name, m, size, seed, amount=0.35, freq=1.2, levels=3):
    """Craggy rock block: a box, simply subdivided, displaced at two scales, then softened once."""
    o = dc.box(name, size, (0, 0, size[2] / 2), m)
    subdivide_simple(o, levels)
    dc.displace(o, amount, seed, freq)
    dc.displace(o, amount * 0.35, seed + 101, freq * 3.1)
    for v in o.data.vertices:  # keep the base flat on the ground
        v.co.z = max(v.co.z, 0.0)
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 0.6)
    return o


@piece("Mine_Wall")
def mine_wall(mm):
    parts = [rock_slab("MWall", mm["rock_dark"], (4.4, 1.6, 5.0), 121, 0.32, 1.3)]
    rng = np.random.default_rng(122)
    for k in range(4):
        r = rock("MWallRock", mm["rock_dark"], rng.uniform(0.35, 0.6), 123 + k, 0.6)
        r.data.transform(Matrix.Translation((rng.uniform(-1.8, 1.8), -0.9 - rng.uniform(0, 0.3), 0)))
        parts.append(r)
    for k in range(3):  # ember veins
        a = Vector((rng.uniform(-1.6, 1.6), -0.82, rng.uniform(0.8, 3.8)))
        d = Vector((rng.normal(), 0, rng.normal())).normalized() * rng.uniform(0.6, 1.2)
        parts.append(log("MWallVein", a, a + d, 0.04, mm["ember"], sides=5))
    return parts


@piece("Mine_Support")
def mine_support(mm):
    parts = []
    for s in (-1, 1):
        parts.append(beam("MSPost", (s * 1.9, 0, 0), (s * 1.75, 0, 3.6), 0.28, mm["timber"]))
        parts.append(dc.box("MSFoot", (0.5, 0.5, 0.12), (s * 1.9, 0, 0.06), mm["stone"], bevel=0.02))
        parts.append(beam("MSBrace", (s * 1.72, 0, 2.9), (s * 1.05, 0, 3.55), 0.18, mm["timber"]))
        parts.append(dc.box("MSWedge", (0.3, 0.32, 0.12), (s * 1.75, 0, 3.66), mm["planks"], bevel=0.01))
    parts.append(beam("MSCap", (-2.3, 0, 3.85), (2.3, 0, 3.85), 0.3, mm["timber"], h=0.32))
    for k in range(5):  # lagging boards above the cap
        parts.append(dc.box("MSLag", (0.28, 1.6, 0.06), (-1.6 + k * 0.8, 0, 4.05), mm["planks"], bevel=0.006,
                            rot=(0, 0, 0.04 * (k - 2))))
    parts.append(log("MSChain", (1.2, -0.05, 3.7), (1.2, -0.05, 3.1), 0.02, mm["iron"], sides=5))
    return parts


@piece("Mine_Rails")
def mine_rails(mm):
    parts = []
    for k in range(7):
        y = -2.0 + 0.3 + k * 0.57
        parts.append(dc.box("MRSleeper", (1.5, 0.22, 0.12), (0, y, 0.06), mm["planks"], bevel=0.015,
                            rot=(0, 0, 0.03 * ((k * 7) % 3 - 1))))
    for x in (-0.5, 0.5):
        parts.append(dc.box("MRRail", (0.07, 4.0, 0.1), (x, 0, 0.17), mm["rust"], bevel=0.01))
        parts.append(dc.box("MRRailFoot", (0.14, 4.0, 0.025), (x, 0, 0.125), mm["rust"]))
        for k in range(7):
            y = -2.0 + 0.3 + k * 0.57
            parts.append(dc.box("MRSpike", (0.04, 0.04, 0.05), (x + 0.09, y, 0.14), mm["iron"]))
    return parts


@piece("Mine_Cart")
def mine_cart(mm):
    parts = [dc.box("MCBody", (1.1, 1.6, 0.85), (0, 0, 0.95), mm["iron"], bevel=0.03, taper=(1.15, 1.12))]
    parts.append(dc.box("MCInner", (1.12, 1.62, 0.05), (0, 0, 1.25), mm["void"]))
    for z in (0.65, 1.3):
        parts.append(dc.box("MCBand", (1.17 + (z - 0.6) * 0.2, 1.67 + (z - 0.6) * 0.2, 0.08), (0, 0, z), mm["rust"],
                            bevel=0.01))
    for s in (-1, 1):
        parts.append(dc.box("MCChassis", (0.12, 1.7, 0.14), (s * 0.4, 0, 0.42), mm["iron"]))
        for y in (-0.55, 0.55):
            w = dc.lathe("MCWheel", [(0.0, -0.05), (0.22, -0.05), (0.26, -0.03), (0.26, 0.03), (0.22, 0.05), (0.0, 0.05)],
                         mm["iron"], segments=16)
            w.data.transform(Matrix.Translation((s * 0.5, y, 0.26)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
            parts.append(w)
    rng = np.random.default_rng(131)
    for k in range(9):  # ore load with ember crystals
        r = rock("MCOre", mm["rock_dark"], rng.uniform(0.16, 0.26), 132 + k, 0.8)
        r.data.transform(Matrix.Translation((rng.uniform(-0.35, 0.35), rng.uniform(-0.55, 0.55), 1.2)))
        parts.append(r)
    for k in range(3):
        parts.append(dc.cone("MCCrystal", 0.06, 0.0, 0.3, (rng.uniform(-0.3, 0.3), rng.uniform(-0.5, 0.5), 1.45),
                             mm["crystal"], segs=6, rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 0)))
    return parts


@piece("Mine_Lantern")
def mine_lantern(mm):
    parts = [beam("MLPost", (0, 0.1, 0), (0, 0.1, 2.5), 0.14, mm["timber"]),
             beam("MLArm", (0, 0.1, 2.35), (0, -0.55, 2.35), 0.08, mm["iron"]),
             log("MLHook", (0, -0.5, 2.32), (0, -0.5, 2.15), 0.012, mm["iron"], sides=5)]
    parts.append(dc.lathe("MLCage", [(0.0, 1.62), (0.13, 1.64), (0.13, 1.68), (0.1, 1.7), (0.1, 1.98), (0.14, 2.0),
                                     (0.06, 2.1), (0.0, 2.12)], mm["iron"], segments=8, center=(0, -0.5, 0)))
    parts.append(dc.lathe("MLGlass", [(0.0, 1.69), (0.095, 1.7), (0.095, 1.98), (0.0, 1.99)], mm["glass"], segments=8,
                          center=(0, -0.5, 0)))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        parts.append(log("MLBar", (math.cos(a) * 0.105, -0.5 + math.sin(a) * 0.105, 1.68),
                         (math.cos(a) * 0.105, -0.5 + math.sin(a) * 0.105, 2.0), 0.012, mm["iron"], sides=4))
    return parts


@piece("Mine_Crystal")
def mine_crystal(mm):
    rng = np.random.default_rng(141)
    parts = [rock("MCrBase", mm["rock_dark"], 0.7, 142, 0.45)]
    for k in range(7):
        h = rng.uniform(0.5, 1.4)
        r = rng.uniform(0.08, 0.16)
        base = Vector((rng.uniform(-0.35, 0.35), rng.uniform(-0.3, 0.3), 0.2))
        tilt = (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0)
        body = dc.cone("MCrShaft", r, r * 0.85, h, (0, 0, h / 2), mm["crystal"], segs=6)
        tip = dc.cone("MCrTip", r * 0.85, 0.0, r * 2.2, (0, 0, h + r * 1.1), mm["crystal"], segs=6)
        for o in (body, tip):
            o.data.transform(Matrix.Translation(base) @ dc._euler_m(tilt))
            flat([o])
        parts += [body, tip]
    return parts


@piece("Mine_Ore")
def mine_ore(mm):
    rng = np.random.default_rng(151)
    parts = []
    for k in range(10):
        s = rng.uniform(0.2, 0.45)
        r = rock("MOre", mm["rock_dark"] if k % 3 else mm["rust"], s, 152 + k, 0.7)
        d = rng.uniform(0, 0.9)
        a = rng.uniform(0, 2 * math.pi)
        r.data.transform(Matrix.Translation((math.cos(a) * d, math.sin(a) * d, max(0.0, 0.5 - d * 0.5))))
        parts.append(r)
    for k in range(3):
        parts.append(dc.cone("MOreCrystal", 0.05, 0.0, 0.25, (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0.55),
                             mm["crystal"], segs=6, rot=(rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0)))
    parts.append(log("MOrePick", (0.7, -0.6, 0.05), (1.3, -0.2, 0.5), 0.03, mm["planks"], sides=6))
    parts.append(dc.box("MOrePickHead", (0.5, 0.06, 0.07), (1.3, -0.2, 0.52), mm["iron"], bevel=0.01, rot=(0, 0.3, 0.6)))
    return parts


@piece("Mine_Entrance")
def mine_entrance(mm):
    """Rock face 12 m wide with a 4.4 x 4 m timbered adit; the passage leads +Y."""
    parts = []
    for s in (-1, 1):
        o = rock_slab("MEFace", mm["rock"], (4.6, 4.0, 7.0), 161 + s, 0.4, 1.0)
        o.data.transform(Matrix.Translation((s * 4.2, 1.0, 0)))
        parts.append(o)
    top = rock_slab("METop", mm["rock"], (4.2, 4.0, 2.8), 163, 0.35, 1.1)
    top.data.transform(Matrix.Translation((0, 1.0, 4.4)))
    parts.append(top)
    parts.append(dc.box("MEDark", (4.0, 0.1, 4.4), (0, 2.6, 2.2), mm["void"]))
    sup = mine_support(mm)
    parts += move(sup, (0, -0.9, 0))
    parts += move(mine_rails(mm), (0, 0.0, 0))
    parts += move(mine_lantern(mm), (2.6, -1.3, 0))
    sign = [dc.box("MESign", (1.6, 0.06, 0.45), (0, -1.08, 4.35), mm["planks"], bevel=0.01)]
    parts += sign
    return parts


# ============================================================================= nature
def charred_tree(name, mm, seed, height):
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
        for k in range(4):
            d = (d + Vector(rng.normal(0, 0.28, 3))).normalized()
            d.z = max(d.z, -0.1)
            p = p + d * (length / 4)
            r *= 0.78
            cur = add(p, r, cur)
            if depth > 0 and k in (1, 2, 3) and rng.random() < 0.7:
                nd = (d + Vector((rng.normal(0, 1.1), rng.normal(0, 1.1), 0.4))).normalized()
                branch(cur, nd, length * 0.5, r * 0.75, depth - 1)

    root = add((0, 0, -0.25), 0.5)
    base = add((0, 0, 0.4), 0.36, root)
    for k in range(5):
        a = k * 2 * math.pi / 5 + rng.normal(0, 0.3)
        ri = add((math.cos(a) * 0.8, math.sin(a) * 0.8, -0.02), 0.14, root)
        add((math.cos(a) * 1.4, math.sin(a) * 1.4, -0.12), 0.05, ri)
    lean = Vector((rng.normal(0, 0.12), rng.normal(0, 0.12), 1)).normalized()
    branch(base, lean, height * 0.6, 0.34, 2)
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
    dc.displace(o, 0.025, seed + 1, 6.0)
    o.data.materials.append(mm["char"])
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, 1.2)
    parts = [o]
    # glowing cracks at the foot of the trunk
    for k in range(3):
        a = rng.uniform(0, 2 * math.pi)
        z = rng.uniform(0.2, 1.0)
        parts.append(log(name + "_Ember", (math.cos(a) * 0.27, math.sin(a) * 0.27, z),
                         (math.cos(a + 0.2) * 0.25, math.sin(a + 0.2) * 0.25, z + rng.uniform(0.3, 0.6)), 0.022,
                         mm["ember"], sides=4))
    return parts


@piece("Nature_Tree_Charred_A")
def nature_tree_a(mm):
    return charred_tree("NTreeA", mm, 201, 6.0)


@piece("Nature_Tree_Charred_B")
def nature_tree_b(mm):
    return charred_tree("NTreeB", mm, 202, 8.0)


@piece("Nature_Stump")
def nature_stump(mm):
    parts = [dc.lathe("NStump", [(0.55, 0.0), (0.45, 0.15), (0.38, 0.5), (0.36, 0.75), (0.0, 0.78)], mm["char"],
                      segments=12, cap_top=False)]
    dc.displace(parts[0], 0.04, 211, 5.0)
    parts.append(dc.lathe("NStumpTop", [(0.0, 0.79), (0.33, 0.77)], mm["planks"], segments=12))
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        parts.append(log("NStumpRoot", (math.cos(a) * 0.35, math.sin(a) * 0.35, 0.2), (math.cos(a) * 0.95, math.sin(a) * 0.95, -0.05),
                         0.12, mm["char"], sides=6, r2=0.04))
    return parts


@piece("Nature_Shrub_Dead")
def nature_shrub(mm):
    rng = np.random.default_rng(221)
    parts = []
    for k in range(14):
        a = rng.uniform(0, 2 * math.pi)
        l = rng.uniform(0.5, 1.2)
        p0 = Vector((rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), 0))
        d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1.0)).normalized()
        p1 = p0 + d * l
        parts.append(log("NShrubTwig", p0, p1, 0.025, mm["char"] if k % 3 else mm["bark"], sides=4, r2=0.008))
        if k % 2 == 0:
            d2 = (d + Vector((rng.normal(0, 0.6), rng.normal(0, 0.6), 0.2))).normalized()
            parts.append(log("NShrubTwig", p0 + d * l * 0.6, p0 + d * l * 0.6 + d2 * l * 0.4, 0.012, mm["char"], sides=4,
                             r2=0.005))
    for k in range(10):  # a few curled dead leaves still hanging on
        a = Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0.3, 1.0)))
        parts.append(dc.box("NShrubLeaf", (0.07, 0.04, 0.004), tuple(a), mm["leaf"],
                            rot=(rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))))
    return parts


@piece("Nature_Log")
def nature_log(mm):
    parts = [log("NLog", (-1.6, 0, 0.28), (1.6, 0.15, 0.24), 0.3, mm["char"], sides=12, r2=0.26)]
    dc.displace(parts[0], 0.03, 231, 4.0)
    for x, r in ((-1.6, 0.3), (1.6, 0.26)):
        end = dc.lathe("NLogEnd", [(0.0, 0.0), (r * 0.96, 0.0)], mm["planks"], segments=12)
        end.data.transform(Matrix.Translation((x + (0.001 if x > 0 else -0.001), 0.0 if x < 0 else 0.15, 0.28 if x < 0 else 0.24))
                           @ Matrix.Rotation(math.pi / 2 * (1 if x > 0 else -1), 4, "Y"))
        parts.append(end)
    parts.append(log("NLogBranch", (0.4, 0.1, 0.45), (0.9, -0.5, 1.0), 0.07, mm["char"], sides=6, r2=0.02))
    parts.append(log("NLogEmber", (-0.6, -0.27, 0.25), (0.2, -0.26, 0.3), 0.025, mm["ember"], sides=4))
    return parts


def cliff(name, mm, w, h, d, seed):
    rng = np.random.default_rng(seed)
    parts = []
    # stacked strata blocks, each displaced, stepping back with height
    z = 0.0
    k = 0
    while z < h - 0.3:
        bh = rng.uniform(1.2, 2.2)
        bh = min(bh, h - z)
        step = k * 0.25
        o = rock_slab(name + "_Layer", mm["rock"] if k % 2 == 0 else mm["rock_dark"],
                      (w * rng.uniform(0.88, 1.0) - step * 0.5, d - step, bh + 0.3), seed + k, 0.38, 0.9, levels=3)
        o.data.transform(Matrix.Translation((rng.uniform(-0.3, 0.3), step * 0.5, z)))
        parts.append(o)
        z += bh
        k += 1
    for k in range(5):
        r = rock(name + "_Talus", mm["rock_dark"], rng.uniform(0.4, 0.9), seed + 20 + k, 0.55)
        r.data.transform(Matrix.Translation((rng.uniform(-w / 2, w / 2), -d / 2 - rng.uniform(0.0, 0.6), 0)))
        parts.append(r)
    # ash on the ledges
    for o in list(parts):
        if o.name.startswith(name + "_Layer"):
            o.data.materials.append(mm["ash"])
            for p in o.data.polygons:
                if p.normal.z > 0.75:
                    p.material_index = 1
    return parts


@piece("Nature_Cliff_A")
def nature_cliff_a(mm):
    return cliff("NCliffA", mm, 10.0, 7.0, 4.0, 241)


@piece("Nature_Cliff_B")
def nature_cliff_b(mm):
    return cliff("NCliffB", mm, 12.0, 5.0, 4.0, 251)


@piece("Nature_Rock_Ash")
def nature_rock_ash(mm):
    parts = []
    rng = np.random.default_rng(261)
    for k, (x, y, s) in enumerate(((0, 0, 1.1), (1.1, 0.4, 0.6), (-0.9, 0.5, 0.5))):
        r = rock("NRockAsh", mm["rock"], s, 262 + k, 0.65, amount=0.22)
        r.data.transform(Matrix.Translation((x, y, 0)))
        r.data.materials.append(mm["ash"])
        for p in r.data.polygons:
            if p.normal.z > 0.7:
                p.material_index = 1
        parts.append(r)
    return parts


# ============================================================================= main
# ============================================================================= hub additions (VS-01c)
def _ruin_top(x0, x1, top, rng, jag, course, min_h=0.6):
    """Broken, stepped wall top from x1 back to x0 as (x, z) points: blocks of 0.35-0.9 m whose height
    follows `top` (a number or a function of x) +- jag, snapped to the course height."""
    pts = []
    x = x1
    while x > x0 + 1e-6:
        xa = max(x0, x - rng.uniform(0.35, 0.9))
        t = top(0.5 * (x + xa)) if callable(top) else top
        h = max(min_h, round((t + rng.uniform(-jag, jag * 0.35)) / course) * course)
        pts += [(x, h), (xa, h)]
        x = xa
    return pts


def pointed_arch(name, m, a, b, z0, depth, y=0.0, ring=0.3, n=4):
    """Lancet arch over the opening a..b springing at z0: two arcs of radius (b - a) centred on the
    opposite springing points, n voussoirs per side plus a keystone, `ring` deep, slightly proud."""
    w = b - a
    big = w + ring
    parts = []
    for cx, t0, t1 in ((b, math.pi, 2 * math.pi / 3), (a, math.pi / 3, 0.0)):
        for k in range(n):
            ta = t0 + (t1 - t0) * k / n
            tb = t0 + (t1 - t0) * (k + 1) / n
            pts = [(cx + math.cos(ta) * w, z0 + math.sin(ta) * w), (cx + math.cos(ta) * big, z0 + math.sin(ta) * big),
                   (cx + math.cos(tb) * big, z0 + math.sin(tb) * big), (cx + math.cos(tb) * w, z0 + math.sin(tb) * w)]
            mx = sum(p[0] for p in pts) / 4
            mz = sum(p[1] for p in pts) / 4
            pts = [(mx + (px - mx) * 0.95, mz + (pz - mz) * 0.95) for px, pz in pts]
            parts.append(prism(name, pts, y - depth / 2 - 0.03, y + depth / 2 + 0.03, m, uv=1.0))
    apex = (a + w / 2, z0 + w * math.sqrt(3) / 2)
    top = (a + w / 2, z0 + math.sqrt(big * big - w * w / 4) + 0.08)
    parts.append(prism(name + "_Key", [apex, (a + big / 2, z0 + big * math.sqrt(3) / 2), top,
                                       (b - big / 2, z0 + big * math.sqrt(3) / 2)],
                       y - depth / 2 - 0.04, y + depth / 2 + 0.04, m, uv=1.0))
    return parts


def _arch_curve(a, b, z0, steps=5):
    """Intrados of the lancet arch from a over the apex to b."""
    w = b - a
    pts = [(b + math.cos(math.pi - (math.pi / 3) * k / steps) * w, z0 + math.sin(math.pi - (math.pi / 3) * k / steps) * w)
           for k in range(steps + 1)]
    pts += [(a + math.cos((math.pi / 3) * (1 - k / steps)) * w, z0 + math.sin((math.pi / 3) * (1 - k / steps)) * w)
            for k in range(1, steps + 1)]
    return pts


def ruin_wall(name, mm, x0, x1, thick, top, seed, openings=(), jag=1.0, course=0.45, m=None, cap_stones=0.3,
              plinth=True):
    """A ruined masonry wall along X (centred on y = 0) from x0 to x1 whose top steps down in courses
    around `top`. openings: (xa, xb, sill, head) lancet windows or doors; where the wall still stands
    high enough above an opening it keeps its pointed arch, otherwise the opening is an open notch."""
    rng = np.random.default_rng(seed)
    m = m or mm["ashlar"]
    parts = []
    cuts = sorted(openings)
    xs = [x0]
    for (a, b, _s, _h) in cuts:
        xs += [a, b]
    xs.append(x1)
    for i in range(0, len(xs), 2):
        a, b = xs[i], xs[i + 1]
        if b - a < 0.05:
            continue
        pts = [(a, 0.0), (b, 0.0)] + _ruin_top(a, b, top, rng, jag, course)
        parts.append(prism(name, pts, -thick / 2, thick / 2, m, uv=0.5))
        for (px, pz), (qx, qz) in zip(pts[2::2], pts[3::2]):  # loose stones on some steps
            if rng.random() < cap_stones and abs(px - qx) > 0.3:
                parts.append(dc.box(name + "_Loose", (min(0.55, abs(px - qx) * 0.8), thick * rng.uniform(0.5, 0.85), 0.26),
                                    ((px + qx) / 2 + rng.uniform(-0.05, 0.05), rng.uniform(-0.1, 0.1), pz + 0.12),
                                    m, bevel=0.03, rot=(0, rng.uniform(-0.08, 0.08), rng.uniform(-0.3, 0.3))))
        if plinth:
            parts.append(dc.box(name + "_Plinth", (b - a, thick + 0.22, 0.5), ((a + b) / 2, 0, 0.25), mm["stone"],
                                bevel=0.04))
            dc.box_uv(parts[-1], 0.5)
    for (a, b, sill, head) in cuts:
        w = b - a
        if sill > 0.05:
            o = dc.box(name + "_Below", (w, thick, sill), ((a + b) / 2, 0, sill / 2), m)
            dc.box_uv(o, 0.5)
            parts += [o, dc.box(name + "_SillCap", (w + 0.16, thick + 0.1, 0.12), ((a + b) / 2, 0, sill + 0.06),
                                mm["stone"], bevel=0.02)]
            if plinth:
                parts.append(dc.box(name + "_Plinth", (w, thick + 0.22, 0.5), ((a + b) / 2, 0, 0.25), mm["stone"],
                                    bevel=0.04))
        t = top((a + b) / 2) if callable(top) else top
        local = max(0.6, round((t + rng.uniform(-jag * 0.5, jag * 0.3)) / course) * course)
        if local > head + w * 0.87 + 0.55:
            parts += pointed_arch(name + "_Arch", mm["stone"], a, b, head, thick, ring=0.28)
            fill = [(a, head)] + _arch_curve(a, b, head)[1:-1] + [(b, head)]
            fill += _ruin_top(a, b, local, rng, jag * 0.3, course)
            parts.append(prism(name + "_Fill", fill, -thick / 2, thick / 2, m, uv=0.5))
        if head - sill > 0.5:  # jambs: dressed stones down the reveals
            for x in (a, b):
                z = sill
                k = 0
                while z < min(head, local) - 0.2:
                    h = 0.45
                    parts.append(dc.box(name + "_Jamb", (0.3 if k % 2 else 0.45, thick + 0.05, h - 0.03),
                                        (x + (0.12 if x == a else -0.12) * (1 if k % 2 else 1.4), 0, z + h / 2),
                                        mm["stone"], bevel=0.02))
                    z += h
                    k += 1
    return parts


def buttress(name, mm, height, depth=1.1, width=0.75, seed=0):
    """Stepped wall buttress along +X from x = 0 (against a wall at x < 0) with a sloped cap."""
    rng = np.random.default_rng(seed)
    parts = []
    z = 0.0
    d = depth
    for k, h in enumerate((height * 0.45, height * 0.35, height * 0.2)):
        o = dc.box(name, (d, width, h), (d / 2, 0, z + h / 2), mm["ashlar"], bevel=0.03)
        dc.box_uv(o, 0.5)
        parts.append(o)
        parts.append(prism(name + "_Slope", [(0, z + h), (d, z + h), (d * 0.62, z + h + 0.32), (0, z + h + 0.32)],
                           -width / 2 - 0.02, width / 2 + 0.02, mm["stone"], uv=1.0))
        z += h
        d *= 0.62
        if rng.random() < 0.25 and k == 1:
            break
    return parts


def pew(name, mm, seed, burned=False):
    rng = np.random.default_rng(seed)
    wood = mm["char"] if burned else mm["planks"]
    parts = [dc.box(name + "_Seat", (1.8, 0.36, 0.06), (0, 0, 0.45), wood, bevel=0.01),
             dc.box(name + "_Back", (1.8, 0.05, 0.42), (0, 0.17, 0.75), wood, bevel=0.01, rot=(0.12, 0, 0))]
    for x in (-0.8, 0.8):
        parts.append(dc.box(name + "_Leg", (0.06, 0.34, 0.44), (x, 0, 0.22), mm["timber"] if not burned else wood))
    return parts


def ember_crown(name, m, cz, y, s=1.0):
    """The Covenant's ember crown (ring and three flames) in the XZ plane, facing -Y at y."""
    parts = [dc.lathe(name + "_Ring", [(0.22 * s, -0.012), (0.29 * s, -0.012), (0.29 * s, 0.012), (0.22 * s, 0.012)], m,
                      segments=18)]
    parts[-1].data.transform(Matrix.Translation((0, y, cz)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    for x, hh in ((-0.2, 0.32), (0.0, 0.48), (0.2, 0.32)):
        x *= s
        hh *= s
        b = cz + 0.22 * s
        parts.append(prism(name + "_Flame", [(x - 0.09 * s, b), (x + 0.09 * s, b), (x + 0.02 * s, b + hh * 0.6), (x, b + hh),
                                            (x - 0.04 * s, b + hh * 0.5)], y - 0.02, y + 0.012, m))
    return parts


@piece("Village_Chapel_Ruin")
def village_chapel_ruin(mm):
    """The burned chapel of the old village (hub, north): a nave open to the sky, a broken west front
    with a lancet door, a ruined apse, buttresses, fallen roof timbers, pews and rubble. Interior
    7 x 11.4 m; the altar is the separate piece Village_Shrine_Altar."""
    hw, t, yf, yb = 3.9, 0.8, -6.4, 5.0
    parts = []
    length = yb - yf
    win = [(-3.6, -2.7, 1.5, 3.3), (-0.45, 0.45, 1.5, 3.3), (2.6, 3.5, 1.5, 3.3)]
    for s, top, seed in ((1, 5.6, 401), (-1, lambda x: 2.3 + 2.2 * (x + length / 2) / length, 402)):
        w = ruin_wall("ChapelSide", mm, -length / 2, length / 2, t, top, seed, win, jag=0.9)
        parts += move(w, (s * hw, (yf + yb) / 2, 0), math.pi / 2)
        for k, y in enumerate((-4.3, -0.95, 2.4)):
            h = 4.7 if s > 0 else 2.6 + 0.6 * k
            b = buttress("ChapelButtress", mm, h, seed=seed + k)
            parts += move(b, (s * (hw + t / 2), y, 0), 0.0 if s > 0 else math.pi)
    front = lambda x: (8.7 - 0.62 * abs(x)) if x > -0.7 else (6.6 - 0.95 * abs(x))
    parts += move(ruin_wall("ChapelFront", mm, -hw - t / 2, hw + t / 2, 0.9, front, 403,
                            [(-1.1, 1.1, 0.0, 3.0), (2.3, 3.0, 2.0, 3.9)], jag=0.6), (0, yf, 0))
    parts += move(ember_crown("ChapelCrown", mm["stone"], 6.15, 0.0, 1.3), (0, yf - 0.47, 0))
    for s in (-1, 1):  # diagonal corner buttresses of the front
        parts += move(buttress("ChapelCorner", mm, 5.4 if s > 0 else 3.6, depth=1.0, width=0.9, seed=410 + s),
                      (s * (hw + 0.2), yf - 0.25, 0), -math.pi / 2 + s * 0.6)
    # apse: seven ruined wall segments round a half circle
    n = 7
    seg = 2 * hw * math.sin(math.pi / n / 2)
    for k in range(n):
        th = math.pi * (k + 0.5) / n
        op = [(-0.42, 0.42, 1.7, 3.2)] if k == 3 else []
        top = 4.9 if k == 3 else 2.4 + 1.8 * abs(math.sin(k * 1.7))
        w = ruin_wall("ChapelApse", mm, -seg / 2 - 0.14, seg / 2 + 0.14, t, top, 420 + k, op, jag=0.7, cap_stones=0.15)
        parts += move(w, (hw * math.cos(th), yb + hw * math.sin(th), 0), th + math.pi / 2)
    # chancel arch remains (two broken piers where nave meets apse)
    for s in (-1, 1):
        o = dc.box("ChapelPier", (0.9, 0.9, 3.4 if s > 0 else 2.2), (s * (hw - 0.55), yb, 1.7 if s > 0 else 1.1),
                   mm["ashlar"], bevel=0.04)
        dc.box_uv(o, 0.5)
        parts.append(o)
    # fallen roof: one rafter still resting on the high wall, others on the floor, all charred
    rng = np.random.default_rng(430)
    for a, b in (((hw - 0.3, -2.3, 5.3), (-1.5, -1.6, 0.18)), ((hw - 0.3, 1.2, 5.0), (0.2, 2.6, 0.16)),
                 ((-2.6, -4.6, 0.15), (1.4, -3.3, 0.15)), ((-hw + 0.5, 3.4, 2.6), (-1.4, 1.5, 0.15)),
                 ((-0.8, 4.2, 0.14), (2.4, 4.9, 0.3))):
        parts.append(beam("ChapelRafter", a, b, 0.26, mm["char"], h=0.3))
    for k in range(3):  # ember glow in the charred wood
        parts.append(dc.box("ChapelEmber", (0.5, 0.05, 0.04), (-0.6 + k * 0.7, -1.95 + k * 0.1, 0.3 + k * 0.6), mm["ember"],
                            rot=(0, -0.85, 0.3)))
    # pews: two rows along the aisle, some tipped or burned
    for k, y in enumerate((-4.0, -2.6, -1.2, 0.2)):
        for s in (-1, 1):
            if (k, s) in ((1, -1), (3, 1)):
                continue
            p = pew("ChapelPew", mm, 440 + k * 2 + s, burned=(k + s) % 3 == 0)
            tip = (k, s) == (2, -1)
            parts += move(p, (s * 1.75, y, 0), rng.uniform(-0.12, 0.12) + (0.5 if tip else 0.0))
    # rubble: fallen wall blocks and stones below the low north wall and the broken front corner
    for cx, cy, nblk, nrock in ((-hw + 0.9, -3.4, 7, 5), (-hw - 1.3, 0.8, 6, 4), (-3.0, yf - 1.2, 6, 4), (2.6, 4.6, 3, 3)):
        for _ in range(nblk):
            o = dc.box("ChapelBlock", (rng.uniform(0.4, 0.7), rng.uniform(0.3, 0.45), rng.uniform(0.25, 0.4)),
                       (cx + rng.uniform(-1.0, 1.0), cy + rng.uniform(-1.1, 1.1), rng.uniform(0.12, 0.35)),
                       mm["ashlar"] if rng.random() < 0.6 else mm["ashlar_dark"], bevel=0.04,
                       rot=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, math.pi)))
            parts.append(o)
        for _ in range(nrock):
            o = rock("ChapelRubble", mm["stone"], rng.uniform(0.25, 0.5), int(rng.integers(0, 9999)), squash=0.55)
            parts += move([o], (cx + rng.uniform(-1.2, 1.2), cy + rng.uniform(-1.2, 1.2), 0), rng.uniform(0, 3))
    return parts


@piece("Village_Shrine_Altar")
def village_shrine_altar(mm):
    """The camp shrine: the chapel's stone altar with the ember crown in gold, a crimson runner,
    candles and a bronze bowl of embers (the shrine interactable's model)."""
    parts = [dc.box("AltarStep", (2.6, 1.6, 0.16), (0, 0.1, 0.08), mm["stone"], bevel=0.03),
             dc.box("AltarBody", (1.9, 0.95, 0.95), (0, 0.15, 0.16 + 0.475), mm["ashlar"], bevel=0.03),
             dc.box("AltarTop", (2.15, 1.15, 0.14), (0, 0.15, 1.18), mm["stone"], bevel=0.03)]
    dc.box_uv(parts[1], 0.8)
    for x in (-0.78, 0.78):  # carved corner colonnettes
        parts.append(dc.lathe("AltarCol", [(0.0, 0.0), (0.1, 0.0), (0.1, 0.06), (0.07, 0.1), (0.07, 0.86), (0.1, 0.9),
                                           (0.1, 0.95), (0.0, 0.95)], mm["stone"], segments=10, center=(x, -0.36, 0.16)))
    parts += ember_crown("AltarCrown", mm["gold"], 0.45, -0.34, 0.7)
    runner = prism("AltarRunner", [(-0.45, 1.27), (0.45, 1.27), (0.45, 1.06), (0.0, 0.97), (-0.45, 1.06)], -0.45, -0.43,
                   mm["banner"], uv=1.0)
    parts += [runner, dc.box("AltarRunnerTop", (0.9, 1.0, 0.012), (0, 0.06, 1.256), mm["banner"])]
    parts.append(dc.lathe("AltarBowl", [(0.0, 0.0), (0.12, 0.0), (0.26, 0.1), (0.3, 0.2), (0.27, 0.21), (0.0, 0.12)],
                          mm["brass"], segments=16, center=(0, 0.2, 1.25)))
    parts.append(dc.sphere("AltarEmbers", 0.25, (0, 0.2, 1.42), mm["ember"], scale=(1, 1, 0.25), segs=12, rings=5))
    rng = np.random.default_rng(450)
    for k, (x, y) in enumerate(((-0.85, 0.0), (-0.72, 0.35), (-0.58, -0.1), (0.6, 0.3), (0.74, -0.05), (0.88, 0.4),
                                (-0.3, 0.5), (0.35, 0.52))):
        h = rng.uniform(0.12, 0.34)
        parts.append(dc.lathe("AltarCandle", [(0.0, 0.0), (0.035, 0.0), (0.035, h), (0.0, h)], mm["plaster"],
                              segments=8, center=(x, y, 1.25)))
        parts.append(dc.cone("AltarFlame", 0.018, 0.0, 0.07, (x, y, 1.25 + h + 0.04), mm["ember"], segs=6))
    for s in (-1, 1):  # tall iron candle stands beside the altar
        parts.append(log("AltarStand", (s * 1.45, -0.1, 0.16), (s * 1.45, -0.1, 1.75), 0.03, mm["iron"], sides=6))
        parts.append(dc.lathe("AltarStandFoot", [(0.0, 0.0), (0.22, 0.0), (0.06, 0.12), (0.0, 0.12)], mm["iron"],
                              segments=10, center=(s * 1.45, -0.1, 0.16)))
        parts.append(dc.lathe("AltarStandDish", [(0.0, 0.0), (0.12, 0.0), (0.14, 0.04), (0.0, 0.03)], mm["iron"],
                              segments=10, center=(s * 1.45, -0.1, 1.75)))
        parts.append(dc.lathe("AltarStandCandle", [(0.0, 0.0), (0.05, 0.0), (0.05, 0.3), (0.0, 0.3)], mm["plaster"],
                              segments=8, center=(s * 1.45, -0.1, 1.79)))
        parts.append(dc.cone("AltarStandFlame", 0.028, 0.0, 0.11, (s * 1.45, -0.1, 2.15), mm["ember"], segs=6))
    return parts


def canvas_sheet(name, m, fn, nu, nv, thick=0.03, uv=1.0):
    """A cloth sheet from fn(u, v) -> (x, y, z) on an nu x nv grid, solidified to `thick`."""
    bm = bmesh.new()
    vs = [[bm.verts.new(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if thick > 0:
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thick)
    o = dc.mesh_object(name, bm, m)
    for p in o.data.polygons:
        p.use_smooth = True
    dc.box_uv(o, uv)
    return o


def guy_rope(name, mm, a, b):
    return [beam(name, a, b, 0.025, mm["rope"]),
            dc.box(name + "_Peg", (0.06, 0.06, 0.35), (b[0], b[1], 0.1), mm["timber"], rot=(0.3, 0, 0))]


@piece("Village_Smithy")
def village_smithy(mm):
    """Hesk's forge (hub, east): an open timber shed with a gabled shingle roof, a stone hearth with
    glowing coals, hood and chimney, bellows, anvil on a stump, quench trough, grindstone, tool rack
    and stock. Open to the front (-Y); the smithy interactable stands in front of the anvil."""
    parts = []
    lx, ly, h = 3.1, 2.1, 3.0
    for x in (-lx, 0.0, lx):
        for y in (-ly, ly):
            parts.append(beam("SmithPost", (x, y, 0), (x, y, h), 0.24, mm["timber"]))
            parts.append(dc.box("SmithPad", (0.42, 0.42, 0.16), (x, y, 0.08), mm["stone"], bevel=0.03))
    for y in (-ly, ly):
        parts.append(beam("SmithPlate", (-lx - 0.25, y, h), (lx + 0.25, y, h), 0.24, mm["timber"]))
        for x in (-lx, 0.0, lx):  # knee braces
            for d in ((-1, 0) if x == lx else (1, 0) if x == -lx else (-1, 1)):
                if d == 0:
                    continue
                parts.append(beam("SmithKnee", (x, y, h - 0.75), (x + d * 0.7, y, h - 0.05), 0.12, mm["timber"]))
    for x in (-lx, 0.0, lx):
        parts.append(beam("SmithTie", (x, -ly - 0.1, h + 0.05), (x, ly + 0.1, h + 0.05), 0.2, mm["timber"]))
    parts += move(roof("SmithRoof", mm, 2 * lx + 0.4, 2 * ly + 0.3, 38.0, 0.45, h + 0.12, seed=460), (0, 0, 0), math.pi / 2
                  if False else 0.0)
    # back wall: low rubble wall, planked above; left side planked
    parts += move(stone_course("SmithBackStone", mm, 2 * lx, 0.0, 1.1, 0.45, 461, rows=3, soot=0.3), (0, ly + 0.05, 0))
    for k in range(int(2 * lx / 0.28)):
        x = -lx + 0.14 + k * 0.28
        if x > 0.3 and x < 2.6:
            continue  # the hearth hood breaks through here
        parts.append(dc.box("SmithBackBoard", (0.26, 0.05, h - 1.15), (x, ly + 0.08, 1.1 + (h - 1.15) / 2),
                            mm["planks"], bevel=0.006, rot=(0, 0.0, 0)))
    for k in range(int(2 * ly / 0.28)):
        y = -ly + 0.14 + k * 0.28
        parts.append(dc.box("SmithSideBoard", (0.05, 0.26, h - 0.1 - (0.25 if k % 4 == 1 else 0.0)),
                            (-lx - 0.08, y, (h - 0.1) / 2), mm["planks"], bevel=0.006))
    # hearth: stone block, coal bed, hood and chimney through the roof
    hx, hy = 1.45, 1.25
    parts += move(stone_course("SmithHearth", mm, 2.0, 0.0, 0.85, 1.4, 462, rows=2, soot=0.5), (hx, hy, 0))
    parts.append(dc.box("SmithHearthTop", (2.1, 1.5, 0.1), (hx, hy, 0.9), mm["dark"], bevel=0.02))
    parts.append(dc.box("SmithCoals", (1.2, 0.8, 0.06), (hx, hy - 0.1, 0.97), mm["ember"]))
    rng = np.random.default_rng(463)
    for _ in range(14):
        parts.append(dc.sphere("SmithCoal", rng.uniform(0.05, 0.09), (hx + rng.uniform(-0.55, 0.55),
                                                                         hy - 0.1 + rng.uniform(-0.35, 0.35), 1.0),
                               mm["char"], scale=(1, 1, 0.6), segs=6, rings=4))
    parts.append(dc.box("SmithHood", (2.0, 1.4, 1.1), (hx, hy + 0.05, 2.15), mm["dark"], bevel=0.03, taper=(0.42, 0.5)))
    parts += move(chimney("SmithChimney", mm, 4.6, seed=464, soot=True), (hx, hy + 0.1, 2.6))
    # bellows beside the hearth, nozzle into the fire
    bx, by = -0.05, 1.35
    for z in (0.62, 0.95):
        parts.append(prism("SmithBellowsBoard", [(-0.45, z), (0.35, z - 0.0), (0.5, z + 0.03), (0.35, z + 0.06), (-0.45, z + 0.06)],
                           by - 0.28, by + 0.28, mm["planks"]))
    parts.append(dc.sphere("SmithBellowsLeather", 0.42, (bx - 0.05, by, 0.8), mm["cloth"], scale=(1.0, 0.65, 0.33), segs=12,
                           rings=6))
    parts.append(log("SmithNozzle", (0.45, by, 0.75), (0.85, by, 0.8), 0.04, mm["iron"], sides=6))
    for x in (-0.45, -0.1):
        parts.append(beam("SmithBellowsLeg", (x, by, 0), (x, by, 0.6), 0.08, mm["timber"]))
    parts.append(beam("SmithBellowsLever", (-0.6, by, 0.98), (-1.5, by - 0.2, 1.7), 0.06, mm["timber"]))
    # anvil on a stump, a blade being worked
    ax, ay = 0.25, -0.55
    parts.append(log("SmithStump", (ax, ay, 0), (ax, ay, 0.55), 0.33, mm["bark"], sides=10, r2=0.3))
    parts.append(dc.lathe("SmithStumpTop", [(0.0, 0.0), (0.3, 0.0), (0.3, 0.02), (0.0, 0.02)], mm["planks"], segments=10,
                          center=(ax, ay, 0.55)))
    parts.append(dc.box("SmithAnvilBase", (0.42, 0.3, 0.1), (ax, ay, 0.62), mm["iron"], bevel=0.02, taper=(0.75, 0.75)))
    parts.append(dc.box("SmithAnvilWaist", (0.24, 0.16, 0.16), (ax, ay, 0.75), mm["iron"], bevel=0.02))
    parts.append(dc.box("SmithAnvilFace", (0.55, 0.2, 0.14), (ax - 0.04, ay, 0.89), mm["iron"], bevel=0.02))
    parts.append(dc.cone("SmithAnvilHorn", 0.085, 0.01, 0.38, (ax + 0.4, ay, 0.9), mm["iron"], segs=8,
                         rot=(0, math.pi / 2, 0)))
    parts.append(dc.box("SmithBlade", (0.7, 0.045, 0.012), (ax - 0.05, ay - 0.02, 0.97), mm["iron"], rot=(0, 0, 0.15)))
    parts.append(dc.box("SmithBladeGlow", (0.18, 0.047, 0.014), (ax + 0.22, ay + 0.03, 0.972), mm["ember"],
                        rot=(0, 0, 0.15)))
    parts.append(beam("SmithHammerHaft", (ax - 0.25, ay + 0.15, 0.97), (ax - 0.62, ay + 0.35, 0.98), 0.035, mm["timber"]))
    parts.append(dc.box("SmithHammerHead", (0.09, 0.16, 0.08), (ax - 0.22, ay + 0.14, 0.99), mm["iron"], bevel=0.01))
    # quench trough
    tx, ty = -1.75, 1.0
    for s in (-1, 1):
        parts.append(dc.box("SmithTroughSide", (1.4, 0.06, 0.5), (tx, ty + s * 0.3, 0.25), mm["planks"], bevel=0.01))
        parts.append(dc.box("SmithTroughEnd", (0.06, 0.66, 0.5), (tx + s * 0.7, ty, 0.25), mm["planks"], bevel=0.01))
        parts.append(dc.box("SmithTroughBand", (0.03, 0.7, 0.06), (tx + s * 0.45, ty, 0.42), mm["iron"]))
    parts.append(dc.box("SmithWater", (1.34, 0.55, 0.02), (tx, ty, 0.42), mm["void"]))
    # grindstone on its frame
    gx, gy = -2.35, -1.25
    for s in (-1, 1):
        parts.append(beam("SmithGrindLeg", (gx + s * 0.25, gy - 0.25, 0), (gx + s * 0.2, gy, 0.75), 0.07, mm["timber"]))
        parts.append(beam("SmithGrindLeg", (gx + s * 0.25, gy + 0.25, 0), (gx + s * 0.2, gy, 0.75), 0.07, mm["timber"]))
    parts += oriented([dc.lathe("SmithGrindstone", [(0.0, -0.06), (0.4, -0.06), (0.42, 0.0), (0.4, 0.06), (0.0, 0.06)],
                                mm["stone"], segments=20)], (gx, gy, 0.8), Matrix.Rotation(math.pi / 2, 4, "Y"))
    parts.append(log("SmithGrindAxle", (gx - 0.35, gy, 0.8), (gx + 0.45, gy, 0.8), 0.025, mm["iron"], sides=6))
    parts.append(beam("SmithCrank", (gx + 0.45, gy, 0.8), (gx + 0.45, gy - 0.18, 0.62), 0.03, mm["iron"]))
    # tool rack on the side wall: hammers, tongs, a horseshoe row
    parts.append(beam("SmithRack", (-lx + 0.02, -1.2, 1.9), (-lx + 0.02, 0.9, 1.9), 0.08, mm["timber"]))
    for k in range(6):
        y = -1.05 + k * 0.36
        parts.append(beam("SmithToolHaft", (-lx + 0.12, y, 1.85), (-lx + 0.12, y, 1.25), 0.03, mm["timber"] if k % 2 else mm["iron"]))
        parts.append(dc.box("SmithToolHead", (0.06, 0.14 if k % 2 else 0.05, 0.08), (-lx + 0.12, y, 1.22), mm["iron"]))
    # stock: iron bars, a barrel, coal sacks
    for k in range(5):
        parts.append(dc.box("SmithBar", (1.2, 0.05, 0.05), (-0.9, -1.75 + k * 0.03, 0.04 + (k % 2) * 0.05), mm["rust"],
                            rot=(0, 0, 0.05 * k)))
    parts += move(barrel_parts("SmithBarrel", mm, 0.9), (-2.4, 1.55, 0))
    parts += move(sack_parts("SmithSack", mm, 471, 2), (2.65, -1.4, 0))
    return parts


def barrel_parts(name, mm, h=1.0, seed=0):
    r = 0.33 * h
    prof = [(0.0, 0.02), (r * 0.86, 0.02)] + [(r * (0.86 + 0.14 * math.sin(math.pi * k / 6)), h * k / 6) for k in range(7)]
    prof += [(r * 0.86, h - 0.02), (0.0, h - 0.04)]
    parts = [dc.lathe(name, prof[1:], mm["planks"], segments=14)]
    dc.box_uv(parts[0], 1.2)
    parts.append(dc.lathe(name + "_Lid", [(0.0, h - 0.06), (r * 0.82, h - 0.06), (r * 0.82, h - 0.04), (0.0, h - 0.04)],
                          mm["planks"], segments=14))
    for z in (0.12, 0.32, 0.68, 0.88):
        rr = r * (0.86 + 0.14 * math.sin(math.pi * z))
        parts.append(dc.lathe(name + "_Hoop", [(rr - 0.005, h * z - 0.03), (rr + 0.012, h * z - 0.03), (rr + 0.012, h * z + 0.03),
                                               (rr - 0.005, h * z + 0.03)], mm["iron"], segments=14))
    return parts


def crate_parts(name, mm, s=0.8, seed=0):
    parts = [dc.box(name, (s - 0.04, s - 0.04, s - 0.04), (0, 0, s / 2), mm["planks"])]
    dc.box_uv(parts[0], 1.5)
    e = s / 2 - 0.035
    for a in ((-e, -e), (e, -e), (e, e), (-e, e)):
        parts.append(dc.box(name + "_Edge", (0.07, 0.07, s), (a[0], a[1], s / 2), mm["timber"], bevel=0.008))
    for z in (0.035, s - 0.035):
        for s2 in (-1, 1):
            parts.append(dc.box(name + "_Rim", (s, 0.07, 0.07), (0, s2 * e, z), mm["timber"], bevel=0.008))
            parts.append(dc.box(name + "_Rim", (0.07, s, 0.07), (s2 * e, 0, z), mm["timber"], bevel=0.008))
    for s2 in (-1, 1):
        parts.append(beam(name + "_Brace", (-e, s2 * (s / 2 + 0.005), 0.08), (e, s2 * (s / 2 + 0.005), s - 0.08), 0.06,
                          mm["timber"], h=0.02))
    return parts


def sack_parts(name, mm, seed, n=3):
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(n):
        x, y = rng.uniform(-0.35, 0.35), rng.uniform(-0.3, 0.3) + k * 0.15
        o = dc.sphere(name, 0.32, (x, y, 0.32), mm["cloth"] if k % 2 else mm["rope"], scale=(0.85, 0.7, 1.15), segs=12,
                      rings=8, rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 3)))
        dc.displace(o, 0.04, int(rng.integers(0, 9999)), 4.0)
        parts.append(o)
        parts.append(dc.cone(name + "_Tie", 0.09, 0.05, 0.14, (x, y, 0.72), mm["rope"], segs=8))
    return parts


@piece("Village_Barrel")
def village_barrel(mm):
    return barrel_parts("Barrel", mm, 1.0)


@piece("Village_Crate")
def village_crate(mm):
    return crate_parts("Crate", mm, 0.8)


@piece("Village_Sacks")
def village_sacks(mm):
    return sack_parts("Sacks", mm, 480, 4)


@piece("Village_Tent_Command")
def village_tent_command(mm):
    """Captain Marr's command tent (hub, south): a large wall tent along Y with a sagging canvas roof,
    crimson valance, an open front with tied-back flaps, a lit map table inside, guy ropes, a weapon
    rack and the Covenant pennant."""
    hw, hl, wall, ridge = 2.3, 3.2, 1.55, 3.5
    poles_y = (-hl, 0.0, hl)
    parts = []

    def roof_side(s):
        def fn(u, v):
            y = -hl + 2 * hl * u
            x = s * hw * (1 - v)
            z = wall + (ridge - wall) * v
            between = abs(math.sin(math.pi * (y + hl) / hl))  # 0 at the poles
            sag = 0.09 * between * math.sin(math.pi * v)
            return (x - s * 0.02 * between, y, z - sag)
        return fn

    for s in (-1, 1):
        parts.append(canvas_sheet("TentRoof", mm["rope"], roof_side(s), 16, 5, 0.04, 0.7))

        def wall_fn(u, v, s=s):
            y = -hl + 2 * hl * u
            between = abs(math.sin(math.pi * (y + hl) / hl))
            return (s * (hw + 0.05 * between * math.sin(math.pi * v)), y, wall * v)
        parts.append(canvas_sheet("TentWall", mm["rope"], wall_fn, 16, 3, 0.04, 0.7))
    # back gable (closed) and front gable (door opening between tied flaps)
    back = [(-hw, 0.0), (hw, 0.0), (hw, wall), (0.0, ridge), (-hw, wall)]
    parts.append(prism("TentBack", back, hl - 0.02, hl + 0.02, mm["rope"], uv=0.7))
    for s in (-1, 1):
        pts = [(s * 0.75, 0.0), (s * hw, 0.0), (s * hw, wall), (0.0, ridge), (s * 0.25, ridge - 0.3), (s * 0.75, 2.0)]
        if s < 0:
            pts = list(reversed(pts))
        parts.append(prism("TentFront", pts, -hl - 0.02, -hl + 0.02, mm["rope"], uv=0.7))
        parts.append(dc.sphere("TentFlap", 0.35, (s * 1.0, -hl - 0.12, 1.25), mm["cloth"], scale=(0.6, 0.35, 2.2), segs=10,
                               rings=8))
        parts.append(dc.box("TentFlapTie", (0.42, 0.06, 0.05), (s * 1.0, -hl - 0.22, 1.25), mm["rope"]))
    parts.append(dc.box("TentInside", (2 * hw - 0.2, 2 * hl - 0.2, 0.02), (0, 0, 0.01), mm["void"]))
    # crimson valance with gold trim along both eaves
    for s in (-1, 1):
        parts.append(dc.box("TentValance", (0.03, 2 * hl + 0.1, 0.32), (s * (hw + 0.04), 0, wall - 0.05), mm["banner"]))
        parts.append(dc.box("TentValanceTrim", (0.035, 2 * hl + 0.1, 0.035), (s * (hw + 0.045), 0, wall - 0.21), mm["gold"]))
    # poles: ridge pole with ends, uprights fore and aft, finials
    parts.append(log("TentRidge", (0, -hl - 0.35, ridge + 0.03), (0, hl + 0.35, ridge + 0.03), 0.06, mm["timber"], sides=8))
    for y in (-hl - 0.05, hl + 0.05):
        parts.append(log("TentPole", (0, y, 0), (0, y, ridge + 0.55), 0.07, mm["timber"], sides=8))
        parts.append(dc.sphere("TentFinial", 0.09, (0, y, ridge + 0.62), mm["brass"], segs=8, rings=5))
    pennant = prism("TentPennant", [(0.0, ridge + 0.55), (0.0, ridge + 0.15), (0.75, ridge + 0.32)], -hl - 0.07, -hl - 0.03,
                    mm["banner"])
    parts.append(pennant)
    # guy ropes from the eaves and the ridge
    for y in (-hl, 0.0, hl):
        for s in (-1, 1):
            parts += guy_rope("TentGuy", mm, (s * hw, y, wall), (s * (hw + 1.3), y, 0.05))
    for y, d in ((-hl - 0.05, -1), (hl + 0.05, 1)):
        parts += guy_rope("TentGuy", mm, (0, y, ridge + 0.4), (0, y + d * 1.7, 0.05))
    # map table with candles inside the door
    parts.append(dc.box("TentTable", (1.4, 0.8, 0.06), (0, -hl + 1.4, 0.78), mm["planks"], bevel=0.01))
    for x in (-0.6, 0.6):
        for y in (-0.32, 0.32):
            parts.append(beam("TentTableLeg", (x, -hl + 1.4 + y, 0), (x, -hl + 1.4 + y, 0.76), 0.06, mm["timber"]))
    parts.append(dc.box("TentMap", (0.9, 0.6, 0.01), (0.05, -hl + 1.4, 0.815), mm["plaster"], rot=(0, 0, 0.08)))
    parts.append(dc.lathe("TentCandle", [(0.0, 0.0), (0.03, 0.0), (0.03, 0.15), (0.0, 0.15)], mm["plaster"], segments=8,
                          center=(-0.5, -hl + 1.2, 0.81)))
    parts.append(dc.cone("TentFlame", 0.018, 0.0, 0.06, (-0.5, -hl + 1.2, 0.99), mm["ember"], segs=6))
    # weapon rack with spears beside the entrance
    rx = hw + 0.7
    for y in (-hl + 0.2, -hl + 1.4):
        parts.append(beam("TentRackPost", (rx, y, 0), (rx, y, 1.3), 0.08, mm["timber"]))
    parts.append(beam("TentRackBar", (rx, -hl + 0.15, 1.15), (rx, -hl + 1.45, 1.15), 0.06, mm["timber"]))
    for k in range(4):
        y = -hl + 0.35 + k * 0.3
        parts.append(log("TentSpear", (rx + 0.08, y, 0.0), (rx - 0.05, y, 2.2), 0.022, mm["timber"], sides=6))
        parts.append(dc.cone("TentSpearTip", 0.04, 0.0, 0.25, (rx - 0.055, y, 2.32), mm["iron"], segs=4))
    # canvas patches
    rng = np.random.default_rng(490)
    for k in range(4):
        s = 1 if k % 2 else -1
        y = rng.uniform(-hl + 0.6, hl - 0.6)
        v = rng.uniform(0.25, 0.7)
        x = s * hw * (1 - v) + s * 0.035
        z = wall + (ridge - wall) * v
        slope = math.atan2(ridge - wall, hw)
        parts.append(dc.box("TentPatch", (0.02, 0.5, 0.42), (x, y, z), mm["cloth"], rot=(0, -s * (math.pi / 2 - slope), 0)))
    return parts


@piece("Village_Tent")
def village_tent(mm):
    """A refugee's A-frame tent: patched canvas over two pole pairs, a bedroll and a pot at the door."""
    hw, hl, ridge = 1.15, 1.4, 1.7
    parts = []
    for s in (-1, 1):
        def fn(u, v, s=s):
            y = -hl + 2 * hl * u
            sag = 0.06 * math.sin(math.pi * u) * math.sin(math.pi * v)
            return (s * hw * (1 - v) - s * sag * 0.3, y, ridge * v - sag)
        parts.append(canvas_sheet("RefTentCanvas", mm["cloth"], fn, 8, 4, 0.03, 0.8))
    parts.append(prism("RefTentBack", [(-hw, 0.0), (hw, 0.0), (0.0, ridge)], hl - 0.02, hl + 0.02, mm["cloth"], uv=0.8))
    for s in (-1, 1):
        parts.append(prism("RefTentFlap", [(s * 0.35, 0.0), (s * hw, 0.0), (0.0, ridge), (s * 0.12, ridge - 0.4)],
                           -hl - 0.02, -hl + 0.02, mm["cloth"], uv=0.8))
    parts.append(dc.box("RefTentInside", (2 * hw - 0.3, 2 * hl - 0.1, 0.02), (0, 0, 0.01), mm["void"]))
    parts.append(dc.box("RefTentDoor", (0.6, 0.04, 1.1), (0, -hl + 0.4, 0.55), mm["void"]))
    for y in (-hl - 0.03, hl + 0.03):
        for s in (-1, 1):
            parts.append(beam("RefTentPole", (s * 0.18, y, 0), (0, y, ridge + 0.15), 0.05, mm["timber"]))
    parts.append(log("RefTentRidge", (0, -hl - 0.1, ridge + 0.02), (0, hl + 0.1, ridge + 0.02), 0.03, mm["timber"], sides=6))
    parts.append(dc.box("RefTentPatch", (0.02, 0.45, 0.35), (0.62, 0.4, 0.8), mm["rope"], rot=(0, -0.97, 0)))
    for y in (-hl, hl):
        for s in (-1, 1):
            parts += guy_rope("RefTentGuy", mm, (s * hw * 0.5, y, ridge * 0.5), (s * (hw + 0.8), y + (0.4 if y > 0 else -0.4), 0.05))
    parts += oriented([dc.lathe("RefTentBedroll", [(0.0, -0.35), (0.16, -0.35), (0.16, 0.35), (0.0, 0.35)], mm["banner"],
                                segments=10)], (0.5, -hl - 0.55, 0.16), Matrix.Rotation(math.pi / 2, 4, "Y"))
    parts.append(dc.lathe("RefTentPot", [(0.0, 0.0), (0.12, 0.0), (0.17, 0.08), (0.16, 0.2), (0.14, 0.21), (0.0, 0.05)],
                          mm["iron"], segments=12, center=(-0.6, -hl - 0.6, 0)))
    return parts


@piece("Village_Wagon_Trader")
def village_wagon_trader(mm):
    """Old Tamsin's trading wagon (hub, west): the village cart under a canvas cover on hoops, a
    lantern, hanging pots, rolled rugs, crates and sacks of goods, a fold-down counter."""
    parts = []
    for o in village_cart(mm):
        if o.name.startswith("CartHay"):
            bpy.data.objects.remove(o)
        else:
            parts.append(o)
    hoops = (-1.15, -0.4, 0.35, 1.1)
    for y in hoops:
        pts = [(math.cos(math.pi * k / 10) * 0.8, y, 1.25 + math.sin(math.pi * k / 10) * 0.95) for k in range(11)]
        parts.append(dc.tube("WagonHoop", pts, [0.03] * len(pts), mm["timber"], sides=6))

    def cover(u, v):
        y = -1.2 + 2.4 * u
        a = math.pi * v
        between = min(abs(y - h) for h in hoops)
        sag = 0.05 * min(1.0, between / 0.37)
        r = 0.83 - sag
        return (math.cos(a) * r, y, 1.25 + math.sin(a) * (0.98 - sag))
    parts.append(canvas_sheet("WagonCover", mm["rope"], cover, 12, 10, 0.03, 0.8))
    parts.append(dc.box("WagonDark", (1.4, 0.04, 1.6), (0, 1.15, 1.6), mm["void"]))
    parts.append(dc.box("WagonDarkF", (1.4, 0.04, 1.4), (0, -1.15, 1.5), mm["void"]))
    # goods at the back opening and on the counter flap (right side)
    parts.append(dc.box("WagonCounter", (0.5, 1.8, 0.05), (1.05, 0.0, 0.98), mm["planks"], bevel=0.01))
    for y in (-0.85, 0.85):
        parts.append(beam("WagonCounterChain", (1.28, y, 0.99), (0.8, y, 1.45), 0.015, mm["iron"]))
    for k, y in enumerate((-0.6, 0.0, 0.6)):
        parts.append(dc.lathe("WagonJar", [(0.0, 0.0), (0.08, 0.0), (0.11, 0.1), (0.07, 0.2), (0.08, 0.24), (0.0, 0.24)],
                              [mm["brass"], mm["rust"], mm["plaster"]][k], segments=10, center=(1.2, y, 1.02)))
    for y in (-0.8, -0.2, 0.4):  # hanging pots under the cover edge
        parts.append(beam("WagonCord", (0.84, y, 1.3), (0.9, y, 1.05), 0.012, mm["rope"]))
        parts.append(dc.lathe("WagonPot", [(0.0, 0.0), (0.09, 0.0), (0.12, 0.08), (0.11, 0.15), (0.0, 0.1)], mm["iron"],
                              segments=10, center=(0.9, y, 0.9)))
    for k in range(3):  # rolled rugs tied on the roof
        parts += oriented([dc.lathe("WagonRug", [(0.0, -0.75), (0.11, -0.75), (0.11, 0.75), (0.0, 0.75)],
                                    [mm["banner"], mm["cloth"], mm["leaf"]][k], segments=10)],
                          (-0.25 + k * 0.25, 0.0, 2.25 + (0.12 if k == 1 else 0.0)), Matrix.Rotation(math.pi / 2, 4, "X"))
    parts += move(crate_parts("WagonCrate", mm, 0.6), (-0.3, 2.0, 0))
    parts += move(crate_parts("WagonCrate", mm, 0.5), (0.35, 1.95, 0), 0.3)
    parts += move(sack_parts("WagonSack", mm, 495, 2), (1.4, 1.6, 0))
    parts += move(barrel_parts("WagonBarrel", mm, 0.85), (-1.35, 1.2, 0))
    # lantern on a hook at the front
    parts.append(beam("WagonLanternArm", (0.75, -1.2, 2.0), (0.95, -1.45, 2.1), 0.03, mm["iron"]))
    parts.append(dc.box("WagonLantern", (0.14, 0.14, 0.2), (0.95, -1.45, 1.92), mm["glass"], bevel=0.01))
    parts.append(dc.cone("WagonLanternTop", 0.11, 0.02, 0.08, (0.95, -1.45, 2.06), mm["iron"], segs=4))
    return parts


@piece("Village_Palisade_Gate")
def village_palisade_gate(mm):
    """Timber gate towers for the camp palisade around the stone gate frame of ENV_Gate (4 m opening,
    jambs at +-2.55 m): log clusters with a fighting platform and a small roof above, wing stubs
    that meet Village_Palisade modules at x = +-6.1, iron torch brackets."""
    parts = []
    rng = np.random.default_rng(500)
    for s in (-1, 1):
        cx = s * 3.75
        for dx, dy in ((-0.32, -0.3), (0.32, -0.3), (-0.32, 0.3), (0.32, 0.3), (0.0, 0.0)):
            h = 6.6 + rng.uniform(-0.25, 0.25)
            parts.append(log("PGLog", (cx + dx, dy, -0.3), (cx + dx, dy, h - 0.4), 0.28, mm["bark"], sides=9, r2=0.25))
            parts.append(dc.cone("PGTip", 0.25, 0.01, 0.55, (cx + dx, dy, h - 0.15), mm["planks"], segs=9))
        for z in (1.2, 3.4):
            parts.append(dc.lathe("PGLash", [(0.88, -0.07), (0.94, 0.0), (0.88, 0.07)], mm["rope"], segments=12,
                                  center=(cx, 0, z)))
        # wing stubs to the palisade line
        x = cx + s * 0.75
        while abs(x) < 6.1:
            r = rng.uniform(0.13, 0.16)
            h = rng.uniform(3.2, 3.7)
            parts.append(log("PGWing", (x + s * r, 0, -0.3), (x + s * r, 0, h - 0.35), r, mm["bark"], sides=8, r2=r * 0.92))
            parts.append(dc.cone("PGWingTip", r * 0.92, 0.01, 0.5, (x + s * r, 0, h - 0.1), mm["planks"], segs=8))
            x += s * (2 * r + 0.015)
        for z in (0.9, 2.4):
            parts.append(beam("PGWingRail", (cx + s * 0.7, 0.24, z), (s * 6.1, 0.24, z), 0.16, mm["timber"], h=0.2))
        # torch bracket on the outer face
        parts.append(beam("PGTorchArm", (cx - s * 0.6, -0.55, 3.0), (cx - s * 0.6, -0.95, 3.15), 0.05, mm["iron"]))
        parts.append(dc.lathe("PGTorchCup", [(0.0, 0.0), (0.05, 0.0), (0.1, 0.16), (0.0, 0.16)], mm["iron"], segments=8,
                              center=(cx - s * 0.6, -0.95, 3.12)))
        parts.append(dc.cone("PGTorchFlame", 0.08, 0.0, 0.3, (cx - s * 0.6, -0.95, 3.42), mm["ember"], segs=6))
    # fighting platform over the gate, railing, roof
    parts.append(dc.box("PGDeck", (8.4, 1.5, 0.14), (0, 0.15, 5.6), mm["planks"], bevel=0.01))
    for x in (-3.0, -1.5, 0.0, 1.5, 3.0):
        parts.append(beam("PGJoist", (x, -0.55, 5.47), (x, 0.85, 5.47), 0.14, mm["timber"]))
    parts.append(beam("PGBeamF", (-4.4, -0.6, 5.42), (4.4, -0.6, 5.42), 0.26, mm["timber"]))
    for k in range(22):
        x = -4.0 + k * 0.38
        parts.append(dc.box("PGRailBoard", (0.34, 0.05, 0.95), (x, -0.62, 6.15), mm["planks"], bevel=0.005,
                            rot=(0, rng.uniform(-0.03, 0.03), 0)))
    parts.append(beam("PGRailTop", (-4.2, -0.62, 6.65), (4.2, -0.62, 6.65), 0.1, mm["timber"]))
    for x in (-3.0, 3.0):
        parts.append(beam("PGRoofPost", (x, 0.6, 5.67), (x, 0.6, 7.4), 0.14, mm["timber"]))
        parts.append(beam("PGRoofPost", (x, -0.6, 6.65), (x, -0.6, 7.2), 0.12, mm["timber"]))
    parts += move(roof("PGRoof", mm, 6.4, 1.9, 30.0, 0.35, 7.1, seed=501), (0, 0, 0))
    # the camp's sign: a carved board with the ember crown over the gate
    parts.append(dc.box("PGSign", (2.2, 0.08, 0.55), (0, -0.72, 4.95), mm["planks"], bevel=0.01))
    parts += move(ember_crown("PGCrown", mm["gold"], 4.82, 0.0, 0.42), (0, -0.78, 0))
    for x in (-0.9, 0.9):
        parts.append(beam("PGSignChain", (x, -0.72, 5.22), (x, -0.62, 5.5), 0.02, mm["iron"]))
    return parts


@piece("Village_Campfire")
def village_campfire(mm):
    """Refugee campfire: a stone ring, a log teepee burning down to embers, a tripod with a pot."""
    rng = np.random.default_rng(510)
    parts = []
    for k in range(11):
        a = k * 2 * math.pi / 11 + rng.uniform(-0.1, 0.1)
        o = rock("FireStone", mm["stone"] if k % 3 else mm["dark"], rng.uniform(0.22, 0.32), 511 + k, squash=0.6)
        parts += move([o], (math.cos(a) * 0.62, math.sin(a) * 0.62, 0), a)
    parts.append(dc.lathe("FireBed", [(0.0, 0.02), (0.5, 0.02), (0.45, 0.06), (0.0, 0.09)], mm["char"], segments=14))
    parts.append(dc.sphere("FireEmbers", 0.35, (0, 0, 0.06), mm["ember"], scale=(1, 1, 0.18), segs=12, rings=5))
    for k in range(6):
        a = k * math.pi / 3 + 0.2
        parts.append(log("FireLog", (math.cos(a) * 0.45, math.sin(a) * 0.45, 0.04), (math.cos(a) * 0.06, math.sin(a) * 0.06, 0.55),
                         0.055, mm["char"] if k % 2 else mm["bark"], sides=7))
    for k in range(5):
        a = k * 1.3
        parts.append(dc.box("FireGlow", (0.22, 0.04, 0.03), (math.cos(a) * 0.2, math.sin(a) * 0.2, 0.2 + 0.06 * k), mm["ember"],
                            rot=(0, -0.9, a)))
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.5
        parts.append(beam("FireTripod", (math.cos(a) * 0.85, math.sin(a) * 0.85, 0), (0, 0, 1.35), 0.04, mm["timber"]))
    parts.append(beam("FireChain", (0, 0, 1.33), (0, 0, 0.85), 0.012, mm["iron"]))
    parts.append(dc.lathe("FirePot", [(0.0, 0.0), (0.14, 0.0), (0.2, 0.1), (0.19, 0.24), (0.17, 0.25), (0.0, 0.08)],
                          mm["iron"], segments=12, center=(0, 0, 0.6)))
    return parts


@piece("Village_Grave")
def village_grave(mm):
    """A fresh grave of the camp: an earth mound with stones and a wooden marker with a cloth strip."""
    o = dc.sphere("GraveMound", 1.0, (0, 0, 0.0), mm["rock_dark"], scale=(0.55, 1.05, 0.32), segs=14, rings=8)
    dc.displace(o, 0.05, 520, 3.0)
    parts = [o]
    rng = np.random.default_rng(521)
    for k in range(7):
        a = k * 2 * math.pi / 7
        s = rock("GraveStone", mm["stone"], rng.uniform(0.14, 0.2), 522 + k, squash=0.6)
        parts += move([s], (math.cos(a) * 0.6, math.sin(a) * 1.1, 0.0), a)
    parts.append(beam("GravePost", (0, -1.05, -0.2), (0.02, -1.08, 1.2), 0.09, mm["timber"]))
    parts.append(dc.box("GraveBoard", (0.5, 0.04, 0.3), (0.0, -1.13, 0.95), mm["planks"], bevel=0.01, rot=(0, 0.06, 0)))
    parts.append(dc.box("GraveCloth", (0.08, 0.015, 0.5), (0.2, -1.14, 0.85), mm["banner"], rot=(0, -0.15, 0)))
    return parts


def build(prefixes):
    dc.reset_scene()
    mm = mats()
    write_library(mm)
    for name, fn in PIECES.items():
        if prefixes and not any(name.startswith(p) for p in prefixes):
            continue
        export(name, fn(mm))


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
