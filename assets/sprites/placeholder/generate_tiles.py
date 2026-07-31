"""Erzeugt das Platzhalter-Tileset fuer die Test-Arena (32x32 pro Tile).
Rein prozedural generiert - keine externe Asset-Quelle, daher lizenzfrei.
Ausfuehren mit: python generate_tiles.py
Ergebnis: tileset_arena.png (4 Tiles nebeneinander, je 32x32 -> 128x32)
Tile-Reihenfolge (Spalte 0..3): floor_a, floor_b, wall, obstacle
"""
from PIL import Image, ImageDraw
import random

random.seed(42)
TILE = 32
tiles = []

def floor_tile(base, speckle):
    img = Image.new("RGB", (TILE, TILE), base)
    d = ImageDraw.Draw(img)
    for _ in range(14):
        x = random.randint(0, TILE - 3)
        y = random.randint(0, TILE - 3)
        d.rectangle([x, y, x + 2, y + 2], fill=speckle)
    return img

def wall_tile():
    img = Image.new("RGB", (TILE, TILE), (58, 52, 46))
    d = ImageDraw.Draw(img)
    for y in range(0, TILE, 8):
        offset = 8 if (y // 8) % 2 else 0
        for x in range(-8 + offset, TILE, 16):
            d.rectangle([x, y, x + 14, y + 6], outline=(38, 34, 30), fill=(72, 65, 58))
    return img

def obstacle_tile():
    img = Image.new("RGB", (TILE, TILE), (0, 0, 0, 0))
    img = img.convert("RGB")
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, TILE - 1, TILE - 1], fill=(40, 44, 40))
    d.rectangle([3, 3, TILE - 4, TILE - 4], outline=(90, 100, 88), fill=(60, 68, 58))
    d.rectangle([8, 8, TILE - 9, TILE - 9], outline=(110, 122, 108))
    return img

tiles.append(floor_tile((70, 92, 58), (78, 102, 64)))   # floor_a: Gras hell
tiles.append(floor_tile((64, 86, 52), (56, 76, 46)))    # floor_b: Gras dunkler (Variation)
tiles.append(wall_tile())                                # wall: begehbar? nein, Kollision
tiles.append(obstacle_tile())                            # obstacle: Deckung/Kiste

atlas = Image.new("RGB", (TILE * len(tiles), TILE))
for i, t in enumerate(tiles):
    atlas.paste(t, (i * TILE, 0))
atlas.save("tileset_arena.png")
print("tileset_arena.png geschrieben:", atlas.size)
