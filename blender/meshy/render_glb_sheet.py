"""Render a Meshy GLB from several angles into one PNG sheet, to judge drafts before paying for the
next pipeline step (texture, rig, clips). Works on untextured drafts, textured models and rigged
clip GLBs (an action can be posed at a fraction of its length).

Cycles on the CPU, so it runs headless without a GPU. A three-point light and a neutral grey
backdrop; the camera frames the model's bounding box.

Usage:
  .tools/bvenv/bin/python blender/meshy/render_glb_sheet.py -- model.glb out.png \
      [--views front,threequarter,side,back] [--size 512] [--samples 24] [--action NAME --at 0.4]
"""
import argparse
import math
import os
import sys

import bpy
import mathutils

VIEWS = {"front": 0.0, "threequarter": 35.0, "side": 90.0, "back": 180.0, "threequarter_back": 145.0}


def parse() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    p = argparse.ArgumentParser()
    p.add_argument("glb")
    p.add_argument("out")
    p.add_argument("--views", default="front,threequarter,side,back")
    p.add_argument("--size", type=int, default=512)
    p.add_argument("--samples", type=int, default=24)
    p.add_argument("--action", default="")
    p.add_argument("--at", type=float, default=0.4)
    p.add_argument("--elev", type=float, default=8.0, help="camera elevation in degrees")
    return p.parse_args(argv)


def scene_bounds(objs) -> tuple:
    lo = mathutils.Vector((1e9, 1e9, 1e9))
    hi = mathutils.Vector((-1e9, -1e9, -1e9))
    deps = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        ev = o.evaluated_get(deps)
        me = ev.to_mesh()
        for v in me.vertices:
            w = ev.matrix_world @ v.co
            lo = mathutils.Vector(map(min, lo, w))
            hi = mathutils.Vector(map(max, hi, w))
        ev.to_mesh_clear()
    return lo, hi


def add_light(name: str, loc, energy: float, size: float) -> None:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.size = size
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    direction = -mathutils.Vector(loc)
    ob.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def main() -> None:
    args = parse()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.glb)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if args.action:
        act = bpy.data.actions.get(args.action) or next((a for a in bpy.data.actions if args.action in a.name), None)
        arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
        if act is not None and arm is not None:
            arm.animation_data_create()
            arm.animation_data.action = act
            f0, f1 = act.frame_range
            bpy.context.scene.frame_set(int(f0 + (f1 - f0) * args.at))
    # Untextured drafts: give them a light clay material so the shape reads.
    clay = bpy.data.materials.new("Clay")
    clay.diffuse_color = (0.62, 0.6, 0.57, 1.0)
    clay.use_nodes = True
    bsdf = clay.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.62, 0.6, 0.57, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.7
    for o in meshes:
        if len(o.data.materials) == 0:
            o.data.materials.append(clay)

    lo, hi = scene_bounds(meshes)
    centre = (lo + hi) * 0.5
    size = hi - lo
    height = max(size.z, 0.01)
    radius = max(size.x, size.y, size.z) * 0.5

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = args.size
    scene.render.resolution_y = args.size
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.16, 0.18, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    scene.world = world
    scene.view_settings.view_transform = "Standard"

    d = radius * 6.0
    add_light("Key", (centre.x + d * 0.6, centre.y - d * 0.8, centre.z + d * 0.7), 220.0 * radius ** 2, radius * 2)
    add_light("Fill", (centre.x - d * 0.8, centre.y - d * 0.4, centre.z + d * 0.2), 70.0 * radius ** 2, radius * 3)
    add_light("Rim", (centre.x, centre.y + d, centre.z + d * 0.5), 160.0 * radius ** 2, radius * 2)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 85.0
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    fov = 2.0 * math.atan(cam_data.sensor_width * 0.5 / cam_data.lens)
    dist = (radius * 1.15) / math.tan(fov * 0.5)

    tiles = []
    out_dir = os.path.dirname(os.path.abspath(args.out))
    os.makedirs(out_dir, exist_ok=True)
    base = os.path.splitext(os.path.abspath(args.out))[0]
    for name in args.views.split(","):
        yaw = math.radians(VIEWS[name])
        elev = math.radians(args.elev)
        # glTF +Z (model front) becomes Blender -Y after import.
        direction = mathutils.Vector((math.sin(yaw), -math.cos(yaw), 0.0))
        cam.location = centre + direction * dist * math.cos(elev) + mathutils.Vector((0, 0, dist * math.sin(elev)))
        cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
        path = "%s_%s.png" % (base, name)
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append(path)
    # Compose the tiles side by side.
    imgs = [bpy.data.images.load(p) for p in tiles]
    w, h = imgs[0].size
    sheet = bpy.data.images.new("Sheet", w * len(imgs), h)
    px = [0.0] * (w * len(imgs) * h * 4)
    for i, im in enumerate(imgs):
        src = list(im.pixels)
        for row in range(h):
            s = row * w * 4
            dst = (row * w * len(imgs) + i * w) * 4
            px[dst:dst + w * 4] = src[s:s + w * 4]
    sheet.pixels = px
    sheet.filepath_raw = args.out
    sheet.file_format = "PNG"
    sheet.save()
    for p in tiles:
        os.remove(p)
    print("sheet", args.out, "height %.3f" % height, "size", tuple(round(v, 3) for v in size))


if __name__ == "__main__":
    main()
