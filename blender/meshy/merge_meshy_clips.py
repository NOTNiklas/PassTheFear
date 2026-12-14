"""Merge a Meshy rigged character with per-clip Meshy animation GLBs into one game GLB.

Meshy delivers one GLB for the rigged character and one GLB per animation (each carrying a
full copy of the skinned mesh). The game's clip contract (documentation/asset_pipeline/
ASSET_STANDARDS.md) wants a single GLB whose AnimationPlayer holds clips named Idle, Run,
Attack, Hit, Death (+ Dodge, Attack2, Cast for playable characters). This script:

  1. imports the rigged character (armature + skinned mesh),
  2. imports each clip GLB, takes its action, renames it to the contract name and discards
     the duplicate mesh/armature,
  3. strips horizontal root motion from the hips (the game moves the body itself),
  4. removes Meshy helper objects (an "Icosphere" bound proxy),
  5. optionally downsizes the base-colour texture,
  6. optionally derives an emission map from the base colour (``--emissive``): the bright,
     saturated ember-orange pixels Meshy paints for glowing cracks, eyes and embers become an
     emissive texture, so they glow in the game instead of being flat paint,
  7. exports one GLB with every action.

Usage (bpy as a module, see tools/build_assets.sh):
  .tools/bvenv/bin/python blender/meshy/merge_meshy_clips.py -- \
      --rig rig.glb --clip Idle=idle.glb --clip Run=run.glb ... --out assets/x/y.glb \
      [--texture 1024] [--keep-root Death] [--emissive 2.0]
"""
import argparse
import os
import sys

import bpy
import numpy as np

HIPS = "mixamorig:Hips"
# Hips location channels in bone space on Meshy's Mixamo-style rig: 0 lateral, 1 vertical,
# 2 forward (measured on a roll-dodge clip: index 2 travels 3.5 m, index 1 dips 0.9 m).
HORIZONTAL = (0, 2)


def parse() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    p = argparse.ArgumentParser()
    p.add_argument("--rig", required=True)
    p.add_argument("--clip", action="append", default=[], help="Name=path.glb")
    p.add_argument("--out", required=True)
    p.add_argument("--texture", type=int, default=0, help="max texture edge, 0 keeps it")
    p.add_argument("--keep-root", action="append", default=[],
                   help="clip names that keep their horizontal root motion")
    p.add_argument("--emissive", type=float, default=0.0,
                   help="emission strength of the ember mask derived from the base colour, 0 = none")
    return p.parse_args(argv)


def fcurves(action: bpy.types.Action):
    """All F-curves of an action (Blender 4.4+ layered actions, older flat actions)."""
    if hasattr(action, "layers") and len(action.layers) > 0:
        return [fc for layer in action.layers for strip in layer.strips
                for bag in strip.channelbags for fc in bag.fcurves]
    return list(getattr(action, "fcurves", []))


def import_glb(path: str) -> list:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def remove_objects(objs) -> None:
    for o in objs:
        data = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if data is not None and data.users == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Armature):
                bpy.data.armatures.remove(data)


def strip_root_motion(action: bpy.types.Action) -> None:
    path = 'pose.bones["%s"].location' % HIPS
    for fc in fcurves(action):
        if fc.data_path == path and fc.array_index in HORIZONTAL and len(fc.keyframe_points) > 0:
            first = fc.keyframe_points[0].co[1]
            for k in fc.keyframe_points:
                k.co[1] = first
                k.handle_left[1] = first
                k.handle_right[1] = first


def ember_mask(rgba: np.ndarray) -> np.ndarray:
    """Per-pixel glow weight 0..1 for ember-orange paint: red-orange hue, saturated and bright."""
    r, g, b = rgba[:, 0], rgba[:, 1], rgba[:, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0.0)
    # Hue in degrees for the red-to-orange range (r is the max channel there).
    hue = np.where((mx == r) & (mx > mn), 60.0 * (g - b) / np.maximum(mx - mn, 1e-4), -1.0)
    # Tuned on the Ashbound Knight: keeps visor slits and cracks, leaves bronze trim and the
    # painted crimson cloth unlit.
    w_hue = np.clip(1.0 - np.abs(hue - 25.0) / 18.0, 0.0, 1.0)
    w_sat = np.clip((sat - 0.62) / 0.2, 0.0, 1.0)
    w_val = np.clip((mx - 0.5) / 0.25, 0.0, 1.0)
    return w_hue * w_sat * w_val


def add_emission(strength: float) -> None:
    """Adds an ember emission texture to every material that has a base-colour image."""
    for mat in bpy.data.materials:
        if not mat.use_nodes or mat.users == 0:
            continue
        nodes = mat.node_tree.nodes
        bsdf = next((n for n in nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None or not bsdf.inputs["Base Color"].is_linked:
            continue
        src = bsdf.inputs["Base Color"].links[0].from_node
        if src.type != "TEX_IMAGE" or src.image is None:
            continue
        img = src.image
        w, h = img.size
        px = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        m = ember_mask(px)
        out = np.zeros_like(px)
        out[:, :3] = px[:, :3] * m[:, None]
        out[:, 3] = 1.0
        em = bpy.data.images.new(img.name + "_Emission", w, h)
        em.pixels.foreach_set(out.ravel())
        em.pack()
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = em
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = strength
        print("emission", mat.name, "glow pixels %.2f%%" % (100.0 * float((m > 0.1).mean())))


def main() -> None:
    args = parse()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig_objs = import_glb(args.rig)
    armature = next(o for o in rig_objs if o.type == "ARMATURE")
    remove_objects([o for o in rig_objs if o.type == "MESH" and o.name.startswith("Icosphere")])
    for a in list(bpy.data.actions):  # the rig GLB may carry a bind-pose action
        bpy.data.actions.remove(a)

    for spec in args.clip:
        name, path = spec.split("=", 1)
        known = set(bpy.data.actions)
        objs = import_glb(path)
        actions = [a for a in bpy.data.actions if a not in known]
        if not actions:
            raise SystemExit("no action in %s" % path)
        action = actions[-1]
        action.name = name
        action.use_fake_user = True
        if name not in args.keep_root:
            strip_root_motion(action)
        remove_objects(objs)
        print("clip", name, "frames", tuple(action.frame_range))

    if armature.animation_data is None:
        armature.animation_data_create()
    armature.animation_data.action = None

    # The clip GLBs leave their duplicate materials and images behind; drop them before the
    # texture steps so only the rig's own material is processed and exported.
    bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)

    if args.texture > 0:
        for img in bpy.data.images:
            w, h = img.size
            if max(w, h) > args.texture:
                f = args.texture / max(w, h)
                img.scale(int(w * f), int(h * f))
                img.pack()

    if args.emissive > 0.0:
        add_emission(args.emissive)

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    kwargs = dict(filepath=args.out, export_format="GLB", export_yup=True, export_apply=False,
                  export_animations=True, export_skins=True, use_selection=False)
    try:
        bpy.ops.export_scene.gltf(export_animation_mode="ACTIONS", **kwargs)
    except TypeError:
        bpy.ops.export_scene.gltf(**kwargs)
    print("exported", args.out, os.path.getsize(args.out) // 1024, "KB")


if __name__ == "__main__":
    main()
