"""Grades and frames skill, support and status icons (VS-05c, STYLE_GUIDE.md §6.2).

    python3 tools/art/frame_icons.py [kind ...]        # kinds: skills supports statuses (default all)

Source: assets/ui/icons/_source/<kind>/<id>.png, a painted subject on a flat grey background (generated with
Meshy, prompts in tools/art/ability_icon_prompts.py). The grey is keyed out, the subject is graded towards the
palette (warm neutrals, the accent colour kept), given a contact shadow and placed in the frame of its kind:
  skills    chamfered bronze plate, backdrop glow in the damage colour
  supports  cut-corner rune plate with an inner line in the family colour (element: the damage colour)
  statuses  round medallion, crimson rim for debuffs and verdigris rim for buffs
Every id in data/ without a source gets a scripted emblem (tools/art/sdf.py motif) in the same frame, so the
set never has holes. Output: assets/ui/icons/<kind>/<id>.png (128 px) with a mipmapped .import.
"""
import glob
import os
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from palette import CORE, DAMAGE, FAMILY, rgbf  # noqa: E402
import sdf  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ICONS = os.path.join(ROOT, "assets", "ui", "icons")
SIZE = 128
SS = 2
W = SIZE * SS

DATA_DIR = {"skills": "skills", "supports": "supports", "statuses": "status_effects"}
ID_KEY = {"skills": "skill_id", "supports": "support_id", "statuses": "status_id"}
FALLBACK_MOTIF = {"projectile": "bolt_line", "nova": "nova", "melee_arc": "blade_drop", "dash": "speed",
                  "chain": "fork", "ground_target": "volley", "buff": "star", "summon": "skull",
                  "leap_slam": "hammer"}


def C(name):
    return np.array(rgbf(CORE[name]), np.float32)


def H(hexs):
    return np.array(rgbf(hexs), np.float32)


def read_tres(path):
    txt = open(path, encoding="utf-8").read()

    def get(key, default=""):
        m = re.search(r'^%s\s*=\s*"?([^"\n]*)"?' % key, txt, re.M)
        return m.group(1) if m else default
    return get


def entries(kind):
    out = []
    for p in sorted(glob.glob(os.path.join(ROOT, "data", DATA_DIR[kind], "*.tres"))):
        g = read_tres(p)
        iid = g(ID_KEY[kind])
        if not iid:
            continue
        e = {"id": iid, "damage": g("damage_type", "physical"), "family": g("family", "amplify"),
             "element": g("damage_type_override", ""), "behavior": g("behavior", ""),
             "debuff": g("is_debuff", "true") != "false"}
        out.append(e)
    return out


def accent(kind, e):
    if kind == "skills":
        return H(DAMAGE.get(e["damage"], DAMAGE["physical"]))
    if kind == "supports":
        if e["family"] == "element":
            el = {"": "cold"}.get(e["element"], e["element"])
            return H(DAMAGE.get(el, DAMAGE["cold"]))
        return H(FAMILY.get(e["family"], FAMILY["amplify"]))
    return C("crimson_500") * 1.4 if e["debuff"] else C("verdigris_500") * 1.5


# ---------------------------------------------------------------------------------------------- shapes
YY, XX = (np.mgrid[0:W, 0:W].astype(np.float32) + 0.5) / SS


def shape_sdf(kind, inset):
    c = SIZE / 2
    if kind == "statuses":
        return np.hypot(XX - c, YY - c) - (c - inset)
    chamfer = 14.0 if kind == "supports" else 9.0
    h = c - inset
    qx, qy = np.abs(XX - c) - h, np.abs(YY - c) - h
    box = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0)
    return np.maximum(box, (qx + qy + chamfer - inset * 0.0) / np.sqrt(2))


def cov(d):
    return np.clip(0.5 - d * SS, 0, 1)


def over(dst_rgb, dst_a, rgb, a):
    a = a[..., None]
    out_a = a[..., 0] + dst_a * (1 - a[..., 0])
    out = (rgb * a + dst_rgb * dst_a[..., None] * (1 - a)) / np.maximum(out_a[..., None], 1e-5)
    return out, out_a


