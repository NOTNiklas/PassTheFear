"""DARK ASCENSION – Blender core helpers.

Scene reset, procedural PBR materials (textures generated with numpy and packed into
the GLB), mesh primitives (tubes, lathes, boxes), UV projection and glTF export.
Runs headless through the `bpy` Python module (Blender 5.x).
"""
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

TEX_SIZE = 256
_tex_cache: dict = {}
_mat_cache: dict = {}


# ----------------------------------------------------------------------------- scene
def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _tex_cache.clear()
    _mat_cache.clear()
    scn = bpy.context.scene
    scn.render.fps = 24
    scn.unit_settings.system = "METRIC"


def link(obj: bpy.types.Object) -> bpy.types.Object:
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_object(name: str, bm: bmesh.types.BMesh, material=None) -> bpy.types.Object:
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    link(obj)
    if material is not None:
        me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    return obj


# ----------------------------------------------------------------------------- noise
def _fbm(size: int, seed: int, falloff: float = 1.6, stretch=(1.0, 1.0)) -> np.ndarray:
    """Tileable fractal noise in [0,1] via a 1/f^falloff spectrum."""
    rng = np.random.default_rng(seed)
    fx = np.fft.fftfreq(size)[:, None] * stretch[0]
    fy = np.fft.rfftfreq(size)[None, :] * stretch[1]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    amp = 1.0 / np.power(f, falloff)
    amp[0, 0] = 0.0
    phase = rng.uniform(0, 2 * np.pi, amp.shape)
    spec = amp * np.exp(1j * phase)
    img = np.fft.irfft2(spec, s=(size, size))
    img -= img.min()
    img /= max(img.max(), 1e-6)
    return img


