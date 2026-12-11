"""VS-05b: renders one icon per item base in data/items/ into assets/ui/icons/items/<base_id>.png.

.tools/bvenv/bin/python blender/icons/render_item_icons.py              # all item bases
.tools/bvenv/bin/python blender/icons/render_item_icons.py knight_sword gold_ring   # by id (prefix match)
Env: ICON_SAMPLES (Cycles samples, default 96), ICON_OUT (output dir override).
"""
import glob
import os
import re
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
TMP = os.environ.setdefault("ICON_TMP", "/tmp/claude-0/s/293697413812/scratchpad/agents/art/icon_tmp")
os.makedirs(TMP, exist_ok=True)

import icon_materials  # noqa: E402
import icon_renderer as R  # noqa: E402
import item_models  # noqa: E402

OUT = os.environ.get("ICON_OUT", os.path.join(ROOT, "assets", "ui", "icons", "items"))


def _field(text: str, key: str) -> str:
    m = re.search(r"^%s = (.*)$" % key, text, re.M)
    return m.group(1).strip() if m else ""


def parse_items() -> list:
    out = []
    for path in sorted(glob.glob(os.path.join(ROOT, "data", "items", "*.tres"))):
        t = open(path).read()
        fp = re.findall(r"\d+", (_field(t, "footprint") or "(1, 1)").replace("Vector2i", ""))
        base = {"base_id": _field(t, "base_id").strip('"'), "item_class": _field(t, "item_class").strip('"'),
                "footprint": (int(fp[0]), int(fp[1])) if len(fp) >= 2 else (1, 1)}
        if base["base_id"].startswith("support_"):
            sp = os.path.join(ROOT, "data", "supports", base["base_id"][len("support_"):] + ".tres")
            if os.path.exists(sp):
                st = open(sp).read()
                base["family"] = _field(st, "family").strip('"') or "amplify"
                base["element"] = _field(st, "damage_type_override").strip('"')
                if base["base_id"] == "support_tidal_infusion":
                    base["element"] = "cold"
        out.append(base)
    return out


def main(filters: list) -> None:
    items = parse_items()
    if filters:
        items = [b for b in items if any(b["base_id"].startswith(f) for f in filters)]
    R.setup_scene()
    item_models.M.update(icon_materials.library())
    t0 = time.time()
    for b in items:
        R.clear_models()
        objs, pose = item_models.build(b)
        R.normalise(objs, pose.get("rot", (0, 0, 0)))
        path = os.path.join(OUT, b["base_id"] + ".png")
        R.render(objs, b["footprint"], path, TMP, pose.get("margin", R.MARGIN))
        print("ICON", b["base_id"], b["footprint"], os.path.getsize(path) // 1024, "KB", flush=True)
    print("rendered %d icons in %.0f s" % (len(items), time.time() - t0))


if __name__ == "__main__":
    main(sys.argv[1:])
