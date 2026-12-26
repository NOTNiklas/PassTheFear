"""Ashmark ground textures (VS-01k) -> assets/environment/ground/T_Ground_<id>_{C,N[,E]}.png.

Seamless 512 px tiles for one 8 x 8 m patch of ground (64 px per metre). All noise is periodic
(FFT noise and wrapped Voronoi), so the tiles repeat without seams. Each ground has a height field
that drives both the colour (cavities darker) and the normal map. Run:
    .tools/bvenv/bin/python blender/environment/build_ground.py

Grounds (ids used by GroundKit and LayoutGround):
    ash      grey ash with soot, charcoal chunks and drifts (Cinder Fields)
    scorch   burned grass: dry and charred tufts over dark earth
    dirt     packed earth road with gravel
    cobble   worn cobblestones with dirt in the joints (village square, keep)
    embers   cracked ash with glowing seams (ember pit; has an emission map)
    gravel   dark mine floor: rock chips and grit
    macro    (not a ground) the shader's 64 m anti-tiling map: brightness, blend weight, detail
Bloodwood (FP-09b, REGION_BLOODWOOD.md §8.1):
    moss       dark forest-floor moss with blood-red leaf litter and twigs
    bloodsoil  dark red-brown earth with root threads
    bog        black wet mud with standing water and reed litter (low roughness in GroundKit)
    sap        clotted red sap pools (has a faint emission map)
    flesh      the Hollow Root floor: wood turned to flesh, ridged with veins (emission map)
The Sunken Crown (FP-10c, REGION_SUNKEN_CROWN.md §7):
    wetstone   drowned flagstones, sea-stained, with silt in the joints and standing water
    tidesand   rippled grey tidal sand with shell grit
    kelpmat    stranded kelp and wrack lying over wet sand
    shallows   a film of shallow water over sand (glossy in GroundKit)
The Ember Waste (FP-11b, REGION_EMBER_WASTE.md §8.1):
    dunesand   wind-rippled ochre dune sand with darker grit in the troughs
    basalt     dark volcanic rock, cracked into hexagonal column tops, dusted with sand
    lavacrust  cracked black lava crust with glowing seams (has an emission map)
The City of Echoes (FP-12b, REGION_CITY_OF_ECHOES.md §8.1):
    citycobble granite street setts in bent running bond
    marble     veined marble slabs with slate corner squares
    dust       grey settled dust with half-buried pages
The Rift (FP-13b, REGION_THE_RIFT.md §8.1):
    voidrock    blue-black rock plates split by fissures, a few lit by violet light from below (emission map)
    riftcrystal void rock studded with magenta and ice-blue crystal facets (emission map)
    starfield   the abyss edge: black depth with drifting nebula and stars (emission map)
The Heart Beneath the World (FP-14b, REGION_HEART_BENEATH.md §8.1):
    ashvein     dark primeval stone plates, drifts of grey ash, thin veins of ash-blood glowing through (emission map)
    fossilbed   pale fossil strata: bands of ash-grey stone with bones and shells pressed flat in them
With arguments, only the named grounds are written:  build_ground.py moss bog
"""
import math
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "assets", "environment", "ground")
N = 512


# ----------------------------------------------------------------------------- noise
def fbm(seed, falloff=1.6, stretch=(1.0, 1.0), lo=0):
    """Tileable fractal noise in [0, 1] (1/f^falloff spectrum). `lo` removes the lowest bands."""
    rng = np.random.default_rng(seed)
    fx = np.fft.fftfreq(N)[:, None] * stretch[0]
    fy = np.fft.rfftfreq(N)[None, :] * stretch[1]
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    amp = 1.0 / np.power(f, falloff)
    amp[0, 0] = 0.0
    if lo > 0:
        amp[f < lo / N] = 0.0
    spec = amp * np.exp(1j * rng.uniform(0, 2 * np.pi, amp.shape))
    img = np.fft.irfft2(spec, s=(N, N))
    img -= img.min()
    return img / max(img.max(), 1e-6)


def voronoi(seed, cells, jitter=0.85):
    """Wrapped Voronoi on a cells x cells grid: (F1, F2, cell id) per pixel, distances in cell units."""
    rng = np.random.default_rng(seed)
    pts = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells), indexing="ij"), -1)
           + 0.5 + (rng.random((cells, cells, 2)) - 0.5) * jitter)
    yy, xx = np.mgrid[0:N, 0:N] * (cells / N)
    f1 = np.full((N, N), 9.0)
    f2 = np.full((N, N), 9.0)
    cid = np.zeros((N, N), dtype=np.int64)
    cy, cx = np.floor(yy).astype(int), np.floor(xx).astype(int)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            gy, gx = cy + dy, cx + dx
            p = pts[gy % cells, gx % cells]
            py = p[..., 0] + (gy - gy % cells)
            px = p[..., 1] + (gx - gx % cells)
            d = np.sqrt((yy - py) ** 2 + (xx - px) ** 2)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            cid = np.where(closer, (gy % cells) * cells + (gx % cells), cid)
            f1 = np.where(closer, d, f1)
    return f1, f2, cid


def speckle(seed, count, radius_px, soft=True):
    """Tileable round speckles (pebbles, chunks): returns a [0, 1] bump field."""
    rng = np.random.default_rng(seed)
    out = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    for _ in range(count):
        cy, cx = rng.uniform(0, N, 2)
        r = radius_px * rng.uniform(0.5, 1.4)
        dy = (yy - cy + N / 2) % N - N / 2
        dx = (xx - cx + N / 2) % N - N / 2
        d = np.sqrt(dy * dy + dx * dx) / r
        bump = np.clip(1.0 - d * d, 0.0, 1.0) if soft else (d < 1.0).astype(float)
        out = np.maximum(out, bump * rng.uniform(0.6, 1.0))
    return out


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def col(rgb):
    return np.array(rgb, dtype=float)[None, None, :]


