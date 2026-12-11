"""Antialiased vector drawing on numpy canvases through signed distances (VS-05).

Used by the support rune sigils (blender/icons) and the scripted ability emblems (tools/art/frame_icons.py).
Coordinates are in [-1, 1] (y up); a canvas is a float mask in [0, 1]. Pure numpy, no Pillow, so it runs inside
Blender's Python as well.
"""
import math

import numpy as np


class Canvas:
    def __init__(self, size: int):
        self.n = size
        lin = (np.arange(size) + 0.5) / size * 2.0 - 1.0
        self.x, self.y = np.meshgrid(lin, -lin)
        self.px = 2.0 / size
        self.mask = np.zeros((size, size), dtype=np.float32)

    # -- distance fields -------------------------------------------------------------------------
    def d_segment(self, a, b):
        ax, ay = a
        bx, by = b
        pax, pay = self.x - ax, self.y - ay
        bax, bay = bx - ax, by - ay
        h = np.clip((pax * bax + pay * bay) / max(bax * bax + bay * bay, 1e-9), 0, 1)
        return np.hypot(pax - bax * h, pay - bay * h)

    def d_circle(self, c, r):
        return np.hypot(self.x - c[0], self.y - c[1]) - r

    def d_polygon(self, pts):
        """Signed distance to a closed polygon (negative inside)."""
        d = np.full(self.x.shape, 1e9, dtype=np.float32)
        s = np.ones(self.x.shape, dtype=np.float32)
        n = len(pts)
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            d = np.minimum(d, self.d_segment(a, b))
            c1 = (self.y >= a[1]) & (self.y < b[1])
            c2 = (self.y < a[1]) & (self.y >= b[1])
            cross = (b[0] - a[0]) * (self.y - a[1]) - (b[1] - a[1]) * (self.x - a[0])
            flip = (c1 & (cross > 0)) | (c2 & (cross < 0))
            s = np.where(flip, -s, s)
        return d * s

    # -- painting --------------------------------------------------------------------------------
    def _cov(self, dist):
        return np.clip(0.5 - dist / self.px, 0, 1)

    def add(self, dist, value: float = 1.0):
        self.mask = np.maximum(self.mask, self._cov(dist) * value)

    def cut(self, dist):
        self.mask = self.mask * (1 - self._cov(dist))

    def line(self, a, b, w):
        self.add(self.d_segment(a, b) - w * 0.5)

    def polyline(self, pts, w):
        for a, b in zip(pts, pts[1:]):
            self.line(a, b, w)

    def ring(self, c, r, w):
        self.add(np.abs(self.d_circle(c, r)) - w * 0.5)

    def disc(self, c, r):
        self.add(self.d_circle(c, r))

    def poly(self, pts):
        self.add(self.d_polygon(pts))

    def arc(self, c, r, a0, a1, w, steps: int = 48):
        pts = [(c[0] + r * math.cos(a0 + (a1 - a0) * i / steps), c[1] + r * math.sin(a0 + (a1 - a0) * i / steps))
               for i in range(steps + 1)]
        self.polyline(pts, w)

    def glow(self, radius_px: float = 6.0) -> np.ndarray:
        """Soft blurred copy of the mask (separable box blur x3 ≈ gaussian)."""
        m = self.mask.copy()
        r = max(1, int(radius_px))
        for _ in range(3):
            for axis in (0, 1):
                c = np.cumsum(np.pad(m, [(r + 1, r) if a == axis else (0, 0) for a in (0, 1)], mode="edge"), axis=axis)
                if axis == 0:
                    m = (c[2 * r + 1:] - c[:-2 * r - 1]) / (2 * r + 1)
                else:
                    m = (c[:, 2 * r + 1:] - c[:, :-2 * r - 1]) / (2 * r + 1)
        return m


def rot(p, a):
    c, s = math.cos(a), math.sin(a)
    return (p[0] * c - p[1] * s, p[0] * s + p[1] * c)


