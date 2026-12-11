"""ASHEN COVENANT UI/icon palette – the single source for every 2D art script (VS-05).

The Godot side mirrors these values in `scripts/ui/ui_palette.gd`; `tests/unit/test_ui_art.gd` checks that both
agree through `assets/ui/palette.json`, which `python3 tools/art/palette.py` writes.
Values are sRGB hex. Documentation: documentation/art/STYLE_GUIDE.md §2.
"""
import json
import os

# Ramps: soot (backgrounds) -> ash (structure, dim text) -> bone (text).
CORE = {
    "soot_900": "#0b0908",  # deepest background, tooltip body
    "soot_800": "#14110e",  # panel body
    "soot_700": "#1d1914",  # raised surface, slot floor
    "soot_600": "#29231c",  # hover surface
    "ash_500": "#3d352c",   # separators, idle slot rim
    "ash_400": "#5e554a",   # disabled text, idle borders
    "ash_300": "#8c8478",   # dim text (labels, hints)
    "bone_200": "#d9d0bf",  # body text
    "bone_100": "#efe7d6",  # bright text, numbers
    "bronze_700": "#3e2c19",  # frame shadow side
    "bronze_500": "#7d5c33",  # tarnished bronze frame
    "bronze_300": "#b8915a",  # frame highlight edge
    "gold_200": "#dfb56c",  # titles, accents, key hints
    "ember_500": "#e0702a",  # focus, active, warnings that matter
    "ember_300": "#ffae5c",  # ember highlight, glow core
    "crimson_700": "#4f0e13",  # Covenant banner shadow
    "crimson_500": "#8e1a21",  # Covenant crimson (banner, life)
    "verdigris_500": "#4d6a5c",  # bronze patina, rare accent only
}

# One accent per damage type (also the VFX/tooltip colours, TooltipText.TYPE_COLORS).
DAMAGE = {
    "physical": "#d8cfc0",
    "fire": "#ff8a4a",
    "cold": "#7fc8ff",
    "lightning": "#ffe066",
    "chaos": "#c07aff",
}

# Item rarity (ItemInstance.RARITY_COLORS, unchanged gameplay contract).
RARITY = {
    "common": "#d9d9d9",
    "magic": "#7399ff",
    "rare": "#ffe659",
    "epic": "#b86bff",
    "legendary": "#f28c26",
    "mythic": "#ff4752",
}

RESOURCE = {
    "life": "#b3141b",
    "mana": "#2a4fd6",
    "xp": "#bf9940",
    "focus": "#f28c26",
}

# Support families (support icons and support item stones).
FAMILY = {
    "amplify": "#dfb56c",
    "morph": "#8fd0c0",
    "element": "#ff8a4a",
    "trigger": "#e05050",
    "echo": "#9fb4ff",
    "sacrifice": "#b3141b",
}


def rgb(hexstr: str) -> tuple:
    h = hexstr.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rgbf(hexstr: str) -> tuple:
    return tuple(c / 255.0 for c in rgb(hexstr))


def linear(hexstr: str) -> tuple:
    """sRGB hex -> linear float RGB (Blender shader inputs)."""
    out = []
    for c in rgbf(hexstr):
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def all_groups() -> dict:
    return {"core": CORE, "damage": DAMAGE, "rarity": RARITY, "resource": RESOURCE, "family": FAMILY}


if __name__ == "__main__":
    root = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
    path = os.path.join(root, "assets", "ui", "palette.json")
    with open(path, "w") as f:
        json.dump(all_groups(), f, indent=1, sort_keys=True)
        f.write("\n")
    print("wrote", path)