# ----------------------------------------------------------------------------- output
def save(name, rgb, srgb=True):
    rgb = np.clip(rgb, 0.0, 1.0)
    if srgb:
        rgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(rgb, 1 / 2.4) - 0.055)
    rgba = np.concatenate([rgb, np.ones_like(rgb[..., :1])], -1)[::-1]  # Blender images are bottom-up
    img = bpy.data.images.new(name, N, N, alpha=False)
    img.pixels.foreach_set(np.ascontiguousarray(rgba, dtype=np.float32).ravel())
    img.filepath_raw = os.path.join(OUT, name + ".png")
    img.file_format = "PNG"
    img.save()
    print("wrote", img.filepath_raw)


def normal_from(h, strength):
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    nx, ny = -gx * strength, gy * strength
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5


def write(gid, albedo, height, strength, emission=None):
    save("T_Ground_%s_C" % gid, albedo)
    save("T_Ground_%s_N" % gid, normal_from(height, strength), srgb=False)
    if emission is not None:
        save("T_Ground_%s_E" % gid, emission)


# ----------------------------------------------------------------------------- grounds
def ash():
    low = fbm(1, 2.0, lo=2)
    mid = fbm(2, 1.6, lo=3)
    fine = fbm(3, 0.8)
    drift = np.clip((low - 0.4) * 2.0, 0, 1)  # pale wind-blown ash drifts
    soot = np.clip((fbm(4, 1.6, lo=4) - 0.6) * 3.0, 0, 1)
    chunks = speckle(5, 260, 3.5)
    pebbles = speckle(6, 120, 2.2)
    h = 0.35 * low + 0.25 * mid + 0.1 * fine + 0.25 * chunks + 0.15 * pebbles
    c = lerp(col((0.15, 0.142, 0.135)), col((0.29, 0.28, 0.27)), drift)
    c = lerp(c, col((0.12, 0.11, 0.1)), soot * 0.6)
    c = lerp(c, col((0.06, 0.055, 0.05)), np.clip(chunks * 1.4, 0, 1))
    c = lerp(c, col((0.24, 0.22, 0.2)), np.clip(pebbles * 1.2, 0, 1) * (1 - chunks))
    c *= (0.82 + 0.3 * fine)[..., None]
    c *= (0.8 + 0.25 * mid)[..., None]
    write("ash", c, h, 9.0)


def scorch():
    earth = fbm(11, 1.7, lo=2)
    fine = fbm(12, 0.7)
    alive = np.clip((fbm(13, 1.8, lo=3) - 0.35) * 2.5, 0, 1)  # where the grass survived
    tuft = fbm(14, 0.55, (1.0, 1.0), lo=40)  # high-frequency tufts
    blades = np.clip((tuft - 0.5) * 5.0, 0, 1) * alive
    char = np.clip((fbm(15, 1.4, lo=3) - 0.5) * 3.0, 0, 1)
    h = 0.3 * earth + 0.45 * blades + 0.1 * fine
    c = lerp(col((0.13, 0.1, 0.075)), col((0.2, 0.15, 0.1)), earth)
    grass = lerp(col((0.4, 0.33, 0.17)), col((0.07, 0.06, 0.05)), char)
    c = lerp(c, grass, blades)
    flecks = np.clip((fbm(16, 0.9, lo=24) - 0.72) * 5, 0, 1)
    c = lerp(c, col((0.3, 0.29, 0.28)), flecks * (1 - blades))  # ash flecks
    c *= (0.8 + 0.35 * fine)[..., None]
    write("scorch", c, h, 8.0)


def dirt():
    low = fbm(21, 2.0, lo=2)
    mid = fbm(22, 1.4)
    fine = fbm(23, 0.75)
    gravel = speckle(24, 420, 2.6)
    stones = speckle(25, 60, 5.0)
    damp = np.clip((fbm(26, 1.8, lo=3) - 0.58) * 2.5, 0, 1)
    h = 0.25 * low + 0.2 * mid + 0.1 * fine + 0.3 * gravel + 0.4 * stones
    c = lerp(col((0.19, 0.145, 0.1)), col((0.27, 0.215, 0.155)), mid)
    c = lerp(c, col((0.12, 0.09, 0.065)), damp * 0.6)
    c = lerp(c, col((0.26, 0.24, 0.215)), np.clip(gravel * 1.3, 0, 1))
    c = lerp(c, col((0.21, 0.2, 0.19)), np.clip(stones * 1.5, 0, 1))
    c *= (0.82 + 0.3 * fine)[..., None]
    write("dirt", c, h, 8.0)


def cobble():
    f1, f2, cid = voronoi(31, 16, 0.95)
    edge = f2 - f1  # 0 at the joints
    stone = np.clip(edge * 3.2, 0, 1) ** 0.6  # rounded shoulders into the joints
    dome = np.clip(1.0 - (f1 * 1.1) ** 2, 0, 1)
    chips = np.clip((fbm(36, 0.7, lo=30) - 0.62) * 4, 0, 1)  # chipped edges and pits
    rng = np.random.default_rng(32)
    tint = rng.uniform(0.75, 1.15, 16 * 16)[cid]
    warm = rng.uniform(0.0, 1.0, 16 * 16)[cid]
    fine = fbm(33, 0.8)
    wear = fbm(34, 1.5)
    soot = np.clip((fbm(35, 1.6, lo=3) - 0.6) * 2.5, 0, 1)
    h = stone * (0.45 + 0.45 * dome) + 0.08 * fine - 0.12 * chips * stone
    c = lerp(col((0.2, 0.195, 0.19)), col((0.25, 0.22, 0.185)), warm) * tint[..., None]
    c *= (0.85 + 0.25 * wear)[..., None] * (0.85 + 0.25 * fine)[..., None]
    joint = col((0.075, 0.06, 0.045)) * (0.8 + 0.4 * fine)[..., None]
    c = lerp(joint, c, stone)
    c = lerp(c, col((0.13, 0.12, 0.11)), chips * stone * 0.5)
    c = lerp(c, col((0.08, 0.075, 0.07)), soot * 0.5)
    write("cobble", c, h, 14.0)


