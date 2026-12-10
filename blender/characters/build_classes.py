"""Builds the six playable class models -> assets/characters/CHR_<Class>.glb

Run:  <venv-with-bpy>/bin/python blender/characters/build_classes.py [ClassName ...]
Each model: one skinned mesh (multiple PBR materials), shared humanoid rig, animations
Idle, Run, Dodge, Attack, Attack2, Cast, Hit, Death (in-place).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "lib"))

import bpy  # noqa: E402

import da_anim as an  # noqa: E402
import da_core as dc  # noqa: E402
import da_outfit as of  # noqa: E402
from da_humanoid import Humanoid  # noqa: E402

M = dc.material


def skin(tone=(0.62, 0.43, 0.33)):
    return M("Skin", tone, "skin", roughness=0.55, seed=3)


def eyes():
    return M("EyeDark", (0.03, 0.025, 0.02), "plain", roughness=0.2, textured=False)


def finish(h, style, hunch=0.0, out_name=None):
    h.build_armature()
    return style, hunch


def weapon_pose(style):
    return an.idle(an.merge(an.HOLDS[style]))[0][1]


# ------------------------------------------------------------------------- classes
def warrior():
    h = Humanoid("Warrior", height=1.03, shoulder=1.12, bulk=1.12, limb=1.08, hip=1.05)
    sk = skin((0.6, 0.42, 0.32))
    steel = M("Steel", (0.56, 0.57, 0.6), "metal", metallic=0.9, roughness=0.38, seed=11)
    dark = M("DarkSteel", (0.2, 0.2, 0.22), "metal", metallic=0.85, roughness=0.5, seed=12)
    brass = M("Brass", (0.62, 0.45, 0.2), "metal", metallic=0.9, roughness=0.35, seed=13)
    red = M("Tabard", (0.42, 0.05, 0.05), "cloth", roughness=0.85, seed=14)
    leather = M("Leather", (0.25, 0.15, 0.08), "leather", roughness=0.7, seed=15)
    mail = M("Chainmail", (0.35, 0.35, 0.37), "cloth", metallic=0.8, roughness=0.5, seed=16)
    hair = M("HairBrown", (0.14, 0.08, 0.04), "fur", roughness=0.8, seed=17)
    h.build_body(sk)
    h.build_head(sk, eyes(), hair)
    of.torso_shell(h, "Gambeson", 0.9, 1.5, mail, scale=1.06)
    of.torso_shell(h, "Breastplate", 1.08, 1.47, steel, scale=1.17, steps=8)
    of.torso_shell(h, "Faulds", 0.95, 1.1, dark, scale=1.2, steps=3)
    of.skirt(h, "MailSkirt", 0.98, 0.64, mail, top_scale=1.14, bottom_flare=1.3, slits=0)
    of.skirt(h, "TabardCloth", 1.0, 0.5, red, top_scale=1.24, bottom_flare=1.5, slits=2)
    of.belt(h, "Belt", 1.02, leather, buckle_mat=brass)
    of.pauldrons(h, steel, size=1.15, layers=3, trim_mat=brass)
    of.gloves(h, dark, cuff=0.5, r=0.052)
    of.greaves(h, steel, brass)
    of.boots(h, leather, top=0.35)
    of.beard(h, hair, 0.5)
    of.helmet(h, steel, brass, "nasal")
    h.build_armature()
    hold = weapon_pose("sword_shield")
    h.attach(of.sword("Sword", steel, brass, leather), "Hand.R", hold,
             forward=(0, -1, -0.2), up=(0, -0.55, 1))
    h.attach(of.shield("Shield", M("ShieldWood", (0.3, 0.17, 0.08), "wood", seed=18), dark),
             "LowerArm.L", hold, grip_offset=(0.0, 0.17, -0.07), forward=(0, -1, 0), up=(0, 0, 1))
    return h, "sword_shield", 0.0


def ranger():
    h = Humanoid("Ranger", height=0.98, shoulder=0.93, bulk=0.92, limb=0.92, hip=1.08, female=True)
    sk = skin((0.68, 0.5, 0.4))
    leather = M("Leather", (0.3, 0.18, 0.09), "leather", roughness=0.65, seed=21)
    dleather = M("DarkLeather", (0.13, 0.08, 0.05), "leather", roughness=0.7, seed=22)
    green = M("CloakGreen", (0.07, 0.13, 0.07), "cloth", roughness=0.9, seed=23)
    shirt = M("Linen", (0.42, 0.38, 0.3), "cloth", roughness=0.9, seed=24)
    hair = M("HairAuburn", (0.3, 0.09, 0.04), "fur", roughness=0.75, seed=25)
    wood = M("BowWood", (0.33, 0.2, 0.1), "wood", roughness=0.6, seed=26)
    string = M("String", (0.75, 0.7, 0.6), "plain", textured=False)
    h.build_body(sk)
    h.build_head(sk, eyes(), hair)
    of.torso_shell(h, "Shirt", 0.92, 1.5, shirt, scale=1.05)
    of.torso_shell(h, "Jerkin", 1.0, 1.44, leather, scale=1.13)
    of.pants(h, dleather, flare=0.3, to=0.8)
    of.skirt(h, "Tasset", 1.0, 0.78, leather, top_scale=1.2, bottom_flare=1.5, slits=4)
    of.belt(h, "Belt", 1.03, dleather, buckle_mat=M("Iron", (0.4, 0.4, 0.42), "metal", metallic=0.9,
                                                     roughness=0.45, seed=27))
    of.bracers(h, dleather, 0.052)
    of.boots(h, dleather, top=0.55, cuff_mat=leather)
    of.cloak(h, "Cloak", green, z_top=1.47, z_bottom=0.42, hood=True)
    of.hair_cap(h, hair, coverage=0.15)
    of.ponytail(h, hair)
    of.quiver(h, dleather, wood, M("Fletch", (0.5, 0.1, 0.05), "plain", textured=False))
    h.build_armature()
    draw = an.attack("bow", an.HOLDS["bow"])[1][1]
    h.attach(of.bow("Bow", wood, string, dleather), "Hand.L", draw, grip_offset=(0, 0.06, 0),
             forward=(0, -1, 0), up=(0, 0, 1))
    return h, "bow", 0.0


def sorcerer():
    h = Humanoid("Sorcerer", height=1.0, shoulder=0.98, bulk=0.95, limb=0.92, hunch=0.1)
    sk = skin((0.66, 0.5, 0.42))
    robe = M("RobeBlue", (0.05, 0.08, 0.22), "cloth", roughness=0.85, seed=31)
    trim = M("GoldTrim", (0.65, 0.5, 0.18), "metal", metallic=0.85, roughness=0.35, seed=32)
    mantle = M("Mantle", (0.12, 0.05, 0.16), "cloth", roughness=0.9, seed=33)
    white = M("HairWhite", (0.78, 0.78, 0.76), "fur", roughness=0.8, seed=34)
    wood = M("StaffWood", (0.2, 0.12, 0.07), "wood", roughness=0.6, seed=35)
    gem = M("FrostGem", (0.3, 0.75, 1.0), "plain", roughness=0.1, emission=(0.25, 0.7, 1.0),
            emission_strength=4.0, textured=False)
    leather = M("Leather", (0.22, 0.13, 0.07), "leather", seed=36)
    h.build_body(sk)
    h.build_head(sk, eyes(), white)
    of.torso_shell(h, "Robe", 0.9, 1.5, robe, scale=1.08)
    of.skirt(h, "RobeSkirt", 1.02, 0.04, robe, top_scale=1.12, bottom_flare=1.9)
    of.skirt(h, "RobeHem", 0.2, 0.03, trim, top_scale=1.82, bottom_flare=1.92, rows=1)
    of.torso_shell(h, "Mantle", 1.3, 1.5, mantle, scale=1.28, steps=4, flare=0.25,
                   bones=("Chest", "Shoulder.L", "Shoulder.R"))
    of.belt(h, "Sash", 1.08, trim, width=0.06)
    of.belt(h, "Pouches", 1.02, leather, width=0.04, scale=1.25)
    for sd in ("L", "R"):
        of.limb_wrap(h, f"Sleeve_{sd}", f"shoulder.{sd}", f"elbow.{sd}", 0.075, 0.08, robe,
                     [f"UpperArm.{sd}"], t0=-0.05, t1=1.0, steps=3)
        of.limb_wrap(h, f"SleeveBell_{sd}", f"elbow.{sd}", f"wrist.{sd}", 0.08, 0.11, robe,
                     [f"LowerArm.{sd}"], t0=0.0, t1=0.85, steps=4)
    of.beard(h, white, 2.2)
    of.hair_cap(h, white, coverage=0.3, back_len=0.4)
    of.cloak(h, "Cape", mantle, z_top=1.47, z_bottom=0.15, width=0.95)
    h.build_armature()
    h.attach(of.staff("Staff", wood, trim, gem), "Hand.R", weapon_pose("staff"),
             forward=(0, -1, 0), up=(0, -0.1, 1))
    return h, "staff", 4.0


def witch():
    h = Humanoid("Witch", height=0.97, shoulder=0.9, bulk=0.88, limb=0.88, hip=1.08, female=True)
    sk = skin((0.72, 0.62, 0.58))
    dress = M("DressBlack", (0.06, 0.04, 0.07), "cloth", roughness=0.9, seed=41)
    violet = M("Violet", (0.22, 0.05, 0.25), "cloth", roughness=0.8, seed=42)
    corset = M("Corset", (0.18, 0.08, 0.06), "leather", roughness=0.6, seed=43)
    bone = M("Bone", (0.78, 0.72, 0.6), "bone", roughness=0.6, seed=44)
    hair = M("HairBlack", (0.03, 0.025, 0.03), "fur", roughness=0.6, seed=45)
    chaos = M("ChaosGlow", (0.3, 0.9, 0.3), "plain", roughness=0.2, emission=(0.35, 1.0, 0.3),
              emission_strength=4.0, textured=False)
    h.build_body(sk)
    h.build_head(sk, eyes(), hair)
    of.torso_shell(h, "Bodice", 0.9, 1.48, dress, scale=1.06)
    of.torso_shell(h, "Corset", 1.02, 1.3, corset, scale=1.12, steps=5)
    of.skirt(h, "Skirt", 1.02, 0.03, dress, top_scale=1.12, bottom_flare=2.1, slits=3)
    of.skirt(h, "OverSkirt", 1.04, 0.3, violet, top_scale=1.2, bottom_flare=2.0, slits=5)
    for sd in ("L", "R"):
        of.limb_wrap(h, f"Sleeve_{sd}", f"shoulder.{sd}", f"wrist.{sd}", 0.062, 0.09, dress,
                     [f"UpperArm.{sd}", f"LowerArm.{sd}"], t0=-0.03, t1=0.95, steps=6)
    of.hair_cap(h, hair, coverage=0.55, back_len=0.6, scale=1.08)
    of.bone_crown(h, bone, bone, 9)
    of.cloak(h, "Shawl", violet, z_top=1.47, z_bottom=1.05, width=1.1)
    of.beads(h, bone, 14)
    h.build_armature()
    hold = weapon_pose("focus")
    h.attach(of.wand("Wand", bone, chaos), "Hand.R", hold, forward=(0, -1, 0), up=(0, -1, 0.6))
    h.attach(of.skull("FocusSkull", bone, chaos, 0.06), "Hand.L", hold,
             grip_offset=(0, 0.09, -0.05), forward=(0, -1, 0), up=(0, 0, 1))
    return h, "focus", 2.0


def monk():
    h = Humanoid("Monk", height=1.0, shoulder=1.05, bulk=1.0, limb=1.02)
    sk = skin((0.55, 0.38, 0.26))
    sash = M("SashOchre", (0.55, 0.3, 0.06), "cloth", roughness=0.85, seed=51)
    pants = M("PantsGrey", (0.2, 0.22, 0.25), "cloth", roughness=0.9, seed=52)
    wrapm = M("Wraps", (0.7, 0.65, 0.55), "cloth", roughness=0.9, seed=53)
    wood = M("BeadWood", (0.25, 0.12, 0.06), "wood", roughness=0.5, seed=54)
    brow = M("BrowDark", (0.06, 0.04, 0.03), "fur", seed=55)
    h.build_body(sk)
    h.build_head(sk, eyes(), brow)
    of.pants(h, pants, flare=1.6, to=0.88)
    of.belt(h, "Sash", 1.0, sash, width=0.09, scale=1.2)
    of.skirt(h, "SashTail", 1.0, 0.6, sash, top_scale=1.22, bottom_flare=1.35, slits=6)
    # one-shoulder wrap
    of.torso_shell(h, "Vest", 1.12, 1.45, sash, scale=1.06, steps=5, front_only=True)
    of.wraps(h, wrapm, "arm")
    of.wraps(h, wrapm, "leg")
    for sd in ("L", "R"):  # wrapped feet
        a, b, t = h.J[f"ankle.{sd}"], h.J[f"ball.{sd}"], h.J[f"toe.{sd}"]
        o = dc.tube(f"FootWrap_{sd}", [a, b, t], [0.045, 0.047, 0.036], wrapm, sides=10)
        h.add(o, [f"Foot.{sd}", f"Toe.{sd}"])
    of.beads(h, wood, 20)
    h.build_armature()
    return h, "fists", 0.0


def mercenary():
    h = Humanoid("Mercenary", height=1.01, shoulder=1.04, bulk=1.02, limb=1.0)
    sk = skin((0.6, 0.45, 0.35))
    coat = M("CoatLeather", (0.16, 0.1, 0.07), "leather", roughness=0.6, seed=61)
    shirt = M("ShirtRed", (0.3, 0.07, 0.05), "cloth", roughness=0.85, seed=62)
    trousers = M("Trousers", (0.15, 0.14, 0.12), "cloth", roughness=0.9, seed=63)
    iron = M("Iron", (0.38, 0.38, 0.4), "metal", metallic=0.9, roughness=0.45, seed=64)
    brass = M("Brass", (0.6, 0.44, 0.2), "metal", metallic=0.9, roughness=0.35, seed=65)
    scarf = M("Scarf", (0.25, 0.22, 0.18), "cloth", roughness=0.9, seed=66)
    hair = M("HairDark", (0.08, 0.06, 0.05), "fur", seed=67)
    wood = M("CrossbowWood", (0.28, 0.16, 0.08), "wood", roughness=0.55, seed=68)
    h.build_body(sk)
    h.build_head(sk, eyes(), hair)
    of.torso_shell(h, "Shirt", 0.9, 1.5, shirt, scale=1.05)
    of.pants(h, trousers, flare=0.6, to=0.75)
    of.torso_shell(h, "Coat", 0.95, 1.49, coat, scale=1.14, steps=8)
    of.skirt(h, "CoatTails", 1.0, 0.3, coat, top_scale=1.18, bottom_flare=1.55, slits=2,
             back_extra=0.04)
    for sd in ("L", "R"):
        of.limb_wrap(h, f"CoatSleeve_{sd}", f"shoulder.{sd}", f"wrist.{sd}", 0.07, 0.058, coat,
                     [f"UpperArm.{sd}", f"LowerArm.{sd}"], t0=-0.03, t1=0.9, steps=6)
    of.belt(h, "Belt", 1.02, coat, buckle_mat=brass)
    of.belt_strap(h, coat)
    s = h.p["height"]
    for i in range(4):  # grenades on the bandolier
        z = (1.18 + 0.07 * i) * s
        rx, ry, yc = h.torso_r(z)
        x = (0.1 - 0.06 * i) * s
        h.add(dc.sphere("Grenade", 0.028 * s, (x, yc - ry * 1.25 - 0.02 * s, z), iron, segs=10,
                        rings=6), ["Chest", "Spine"])
    of.boots(h, coat, top=0.5, cuff_mat=brass)
    of.gloves(h, coat, cuff=0.3)
    of.wide_hat(h, coat, brass)
    of.hair_cap(h, hair, coverage=0.3)
    # scarf mask over the lower face
    c = h.head_center()
    mask = dc.sphere("ScarfMask", 0.085 * s, c + dc.Vector((0, -0.02, -0.065)) * s, scarf,
                     scale=(1.12, 1.25, 0.6), segs=16, rings=8)
    h.add(mask, ["Head", "Neck"])
    h.build_armature()
    h.attach(of.crossbow("Crossbow", wood, iron, M("String", (0.7, 0.65, 0.55), "plain",
                                                   textured=False)), "Hand.R",
             an.attack("crossbow", an.HOLDS["crossbow"])[1][1], forward=(0, 0, 1), up=(0, -1, 0))
    return h, "crossbow", 0.0


CLASSES = {"Warrior": warrior, "Ranger": ranger, "Sorcerer": sorcerer, "Witch": witch,
           "Monk": monk, "Mercenary": mercenary}


def build(name):
    dc.reset_scene()
    h, style, hunch = CLASSES[name]()
    arm, mesh = h.finalize()
    an.build_set(arm, style, hunch)
    out = os.path.join(ROOT, "assets", "characters", f"CHR_{name}.glb")
    dc.export_glb(out)
    src = os.path.join(ROOT, "blender", "source")
    os.makedirs(src, exist_ok=True)
    if os.environ.get("DA_SAVE_BLEND"):
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(src, f"CHR_{name}.blend"), compress=True)
    return out


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if a in CLASSES] or list(CLASSES)
    for n in names:
        build(n)
