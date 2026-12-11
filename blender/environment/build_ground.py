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


def build():
    os.makedirs(OUT, exist_ok=True)
    for g in (ash, scorch, dirt, cobble, embers, gravel, macro):
        g()


if __name__ == "__main__":
    build()