def embers():
    low = fbm(41, 1.8, lo=2)
    fine = fbm(42, 0.8)
    crack = np.abs(fbm(43, 1.35) - 0.5)
    crack2 = np.abs(fbm(44, 1.2) - 0.5)
    seam = np.clip(1.0 - np.minimum(crack, crack2 * 1.3) / 0.018, 0, 1)
    glow = np.clip(1.0 - np.minimum(crack, crack2 * 1.3) / 0.045, 0, 1) ** 2.5
    heat = np.clip((low - 0.45) * 2.5, 0, 1)
    h = 0.5 * low + 0.15 * fine - 0.45 * seam
    c = lerp(col((0.05, 0.045, 0.042)), col((0.14, 0.13, 0.12)), fine * 0.6 + low * 0.4)
    c = lerp(c, col((0.55, 0.2, 0.05)), seam * heat)
    e = col((1.0, 0.3, 0.04)) * (glow * heat)[..., None] * 0.7 + col((1.0, 0.62, 0.2)) * (seam * heat)[..., None] * 0.5
    write("embers", c, h, 9.0, e)


def gravel():
    f1, f2, cid = voronoi(51, 64, 0.9)
    chip = np.clip((f2 - f1) * 6.0, 0, 1)
    rng = np.random.default_rng(52)
    tint = rng.uniform(0.7, 1.2, 64 * 64)[cid]
    low = fbm(53, 1.8, lo=3)
    fine = fbm(54, 0.8)
    grit = np.clip((fbm(55, 0.6, lo=60) - 0.5) * 3, 0, 1)
    h = chip * (0.5 + 0.3 * np.clip(1 - f1, 0, 1)) + 0.2 * low + 0.1 * grit
    c = col((0.13, 0.122, 0.115)) * tint[..., None]
    c = lerp(col((0.07, 0.06, 0.055)), c, chip)
    c = lerp(c, col((0.25, 0.2, 0.15)), np.clip((low - 0.6) * 2.5, 0, 1) * 0.5)  # rust-brown dust
    c *= (0.8 + 0.35 * fine)[..., None]
    write("gravel", c, h, 11.0)


def macro():
    """Grey anti-tiling map for the ground shader, sampled at 1/8 of the detail rate (one tile = 64 m):
    R = broad brightness variation, G = blend weight between the two rotated detail samples."""
    r = fbm(61, 2.0)
    g = np.clip((fbm(62, 1.7) - 0.5) * 2.2 + 0.5, 0, 1)
    b = fbm(63, 1.2, lo=6)
    save("T_Ground_macro", np.stack([r, g, b], -1), srgb=False)


# ----------------------------------------------------------------------------- Bloodwood (FP-09b)
def moss():
    low = fbm(71, 1.9, lo=2)
    mid = fbm(72, 1.4)
    fine = fbm(73, 0.7)
    clump = np.clip((fbm(74, 0.9, lo=20) - 0.45) * 3.0, 0, 1)  # cushion moss
    leaves = speckle(75, 520, 3.0)
    twigs = np.clip(1.0 - np.abs(fbm(76, 1.1, (6.0, 1.0)) - 0.5) / 0.02, 0, 1) * np.clip((fbm(77, 1.6) - 0.55) * 4, 0, 1)
    h = 0.3 * low + 0.35 * clump + 0.15 * fine + 0.2 * leaves + 0.25 * twigs
    c = lerp(col((0.035, 0.05, 0.025)), col((0.075, 0.1, 0.04)), clump)
    c = lerp(c, col((0.06, 0.045, 0.03)), np.clip((0.5 - low) * 2.0, 0, 1) * 0.6)  # bare earth between
    c = lerp(c, col((0.2, 0.03, 0.03)), np.clip(leaves * 1.3, 0, 1) * np.clip((mid - 0.35) * 2, 0, 1))  # red litter
    c = lerp(c, col((0.09, 0.05, 0.035)), twigs)
    c *= (0.82 + 0.3 * fine)[..., None]
    write("moss", c, h, 9.0)


def bloodsoil():
    low = fbm(81, 2.0, lo=2)
    mid = fbm(82, 1.4)
    fine = fbm(83, 0.75)
    roots = np.clip(1.0 - np.abs(fbm(84, 1.3) - 0.5) / 0.012, 0, 1)
    roots2 = np.clip(1.0 - np.abs(fbm(85, 1.5) - 0.5) / 0.008, 0, 1)
    clods = speckle(86, 200, 3.5)
    wet = np.clip((fbm(87, 1.8, lo=3) - 0.6) * 2.5, 0, 1)
    h = 0.3 * low + 0.2 * mid + 0.1 * fine + 0.35 * np.maximum(roots, roots2 * 0.7) + 0.2 * clods
    c = lerp(col((0.04, 0.022, 0.018)), col((0.075, 0.042, 0.032)), mid)
    c = lerp(c, col((0.025, 0.012, 0.011)), wet * 0.7)
    c = lerp(c, col((0.09, 0.055, 0.04)), np.clip(clods * 1.2, 0, 1))
    c = lerp(c, col((0.07, 0.025, 0.022)), np.maximum(roots, roots2 * 0.7))
    c *= (0.82 + 0.3 * fine)[..., None]
    write("bloodsoil", c, h, 8.0)


def bog():
    low = fbm(91, 2.1, lo=1)
    mid = fbm(92, 1.5)
    fine = fbm(93, 0.7)
    water = np.clip((low - 0.52) * 6.0, 0, 1)  # standing water in the low spots
    reeds = np.clip(1.0 - np.abs(fbm(94, 1.0, (1.0, 7.0)) - 0.5) / 0.015, 0, 1) * np.clip((mid - 0.5) * 3, 0, 1)
    scum = np.clip((fbm(95, 1.1, lo=12) - 0.55) * 3.0, 0, 1) * water
    h = 0.45 * (1 - low) + 0.15 * fine + 0.25 * reeds - 0.3 * water
    c = lerp(col((0.028, 0.026, 0.02)), col((0.05, 0.046, 0.032)), mid)
    c = lerp(c, col((0.015, 0.018, 0.014)), water)
    c = lerp(c, col((0.07, 0.1, 0.035)), scum * 0.8)
    c = lerp(c, col((0.09, 0.08, 0.04)), reeds * (1 - water))
    c *= (0.85 + 0.25 * fine)[..., None]
    write("bog", c, h, 7.0)


