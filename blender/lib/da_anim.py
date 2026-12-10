"""Procedural keyframe animation library for the shared humanoid rig.

Poses are dicts  bone -> (flex_x, twist_y, abduct_z) in degrees, written with the same
meaning for left and right (".R" bones are mirrored automatically: y and z negated).
Special key "hips": world-space offset (x, y, z) of the Hips bone in metres.
All animations are in-place (no root motion); gameplay code moves the body.
"""
import math

import bpy
from mathutils import Euler, Vector

FPS = 24


def _q(bone, rot):
    x, y, z = rot
    if bone.endswith(".R"):
        y, z = -y, -z
    return Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ").to_quaternion()


def merge(*poses):
    out = {}
    for p in poses:
        for k, v in p.items():
            if k in out and k != "hips":
                a = out[k]
                out[k] = (a[0] + v[0], a[1] + v[1], a[2] + v[2])
            else:
                out[k] = v
    return out


def mirror(pose):
    out = {}
    for k, v in pose.items():
        if k.endswith(".L"):
            out[k[:-2] + ".R"] = v
        elif k.endswith(".R"):
            out[k[:-2] + ".L"] = v
        elif k == "hips":
            out[k] = (-v[0], v[1], v[2])
        else:
            out[k] = (v[0], -v[1], -v[2])
    return out


def both(bone, x=0.0, y=0.0, z=0.0):
    return {bone + ".L": (x, y, z), bone + ".R": (x, y, z)}


def make_action(arm, name, keys, loop=False):
    """keys: list of (frame, pose). Every bone is keyed at every key frame."""
    if arm.animation_data is None:
        arm.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    pbones = arm.pose.bones
    for pb in pbones:
        pb.rotation_mode = "QUATERNION"
    hips = pbones["Hips"]
    for frame, pose in keys:
        for pb in pbones:
            rot = pose.get(pb.name)
            pb.rotation_quaternion = _q(pb.name, rot) if rot else (1, 0, 0, 0)
            pb.keyframe_insert("rotation_quaternion", frame=frame)
        wx, wy, wz = pose.get("hips", (0.0, 0.0, 0.0))
        hips.location = Vector((wx, wz, -wy))  # Hips local: X=world X, Y=up, Z=front(-Y)
        hips.keyframe_insert("location", frame=frame)
    if loop:
        act.use_cyclic = True
    act.frame_range = (keys[0][0], keys[-1][0])
    act.use_frame_range = True
    # push to an NLA track so the exporter sees every action as its own clip
    tr = arm.animation_data.nla_tracks.new()
    tr.name = name
    strip = tr.strips.new(name, int(keys[0][0]), act)
    strip.name = name
    tr.mute = True
    arm.animation_data.action = None
    return act


# --------------------------------------------------------------------------- base poses
RELAXED = merge(both("UpperArm", 6, 0, -28), both("LowerArm", 18, 0, 0),
                both("Hand", 0, 0, 0))

HOLDS = {
    # style -> idle hold pose (applied on top of nothing; full arms)
    "sword_shield": merge({"UpperArm.R": (25, 0, -22), "LowerArm.R": (55, 0, 0),
                           "Hand.R": (-20, 0, 0),
                           "UpperArm.L": (40, 0, -20), "LowerArm.L": (80, 0, 5)}),
    "bow": merge({"UpperArm.L": (20, 0, -22), "LowerArm.L": (30, 0, 0),
                  "UpperArm.R": (8, 0, -30), "LowerArm.R": (25, 0, 0)}),
    "staff": merge({"UpperArm.R": (22, 0, -25), "LowerArm.R": (70, 0, 0), "Hand.R": (-10, 0, 0),
                    "UpperArm.L": (8, 0, -28), "LowerArm.L": (20, 0, 0)}),
    "focus": merge({"UpperArm.R": (20, 0, -25), "LowerArm.R": (60, 0, 0),
                    "UpperArm.L": (25, 0, -20), "LowerArm.L": (75, 0, 0)}),
    "fists": merge(both("UpperArm", 35, 0, -22), both("LowerArm", 115, 0, 0),
                   both("Hand", 10, 0, 0)),
    "crossbow": merge({"UpperArm.R": (25, 0, -24), "LowerArm.R": (80, 0, 0),
                       "UpperArm.L": (45, 0, -12), "LowerArm.L": (75, 0, 0)}),
    "claws": merge(both("UpperArm", 20, 0, -15), both("LowerArm", 40, 0, 0)),
    "greatsword": merge({"UpperArm.R": (35, 0, -20), "LowerArm.R": (60, 0, 0),
                         "UpperArm.L": (40, 0, -10), "LowerArm.L": (70, 0, 0)}),
}


