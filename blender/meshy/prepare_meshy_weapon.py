"""Prepare a Meshy weapon GLB for attachment (Day 15).

Removes Meshy's helper Icosphere, downsizes textures to 1024 px, moves the grip (10 cm below the
top end, where Meshy put the pommel) to the origin and flips the model so the blade points +Z in
Blender (+Y in Godot). Usage:
  .tools/bvenv/bin/python blender/meshy/prepare_meshy_weapon.py <meshy.glb> <out.glb>
"""
import bpy, sys, os
src, out = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.name.startswith("Icosphere"):
        bpy.data.objects.remove(o, do_unlink=True)
for img in bpy.data.images:
    w, h = img.size
    if max(w, h) > 1024:
        img.scale(1024, 1024); img.pack()
mesh = [o for o in bpy.data.objects if o.type == "MESH"]
import mathutils
for o in mesh:
    me = o.data
    o.data.transform(o.matrix_world); o.matrix_world = mathutils.Matrix.Identity(4)
    zs = [v.co.z for v in me.vertices]; zmax = max(zs); zmin = min(zs)
    xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]
    # Meshy delivered the sword pommel-up: put the grip (10 cm below the pommel) at the origin
    # and flip so the blade points +Z (Godot +Y).
    grip = mathutils.Vector(((max(xs)+min(xs))/2, (max(ys)+min(ys))/2, zmax - 0.1))
    me.transform(mathutils.Matrix.Translation(-grip))
    me.transform(mathutils.Matrix.Rotation(3.14159265, 4, "X"))
    print("grip", tuple(round(v,3) for v in grip), "z", round(zmin,3), round(zmax,3))
for o in mesh: print("mesh", o.name, tuple(round(v,3) for v in o.dimensions), len(o.data.polygons))
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True)
print("exported", out, os.path.getsize(out)//1024, "KB")