def sap():
    low = fbm(101, 1.9, lo=2)
    fine = fbm(102, 0.7)
    pool = np.clip((low - 0.42) * 4.0, 0, 1)
    skin = np.clip((fbm(103, 1.0, lo=10) - 0.5) * 3.0, 0, 1)  # clotted skin on the surface
    bubbles = speckle(104, 90, 2.0)
    h = 0.4 * low + 0.2 * skin + 0.2 * bubbles * pool + 0.1 * fine
    c = lerp(col((0.035, 0.014, 0.012)), col((0.13, 0.01, 0.014)), pool)
    c = lerp(c, col((0.12, 0.02, 0.02)), skin * pool * 0.7)
    c = lerp(c, col((0.2, 0.03, 0.03)), bubbles * pool)
    c *= (0.85 + 0.25 * fine)[..., None]
    e = col((0.5, 0.02, 0.03)) * (np.clip((low - 0.6) * 3, 0, 1) * (1 - skin) * 0.25)[..., None]
    write("sap", c, h, 6.0, e)


def flesh():
    f1, f2, cid = voronoi(111, 5, 0.95)
    warp = fbm(116, 1.6)
    ridge = np.clip((f2 - f1) * 1.6 + (warp - 0.5) * 0.6, 0, 1) ** 0.7  # soft, uneven lobes
    low = fbm(112, 1.8, lo=2)
    fine = fbm(113, 0.7)
    folds = np.clip(1.0 - np.abs(fbm(117, 1.5, (3.0, 1.0)) - 0.5) / 0.03, 0, 1) * 0.6  # wrinkles
    vein = np.clip(1.0 - np.abs(fbm(114, 1.3) - 0.5) / 0.01, 0, 1)
    vein2 = np.clip(1.0 - np.abs(fbm(115, 1.2) - 0.5) / 0.006, 0, 1)
    h = 0.35 * ridge + 0.25 * low + 0.1 * fine + 0.2 * np.maximum(vein, vein2) - 0.15 * folds
    c = lerp(col((0.045, 0.016, 0.015)), col((0.11, 0.042, 0.036)), ridge * 0.6 + low * 0.4)
    c = lerp(c, col((0.03, 0.01, 0.01)), folds)
    c = lerp(c, col((0.22, 0.03, 0.045)), np.maximum(vein, vein2 * 0.8))
    c *= (0.85 + 0.25 * fine)[..., None]
    e = col((0.9, 0.06, 0.1)) * (np.maximum(vein, vein2 * 0.6) * np.clip((low - 0.4) * 2, 0, 1) * 0.35)[..., None]
    write("flesh", c, h, 9.0, e)


# ----------------------------------------------------------------------------- the Sunken Crown (FP-10c)
def wetstone():
    f1, f2, cid = voronoi(121, 7, 0.75)
    edge = f2 - f1
    slab = np.clip(edge * 4.0, 0, 1) ** 0.5
    rng = np.random.default_rng(122)
    tint = rng.uniform(0.8, 1.15, 7 * 7)[cid]
    green = rng.uniform(0.0, 1.0, 7 * 7)[cid]
    low = fbm(123, 1.8, lo=2)
    fine = fbm(124, 0.8)
    stain = np.clip((fbm(125, 1.5, lo=3) - 0.45) * 2.5, 0, 1)  # verdigris and algae stains
    puddle = np.clip((low - 0.62) * 5.0, 0, 1)  # standing water in the low slabs
    cracks = np.clip(1.0 - np.abs(fbm(126, 1.3) - 0.5) / 0.008, 0, 1) * slab
    h = slab * (0.6 + 0.2 * low) + 0.08 * fine - 0.25 * cracks - 0.15 * puddle
    c = lerp(col((0.11, 0.13, 0.125)), col((0.15, 0.17, 0.16)), green) * tint[..., None]
    c = lerp(c, col((0.07, 0.12, 0.1)), stain * 0.55)
    c *= (0.85 + 0.25 * fine)[..., None]
    silt = col((0.06, 0.065, 0.055)) * (0.8 + 0.4 * fine)[..., None]
    c = lerp(silt, c, slab)
    c = lerp(c, col((0.04, 0.05, 0.05)), cracks * 0.8)
    c = lerp(c, col((0.035, 0.055, 0.06)), puddle * 0.75)
    write("wetstone", c, h, 10.0)


def tidesand():
    low = fbm(131, 2.0, lo=2)
    fine = fbm(132, 0.7)
    warp = fbm(133, 1.6)
    yy, xx = np.mgrid[0:N, 0:N] / N
    ripple = 0.5 + 0.5 * np.sin(2 * np.pi * (xx * 22 + yy * 6 + (warp - 0.5) * 2.5))  # wave ripples, whole cycles
    ripple = ripple ** 1.6
    grit = speckle(134, 380, 1.6)
    shells = speckle(135, 45, 3.2)
    damp = np.clip((fbm(136, 1.8, lo=3) - 0.5) * 2.5, 0, 1)
    h = 0.25 * low + 0.3 * ripple + 0.1 * fine + 0.2 * grit + 0.3 * shells
    c = lerp(col((0.2, 0.19, 0.16)), col((0.27, 0.255, 0.22)), ripple * 0.6 + fine * 0.4)
    c = lerp(c, col((0.12, 0.12, 0.11)), damp * 0.6)
    c = lerp(c, col((0.32, 0.3, 0.27)), np.clip(grit * 1.2, 0, 1) * 0.5)
    c = lerp(c, col((0.42, 0.36, 0.32)), np.clip(shells * 1.4, 0, 1))
    write("tidesand", c, h, 7.0)


def kelpmat():
    low = fbm(141, 1.9, lo=2)
    fine = fbm(142, 0.7)
    s1 = np.clip(1.0 - np.abs(fbm(143, 1.2, (5.0, 1.0)) - 0.5) / 0.1, 0, 1)
    s2 = np.clip(1.0 - np.abs(fbm(144, 1.2, (1.0, 4.0)) - 0.5) / 0.09, 0, 1)
    s3 = np.clip(1.0 - np.abs(fbm(145, 1.1, (3.0, 3.0)) - 0.5) / 0.07, 0, 1)
    strands = np.maximum(np.maximum(s1, s2 * 0.9), s3 * 0.8)
    cover = np.clip((fbm(146, 1.7, lo=2) - 0.2) * 2.2, 0, 1)
    k = strands * cover
    bladders = speckle(147, 120, 2.0) * k
    h = 0.2 * low + 0.45 * k + 0.2 * bladders + 0.08 * fine
    c = lerp(col((0.11, 0.105, 0.09)), col((0.16, 0.15, 0.125)), fine)  # wet sand beneath
    kc = lerp(col((0.035, 0.045, 0.015)), col((0.09, 0.08, 0.025)), np.clip(low * 1.3, 0, 1))
    c = lerp(c, kc, np.clip(k * 1.4, 0, 1))
    c = lerp(c, col((0.13, 0.1, 0.03)), bladders * 0.7)
    c *= (0.85 + 0.25 * fine)[..., None]
    write("kelpmat", c, h, 8.0)