def _pattern(kind: str, seed: int) -> np.ndarray:
    n = TEX_SIZE
    yy, xx = np.mgrid[0:n, 0:n] / n
    base = _fbm(n, seed)
    fine = _fbm(n, seed + 7, 0.9)
    if kind == "metal":
        streak = _fbm(n, seed + 3, 1.2, (8.0, 0.4))
        h = 0.55 + 0.25 * (base - 0.5) + 0.25 * (streak - 0.5) + 0.1 * (fine - 0.5)
        rng = np.random.default_rng(seed)
        for _ in range(40):  # scratches
            x0, y0 = rng.uniform(0, n, 2)
            ang = rng.uniform(0, math.pi)
            ln = rng.uniform(10, 60)
            for t in np.linspace(0, ln, int(ln) * 2):
                x = int(x0 + math.cos(ang) * t) % n
                y = int(y0 + math.sin(ang) * t) % n
                h[y, x] += 0.25
    elif kind == "leather":
        cells = _fbm(n, seed + 11, 0.6)
        h = 0.5 + 0.35 * (base - 0.5) + 0.3 * (np.abs(cells - 0.5) * 2 - 0.5)
    elif kind == "cloth":
        weave = 0.5 + 0.25 * np.sin(xx * n * math.pi * 0.5) * np.sin(yy * n * math.pi * 0.5)
        h = 0.45 * weave + 0.4 * base + 0.15 * fine
    elif kind == "wood":
        grain = _fbm(n, seed + 5, 1.4, (0.3, 6.0))
        h = 0.5 + 0.5 * np.sin(grain * 30.0) * 0.4 + 0.2 * (base - 0.5)
    elif kind == "stone":
        h = 0.3 + 0.6 * base + 0.25 * (fine - 0.5)
        cracks = np.abs(_fbm(n, seed + 9, 1.3) - 0.5)
        h -= 0.35 * (cracks < 0.02)
    elif kind == "bone":
        h = 0.6 + 0.25 * (base - 0.5) + 0.15 * (_fbm(n, seed + 2, 1.0, (0.5, 4.0)) - 0.5)
    elif kind == "skin":
        h = 0.55 + 0.12 * (base - 0.5) + 0.08 * (fine - 0.5)
    elif kind == "bark":
        grain = _fbm(n, seed + 5, 1.2, (0.2, 5.0))
        h = 0.3 + 0.7 * np.abs(np.sin(grain * 18.0))
    elif kind == "fur":
        h = 0.5 + 0.5 * (_fbm(n, seed + 4, 0.8, (0.3, 6.0)) - 0.5)
    elif kind == "plaster":  # VS-01k: daub infill, smooth with hairline cracks and flaked patches
        cracks = np.abs(_fbm(n, seed + 9, 1.25) - 0.5)
        flake = np.clip((_fbm(n, seed + 13, 1.5) - 0.68) * 6.0, 0, 1)
        h = 0.62 + 0.12 * (base - 0.5) + 0.06 * (fine - 0.5) - 0.3 * (cracks < 0.012) - 0.25 * flake
    elif kind == "char":  # VS-01k: charred wood, alligator cracks along the grain
        grain = _fbm(n, seed + 5, 1.3, (0.3, 4.0))
        cells = np.abs(_fbm(n, seed + 11, 1.1, (1.0, 0.5)) - 0.5)
        h = 0.3 + 0.35 * np.clip(cells * 8.0, 0, 1) + 0.25 * np.abs(np.sin(grain * 14.0))
    elif kind == "ashlar":  # VS-01k: dressed stone courses (4 rows, staggered joints) for fortress walls
        rows = 4
        row = np.floor(yy * rows)
        bu = xx * 2 + 0.5 * (row % 2)
        jy = np.abs((yy * rows) % 1.0 - 0.5)
        jx = np.abs(bu % 1.0 - 0.5)
        block = np.clip((0.5 - jy) * 14, 0, 1) * np.clip((0.5 - jx) * 24, 0, 1)
        rng = np.random.default_rng(seed)
        face = rng.uniform(-0.14, 0.14, (rows, 2))[row.astype(int) % rows, np.floor(bu).astype(int) % 2]
        h = 0.05 + block * (0.7 + face + 0.25 * (base - 0.5)) + 0.1 * (fine - 0.5)
    elif kind == "rock":  # VS-01k: rough cliff and tunnel rock, ridged strata
        ridged = 1.0 - np.abs(_fbm(n, seed + 3, 1.4) - 0.5) * 2.0
        strata = _fbm(n, seed + 6, 1.6, (0.25, 3.0))
        h = 0.2 + 0.35 * ridged + 0.3 * strata + 0.15 * (fine - 0.5)
    elif kind == "straw":  # VS-01k: hay and thatch, long fibres
        h = 0.45 + 0.5 * (_fbm(n, seed + 4, 0.7, (0.15, 8.0)) - 0.5) + 0.15 * (fine - 0.5)
    else:  # plain
        h = 0.5 + 0.2 * (base - 0.5)
    return np.clip(h, 0.0, 1.0)


def _image(name: str, rgba: np.ndarray) -> bpy.types.Image:
    img = bpy.data.images.new(name, TEX_SIZE, TEX_SIZE, alpha=False)
    img.pixels.foreach_set(rgba.astype(np.float32).ravel())
    img.pack()
    img.file_format = "PNG"
    return img


def _textures(kind: str, color, seed: int):
    key = (kind, tuple(round(c, 3) for c in color), seed)
    if key in _tex_cache:
        return _tex_cache[key]
    h = _pattern(kind, seed)
    c = np.array(color[:3])
    shade = 0.55 + 0.9 * h[..., None]
    if kind in ("metal",):
        shade = 0.75 + 0.5 * h[..., None]
    rgb = np.clip(c[None, None, :] * shade, 0, 1)
    # grime in cavities
    grime = _fbm(TEX_SIZE, seed + 21, 1.8)[..., None]
    rgb *= 0.8 + 0.2 * grime
    # linear -> sRGB for the stored PNG
    srgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(rgb, 1 / 2.4) - 0.055)
    rgba = np.concatenate([srgb, np.ones_like(srgb[..., :1])], axis=-1)
    base_img = _image(f"T_{kind}_{len(_tex_cache)}_C", rgba)
    # normal map from height
    strength = {"metal": 2.0, "cloth": 3.0, "stone": 5.0, "bark": 6.0, "leather": 3.0, "plaster": 3.0,
                "char": 6.0, "ashlar": 5.0, "rock": 7.0, "straw": 4.0}.get(kind, 2.5)
    gy, gx = np.gradient(h)
    nx, ny = -gx * strength * 8, gy * strength * 8
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nrm = np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5
    nrgba = np.concatenate([nrm, np.ones_like(nrm[..., :1])], axis=-1)
    nimg = _image(f"T_{kind}_{len(_tex_cache)}_N", nrgba)
    nimg.colorspace_settings.name = "Non-Color"
    _tex_cache[key] = (base_img, nimg)
    return base_img, nimg