def idle(hold, hunch=0.0):
    a = merge(hold, {"Spine": (hunch, 0, 0), "Chest": (hunch * 0.5, 0, 0), "Neck": (-hunch, 0, 0)},
              both("UpperLeg", 4, 0, 2), both("LowerLeg", -8, 0, 0), both("Foot", 4, 0, 0))
    b = merge(a, {"Chest": (-2.5, 0, 0), "Neck": (1.5, 0, 0), "hips": (0, 0, -0.008)},
              both("UpperArm", -2, 0, 1.5))
    return [(1, a), (25, b), (49, a)]


def run(hold, lean=10.0, arm_swing=True):
    def phase(sign):
        p = merge(hold, {"Spine": (lean, sign * 6, 0), "Chest": (2, sign * 4, 0),
                         "Neck": (-lean, -sign * 8, 0)})
        p = merge(p, {"UpperLeg.L": (38 * sign, 0, 0), "UpperLeg.R": (-38 * sign, 0, 0),
                      "LowerLeg.L": (-12 if sign > 0 else -75, 0, 0),
                      "LowerLeg.R": (-75 if sign > 0 else -12, 0, 0),
                      "Foot.L": (10 * sign, 0, 0), "Foot.R": (-10 * sign, 0, 0)})
        if arm_swing:
            p = merge(p, {"UpperArm.L": (-30 * sign, 0, 0), "UpperArm.R": (30 * sign, 0, 0),
                          "LowerArm.L": (15, 0, 0), "LowerArm.R": (15, 0, 0)})
        return p

    a, b = phase(1), phase(-1)
    pass_a = merge(hold, {"Spine": (lean, 0, 0), "hips": (0, 0, 0.045),
                          "UpperLeg.L": (-5, 0, 0), "LowerLeg.L": (-20, 0, 0),
                          "UpperLeg.R": (30, 0, 0), "LowerLeg.R": (-95, 0, 0), "Neck": (-lean, 0, 0)})
    pass_b = mirror(pass_a)
    a = merge(a, {"hips": (0, 0, -0.02)})
    b = merge(b, {"hips": (0, 0, -0.02)})
    return [(1, a), (5, pass_b), (9, b), (13, pass_a), (17, a)]


def dodge(hold):
    tuck = merge(both("UpperLeg", 110, 0, 0), both("LowerLeg", -130, 0, 0),
                 both("UpperArm", 60, 0, -10), both("LowerArm", 100, 0, 0),
                 {"Spine": (35, 0, 0), "Chest": (25, 0, 0), "Neck": (20, 0, 0)})
    k = [(1, merge(hold, {"Spine": (15, 0, 0)}, both("UpperLeg", 30, 0, 0), both("LowerLeg", -50, 0, 0),
                   {"hips": (0, -0.05, -0.15)}))]
    for i, ang in enumerate((90, 180, 270)):
        k.append((3 + i * 3, merge(tuck, {"Hips": (ang, 0, 0), "hips": (0, 0, -0.45)})))
    k.append((12, merge(tuck, {"Hips": (355, 0, 0), "hips": (0, 0, -0.35)})))
    k.append((16, merge(hold, {"Spine": (10, 0, 0)}, both("UpperLeg", 25, 0, 0),
                        both("LowerLeg", -40, 0, 0), {"hips": (0, 0, -0.1)})))
    k.append((20, idle(hold)[0][1]))
    return k