def shallows():
    low = fbm(151, 2.0, lo=2)
    fine = fbm(152, 0.8)
    yy, xx = np.mgrid[0:N, 0:N] / N
    warp = fbm(153, 1.5)
    ripple = 0.5 + 0.5 * np.sin(2 * np.pi * (xx * 9 - yy * 14 + (warp - 0.5) * 3.0))
    ripple2 = 0.5 + 0.5 * np.sin(2 * np.pi * (xx * 17 + yy * 5 + (fbm(154, 1.5) - 0.5) * 3.0))
    bed = speckle(155, 160, 2.4)  # pebbles seen through the water
    h = 0.35 * ripple + 0.25 * ripple2 + 0.1 * fine  # the normal map is the water's surface
    depth = np.clip(low * 1.4 - 0.2, 0, 1)
    c = lerp(col((0.06, 0.085, 0.08)), col((0.025, 0.05, 0.06)), depth)
    c = lerp(c, col((0.09, 0.1, 0.09)), bed * (1 - depth) * 0.35)
    c = lerp(c, col((0.1, 0.14, 0.14)), np.clip((ripple * ripple2 - 0.7) * 3.0, 0, 1) * 0.35)  # glints
    c *= (0.9 + 0.2 * fine)[..., None]
    write("shallows", c, h, 3.0)


# ----------------------------------------------------------------------------- the Ember Waste (FP-11b)
def dunesand():
    low = fbm(161, 2.0, lo=2)
    fine = fbm(162, 0.7)
    warp = fbm(163, 1.7)
    yy, xx = np.mgrid[0:N, 0:N] / N
    ripple = 0.5 + 0.5 * np.sin(2 * np.pi * (xx * 18 + yy * 4 + (warp - 0.5) * 3.0))  # wind ripples, whole cycles
    crest = ripple ** 2.2
    trough = np.clip(1.0 - ripple * 1.6, 0, 1)
    grit = speckle(164, 420, 1.4)
    pebble = speckle(165, 40, 2.6)
    shade = np.clip((fbm(166, 1.8, lo=2) - 0.45) * 2.0, 0, 1)
    h = 0.3 * low + 0.35 * crest + 0.08 * fine + 0.1 * grit + 0.25 * pebble
    c = lerp(col((0.25, 0.165, 0.09)), col((0.35, 0.25, 0.14)), crest * 0.7 + fine * 0.3)
    c = lerp(c, col((0.18, 0.12, 0.07)), trough * 0.45)
    c = lerp(c, col((0.31, 0.21, 0.12)), shade * 0.35)
    c = lerp(c, col((0.18, 0.12, 0.08)), np.clip(grit * 1.2, 0, 1) * trough * 0.6)
    c = lerp(c, col((0.22, 0.17, 0.13)), np.clip(pebble * 1.5, 0, 1))
    c *= (0.9 + 0.18 * fine)[..., None]
    write("dunesand", c, h, 7.0)


def basalt():
    f1, f2, cid = voronoi(171, 9, 0.55)  # column tops: near-regular cells
    edge = f2 - f1
    top = np.clip(edge * 6.0, 0, 1) ** 0.6
    rng = np.random.default_rng(172)
    tint = rng.uniform(0.75, 1.2, 9 * 9)[cid]
    lift = rng.uniform(0.0, 1.0, 9 * 9)[cid]
    low = fbm(173, 1.8, lo=2)
    fine = fbm(174, 0.8)
    pits = speckle(175, 300, 1.3)  # vesicles
    sand = np.clip((fbm(176, 1.6, lo=3) - 0.6) * 3.0, 0, 1) * (1 - top * 0.85)
    h = top * (0.55 + 0.25 * lift) + 0.08 * fine - 0.18 * pits * top
    c = col((0.05, 0.047, 0.048)) * tint[..., None]
    c *= (0.8 + 0.35 * fine)[..., None]
    c = lerp(col((0.03, 0.028, 0.028)), c, top)
    c = lerp(c, col((0.02, 0.02, 0.02)), pits * 0.6 * top)
    c = lerp(c, col((0.22, 0.15, 0.085)), sand * 0.6)
    c = lerp(c, col((0.13, 0.1, 0.085)), np.clip((low - 0.6) * 2.0, 0, 1) * 0.4)
    write("basalt", c, h, 11.0)


def lavacrust():
    f1, f2, cid = voronoi(181, 11, 0.9)
    edge = f2 - f1
    plate = np.clip(edge * 5.0, 0, 1)
    seam = np.clip(1.0 - edge / 0.06, 0, 1)
    glow = np.clip(1.0 - edge / 0.085, 0, 1) ** 2.0
    low = fbm(182, 1.8, lo=2)
    fine = fbm(183, 0.8)
    rope = 0.5 + 0.5 * np.sin(fbm(184, 1.3, (1.0, 3.0)) * 60.0)  # ropy pahoehoe folds on the plates
    heat = np.clip((low - 0.3) * 1.8, 0.2, 1)
    rng = np.random.default_rng(185)
    plate_t = rng.uniform(0.7, 1.25, 11 * 11)[cid]
    h = plate * (0.6 + 0.12 * rope + 0.15 * low) + 0.06 * fine - 0.5 * seam
    c = col((0.05, 0.043, 0.04)) * plate_t[..., None] * (0.8 + 0.35 * fine + 0.15 * rope)[..., None]
    c = lerp(c, col((0.09, 0.07, 0.06)), np.clip((plate - 0.9) * 8, 0, 1) * 0.3)
    c = lerp(c, col((0.55, 0.15, 0.03)), seam * heat)
    e = col((1.0, 0.28, 0.03)) * (glow * heat)[..., None] * 0.8 + col((1.0, 0.6, 0.18)) * (seam * heat)[..., None] * 0.6
    write("lavacrust", c, h, 10.0, e)


