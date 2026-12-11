"""VS-05a: renders the style guide's reference sheets (palette, typography) into documentation/art/img/.

python3 tools/art/style_sheets.py            # needs Pillow + numpy (system python)
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import palette as P  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
FONTS = os.path.join(ROOT, "assets", "ui", "fonts")
OUT = os.path.join(ROOT, "documentation", "art", "img")


def display(size: int, weight: int = 650) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(os.path.join(FONTS, "Grenze-Variable.ttf"), size)
    f.set_variation_by_axes([weight])
    return f


def body(size: int, style: str = "Medium") -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(os.path.join(FONTS, f"AlegreyaSans-{style}.ttf"), size)


def symbols(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(os.path.join(FONTS, "NotoSansSymbols2-UI.ttf"), size)


def backdrop(w: int, h: int) -> Image.Image:
    """Soot backdrop with a faint warm vignette, like the panels."""
    import numpy as np
    yy, xx = np.mgrid[0:h, 0:w]
    cx, cy = w * 0.45, h * 0.35
    d = np.sqrt(((xx - cx) / w) ** 2 + ((yy - cy) / h) ** 2)
    base = np.array(P.rgb(P.CORE["soot_800"]), dtype=np.float32)
    warm = np.array(P.rgb(P.CORE["soot_600"]), dtype=np.float32)
    t = np.clip(1.0 - d * 1.6, 0, 1)[..., None]
    rng = np.random.default_rng(3)
    noise = rng.normal(0, 2.2, (h, w, 1))
    img = base * (1 - t) + warm * t + noise
    return Image.fromarray(np.clip(img, 0, 255).astype("uint8"), "RGB")


def title(d: ImageDraw.ImageDraw, xy, text: str, size: int = 34) -> None:
    d.text(xy, text, font=display(size), fill=P.rgb(P.CORE["gold_200"]))


def swatch(d, x, y, w, h, hexstr, name, light_text=None):
    d.rectangle([x, y, x + w, y + h], fill=P.rgb(hexstr), outline=P.rgb(P.CORE["bronze_700"]), width=1)
    lum = sum(P.rgbf(hexstr)) / 3
    col = P.rgb(P.CORE["soot_900"]) if lum > 0.45 else P.rgb(P.CORE["bone_200"])
    d.text((x + 8, y + h - 40), name, font=body(15), fill=col)
    d.text((x + 8, y + h - 21), hexstr, font=body(13, "Medium"), fill=col)


def palette_sheet() -> str:
    W, H = 1500, 850
    im = backdrop(W, H)
    d = ImageDraw.Draw(im)
    title(d, (36, 24), "Ashen Covenant – UI palette")
    d.text((38, 70), "Soot and ash carry the surfaces, tarnished bronze the frames, ember the attention, Covenant "
           "crimson the identity. Text is bone, never pure white.", font=body(17), fill=P.rgb(P.CORE["ash_300"]))
    y = 112
    d.text((38, y), "Core ramps", font=display(22), fill=P.rgb(P.CORE["bone_200"]))
    keys = list(P.CORE.keys())
    sw, sh, gap = 150, 104, 12
    for i, k in enumerate(keys):
        r, c = divmod(i, 9)
        swatch(d, 38 + c * (sw + gap), y + 36 + r * (sh + gap), sw, sh, P.CORE[k], k)
    y += 36 + 2 * (sh + gap) + 24
    d.text((38, y), "Damage types – one accent each", font=display(22), fill=P.rgb(P.CORE["bone_200"]))
    for i, (k, v) in enumerate(P.DAMAGE.items()):
        x = 38 + i * 290
        cx, cy = x + 52, y + 96
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=P.rgb(v) + (110,))
        glow = glow.filter(ImageFilter.GaussianBlur(14))
        im.paste(glow, (0, 0), glow)
        d = ImageDraw.Draw(im)
        d.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], fill=P.rgb(P.CORE["soot_900"]),
                  outline=P.rgb(P.CORE["bronze_500"]), width=3)
        d.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill=P.rgb(v))
        d.text((x + 106, y + 66), k.capitalize(), font=display(24), fill=P.rgb(v))
        d.text((x + 106, y + 98), v, font=body(15), fill=P.rgb(P.CORE["ash_300"]))
    y += 180
    d.text((38, y), "Item rarity", font=display(22), fill=P.rgb(P.CORE["bone_200"]))
    for i, (k, v) in enumerate(P.RARITY.items()):
        x = 38 + i * 240
        d.rectangle([x, y + 40, x + 220, y + 112], fill=P.rgb(P.CORE["soot_900"]), outline=P.rgb(v), width=2)
        d.text((x + 14, y + 50), k.capitalize(), font=display(24), fill=P.rgb(v))
        d.text((x + 14, y + 84), v, font=body(14), fill=P.rgb(P.CORE["ash_300"]))
    y += 140
    d.text((38, y), "Resources and support families", font=display(22), fill=P.rgb(P.CORE["bone_200"]))
    items = list(P.RESOURCE.items()) + list(P.FAMILY.items())
    for i, (k, v) in enumerate(items):
        x = 38 + i * 143
        d.rectangle([x, y + 40, x + 130, y + 58], fill=P.rgb(v))
        d.rectangle([x, y + 40, x + 130, y + 58], outline=P.rgb(P.CORE["bronze_500"]), width=1)
        d.text((x, y + 64), k, font=body(15), fill=P.rgb(P.CORE["bone_200"]))
        d.text((x, y + 84), v, font=body(13), fill=P.rgb(P.CORE["ash_300"]))
    path = os.path.join(OUT, "style_palette.png")
    im.save(path)
    return path


def typography_sheet() -> str:
    W, H = 1500, 740
    im = backdrop(W, H)
    d = ImageDraw.Draw(im)
    gold, bone, dim = P.rgb(P.CORE["gold_200"]), P.rgb(P.CORE["bone_200"]), P.rgb(P.CORE["ash_300"])
    title(d, (36, 24), "Typography")
    d.text((38, 70), "Display: Grenze (OFL, weight 650). Body: Alegreya Sans Medium / Bold / Medium Italic (OFL). "
           "Fallback: Noto Sans Symbols 2 and Noto Sans Mono box drawing (OFL, subset).", font=body(17), fill=dim)
    rows = [
        ("Screen title · Grenze 40", display(40), "ASHEN COVENANT", gold),
        ("Panel title · Grenze 24", display(24), "Equipment   Inventory   Passive Tree   Trader", gold),
        ("Section head · Grenze 20", display(20), "Attributes   Resources   Defence   Offence", gold),
    ]
    y = 118
    for label, font, text, col in rows:
        d.text((38, y), label, font=body(14), fill=dim)
        d.text((38, y + 20), text, font=font, fill=col)
        y += 40 + font.size
    d.text((38, y), "Item names · Grenze 22, rarity colour", font=body(14), fill=dim)
    x = 38
    for k, name in [("common", "Iron Cap"), ("magic", "Searing Gauntlets"), ("rare", "Grim Ward"),
                    ("epic", "Duskforged Maul"), ("legendary", "Heart of the Last King"), ("mythic", "Emberheart")]:
        d.text((x, y + 22), name, font=display(22), fill=P.rgb(P.RARITY[k]))
        x += int(display(22).getlength(name)) + 34
    y += 72
    d.text((38, y), "Body · Alegreya Sans Medium 17 / 15 / 13", font=body(14), fill=dim)
    for i, s in enumerate([17, 15, 13]):
        d.text((38 + i * 480, y + 22), "+12 Maximum Life, +4 % increased Melee", font=body(s), fill=bone)
        d.text((38 + i * 480, y + 26 + s), "Physical Damage: 18–34   Crit 6.5 %", font=body(s), fill=P.rgb(P.CORE["bone_100"]))
        d.text((38 + i * 480, y + 30 + 2 * s), "+19 % to Fire Resistance", font=body(s), fill=P.rgb("#8fb0ff"))
    y += 104
    d.text((38, y), "Flavour · Alegreya Sans Medium Italic 15", font=body(14), fill=dim)
    d.text((38, y + 22), "“The crown remembers the fire that made it.”", font=body(15, "MediumItalic"),
           fill=P.rgb("#b08a50"))
    y += 64
    d.text((38, y), "Damage words take their type accent; numbers stay bone", font=body(14), fill=dim)
    x = 38
    for k in P.DAMAGE:
        w = k.capitalize() + " 12–20"
        d.text((x, y + 22), w, font=body(17, "Bold"), fill=P.rgb(P.DAMAGE[k]))
        x += int(body(17, "Bold").getlength(w)) + 40
    y += 64
    d.text((38, y), "Fallback glyphs (B-08: drawn, not boxes)", font=body(14), fill=dim)
    d.text((38, y + 20), "♥ ♦ ✔ ◆ ✕ ★ ▲ ▼ ◀ ▶ ●", font=symbols(26), fill=bone)
    mono = ImageFont.truetype(os.path.join(FONTS, "NotoSansMono-BoxDrawing.ttf"), 26)
    d.text((420, y + 20), "─ │ ┌ ┐ └ ┘ ├ ┤ ═ ║ █ ▓ ░", font=mono, fill=bone)
    d.text((38, y + 62), "Cyrillic, Greek and extended Latin come from Alegreya Sans: Ærøskøbing · Łódź · Привет · Ἀθῆναι",
           font=body(17), fill=bone)
    path = os.path.join(OUT, "style_typography.png")
    im.save(path)
    return path


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    print(palette_sheet())
    print(typography_sheet())
