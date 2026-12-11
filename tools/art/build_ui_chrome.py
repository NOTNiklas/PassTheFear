"""Generates the 9-slice UI chrome of ASHEN COVENANT from the palette (VS-05d, STYLE_GUIDE.md §5).

    python3 tools/art/build_ui_chrome.py            # writes assets/ui/chrome/*.png + chrome.json
    python3 tools/art/build_ui_chrome.py sheet      # also writes documentation/art/img/style_chrome.png

Every piece is drawn from a height map at 4x supersampling and shaded with one light from the top left, so
frames, brackets and rivets share the same cast-bronze look. Shapes have 45° chamfered corners, never rounded.
Body noise is periodic with the 9-slice centre, so pieces can tile (Godot axis_stretch TILE_FIT).
`chrome.json` lists each texture's 9-slice margins; scripts/ui/ui_kit.gd reads the same values.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from palette import CORE, rgbf  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "ui", "chrome")
SS = 4
LIGHT = np.array([-0.55, -0.65, 0.52])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


def C(name):
    return np.array(rgbf(CORE[name]), dtype=np.float32)


def periodic_noise(w, h, period_x, period_y, cell, seed):
    """Value noise that repeats every period_x / period_y pixels (cells divide the period)."""
    rng = np.random.default_rng(seed)
    nx, ny = max(1, period_x // cell), max(1, period_y // cell)
    lat = rng.random((ny, nx)).astype(np.float32)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    fx, fy = xs / (period_x / nx), ys / (period_y / ny)
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = lat[y0 % ny, x0 % nx]
    b = lat[y0 % ny, (x0 + 1) % nx]
    c = lat[(y0 + 1) % ny, x0 % nx]
    d = lat[(y0 + 1) % ny, (x0 + 1) % nx]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def fbm(w, h, px, py, seed, cells=(16, 8, 4)):
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for i, cell in enumerate(cells):
        out += periodic_noise(w, h, px, py, cell, seed + i) * amp
        tot += amp
        amp *= 0.5
    return out / tot


class Piece:
    """A texture of size (w, h) in final pixels, drawn at SS x resolution."""

    def __init__(self, w, h, margins):
        self.w, self.h, self.margins = w, h, margins  # margins: (left, top, right, bottom)
        W, H = w * SS, h * SS
        ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
        self.x = (xs + 0.5) / SS  # final-pixel coordinates
        self.y = (ys + 0.5) / SS
        self.rgb = np.zeros((H, W, 3), np.float32)
        self.a = np.zeros((H, W), np.float32)
        self.height = np.zeros((H, W), np.float32)
        self.metal = np.zeros((H, W), np.float32)

    def chamfer_sdf(self, inset, chamfer):
        """Signed distance (px) to a chamfered rectangle inset from the texture edge; < 0 inside."""
        cx, cy = self.w / 2, self.h / 2
        hx, hy = self.w / 2 - inset, self.h / 2 - inset
        qx, qy = np.abs(self.x - cx) - hx, np.abs(self.y - cy) - hy
        box = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0)
        cut = (qx + qy + chamfer) / np.sqrt(2)
        return np.maximum(box, cut)

    def paint(self, mask, col, alpha=1.0):
        m = np.clip(mask, 0, 1)[..., None]
        self.rgb = self.rgb * (1 - m) + np.asarray(col, np.float32) * m
        self.a = self.a * (1 - m[..., 0]) + alpha * m[..., 0]

    def add_metal(self, mask, height):
        m = np.clip(mask, 0, 1)
        self.height = np.maximum(self.height, height * m)
        self.metal = np.maximum(self.metal, m)

    def shade_metal(self, lo="bronze_700", mid="bronze_500", hi="bronze_300", seed=1, patina=0.18):
        gy, gx = np.gradient(self.height * SS * 1.4)
        n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        lam = n @ LIGHT  # flat = LIGHT.z
        t = np.clip((lam - LIGHT[2]) * 1.6 + 0.5, 0, 1)[..., None]
        col = np.where(t < 0.5, C(lo) * (1 - t * 2) + C(mid) * t * 2, C(mid) * (2 - t * 2) + C(hi) * (t * 2 - 1))
        spec = np.clip((lam - 0.92) * 14, 0, 1)[..., None] * 0.55
        col = col + (C("gold_200") - col) * spec
        H, W = self.height.shape
        nz = fbm(W, H, W, H, seed, cells=(24, 12, 6))[..., None]
        col = col * (0.86 + 0.24 * nz)
        pat = np.clip((nz[..., 0] - 0.62) * 4, 0, 1)[..., None] * patina
        col = col * (1 - pat) + C("verdigris_500") * pat
        self.paint(self.metal, col)

    def save(self, name):
        H, W = self.a.shape
        rgb = self.rgb.reshape(self.h, SS, self.w, SS, 3)
        a = self.a.reshape(self.h, SS, self.w, SS)
        # premultiplied downsample so edges don't pick up black
        pm = (rgb * a[..., None]).mean(axis=(1, 3))
        am = a.mean(axis=(1, 3))
        col = np.where(am[..., None] > 1e-4, pm / np.maximum(am[..., None], 1e-4), 0)
        img = np.concatenate([col, am[..., None]], -1)
        img = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
        os.makedirs(OUT, exist_ok=True)
        Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
        return name, self.margins


def ring(sdf, a, b):
    """Antialiased mask for a <= -sdf < b (band measured inward from the edge)."""
    inside = -sdf
    return np.clip(inside - a + 0.5 / SS * SS, 0, 1) * np.clip(b - inside, 0, 1)


def soft(sdf):
    return np.clip(0.5 - sdf, 0, 1)


def body(p, sdf, col_name, alpha, frame_in, shadow=7.0, shadow_k=0.55, grain=0.05, seed=3):
    """Body fill with periodic grain and an inner shadow next to the frame."""
    L, T, R, B = p.margins
    H, W = p.a.shape
    px = max(1, (p.w - L - R)) * SS
    py = max(1, (p.h - T - B)) * SS
    g = fbm(W, H, px, py, seed, cells=(8 * SS, 4 * SS, 2 * SS))
    inside = -sdf - frame_in
    sh = np.exp(-np.maximum(inside, 0) / shadow) * shadow_k
    col = C(col_name)[None, None] * (1 - grain + grain * 2 * g[..., None]) * (1 - sh[..., None])
    p.paint(soft(sdf + frame_in), col, alpha)


def ridge(sdf, a, b):
    inside = -sdf
    t = np.clip((inside - a) / max(b - a, 1e-3), 0, 1)
    return np.sin(t * np.pi), ((inside >= a - 0.3) & (inside <= b + 0.3)).astype(np.float32) * \
        np.clip(inside - a + 1, 0, 1) * np.clip(b + 1 - inside, 0, 1)


def bracket_and_rivet(p, chamfer, frame_out):
    """Cast L-brackets with one rivet in each corner (mirrored geometry, shared top-left light)."""
    for sx in (0, 1):
        for sy in (0, 1):
            lx = p.x if sx == 0 else p.w - p.x
            ly = p.y if sy == 0 else p.h - p.y
            o = frame_out + 1.0
            arm, th = 17.0, 3.2
            # two arms hugging the frame, starting beyond the chamfer
            h1 = (lx > o) & (lx < o + arm) & (ly > o) & (ly < o + th)
            h2 = (ly > o) & (ly < o + arm) & (lx > o) & (lx < o + th)
            m = (h1 | h2) & (lx + ly > chamfer + o + 1.5)
            m = m.astype(np.float32)
            edge = np.minimum(np.minimum(lx - o, ly - o), 3.0) / 3.0
            p.add_metal(m, 0.65 + 0.15 * edge)
            rx, ry = o + 7.5, o + 7.5
            d = np.hypot(lx - rx, ly - ry)
            dome = np.sqrt(np.clip(1 - (d / 2.3) ** 2, 0, 1))
            p.add_metal((d < 2.6).astype(np.float32), 0.6 + 0.9 * dome)


def panel():
    p = Piece(96, 96, (26, 26, 26, 26))
    s = p.chamfer_sdf(0.5, 10)
    p.paint(soft(s + 0.0), C("soot_900"), 0.97)
    body(p, s, "soot_800", 0.965, 5.0, shadow=9, shadow_k=0.6, seed=11)
    h, m = ridge(s, 1.0, 4.6)
    p.add_metal(m, 0.5 * h + 0.2)
    bracket_and_rivet(p, 10, 5.0)
    p.shade_metal(seed=5)
    line = ring(s, 4.6, 5.4)
    p.paint(line, C("soot_900"), 0.97)
    return p.save("panel")


def header():
    p = Piece(96, 36, (20, 10, 20, 10))
    s = p.chamfer_sdf(0.5, 8)
    t = np.clip((p.y - 3) / 30, 0, 1)[..., None]
    p.paint(soft(s), C("crimson_500") * (1 - t) + C("crimson_700") * t, 1.0)
    H, W = p.a.shape
    g = fbm(W, H, (96 - 40) * SS, (36 - 20) * SS, 21, cells=(8 * SS, 4 * SS))
    p.rgb *= (0.88 + 0.2 * g)[..., None]
    h, m = ridge(s, 0.5, 3.0)
    p.add_metal(m, 0.5 * h + 0.2)
    p.shade_metal(seed=7)
    p.paint(ring(s, 3.0, 3.8), C("crimson_700") * 0.6, 1.0)
    return p.save("header")


def tooltip():
    p = Piece(48, 48, (12, 12, 12, 12))
    s = p.chamfer_sdf(0.5, 5)
    p.paint(soft(s), C("bronze_700"), 0.98)
    body(p, s, "soot_900", 0.975, 2.0, shadow=4, shadow_k=0.25, grain=0.04, seed=13)
    h, m = ridge(s, 1.0, 2.2)
    p.add_metal(m, 0.4 * h + 0.2)
    p.shade_metal(lo="bronze_700", mid="bronze_500", hi="bronze_500", seed=8, patina=0.0)
    return p.save("tooltip")


def slot(name, rim, floor="soot_900"):
    p = Piece(40, 40, (8, 8, 8, 8))
    s = p.chamfer_sdf(0.5, 3)
    p.paint(soft(s), C(rim), 1.0)
    inside = -s - 1.0
    top = np.exp(-np.maximum(p.y - 1.5, 0) / 3.0) * 0.55  # inner shadow at the top
    lift = np.clip((p.y - (p.h - 14)) / 14, 0, 1) * 0.35  # slight bottom lift
    col = C(floor)[None, None] * (1 - top[..., None]) + (C("soot_700") - C(floor))[None, None] * lift[..., None]
    p.paint(soft(s + 1.0) * (inside > -1), col, 0.97)
    return p.save(name)


def button(name, state):
    p = Piece(64, 40, (12, 12, 12, 12))
    s = p.chamfer_sdf(0.5, 6)
    p.paint(soft(s), C("soot_900"), 1.0)
    t = np.clip((p.y - 2) / 36, 0, 1)[..., None]
    if state == "disabled":
        top, bot = C("soot_700"), C("soot_800")
    elif state == "pressed":
        top, bot = C("soot_900"), C("soot_700")
    elif state == "hover":
        top, bot = C("soot_600") * 1.12, C("soot_700")
    else:
        top, bot = C("soot_600"), C("soot_800")
    p.paint(soft(s + 3.0), top * (1 - t) + bot * t, 1.0)
    if state != "disabled":
        h, m = ridge(s, 0.8, 3.2)
        prof = 0.45 * h + 0.2
        if state == "pressed":
            prof = 0.65 - prof  # inverted bevel
        p.add_metal(m, prof)
        p.shade_metal(seed=9 if state != "hover" else 10, patina=0.12)
    else:
        p.paint(ring(s, 0.8, 2.2), C("ash_500"), 1.0)
    if state == "hover":
        inside = -s - 3.0
        glow = np.exp(-np.maximum(inside, 0) / 3.0) * (inside > -0.5) * 0.45
        p.rgb = p.rgb + (C("ember_500") - p.rgb) * glow[..., None]
        p.paint(ring(s, 3.0, 3.9), C("ember_500"), 1.0)
    return p.save("button_" + state)


def focus():
    p = Piece(40, 40, (12, 12, 12, 12))
    s = p.chamfer_sdf(4.0, 5)
    d = np.abs(s + 1.0)
    core = np.clip(1.6 - d, 0, 1)
    glow = np.exp(-np.maximum(s, 0) / 2.2) * (s > -1) * 0.5
    a = np.clip(core + glow, 0, 1)
    col = C("ember_500")[None, None] * (1 - core[..., None] * 0.35) + C("ember_300")[None, None] * core[..., None] * 0.35
    p.rgb[:] = col
    p.a = a
    return p.save("focus")


def bar_frame():
    p = Piece(96, 20, (14, 7, 14, 7))
    s = p.chamfer_sdf(0.5, 7)
    p.paint(soft(s), C("soot_900"), 1.0)
    h, m = ridge(s, 0.6, 2.6)
    p.add_metal(m, 0.45 * h + 0.2)
    p.shade_metal(seed=12)
    p.paint(soft(s + 2.6), C("soot_900"), 0.96)
    return p.save("bar_frame")


def bar_fill():
    """Greyscale liquid fill, tinted per bar by StyleBoxTexture.modulate_color."""
    p = Piece(16, 12, (3, 4, 3, 4))
    t = (p.y / p.h)
    v = np.where(t < 0.12, 1.0, np.where(t < 0.66, 0.84 - 0.1 * (t - 0.12), 0.6 - 0.15 * (t - 0.66)))
    p.rgb[:] = v[..., None]
    p.a[:] = 1.0
    return p.save("bar_fill")


def separator():
    p = Piece(64, 9, (30, 0, 30, 0))
    line = np.clip(1.0 - np.abs(p.y - 4.5), 0, 1)
    p.paint(line, C("ash_500"), 1.0)
    d = np.abs(p.x - 32) + np.abs(p.y - 4.5)
    p.add_metal((d < 3.6).astype(np.float32), np.clip(1 - d / 3.6, 0, 1))
    p.shade_metal(seed=4, patina=0.0)
    return p.save("separator")


PIECES = [panel, header, tooltip, lambda: slot("slot", "ash_500"), lambda: slot("slot_hover", "bronze_300"),
          lambda: slot("slot_accept", "gold_200"), lambda: button("", "normal"), lambda: button("", "hover"),
          lambda: button("", "pressed"), lambda: button("", "disabled"), focus, bar_frame, bar_fill]


def write_import(name):
    path = os.path.join(OUT, name + ".png.import")
    if os.path.exists(path):
        return
    with open(path, "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                f'source_file="res://assets/ui/chrome/{name}.png"\n\n[params]\n\n'
                "compress/mode=0\nmipmaps/generate=false\nprocess/fix_alpha_border=true\n"
                "detect_3d/compress_to=0\n")


def contact_sheet(out):
    from PIL import ImageDraw, ImageFont
    W, H = 1500, 620
    img = Image.new("RGBA", (W, H), tuple(int(c * 255) for c in C("soot_900")) + (255,))
    d = ImageDraw.Draw(img)
    fdir = os.path.join(ROOT, "assets", "ui", "fonts")
    tf = ImageFont.truetype(os.path.join(fdir, "Grenze-Variable.ttf"), 34)
    try:
        tf.set_variation_by_axes([650])
    except Exception:
        pass
    bf = ImageFont.truetype(os.path.join(fdir, "AlegreyaSans-Medium.ttf"), 17)
    gold = tuple(int(c * 255) for c in C("gold_200"))
    dim = tuple(int(c * 255) for c in C("ash_300"))
    d.text((40, 24), "UI chrome – 9-slice pieces at 2x", font=tf, fill=gold)

    def nine(name, w, h):
        src = Image.open(os.path.join(OUT, name + ".png"))
        L, T, R, B = json.load(open(os.path.join(OUT, "chrome.json")))[name]
        sw, sh = src.size
        out = Image.new("RGBA", (w, h))
        xs = [(0, L, 0, L), (L, sw - R, L, w - R), (sw - R, sw, w - R, w)]
        ys = [(0, T, 0, T), (T, sh - B, T, h - B), (sh - B, sh, h - B, h)]
        for sx0, sx1, dx0, dx1 in xs:
            for sy0, sy1, dy0, dy1 in ys:
                if sx1 > sx0 and sy1 > sy0 and dx1 > dx0 and dy1 > dy0:
                    out.paste(src.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS),
                              (dx0, dy0))
        return out

    def put(name, x, y, w, h, label, scale=2):
        im = nine(name, w, h)
        im = im.resize((w * scale, h * scale), Image.NEAREST)
        img.alpha_composite(im, (x, y))
        d.text((x, y + h * scale + 6), label, font=bf, fill=dim)

    put("panel", 40, 90, 200, 150, "panel (brackets, rivets)")
    put("header", 470, 90, 160, 36, "header plate")
    put("tooltip", 470, 200, 160, 80, "tooltip")
    for i, n in enumerate(["slot", "slot_hover", "slot_accept"]):
        put(n, 850 + i * 110, 90, 42, 42, n)
    for i, n in enumerate(["button_normal", "button_hover", "button_pressed", "button_disabled"]):
        put(n, 850 + (i % 2) * 300, 220 + (i // 2) * 110, 130, 36, n)
    put("focus", 40, 420, 120, 40, "focus ring")
    put("bar_frame", 330, 420, 200, 18, "bar frame")
    fill = nine("bar_fill", 190, 10)
    tint = np.array(Image.Image.convert(fill, "RGBA"), np.float32) / 255
    for i, (hexc, lbl) in enumerate([("#bf9940", "experience"), ("#f28c26", "class resource"),
                                     ("#a8141b", "boss life")]):
        t = tint.copy()
        t[..., :3] *= np.array(rgbf(hexc))
        im = Image.fromarray((t * 255).astype(np.uint8), "RGBA").resize((380, 20), Image.NEAREST)
        y = 520 + i * 0
        frame = nine("bar_frame", 200, 18).resize((400, 36), Image.NEAREST)
        x = 40 + i * 480
        img.alpha_composite(frame, (x, y))
        img.alpha_composite(im, (x + 10, y + 8))
        d.text((x, y + 42), lbl, font=bf, fill=dim)
    img.convert("RGB").save(out, optimize=True)


def main():
    margins = {}
    for fn in PIECES:
        name, m = fn()
        margins[name] = list(m)
        write_import(name)
    with open(os.path.join(OUT, "chrome.json"), "w") as f:
        json.dump(margins, f, indent=1, sort_keys=True)
    print("chrome:", ", ".join(sorted(margins)))
    if len(sys.argv) > 1 and sys.argv[1] == "sheet":
        out = os.path.join(ROOT, "documentation", "art", "img", "style_chrome.png")
        contact_sheet(out)
        print("sheet:", out)


if __name__ == "__main__":
    main()