def _setts(rows, cols, seed, offset=True, warp=0.0):
    """Running-bond rectangular cells (rows of setts or slabs, every other row offset by half a cell), tileable
    when `rows` is even: per pixel (distance to the nearest joint in cell-width units, cell id, position in the
    cell 0..1 as (fx, fy)). `warp` bends the rows and joints a little (hand-laid stone)."""
    yy, xx = np.mgrid[0:N, 0:N] / N
    if warp:
        yy = yy + (fbm(seed + 7, 1.6) - 0.5) * warp
        xx = xx + (fbm(seed + 8, 1.6) - 0.5) * warp
    ry = yy * rows
    row = np.floor(ry).astype(int)
    cx = xx * cols + (row % 2) * (0.5 if offset else 0.0)
    colm = np.floor(cx).astype(int) % cols
    row = row % rows
    fy = ry - np.floor(ry)
    fx = cx - np.floor(cx)
    d = np.minimum(np.minimum(fy, 1 - fy) * (cols / rows), np.minimum(fx, 1 - fx))
    return np.clip(d, 0, 1), row * cols + colm, fx, fy


def citycobble():
    """Ostravel's street setts: grey-blue granite blocks in bent running bond, each worn to its own dome and
    tilt, dark dust in the joints."""
    d, cid, fx, fy = _setts(20, 16, 241, warp=0.025)
    stone = np.clip(d * 7.0, 0, 1) ** 0.5
    rng = np.random.default_rng(242)
    n = 20 * 16
    tint = rng.uniform(0.7, 1.22, n)[cid]
    blue = rng.uniform(0.0, 1.0, n)[cid]
    tx, ty = rng.uniform(-1, 1, n)[cid], rng.uniform(-1, 1, n)[cid]
    dome = 1.0 - ((fx - 0.5) ** 2 + (fy - 0.5) ** 2) * 2.0
    tilt = (fx - 0.5) * tx + (fy - 0.5) * ty
    fine = fbm(243, 0.8)
    wear = fbm(244, 1.5)
    dust = np.clip((fbm(245, 1.7, lo=2) - 0.5) * 2.5, 0, 1)
    chips = np.clip((fbm(246, 0.7, lo=30) - 0.62) * 4, 0, 1)
    h = stone * (0.45 + 0.25 * dome + 0.12 * tilt) + 0.07 * fine - 0.14 * chips * stone
    c = lerp(col((0.135, 0.132, 0.135)), col((0.13, 0.135, 0.16)), blue) * tint[..., None]
    c *= (0.8 + 0.3 * fine)[..., None] * (0.88 + 0.16 * wear)[..., None] * (0.85 + 0.3 * np.clip(dome + tilt * 0.5, 0, 1))[..., None]
    joint = col((0.04, 0.04, 0.045)) * (0.8 + 0.4 * fine)[..., None]
    c = lerp(joint, c, stone)
    c = lerp(c, col((0.08, 0.08, 0.09)), chips * stone * 0.6)
    c = lerp(c, col((0.17, 0.165, 0.165)), dust * (1.0 - stone * 0.7) * 0.6)
    write("citycobble", c, h, 12.0)


def marble():
    """The Archive's floor: big slabs of pale grey veined marble, each cut from a different part of the block,
    small dark slate squares at the corners, dust in the joints."""
    d, cid, fx, fy = _setts(4, 4, 251, offset=False)
    slab = np.clip(d * 40.0, 0, 1)
    corner = ((np.minimum(fx, 1 - fx) < 0.14) & (np.minimum(fy, 1 - fy) < 0.14)).astype(float)
    rng = np.random.default_rng(258)
    tint = rng.uniform(0.85, 1.1, 16)[cid]
    flip = rng.integers(0, 2, 16)[cid]
    v1 = np.clip(1.0 - np.abs(fbm(253, 2.2, lo=1) - 0.5) / 0.02, 0, 1)  # bold veins
    v2 = np.clip(1.0 - np.abs(fbm(259, 1.8, lo=1) - 0.5) / 0.008, 0, 1)  # hairline veins
    v1b = np.clip(1.0 - np.abs(fbm(260, 2.2, lo=1) - 0.5) / 0.02, 0, 1)
    vein = np.where(flip == 1, v1, v1b)
    cloud = fbm(254, 1.6, lo=2)
    fine = fbm(255, 0.8)
    dust = np.clip((fbm(256, 1.7, lo=2) - 0.55) * 2.5, 0, 1)
    h = slab * 0.6 + 0.03 * fine - 0.06 * vein
    c = lerp(col((0.2, 0.198, 0.21)), col((0.27, 0.265, 0.275)), cloud) * tint[..., None]
    c = lerp(c, col((0.08, 0.075, 0.1)), np.clip(vein * 0.75 + v2 * 0.45, 0, 1))
    c = lerp(c, col((0.035, 0.035, 0.045)), corner)
    c *= (0.92 + 0.12 * fine)[..., None]
    c = lerp(c, col((0.025, 0.025, 0.03)), 1.0 - slab)
    c = lerp(c, col((0.17, 0.165, 0.16)), dust * 0.4)
    write("marble", c, h, 6.0)


