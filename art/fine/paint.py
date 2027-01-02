"""Paints the atlas of the finely modelled heroes: what a brush adds to the plain pigment of each part.

The picture is see-through where nothing is painted, so skin, hair and cloth can still have any colour.
Strokes are given as points of the body in metres; each grid of sculpt.py knows where they lie in the atlas.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import uniform_filter

import sculpt as s

UP = 2  # drawn at twice the size


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float)


class Sheet:
    def __init__(self, seed):
        self.w, self.h = s.ATLAS[0] * UP, s.ATLAS[1] * UP
        self.rng = np.random.default_rng(seed)
        self.ink = np.zeros((self.h, self.w, 3), np.float32)
        self.cover = np.zeros((self.h, self.w), np.float32)
        small = self.rng.random((256, 256)).astype(np.float32)
        soft = lambda r: np.asarray(Image.fromarray((small * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32)
        self.rough = [self._level(soft(r)) for r in (1.2, 4.0, 12.0)]

    @staticmethod
    def _level(a):
        return (a - a.mean()) / (a.std() + 1e-6)

    def noise(self, box, scale, which=0):
        x0, y0, x1, y1 = box
        a = self.rough[which]
        y = ((np.arange(y0, y1) / scale) % 255)
        x = ((np.arange(x0, x1) / scale) % 255)
        iy, ix = y.astype(int), x.astype(int)
        fy, fx = (y - iy)[:, None], (x - ix)[None, :]
        b = a[:, :]
        return (b[iy][:, ix] * (1 - fy) + b[iy + 1][:, ix] * fy) * (1 - fx) + (b[iy][:, ix + 1] * (1 - fy) + b[iy + 1][:, ix + 1] * fy) * fx

    def lay(self, mask, box, colour, alpha):
        """mask: 0..1 over the box."""
        x0, y0, x1, y1 = box
        a = np.clip(mask * alpha, 0, 1)
        under = self.cover[y0:y1, x0:x1]
        whole = a + under * (1 - a)
        k = np.where(whole > 1e-4, a / np.maximum(whole, 1e-4), 0)[..., None]
        self.ink[y0:y1, x0:x1] = self.ink[y0:y1, x0:x1] * (1 - k) + rgb(colour).astype(np.float32) * k
        self.cover[y0:y1, x0:x1] = whole

    def _box(self, pts, pad, place):
        x, y, w, h = (v * UP for v in s.BOX[place])
        lo = np.maximum(np.floor(pts.min(0) - pad), (x, y)).astype(int)
        hi = np.minimum(np.ceil(pts.max(0) + pad), (x + w, y + h)).astype(int)
        return (lo[0], lo[1], hi[0], hi[1]) if (hi - lo > 1).all() else None

    def area(self, pts, place, colour, alpha, blur=0.0, rough=0.0, scale=40.0, hole=None):
        """A filled shape in atlas pixels, with a soft or a wet edge."""
        pts = np.asarray(pts, float) * UP
        box = self._box(pts, blur * UP * 2.6 + 3, place)
        if box is None:
            return
        pic = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
        ImageDraw.Draw(pic).polygon([tuple(p - (box[0], box[1])) for p in pts], fill=255)
        if blur:
            pic = pic.filter(ImageFilter.GaussianBlur(blur * UP))
        mask = np.asarray(pic, np.float32) / 255
        if rough:
            mask = mask * np.clip(1 + rough * self.noise(box, scale * UP, 1), 0, 1.6)
        self.lay(mask, box, colour, alpha)

    def stroke(self, pts, widths, place, colour, alpha=1.0, blur=0.0, dry=0.0, n=70):
        """One brush stroke. widths in pixels of the atlas, spread over the length; dry: the hairs of the brush come apart."""
        pts = np.asarray(pts, float)
        keep = np.r_[True, np.linalg.norm(np.diff(pts, axis=0), axis=1) > 1e-3]
        pts = pts[keep]
        if len(pts) < 2:
            return
        line = s.curve(pts, n) * UP
        w = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(widths)), widths) * UP / 2
        d = np.gradient(line, axis=0)
        side = np.stack([-d[:, 1], d[:, 0]], -1) / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
        box = self._box(line, w.max() + blur * UP * 2.6 + 3, place)
        if box is None:
            return
        o = np.array([box[0], box[1]])
        pic = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
        draw = ImageDraw.Draw(pic)
        a, b = line + side * w[:, None] - o, line - side * w[:, None] - o
        for i in range(n - 1):
            draw.polygon([tuple(a[i]), tuple(a[i + 1]), tuple(b[i + 1]), tuple(b[i])], fill=255)
        for p, r in zip(line - o, w):
            if r > 0.7:
                draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)
        if blur:
            pic = pic.filter(ImageFilter.GaussianBlur(blur * UP))
        mask = np.asarray(pic, np.float32) / 255
        if dry:
            mask = mask * np.clip(1.15 - dry * np.clip(self.noise(box, 3.0 * UP, 0), 0, 3), 0, 1)
        self.lay(mask, box, colour, alpha)

    def done(self):
        both = np.dstack([np.clip(self.ink, 0, 255), self.cover * 255])
        # Colour goes on below the edges, so that a smaller copy of the picture shows no dark seams.
        pic = Image.fromarray(both.astype(np.uint8), "RGBA")
        a = np.asarray(pic, np.float32)
        k = a[..., 3:] / 255
        h, w = self.h // UP, self.w // UP
        mean = lambda v: v.reshape(h, UP, w, UP, -1).mean((1, 3))
        low = mean(k)
        ink = np.where(low > 0.002, mean(a[..., :3] * k) / np.maximum(low, 0.002), 40)
        for r in (2, 6, 16):
            soft = lambda v: uniform_filter(v.astype(np.float32), (2 * r + 1, 2 * r + 1, 0))
            weight = soft(low)
            near = soft(ink * low) / np.maximum(weight, 1e-5)
            ink = np.where((low > 0.004) | (weight < 1e-4), ink, near)
        return Image.fromarray(np.dstack([np.clip(ink, 0, 255), low * 255]).astype(np.uint8), "RGBA")


INK = "#1d1917"

# --- The face


class Painter:
    def __init__(self, sheet, face, woman):
        self.c, self.f, self.woman = sheet, face, woman
        u = self.f.pixels(np.array([0.0, 0.01]), np.array([1.70, 1.70]))
        self.mm = float(np.linalg.norm(u[1] - u[0]) / 10)  # pixels for a millimetre

    def px(self, pts):
        pts = np.asarray(pts, float)
        return self.f.pixels(pts[:, 0], pts[:, 1])

    def line(self, pts, widths, colour=INK, alpha=1.0, blur=0.0, dry=0.0, n=70):
        self.c.stroke(self.px(pts), [w * self.mm for w in widths], "face", colour, alpha, blur * self.mm, dry, n)

    def wash(self, pts, colour, alpha, blur=3.0, rough=0.10):
        self.c.area(self.px(s.curve(pts + [pts[0]], 70)), "face", colour, alpha, blur * self.mm, rough, 60)

    def both(self, pts):
        return [[(sign * x, z) for x, z in pts] for sign in (-1, 1)]


def paint_face(c, face, woman, grids):
    p, a = Painter(c, face, woman), face.a
    ex, ez, nz, mz, bz = a["eye_x"], a["eye_z"], a["nose_z"], a["mouth_z"], a["brow_z"]
    deep, rose, pale = ("#bd7f55", "#d3805c", "#f7dcbb") if woman else ("#cf9366", "#dc9673", "#fbe3c0")
    # Washes: cheeks, temples, below the brow, beside the nose, below lip and chin.
    for m in p.both([(0.030, 1.676), (0.050, 1.686), (0.068, 1.676), (0.066, 1.655), (0.046, 1.645), (0.030, 1.656)]):
        p.wash(m, rose, 0.24 if woman else 0.14, 8.0)
    for m in p.both([(0.058, 1.740), (0.074, 1.750), (0.090, 1.70), (0.080, 1.640), (0.060, 1.604), (0.046, 1.592), (0.058, 1.630), (0.066, 1.680)]):
        p.wash(m, deep, 0.16, 6.0)
    for m in p.both([(0.012, ez + 0.012), (0.024, ez + 0.015), (0.050, ez + 0.013), (0.052, ez + 0.008), (0.034, ez + 0.0095), (0.016, ez + 0.003), (0.010, ez - 0.004)]):
        p.wash(m, deep, 0.34, 2.2)
    for m in p.both([(0.0080, ez + 0.010), (0.0115, ez - 0.004), (0.0115, nz + 0.016), (0.0145, nz + 0.006), (0.0100, nz + 0.012), (0.0070, ez - 0.006)]):
        p.wash(m, deep, 0.20, 2.2)
    p.wash([(-0.016, nz + 0.001), (0, nz + 0.0005), (0.016, nz + 0.001), (0.009, nz - 0.0065), (0, nz - 0.0085), (-0.009, nz - 0.0065)], deep, 0.55, 1.1)
    p.wash([(-0.012, nz + 0.006), (0, nz + 0.0030), (0.012, nz + 0.006), (0.013, nz + 0.0115), (0, nz + 0.0190), (-0.013, nz + 0.0115)], rose, 0.30, 3.4)
    p.wash([(-0.0035, nz + 0.0105), (0, nz + 0.0095), (0.0035, nz + 0.0105), (0.0028, nz + 0.014), (0, nz + 0.0155), (-0.0028, nz + 0.014)], pale, 0.60, 0.9)
    p.wash([(-0.0026, nz + 0.022), (0.0026, nz + 0.022), (0.0030, ez + 0.006), (-0.0030, ez + 0.006)], pale, 0.18, 1.8)
    p.wash([(-0.017, mz - 0.0125), (0, mz - 0.0140), (0.017, mz - 0.0125), (0.011, mz - 0.0185), (0, mz - 0.0200), (-0.011, mz - 0.0185)], deep, 0.55, 1.5)
    p.wash([(-0.035, 1.583), (0, 1.5745), (0.035, 1.583), (0.050, 1.590), (0.040, 1.570), (0, 1.560), (-0.040, 1.570), (-0.050, 1.590)], deep, 0.55, 2.4)
    p.wash([(-0.030, 1.772), (0, 1.778), (0.030, 1.772), (0.030, 1.748), (0, 1.742), (-0.030, 1.748)], pale, 0.34, 7.0)
    # The shade of the hair along the brow and the temples.
    for m in p.both([(0.0, 1.798), (0.030, 1.799), (0.060, 1.780), (0.078, 1.740), (0.072, 1.735), (0.054, 1.768), (0.028, 1.786), (0.0, 1.785)]):
        p.wash(m, deep, 0.55, 2.2)

    eyes(p, ex, ez, woman)

    # Brows: they swell towards the outer third, bend there and run out in a point. Soft where they begin.
    thick, rise, end = (9.0, 0.0050, 0.0016) if woman else (14.5, 0.0052, -0.0004)
    x0, x1 = (0.0150, 0.0560) if woman else (0.0125, 0.0585)
    at = lambda t: (x0 + (x1 - x0) * t, bz - 0.0016 + np.interp(t, [0, 0.30, 0.62, 0.82, 1], [0, 0.0030, rise, 0.68 * rise + 0.32 * end, end]))
    shape = lambda t: thick * np.interp(t, [0, 0.10, 0.30, 0.60, 0.80, 1], [0.34, 0.58, 0.86, 1.0, 0.66, 0.05])
    for sign in (-1, 1):
        line = s.curve([(sign * at(t)[0], at(t)[1]) for t in np.linspace(0, 1, 7)], 30)
        wide = [shape(t) for t in np.linspace(0, 1, 15)]
        p.line(line, [w * 0.95 for w in wide], "#5a473b", 0.40, 0.9)
        p.line(line[3:], [w * 0.80 for w in wide[1:]], "#2e2522", 0.90, 0.45, 0.20)
        for i in range(120):
            t = c.rng.beta(1.0, 1.0)
            x, z = at(t)
            half = shape(t) * 0.0005
            off = c.rng.uniform(-0.85, 0.75)
            z += off * half
            lean = np.interp(t, [0, 0.25, 0.62, 1], [1.15, 0.55, 0.05, -0.55]) - 0.30 * off * (t > 0.3)
            long = c.rng.uniform(0.0035, 0.0060) * (1 - 0.3 * t)
            p.line([(sign * x, z), (sign * (x + long * 0.5 * np.cos(lean)), z + long * 0.5 * np.sin(lean)), (sign * (x + long * np.cos(lean * 0.8)), z + long * 0.92 * np.sin(lean * 0.8))], [0.30, 0.42, 0.04], "#1f1a19", 0.75, n=12)

    # Nose: one warm brown line with pressure in it round each wing, dark nostrils, the base between them.
    w = a["wing"]
    brown = "#4e2a1e"
    for m in p.both([(0.0150 * w, nz + 0.0185), (0.0186 * w, nz + 0.0140), (0.0202 * w, nz + 0.0080), (0.0186 * w, nz + 0.0022), (0.0150 * w, nz + 0.0004)]):
        p.line(m, [0.10, 1.0, 1.8, 2.1, 0.5], brown, 0.95, 0.10)
    for m in p.both([(0.0120 * w, nz + 0.0026), (0.0094 * w, nz + 0.0034), (0.0060 * w, nz + 0.0016), (0.0036, nz - 0.0006)]):
        p.line(m, [0.5, 2.1, 1.5, 0.4], "#35180f", 0.95, 0.15)
    p.line([(-0.0050, nz - 0.0004), (0, nz - 0.0020), (0.0050, nz - 0.0004)], [0.3, 1.1, 0.3], brown, 0.90, 0.10)
    for m in p.both([(0.0130, bz - 0.0060), (0.0096, ez + 0.0060), (0.0092, ez - 0.0040), (0.0110, ez - 0.0130)]):  # from the brow to the root of the nose
        p.line(m, [0.1, 1.0, 0.9, 0.05], deep, 0.60, 0.5)
    p.wash([(-0.0022, nz - 0.0070), (0.0022, nz - 0.0070), (0.0030, mz + 0.0100), (-0.0030, mz + 0.0100)], deep, 0.24, 1.0)

    lips(p, mz, a["lips"], woman)

    # Hair at the edge of the face: short strokes that follow the way it is combed.
    for g in [g for g in grids if g.place == "hair" and g.p.shape[1] > 60 and g.bones == "head"]:
        v = g.p.copy()
        v[..., 0] /= 1 + s.WIDER * s.smooth(1.555, 1.60, v[..., 2])
        front = np.nonzero((v[2, :, 1] < 0.0) & (v[2, :, 2] > 1.69) & (np.abs(v[2, :, 0]) > (0.016 if woman else 0)))[0]
        for i in c.rng.choice(front, 210 if not woman else 130) if len(front) else []:
            flow = s.unit(v[7, i] - v[1, i])
            long = c.rng.uniform(0.003, 0.0095)
            root = v[2, i] + c.rng.uniform(-0.001, 0.001, 3)
            path = np.stack([root - flow * long, root - flow * long * 0.3, root + flow * 0.006])
            u = face.uv(path)
            x, y, bw, bh = s.BOX["face"]
            c.stroke(u * (bw, bh) + (x, y), [0.1 * p.mm, 0.55 * p.mm, 1.2 * p.mm], "face", "#241f1e", c.rng.uniform(0.5, 0.95), 0.05 * p.mm, n=14)


def eyes(p, ex, ez, woman):
    half, high = (0.0168, 0.0158) if woman else (0.0163, 0.0130)
    r = 0.0080 if woman else 0.0071
    nod = 0.0004  # the head leans forward a little; level in the picture means this much here
    mid = lambda t: ez - (t * 2 - 1) * nod
    # t runs from the inner to the outer corner; the highest point lies a little inside the middle, and no corner is drawn up.
    arch = lambda t: np.sin(np.pi * np.clip(t, 0, 1) ** 0.92) ** 0.78
    up = lambda t: mid(t) + high * 0.60 * arch(t) - 0.0006
    low = lambda t: mid(t) - high * 0.40 * np.sin(np.pi * np.clip(t, 0, 1) ** 1.12) ** 0.9 - 0.0006
    x = lambda t: ex + (t * 2 - 1) * half
    ts = np.linspace(0, 1, 15)
    for sign in (-1, 1):
        rim = [(sign * x(t), up(t)) for t in ts] + [(sign * x(t), low(t)) for t in ts[::-1]]
        q = p.px(rim)
        p.c.area(q, "face", "#efe4d5", 1.0, 0.10 * p.mm)
        # Iris and pupil, cut by the lids: painted only inside the opening.
        box_in = np.array(rim)
        cx, cz = sign * (ex + 0.0002), ez + 0.0014
        def disc(radius, dx=0.0, dz=0.0, flat=1.0):
            a = np.linspace(0, 2 * np.pi, 60)
            px_, pz_ = cx + dx + np.cos(a) * radius, cz + dz + np.sin(a) * radius * flat
            t = np.clip(((px_ * sign) - ex) / half / 2 + 0.5, 0, 1)
            return list(zip(px_, np.clip(pz_, low(t), up(t))))
        p.c.area(p.px(disc(r)), "face", "#1d1413", 1.0, 0.10 * p.mm)
        p.c.area(p.px(disc(r * 0.84, 0, -0.0004)), "face", "#3d2922" if woman else "#35261f", 0.95, 0.45 * p.mm)
        p.c.area(p.px(disc(r * 0.60, 0, -0.0030, 0.55)), "face", "#6b4934", 0.50, 0.7 * p.mm)
        for i in range(22):  # rays
            a = i / 22 * 2 * np.pi
            p.line([(cx + np.cos(a) * r * 0.45, cz + np.sin(a) * r * 0.45), (cx + np.cos(a) * r * 0.86, cz + np.sin(a) * r * 0.86)], [0.10, 0.22], "#33211b", 0.35, n=6) if low(0.5) < cz + np.sin(a) * r * 0.86 < up(0.5) - 0.002 else None
        p.c.area(p.px(disc(r * 0.50)), "face", "#120d0d", 1.0, 0.15 * p.mm)
        # The shade of the lid on the eye.
        p.c.area(p.px([(sign * x(t), up(t)) for t in ts] + [(sign * x(t), up(t) - 0.0042 * arch(t)) for t in ts[::-1]]), "face", "#4a3a38", 0.58, 0.5 * p.mm)
        p.c.area(p.px([(cx - 0.0016 + np.cos(a) * 0.00120, cz + 0.0020 + np.sin(a) * 0.00130) for a in np.linspace(0, 2 * np.pi, 24)]), "face", "#fffaf0", 1.0, 0.10 * p.mm)
        p.c.area(p.px([(cx + 0.0028 + np.cos(a) * 0.0008, cz - 0.0030 + np.sin(a) * 0.0008) for a in np.linspace(0, 2 * np.pi, 16)]), "face", "#f3dcc0", 0.30, 0.12 * p.mm)
        p.line([(sign * x(0.0), mid(0) - 0.0006), (sign * x(0.05), mid(0.05) - 0.0008)], [1.3, 0.5], "#d58f78", 0.9, 0.15)  # the inner corner
        # Upper lid: thin at the nose, full over the iris, and out a little beyond the corner, level.
        lid = [(sign * x(t), up(t) + 0.0003) for t in np.linspace(0.0, 1.0, 11)] + [(sign * x(1.075), up(1.0) - 0.0006)]
        p.line(lid, [0.9, 1.5, 1.9, 2.2, 2.4, 2.5, 2.6, 2.7, 2.7, 2.5, 1.9, 0.2] if woman else [0.9, 1.4, 1.7, 1.9, 2.1, 2.2, 2.3, 2.4, 2.4, 2.2, 1.7, 0.2], "#1c1514", 1.0, 0.07)
        for t, long, lean in ((0.72, 0.0026, 0.75), (0.80, 0.0030, 0.62), (0.88, 0.0033, 0.48), (0.95, 0.0034, 0.34)) if woman else ((0.86, 0.0022, 0.55), (0.94, 0.0026, 0.38)):
            p.line([(sign * x(t), up(t)), (sign * (x(t) + long * 0.6 * np.cos(lean)), up(t) + long * 0.4 * np.sin(lean)), (sign * (x(t) + long * np.cos(lean)), up(t) + long * np.sin(lean))], [0.75, 0.5, 0.05], "#1c1514", 0.95, n=10)
        # The fold over it, and the soft line of the lower lid.
        fold = 0.0040 if woman else 0.0034
        p.line([(sign * x(t), up(t) + fold * (0.45 + 0.55 * np.sin(np.pi * min(t + 0.05, 1)))) for t in np.linspace(0.06, 1.02, 9)], [0.15, 0.5, 0.62, 0.66, 0.66, 0.64, 0.58, 0.45, 0.10], "#5b382b", 0.88, 0.07)
        p.line([(sign * x(t), low(t) - 0.0003) for t in np.linspace(0.12, 1.0, 9)], [0.10, 0.3, 0.42, 0.5, 0.55, 0.62, 0.70, 0.75, 0.5], "#6e4332", 0.85, 0.08)
        p.line([(sign * x(t), low(t) - 0.0042 - 0.0008 * np.sin(np.pi * t)) for t in np.linspace(0.05, 0.80, 7)], [0.1, 0.9, 1.5, 1.7, 1.4, 0.8, 0.1], "#cf9068", 0.42, 0.55)


def lips(p, mz, full, woman):
    w = 0.0242 if woman else 0.0250
    bow = lambda k: np.interp(abs(k), [0, 0.20, 0.55, 1], [0.0040, 0.0054, 0.0034, 0.0]) * (1.36 if woman else 1.10)
    under = lambda k: (1 - abs(k) ** 2.1) * (0.0106 if woman else 0.0090)
    dip = lambda k: 0.0007 * np.cos(k * 4.2) - 0.0002
    ks = np.linspace(-1, 1, 21)
    upper, lower = ("#b36a50", "#c47a5f") if woman else ("#bb8163", "#d09877")
    p.c.area(p.px([(k * w, mz + bow(k)) for k in ks] + [(k * w, mz + dip(k)) for k in ks[::-1]]), "face", upper, 0.90, 0.35 * p.mm, 0.06)
    p.c.area(p.px([(k * w * 0.93, mz + dip(k)) for k in ks] + [(k * w * 0.93, mz - under(k)) for k in ks[::-1]]), "face", lower, 0.82, 0.45 * p.mm, 0.06)
    p.wash([(-0.008, mz - 0.0032), (0, mz - 0.0026), (0.008, mz - 0.0032), (0.006, mz - 0.0056), (0, mz - 0.0062), (-0.006, mz - 0.0056)], "#e6ab8c", 0.45, 0.7)
    p.line([(k * w * 1.04, mz + dip(k)) for k in np.linspace(-1, 1, 13)], [1.5, 1.7, 1.3, 1.1, 1.2, 1.5, 1.6, 1.5, 1.2, 1.1, 1.3, 1.7, 1.5], "#3b1a12", 0.95, 0.08)
    for sign in (-1, 1):  # corners, and the edge of the upper lip
        p.line([(sign * w * 1.02, mz + 0.0004), (sign * w * 1.09, mz - 0.0006)], [0.9, 0.15], "#4a241d", 0.75, 0.12, n=8)
        p.line([(sign * k * w, mz + bow(k) + 0.0003) for k in (0.03, 0.2, 0.5, 0.9)], [0.3, 0.45, 0.35, 0.05], "#8a4b3a", 0.55, 0.12)
    p.line([(-0.0105, mz - under(0.44) - 0.0016), (0, mz - under(0) - 0.0022), (0.0105, mz - under(0.44) - 0.0016)], [0.1, 2.4, 0.1], "#7a4630", 0.80, 0.35)


# --- Ear, neck


def paint_ear(c):
    x0, y0, w, h = s.BOX["ear"]
    at = lambda pts: [(x0 + (0.5 + a / 0.048) * w, y0 + (0.5 - b / 0.068) * h) for a, b in pts]
    k = w / 48  # pixels for a millimetre
    c.area(at(s.curve([(-0.006, -0.010), (0.004, -0.012), (0.008, 0.002), (0.006, 0.014), (-0.002, 0.018), (-0.008, 0.008), (-0.006, -0.010)], 40)), "ear", "#c98a62", 0.75, 2.2 * k)
    c.area(at(s.curve([(-0.009, -0.004), (-0.002, -0.008), (0.001, 0.002), (-0.004, 0.008), (-0.009, -0.004)], 30)), "ear", "#8a5238", 0.60, 1.4 * k)
    c.stroke(at([(-0.0090, 0.0060), (-0.0060, 0.0190), (0.0030, 0.0225), (0.0110, 0.0150), (0.0120, 0.0010), (0.0080, -0.0120)]), [0.3 * k, 1.5 * k, 1.8 * k, 1.5 * k, 1.3 * k, 0.2 * k], "ear", "#5a3020", 0.9, 0.1 * k)
    c.stroke(at([(0.0010, 0.0150), (0.0060, 0.0070), (0.0050, -0.0040), (-0.0010, -0.0110), (-0.0060, -0.0090)]), [0.3 * k, 1.5 * k, 1.9 * k, 1.5 * k, 0.3 * k], "ear", "#5a3020", 0.9, 0.1 * k)
    c.stroke(at([(-0.0100, 0.0020), (-0.0060, -0.0020), (-0.0080, -0.0080)]), [0.3 * k, 1.2 * k, 0.3 * k], "ear", "#5a3322", 0.8, 0.2 * k)


def places(grid):
    """World -> atlas for strokes on a grid: nearest point, then the plane there."""
    from scipy.spatial import cKDTree
    from scipy.ndimage import zoom
    fine = np.stack([zoom(grid.p[..., i], 4, order=1) for i in range(3)], -1)
    where = np.stack([zoom(grid.uv[..., i], 4, order=1) for i in range(2)], -1)
    tree = cKDTree(fine.reshape(-1, 3))
    flat = where.reshape(-1, 2)

    def find(pts):
        far, i = tree.query(np.asarray(pts, float), k=3)
        w = 1 / (far + 1e-4)
        return (flat[i] * w[..., None]).sum(1) / w.sum(1, keepdims=True)
    return find


def paint_neck(c, grid, woman):
    find = places(grid)
    at = lambda pts: find([(x, -0.2, z) if False else q for q in [near(grid, x, z) for x, z in pts] for x, z in [(0, 0)]])
    deep = "#c2835b" if woman else "#c98d62"
    x0, y0, w, h = s.BOX["neck"]
    # The shade of the chin lies across the throat.
    c.area(at(s.curve([(-0.048, 1.600), (-0.030, 1.560), (0.004, 1.545), (0.034, 1.556), (0.050, 1.600), (0, 1.625), (-0.048, 1.600)], 50)), "neck", deep, 0.55, 11, 0.05)
    for sign in (-1, 1):
        c.stroke(at([(sign * 0.036, 1.560), (sign * 0.026, 1.536), (sign * 0.014, 1.512)]), [1, 5, 2], "neck", "#9a6244", 0.38, 1.6)
        c.stroke(at([(sign * 0.007, 1.499), (sign * 0.018, 1.505), (sign * 0.032, 1.509)]), [2, 7, 2], "neck", "#9a6244", 0.55, 1.4)


def near(grid, x, z):
    """The front point of a grid at this width and height."""
    p = grid.p.reshape(-1, 3)
    score = (p[:, 0] - x) ** 2 + (p[:, 2] - z) ** 2 + np.where(p[:, 1] > 0.02, 1.0, 0)
    return p[np.argmin(score)]


# --- Hair: u lies across the strands, v along them from the root to the tie


def paint_hair(c, woman):
    x0, y0, w, h = s.BOX["hair"]
    at = lambda u, v: (x0 + u * w, y0 + v * h)
    rng = c.rng
    # The hair goes back in loose locks that bend a little and lie over each other.
    turns = rng.uniform(0, 2 * np.pi, 3)
    bend = lambda u, v: (0.013 * np.sin(2.6 * v + 2 * np.pi * 5 * u + turns[0]) + 0.006 * np.sin(5.0 * v + 2 * np.pi * 11 * u + turns[1])) * min(v * 4, 1)
    way = lambda u, a, b, n=5: [at(u + bend(u, v), v) for v in np.linspace(a, b, n)]
    for i in range(34):  # where the light falls: patches of dry gray brush, in two rows as on the portraits
        u = (i + rng.uniform(0.1, 0.9)) / 34
        m = 0.33 + 0.07 * np.sin(u * 2 * np.pi * 5 + 1) + rng.normal(0, 0.03)
        long, wide = rng.uniform(0.07, 0.19), rng.uniform(18, 42)
        c.stroke(way(u, m - long * 0.6, m + long * 0.7), [0.5, wide, wide * 0.8, 0.5], "hair", "#8f8883", rng.uniform(0.50, 0.82), 1.0, 0.30, n=30)
        if i % 2:
            c.stroke(way(u, 0.66, 0.66 + long), [0.5, wide * 0.7, 0.5], "hair", "#76706c", rng.uniform(0.3, 0.6), 1.2, 0.35, n=24)
    for i in range(190):
        u, m, long = rng.random(), rng.normal(0.40, 0.13), rng.uniform(0.05, 0.20)
        c.stroke(way(u, m - long, m + long), [0.2, rng.uniform(0.7, 1.9), 0.2], "hair", "#a8a09a", rng.uniform(0.25, 0.65), 0.2, n=18)
    for i in range(300):  # fine dark strands over them
        u, a, b = rng.random(), rng.uniform(-0.05, 0.55), rng.uniform(0.45, 1.05)
        c.stroke(way(u, a, b), [0.3, rng.uniform(0.8, 2.6), rng.uniform(0.8, 2.2), 0.3], "hair", "#0c0a0b", rng.uniform(0.35, 0.85), n=24)
    for i in range(44):  # the gaps between the locks
        u = (i + rng.uniform(0.2, 0.8)) / 44
        k = rng.uniform(3.5, 8.0)
        a = rng.choice([0.0, 0.0, 0.25])
        c.stroke(way(u, a, rng.uniform(0.6, 1.05), 7), [0.4, k * 0.6, k, k * 0.7, 0.4], "hair", "#080607", 0.92, 0.3, 0.1, n=40)
    for i in range(70):
        u, m, long = rng.random(), rng.normal(0.80, 0.07), rng.uniform(0.04, 0.12)
        c.stroke([at(u, m - long), at(u, m + long)], [0.3, 1.6, 0.3], "hair", "#7a7371", rng.uniform(0.2, 0.5), 0.3, n=12)
    if woman:  # the parting shows the skin
        for side in (0, 1):
            on = lambda q: 0.02 + 0.46 * q if side == 0 else 0.98 - 0.46 * q
            c.area([at(on(0.0), -0.01), at(on(0.02), 0.011), at(on(0.30), 0.007), at(on(0.62), 0.002), at(on(0.66), -0.01)], "hair", "#d3a98a", 0.85, 1.2)
            c.stroke([at(on(0.0), 0.014), at(on(0.3), 0.010), at(on(0.64), 0.004)], [1.5, 3, 1], "hair", "#0c0a0b", 0.8, 0.5)


# --- Cloth


def paint_cloth(c, grids, woman):
    coat = next(g for g in grids if g.place == "coat")
    skirt = next(g for g in grids if g.place == "skirt")
    shade, line = ("#33567d", "#15202c") if woman else ("#a9aca3", "#2a2826")
    light = "#86a5c4" if woman else "#f1f1ea"
    rng = c.rng
    for g, place in ((coat, "coat"), (skirt, "skirt")):  # the wash dried unevenly
        x0, y0, w, h = s.BOX[place]
        for i in range(90):
            x, y = x0 + rng.random() * w, y0 + rng.random() * h
            a = np.linspace(0, 2 * np.pi, 14)
            r = rng.uniform(20, 75) * (1 + 0.35 * rng.random(14))
            c.area(np.stack([x + np.cos(a) * r, y + np.sin(a) * r * rng.uniform(0.8, 2.0)], -1), place, shade if i % 3 else light, rng.uniform(0.04, 0.13) * (1.6 if woman else 1.0), rng.uniform(2, 14))
    find = places(coat)

    def front(pts, back=False):
        way = -1.0 if not back else 1.0
        from_ = np.array([(x, 0.045, z) for x, z in pts])
        return s.cast(CLOTHES.coat, from_, np.array([0, way, 0]), 0.24)

    def fold(pts, width, back=False, wash=3.2, side=1.0):
        """A fold: a pale broad wash, and beside it the ink line that swells and thins out."""
        q = find(front(pts, back))
        c.stroke(q + np.array([side * width * 1.6, 0]), [0.5, width * wash, width * wash * 0.8, 0.5], "coat", shade, 0.52, 1.6, 0.12)
        c.stroke(q, [0.3, width, width * 0.75, 0.25], "coat", line, 0.92, 0.25, 0.16)

    for sign in (-1, 1):
        # At the arm and below it, as on the portraits: two or three strokes that start at the armpit.
        fold([(sign * 0.150, 1.475), (sign * 0.158, 1.420), (sign * 0.150, 1.350)], 4.2, side=sign)
        fold([(sign * 0.172, 1.440), (sign * 0.165, 1.385), (sign * 0.145, 1.315)], 3.4, side=-sign)
        fold([(sign * 0.120, 1.400), (sign * 0.118, 1.340), (sign * 0.100, 1.270)], 2.6, side=sign)
        fold([(sign * 0.120, 1.200), (sign * 0.108, 1.160), (sign * 0.095, 1.090)], 3.0, side=sign)
        fold([(sign * 0.085, 1.180), (sign * 0.080, 1.140), (sign * 0.074, 1.085)], 2.4, side=-sign)
        fold([(sign * 0.150, 1.470), (sign * 0.140, 1.380), (sign * 0.110, 1.270)], 3.4, True, side=sign)
        fold([(sign * 0.110, 1.240), (sign * 0.085, 1.160), (sign * 0.070, 1.080)], 3.0, True, side=-sign)
        fold([(sign * 0.030, 1.220), (sign * 0.034, 1.150), (sign * 0.028, 1.080)], 2.4, True, side=sign)
        fold([(sign * 0.060, 1.450), (sign * 0.066, 1.380), (sign * 0.060, 1.320)], 2.0, True, side=sign)
        # Around the bend of the arm, and hanging at the wide end: here the strokes go across the atlas.
        x0, y0, w, h = s.BOX["coat"]
        on = lambda x, t: (x0 + (0.5 + sign * x / 1.53) * w, y0 + t * h)
        for x, t, dx, dt, k in ((0.385, 0.16, 0.050, 0.13, 3.6), (0.425, 0.20, 0.040, 0.17, 4.2), (0.470, 0.13, 0.020, 0.16, 3.6), (0.500, 0.22, -0.030, 0.15, 3.2), (0.300, 0.10, 0.060, 0.07, 2.8), (0.405, 0.74, 0.045, 0.12, 3.6), (0.460, 0.70, 0.020, 0.15, 3.6), (0.500, 0.78, -0.030, 0.10, 3.0), (0.270, 0.84, 0.060, 0.06, 2.8), (0.340, 0.55, 0.070, 0.06, 2.6)):
            pts = [on(x, t), on(x + dx * 0.6, t + dt * 0.5), on(x + dx, t + dt)]
            c.stroke(np.array(pts) + (7 * sign, 3), [0.5, k * 4, k * 3, 0.5], "coat", shade, 0.50, 1.6, 0.12)
            c.stroke(pts, [0.3, k, k * 0.7, 0.2], "coat", line, 0.90, 0.25, 0.16)
        for t, a, b, k in ((0.10, 0.745, 0.55, 4.0), (0.21, 0.745, 0.58, 3.2), (0.33, 0.745, 0.53, 3.8), (0.46, 0.745, 0.60, 3.0), (0.60, 0.745, 0.56, 3.4), (0.73, 0.745, 0.54, 3.8), (0.86, 0.745, 0.57, 3.6), (0.97, 0.745, 0.52, 3.6)):
            pts = [on(a, t), on((a + b) / 2, t + 0.008), on(b, t - 0.006)]
            c.stroke(np.array(pts) + (0, 8), [k * 5, k * 3.5, 0.5], "coat", shade, 0.46, 1.8, 0.12)
            c.stroke(pts, [k, k * 0.7, 0.2], "coat", line, 0.88, 0.25, 0.16)
        # Shade under the collar.
    for g in grids:
        pass
    # The skirt: long folds from the belt down, and from the hem up.
    x0, y0, w, h = s.BOX["skirt"]
    for i in range(40):
        u = (i + rng.uniform(0.15, 0.85)) / 40
        k = rng.uniform(2.2, 4.4)
        if i % 2:
            a, b = 0.03, rng.uniform(0.35, 0.72)
            wd = [k, k * 0.8, k * 0.4, 0.2]
        else:
            a, b = rng.uniform(0.35, 0.60), 0.93
            wd = [0.2, k * 0.6, k, k * 1.1]
        sway = rng.normal(0, 0.006)
        pts = [(x0 + (u + sway * j * j / 4) * w, y0 + (a + (b - a) * j / 3) * h) for j in range(4)]
        c.stroke(np.array(pts) + (k * 2.4 * (1 if i % 4 < 2 else -1), 0), [v * 4.2 for v in wd], "skirt", shade, 0.50, 2.2, 0.12)
        c.stroke(pts, wd, "skirt", line, 0.86, 0.25, 0.2)
    x1, y1, w1, h1 = s.BOX["skirt"]
    c.area([(x1, y1), (x1 + w1, y1), (x1 + w1, y1 + h1 * 0.09), (x1, y1 + h1 * 0.09)], "skirt", shade, 0.5, 9)  # below the belt
    # Collar, hem, ribbon: uneven blue, and a thin darker edge.
    x0, y0, w, h = s.BOX["band"]
    dark, pale = ("#6e8296", "#a4b6c6") if woman else ("#34506f", "#86a0bb")
    for i in range(64):
        x = x0 + rng.random() * w
        c.stroke([(x, y0 + rng.random() * h), (x + rng.uniform(30, 150), y0 + rng.random() * h)], [2, rng.uniform(8, 26), 2], "band", dark if i % 2 else pale, rng.uniform(0.08, 0.24), 3, 0.3, n=20)
    for edge_ in (0.10, 0.90):  # the brush goes along both edges, now pressing, now lifting
        x = x0
        while x < x0 + w:
            long = rng.uniform(260, 620)
            c.stroke([(x, y0 + edge_ * h), (x + long / 2, y0 + edge_ * h + rng.normal(0, 1.2)), (min(x + long, x0 + w), y0 + edge_ * h)], [1.0, rng.uniform(4, 7), rng.uniform(3, 6), 0.8], "band", "#1c1a1b", 0.90, 0.3, 0.15, n=30)
            x += long * rng.uniform(0.86, 0.99)
    x0, y0, w, h = s.BOX["sash"]
    for i in range(46):
        x, y = x0 + rng.random() * w, y0 + rng.random() * h
        c.stroke([(x, y), (x + rng.uniform(40, 160), y + rng.normal(0, 4))], [0.3, rng.uniform(1.2, 3.0), 0.3], "sash", "#1f2732" if not woman else "#6f6e66", rng.uniform(0.35, 0.8), 0.2, 0.2, n=20)


CLOTHES = None


def paint(woman):
    global CLOTHES
    face, CLOTHES, grids = s.whole(woman)
    c = Sheet(21 + woman)
    paint_face(c, face, woman, grids)
    paint_ear(c)
    paint_neck(c, next(g for g in grids if g.place == "neck"), woman)
    paint_hair(c, woman)
    paint_cloth(c, grids, woman)
    return c.done()


if __name__ == "__main__":
    for name in sys.argv[2:] or ["man", "woman"]:
        whole = paint(name == "woman")
        whole.save(f"{sys.argv[1]}/paint_{name}.png", compress_level=3)
        # For the game: the head in full size, the clothes in half.
        whole.crop((0, 0, 2048, 2048)).save(f"assets/characters/fine_{name}_head.webp", quality=92, method=5)
        whole.crop((2048, 0, 4096, 2048)).resize((1024, 1024), Image.LANCZOS).save(f"assets/characters/fine_{name}_wear.webp", quality=90, method=5)