def hit(hold):
    flinch = merge(hold, {"Spine": (-14, 8, 0), "Chest": (-8, 0, 0), "Neck": (-15, 0, 0),
                          "hips": (0, 0.04, -0.02)}, both("UpperArm", -10, 0, 10))
    return [(1, idle(hold)[0][1]), (4, flinch), (12, idle(hold)[0][1])]


def death(hold):
    fall1 = merge(hold, {"Spine": (-20, 10, 0), "Neck": (-25, 0, 0), "hips": (0, 0.05, -0.15)},
                  both("UpperLeg", 30, 0, 0), both("LowerLeg", -70, 0, 0))
    down = merge({"Hips": (-85, 0, 0), "hips": (0, 0.0, -0.8), "Neck": (-10, 20, 0),
                  "Spine": (-5, 0, 0)},
                 both("UpperArm", 10, 0, 35), both("LowerArm", 20, 0, 0),
                 both("UpperLeg", 20, 0, 5), both("LowerLeg", -30, 0, 0))
    return [(1, idle(hold)[0][1]), (8, fall1), (20, down), (36, down)]


def attack(style, hold, variant=0):
    rest = idle(hold)[0][1]
    if style in ("sword_shield", "greatsword"):
        if variant == 0:  # diagonal slash
            wind = merge(hold, {"UpperArm.R": (110, 0, 30), "LowerArm.R": (70, 0, 0),
                                "Hand.R": (-30, 0, 0), "Spine": (0, -25, 0), "Chest": (0, -10, 0)})
            strike = merge(hold, {"UpperArm.R": (55, -20, -30), "LowerArm.R": (10, 0, 0),
                                  "Hand.R": (10, 0, 0), "Spine": (12, 25, 0), "Chest": (8, 10, 0),
                                  "hips": (0, -0.04, -0.03)})
        else:  # overhead slam
            wind = merge(hold, both("UpperArm", 160, 0, -10), both("LowerArm", 60, 0, 0),
                         {"Spine": (-15, 0, 0), "hips": (0, 0.02, 0.02)})
            strike = merge(hold, both("UpperArm", 50, 0, -15), both("LowerArm", 5, 0, 0),
                           {"Spine": (35, 0, 0), "Chest": (10, 0, 0), "hips": (0, -0.06, -0.12)},
                           both("UpperLeg", 35, 0, 0), both("LowerLeg", -50, 0, 0))
        return [(1, rest), (7, wind), (11, strike), (16, strike), (24, rest)]
    if style == "bow":
        draw = merge({"UpperArm.L": (85, 0, 15), "LowerArm.L": (5, 0, 0), "Spine": (0, 30, 0),
                      "Neck": (0, -30, 0),
                      "UpperArm.R": (80, 0, 25), "LowerArm.R": (150, 0, 0), "Hand.R": (-10, 0, 0)})
        release = merge(draw, {"UpperArm.R": (75, 0, 40), "LowerArm.R": (100, 0, 0)})
        return [(1, rest), (6, draw), (12, draw), (14, release), (22, rest)]
    if style == "crossbow":
        aim = merge({"UpperArm.R": (75, 0, -10), "LowerArm.R": (60, 0, 0),
                     "UpperArm.L": (90, 0, -20), "LowerArm.L": (30, 0, 0), "Spine": (5, 15, 0),
                     "Neck": (0, -15, 0)})
        recoil = merge(aim, {"UpperArm.R": (-10, 0, 0), "UpperArm.L": (-10, 0, 0),
                             "Spine": (-8, 0, 0), "hips": (0, 0.03, 0)})
        return [(1, rest), (5, aim), (9, aim), (11, recoil), (20, rest)]
    if style in ("staff", "focus"):
        raise_ = merge(hold, {"UpperArm.R": (120, 0, 5), "LowerArm.R": (40, 0, 0),
                              "Spine": (-8, -10, 0)})
        thrust = merge(hold, {"UpperArm.R": (85, 0, 0), "LowerArm.R": (5, 0, 0),
                              "Spine": (12, 10, 0), "hips": (0, -0.03, 0)})
        if variant == 1:  # two-handed cast
            raise_ = merge(both("UpperArm", 150, 0, 10), both("LowerArm", 30, 0, 0),
                           {"Spine": (-12, 0, 0), "Neck": (-15, 0, 0)})
            thrust = merge(both("UpperArm", 80, 0, -5), both("LowerArm", 10, 0, 0),
                           {"Spine": (15, 0, 0), "hips": (0, -0.03, -0.03)})
        return [(1, rest), (8, raise_), (12, thrust), (17, thrust), (26, rest)]
    if style == "fists":
        if variant == 0:  # right straight, left hook
            jab = merge(hold, {"UpperArm.R": (85, 0, -5), "LowerArm.R": (5, 0, 0),
                               "Spine": (5, 30, 0), "hips": (0, -0.05, 0)})
            hook = merge(hold, {"UpperArm.L": (80, -20, 25), "LowerArm.L": (80, 0, 0),
                                "Spine": (5, -30, 0)})
            return [(1, rest), (4, jab), (7, hold), (10, hook), (16, rest)]
        kick = merge(hold, {"UpperLeg.R": (95, 0, 0), "LowerLeg.R": (-5, 0, 0), "Foot.R": (-30, 0, 0),
                            "Spine": (-15, 0, 0), "UpperLeg.L": (5, 0, 0), "LowerLeg.L": (-15, 0, 0)})
        cham = merge(hold, {"UpperLeg.R": (90, 0, 0), "LowerLeg.R": (-110, 0, 0)})
        return [(1, rest), (5, cham), (9, kick), (13, cham), (19, rest)]
    # claws / generic melee swipe
    swipe = merge(hold, {"UpperArm.R": (100, 0, 30), "LowerArm.R": (30, 0, 0), "Spine": (0, -20, 0)})
    hit_ = merge(hold, {"UpperArm.R": (50, -10, -25), "LowerArm.R": (5, 0, 0), "Spine": (15, 25, 0),
                        "hips": (0, -0.05, 0)})
    return [(1, rest), (7, swipe), (11, hit_), (15, hit_), (22, rest)]


def cast(hold):
    rest = idle(hold)[0][1]
    up = merge(both("UpperArm", 100, 0, 30), both("LowerArm", 50, 0, 0),
               {"Spine": (-10, 0, 0), "Neck": (-10, 0, 0)})
    push = merge(both("UpperArm", 80, 0, -5), both("LowerArm", 5, 0, 0),
                 {"Spine": (14, 0, 0), "hips": (0, -0.03, -0.02)})
    return [(1, rest), (8, up), (12, push), (17, push), (25, rest)]


def build_set(arm, style, hunch=0.0, extra_variant=True):
    hold = merge(HOLDS.get(style, RELAXED))
    make_action(arm, "Idle", idle(hold, hunch), loop=True)
    make_action(arm, "Run", run(hold, 10 + hunch, arm_swing=style not in ("fists", "crossbow")),
                loop=True)
    make_action(arm, "Dodge", dodge(hold))
    make_action(arm, "Attack", attack(style, hold, 0))
    if extra_variant:
        make_action(arm, "Attack2", attack(style, hold, 1))
    make_action(arm, "Cast", cast(hold))
    make_action(arm, "Hit", hit(hold))
    make_action(arm, "Death", death(hold))
