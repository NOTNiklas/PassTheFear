"""VS-05b: the reusable icon renderer (STYLE_GUIDE §6.1).

Fixed orthographic camera (20° above the horizon), fixed three-point light rig placed in the camera's frame
(warm key top left, cool rim behind right, dim warm fill lower right), dark warm environment for metal
reflections, transparent background, Cycles CPU with denoising. Models are normalised to a unit bounding box,
posed, framed to fill the canvas minus a margin, rendered, then post-processed with numpy: a soft dark outline
(2 px at 128 px/cell) separates the silhouette from any background. PNGs are written with zlib level 9.
"""
import math
import os
import struct
import sys
import zlib

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "lib")))
import da_core as dc  # noqa: E402

CELL_PX = 128          # pixels per inventory cell
MAX_PX = 512           # longest canvas side
ELEVATION = 20.0       # camera above the horizon (degrees)
MARGIN = 0.06          # empty border on the limiting side
SAMPLES = int(os.environ.get("ICON_SAMPLES", "96"))
OUTLINE_PX = 3.0       # at 128 px per cell: ~1 px at the 42 px inventory cell
OUTLINE_RGB = (11 / 255, 9 / 255, 8 / 255)   # soot_900
OUTLINE_ALPHA = 0.7

KEY = {"dir": (-1.25, 1.35, -1.1), "color": (1.0, 0.86, 0.7), "power": 260.0, "size": 1.6}
RIM = {"dir": (1.5, 0.75, 1.6), "color": (0.72, 0.82, 1.0), "power": 420.0, "size": 0.9}
RIM2 = {"dir": (-1.4, 0.4, 1.7), "color": (1.0, 0.78, 0.55), "power": 160.0, "size": 0.9}
FILL = {"dir": (1.3, -0.7, -1.2), "color": (1.0, 0.82, 0.68), "power": 55.0, "size": 2.5}


