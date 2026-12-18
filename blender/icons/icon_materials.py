"""VS-05b: Cycles node materials for item icons (STYLE_GUIDE §4).

Icons are rendered, not exported, so these materials use full procedural node trees:
- edge wear: 1 - dot(bevel normal, geometry normal) marks convex edges (worn bright metal, lit leather edges);
- cavity grime: local ambient occlusion darkens creases (verdigris in bronze, dirt in leather);
- colour / roughness breakup from object-space noise (models are normalised to ~1 unit, so scales are shared).
Colours come from tools/art/palette.py where the style guide names them.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "tools", "art")))
import palette as P  # noqa: E402

_cache: dict = {}


def lin(hexstr: str) -> tuple:
    return (*P.linear(hexstr), 1.0)


def _new(name: str):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m, nt, bsdf


def _coords(nt, scale: float):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (scale, scale, scale)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    return mp.outputs["Vector"]


def _noise(nt, vec, scale: float, detail: float = 6.0, rough: float = 0.6, distortion: float = 0.0):
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale
    n.inputs["Detail"].default_value = detail
    n.inputs["Roughness"].default_value = rough
    n.inputs["Distortion"].default_value = distortion
    nt.links.new(vec, n.inputs["Vector"])
    return n.outputs["Fac"]


def _ramp(nt, fac, stops):
    """stops: [(pos, (r,g,b,a)), ...]; returns colour output."""
    r = nt.nodes.new("ShaderNodeValToRGB")
    els = r.color_ramp.elements
    els[0].position, els[0].color = stops[0]
    els[1].position, els[1].color = stops[-1]
    for pos, col in stops[1:-1]:
        e = els.new(pos)
        e.color = col
    nt.links.new(fac, r.inputs["Fac"])
    return r.outputs["Color"]


def _math(nt, op: str, a, b=None, clamp: bool = False):
    m = nt.nodes.new("ShaderNodeMath")
    m.operation = op
    m.use_clamp = clamp
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            m.inputs[i].default_value = v
        else:
            nt.links.new(v, m.inputs[i])
    return m.outputs["Value"]


def _mix(nt, fac, a, b):
    m = nt.nodes.new("ShaderNodeMix")
    m.data_type = "RGBA"
    for slot, v in (("Factor", fac), ("A", a), ("B", b)):
        sock = m.inputs[slot] if slot == "Factor" else m.inputs[6 if slot == "A" else 7]
        if isinstance(v, (int, float)):
            sock.default_value = v
        elif isinstance(v, tuple):
            sock.default_value = v
        else:
            nt.links.new(v, sock)
    return m.outputs[2]


def _edge_mask(nt, radius: float = 0.012, gain: float = 6.0):
    """Convex-edge mask from the Bevel node (Cycles)."""
    bev = nt.nodes.new("ShaderNodeBevel")
    bev.inputs["Radius"].default_value = radius
    bev.samples = 6
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    nt.links.new(bev.outputs["Normal"], dot.inputs[0])
    nt.links.new(geo.outputs["Normal"], dot.inputs[1])
    inv = _math(nt, "SUBTRACT", 1.0, dot.outputs["Value"])
    return _math(nt, "MULTIPLY", inv, gain, clamp=True), bev.outputs["Normal"]


def _cavity(nt, distance: float = 0.06):
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.only_local = True
    ao.samples = 8
    ao.inputs["Distance"].default_value = distance
    return _math(nt, "SUBTRACT", 1.0, ao.outputs["AO"])  # 1 in creases


def _bump(nt, height, strength: float, distance: float = 0.02, normal=None):
    b = nt.nodes.new("ShaderNodeBump")
    b.inputs["Strength"].default_value = strength
    b.inputs["Distance"].default_value = distance
    nt.links.new(height, b.inputs["Height"])
    if normal is not None:
        nt.links.new(normal, b.inputs["Normal"])
    return b.outputs["Normal"]


def metal(name: str, base: str, edge: str, cavity: str, rough: float = 0.4, noise_scale: float = 18.0,
          scratches: float = 0.25, bevel: float = 0.012):
    key = ("metal", name)
    if key in _cache:
        return _cache[key]
    m, nt, bsdf = _new(name)
    vec = _coords(nt, 1.0)
    n1 = _noise(nt, vec, noise_scale)
    n2 = _noise(nt, vec, noise_scale * 6, 4, 0.7)
    edge_f, bev_n = _edge_mask(nt, bevel)
    cav = _cavity(nt)
    col = _mix(nt, _math(nt, "MULTIPLY", n1, 0.5), lin(base), lin(cavity))
    col = _mix(nt, edge_f, col, lin(edge))
    col = _mix(nt, _math(nt, "MULTIPLY", cav, 0.85, clamp=True), col, lin(cavity))
    nt.links.new(col, bsdf.inputs["Base Color"])
    bsdf.inputs["Metallic"].default_value = 1.0
    r = _math(nt, "ADD", rough, _math(nt, "MULTIPLY", _math(nt, "SUBTRACT", n2, 0.5), scratches))
    r = _math(nt, "SUBTRACT", r, _math(nt, "MULTIPLY", edge_f, 0.18), clamp=True)
    nt.links.new(r, bsdf.inputs["Roughness"])
    nt.links.new(_bump(nt, n2, 0.12, 0.01, bev_n), bsdf.inputs["Normal"])
    _cache[key] = m
    return m


def dielectric(name: str, base: str, dark: str, rough: float = 0.7, noise_scale: float = 10.0,
               bump: float = 0.25, edge: str | None = None, pattern: str = "noise", bevel: float = 0.01,
               sheen: float = 0.0, cavity_dark: float = 0.7, pattern_scale: float = 1.0):
    """Leather, wood, bone, cloth, stone: base/dark colour breakup + optional lighter worn edges."""
    key = ("diel", name)
    if key in _cache:
        return _cache[key]
    m, nt, bsdf = _new(name)
    vec = _coords(nt, 1.0)
    if pattern == "wood":
        w = nt.nodes.new("ShaderNodeTexWave")
        w.wave_type = "BANDS"
        w.bands_direction = "Z"
        w.inputs["Scale"].default_value = 6.0 * pattern_scale
        w.inputs["Distortion"].default_value = 9.0
        w.inputs["Detail"].default_value = 4.0
        nt.links.new(vec, w.inputs["Vector"])
        fac = w.outputs["Fac"]
        hgt = fac
    elif pattern == "leather":
        v = nt.nodes.new("ShaderNodeTexVoronoi")
        v.feature = "DISTANCE_TO_EDGE"
        v.inputs["Scale"].default_value = 90.0 * pattern_scale
        nt.links.new(vec, v.inputs["Vector"])
        fac = _noise(nt, vec, noise_scale, 6, 0.65)
        hgt = _math(nt, "POWER", v.outputs["Distance"], 0.5)
    elif pattern == "cloth":
        w1 = nt.nodes.new("ShaderNodeTexWave")
        w1.inputs["Scale"].default_value = 120.0 * pattern_scale
        w1.bands_direction = "X"
        nt.links.new(vec, w1.inputs["Vector"])
        w2 = nt.nodes.new("ShaderNodeTexWave")
        w2.inputs["Scale"].default_value = 120.0 * pattern_scale
        w2.bands_direction = "Z"
        nt.links.new(vec, w2.inputs["Vector"])
        hgt = _math(nt, "MULTIPLY", w1.outputs["Fac"], w2.outputs["Fac"])
        fac = _noise(nt, vec, noise_scale, 5, 0.6)
    elif pattern == "chain":
        v = nt.nodes.new("ShaderNodeTexVoronoi")
        v.feature = "DISTANCE_TO_EDGE"
        v.voronoi_dimensions = "3D"
        v.inputs["Scale"].default_value = 70.0 * pattern_scale
        v.inputs["Randomness"].default_value = 0.0
        nt.links.new(vec, v.inputs["Vector"])
        hgt = _math(nt, "SUBTRACT", 1.0, _math(nt, "MULTIPLY", v.outputs["Distance"], 6.0, clamp=True))
        fac = _noise(nt, vec, noise_scale)
    else:
        fac = _noise(nt, vec, noise_scale, 6, 0.6)
        hgt = _noise(nt, vec, noise_scale * 5, 6, 0.7)
    col = _mix(nt, fac, lin(base), lin(dark))
    edge_f, bev_n = _edge_mask(nt, bevel, 4.0)
    if edge:
        col = _mix(nt, _math(nt, "MULTIPLY", edge_f, 0.8), col, lin(edge))
    cav = _cavity(nt)
    col = _mix(nt, _math(nt, "MULTIPLY", cav, cavity_dark, clamp=True), col, lin(P.CORE["soot_900"]))
    nt.links.new(col, bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = 0.0
    if sheen > 0:
        bsdf.inputs["Sheen Weight"].default_value = sheen
    nt.links.new(_bump(nt, hgt, bump, 0.01, bev_n), bsdf.inputs["Normal"])
    _cache[key] = m
    return m


def glow(name: str, color: str, strength: float = 6.0, core: str | None = None, transmission: float = 0.0):
    """Ember glass, gem cores, glowing liquid: emissive with a brighter core towards the facing normal."""
    key = ("glow", name)
    if key in _cache:
        return _cache[key]
    m, nt, bsdf = _new(name)
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.2
    # accent colour dominates; only the centre facing the camera heats towards the core colour
    hot = _math(nt, "POWER", _math(nt, "SUBTRACT", 1.0, lw.outputs["Facing"]), 6.0)
    c = _mix(nt, _math(nt, "MULTIPLY", hot, 0.45, clamp=True), lin(color), lin(core or P.CORE["bone_100"]))
    nt.links.new(c, bsdf.inputs["Base Color"])
    nt.links.new(c, bsdf.inputs["Emission Color"])
    s = _math(nt, "MULTIPLY", _math(nt, "ADD", 0.35, _math(nt, "MULTIPLY", hot, 0.65)), strength * 0.35)
    nt.links.new(s, bsdf.inputs["Emission Strength"])
    bsdf.inputs["Roughness"].default_value = 0.15
    bsdf.inputs["Coat Weight"].default_value = 0.6
    if transmission > 0:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    _cache[key] = m
    return m


def glass(name: str, tint: str = "#9fb0a8", rough: float = 0.05):
    key = ("glass", name)
    if key in _cache:
        return _cache[key]
    m, nt, bsdf = _new(name)
    bsdf.inputs["Base Color"].default_value = lin(tint)
    bsdf.inputs["Transmission Weight"].default_value = 0.85
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["IOR"].default_value = 1.45
    bsdf.inputs["Coat Weight"].default_value = 0.4
    _cache[key] = m
    return m


def sigil(name: str, image_path: str, stone: str, dark: str, glow_hex: str, strength: float = 5.0):
    """Rune stone with an engraved emissive sigil: the image's luminance is the engraving mask (UV = front)."""
    key = ("sigil", name)
    if key in _cache:
        return _cache[key]
    m, nt, bsdf = _new(name)
    vec = _coords(nt, 1.0)
    img = nt.nodes.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(image_path, check_existing=True)
    img.image.colorspace_settings.name = "Non-Color"
    img.extension = "CLIP"
    uv = nt.nodes.new("ShaderNodeUVMap")
    nt.links.new(uv.outputs["UV"], img.inputs["Vector"])
    mask = img.outputs["Color"]
    fac = _noise(nt, vec, 9.0, 6, 0.6)
    col = _mix(nt, fac, lin(stone), lin(dark))
    edge_f, bev_n = _edge_mask(nt, 0.015, 4.0)
    col = _mix(nt, _math(nt, "MULTIPLY", edge_f, 0.6), col, lin(P.CORE["ash_300"]))
    bw = nt.nodes.new("ShaderNodeRGBToBW")
    nt.links.new(mask, bw.inputs["Color"])
    col = _mix(nt, bw.outputs["Val"], col, lin(glow_hex))
    nt.links.new(col, bsdf.inputs["Base Color"])
    nt.links.new(col, bsdf.inputs["Emission Color"])
    nt.links.new(_math(nt, "MULTIPLY", bw.outputs["Val"], strength * 0.5), bsdf.inputs["Emission Strength"])
    bsdf.inputs["Roughness"].default_value = 0.8
    hgt = _math(nt, "ADD", _noise(nt, vec, 40.0, 6, 0.7), _math(nt, "MULTIPLY", bw.outputs["Val"], -2.0))
    nt.links.new(_bump(nt, hgt, 0.35, 0.01, bev_n), bsdf.inputs["Normal"])
    _cache[key] = m
    return m