# ---------------------------------------------------------------------------------------------- subject
def key_subject(path):
    im = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255.0
    border = np.concatenate([im[:8].reshape(-1, 3), im[-8:].reshape(-1, 3), im[:, :8].reshape(-1, 3),
                             im[:, -8:].reshape(-1, 3)])
    bg = np.median(border, axis=0)
    dist = np.linalg.norm(im - bg, axis=-1)
    a = np.clip((dist - 0.045) / 0.11, 0, 1)
    a = a * a * (3 - 2 * a)
    # despill: remove the grey that is mixed into soft edges
    rgb = np.clip((im - bg * (1 - a[..., None])) / np.maximum(a[..., None], 0.08), 0, 1)
    return rgb, a


def grade(rgb, acc):
    """Warm neutrals towards the palette, saturated accent pixels kept (and nudged to the accent hue)."""
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-4)
    lum = rgb @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    warm = np.stack([lum * 1.06, lum * 0.98, lum * 0.86], -1)
    k = np.clip((sat - 0.07) / 0.18, 0, 1)[..., None]
    neutral = warm * 0.6 + rgb * 0.4
    out = neutral * (1 - k) + rgb * k
    tint = acc / max(acc.max(), 1e-4)
    out = out * (1 - 0.18 * k) + (lum[..., None] * tint * 1.15) * 0.18 * k
    # gentle S-curve for contrast at small sizes
    out = np.clip(out * out * (3 - 2 * out) * 0.35 + out * 0.65, 0, 1)
    return out ** 0.86  # lift the painted mid-tones: the bar shows these at 56 px


def place(rgb, a, box):
    """Crop to the subject and fit it into `box` px (centred), at SS resolution."""
    ys, xs = np.where(a > 0.12)
    if len(xs) == 0:
        return np.zeros((W, W, 3), np.float32), np.zeros((W, W), np.float32)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    side = max(x1 - x0, y1 - y0)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    x0, y0 = int(cx - side / 2), int(cy - side / 2)
    rgba = np.concatenate([rgb * a[..., None], a[..., None]], -1)  # premultiplied
    pad = side
    padded = np.pad(rgba, ((pad, pad), (pad, pad), (0, 0)))
    crop = padded[y0 + pad:y0 + pad + side, x0 + pad:x0 + pad + side]
    tgt = int(box * SS)
    img = Image.fromarray((np.clip(crop, 0, 1) * 255).astype(np.uint8), "RGBA").resize((tgt, tgt), Image.LANCZOS)
    arr = np.asarray(img, np.float32) / 255.0
    out = np.zeros((W, W, 4), np.float32)
    o = (W - tgt) // 2
    out[o:o + tgt, o:o + tgt] = arr
    al = out[..., 3]
    col = out[..., :3] / np.maximum(al[..., None], 1e-4)
    return col, al


def scripted_subject(kind, e, acc):
    motif = FALLBACK_MOTIF.get(e.get("behavior", ""), "star") if kind == "skills" else "star"
    cv = sdf.Canvas(W)
    sdf.motif(cv, motif, 0.8)
    m = cv.mask.astype(np.float32)
    glow = cv.glow(10.0 * SS).astype(np.float32)
    rgb = np.ones((W, W, 3), np.float32) * C("bone_100")
    rgb = rgb * (1 - 0.5 * (1 - m[..., None])) + acc * 0.5
    a = np.clip(m + glow * 0.6, 0, 1)
    col = np.where(m[..., None] > 0.5, C("bone_100") * 0.6 + acc * 0.4, acc)
    return col, a