def material(name: str, color, kind: str = "plain", metallic: float = 0.0,
             roughness: float = 0.7, emission=None, emission_strength: float = 1.0,
             seed: int = 1, textured: bool = True) -> bpy.types.Material:
    """PBR material. Base colour + normal are baked into small packed PNGs so the
    glTF exporter writes them (procedural node trees are not exportable)."""
    if name in _mat_cache:
        return _mat_cache[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if textured:
        cimg, nimg = _textures(kind, color, seed)
        tc = nt.nodes.new("ShaderNodeTexImage")
        tc.image = cimg
        nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = nimg
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.8
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    else:
        bsdf.inputs["Base Color"].default_value = (*color[:3], 1.0)
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission[:3], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    _mat_cache[name] = mat
    return mat


# ----------------------------------------------------------------------------- uv
def box_uv(obj: bpy.types.Object, scale: float = 2.0) -> None:
    """Deterministic box projection in object space (no operators needed)."""
    me = obj.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uv = me.uv_layers.active.data
    verts = me.vertices
    for poly in me.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            co = verts[me.loops[li].vertex_index].co
            if ax == 0:
                u, v = co.y, co.z
            elif ax == 1:
                u, v = co.x, co.z
            else:
                u, v = co.x, co.y
            uv[li].uv = (u * scale, v * scale)


# ----------------------------------------------------------------------------- primitives
def _frame(direction: Vector):
    d = direction.normalized()
    up = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((0, -1, 0))
    x = d.cross(up).normalized()
    y = x.cross(d).normalized()
    return x, y, d


def tube(name, points, radii, material=None, sides=12, cap=True, profile=None,
         twist=0.0) -> bpy.types.Object:
    """Lofted tube along a polyline. radii: float or (rx, ry) per point.
    profile: optional list of (x,y) unit profile points instead of a circle."""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    rings = []
    if profile is None:
        profile = [(math.cos(2 * math.pi * i / sides), math.sin(2 * math.pi * i / sides))
                   for i in range(sides)]
    for i, p in enumerate(pts):
        if i == 0:
            d = pts[1] - pts[0]
        elif i == len(pts) - 1:
            d = pts[-1] - pts[-2]
        else:
            d = (pts[i + 1] - pts[i - 1])
        x, y, _ = _frame(d)
        r = radii[i]
        rx, ry = (r, r) if isinstance(r, (int, float)) else r
        a = twist * i
        ring = []
        for (px, py) in profile:
            qx = px * math.cos(a) - py * math.sin(a)
            qy = px * math.sin(a) + py * math.cos(a)
            ring.append(bm.verts.new(p + x * qx * rx + y * qy * ry))
        rings.append(ring)
    m = len(profile)
    for a, b in zip(rings, rings[1:]):
        for j in range(m):
            bm.faces.new((a[j], a[(j + 1) % m], b[(j + 1) % m], b[j]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_object(name, bm, material)
    box_uv(obj)
    return obj


def lathe(name, profile, material=None, segments=24, center=(0, 0, 0), scale=(1, 1, 1),
          angle=2 * math.pi, cap_top=False) -> bpy.types.Object:
    """Revolve (radius, z) profile around Z."""
    bm = bmesh.new()
    rings = []
    full = abs(angle - 2 * math.pi) < 1e-4
    steps = segments if full else segments + 1
    for (r, z) in profile:
        ring = []
        for i in range(steps):
            a = angle * i / segments - (0 if full else angle / 2) + (math.pi / 2 if not full else 0)
            ring.append(bm.verts.new((center[0] + math.cos(a) * r * scale[0],
                                      center[1] + math.sin(a) * r * scale[1],
                                      center[2] + z * scale[2])))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for j in range(steps if full else steps - 1):
            j2 = (j + 1) % steps
            bm.faces.new((a[j], a[j2], b[j2], b[j]))
    if cap_top and full:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = mesh_object(name, bm, material)
    box_uv(obj)
    return obj


def box(name, size, center=(0, 0, 0), material=None, bevel=0.0, rot=(0, 0, 0),
        taper=None, bevel_segments: int = 2) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if taper is not None and v.co.z > 0:  # taper top face (x, y factors)
            v.co.x *= taper[0]
            v.co.y *= taper[1]
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=bevel_segments,
                        affect="EDGES", profile=0.5)
    m = Matrix.Translation(center) @ _euler_m(rot)
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    obj = mesh_object(name, bm, material)
    for p in obj.data.polygons:
        p.use_smooth = bevel > 0
    box_uv(obj)
    return obj


def _euler_m(rot):
    from mathutils import Euler
    return Euler(rot, "XYZ").to_matrix().to_4x4()


def sphere(name, radius, center=(0, 0, 0), material=None, scale=(1, 1, 1), segs=16,
           rings=10, rot=(0, 0, 0)) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ _euler_m(rot), verts=bm.verts)
    obj = mesh_object(name, bm, material)
    box_uv(obj)
    return obj


def cone(name, r1, r2, depth, center=(0, 0, 0), material=None, segs=12, rot=(0, 0, 0),
         scale=(1, 1, 1)) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r1, radius2=r2,
                          depth=depth)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(center) @ _euler_m(rot), verts=bm.verts)
    obj = mesh_object(name, bm, material)
    box_uv(obj)
    return obj