def dust():
    """Ostravel's settled dust: fine grey powder drifted over everything, with scattered grit and lost pages."""
    low = fbm(261, 2.0, lo=2)
    fine = fbm(262, 0.7)
    drift = fbm(263, 1.7)
    grit = speckle(264, 380, 1.3)
    chips = speckle(265, 26, 3.0)
    rng = np.random.default_rng(266)
    pages = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    for _ in range(5):  # a few pale rectangles: torn pages half under the dust
        cy, cx = rng.uniform(0, N, 2)
        a = rng.uniform(0, np.pi)
        dy = (yy - cy + N / 2) % N - N / 2
        dx = (xx - cx + N / 2) % N - N / 2
        u = dx * np.cos(a) + dy * np.sin(a)
        v = -dx * np.sin(a) + dy * np.cos(a)
        pages = np.maximum(pages, ((np.abs(u) < 14) & (np.abs(v) < 19)).astype(float))
    pages *= np.clip((drift - 0.35) * 3, 0, 1)
    h = 0.4 * low + 0.25 * drift + 0.06 * fine + 0.1 * grit + 0.25 * chips + 0.04 * pages
    c = lerp(col((0.13, 0.128, 0.135)), col((0.21, 0.205, 0.21)), drift * 0.6 + fine * 0.4)
    c = lerp(c, col((0.09, 0.088, 0.1)), np.clip(grit * 1.2, 0, 1) * 0.5)
    c = lerp(c, col((0.17, 0.165, 0.175)), np.clip(chips * 1.5, 0, 1))
    c = lerp(c, col((0.25, 0.235, 0.2)), pages * 0.6)
    c *= (0.9 + 0.16 * fine)[..., None]
    write("dust", c, h, 6.0)


def voidrock():
    """The Rift's ground: blue-black rock broken into plates, each tilted and ridged on its own, fissures between
    them, a few fissures lit violet from the void below."""
    f1, f2, cid = voronoi(301, 5, 0.9)
    edge = f2 - f1
    plate = np.clip(edge * 5.0, 0, 1) ** 0.6
    rng = np.random.default_rng(302)
    tint = rng.uniform(0.7, 1.15, 25)[cid]
    lit = (rng.random(25) < 0.2)[cid].astype(float)
    g1, g2, _ = voronoi(308, 13, 1.0)  # finer cracks across the plates
    crack = np.clip(1.0 - (g2 - g1) / 0.025, 0, 1) * np.clip((fbm(309, 1.4) - 0.45) * 3.0, 0, 1)
    ridged = 1.0 - np.abs(fbm(303, 1.5) - 0.5) * 2.0
    strata = fbm(304, 1.5, (0.3, 2.5))
    fine = fbm(305, 0.8)
    grit = speckle(306, 160, 1.4)
    h = plate * (0.45 + 0.2 * ridged + 0.15 * strata) + 0.06 * fine + 0.06 * grit - 0.12 * crack
    c = lerp(col((0.028, 0.028, 0.04)), col((0.07, 0.07, 0.095)), np.clip(ridged * 0.6 + strata * 0.5, 0, 1)) * tint[..., None]
    c *= (0.75 + 0.4 * fine)[..., None]
    c = lerp(c, col((0.11, 0.11, 0.14)), np.clip(grit * 1.2, 0, 1) * 0.4)
    seam = np.clip(1.0 - edge / 0.05, 0, 1)
    c = lerp(c, col((0.008, 0.007, 0.015)), np.clip(seam * 0.9 + crack * 0.6, 0, 1))
    glow = np.clip(1.0 - edge / 0.022, 0, 1) ** 1.5 * lit * np.clip((fbm(307, 1.8, lo=1) - 0.35) * 3, 0, 1)
    c = lerp(c, col((0.25, 0.07, 0.35)), glow * 0.5)
    e = col((0.75, 0.18, 1.0)) * (glow * 0.7)[..., None]
    write("voidrock", c, h, 10.0, e)


def riftcrystal():
    """Void rock grown through with crystal: angular facets of magenta and ice-blue, each lit from within and
    brightest along its ridge, set in dark rock and grit."""
    f1, f2, cid = voronoi(311, 8, 1.0)
    edge = f2 - f1
    rng = np.random.default_rng(312)
    clump = np.clip((fbm(315, 1.9, lo=1) - 0.5) * 5.0, 0, 1)  # crystal grows in veins, not everywhere
    is_cry = (rng.random(64) < 0.5)[cid].astype(float) * clump
    blue = (rng.random(64) < 0.35)[cid].astype(float)
    facet = rng.uniform(0.5, 1.0, 64)[cid]
    ang = rng.uniform(0, np.pi, 64)[cid]
    yy, xx = np.mgrid[0:N, 0:N] / N * 8
    ridge = np.clip(0.5 + 0.5 * np.sin((xx * np.cos(ang) + yy * np.sin(ang)) * 9.0), 0, 1) * np.clip(edge * 6.0, 0, 1)
    plate = np.clip(edge * 8.0, 0, 1)
    fine = fbm(313, 0.8)
    low = fbm(314, 1.8, lo=2)
    h = plate * (0.35 + 0.4 * is_cry * ridge + 0.1 * low) + 0.05 * fine
    rockc = lerp(col((0.03, 0.028, 0.045)), col((0.07, 0.065, 0.1)), low) * (0.85 + 0.3 * fine)[..., None]
    cry = lerp(col((0.32, 0.05, 0.42)), col((0.08, 0.2, 0.5)), blue) * (facet * (0.55 + 0.6 * ridge))[..., None]
    c = lerp(rockc, cry, is_cry * plate)
    c = lerp(c, col((0.01, 0.01, 0.02)), np.clip(1.0 - edge / 0.04, 0, 1) * 0.8)
    ecol = lerp(col((0.85, 0.18, 1.0)), col((0.25, 0.5, 1.0)), blue)
    e = ecol * (is_cry * plate * (0.25 + 0.75 * ridge ** 2) * facet * 0.5)[..., None]
    write("riftcrystal", c, h, 9.0, e)


def starfield():
    """The abyss edge: the ground falls away into the void. Near-black depth, slow clouds of violet and blue
    nebula, a sprinkle of faint and bright stars, all self-lit (emission map) so the void glows under any light."""
    neb1 = fbm(321, 2.0, lo=2)
    neb2 = fbm(322, 1.9, lo=3)
    wisps = np.clip(1.0 - np.abs(fbm(323, 1.6, lo=2) - 0.5) * 4.0, 0, 1)
    stars = speckle(324, 260, 0.9, soft=True)
    bright = speckle(325, 22, 1.6, soft=True)
    v1 = np.clip((neb1 - 0.5) * 2.0, 0, 1) ** 1.5
    v2 = np.clip((neb2 - 0.55) * 2.2, 0, 1) ** 1.5
    h = 0.5 + 0.02 * neb1
    base = col((0.004, 0.004, 0.012))
    c = base + col((0.05, 0.012, 0.08)) * (v1 * (0.5 + 0.5 * wisps))[..., None] + col((0.012, 0.03, 0.08)) * v2[..., None]
    c += col((0.5, 0.5, 0.6)) * (stars * 0.35)[..., None] + col((0.9, 0.85, 1.0)) * (bright * 0.8)[..., None]
    e = col((0.16, 0.035, 0.26)) * (v1 * (0.4 + 0.6 * wisps))[..., None] + col((0.03, 0.08, 0.24)) * (v2 * 0.8)[..., None]
    e += col((0.8, 0.8, 1.0)) * (stars * 0.6 + bright)[..., None]
    write("starfield", c, h, 1.0, e)