def regular(n: int, r: float, phase: float = 0.0, c=(0.0, 0.0)):
    return [(c[0] + r * math.cos(phase + 2 * math.pi * i / n), c[1] + r * math.sin(phase + 2 * math.pi * i / n))
            for i in range(n)]


# -- shared motifs (sigils and scripted emblems draw from the same vocabulary) --------------------
def motif(cv: Canvas, name: str, s: float = 1.0) -> None:
    w = 0.075 * s
    if name == "chevrons":
        for k in range(3):
            y = -0.35 + k * 0.3
            cv.polyline([(-0.42 * s, y * s), (0, (y + 0.3) * s), (0.42 * s, y * s)], w)
    elif name == "spiral":
        pts = [(math.cos(t) * 0.06 * t * s, math.sin(t) * 0.06 * t * s) for t in np.linspace(0.3, 4.2 * math.pi, 90)]
        cv.polyline(pts, w)
    elif name == "flame":
        cv.poly([(0, 0.62 * s), (0.2 * s, 0.25 * s), (0.34 * s, -0.12 * s), (0.22 * s, -0.42 * s), (0, -0.52 * s),
                 (-0.22 * s, -0.42 * s), (-0.34 * s, -0.12 * s), (-0.12 * s, 0.12 * s), (-0.05 * s, 0.32 * s)])
        cv.cut(cv.d_polygon([(0.02 * s, 0.12 * s), (0.13 * s, -0.15 * s), (0, -0.36 * s), (-0.13 * s, -0.2 * s)]))
    elif name == "bolt":
        cv.poly([(0.08 * s, 0.62 * s), (-0.26 * s, 0.0), (-0.02 * s, 0.0), (-0.12 * s, -0.62 * s), (0.28 * s, 0.08 * s),
                 (0.04 * s, 0.08 * s)])
    elif name == "drop":
        cv.add(cv.d_circle((0, -0.15 * s), 0.3 * s))
        cv.poly([(0, 0.6 * s), (0.27 * s, -0.05 * s), (-0.27 * s, -0.05 * s)])
    elif name == "snow":
        for k in range(3):
            a = k * math.pi / 3
            p, q = rot((0, 0.55 * s), a), rot((0, -0.55 * s), a)
            cv.line(p, q, w)
            for sgn in (1, -1):
                for t in (0.32, -0.32):
                    base = rot((0, t * s), a)
                    tip = rot((0.14 * sgn * s, (t + 0.14 * (1 if t > 0 else -1)) * s), a)
                    cv.line(base, tip, w * 0.8)
    elif name == "eye":
        top = [(-0.55 * s + 1.1 * s * i / 20, 0.28 * s * math.sin(math.pi * i / 20)) for i in range(21)]
        bot = [(p[0], -p[1]) for p in top]
        cv.polyline(top, w)
        cv.polyline(bot, w)
        cv.disc((0, 0), 0.14 * s)
    elif name == "arcs":
        for k, r in enumerate((0.18, 0.36, 0.54)):
            cv.arc((-0.3 * s, 0), r * s, -0.9, 0.9, w * (1.0 - 0.15 * k))
        cv.disc((-0.3 * s, 0), 0.07 * s)
    elif name == "blade_drop":
        cv.poly([(0, -0.15 * s), (0.1 * s, 0.4 * s), (0, 0.62 * s), (-0.1 * s, 0.4 * s)])
        cv.line((-0.25 * s, 0.35 * s), (0.25 * s, 0.35 * s), w)
        cv.add(cv.d_circle((0, -0.42 * s), 0.13 * s))
        cv.poly([(0, -0.18 * s), (0.12 * s, -0.38 * s), (-0.12 * s, -0.38 * s)])
    elif name == "chain":
        for k in range(3):
            c = (-0.36 * s + k * 0.36 * s, 0.0)
            cv.ring(c, 0.18 * s, w * 0.9)
    elif name == "fork":
        cv.line((0, -0.6 * s), (0, -0.05 * s), w)
        cv.polyline([(0, -0.05 * s), (-0.35 * s, 0.5 * s)], w)
        cv.polyline([(0, -0.05 * s), (0.35 * s, 0.5 * s)], w)
        for x in (-0.35, 0.35):
            cv.poly([((x - 0.1) * s, 0.42 * s), (x * s, 0.62 * s), ((x + 0.12) * s, 0.48 * s)])
    elif name == "hammer":
        cv.poly([(-0.42 * s, 0.55 * s), (0.42 * s, 0.55 * s), (0.3 * s, 0.15 * s), (-0.3 * s, 0.15 * s)])
        cv.line((0, 0.15 * s), (0, -0.6 * s), w * 1.2)
    elif name == "drip":
        for k, x in enumerate((-0.3, 0.0, 0.3)):
            ln = (0.3, 0.55, 0.38)[k]
            cv.line((x * s, 0.5 * s), (x * s, (0.5 - ln) * s), w)
            cv.disc((x * s, (0.5 - ln - 0.08) * s), 0.09 * s)
        cv.line((-0.5 * s, 0.55 * s), (0.5 * s, 0.55 * s), w)
    elif name == "speed":
        for k in range(2):
            x = -0.25 + k * 0.32
            cv.polyline([(x * s, 0.45 * s), ((x + 0.3) * s, 0.0), (x * s, -0.45 * s)], w * 1.1)
    elif name == "volley":
        for a in (-0.45, 0.0, 0.45):
            tip = rot((0, 0.6 * s), a)
            cv.line(rot((0, -0.5 * s), a), tip, w * 0.8)
            l, r_ = rot((-0.1 * s, 0.45 * s), a), rot((0.1 * s, 0.45 * s), a)
            cv.poly([tip, l, r_])
    elif name == "reach":
        cv.disc((0, -0.45 * s), 0.08 * s)
        for k, r in enumerate((0.35, 0.65, 0.95)):
            cv.arc((0, -0.45 * s), r * s, 0.55, math.pi - 0.55, w * (1.0 - 0.1 * k))
    elif name == "nova":
        cv.disc((0, 0), 0.14 * s)
        for k in range(8):
            a = k * math.pi / 4
            cv.line(rot((0, 0.25 * s), a), rot((0, 0.6 * s), a), w)
    elif name == "bolt_line":
        cv.line((-0.55 * s, -0.55 * s), (0.4 * s, 0.4 * s), w)
        cv.poly([(0.6 * s, 0.6 * s), (0.22 * s, 0.48 * s), (0.48 * s, 0.22 * s)])
    elif name == "crosshair":
        cv.ring((0, 0), 0.38 * s, w)
        for k in range(4):
            a = k * math.pi / 2
            cv.line(rot((0, 0.2 * s), a), rot((0, 0.62 * s), a), w)
    elif name == "skull":
        cv.add(cv.d_circle((0, 0.1 * s), 0.38 * s))
        cv.poly([(-0.22 * s, -0.1 * s), (0.22 * s, -0.1 * s), (0.18 * s, -0.5 * s), (-0.18 * s, -0.5 * s)])
        cv.cut(cv.d_circle((-0.15 * s, 0.05 * s), 0.1 * s))
        cv.cut(cv.d_circle((0.15 * s, 0.05 * s), 0.1 * s))
        cv.cut(cv.d_polygon([(0, -0.1 * s), (0.05 * s, -0.22 * s), (-0.05 * s, -0.22 * s)]))
    else:  # star
        pts = []
        for i in range(10):
            r = (0.6 if i % 2 == 0 else 0.25) * s
            a = math.pi / 2 + i * math.pi / 5
            pts.append((math.cos(a) * r, math.sin(a) * r))
        cv.poly(pts)