def displace(obj, amount: float, seed: int = 0, freq: float = 3.0) -> None:
    """Cheap deterministic noise displacement along normals."""
    rng = np.random.default_rng(seed)
    k = rng.normal(size=(6, 3)) * freq
    ph = rng.uniform(0, 6.28, 6)
    me = obj.data
    me.calc_normals_split() if hasattr(me, "calc_normals_split") else None
    for v in me.vertices:
        c = np.array(v.co)
        n = sum(math.sin(float(k[i] @ c) + ph[i]) / (i + 1) for i in range(6))
        v.co += v.normal * (amount * n)


def apply_modifiers(obj) -> None:
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    old = obj.data
    obj.modifiers.clear()
    obj.data = me
    bpy.data.meshes.remove(old)


def subdivide(obj, levels: int = 1) -> None:
    m = obj.modifiers.new("Subsurf", "SUBSURF")
    m.levels = levels
    m.render_levels = levels
    apply_modifiers(obj)


def join(objs, name: str) -> bpy.types.Object:
    """Join mesh objects (keeps materials and vertex groups) without operators."""
    objs = [o for o in objs if o is not None]
    bm_all = bpy.data.meshes.new(name)
    target = bpy.data.objects.new(name, bm_all)
    link(target)
    with bpy.context.temp_override(active_object=target, selected_editable_objects=objs + [target],
                                   object=target):
        bpy.ops.object.join()
    return target


def export_glb(path: str, selection=None, images: bool = True) -> None:
    """images=False writes materials without textures (kit pieces that use a shared material library)."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if selection is not None:
        for o in bpy.context.scene.objects:
            o.select_set(o in selection)
    kwargs = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                  export_animations=True, export_skins=True,
                  use_selection=selection is not None)
    if not images:
        kwargs["export_image_format"] = "NONE"
    try:
        bpy.ops.export_scene.gltf(export_animation_mode="ACTIONS", **kwargs)
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)
    print("exported", path, os.path.getsize(path) // 1024, "KB")