def ashvein():
    """The Heart's floor: dark primeval stone in broad plates, ash drifted into the low places, and thin branching
    veins of ash-blood that glow through the rock (two networks of ridged noise lines), dimmed where ash lies on
    them."""
    f1, f2, cid = voronoi(331, 6, 0.9)
    edge = f2 - f1
    plate = np.clip(edge * 4.0, 0, 1) ** 0.7
    rng = np.random.default_rng(332)
    tint = rng.uniform(0.75, 1.15, 36)[cid]
    ridged = 1.0 - np.abs(fbm(333, 1.5) - 0.5) * 2.0
    fine = fbm(334, 0.8)
    grit = speckle(335, 150, 1.3)
    v1 = 1.0 - np.abs(fbm(336, 1.7, lo=2) - 0.5) * 2.0
    v2 = 1.0 - np.abs(fbm(337, 1.6, lo=3) - 0.5) * 2.0
    vein = np.maximum(np.clip((v1 - 0.975) / 0.025, 0, 1) ** 1.6, 0.6 * np.clip((v2 - 0.98) / 0.02, 0, 1) ** 1.6)
    vein *= np.clip((fbm(339, 2.0, lo=1) - 0.5) * 4.0, 0, 1)  # the veins run in a few places, not everywhere
    ash_d = np.clip((fbm(338, 1.8, lo=1) - 0.55) * 3.0, 0, 1)
    h = plate * (0.45 + 0.2 * ridged) + 0.06 * fine + 0.05 * grit - 0.12 * vein + 0.08 * ash_d
    c = lerp(col((0.032, 0.028, 0.026)), col((0.085, 0.074, 0.066)), np.clip(ridged * 0.6 + fine * 0.4, 0, 1)) * tint[..., None]
    c = lerp(c, col((0.15, 0.14, 0.13)), ash_d * 0.65)
    c = lerp(c, col((0.012, 0.01, 0.01)), np.clip(1.0 - edge / 0.04, 0, 1) * 0.8)
    c = lerp(c, col((0.32, 0.07, 0.02)), vein * 0.8 * (1.0 - ash_d * 0.6))
    e = col((1.0, 0.3, 0.06)) * (vein * 0.75 * (1.0 - ash_d * 0.75))[..., None]
    write("ashvein", c, h, 10.0, e)


def fossilbed():
    """Fossil strata, the floor of the old bone chambers: wavy bands of ash-grey and pale stone, ribs, vertebrae
    and spiral shells pressed flat in them, fine cracks."""
    yy, xx = np.mgrid[0:N, 0:N] / N
    warp = fbm(341, 1.8, lo=1)
    bands = 0.5 + 0.5 * np.sin((yy * 6.0 + warp * 1.2) * 2 * np.pi)
    fine = fbm(342, 0.8)
    low = fbm(343, 1.9, lo=1)
    rng = np.random.default_rng(344)
    bone = np.zeros((N, N))
    for k in range(9):  # ribs: thin arcs
        cy, cx = rng.uniform(0, 1, 2)
        r = rng.uniform(0.08, 0.16)
        a0 = rng.uniform(0, 2 * np.pi)
        dy = (yy - cy + 0.5) % 1.0 - 0.5
        dx = (xx - cx + 0.5) % 1.0 - 0.5
        d = np.abs(np.sqrt(dx * dx + dy * dy) - r)
        ang = (np.arctan2(dy, dx) - a0) % (2 * np.pi)
        bone = np.maximum(bone, np.clip(1.0 - d / 0.008, 0, 1) * (ang < 1.9))
    for k in range(5):  # spiral shells
        cy, cx = rng.uniform(0, 1, 2)
        dy = (yy - cy + 0.5) % 1.0 - 0.5
        dx = (xx - cx + 0.5) % 1.0 - 0.5
        rr = np.sqrt(dx * dx + dy * dy)
        ang = np.arctan2(dy, dx)
        spiral = 0.5 + 0.5 * np.sin(np.log(rr + 1e-4) * 9.0 - ang)
        bone = np.maximum(bone, np.clip((spiral - 0.75) * 4.0, 0, 1) * (rr < 0.05))
    vert = speckle(345, 30, 4.0, soft=True)
    g1, g2, _ = voronoi(346, 11, 1.0)
    crack = np.clip(1.0 - (g2 - g1) / 0.02, 0, 1) * np.clip((fbm(347, 1.4) - 0.5) * 3.0, 0, 1)
    h = 0.4 + 0.15 * bands + 0.1 * low + 0.05 * fine + 0.25 * bone + 0.15 * vert - 0.15 * crack
    c = lerp(col((0.085, 0.08, 0.075)), col((0.17, 0.16, 0.145)), np.clip(bands * 0.7 + low * 0.3, 0, 1))
    c *= (0.85 + 0.3 * fine)[..., None]
    c = lerp(c, col((0.36, 0.32, 0.26)), np.clip(bone + vert * 0.7, 0, 1) * 0.85)
    c = lerp(c, col((0.03, 0.028, 0.026)), crack * 0.7)
    write("fossilbed", c, h, 9.0)


def build(names=()):
    os.makedirs(OUT, exist_ok=True)
    for g in (ash, scorch, dirt, cobble, embers, gravel, macro, moss, bloodsoil, bog, sap, flesh, wetstone, tidesand,
              kelpmat, shallows, dunesand, basalt, lavacrust, citycobble, marble, dust, voidrock, riftcrystal, starfield,
              ashvein, fossilbed):
        if not names or g.__name__ in names:
            g()


if __name__ == "__main__":
    build([a for a in sys.argv[1:] if not a.startswith("-")])