def setup_scene() -> None:
    dc.reset_scene()
    scn = bpy.context.scene
    scn.render.engine = "CYCLES"
    scn.cycles.device = "CPU"
    scn.cycles.samples = SAMPLES
    scn.cycles.use_adaptive_sampling = True
    scn.cycles.max_bounces = 6
    scn.cycles.transmission_bounces = 6
    try:
        scn.cycles.use_denoising = True
        scn.cycles.denoiser = "OPENIMAGEDENOISE"
    except (AttributeError, TypeError):
        scn.cycles.use_denoising = False
    scn.render.film_transparent = True
    scn.render.filter_size = 1.2
    scn.view_settings.view_transform = "AgX"
    try:
        scn.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    scn.view_settings.exposure = 0.35
    scn.render.image_settings.file_format = "PNG"
    scn.render.image_settings.color_mode = "RGBA"
    world = bpy.data.worlds.new("IconWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    # vertical gradient: warm grey above, dark below (reflections on metal read as form)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.35
    ramp.color_ramp.elements[0].color = (0.004, 0.003, 0.003, 1)
    ramp.color_ramp.elements[1].position = 0.75
    ramp.color_ramp.elements[1].color = (0.11, 0.085, 0.065, 1)
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.0
    scn.world = world
    cam = bpy.data.objects.new("IconCam", bpy.data.cameras.new("IconCam"))
    cam.data.type = "ORTHO"
    cam.data.clip_start = 0.01
    cam.data.clip_end = 100.0
    scn.collection.objects.link(cam)
    scn.camera = cam
    el = math.radians(ELEVATION)
    cam.location = Vector((0.0, -math.cos(el), math.sin(el))) * 10.0
    cam.rotation_euler = (-cam.location).to_track_quat("-Z", "Y").to_euler()
    for name, spec in (("Key", KEY), ("Rim", RIM), ("Rim2", RIM2), ("Fill", FILL)):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy = spec["power"]
        ld.color = spec["color"]
        ld.size = spec["size"]
        ob = bpy.data.objects.new(name, ld)
        scn.collection.objects.link(ob)


def clear_models() -> None:
    for ob in list(bpy.data.objects):
        if ob.type == "MESH":
            bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        if me.users == 0:
            bpy.data.meshes.remove(me)


def normalise(objs: list, rot=(0.0, 0.0, 0.0)) -> list:
    """Applies the pose rotation (radians, XYZ) and scales the group so its largest bbox side is 1, centred."""
    objs = [o for o in objs if o is not None]
    m = Euler(rot, "XYZ").to_matrix().to_4x4()
    for o in objs:
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        o.data.transform(m)
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        for v in o.data.vertices:
            lo = Vector(map(min, lo, v.co))
            hi = Vector(map(max, hi, v.co))
    c = (lo + hi) * 0.5
    s = 1.0 / max(hi - lo)
    t = Matrix.Scale(s, 4) @ Matrix.Translation(-c)
    for o in objs:
        o.data.transform(t)
        o.data.update()
    return objs


def _place_lights(center: Vector, cam) -> None:
    rot = cam.matrix_world.to_3x3()
    right, up, back = rot.col[0], rot.col[1], rot.col[2]  # camera looks along -back
    for name, spec in (("Key", KEY), ("Rim", RIM), ("Rim2", RIM2), ("Fill", FILL)):
        ob = bpy.data.objects[name]
        dx, dy, dz = spec["dir"]  # right, up, depth (+ = behind the object, away from the camera)
        pos = center + right * dx * 1.6 + up * dy * 1.6 - back * dz * 1.6
        ob.location = pos
        ob.rotation_euler = (center - pos).to_track_quat("-Z", "Y").to_euler()


def frame(objs: list, w: int, h: int, margin: float = MARGIN) -> None:
    scn = bpy.context.scene
    cam = scn.camera
    el = math.radians(ELEVATION)
    cam.location = Vector((0.0, -math.cos(el), math.sin(el))) * 10.0
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    pts = [inv @ (o.matrix_world @ v.co) for o in objs for v in o.data.vertices]
    xs = [p.x for p in pts]
    ys = [p.y for p in pts]
    bw, bh = max(xs) - min(xs), max(ys) - min(ys)
    cx, cy = (max(xs) + min(xs)) * 0.5, (max(ys) + min(ys)) * 0.5
    need_w, need_h = bw * (1 + 2 * margin), bh * (1 + 2 * margin)
    if w >= h:
        ortho = max(need_w, need_h * w / h)
    else:
        ortho = max(need_h, need_w * h / w)
    cam.data.ortho_scale = ortho
    rot = cam.matrix_world.to_3x3()
    cam.location = cam.location + rot.col[0] * cx + rot.col[1] * cy
    scn.render.resolution_x = w
    scn.render.resolution_y = h
    scn.render.resolution_percentage = 100
    bpy.context.view_layer.update()
    _place_lights(cam.location - rot.col[2] * 10.0, cam)


def _write_png(path: str, rgba8: np.ndarray) -> None:
    h, w, _ = rgba8.shape
    raw = b"".join(b"\x00" + rgba8[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def _dilate(a: np.ndarray, r: float) -> np.ndarray:
    out = a.copy()
    ri = int(math.ceil(r))
    for dy in range(-ri, ri + 1):
        for dx in range(-ri, ri + 1):
            d = math.hypot(dx, dy)
            if d == 0 or d > r + 0.5:
                continue
            wgt = min(1.0, r + 0.5 - d)
            sh = np.roll(np.roll(a, dy, 0), dx, 1) * wgt
            out = np.maximum(out, sh)
    return out


def post_process(src: str, dst: str, outline_px: float = OUTLINE_PX) -> None:
    img = bpy.data.images.load(src)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]  # top row first
    bpy.data.images.remove(img)
    rgb, a = px[..., :3], px[..., 3]
    ol = np.clip(_dilate(a, outline_px) - a, 0, 1) * OUTLINE_ALPHA
    out_a = a + ol * (1 - a)
    orgb = np.array(OUTLINE_RGB, dtype=np.float32)
    num = rgb * a[..., None] + orgb[None, None, :] * (ol * (1 - a))[..., None]
    out_rgb = np.where(out_a[..., None] > 1e-5, num / np.maximum(out_a[..., None], 1e-5), 0)
    res = np.concatenate([out_rgb, out_a[..., None]], -1)
    res[res[..., 3] < 1.0 / 255] = 0
    _write_png(dst, np.clip(res * 255 + 0.5, 0, 255).astype(np.uint8))


def write_import(path: str) -> None:
    """Partial Godot .import (Godot completes it): mipmaps for downscaled drawing, never VRAM-compressed."""
    imp = path + ".import"
    params = {"mipmaps/generate": "true", "detect_3d/compress_to": "0", "process/fix_alpha_border": "true"}
    if not os.path.exists(imp):
        lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", ""]
        lines += ["%s=%s" % kv for kv in params.items()]
        with open(imp, "w") as f:
            f.write("\n".join(lines) + "\n")
        return
    with open(imp) as f:
        text = f.read().split("\n")
    for k, v in params.items():
        for i, line in enumerate(text):
            if line.startswith(k + "="):
                text[i] = "%s=%s" % (k, v)
    with open(imp, "w") as f:
        f.write("\n".join(text))


def render(objs: list, footprint: tuple, path: str, tmp_dir: str, margin: float = MARGIN) -> str:
    fx, fy = footprint
    w, h = fx * CELL_PX, fy * CELL_PX
    k = min(1.0, MAX_PX / max(w, h))
    w, h = int(w * k), int(h * k)
    frame(objs, w, h, margin)
    scn = bpy.context.scene
    tmp = os.path.join(tmp_dir, os.path.basename(path))
    scn.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    post_process(tmp, path, OUTLINE_PX * k)
    write_import(path)
    return path
