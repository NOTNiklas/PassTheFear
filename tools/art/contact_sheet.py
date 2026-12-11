"""VS-05: icon contact sheets for review and the style guide.

python3 tools/art/contact_sheet.py items [src_dir] [out.png]      # item icons on the inventory cell grid
python3 tools/art/contact_sheet.py abilities [out.png]             # skills / supports / statuses
"""
import glob
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import palette as P  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
FONT = os.path.join(ROOT, "assets", "ui", "fonts", "AlegreyaSans-Medium.ttf")


def items_sheet(src: str, out: str, cell: int = 64, width: int = 1500) -> None:
    files = sorted(glob.glob(os.path.join(src, "*.png")))
    font = ImageFont.truetype(FONT, 13)
    x = y = 16
    row_h = 0
    placed = []
    for f in sorted(files, key=lambda p: -Image.open(p).size[1]):
        im = Image.open(f).convert("RGBA")
        w, h = im.size[0] * cell // 128, im.size[1] * cell // 128
        if x + max(w, 96) > width - 16:
            x, y = 16, y + row_h + 30
            row_h = 0
        placed.append((f, im.resize((w, h), Image.LANCZOS), x, y))
        x += max(w, 96) + 14
        row_h = max(row_h, h)
    H = y + row_h + 40
    sheet = Image.new("RGB", (width, H), P.rgb(P.CORE["soot_800"]))
    d = ImageDraw.Draw(sheet)
    for f, im, x, y in placed:
        w, h = im.size
        for gx in range(0, w, cell):
            for gy in range(0, h, cell):
                d.rectangle([x + gx, y + gy, x + gx + cell - 1, y + gy + cell - 1], fill=P.rgb(P.CORE["soot_900"]),
                            outline=P.rgb(P.CORE["ash_500"]))
        sheet.paste(im, (x, y), im)
        d.text((x, y + h + 4), os.path.basename(f)[:-4][:16], font=font, fill=P.rgb(P.CORE["ash_300"]))
    sheet.save(out)
    print(out, sheet.size)


def abilities_sheet(out: str, cell: int = 72, width: int = 1500) -> None:
    font = ImageFont.truetype(FONT, 12)
    groups = []
    for kind in ("skills", "supports", "statuses"):
        groups.append((kind, sorted(glob.glob(os.path.join(ROOT, "assets", "ui", "icons", kind, "*.png")))))
    per_row = (width - 32) // (cell + 22)
    H = 20
    for _, fs in groups:
        H += 40 + ((len(fs) + per_row - 1) // per_row) * (cell + 30)
    sheet = Image.new("RGB", (width, H), P.rgb(P.CORE["soot_800"]))
    d = ImageDraw.Draw(sheet)
    title = ImageFont.truetype(os.path.join(ROOT, "assets", "ui", "fonts", "Grenze-Variable.ttf"), 24)
    y = 14
    for kind, fs in groups:
        d.text((16, y), kind.capitalize(), font=title, fill=P.rgb(P.CORE["gold_200"]))
        y += 38
        for i, f in enumerate(fs):
            r, c = divmod(i, per_row)
            x, yy = 16 + c * (cell + 22), y + r * (cell + 30)
            im = Image.open(f).convert("RGBA").resize((cell, cell), Image.LANCZOS)
            sheet.paste(im, (x, yy), im)
            d.text((x, yy + cell + 2), os.path.basename(f)[:-4][:13], font=font, fill=P.rgb(P.CORE["ash_300"]))
        y += ((len(fs) + per_row - 1) // per_row) * (cell + 30)
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "items"
    if what == "items":
        src = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "assets", "ui", "icons", "items")
        out = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, "documentation", "art", "img", "item_icons_sheet.png")
        items_sheet(src, out)
    else:
        abilities_sheet(sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "documentation", "art", "img",
                                                                           "ability_icons_sheet.png"))