def library() -> dict:
    """The shared icon materials (STYLE_GUIDE §4)."""
    C = P.CORE
    return {
        "bronze": metal("I_Bronze", "#8a6436", "#d8b37a", C["verdigris_500"], 0.42),
        "bronze_dark": metal("I_BronzeDark", "#5c4022", "#b8915a", "#2e3a30", 0.5),
        "gold": metal("I_Gold", "#c9952f", "#ffe1a0", "#5a3d12", 0.3),
        "iron": metal("I_Iron", "#4a4c52", "#c9c7c0", "#15140f", 0.45),
        "iron_dark": metal("I_IronDark", "#2c2d31", "#9a9890", "#0d0c0a", 0.5),
        "steel": metal("I_Steel", "#8d9096", "#f2efe6", "#2a2a2c", 0.28, scratches=0.15),
        "rust": metal("I_Rust", "#5a4030", "#b08a6a", "#2a1408", 0.75, scratches=0.4),
        "silver": metal("I_Silver", "#a8a8ac", "#ffffff", "#3a3a40", 0.25),
        "leather": dielectric("I_Leather", "#4a2f1d", "#22140b", 0.62, pattern="leather", edge="#7a5638",
                              bump=0.35),
        "leather_dark": dielectric("I_LeatherDark", "#2e1d13", "#120b07", 0.6, pattern="leather", edge="#5a4030",
                                   bump=0.35),
        "leather_red": dielectric("I_LeatherRed", "#5a1a16", "#26090a", 0.6, pattern="leather", edge="#8a3a2c",
                                  bump=0.3),
        "wood": dielectric("I_Wood", "#5a3c24", "#2a1a0e", 0.65, pattern="wood", edge="#8a6a48", bump=0.3),
        "wood_char": dielectric("I_WoodChar", "#2a1d14", "#0d0907", 0.8, pattern="wood", edge="#5a4232", bump=0.45),
        "wood_pale": dielectric("I_WoodPale", "#7a5c3c", "#3e2c1c", 0.6, pattern="wood", edge="#b09070", bump=0.25),
        "bone": dielectric("I_Bone", "#cfc2a4", "#8a7a5c", 0.55, noise_scale=6.0, edge="#efe7d6", bump=0.2,
                           cavity_dark=0.85),
        "cloth_crimson": dielectric("I_ClothCrimson", "#7a1419", "#3a080b", 0.9, pattern="cloth", bump=0.2,
                                    sheen=0.4, edge="#a8343a"),
        "cloth_dark": dielectric("I_ClothDark", "#2a2622", "#100e0c", 0.9, pattern="cloth", bump=0.2, sheen=0.4,
                                 edge="#4a443c"),
        "cloth_robe": dielectric("I_ClothRobe", "#3a2a4a", "#160f1c", 0.85, pattern="cloth", bump=0.2, sheen=0.5,
                                 edge="#6a5480"),
        "cloth_linen": dielectric("I_Linen", "#8a7a60", "#4a3e2e", 0.9, pattern="cloth", bump=0.2, sheen=0.3),
        "chain": dielectric("I_Chain", "#5a5c62", "#1a1a1c", 0.4, pattern="chain", bump=0.9, edge="#c9c7c0"),
        "stone": dielectric("I_Stone", "#5e554a", "#2a241e", 0.85, noise_scale=8.0, edge="#8c8478", bump=0.5),
        "stone_dark": dielectric("I_StoneDark", "#3a332b", "#14110e", 0.85, noise_scale=8.0, edge="#5e554a",
                                 bump=0.5),
        "ash": dielectric("I_Ash", "#7a7268", "#3a342e", 0.95, noise_scale=14.0, edge="#b0a898", bump=0.6),
        "rope": dielectric("I_Rope", "#7a6040", "#3a2a18", 0.9, pattern="cloth", pattern_scale=0.5, bump=0.5),
        "string": dielectric("I_String", "#b0a080", "#6a5a40", 0.8),
        "wax": dielectric("I_Wax", "#7a1419", "#3a080b", 0.35, noise_scale=5.0, bump=0.1),
        "cork": dielectric("I_Cork", "#7a5a38", "#3a2a18", 0.9, noise_scale=30.0, bump=0.6),
        "fur": dielectric("I_Fur", "#5a4a3a", "#2a2018", 0.95, noise_scale=40.0, bump=0.8, sheen=0.6),
        "parchment": dielectric("I_Parchment", "#b8a582", "#6a5a40", 0.85, noise_scale=6.0, bump=0.15),
        "dark": dielectric("I_Dark", "#050404", "#000000", 0.9, bump=0.0),
        "glass": glass("I_Glass"),
        "ember": glow("I_Ember", P.DAMAGE["fire"], 8.0, P.CORE["ember_300"]),
        "fire": glow("I_Fire", P.DAMAGE["fire"], 6.0),
        "cold": glow("I_Cold", P.DAMAGE["cold"], 5.0, "#e8f6ff"),
        "lightning": glow("I_Lightning", P.DAMAGE["lightning"], 6.0, "#fffbe0"),
        "chaos": glow("I_Chaos", P.DAMAGE["chaos"], 6.0, "#f0dcff"),
        "life": glow("I_Life", "#d0101a", 3.0, "#ff6a5a"),
        "mana": glow("I_Mana", "#2a5aff", 3.0, "#9ab8ff"),
        "soul": glow("I_Soul", "#7fe8e0", 4.0, "#e8fffc"),
        "gold_glow": glow("I_GoldGlow", "#ffa424", 5.0, "#ffe2a0"),
        "verdigris_glow": glow("I_VerdGlow", "#2fc88a", 5.0, "#c8ffe4"),
        "pale_glow": glow("I_PaleGlow", "#c8c0ff", 3.0, "#ffffff"),
        # FP-10h: the Sunken Crown uniques
        "coral": dielectric("I_Coral", "#c0483c", "#5a1a16", 0.7, noise_scale=12.0, edge="#f08a78", bump=0.6),
        "pearl": dielectric("I_Pearl", "#e8e4dc", "#a8a49c", 0.25, noise_scale=4.0, edge="#ffffff", bump=0.05),
    }
