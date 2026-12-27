"""A modelled head: brow, sockets, nose, cheeks, lips, jaw and ears, with eyes, brows and mouth as brush marks on its surface.

One function gives the surface, so that the marks, the hair and the beard always lie on the face they belong to.
"""
import math

import costume as c
from costume import bump

HEAD = "DEF-head"
# height, half width, front, back
PROFILE = [(1.572, 0.030, -0.080, -0.020), (1.584, 0.044, -0.098, 0.010), (1.600, 0.056, -0.103, 0.036), (1.625, 0.066, -0.104, 0.066),
           (1.660, 0.074, -0.104, 0.092), (1.700, 0.079, -0.103, 0.106), (1.740, 0.081, -0.106, 0.110), (1.780, 0.079, -0.099, 0.105),
           (1.810, 0.066, -0.080, 0.088), (1.830, 0.046, -0.056, 0.062), (1.842, 0.003, -0.006, 0.006)]
TOP = 1.842

USUAL = {"wide": 1.0, "jaw": 1.0, "chin": 1.0, "nose": 1.0, "ridge": 1.0, "cheek": 1.0, "lips": 1.0,
         "brow": 0.0062, "brow_tilt": 0.0, "brow_arch": 0.0025, "brow_high": 1.7300}
# Shapes of a face. The eyes are a choice of their own, so every shape goes with every pair of eyes.
FACES = {
    "m0": {},
    "m1": {"wide": 1.03, "jaw": 1.14, "chin": 1.45, "ridge": 1.6, "nose": 1.16, "cheek": 1.3, "lips": 0.9, "brow": 0.0082, "brow_tilt": 0.0016, "brow_arch": 0.001, "brow_high": 1.7285},
    "m2": {"wide": 0.95, "jaw": 0.86, "chin": 1.0, "ridge": 0.4, "nose": 1.05, "cheek": 1.6, "lips": 0.9, "brow": 0.0048, "brow_tilt": -0.0010, "brow_arch": 0.0035, "brow_high": 1.7325},
    "m3": {"wide": 1.05, "jaw": 1.08, "chin": 0.6, "ridge": 0.6, "nose": 0.92, "cheek": 0.3, "lips": 1.35, "brow": 0.0070, "brow_tilt": -0.0025, "brow_arch": 0.0030, "brow_high": 1.7320},
    "w0": {"wide": 0.96, "jaw": 0.88, "chin": 0.7, "ridge": 0.0, "nose": 0.76, "cheek": 0.8, "lips": 1.3, "brow": 0.0038, "brow_tilt": 0.0, "brow_arch": 0.0040, "brow_high": 1.7335},
    "w1": {"wide": 0.95, "jaw": 0.86, "chin": 1.1, "ridge": 0.3, "nose": 0.95, "cheek": 1.6, "lips": 1.05, "brow": 0.0046, "brow_tilt": 0.0008, "brow_arch": 0.0036, "brow_high": 1.7315},
    "w2": {"wide": 1.02, "jaw": 0.99, "chin": 0.4, "ridge": 0.0, "nose": 0.68, "cheek": 0.2, "lips": 1.45, "brow": 0.0040, "brow_tilt": -0.0025, "brow_arch": 0.0045, "brow_high": 1.7350},
    "w3": {"wide": 0.99, "jaw": 1.05, "chin": 1.0, "ridge": 0.5, "nose": 0.88, "cheek": 0.9, "lips": 1.6, "brow": 0.0056, "brow_tilt": 0.0, "brow_arch": 0.0015, "brow_high": 1.7320},
}
# People stand with the head a little forward, which lifts the outer corners to the eye. This takes it back.
NOD = 0.0013
# Half width, height, how much the outer corner lies above (or below) the inner one, thickness of the lid, and whether the
# lid has a fold. None is drawn up at the outer corner.
EYES = {
    "Almond": {"half": 0.0168, "high": 0.0148, "tilt": 0.0, "lid": 0.0026, "fold": True, "iris": 0.0066},
    "Round": {"half": 0.0158, "high": 0.0190, "tilt": 0.0, "lid": 0.0026, "fold": True, "iris": 0.0072},
    "Large": {"half": 0.0188, "high": 0.0182, "tilt": -0.0006, "lid": 0.0034, "fold": True, "iris": 0.0078},
    "Hooded": {"half": 0.0170, "high": 0.0126, "tilt": -0.0014, "lid": 0.0058, "fold": False, "iris": 0.0066},
    "Drooping": {"half": 0.0172, "high": 0.0150, "tilt": -0.0040, "lid": 0.0028, "fold": True, "iris": 0.0068},
    "Deep": {"half": 0.0160, "high": 0.0138, "tilt": 0.0, "lid": 0.0040, "fold": True, "iris": 0.0064},
}


