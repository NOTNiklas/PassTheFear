"""Enemy models -> assets/enemies/ENM_*.glb and assets/enemies/BOS_HollowKing.glb.
Same rig and animation set as the player classes (shared humanoid skeleton)."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402,F401
from mathutils import Vector  # noqa: E402

import da_anim as an  # noqa: E402
import da_core as dc  # noqa: E402
import da_outfit as of  # noqa: E402
from da_humanoid import Humanoid  # noqa: E402

M = dc.material


def hold_pose(style):
    return an.idle(an.merge(an.HOLDS[style]))[0][1]


def bone_limb(h, name, a, b, r, mat, bone):
    pa, pb = h.J[a], h.J[b]
    d = pb - pa
    o = dc.tube(name, [pa + d * 0.04, pa + d * 0.5, pb - d * 0.04], [r * 1.0, r * 0.7, r * 1.0], mat,
                sides=8)
    h.add(o, bone)
    for p in (pa + d * 0.05, pb - d * 0.05):
        h.add(dc.sphere(name + "_Knob", r * 1.35, p, mat, segs=8, rings=6), bone)


def skeleton():
    h = Humanoid("Skeleton", height=0.98, shoulder=0.95, bulk=0.8)
    bone = M("Bone", (0.72, 0.66, 0.52), "bone", roughness=0.65, seed=71)
    dark = M("BoneDark", (0.3, 0.26, 0.2), "bone", roughness=0.8, seed=72)
    glow = M("SoulGlow", (0.3, 0.9, 1.0), "plain", emission=(0.3, 0.9, 1.0), emission_strength=6.0,
             textured=False)
    rust = M("Rust", (0.35, 0.18, 0.1), "metal", metallic=0.6, roughness=0.75, seed=73)
    cloth = M("Rag", (0.18, 0.15, 0.12), "cloth", roughness=0.95, seed=74)
    s = h.p["height"]
    body = h.build_body(bone, include=())  # only to measure the torso profile
    h.parts.pop()
    import bpy
    bpy.data.objects.remove(body)
    # skull
    sk = of.skull("Skull", bone, glow, 0.1 * s)
    sk.data.transform(dc.Matrix.Translation(h.head_center() + Vector((0, 0.0, 0.01 * s))))
    h.add(sk, "Head")
    # spine column + ribs
    for i in range(12):
        t = i / 11
        p = h.J["pelvis"].lerp(h.J["head"], t) + Vector((0, 0.03 * s * math.sin(t * 3), 0))
        b = "Hips" if t < 0.15 else "Spine" if t < 0.45 else "Chest" if t < 0.85 else "Neck"
        h.add(dc.sphere("Vert", 0.022 * s, p, bone, scale=(1.3, 1, 0.7), segs=8, rings=5), b)
    for i in range(6):
        z = (1.18 + 0.045 * i) * s
        w = (0.1 + 0.035 * math.sin((i + 1) / 7 * math.pi)) * s
        pts = []
        for k in range(9):
            a = math.pi * (0.1 + 0.8 * k / 8)
            pts.append(Vector((math.cos(a) * w * 1.0, 0.03 * s - math.sin(a) * w * 0.85, z - 0.03 * s * math.sin(a))))
        r = dc.tube("Rib", pts, [0.008 * s] * len(pts), bone, sides=5)
        h.add(r, ["Spine", "Chest"])
    h.add(dc.box("Sternum", (0.03 * s, 0.02 * s, 0.2 * s), (0, -0.075 * s, 1.3 * s), bone, bevel=0.006),
          "Chest")
    h.add(dc.sphere("Pelvis", 0.12 * s, h.J["pelvis"] + Vector((0, 0, -0.03 * s)), bone,
                    scale=(1.2, 0.6, 0.55), segs=12, rings=6), "Hips")
    for sd in ("L", "R"):
        bone_limb(h, f"Clav{sd}", f"clav.{sd}", f"shoulder.{sd}", 0.014 * s, bone, f"Shoulder.{sd}")
        bone_limb(h, f"Hum{sd}", f"shoulder.{sd}", f"elbow.{sd}", 0.018 * s, bone, f"UpperArm.{sd}")
        bone_limb(h, f"Rad{sd}", f"elbow.{sd}", f"wrist.{sd}", 0.015 * s, bone, f"LowerArm.{sd}")
        bone_limb(h, f"Hand{sd}", f"wrist.{sd}", f"fingers.{sd}", 0.012 * s, dark, f"Hand.{sd}")
        bone_limb(h, f"Fem{sd}", f"hip.{sd}", f"knee.{sd}", 0.022 * s, bone, f"UpperLeg.{sd}")
        bone_limb(h, f"Tib{sd}", f"knee.{sd}", f"ankle.{sd}", 0.019 * s, bone, f"LowerLeg.{sd}")
        bone_limb(h, f"Foot{sd}", f"ankle.{sd}", f"toe.{sd}", 0.016 * s, bone, [f"Foot.{sd}", f"Toe.{sd}"])
    of.skirt(h, "Rags", 1.0, 0.62, cloth, top_scale=0.9, bottom_flare=1.3, slits=6)
    of.belt(h, "RagBelt", 1.0, cloth, scale=0.95)
    of.helmet(h, rust, rust, "nasal")
    h.build_armature()
    h.attach(of.sword("RustSword", rust, rust, cloth, length=0.75), "Hand.R", hold_pose("claws"),
             forward=(0, -1, 0), up=(0, -0.6, 1))
    return h, "claws", 2.0


def ghoul():
    h = Humanoid("Ghoul", height=0.95, shoulder=1.0, bulk=0.82, limb=0.85, hunch=0.65, arm_len=1.22,
                 neck=0.9)
    skin_ = M("GhoulSkin", (0.33, 0.36, 0.3), "skin", roughness=0.6, seed=81)
    glow = M("GhoulEye", (1.0, 0.6, 0.1), "plain", emission=(1.0, 0.5, 0.05), emission_strength=5.0,
             textured=False)
    rag = M("Loincloth", (0.2, 0.14, 0.1), "cloth", roughness=0.95, seed=82)
    claw = M("Claw", (0.15, 0.12, 0.1), "bone", roughness=0.4, seed=83)
    h.build_body(skin_)
    h.build_head(skin_, glow, None)
    of.skirt(h, "Loin", 1.0, 0.7, rag, top_scale=1.08, bottom_flare=1.2, slits=3)
    s = h.p["height"]
    for sd in ("L", "R"):  # claws
        wr, fi = h.J[f"wrist.{sd}"], h.J[f"fingers.{sd}"]
        d = (fi - wr).normalized()
        for k in range(3):
            base = fi + Vector((0, (k - 1) * 0.018 * s, 0))
            h.add(dc.tube("Claw", [base, base + d * 0.06 * s + Vector((0, -0.02 * s, -0.02 * s))],
                          [0.008 * s, 0.001], claw, sides=5), f"Hand.{sd}")
    for i in range(5):  # spine ridge
        z = (1.2 + 0.07 * i) * s
        rx, ry, yc = h.torso_r(z)
        h.add(dc.cone("Spike", 0.02 * s, 0.0, 0.06 * s, (0, yc + ry + 0.01 * s, z), claw, segs=5,
                      rot=(math.radians(-80), 0, 0)), ["Spine", "Chest"])
    h.build_armature()
    return h, "claws", 6.0


def cultist():
    h = Humanoid("Cultist", height=1.0, shoulder=0.95, bulk=0.92)
    skin_ = M("CultSkin", (0.5, 0.4, 0.36), "skin", seed=91)
    robe = M("CultRobe", (0.26, 0.04, 0.04), "cloth", roughness=0.9, seed=92)
    black = M("CultBlack", (0.04, 0.03, 0.03), "cloth", roughness=0.9, seed=93)
    bone = M("Bone", (0.72, 0.66, 0.52), "bone", seed=94)
    fire = M("FireGem", (1.0, 0.4, 0.1), "plain", emission=(1.0, 0.35, 0.05), emission_strength=5.0,
             textured=False)
    wood = M("DarkWood", (0.12, 0.08, 0.05), "wood", seed=95)
    h.build_body(skin_)
    h.build_head(skin_, M("EyeGlow", (1, 0.3, 0.1), "plain", emission=(1, 0.3, 0.05),
                          emission_strength=4, textured=False), None)
    of.torso_shell(h, "Robe", 0.9, 1.5, robe, scale=1.08)
    of.skirt(h, "RobeSkirt", 1.02, 0.04, robe, top_scale=1.12, bottom_flare=1.8, slits=2)
    of.belt(h, "Rope", 1.05, black, width=0.03)
    for sd in ("L", "R"):
        of.limb_wrap(h, f"Sleeve_{sd}", f"shoulder.{sd}", f"wrist.{sd}", 0.07, 0.085, robe,
                     [f"UpperArm.{sd}", f"LowerArm.{sd}"], t0=-0.03, t1=0.9, steps=5)
    of.hood_up(h, "Hood", robe, 1.05)
    # bone mask over the face
    c = h.head_center()
    mask = dc.sphere("Mask", 0.085, c + Vector((0, -0.045, 0.0)), bone, scale=(1.0, 0.6, 1.15),
                     segs=14, rings=8)
    h.add(mask, "Head")
    of.beads(h, bone, 12)
    h.build_armature()
    h.attach(of.staff("CultStaff", wood, black, fire, length=1.6), "Hand.R", hold_pose("staff"),
             forward=(0, -1, 0), up=(0, -0.1, 1))
    return h, "staff", 3.0


def hollow_king():
    h = Humanoid("HollowKing", height=1.6, shoulder=1.2, bulk=1.25, limb=1.15, hunch=0.15)
    ash = M("AshSkin", (0.16, 0.15, 0.15), "stone", roughness=0.8, seed=101)
    steel = M("KingSteel", (0.22, 0.21, 0.2), "metal", metallic=0.9, roughness=0.55, seed=102)
    gold = M("TarnishedGold", (0.5, 0.36, 0.12), "metal", metallic=0.9, roughness=0.45, seed=103)
    cape = M("RoyalRag", (0.18, 0.03, 0.06), "cloth", roughness=0.95, seed=104)
    soul = M("KingSoul", (0.5, 0.9, 1.0), "plain", emission=(0.4, 0.85, 1.0), emission_strength=8.0,
             textured=False)
    h.build_body(ash)
    h.build_head(ash, soul, None)
    of.torso_shell(h, "Breastplate", 1.0, 1.48, steel, scale=1.16)
    of.torso_shell(h, "Gorget", 1.42, 1.52, gold, scale=1.2, steps=2)
    of.skirt(h, "Tassets", 1.0, 0.5, steel, top_scale=1.2, bottom_flare=1.45, slits=5)
    of.pauldrons(h, steel, 1.3, 3, gold)
    of.gloves(h, steel, cuff=0.6, r=0.055)
    of.greaves(h, steel, gold)
    of.boots(h, steel, top=0.3)
    of.belt(h, "Belt", 1.02, gold, buckle_mat=gold)
    of.cloak(h, "Cape", cape, z_top=1.47, z_bottom=0.1, width=1.1)
    of.royal_crown(h, gold, soul)
    s = h.p["height"]
    for i in range(3):  # soul cracks glowing through the armour
        z = (1.15 + 0.1 * i) * s
        rx, ry, yc = h.torso_r(z)
        h.add(dc.box("Crack", (0.12 * s, 0.01 * s, 0.012 * s), (0.02 * s * i, yc - ry * 1.17, z), soul,
                     rot=(0, 0.4 - 0.3 * i, 0)), ["Spine", "Chest"])
    h.build_armature()
    blade = of.greatsword("KingBlade", steel, gold, cape)
    blade.data.transform(dc.Matrix.Scale(1.55, 4))
    h.attach(blade, "Hand.R", hold_pose("greatsword"),
             forward=(0, -1, 0), up=(0, -0.3, 1))
    return h, "greatsword", 4.0


ENEMIES = {"Skeleton": ("ENM_Skeleton", skeleton), "Ghoul": ("ENM_Ghoul", ghoul),
           "Cultist": ("ENM_Cultist", cultist), "HollowKing": ("BOS_HollowKing", hollow_king)}

if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if a in ENEMIES] or list(ENEMIES)
    for n in names:
        file, fn = ENEMIES[n]
        dc.reset_scene()
        h, style, hunch = fn()
        arm, _ = h.finalize()
        an.build_set(arm, style, hunch)
        dc.export_glb(os.path.join(ROOT, "assets", "enemies", f"{file}.glb"))
