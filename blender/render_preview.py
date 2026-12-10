"""Render a contact sheet of a GLB (validation of export + animations).

Usage: python blender/render_preview.py <file.glb> <out.png> [Anim:frame ...]
Imports the GLB (tests the round trip), renders with Cycles CPU from front and from the
isometric game angle, then one frame per requested animation.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

src, out = sys.argv[1], sys.argv[2]
shots = sys.argv[3:] or ["Idle:1", "Run:5", "Attack:11", "Cast:12", "Dodge:6", "Death:30"]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
scn = bpy.context.scene
scn.render.engine = "CYCLES"
scn.cycles.samples = 12
scn.cycles.device = "CPU"
scn.render.resolution_x = 320
scn.render.resolution_y = 400
scn.render.film_transparent = False
world = bpy.data.worlds.new("W")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.08, 0.08, 0.1, 1)
scn.world = world

objs = [o for o in scn.objects if o.type == "MESH"]
arm = next((o for o in scn.objects if o.type == "ARMATURE"), None)
top = max((o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box)
size = max(top, 1.0)

floor_me = bpy.data.meshes.new("F")
floor_me.from_pydata([(-5, -5, 0), (5, -5, 0), (5, 5, 0), (-5, 5, 0)], [], [(0, 1, 2, 3)])
floor = bpy.data.objects.new("F", floor_me)
fm = bpy.data.materials.new("FM")
fm.use_nodes = True
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.12, 0.11, 0.1, 1)
floor_me.materials.append(fm)
scn.collection.objects.link(floor)

sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 2.2
sun.rotation_euler = (math.radians(50), 0, math.radians(30))
scn.collection.objects.link(sun)
fill = bpy.data.objects.new("Fill", bpy.data.lights.new("Fill", "AREA"))
fill.data.energy = 120 * size
fill.location = (-2, -3, 2.5 * size)
scn.collection.objects.link(fill)

cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scn.collection.objects.link(cam)
scn.camera = cam
cam.data.lens = 60


def aim(loc, target):
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def set_anim(name, frame):
    if arm is None:
        return
    act = bpy.data.actions.get(name) or next((a for a in bpy.data.actions if a.name.startswith(name)), None)
    if act is None:
        print("missing action", name, [a.name for a in bpy.data.actions])
        return
    arm.animation_data_create()
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and act.slots:
        arm.animation_data.action_slot = act.slots[0]
    scn.frame_set(frame)


tiles = []
tmpdir = os.path.join(os.path.dirname(out), "_tiles")
os.makedirs(tmpdir, exist_ok=True)
views = [("front", (0, -3.3 * size, 0.95 * size), (0, 0, 0.88 * size)),
         ("back", (1.6 * size, 2.9 * size, 1.1 * size), (0, 0, 0.88 * size)),
         ("iso", (6.0 * size, -6.0 * size, 7.4 * size), (0, 0, 0.6 * size))]
for i, (label, loc, tgt) in enumerate(views):
    set_anim("Idle", 1)
    aim(loc, tgt)
    p = os.path.join(tmpdir, f"{i}.png")
    scn.render.filepath = p
    bpy.ops.render.render(write_still=True)
    tiles.append(p)
for j, sh in enumerate(shots):
    name, frame = sh.split(":")
    set_anim(name, int(frame))
    aim((1.9 * size, -2.9 * size, 1.3 * size), (0, 0, 0.8 * size))
    p = os.path.join(tmpdir, f"s{j}.png")
    scn.render.filepath = p
    bpy.ops.render.render(write_still=True)
    tiles.append(p)

# stitch with Blender's image API (no PIL dependency)
import numpy as np  # noqa: E402

imgs = []
for p in tiles:
    im = bpy.data.images.load(p)
    a = np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)
    imgs.append(a)
cols = 4
rows = math.ceil(len(imgs) / cols)
H, W = imgs[0].shape[:2]
sheet = np.zeros((rows * H, cols * W, 4), dtype=np.float32)
for k, a in enumerate(imgs):
    r, c = divmod(k, cols)
    sheet[(rows - 1 - r) * H:(rows - r) * H, c * W:(c + 1) * W] = a
res = bpy.data.images.new("sheet", cols * W, rows * H, alpha=True)
res.pixels.foreach_set(sheet.ravel())
res.filepath_raw = out
res.file_format = "PNG"
res.save()
print("preview", out)