# ---------------------------------------------------------------------------------------------- compose
def compose(kind, e, src):
    acc = accent(kind, e)
    rgb = np.zeros((W, W, 3), np.float32)
    alpha = np.zeros((W, W), np.float32)
    outer = shape_sdf(kind, 0.5)
    inner = shape_sdf(kind, 5.0)
    c = SIZE / 2
    r = np.hypot(XX - c, YY - c) / c
    # backdrop: soot with a glow of the accent behind the subject
    back = C("soot_800") * (1 - 0.5 * np.clip(r, 0, 1)[..., None] ** 1.5)
    glow_k = (np.exp(-(r / 0.55) ** 2) * 0.32)[..., None]
    back = back * (1 - glow_k) + acc * glow_k * 0.8
    rgb, alpha = over(rgb, alpha, back, cov(inner))
    # subject
    if src:
        srgb, sa = key_subject(src)
        srgb = grade(srgb, acc)
        srgb, sa = place(srgb, sa, SIZE * (0.8 if kind == "statuses" else 0.84))
    else:
        srgb, sa = scripted_subject(kind, e, acc)
    sh = np.asarray(Image.fromarray((sa * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5 * SS)),
                    np.float32) / 255.0
    sh = np.roll(np.roll(sh, 3 * SS, 0), 2 * SS, 1)
    clip = cov(inner)
    rgb, alpha = over(rgb, alpha, np.broadcast_to(C("soot_900"), rgb.shape), sh * 0.55 * clip)
    rgb, alpha = over(rgb, alpha, srgb, sa * clip)
    # inner vignette and shadow under the rim
    ins = -inner
    vig = np.exp(-np.maximum(ins, 0) / 4.0) * 0.6 * clip
    rgb = rgb * (1 - vig[..., None])
    # bronze rim with a top-left light
    band = cov(outer) * (1 - cov(inner))
    t = np.clip(-outer / 4.5, 0, 1)
    prof = np.sin(t * np.pi)
    gy, gx = np.gradient(prof * 3.0 * SS)
    lam = np.clip(0.5 + (-gx * -0.6 + -gy * -0.75) * 0.9, 0, 1)[..., None]
    lo, mid, hi = C("bronze_700"), C("bronze_500"), C("bronze_300")
    metal = np.where(lam < 0.5, lo * (1 - lam * 2) + mid * lam * 2, mid * (2 - lam * 2) + hi * (lam * 2 - 1))
    if kind == "statuses":
        rimc = C("crimson_500") if e["debuff"] else C("verdigris_500")
        metal = metal * 0.55 + rimc * 0.6 * (0.6 + lam * 0.6)
    rgb, alpha = over(rgb, alpha, metal, band)
    edge = cov(outer) * (1 - cov(shape_sdf(kind, 1.3)))
    rgb, alpha = over(rgb, alpha, np.broadcast_to(C("soot_900"), rgb.shape), edge * 0.9)
    if kind == "supports":
        line = cov(shape_sdf(kind, 5.0)) * (1 - cov(shape_sdf(kind, 6.4)))
        rgb, alpha = over(rgb, alpha, np.broadcast_to(acc * 0.95, rgb.shape), line)
    # downsample (premultiplied)
    pm = np.concatenate([rgb * alpha[..., None], alpha[..., None]], -1)
    pm = pm.reshape(SIZE, SS, SIZE, SS, 4).mean(axis=(1, 3))
    a = pm[..., 3:]
    col = np.where(a > 1e-4, pm[..., :3] / np.maximum(a, 1e-4), 0)
    return Image.fromarray((np.clip(np.concatenate([col, a], -1), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def write_import(kind, iid):
    path = os.path.join(ICONS, kind, iid + ".png.import")
    if os.path.exists(path):
        return
    with open(path, "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                f'source_file="res://assets/ui/icons/{kind}/{iid}.png"\n\n[params]\n\n'
                "compress/mode=0\nmipmaps/generate=true\nmipmaps/limit=-1\nprocess/fix_alpha_border=true\n"
                "detect_3d/compress_to=0\n")


def main(kinds):
    for kind in kinds:
        os.makedirs(os.path.join(ICONS, kind), exist_ok=True)
        made, fallback = 0, []
        for e in entries(kind):
            src = os.path.join(ICONS, "_source", kind, e["id"] + ".png")
            img = compose(kind, e, src if os.path.exists(src) else None)
            img.save(os.path.join(ICONS, kind, e["id"] + ".png"), optimize=True)
            write_import(kind, e["id"])
            made += 1
            if not os.path.exists(src):
                fallback.append(e["id"])
        print(f"{kind}: {made} icons" + (f", scripted fallback: {', '.join(fallback)}" if fallback else ""))


if __name__ == "__main__":
    main(sys.argv[1:] or ["skills", "supports", "statuses"])