class Head:
    def __init__(self, about):
        self.a = {**USUAL, **about}

    def section(self, z):
        rows = PROFILE
        z = min(max(z, rows[0][0]), rows[-1][0])
        i = next(i for i in range(len(rows) - 1) if z <= rows[i + 1][0])
        # Smooth between the rows, or the cheeks would show steps.
        p0, p1, p2, p3 = rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, len(rows) - 1)]
        t = (z - p1[0]) / (p2[0] - p1[0])
        out = []
        for k in (1, 2, 3):
            m1 = (p2[k] - p0[k]) / max(p2[0] - p0[0], 1e-6) * (p2[0] - p1[0])
            m2 = (p3[k] - p1[k]) / max(p3[0] - p1[0], 1e-6) * (p2[0] - p1[0])
            t2, t3 = t * t, t * t * t
            out.append((2 * t3 - 3 * t2 + 1) * p1[k] + (t3 - 2 * t2 + t) * m1 + (-2 * t3 + 3 * t2) * p2[k] + (t3 - t2) * m2)
        low = c.smooth(1.68, 1.60, z)
        out[0] *= self.a["wide"] * (1 + (self.a["jaw"] - 1) * low)
        return out

    def relief(self, x, z):
        """How far the features stand out from the plain oval."""
        a, side = self.a, abs(x)
        along = min(max((1.716 - z) / (1.716 - 1.668), 0.0), 1.0)
        nose = (0.003 + 0.021 * along ** 1.2) * c.smooth(1.652, 1.665, z) * c.smooth(1.735, 1.712, z) * bump(x, 0, 0.0085 + 0.0045 * along) * a["nose"]
        wings = 0.007 * bump(side, 0.0125, 0.006) * bump(z, 1.6625, 0.007) * a["nose"]
        ridge = 0.0045 * bump(z, 1.731, 0.010) * bump(side, 0.034, 0.026) * a["ridge"]
        socket = -0.0075 * bump(z, 1.709, 0.012) * bump(side, 0.034, 0.018)
        cheek = 0.0050 * bump(z, 1.681, 0.013) * bump(side, 0.050, 0.016) * a["cheek"]
        hollow = -0.0040 * bump(z, 1.640, 0.016) * bump(side, 0.050, 0.014) * a["cheek"]
        lips = (0.0065 * bump(z, 1.6385, 0.0050) + 0.0068 * bump(z, 1.6285, 0.0050)) * bump(x, 0, 0.017) * a["lips"]
        under = -0.0030 * bump(z, 1.615, 0.006) * bump(x, 0, 0.02)
        chin = 0.0065 * bump(z, 1.594, 0.013) * bump(x, 0, 0.018) * a["chin"]
        return nose + wings + ridge + socket + cheek + hollow + lips + under + chin

    def front(self, x, z, out=0.0):
        """The point of the face at this place, `out` metres in front of the skin."""
        wide, front, back = self.section(z)
        middle = 0.0
        share = min(abs(x) / wide, 1.0)
        y = middle + (front - middle) * (1 - share ** 2.4) ** (1 / 2.4)
        return (x, y - self.relief(x, z) - out, z)

    def round(self, turn, z, out=0.0):
        """The skull at an angle: 0 is the front, pi the back."""
        wide, front, back = self.section(z)
        s, k = math.sin(turn), math.cos(turn)
        deep = -front if k > 0 else back
        x = math.copysign(abs(s) ** 0.92, s) * (wide + out)
        y = -math.copysign(abs(k) ** 0.92, k) * (deep + out)
        return (x, y, z)

    def build(self, shape, skin, line=1.0, plain=False):
        """`plain` is for people who come in crowds: a third of the triangles."""
        half, behind = (4, 5) if plain else (9, 9)
        columns = [i / half for i in range(-half, half + 1)]
        columns = [math.copysign(abs(v) ** 1.25, v) for v in columns]  # closer together near the nose
        heights = [1.572, 1.578, 1.586, 1.594, 1.602, 1.610, 1.618, 1.625, 1.631, 1.6365, 1.642, 1.649, 1.655, 1.661, 1.667, 1.674, 1.682, 1.690,
                   1.698, 1.706, 1.714, 1.722, 1.730, 1.739, 1.752, 1.770, 1.790, 1.808, 1.824, 1.835, 1.842]
        if plain:
            heights = [1.572, 1.586, 1.602, 1.618, 1.631, 1.642, 1.655, 1.664, 1.682, 1.706, 1.730, 1.770, 1.815, 1.842]
        rings = []
        for z in heights:
            wide, _, back = self.section(z)
            ring = [shape.add(self.front(v * wide * 0.999, z), HEAD, skin, 0.0, line) for v in columns]
            ring += [shape.add((math.cos(t) * wide, max(math.sin(t), 0.0) * max(back, 0.004), z), HEAD, skin, 0.0, line) for t in (math.pi * i / behind for i in range(1, behind))]
            rings.append(ring)
        shape.loft(rings)
        for sign in (-1, 1):  # ears
            x = sign * self.section(1.69)[0]
            shape.tube([((x + sign * d, 0.016 + d * 0.5, 1.688), a, b) for d, a, b in ((-0.010, 0.012, 0.022), (0.004, 0.015, 0.028), (0.011, 0.017, 0.030), (0.013, 0.010, 0.020))],
                       5 if plain else 8, HEAD, skin, 0.0, 0.6, axis="x")

    # --- Brush marks

    def stroke(self, shape, path, tone, out=0.0012, accent=0.0):
        """path: [(x, upper z, lower z)] on the skin."""
        path = sorted(path)  # so that all strips look to the front
        rows = [[shape.add(self.front(x, z, out), HEAD, tone, accent, 0.0) for z in (up, low)] for x, up, low in path]
        for (a, b), (c_, d) in zip(rows, rows[1:]):
            shape.open.append((a, b, d, c_))

    def eyes(self, shape, tones, kind, plain=False):
        """tones: white, iris, ink."""
        e = EYES[kind]
        half, high = e["half"], e["high"]
        ex, ez, r = 0.0338, 1.7070, e["iris"]
        count = 4 if plain else 8
        steps = [i / count for i in range(count + 1)]
        arch = lambda t: math.sin(math.pi * (0.04 + 0.92 * t)) ** 0.75
        middle = lambda t: ez + (t * 2 - 1) * (e["tilt"] - NOD)
        up = lambda t: middle(t) + high * 0.58 * arch(t)
        low = lambda t: middle(t) - high * 0.42 * arch(t)
        for sign in (-1, 1):
            at = lambda t: sign * (ex + (t * 2 - 1) * half)
            self.stroke(shape, [(at(t), up(t), low(t)) for t in steps], tones["white"], 0.0006)
            # The lids cover a part of the iris, more of it in narrow eyes.
            ring = []
            for k in ((-0.9, 0, 0.9) if plain else (-1, -0.7, -0.25, 0.25, 0.7, 1)):
                t = (r * k / half + 1) / 2
                tall = r * math.sqrt(1 - k * k * 0.98)
                ring.append((at(t), min(ez + 0.0008 + tall, up(t)), max(ez + 0.0008 - tall, low(t))))
            self.stroke(shape, ring, tones["iris"], 0.0034)
            self.stroke(shape, [(sign * (ex + (t * 2 - 1) * half * 1.05), up(t) + e["lid"] * (0.45 + 0.55 * math.sin(math.pi * t)), up(t) - 0.0006) for t in steps], tones["ink"], 0.0040)
            if e["fold"] and not plain:
                self.stroke(shape, [(at(t), up(t) + e["lid"] + 0.0030 * arch(t), up(t) + e["lid"] + 0.0030 * arch(t) - 0.0008) for t in steps[1:]], tones["ink"], 0.0012)

    def marks(self, shape, tones):
        """Brows and mouth. tones: ink, brow, lip."""
        a = self.a
        for sign in (-1, 1):
            bz, thick = a["brow_high"], a["brow"]
            self.stroke(shape, [(sign * (0.0125 + 0.0440 * t), bz + (a["brow_tilt"] - NOD * 1.5) * (t * 2 - 1) + a["brow_arch"] * math.sin(math.pi * t) + thick * w,
                                 bz + (a["brow_tilt"] - NOD * 1.5) * (t * 2 - 1) + a["brow_arch"] * math.sin(math.pi * t) - thick * w)
                                for t, w in ((0, 0.30), (0.15, 0.52), (0.4, 0.55), (0.65, 0.46), (0.85, 0.28), (1, 0.05))], tones["brow"], 0.0014)
        full, wide = a["lips"], 0.0195
        bow = {-1: 0.0, -0.6: 0.0032, -0.22: 0.0058, 0: 0.0046, 0.22: 0.0058, 0.6: 0.0032, 1: 0.0}
        self.stroke(shape, [(k * wide, 1.6338 + bow[k] * full, 1.6330) for k in bow], tones["lip"], 0.0022)
        self.stroke(shape, [(k * wide * 0.92, 1.6332, 1.6330 - (1 - k * k) * 0.0066 * full) for k in bow], tones["lip"], 0.0022)
        self.stroke(shape, [(k * wide * 1.06, 1.6340 + 0.0006 * (1 - abs(k)), 1.6326 - 0.0004 * (1 - abs(k))) for k in bow], tones["ink"], 0.0032)

    def plain_marks(self, shape, tones):
        """The same in few strokes."""
        for s in (-1, 1):
            z, tilt, thick = self.a["brow_high"], self.a["brow_tilt"] - NOD * 1.5, self.a["brow"] * 0.6
            self.stroke(shape, [(s * x, z + tilt * t + thick * w, z + tilt * t - thick * w) for x, t, w in ((0.013, -1, 0.6), (0.034, 0, 1.0), (0.055, 1, 0.2))], tones["brow"], 0.0014)
        self.stroke(shape, [(x, 1.6338 + 0.0010 * w, 1.6325 - 0.0055 * w) for x, w in ((-0.019, 0.1), (0, 1.0), (0.019, 0.1))], tones["lip"], 0.0022)
        self.stroke(shape, [(x, 1.6342, 1.6324) for x in (-0.020, 0, 0.020)], tones["ink"], 0.0032)

    # --- Hair

    def hairline(self, turn):
        t = abs(turn)
        rows = [(0.0, 1.783), (0.45, 1.787), (0.80, 1.772), (1.12, 1.742), (1.32, 1.690), (1.50, 1.676), (1.66, 1.722), (1.95, 1.668), (2.35, 1.610), (3.15, 1.592)]
        i = next(i for i in range(len(rows) - 1) if t <= rows[i + 1][0])
        k = (t - rows[i][0]) / (rows[i + 1][0] - rows[i][0])
        k = k * k * (3 - 2 * k)
        return rows[i][1] + (rows[i + 1][1] - rows[i][1]) * k

    def cap(self, shape, tone, thick=0.011, line=1.0):
        """Hair combed back from a natural hairline."""
        count = 32
        rings = []
        for share, out in ((0.0, -0.003), (0.015, 0.45), (0.10, 0.85), (0.28, 1.0), (0.5, 1.05), (0.72, 1.0), (0.88, 0.9), (0.97, 0.7), (1.0, 0.6)):
            ring = []
            for i in range(count):
                turn = math.tau * i / count
                turn = turn if turn <= math.pi else turn - math.tau
                low = self.hairline(turn)
                z = low + (TOP - low) * share
                away = out if share == 0.0 else thick * out * (1.0 + 0.10 * (i % 2))
                x, y, z = self.round(turn, z, away)
                ring.append(shape.add((x, y, z + (away * 0.8 if share > 0.6 else 0.0)), HEAD, tone, 0.0, line if share > 0.05 else 0.3))
            rings.append(ring)
        shape.loft(rings)

    def moustache(self, shape, tone):
        for sign in (-1, 1):
            self.stroke(shape, [(sign * x, up, low) for x, up, low in ((0.002, 1.6490, 1.6440), (0.010, 1.6490, 1.6420), (0.019, 1.6450, 1.6370), (0.026, 1.6370, 1.6260), (0.029, 1.6240, 1.6140))], tone, 0.0030)

    def goatee(self, shape, tone, long=False):
        front = self.front(0, 1.604)[1]
        shape.tube([((0, front + 0.012, 1.612), 0.012, 0.012), ((0, front + 0.006, 1.598), 0.021, 0.016), ((0, front + 0.006, 1.578), 0.017, 0.013)]
                   + ([((0, front + 0.004, 1.54), 0.017, 0.011), ((0, front + 0.010, 1.50), 0.010, 0.008), ((0, front + 0.016, 1.455), 0.002, 0.002)] if long else [((0, front + 0.010, 1.560), 0.005, 0.004)]),
                   8, HEAD, tone)


def neck(shape, skin, thick=1.0):
    weights = lambda p: {HEAD: c.smooth(1.54, 1.60, p.z), "DEF-spine.003": 1 - c.smooth(1.54, 1.60, p.z)}
    shape.tube([((0, y, z), r * thick, r * 1.06 * thick) for y, z, r in ((0.030, 1.47, 0.066), (0.026, 1.52, 0.053), (0.020, 1.57, 0.049), (0.014, 1.63, 0.049))], 12, weights, skin, cap=False)
