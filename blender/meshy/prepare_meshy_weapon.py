"""Prepare a Meshy weapon GLB for attachment (Day 15, generalised for the region characters).

Removes Meshy's helper Icosphere, downsizes textures to 1024 px, scales the weapon to its real length,
moves the grip to the origin and turns the model so the blade/haft points +Z in Blender (+Y in Godot),
the convention CharacterVisual attachments use (ASSET_STANDARDS §2).

Usage:
  .tools/bvenv/bin/python blender/meshy/prepare_meshy_weapon.py <meshy.glb> <out.glb>   (Day 15 form)
  .tools/bvenv/bin/python blender/meshy/prepare_meshy_weapon.py -- <meshy.glb> <out.glb> \
      [--grip top|bottom|centre] [--offset 0.1] [--length 1.2] [--emissive 2.0]

--grip names the end of the model (along its long axis, Blender Z) that holds the grip: "top" when
Meshy delivered the weapon pommel-up (the Day 15 sword), "bottom" for blade-up swords and head-up
hammers, "centre" for shields (grip on the middle of the back). --offset is the distance in metres
(after scaling) from that end to the hand. With "bottom" the model already points +Z; with "top" it
is flipped. --flip turns a point-up shield the right way round. --emissive adds the ember emission map of merge_meshy_clips.py.
"""
import argparse
import os
import sys

import bpy
import mathutils

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from merge_meshy_clips import add_emission  # noqa: E402


def parse() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[-2:]
    p = argparse.ArgumentParser()
    p.add_argument("src")
    p.add_argument("out")
    p.add_argument("--grip", default="top", choices=["top", "bottom", "centre"])
    p.add_argument("--offset", type=float, default=0.1)
    p.add_argument("--length", type=float, default=0.0, help="real length in metres, 0 keeps it")
    p.add_argument("--texture", type=int, default=1024)
    p.add_argument("--emissive", type=float, default=0.0)
    p.add_argument("--flip", action="store_true", help="turn 180 degrees about the depth axis (point-up shields)")
    return p.parse_args(argv)


def main() -> None:
    args = parse()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.src)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    for img in bpy.data.images:
        w, h = img.size
        if max(w, h) > args.texture:
            f = args.texture / max(w, h)
            img.scale(int(w * f), int(h * f))
            img.pack()
    mesh = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in mesh:
        o.data.transform(o.matrix_world)
        o.matrix_world = mathutils.Matrix.Identity(4)
    zs = [v.co.z for o in mesh for v in o.data.vertices]
    xs = [v.co.x for o in mesh for v in o.data.vertices]
    ys = [v.co.y for o in mesh for v in o.data.vertices]
    zmin, zmax = min(zs), max(zs)
    scale = args.length / (zmax - zmin) if args.length > 0 else 1.0
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    off = args.offset / scale
    if args.grip == "top":
        grip = mathutils.Vector((cx, cy, zmax - off))
    elif args.grip == "bottom":
        grip = mathutils.Vector((cx, cy, zmin + off))
    else:
        grip = mathutils.Vector((cx, max(ys), (zmax + zmin) / 2))  # back face of a shield
    xf = mathutils.Matrix.Scale(scale, 4) @ mathutils.Matrix.Translation(-grip)
    if args.grip == "top":
        xf = mathutils.Matrix.Rotation(3.14159265, 4, "X") @ xf
    if args.flip:
        xf = mathutils.Matrix.Rotation(3.14159265, 4, "Y") @ xf
    for o in mesh:
        o.data.transform(xf)
    print("grip", tuple(round(v, 3) for v in grip), "scale %.3f" % scale)
    if args.emissive > 0.0:
        add_emission(args.emissive)
    for o in mesh:
        o.data.update()
        print("mesh", o.name, tuple(round(v, 3) for v in o.dimensions), len(o.data.polygons))
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", export_yup=True)
    print("exported", args.out, os.path.getsize(args.out) // 1024, "KB")


if __name__ == "__main__":
    main()
