"""Procedural humanoid: proportions -> joints -> skin-modifier body, head, armature,
distance-based skin weights. All geometry is created directly in world space
(Blender Z-up, character faces -Y), so no object transforms need applying.

Bone convention (rest pose, A-pose, arms 50 deg down):
  every bone's local X is the flex axis: +X rotation bends the limb/torso forward.
  local Z is the abduction axis (mirrored on .R), local Y is twist.
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Vector

import da_core as dc

BONES = [
    # name, head joint, tail joint, parent
    ("Root", "root", "root_tail", None),
    ("Hips", "pelvis", "spine", "Root"),
    ("Spine", "spine", "chest", "Hips"),
    ("Chest", "chest", "neck", "Spine"),
    ("Neck", "neck", "head", "Chest"),
    ("Head", "head", "head_top", "Neck"),
]
for s in ("L", "R"):
    BONES += [
        (f"Shoulder.{s}", f"clav.{s}", f"shoulder.{s}", "Chest"),
        (f"UpperArm.{s}", f"shoulder.{s}", f"elbow.{s}", f"Shoulder.{s}"),
        (f"LowerArm.{s}", f"elbow.{s}", f"wrist.{s}", f"UpperArm.{s}"),
        (f"Hand.{s}", f"wrist.{s}", f"fingers.{s}", f"LowerArm.{s}"),
        (f"UpperLeg.{s}", f"hip.{s}", f"knee.{s}", "Hips"),
        (f"LowerLeg.{s}", f"knee.{s}", f"ankle.{s}", f"UpperLeg.{s}"),
        (f"Foot.{s}", f"ankle.{s}", f"ball.{s}", f"LowerLeg.{s}"),
        (f"Toe.{s}", f"ball.{s}", f"toe.{s}", f"Foot.{s}"),
    ]

ARM_L = ["Shoulder.L", "UpperArm.L", "LowerArm.L", "Hand.L"]
ARM_R = [b.replace(".L", ".R") for b in ARM_L]
LEG_L = ["UpperLeg.L", "LowerLeg.L", "Foot.L", "Toe.L"]
LEG_R = [b.replace(".L", ".R") for b in LEG_L]
TORSO = ["Hips", "Spine", "Chest", "Neck", "Head"]
SKIN_BONES = TORSO + ARM_L + ARM_R + LEG_L + LEG_R

DEFAULT = dict(height=1.0, shoulder=1.0, hip=1.0, bulk=1.0, limb=1.0, belly=1.0, neck=1.0,
               head=1.0, female=False, arm_angle=50.0, hunch=0.0, arm_len=1.0, leg_len=1.0)


class Humanoid:
    def __init__(self, name: str, **params):
        self.name = name
        self.p = dict(DEFAULT, **params)
        self.parts = []  # (object, allowed bones or None)
        self.J = self._joints()

    # ------------------------------------------------------------------ joints
    def _joints(self):
        p = self.p
        sw, hw, s = p["shoulder"], p["hip"], p["height"]
        ll = p["leg_len"]
        J = {"root": (0, 0, 0), "root_tail": (0, 0.25, 0)}
        leg_off = (ll - 1.0) * 0.42
        J["pelvis"] = (0, 0, 0.96 + leg_off)
        J["spine"] = (0, 0, 1.10 + leg_off)
        J["chest"] = (0, 0.01 - p["hunch"] * 0.04, 1.28 + leg_off)
        J["neck"] = (0, 0.0 - p["hunch"] * 0.12, 1.48 + leg_off - p["hunch"] * 0.04)
        J["head"] = (0, -0.005 - p["hunch"] * 0.17, 1.59 + leg_off - p["hunch"] * 0.06)
        J["head_top"] = (0, -0.01 - p["hunch"] * 0.19, 1.82 + leg_off - p["hunch"] * 0.06)
        a = math.radians(p["arm_angle"])
        al = p["arm_len"]
        for side, sx in (("L", 1), ("R", -1)):
            sh = Vector((0.185 * sw * sx, 0.0 - p["hunch"] * 0.08, 1.445 + leg_off - p["hunch"] * 0.03))
            d = Vector((math.cos(a) * sx, 0.0, -math.sin(a)))
            J[f"clav.{side}"] = (0.035 * sx, sh.y, sh.z)
            J[f"shoulder.{side}"] = tuple(sh)
            el = sh + d * 0.29 * al + Vector((0, 0.01, 0))
            J[f"elbow.{side}"] = tuple(el)
            wr = el + d * 0.26 * al - Vector((0, 0.02, 0))
            J[f"wrist.{side}"] = tuple(wr)
            J[f"hand.{side}"] = tuple(wr + d * 0.08)
            J[f"fingers.{side}"] = tuple(wr + d * 0.17)
            hx = 0.095 * hw * sx
            J[f"hip.{side}"] = (hx, 0.0, 0.93 + leg_off)
            J[f"knee.{side}"] = (hx * 1.05, -0.015, 0.51 + leg_off * 0.5)
            J[f"ankle.{side}"] = (hx * 1.05, 0.03, 0.09)
            J[f"ball.{side}"] = (hx * 1.07, -0.10, 0.03)
            J[f"toe.{side}"] = (hx * 1.08, -0.17, 0.028)
        return {k: Vector(v) * s for k, v in J.items()}

    def j(self, key, offset=(0, 0, 0)) -> Vector:
        return self.J[key] + Vector(offset) * self.p["height"]

    def lerp(self, a, b, t) -> Vector:
        return self.J[a].lerp(self.J[b], t)

    # ------------------------------------------------------------------ body
    def build_body(self, skin_mat, include=("torso", "arms", "legs")):
        p, J = self.p, self.J
        s, b, l, sw, hw = p["height"], p["bulk"], p["limb"], p["shoulder"], p["hip"]
        fem = p["female"]
        verts, radii, edges = [], [], []

        def add(pos, r, parent=None):
            verts.append(Vector(pos))
            radii.append((r[0] * s, r[1] * s) if isinstance(r, tuple) else (r * s, r * s))
            i = len(verts) - 1
            if parent is not None:
                edges.append((parent, i))
            return i

        pel, sp, ch, nk, hd = J["pelvis"], J["spine"], J["chest"], J["neck"], J["head"]
        crotch = add(pel + Vector((0, 0.0, -0.07 * s)), (0.12 * hw * b, 0.095 * b))
        pelvis = add(pel + Vector((0, 0.005 * s, 0.01 * s)),
                     ((0.165 if not fem else 0.18) * hw * b, 0.115 * b), crotch)
        waist = add(sp, ((0.13 if not fem else 0.12) * b * p["belly"], 0.098 * b * p["belly"]), pelvis)
        ribs = add(sp.lerp(ch, 0.6), (0.15 * b * sw, (0.11 if not fem else 0.115) * b), waist)
        chest = add(ch + Vector((0, -0.01 * s, 0.06 * s)),
                    (0.17 * sw * b, (0.12 if not fem else 0.13) * b), ribs)
        upch = add(nk + Vector((0, 0.005 * s, -0.045 * s)), (0.15 * sw * b, 0.1 * b), chest)
        self.torso_profile = [(verts[i].z, radii[i][0], radii[i][1], verts[i].y)
                              for i in (crotch, pelvis, waist, ribs, chest, upch)]
        n0 = add(nk + Vector((0, 0.005 * s, 0.02 * s)), (0.058 * p["neck"], 0.062 * p["neck"]), upch)
        add(hd + Vector((0, 0.0, 0.03 * s)), (0.05 * p["neck"], 0.055 * p["neck"]), n0)
        for sd in ("L", "R"):
            sx = 1 if sd == "L" else -1
            if "arms" in include:
                clav = add(J[f"shoulder.{sd}"] + Vector((-0.06 * sx * s, 0.0, 0.005 * s)),
                           (0.07 * b, 0.065 * b), upch)
                sh = add(J[f"shoulder.{sd}"], 0.062 * l * b, clav)
                mu = add(self.lerp(f"shoulder.{sd}", f"elbow.{sd}", 0.5), 0.054 * l * b, sh)
                el = add(J[f"elbow.{sd}"], 0.041 * l, mu)
                mf = add(self.lerp(f"elbow.{sd}", f"wrist.{sd}", 0.35), 0.046 * l * b, el)
                wr = add(J[f"wrist.{sd}"], 0.03 * l, mf)
                hd_ = add(J[f"hand.{sd}"], (0.045, 0.02), wr)
                add(J[f"fingers.{sd}"], (0.036, 0.015), hd_)
            if "legs" in include:
                hip = add(J[f"hip.{sd}"] + Vector((0, 0, -0.02 * s)), 0.09 * hw * b, crotch)
                th = add(self.lerp(f"hip.{sd}", f"knee.{sd}", 0.45), 0.077 * l * b, hip)
                kn = add(J[f"knee.{sd}"], 0.053 * l, th)
                cf = add(self.lerp(f"knee.{sd}", f"ankle.{sd}", 0.3) + Vector((0, 0.012 * s, 0)),
                         0.058 * l * b, kn)
                an = add(J[f"ankle.{sd}"], 0.036, cf)
                bl = add(J[f"ball.{sd}"], (0.043, 0.026), an)
                add(J[f"toe.{sd}"], (0.035, 0.022), bl)

        me = bpy.data.meshes.new(self.name + "_Body")
        me.from_pydata([tuple(v) for v in verts], edges, [])
        obj = dc.link(bpy.data.objects.new(self.name + "_Body", me))
        mod = obj.modifiers.new("Skin", "SKIN")
        mod.branch_smoothing = 0.6
        mod.use_smooth_shade = True
        for i, r in enumerate(radii):
            sv = me.skin_vertices[0].data[i]
            sv.radius = r
            sv.use_root = (i == 0)
        sub = obj.modifiers.new("Subsurf", "SUBSURF")
        sub.levels = 2
        dc.apply_modifiers(obj)
        for poly in obj.data.polygons:
            poly.use_smooth = True
        obj.data.materials.append(skin_mat)
        dc.box_uv(obj, 3.0)
        self.add(obj, SKIN_BONES)
        return obj

    def build_head(self, skin_mat, eye_mat, brow_mat=None, face="human"):
        p, s = self.p, self.p["height"] * self.p["head"]
        c = self.J["head"] + Vector((0, -0.012, 0.105)) * self.p["height"]
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=18, radius=1.0)
        for v in bm.verts:
            x, y, z = v.co
            if z < -0.15:  # jaw narrows toward the chin
                t = min(1.0, (-z - 0.15) / 0.85)
                x *= 1.0 - 0.38 * t
                if y < 0:
                    y *= 1.0 - 0.15 * t
            if y > 0:  # fuller back of skull
                y *= 1.1
                if z > -0.2:
                    z *= 1.04
            if y < -0.55:  # flatter face plane
                y = -0.55 + (y + 0.55) * 0.55
            if z < -0.75 and y < 0:  # chin
                y -= 0.06
            if 0.05 < z < 0.35 and y < -0.4 and abs(x) > 0.15 and abs(x) < 0.6:  # eye sockets
                y += 0.06
            if 0.3 < z < 0.45 and y < -0.4:  # brow ridge
                y -= 0.04
            v.co = Vector((x * 0.092 * s, y * 0.108 * s, z * 0.122 * s)) + c
        head = dc.mesh_object(self.name + "_Head", bm, skin_mat)
        dc.box_uv(head, 3.0)
        parts = [head]
        # nose
        nose = dc.tube(self.name + "_Nose", [c + Vector((0, -0.085, 0.03)) * 1.0,
                                             c + Vector((0, -0.112 * s, -0.01 * s)),
                                             c + Vector((0, -0.115 * s, -0.022 * s))],
                       [(0.012 * s, 0.01 * s), (0.014 * s, 0.012 * s), (0.008 * s, 0.006 * s)],
                       skin_mat, sides=8)
        parts.append(nose)
        for sx in (1, -1):
            parts.append(dc.sphere(self.name + "_Ear", 0.028 * s,
                                   c + Vector((0.09 * sx * s, 0.005 * s, 0.0)), skin_mat,
                                   scale=(0.35, 0.7, 1.0), segs=10, rings=8))
            parts.append(dc.sphere(self.name + "_Eye", 0.0125 * s,
                                   c + Vector((0.034 * sx * s, -0.087 * s, 0.022 * s)), eye_mat,
                                   segs=10, rings=8))
            if brow_mat is not None:
                parts.append(dc.box(self.name + "_Brow", (0.03 * s, 0.01 * s, 0.006 * s),
                                    c + Vector((0.034 * sx * s, -0.098 * s, 0.045 * s)),
                                    brow_mat, bevel=0.002, rot=(0, -0.15 * sx, 0)))
        # mouth line
        parts.append(dc.box(self.name + "_Lips", (0.035 * s, 0.008 * s, 0.006 * s),
                            c + Vector((0, -0.1 * s, -0.05 * s)), eye_mat, bevel=0.002))
        for o in parts:
            self.add(o, ["Head"])
        return head

    def torso_r(self, z):
        """(rx, ry, y_center) of the torso skin hull at height z."""
        prof = self.torso_profile
        if z <= prof[0][0]:
            return prof[0][1:]
        for a, b in zip(prof, prof[1:]):
            if a[0] <= z <= b[0]:
                t = (z - a[0]) / max(b[0] - a[0], 1e-6)
                return tuple(a[k] + (b[k] - a[k]) * t for k in (1, 2, 3))
        return prof[-1][1:]

    def posed_matrices(self, pose):
        """World matrices of all bones for a pose (see da_anim), then reset to rest."""
        import da_anim
        arm = self.armature
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
            rot = pose.get(pb.name)
            pb.rotation_quaternion = da_anim._q(pb.name, rot) if rot else (1, 0, 0, 0)
        bpy.context.view_layer.update()
        out = {pb.name: pb.matrix.copy() for pb in arm.pose.bones}
        for pb in arm.pose.bones:
            pb.rotation_quaternion = (1, 0, 0, 0)
        bpy.context.view_layer.update()
        return out

    def attach(self, obj, bone, pose, grip_offset=(0.0, 0.075, 0.0), forward=(0, -1, 0),
               up=(0, 0, 1)):
        """Place an object modelled in a canonical frame (grip at origin, main axis +Z,
        'front' axis -Y) so that, while `pose` is held, its +Z points along `up` and its
        -Y along `forward`, gripped at the bone. Result is stored in rest pose and rigidly
        weighted to `bone`."""
        from mathutils import Matrix
        posed = self.posed_matrices(pose)[bone]
        rest = self.armature.data.bones[bone].matrix_local
        grip = posed @ Vector(grip_offset)
        z = Vector(up).normalized()
        y = -Vector(forward)
        y = (y - z * y.dot(z)).normalized()
        x = y.cross(z)
        orient = Matrix((x, y, z)).transposed().to_4x4()
        world_posed = Matrix.Translation(grip) @ orient
        to_rest = rest @ posed.inverted()
        obj.data.transform(to_rest @ world_posed)
        obj.data.update()
        self.add(obj, bone)
        return obj

    def head_center(self) -> Vector:
        return self.J["head"] + Vector((0, -0.012, 0.105)) * self.p["height"]

    # ------------------------------------------------------------------ parts
    def add(self, obj, bones=None):
        """Register a part. bones: list of bone names it may be weighted to, a single
        name (rigid) or None (all skin bones)."""
        if isinstance(bones, str):
            bones = [bones]
        self.parts.append((obj, bones or SKIN_BONES))
        return obj

    # ------------------------------------------------------------------ rig
    def build_armature(self):
        arm_data = bpy.data.armatures.new(self.name + "_Rig")
        arm = dc.link(bpy.data.objects.new(self.name + "_Rig", arm_data))
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        eb = arm_data.edit_bones
        for name, h, t, parent in BONES:
            bone = eb.new(name)
            bone.head = self.J[h]
            bone.tail = self.J[t]
            if parent:
                bone.parent = eb[parent]
                bone.use_connect = False
            d = (bone.tail - bone.head).normalized()
            if name.startswith(("Foot", "Toe")) or name == "Root":
                bone.align_roll(Vector((0, 0, 1)))
            else:
                bone.align_roll(Vector((0, -1, 0)) if abs(d.y) < 0.9 else Vector((0, 0, 1)))
        bpy.ops.object.mode_set(mode="OBJECT")
        self.armature = arm
        return arm

    def _segments(self):
        seg = {}
        for name, h, t, _ in BONES:
            seg[name] = (np.array(self.J[h]), np.array(self.J[t]))
        return seg

    def finalize(self, sigma: float = 0.028):
        """Weight every registered part, join into one skinned mesh, bind to armature."""
        arm = self.armature if hasattr(self, "armature") else self.build_armature()
        seg = self._segments()
        for obj, bones in self.parts:
            me = obj.data
            co = np.array([v.co[:] for v in me.vertices])
            dists = []
            for bn in bones:
                a, b = seg[bn]
                ab = b - a
                t = np.clip(((co - a) @ ab) / max(ab @ ab, 1e-9), 0.0, 1.0)
                proj = a + t[:, None] * ab
                dists.append(np.linalg.norm(co - proj, axis=1))
            D = np.stack(dists, 1)
            dmin = D.min(1, keepdims=True)
            W = np.exp(-(D - dmin) / sigma)
            W[W < 0.02] = 0.0
            W /= W.sum(1, keepdims=True)
            for bi, bn in enumerate(bones):
                idx = np.nonzero(W[:, bi])[0]
                if len(idx) == 0:
                    continue
                vg = obj.vertex_groups.get(bn) or obj.vertex_groups.new(name=bn)
                for i in idx:
                    vg.add([int(i)], float(W[i, bi]), "REPLACE")
        mesh = dc.join([o for o, _ in self.parts], self.name + "_Mesh")
        mesh.parent = arm
        mod = mesh.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        self.mesh = mesh
        return arm, mesh


def quat(rx=0.0, ry=0.0, rz=0.0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_quaternion()
