"""The shapes of the finely modelled heroes, measured on their painted portraits (art/source/portraits/man.jpg and woman.jpg).

Everything is a grid of points: rows along the piece, columns around it. A grid knows where it lies in the painted atlas,
so art/fine/paint.py can lay its brush on any point of the body. Metres; the person looks to -Y, their left is +X.
"""
import numpy as np

ROLES = ["skin", "hair", "cloth", "second", "trim", "sash", "legs", "boot", "sole", "lip", "white", "iris", "ink", "brow", "gold", "thing", "cord"]
ATLAS = (4096, 2048)
WIDER = 0.07  # the heads, against the measured ones
# Where each piece lies in the atlas, in pixels: left, top, width, height.
BOX = {"face": (0, 0, 1400, 1400), "ear": (1400, 0, 300, 400), "neck": (0, 1400, 700, 640), "hair": (710, 1410, 980, 630), "coat": (2060, 10, 2020, 1180), "skirt": (2060, 1200, 2020, 640), "band": (2060, 1850, 2020, 90), "sash": (2060, 1950, 2020, 90), "none": (1420, 420, 200, 200)}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(x, m, w):
    return np.exp(-((x - m) / w) ** 2)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def curve(points, n, closed=False):
    """A smooth line through the points (Catmull-Rom by length)."""
    p = np.asarray(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, n)[:, None]
    from scipy.interpolate import PchipInterpolator, CubicSpline
    t = np.r_[0, np.cumsum(np.maximum(np.linalg.norm(np.diff(p[:, :3] if p.shape[1] > 2 else p, axis=0), axis=1), 1e-6) ** 0.6)]
    return CubicSpline(t / t[-1], p)(np.linspace(0, 1, n))


def soft_min(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def ball(p, centre, radii):
    """Distance to an ellipsoid, near enough."""
    q = p - np.asarray(centre, float)
    r = np.asarray(radii, float)
    a = np.linalg.norm(q / r, axis=-1)
    b = np.linalg.norm(q / (r * r), axis=-1)
    return a * (a - 1) / np.maximum(b, 1e-9)


def stick(p, a, b, ra, rb):
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def cast(field, start, way, far, steps=160, near=0.0):
    """From `start` along `way`: the last point that is still inside."""
    t = np.linspace(near, far, steps)
    shape = np.broadcast_shapes(start.shape, way.shape)
    start, way = np.broadcast_to(start, shape), np.broadcast_to(way, shape)
    low = np.full(shape[:-1], near)
    for one in t:
        low = np.where(field(start + way * one) < 0, one, low)
    high = low + t[1] - t[0]
    for _ in range(14):
        mid = (low + high) / 2
        within = field(start + way * mid[..., None]) < 0
        low, high = np.where(within, mid, low), np.where(within, high, mid)
    return start + way * low[..., None]


class Grid:
    def __init__(self, points, role, place="none", uv=None, wrap=False, line=1.0, bones="body", normals=None, flip=False, out=None, flat=None):
        self.p = np.asarray(points, float)
        self.role, self.place, self.wrap, self.bones, self.flat = role, place, wrap, bones, flat
        n, m = self.p.shape[:2]
        self.line = np.broadcast_to(np.asarray(line, float), (n, m)).copy()
        if uv is None:
            uv = np.stack(np.broadcast_arrays(np.linspace(0, 1, m)[None, :], np.linspace(0, 1, n)[:, None]), -1)
        x, y, w, h = BOX[place]
        self.uv = np.stack([x + np.clip(uv[..., 0], 0, 1) * w, y + np.clip(uv[..., 1], 0, 1) * h], -1)
        q = self.p
        if wrap:
            q = np.concatenate([q[:, -2:-1], q, q[:, 1:2]], 1)
        du = np.gradient(q, axis=1)
        if wrap:
            du = du[:, 1:-1]
        dv = np.gradient(self.p, axis=0)
        normal = unit(np.cross(du, dv))
        weak = np.linalg.norm(np.cross(du, dv), axis=-1) < 1e-10
        # Which side is outside: away from the middle of each row, or as told.
        away = np.asarray(out, float) if out is not None else self.p - self.p.mean(1, keepdims=True)
        self.turned = bool((normal * away).sum() < 0)
        if flip:
            self.turned = not self.turned
        if self.turned:
            normal = -normal
        normal[weak] = unit(np.broadcast_to(away, self.p.shape)[weak] + 1e-6)
        self.n = normal if normals is None else normals

    def faces(self):
        n, m = self.p.shape[:2]
        i = np.arange(n * m).reshape(n, m)
        a, b, c, d = i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]
        quads = np.stack([a, b, c, d], -1).reshape(-1, 4)
        return quads[:, ::-1] if self.turned else quads


def tube(path, radii, role, sides=10, place="none", flat=1.0, line=1.0, bones="head", up=(0, 0, 1), twist=0.0, uv=None, ridges=None):
    """A rope along a path. radii: one for each point; `flat` squeezes it across `up`; ridges: (number, depth) of strands in it."""
    path, radii = np.asarray(path, float), np.broadcast_to(np.asarray(radii, float), (len(path),))
    along = unit(np.gradient(path, axis=0))
    side = unit(np.cross(along, np.asarray(up, float)) + 1e-7)
    high = np.cross(side, along)
    a = np.linspace(0, 2 * np.pi, sides + 1)[None, :] + np.linspace(0, twist, len(path))[:, None]
    r = np.broadcast_to(radii[:, None], a.shape).copy()
    if ridges:
        r *= 1 + ridges[1] * np.cos(ridges[0] * (a + np.linspace(0, ridges[2] if len(ridges) > 2 else 0, len(path))[:, None]))
    p = path[:, None] + side[:, None] * (np.cos(a) * r)[..., None] + high[:, None] * (np.sin(a) * r * flat)[..., None]
    return Grid(p, role, place, uv, True, line, bones)


# --- The head

class Face:
    """About: how this face differs. All heights are measured on the portraits: chin 0, crown 1."""
    MAN = dict(wide=1.0, jaw=1.0, chin=1.0, cheek=1.0, nose=1.0, wing=1.0, lips=1.0, eye_z=1.6985, eye_x=0.0372, nose_z=1.6475, mouth_z=1.6195, brow_z=1.7215)
    WOMAN = dict(wide=0.975, jaw=0.80, chin=0.72, cheek=1.12, nose=0.80, wing=0.94, lips=1.35, eye_z=1.6950, eye_x=0.0366, nose_z=1.6445, mouth_z=1.6185, brow_z=1.7190)
    MIDDLE = np.array([0.0, -0.004, 1.672])

    def __init__(self, woman):
        self.woman = woman
        self.a = dict(self.WOMAN if woman else self.MAN)

    def skull(self, p):
        return ball(p, (0, 0.014, 1.738), (0.0775 * self.a["wide"], 0.102, 0.092))

    def plain(self, p):
        """The oval without features."""
        a, x = self.a, np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        d = soft_min(self.skull(x), ball(x, (0, -0.024, 1.668), (0.0690 * a["wide"], 0.0735, 0.0910)), 0.030)
        d = soft_min(d, ball(x, (0.0285, -0.013, 1.650), (0.022 * (0.55 + 0.45 * a["jaw"]), 0.046, 0.030)), 0.032)  # jaw
        d = soft_min(d, ball(x, (0.0, -0.072, 1.5945), (0.022 * (0.5 + 0.5 * a["chin"]), 0.020, 0.0205)), 0.036)  # chin
        d = soft_min(d, ball(x, (0.0235, -0.046, 1.634), (0.023, 0.033, 0.036)), 0.030)  # full below the cheek bone
        return d

    def full(self, p):
        a = self.a
        x = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        ez, nz, mz = a["eye_z"], a["nose_z"], a["mouth_z"]
        d = self.plain(p)
        d = soft_min(d, ball(x, (0.0405, -0.054, 1.674), (0.0225, 0.022 + 0.002 * a["cheek"], 0.022)), 0.030)  # cheek bone
        d = soft_min(d, ball(x, (0.020, -0.0745, ez + 0.024), (0.030, 0.0160, 0.011)), 0.026)  # brow
        d = -soft_min(-d, ball(x, (a["eye_x"] - 0.007, -0.1200, ez + 0.001), (0.017, 0.0165, 0.0125)), 0.018)  # socket
        d = soft_min(d, ball(x, (a["eye_x"] - 0.001, -0.0715, ez - 0.001), (0.0205, 0.0195, 0.0155)), 0.008)  # eyeball and lids
        k = a["nose"]
        d = soft_min(d, stick(x, (0, -0.0905, ez + 0.008), (0, -0.0975 - 0.0125 * k, nz + 0.0100), 0.0058, 0.0080), 0.011)
        d = soft_min(d, ball(x, (0, -0.0990 - 0.0135 * k, nz + 0.0082), (0.0100, 0.0092, 0.0082)), 0.006)  # tip
        d = soft_min(d, ball(x, (0.0125 * a["wing"], -0.0990, nz + 0.0060), (0.0068, 0.0095, 0.0066)), 0.005)  # wings
        d = soft_min(d, ball(x, (0, -0.088, mz), (0.026, 0.0155, 0.014)), 0.012)  # the mound of the mouth
        full = a["lips"]
        d = soft_min(d, stick(x, (0, -0.1005, mz + 0.0036), (0.019, -0.0915, mz + 0.0008), 0.0036 * full ** 0.5, 0.0016), 0.004)
        d = soft_min(d, stick(x, (0, -0.0995, mz - 0.0048), (0.015, -0.0925, mz - 0.0026), 0.0044 * full ** 0.5, 0.0020), 0.004)
        d = -soft_min(-d, stick(x, (0, -0.1075, mz - 0.0004), (0.022, -0.0985, mz - 0.0002), 0.0016, 0.0010), 0.003)  # between the lips
        d = -soft_min(-d, ball(x, (0, -0.1135, mz - 0.0150), (0.018, 0.0115, 0.0060)), 0.010)  # above the chin
        d = -soft_min(-d, ball(x, (0, -0.1155, mz + 0.0150), (0.0035, 0.0125, 0.0070)), 0.004)  # below the nose
        return d

    def front(self, x, z):
        """The point of the face at this width and height."""
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
        start = np.stack([x, np.full_like(x, -0.004), z], -1)
        return cast(self.full, start, np.array([0, -1.0, 0]), 0.16)

    def direction(self, p):
        q = unit(np.asarray(p, float) - self.MIDDLE)
        return np.arctan2(q[..., 0], -q[..., 1]), np.arcsin(np.clip(q[..., 2], -1, 1))

    LEFT, LOW, HIGH = np.radians(104), np.radians(-72), np.radians(66)

    def uv(self, p):
        turn, lift = self.direction(p)
        return np.stack([0.5 + turn / self.LEFT * 0.5, 1 - (lift - self.LOW) / (self.HIGH - self.LOW)], -1)

    def pixels(self, x, z):
        u = self.uv(self.front(x, z))
        bx, by, w, h = BOX["face"]
        return u * (w, h) + (bx, by)

    def grid(self, across=112, down=104):
        # Closer together where the features are.
        s = np.linspace(-1, 1, across + 1)
        turn = np.pi * (0.42 * s + 0.58 * s * np.abs(s) ** 1.6)
        t = np.linspace(0, 1, down)
        lift = np.interp(t, [0, 0.10, 0.84, 1], np.radians([-89.9, -62, 46, 89.9]))
        a, e = np.meshgrid(turn, lift)
        way = np.stack([np.sin(a) * np.cos(e), -np.cos(a) * np.cos(e), np.sin(e)], -1)
        p = cast(self.full, self.MIDDLE, way, 0.20)
        plain = lambda field, q, h=0.0016: unit(np.stack([field(q + np.eye(3)[i] * h) - field(q - np.eye(3)[i] * h) for i in range(3)], -1))
        # The shade of a painted face is broad: the light mostly sees the oval and only a little of the features.
        normals = unit(plain(self.plain, p, 0.006) * 0.80 + plain(self.full, p, 0.0030) * 0.20)
        nose = bump(p[..., 0], 0, 0.022) * bump(p[..., 2], self.a["nose_z"] + 0.015, 0.045) * (p[..., 1] < -0.06)
        return Grid(p, "skin", "face", self.uv(p), True, 1.0, "head", normals)

    def ears(self):
        made = []
        for sign in (-1, 1):
            a = np.linspace(0, 2 * np.pi, 41)
            # Outline of an ear: broad above, narrow at the lobe.
            tall = np.where(np.sin(a) > 0, 0.0270, 0.0300)
            broad = 0.0165 * (1 + 0.20 * np.sin(a)) * np.where(np.cos(a) > 0, 1.0, 0.72)
            ox, oz = np.cos(a) * broad + 0.002 * np.sin(a), np.sin(a) * tall
            rows = []
            for r, h in ((0.0, -0.0030), (0.25, -0.0034), (0.45, -0.0018), (0.58, 0.0008), (0.70, 0.0002), (0.82, 0.0030), (0.92, 0.0044), (1.0, 0.0030), (1.03, 0.0), (0.97, -0.0035), (0.80, -0.0060), (0.45, -0.0140), (0.2, -0.0160)):
                h = h + 0.0022 * bump(a, 1.5 * np.pi, 0.5) * (r < 0.85) * (r > 0.3)  # the lobe is full
                rows.append(np.stack([h * np.ones_like(a), ox * r, oz * r], -1))
            p = np.stack(rows)
            turned = np.radians(38)  # it stands away from the head towards the back
            p = p * np.array([1.0, 1.12, 1.16])
            out, back = p[..., 0], p[..., 1]
            q = np.stack([out * np.cos(turned) + back * np.sin(turned), back * np.cos(turned) - out * np.sin(turned), p[..., 2]], -1)
            q[..., 1] += 0.14 * q[..., 2]  # leans back a little
            side = cast(self.full, np.array([0, 0.014, 1.677]), np.array([1.0, 0, 0]), 0.12)[0]
            q += (side + 0.0070, 0.0165, 1.6790 - (0.002 if self.woman else 0))
            q[..., 0] *= sign
            uv = np.stack([0.5 + p[..., 1] / 0.0538, 0.5 - p[..., 2] / 0.0789], -1)
            uv[8:] = (0.02, 0.02)
            made.append(Grid(q, "skin", "ear", uv, True, 0.9, "head", out=(sign, 0, 0) if False else q - np.array([sign * (side - 0.01), 0.016, 1.677])))
        return made


# --- Hair

def over(face, way, off):
    """A point `off` above the skull in this direction."""
    base = lambda p: soft_min(face.skull(p), face.plain(p), 0.004)
    return cast(base, face.MIDDLE, way, 0.20) + way * np.asarray(off)[..., None]


def grooves(u, seed, count=26, depth=0.0016):
    """Strands: the same along the whole flow, with a few that stand out."""
    rng = np.random.default_rng(seed)
    out = np.zeros_like(u)
    for f, k in ((count, 1.0), (count * 2.3, 0.45), (count * 0.37, 0.9)):
        out += k * np.abs(np.sin(np.pi * (f * u + rng.random() + 0.25 * np.sin(2 * np.pi * (u * 3 + rng.random()))))) - k * 0.6
    return out * depth


def way_of(turn, lift):
    turn, lift = np.radians(turn), np.radians(lift)
    return np.stack([np.sin(turn) * np.cos(lift), -np.cos(turn) * np.cos(lift), np.sin(lift)], -1)


def combed(face, lines, count, along, thick, seed, tight=0.35, edge=0.004, side_uv=(0.0, 1.0), line=1.0):
    """Hair laid along `lines`: each a list of (turn, lift, height over the skull / thick), from root to tie. Between the lines it is blended."""
    from scipy.interpolate import CubicSpline
    lines = np.asarray(lines, float)  # (k, j, 3)
    k = np.linspace(0, 1, len(lines))
    between = CubicSpline(k, lines)(np.linspace(0, 1, count))
    path = CubicSpline(np.linspace(0, 1, lines.shape[1]), between, axis=1)(np.linspace(0, 1, along))  # (count, along, 3)
    path = np.swapaxes(path, 0, 1)
    u = np.linspace(0, 1, count)[None, :] * np.ones((along, 1))
    v = np.linspace(0, 1, along)[:, None] * np.ones((1, count))
    off = thick * path[..., 2] + grooves(u, seed) * smooth(0, 0.10, v) * (1 - 0.3 * v)
    p = over(face, way_of(path[..., 0], path[..., 1]), off)
    uv = np.stack([side_uv[0] + u * (side_uv[1] - side_uv[0]), v], -1)
    return Grid(p, "hair", "hair", uv, False, line, "head", out=p - np.array([0, 0.01, 1.72]))


def lock(points, radii, seed=0, flat=0.45, bones="fall", sides=10, up=(0, 1, 0), line=0.8, n=26, place=(0.0, 0.3)):
    path = curve(points, n)
    r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii)
    u = np.linspace(place[0], place[1], sides + 1)[None, :] * np.ones((n, 1))
    v = np.linspace(0, 1, n)[:, None] * np.ones((1, sides + 1))
    return tube(path, r, "hair", sides, "hair", flat, line, bones, up, uv=np.stack([u, v], -1), ridges=(3, 0.10, 0.8))


def wisp(points, thick=0.0015, bones="head"):
    path = curve(points, 18)
    t = np.linspace(0, 1, 18)
    return tube(path, thick * np.sin(np.pi * (0.12 + 0.88 * t)) ** 0.7 + 0.00012, "hair", 4, "none", 0.8, 0.0, bones, (0.2, 1, 0.1))


def hair_of_man(face):
    """Combed up from the brow into a knot, tied with a strip of blue cloth."""
    made = []
    tie = (180, 58)
    turns = [-180, -160, -140, -118, -98, -84, -70, -56, -42, -26, -10, 0, 10, 26, 42, 56, 70, 84, 98, 118, 140, 160, 180]
    low = np.interp(np.abs(turns), [0, 10, 26, 42, 56, 70, 84, 98, 118, 140, 160, 180], [50.5, 52.5, 56.0, 57.0, 53.5, 40, 16, 16, -8, -30, -37, -38])
    lines = []
    knot = np.array([0, 0.046, 1.828]) - face.MIDDLE
    knot = knot / np.linalg.norm(knot)
    for a, l in zip(turns, low):
        root = way_of(a, l)
        row = []
        for s, h in ((0, -0.25), (0.05, 0.55), (0.2, 1.0), (0.45, 1.15), (0.7, 1.05), (0.88, 0.95), (1.0, 0.8)):
            angle = np.arccos(np.clip(root @ knot, -1, 1))
            d = (np.sin((1 - s * 0.93) * angle) * root + np.sin(s * 0.93 * angle) * knot) / np.sin(angle)
            row.append((*d, h))
        lines.append(row)
    from scipy.interpolate import CubicSpline, PchipInterpolator
    lines = np.asarray(lines)
    count, along = 190, 40
    at = np.interp(np.linspace(0, 1, count), np.linspace(0, 1, len(turns)), np.arange(len(turns))) / (len(turns) - 1)
    between = PchipInterpolator(np.linspace(0, 1, len(turns)), lines)(at)
    path = np.swapaxes(PchipInterpolator([0, 0.05, 0.2, 0.45, 0.7, 0.88, 1.0], between, axis=1)(np.linspace(0, 1, along) ** 1.3), 0, 1)
    u = np.linspace(0, 1, count)[None, :] * np.ones((along, 1))
    v = np.linspace(0, 1, along)[:, None] * np.ones((1, count))
    sweep = u + 0.010 * np.sin(v * 3.0) * np.sin(2 * np.pi * u)
    off = 0.0112 * path[..., 3] + (grooves(sweep, 4, 34, 0.0012) + grooves(sweep, 8, 9, 0.0034)) * smooth(0, 0.12, v) * (1 - 0.5 * smooth(0.7, 1, v))
    p = over(face, unit(path[..., :3]), off)
    p[:, -1] = p[:, 0]
    made.append(Grid(p, "hair", "hair", np.stack([u, v], -1), True, 0.9, "head", out=p - np.array([0, 0.01, 1.72])))
    c = np.array([0, 0.058, 1.858])
    lean = np.array([0, 0.42, 0.9075])
    made += knot_of_hair(c + lean * 0.004, lean, 0.0430, 0.0350, 11)
    for sign in (-1, 1):  # two loops lean out of it, as on the portrait
        made.append(lock([c + (sign * 0.006, 0.024, -0.020), c + (sign * 0.034, 0.020, -0.004), c + (sign * 0.040, 0.000, 0.016), c + (sign * 0.022, -0.016, 0.024), c + (sign * -0.004, -0.018, 0.014)], [0.007, 0.0135, 0.0165, 0.0150, 0.006], 2, 0.85, "head", 14, lean, 1.0, place=(0.2 + 0.3 * (sign > 0), 0.5 + 0.3 * (sign > 0))))
    made += band_and_tails(c - lean * 0.030, lean, 0.0335)
    for sign in (-1, 1):  # before the ears
        made.append(lock([(sign * 0.0705, -0.014, 1.742), (sign * 0.0755, -0.013, 1.705), (sign * 0.0755, -0.014, 1.676), (sign * 0.0735, -0.014, 1.655)], [0.0010, 0.0072, 0.0058, 0.0003], 3, 0.25, "head", 10, (sign, 0, 0), 0.25))
    made += [wisp(w) for w in (
        [(-0.024, -0.084, 1.797), (-0.036, -0.103, 1.784), (-0.0445, -0.106, 1.764), (-0.0460, -0.101, 1.741)],
        [(0.022, -0.086, 1.797), (0.033, -0.104, 1.784), (0.0415, -0.106, 1.764), (0.0425, -0.103, 1.739)],
        [(-0.058, -0.068, 1.776), (-0.074, -0.082, 1.765), (-0.083, -0.078, 1.742), (-0.082, -0.070, 1.716)],
        [(-0.055, -0.070, 1.778), (-0.077, -0.078, 1.770), (-0.089, -0.070, 1.748), (-0.090, -0.062, 1.728)],
        [(0.030, 0.088, 1.612), (0.036, 0.096, 1.598), (0.044, 0.094, 1.585), (0.052, 0.092, 1.580)],
        [(-0.024, 0.090, 1.610), (-0.030, 0.098, 1.594), (-0.040, 0.096, 1.582), (-0.046, 0.094, 1.578)],
        [(0.012, 0.072, 1.894), (0.026, 0.074, 1.901), (0.042, 0.076, 1.893), (0.049, 0.078, 1.878)])]
    return made


def knot_of_hair(c, lean, wide, high, seed):
    """Thick strands wound around each other."""
    made = []
    side = np.array([1.0, 0, 0])
    back = np.cross(lean, side)
    # Each loop: leaning to this side by so much, how wide, how high, how thick, where it begins.
    rng = np.random.default_rng(seed)
    for i, (to, tilt, r, h, thick, start) in enumerate(((0.3, 0.15, 0.62, -0.42, 0.40, 1.0), (2.3, 0.62, 0.52, 0.02, 0.42, 2.4), (5.0, 0.70, 0.50, 0.10, 0.40, 5.1), (0.9, 0.85, 0.42, 0.22, 0.38, 0.2))):
        t = np.linspace(0, 1, 40)
        a = start + rng.uniform(-0.2, 0.2) + 1.06 * 2 * np.pi * t
        rise = np.cos(a - to) * np.tan(tilt * 0.9) * r * 0.75
        path = c + (np.cos(a) * r * wide)[:, None] * side + (np.sin(a) * r * wide)[:, None] * back + (h * high + rise * high)[:, None] * lean
        thin = thick * wide * (0.35 + 0.65 * np.sin(np.pi * np.clip(0.05 + 0.9 * t, 0, 1)) ** 0.6)
        uv = np.stack([np.linspace(0.1 + i * 0.2, 0.28 + i * 0.2, 17)[None, :] * np.ones((40, 1)), np.linspace(0.05, 0.95, 40)[:, None] * np.ones((1, 17))], -1)
        made.append(tube(path, thin, "hair", 16, "hair", 0.95, 1.0, "head", lean, uv=uv, ridges=(6, 0.040, 1.6)))
    made.append(Grid(np.stack([c + (h * high) * lean + (np.cos(k)[:, None] * side + np.sin(k)[:, None] * back) * wide * q for h, q in ((-0.9, 0.5), (-0.4, 0.75), (0.2, 0.62), (0.62, 0.3), (0.66, 0.01)) for k in [np.linspace(0, 2 * np.pi, 25)]]), "hair", "hair", None, True, 0.0, "head"))
    return made


def band_and_tails(c, lean, wide):
    made = []
    side, back = np.array([1.0, 0, 0]), np.cross(lean, np.array([1.0, 0, 0]))
    a = np.linspace(0, 2 * np.pi, 49)
    for j, (low, high, grow) in enumerate(((-0.013, 0.001, 1.10), (-0.002, 0.011, 1.02))):
        rows = []
        for h, r in ((low, 0.90), (low, 1.02), (low * 0.5 + high * 0.5, 1.08), (high, 1.03), (high, 0.88)):
            tilt = 0.003 * np.sin(a + 1 + 2 * j)
            rows.append(c + (np.cos(a) * wide * r * grow)[:, None] * side + (np.sin(a) * wide * r * grow)[:, None] * back + (h + tilt)[:, None] * lean)
        uv = np.stack([np.linspace(0, 1, 49)[None, :] * np.ones((5, 1)), np.linspace(0, 1, 5)[:, None] * np.ones((1, 49))], -1)
        made.append(Grid(np.stack(rows), "trim", "band", uv, True, 0.8, "head"))
    knot = c + back * wide * 1.06
    back_way = np.sign(back[1])
    knot = np.array([0.0, c[1] + wide * 1.02, c[2] - 0.010])
    made.append(tube(curve([knot + (-0.012, 0.000, 0.002), knot + (0, 0.006, 0), knot + (0.012, 0.000, -0.002)], 9), [0.005, 0.009, 0.0105, 0.011, 0.0112, 0.011, 0.0105, 0.009, 0.005], "trim", 10, "band", 0.9, 0.8))
    for sign, swing, long in ((1, 0.030, 1.0), (-1, 0.018, 0.86)):  # two tails of cloth
        t = np.linspace(0, 1, 26)
        mid = curve([knot + (sign * 0.004, 0.006, 0), knot + (sign * 0.016, 0.030, -0.014 * long), knot + (sign * (0.022 + swing * 0.5), 0.044, -0.058 * long), knot + (sign * (0.024 + swing), 0.040, -0.108 * long), knot + (sign * (0.030 + swing), 0.052, -0.142 * long)], 26)
        half = np.interp(t, [0, 0.15, 0.5, 1], [0.004, 0.009, 0.013, 0.017])
        across = np.linspace(-1, 1, 9)
        front = np.zeros((26, 9, 3))
        for i in range(26):
            turn = 0.5 * np.sin(t[i] * 5 + sign)
            d = np.array([np.cos(turn), np.sin(turn) * 0.8, 0.15 * sign])
            front[i] = mid[i] + across[:, None] * half[i] * d + (0.0035 * np.cos(across * 4.2 + t[i] * 4))[:, None] * np.array([0, 1, 0]) * smooth(0, 0.3, t[i])
            front[i, :, 2] -= (t[i] > 0.97) * 0.007 * across * sign
        thick = np.array([0, 0.0016, 0])
        ring = np.concatenate([front, front[:, ::-1] + thick, front[:, :1]], 1)
        u = np.r_[np.linspace(0.05, 0.45, 9), np.linspace(0.45, 0.05, 9), 0.05]
        uv = np.stack([u[None, :] * np.ones((26, 1)), t[:, None] * np.ones((1, 19))], -1)
        made.append(Grid(ring, "trim", "band", uv, True, 0.8, "ribbon"))
    return made


def hair_of_woman(face):
    """Parted in the middle, swept over the temples and pinned up; the rest falls behind the shoulders."""
    made = []
    for sign in (-1, 1):
        s = sign
        # From the parting, line by line from the brow to the crown: down the side, over the ear, to the back.
        lines = [
            [(s * 0, 58, 0.1), (s * 15, 55, 0.8), (s * 37, 47, 1.1), (s * 58, 31, 1.1), (s * 78, 15, 1.1), (s * 102, 9, 1.25), (s * 132, 15, 1.15), (s * 164, 26, 1.0)],
            [(s * 0, 60, 0.5), (s * 21, 57.5, 1.2), (s * 42, 48, 1.35), (s * 63, 37, 1.35), (s * 84, 24, 1.35), (s * 108, 18, 1.35), (s * 136, 22, 1.2), (s * 166, 31, 1.0)],
            [(s * 0, 67, 0.7), (s * 32, 63, 1.35), (s * 52, 54, 1.45), (s * 74, 45, 1.45), (s * 95, 36, 1.4), (s * 117, 31, 1.3), (s * 142, 32, 1.2), (s * 168, 38, 1.0)],
            [(s * 0, 76, 0.85), (s * 52, 71, 1.35), (s * 70, 63, 1.45), (s * 92, 56, 1.4), (s * 111, 50, 1.35), (s * 131, 45, 1.3), (s * 150, 44, 1.2), (s * 170, 46, 1.0)],
            [(s * -40, 82, 1.0), (s * 88, 80, 1.25), (s * 118, 74, 1.3), (s * 134, 68, 1.3), (s * 146, 63, 1.25), (s * 156, 59, 1.2), (s * 166, 56, 1.1), (s * 174, 54, 1.0)]]
        made.append(polar_combed(face, lines, 78, 46, 0.0135, 7 + sign, (0.02, 0.48) if sign < 0 else (0.98, 0.52)))
    # The hair below, from the nape and behind the ears.
    turns = np.linspace(-180, 180, 25)
    from scipy.interpolate import PchipInterpolator
    a = np.linspace(82, 278, 110)
    low = np.interp(np.abs(a - 180), [0, 40, 62, 80, 98], [-34, -30, -14, 2, 12])
    t = np.linspace(0, 1, 22)
    lift = low[None, :] + (66 - low[None, :]) * t[:, None]
    u = np.linspace(0, 1, 110)[None, :] * np.ones((22, 1))
    p = over(face, way_of(a[None, :] * np.ones((22, 1)), lift), 0.011 * smooth(-0.05, 0.16, t)[:, None] + grooves(u, 9, 20, 0.0012))
    made.append(Grid(p, "hair", "hair", np.stack([u, t[:, None] * np.ones((1, 110))], -1), False, 0.9, "head", out=p - np.array([0, 0.01, 1.72])))
    c = np.array([0, 0.044, 1.857])
    lean = np.array([0, 0.26, 0.966])
    made += knot_of_hair(c, lean, 0.0540, 0.0270, 5)
    for sign in (-1, 1):  # two loops that hold the knot
        made.append(lock([c + (sign * 0.012, 0.040, -0.030), c + (sign * 0.042, 0.030, -0.014), c + (sign * 0.050, -0.006, 0.000), c + (sign * 0.030, -0.034, 0.000), c + (sign * 0.002, -0.040, -0.006)], [0.006, 0.0125, 0.014, 0.012, 0.005], 2, 0.8, "head", 12, lean))
    # The pin, a little aslant, with its thick end to the right.
    t = np.linspace(0, 1, 20)
    pin = np.array([-0.098, -0.004, 1.8790]) * (1 - t)[:, None] + np.array([0.100, 0.020, 1.8420]) * t[:, None]
    made.append(tube(pin, np.interp(t, [0, 0.03, 0.10, 0.2, 0.9, 1], [0.0016, 0.0062, 0.0066, 0.0040, 0.0028, 0.0006]), "cord", 10, "none", 0.8, 0.8))
    # Behind: broad locks side by side, tied loosely between the shoulder blades.
    rng = np.random.default_rng(3)
    for i, x in enumerate((-0.072, -0.052, -0.030, -0.010, 0.012, 0.032, 0.053, 0.073)):
        y = 0.100 - 5.5 * x * x
        end = 1.235 + rng.uniform(-0.02, 0.05) + abs(x) * 0.5
        made.append(lock([(x * 0.86, y - 0.018, 1.700), (x * 1.04, y + 0.004, 1.640), (x * 1.18, y + 0.022 + abs(x) * 0.1, 1.570), (x * 1.10, 0.150 - 2.0 * x * x, 1.480), (x * 0.52, 0.172, 1.395), (x * 0.60, 0.178, 1.330), (x * 0.42 + rng.uniform(-0.01, 0.01), 0.182, end)],
                         [0.012, 0.0185, 0.0205, 0.0190, 0.0125, 0.0140, 0.0006], i, 0.62, "fall", 10, (0, 1, 0), 0.8, 34, (0.1 * i, 0.1 * i + 0.16)))
    cord = [0.0, 0.177, 1.392]
    a = np.linspace(0, 2 * np.pi, 25)
    rows = [np.stack([np.cos(a) * 0.041 * r, 0.174 + np.sin(a) * 0.022 * r, np.full_like(a, 1.394 + h)], -1) for h, r in ((-0.008, 0.9), (-0.007, 1.04), (0, 1.1), (0.007, 1.04), (0.008, 0.9))]
    made.append(Grid(np.stack(rows), "trim", "band", None, True, 0.7, "fall"))
    for sign in (-1, 1):  # strands beside the face
        made.append(lock([(sign * 0.070, -0.050, 1.758), (sign * 0.0775, -0.052, 1.725), (sign * 0.0800, -0.044, 1.690), (sign * 0.0790, -0.040, 1.655), (sign * 0.0770, -0.044, 1.618)], [0.0025, 0.0052, 0.0046, 0.0028, 0.0003], 1, 0.5, "head", 8, (sign, 0, 0), 0.5))
    made += [wisp(w) for w in (
        [(0.016, -0.092, 1.797), (0.036, -0.103, 1.782), (0.050, -0.099, 1.757), (0.0575, -0.092, 1.726)],
        [(-0.016, -0.092, 1.797), (-0.036, -0.103, 1.782), (-0.051, -0.099, 1.759), (-0.0590, -0.091, 1.732)],
        [(-0.074, -0.045, 1.745), (-0.090, -0.046, 1.722), (-0.094, -0.040, 1.690), (-0.086, -0.036, 1.662)],
        [(0.076, -0.040, 1.700), (0.088, -0.038, 1.672), (0.086, -0.036, 1.640), (0.078, -0.040, 1.604)],
        [(-0.076, -0.042, 1.700), (-0.090, -0.040, 1.665), (-0.087, -0.038, 1.630), (-0.076, -0.044, 1.596)],
        [(0.050, 0.030, 1.866), (0.064, 0.026, 1.866), (0.070, 0.016, 1.852), (0.068, 0.006, 1.838)],
        [(-0.020, 0.030, 1.882), (-0.034, 0.020, 1.890), (-0.048, 0.006, 1.882), (-0.054, 0.000, 1.866)])]
    made += [wisp(w, 0.0013, "fall") for w in (
        [(0.085, 0.075, 1.63), (0.103, 0.085, 1.58), (0.108, 0.095, 1.54), (0.100, 0.110, 1.505)],
        [(-0.085, 0.075, 1.63), (-0.104, 0.085, 1.58), (-0.110, 0.095, 1.54), (-0.104, 0.108, 1.50)],
        [(0.02, 0.19, 1.33), (0.04, 0.20, 1.28), (0.035, 0.20, 1.22), (0.05, 0.20, 1.18)])]
    return made


def polar_combed(face, lines, count, along, thick, seed, side_uv):
    """Like combed(), but the blending is done on directions, so nothing tears at the crown."""
    from scipy.interpolate import PchipInterpolator
    lines = np.asarray(lines, float)
    way = way_of(lines[..., 0], lines[..., 1])
    both = np.concatenate([way, lines[..., 2:]], -1)
    k = PchipInterpolator(np.linspace(0, 1, len(lines)), both, axis=0)(np.linspace(0, 1, count))
    path = np.swapaxes(PchipInterpolator(np.linspace(0, 1, lines.shape[1]), k, axis=1)(np.linspace(0, 1, along)), 0, 1)
    u = np.linspace(0, 1, count)[None, :] * np.ones((along, 1))
    v = np.linspace(0, 1, along)[:, None] * np.ones((1, count))
    off = thick * path[..., 3] * smooth(-0.02, 0.05, u) + (grooves(u, seed, 15, 0.0014) + grooves(u, seed + 3, 4.5, 0.0036)) * smooth(0, 0.12, v) * smooth(0, 0.05, u)
    p = over(face, unit(path[..., :3]), off)
    uv = np.stack([side_uv[0] + u * (side_uv[1] - side_uv[0]), v], -1)
    return Grid(p, "hair", "hair", uv, False, 0.9, "head", out=p - np.array([0, 0.01, 1.72]))


# --- Clothes

class Clothes:
    def __init__(self, woman):
        self.woman = woman
        z = [1.02, 1.12, 1.22, 1.34, 1.42, 1.47, 1.505, 1.53, 1.56]
        if woman:
            w, d, c = [.138, .124, .134, .158, .164, .150, .108, .066, .045], [.116, .104, .116, .139, .134, .113, .086, .062, .045], [.016, .014, .012, .010, .016, .024, .032, .034, .03]
        else:
            w, d, c = [.152, .146, .157, .183, .191, .176, .128, .074, .05], [.122, .118, .130, .150, .146, .122, .094, .068, .05], [.016, .014, .014, .015, .020, .026, .033, .034, .03]
        self.rows = (z, w, d, c)

    def body(self, p):
        z, w, d, c = self.rows
        h = p[..., 2]
        W, D, C = (np.interp(h, z, v) for v in (w, d, c))
        x, y = np.abs(p[..., 0]) / W, np.abs(p[..., 1] - C) / D
        return ((x ** 2.3 + y ** 2.3) ** (1 / 2.3) - 1) * np.minimum(W, D) * 0.9

    def sleeve(self, p):
        x = np.abs(p[..., 0])
        slim = 0.86 if self.woman else 1.0
        r = np.interp(x, [0.10, 0.20, 0.32, 0.46, 0.60, 0.72], np.array([.062, .068, .076, .086, .100, .116]) * slim)
        hang = np.interp(x, [0.2, 0.46, 0.60, 0.72], [0.0, 0.010, 0.030, 0.052])
        y = (p[..., 1] - 0.062) / 1.10
        z = p[..., 2] - 1.434 + hang
        z = np.where(z < 0, z / 1.12, z)
        return np.sqrt(y * y + z * z) - r

    def coat(self, p):
        d = soft_min(self.body(p), np.where(np.abs(p[..., 0]) > 0.06, self.sleeve(p), 1.0), 0.050)
        return np.maximum(np.maximum(d, 1.045 - p[..., 2]), p[..., 2] - 1.540)

    def chest(self, x, z):
        """The point of the coat in front at this place."""
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float))
        return cast(self.coat, np.stack([x, np.full_like(x, 0.03), z], -1), np.array([0, -1.0, 0]), 0.24)

    def gap(self, z):
        """Half the width that the collar leaves open at this height."""
        return np.interp(z, [1.440, 1.470, 1.506, 1.532, 1.552, 1.60], [-0.02, 0.006, 0.038, 0.060, 0.070, 0.075]) * (0.94 if self.woman else 1.0)

    def upper(self):
        half = np.r_[np.linspace(0, 0.105, 15), np.linspace(0.115, 0.235, 22), np.linspace(0.25, 0.755, 35)]
        x = np.r_[-half[:0:-1], half]
        a = np.linspace(0, 2 * np.pi, 85)
        # 0 is straight down, then over the front, up, and down the back.
        way = np.stack([np.zeros_like(a), -np.sin(a), -np.cos(a)], -1)
        start = np.stack([x, np.full_like(x, 0.045), np.full_like(x, 1.425) - np.interp(np.abs(x), [0.2, 0.7], [0, 0.03])], -1)
        p = cast(self.coat, start[:, None], way[None], 0.46, 230)
        # Folds: across the bend of the arm, and hanging at the wide end.
        s, t = np.abs(x)[:, None], a[None, :]
        fold = 0.0042 * np.sin(s * 95 + 2.2 * np.sin(t + 0.6)) * bump(s, 0.47, 0.085) * (0.55 + 0.45 * np.cos(t - 2.6))
        fold = fold + 0.0060 * np.sin(5 * t + s * 9) * smooth(0.50, 0.70, s) + 0.0030 * np.sin(3 * t + s * 30) * bump(s, 0.27, 0.06)
        p = p + way[None] * fold[..., None]
        # Open at the throat: between the two halves of the collar the cloth turns inwards, hidden below them.
        gap = self.gap(p[..., 2]) + 0.018
        open_ = smooth(0.006, -0.004, np.abs(p[..., 0]) - gap) * (p[..., 2] > 1.440) * smooth(0.05, 0.02, p[..., 1])
        p[..., 1] += 0.045 * open_
        p[..., 2] -= 0.030 * open_
        uv = np.stack([0.5 + x[:, None] / 1.53 * np.ones_like(t), t / (2 * np.pi) * np.ones_like(s)], -1)
        made = [Grid(p, "cloth", "coat", uv, True, 1.0, "body")]
        for end, sign in ((0, -1), (-1, 1)):
            ring = p[end]
            mid = ring.mean(0)
            edge = lambda k, d: mid + (ring - mid) * k + np.array([sign * d, 0, 0])
            strip = np.stack([edge(0.97, -0.040), edge(1.035, -0.040), edge(1.05, -0.016), edge(1.045, 0.006), edge(0.97, 0.010), edge(0.95, 0.0)])
            made.append(Grid(strip, "trim", "band", None, True, 0.9, "body"))
            dark = np.stack([edge(0.955, 0.002), edge(0.86, -0.05), edge(0.55, -0.12)])
            made.append(Grid(dark, "ink", "none", None, True, 0.0, "body", flip=True))
        return made

    def skirt(self, low, to=None, role="cloth", wider=0.0):
        """`to`: how far down it really goes; it keeps the fall of the one that ends at `low`. `wider`: an apron over that one."""
        made = []
        k = 1.0 if to is None else (1.115 - to) / (1.115 - low)
        a = np.linspace(-np.pi, np.pi, 109)
        t = np.linspace(0, 1, 30)
        rng = np.random.default_rng(8)
        wander = sum(rng.uniform(0.2, 0.5) * np.sin(k * a + rng.uniform(0, 6)) for k in (1, 2, 3, 5))
        high = 1.115
        W0, D0 = (0.126, 0.106) if self.woman else (0.146, 0.118)
        def shell(t, grow=0.0):
            t, grow = t * k, grow + wider
            z = high + (low - high) * t
            f = 0.158 * min(t, 1.08) ** 1.08
            hips = 0.026 * bump(t, 0.26, 0.20) * (1.35 if self.woman else 1)
            r = 1 + (0.060 * smooth(0.04, 0.75, t)) * np.cos(13 * a + 1.6 * wander) + 0.025 * smooth(0.1, 1, t) * np.cos(5 * a + wander)
            x = np.sin(a) * (W0 + f + hips + grow) * r
            y = 0.014 - np.cos(a) * (D0 + f + hips * 0.8 + grow) * r
            z = z + 0.006 * np.cos(13 * a + 1.6 * wander) * t
            return np.stack([x, y, z], -1)
        p = np.stack([shell(v) for v in t])
        uv = np.stack([(a / (2 * np.pi) + 0.5)[None, :] * np.ones((30, 1)), t[:, None] * np.ones((1, 109))], -1)
        made.append(Grid(p, role, "skirt", uv, True, 1.0, "skirt"))
        hem = np.stack([shell(0.925, 0.0), shell(0.925, 0.0035), shell(0.965, 0.0042), shell(1.004, 0.0040), shell(1.006, -0.002)])
        made.append(Grid(hem, "trim", "band", None, True, 1.0, "skirt"))
        # The flap that lies on top: its edge runs from the hip to the hem, with the same trim.
        rows = []
        for v in np.linspace(0.0, 1.0, 30):
            whole = shell(v, 0.006)
            at = np.interp(v, [0, 1], [-0.50, -0.30])
            cut = np.interp(at + np.array([-0.060, -0.058, 0.0, 0.058, 0.060]) * (1.3 - 0.5 * v), a, whole[:, 0]), np.interp(at + np.array([-0.060, -0.058, 0.0, 0.058, 0.060]) * (1.3 - 0.5 * v), a, whole[:, 1]), np.interp(at + np.array([-0.060, -0.058, 0.0, 0.058, 0.060]), a, whole[:, 2])
            row = np.stack(cut, -1)
            row[0, 1] += 0.006; row[-1, 1] += 0.006
            rows.append(row)
        if not wider:
            made.append(Grid(np.stack(rows), "trim", "band", None, False, 0.8, "skirt", out=(0, -1, 0)))
        made.append(Grid(np.stack([shell(1.0, -0.004), shell(0.80, -0.045), shell(0.55, -0.07)]), "ink", "none", None, True, 0.0, "skirt", flip=True))
        return made

    def shoulder_band(self):
        """What a monk wears over the robe, from the left shoulder to the right hip."""
        a = np.linspace(0, 2 * np.pi, 61)
        along, front = unit(np.array([0.60, 0.0, 1.0])), np.array([0.0, -1.0, 0.0])
        side = np.cross(along, front)
        rows = []
        for w, high in ((-0.040, -0.004), (-0.040, 0.0095), (-0.014, 0.0120), (0.014, 0.0120), (0.040, 0.0095), (0.040, -0.004)):
            start = np.array([-0.018, 0.022, 1.315]) + side * w * np.ones((61, 1))
            way = np.cos(a)[:, None] * front + np.sin(a)[:, None] * along
            rows.append(cast(self.coat, start, way, 0.34) + way * high)
        return [Grid(np.stack(rows), "second", "band", None, True, 0.9, "body", out=np.stack(rows) - np.array([-0.018, 0.022, 1.315]))]

    def sash(self):
        made = []
        a = np.linspace(0, 2 * np.pi, 73)
        W, D = (0.131, 0.111) if self.woman else (0.153, 0.125)
        rows = []
        for z, r in ((1.052, 0.95), (1.054, 1.035), (1.066, 1.060), (1.078, 1.035), (1.082, 1.045), (1.096, 1.065), (1.108, 1.040), (1.112, 1.045), (1.126, 1.055), (1.140, 1.025), (1.143, 0.94)):
            tilt = 0.004 * np.sin(a + z * 90)
            rows.append(np.stack([np.sin(a) * W * r, 0.014 - np.cos(a) * D * r, z + tilt], -1))
        uv = np.stack([np.linspace(0, 1, 73)[None, :] * np.ones((11, 1)), np.linspace(0, 1, 11)[:, None] * np.ones((1, 73))], -1)
        made.append(Grid(np.stack(rows), "sash", "sash", uv, True, 0.9, "waist"))
        k = np.array([0.050, 0.014 - D * 1.045, 1.094])
        made.append(tube(curve([k + (-0.020, 0.004, 0.010), k + (0, -0.010, 0.002), k + (0.020, 0.004, -0.010)], 11), np.interp(np.linspace(0, 1, 11), [0, 0.3, 0.7, 1], [0.008, 0.017, 0.017, 0.008]), "sash", 12, "sash", 0.85, 0.9, "waist"))
        for dx, long, sway in ((0.000, 0.40, -0.012), (0.018, 0.31, 0.030)):
            t = np.linspace(0, 1, 22)
            zs = k[2] - 0.006 - long * t
            share = (1.115 - zs) / (1.115 - 0.42)
            ys = 0.014 - (D + 0.158 * np.clip(share, 0, 1) ** 1.08 + 0.026 * bump(share, 0.26, 0.2)) * 1.03 - 0.012
            half = np.interp(t, [0, 0.12, 1], [0.008, 0.019, 0.025])
            across = np.linspace(-1, 1, 7)
            front = np.stack([k[0] + dx + sway * t[:, None] ** 1.5 + across[None] * half[:, None], ys[:, None] + 0.004 * np.sin(across[None] * 3 + 5 * t[:, None]) + 0.010 * (across[None] * half[:, None]) , zs[:, None] + 0.012 * (t[:, None] > 0.97) * across[None]], -1)
            ring = np.concatenate([front, front[:, ::-1] + (0, 0.003, 0), front[:, :1]], 1)
            uv = np.stack([np.r_[np.linspace(0, 0.3, 7), np.linspace(0.3, 0, 7), 0][None, :] * np.ones((22, 1)), t[:, None] * np.ones((1, 15))], -1)
            made.append(Grid(ring, "sash", "sash", uv, True, 0.9, "skirt"))
        return made

    def collars(self):
        """Left over right, as in the portraits: to the viewer it is a y. Below it the white of the shirt."""
        made = []
        wide = 0.94 if self.woman else 1.0
        for sign, lift in ((-1, 0.0), (1, 0.0050)):
            for role, inner, outer, up in (("second", 0.0, 0.020, 0.0035), ("collar", 0.0105, 0.052, 0.0065)):
                edge = lambda off: np.array([  # from the nape over the shoulder and across the chest
                    (0.0, 0.092 + off * 0.50, 1.586 - off * 0.90), (0.040, 0.082 + off * 0.5, 1.584 - off * 0.85), (0.0640 + off * 0.55, 0.046, 1.572 - off * 0.98),
                    (0.0660 + off * 0.66, 0.004 - off * 0.1, 1.552 - off * 0.84), (0.0575 + off * 0.82, -0.040 - off * 0.3, 1.532 - off * 0.52), (0.0360 + off * 0.88, -0.08, 1.506 - off * 0.42),
                    (0.0040 + off * 0.86, -0.1, 1.470 - off * 0.50), (-0.044 + off * 0.86, -0.1, 1.384 - off * 0.50), (-0.084 + off * 0.9, -0.1, 1.262 - off * 0.40), (-0.110 + off * 0.95, -0.1, 1.090 - off * 0.2)])
                n = 64
                strips = []
                for share, high in ((0.0, -0.006 if role == "second" else -0.001), (0.0, 1.0), (0.12, 1.25), (0.5, 1.15), (0.88, 1.0), (1.0, 0.75), (1.0, -0.006)):
                    off = inner + (outer - inner) * share
                    line = curve(edge(off) * (wide, 1, 1), n)
                    t = np.linspace(0, 1, n)
                    on = self.chest(line[:, 0], np.minimum(line[:, 2], 1.53))
                    k = smooth(1.535, 1.475, line[:, 2]) * (line[:, 1] < 0.03)
                    line[:, 1] = line[:, 1] + (on[:, 1] - line[:, 1]) * k
                    push = (up + lift * smooth(0.25, 0.5, t)) * high if high > 0 else high
                    out = np.stack([np.where(t < 0.5, unit(line - (0, 0.03, 0))[:, 0], 0) * 0 + np.sin(np.minimum(t * 4.2, np.pi)) * 0.9, np.where(t < 0.28, 1 - t / 0.14, -1.0), np.full(n, 0.10)], -1)
                    line = line + unit(out) * np.broadcast_to(push, n)[:, None]
                    # Nowhere below the coat.
                    for _ in range(6):
                        d = self.coat(line)
                        h = 0.002
                        slope = unit(np.stack([self.coat(line + np.eye(3)[i] * h) - self.coat(line - np.eye(3)[i] * h) for i in range(3)], -1))
                        want = (up + lift * smooth(0.25, 0.5, t)) * max(high, 0.0) + (0.0005 if high > 0 else -0.004)
                        line = line + slope * np.where((line[:, 2] < 1.56) & (d < want), want - d, 0)[:, None]
                    if sign < 0:  # the lower half goes inside the coat where the upper one has crossed it
                        line[:, 1] += 0.030 * np.maximum(smooth(-0.004, -0.020, line[:, 0]), smooth(1.398, 1.380, line[:, 2])) * (line[:, 1] < 0.03)
                    strips.append(line)
                p = np.stack(strips + strips[:1], 1)
                p[..., 0] *= sign
                uv = np.stack([np.linspace(0, 1, n)[:, None] * np.ones((1, 8)), np.array([0, 0, 0.12, 0.5, 0.88, 1, 1, 0])[None, :] * np.ones((n, 1))], -1)
                tone = role if role != "collar" else ("cloth" if self.woman else "trim")
                made.append(Grid(p, tone if role == "collar" else "white", "band" if role == "collar" else "none", uv, True, 0.9 if role == "collar" else 0.55, "body"))
        return made

    def neck(self, face):
        """The neck and what the collar leaves open below it."""
        k = 0.86 if self.woman else 1.0
        a = np.linspace(-np.pi, np.pi, 57)
        zs = np.linspace(1.395, 1.640, 34)
        rows = []
        for z in zs:
            r = np.interp(z, [1.395, 1.50, 1.54, 1.59, 1.64], [0.075, 0.064, 0.0545, 0.0500, 0.0500]) * k
            cy = np.interp(z, [1.40, 1.52, 1.64], [0.036, 0.024, 0.010])
            p = np.stack([np.sin(a) * r, cy - np.cos(a) * r * 1.04, np.full_like(a, z)], -1)
            p[:, 1] -= 0.0035 * bump(z, 1.583, 0.014) * bump(a, 0, 0.22) * (0 if self.woman else 1)  # throat
            p[:, 1] -= 0.0030 * bump(np.abs(a), np.interp(z, [1.49, 1.62], [0.22, 1.25]), 0.20) * smooth(1.47, 1.52, z)  # the two cords of the neck
            on = self.chest(np.clip(p[:, 0], -0.07, 0.07), np.full_like(a, min(z, 1.525)))[:, 1] - 0.0016
            near = smooth(1.535, 1.475, z) * (np.cos(a) > 0) * smooth(0.0, 0.35, np.cos(a))
            p[:, 1] += (np.minimum(on, p[:, 1]) - p[:, 1]) * near
            p[:, 1] += 0.014 * smooth(0.012, 0.022, np.abs(p[:, 0]) - self.gap(p[:, 2])) * (z < 1.50) * (np.cos(a) > 0)
            rows.append(p)
        uv = np.stack([np.clip(0.5 + a / (2 * np.radians(110)), 0, 1)[None, :] * np.ones((34, 1)), 1 - np.linspace(0, 1, 34)[:, None] * np.ones((1, 57))], -1)
        return Grid(np.stack(rows), "skin", "neck", uv, True, 1.0, "neck")


def boots(woman):
    """Shafts with a turned edge, and a cord wound around them; the feet themselves are in build_fine.py."""
    made, a = [], np.linspace(0, 2 * np.pi, 33)
    for sign in (-1, 1):
        def ring(z, r, lift=0.0):
            y = np.interp(z, [0.09, 0.16, 0.24, 0.36], [0.034, 0.042, 0.040, 0.034])
            crease = 0.0022 * np.sin(z * 190 + 2 * np.cos(a)) * bump(z, 0.135, 0.035)
            return np.stack([sign * np.interp(z, [0.1, 0.3], [0.088, 0.091]) + np.cos(a) * (r + crease), y + np.sin(a) * (r * 1.12 + crease), z + lift * np.sin(a)], -1)
        zs = np.linspace(0.095, 0.345, 26)
        shaft = np.stack([ring(z, np.interp(z, [0.095, 0.13, 0.20, 0.28, 0.345], [0.040, 0.041, 0.048, 0.060, 0.066])) for z in zs])
        made.append(Grid(shaft, "boot", "none", None, True, 1.0, "body"))
        made.append(Grid(np.stack([ring(z, r, -0.010) for z, r in ((0.335, 0.062), (0.335, 0.069), (0.352, 0.071), (0.368, 0.070), (0.370, 0.060))]), "trim", "band", None, True, 1.0, "body"))
        for z in (0.165, 0.182):
            made.append(Grid(np.stack([ring(z + h, np.interp(z, [0.13, 0.20], [0.041, 0.048]) + r, 0.006 * (1 if z < 0.17 else -1)) for h, r in ((-0.005, 0.0), (-0.004, 0.0035), (0.004, 0.0035), (0.005, 0.0))]), "cord", "none", None, True, 0.6, "body"))
    return made


def whole(woman):
    face, clothes = Face(woman), Clothes(woman)
    made = [face.grid(), *face.ears(), *(hair_of_woman if woman else hair_of_man)(face), clothes.neck(face), *clothes.upper(), *clothes.collars(), *clothes.sash(), *clothes.skirt(0.31 if not woman else 0.29), *boots(woman)]
    for g in made:  # the portraits are broader in the face than a measured head; the atlas stays as it is
        if g.bones == "head":
            if g.place == "face":  # and finer towards the chin
                g.p[..., 0] *= 1 - (0.05 if woman else 0.10) * smooth(1.668, 1.605, g.p[..., 2])
            g.p[..., 0] *= 1 + WIDER * smooth(1.555, 1.60, g.p[..., 2])
    return face, clothes, made


# For the game: every how many rows and columns of a grid stay. What is thin keeps its columns.
FEWER = {"face": (2, 2), "ear": (2, 2), "neck": (3, 2), "coat": (4, 2), "skirt": (4, 2)}


def thin(g):
    """The same piece with fewer points. The way it faces is kept from the fine one, so the light falls as before."""
    n, m = g.p.shape[:2]
    down, across = FEWER.get(g.place, (2 if n >= 16 else 1, 3 if m >= 60 and n < 12 else 2 if m >= 13 else 1))
    if g.place == "skirt" or (g.bones == "skirt" and m == 109):
        across = 3  # the folds of the cloth and of its hem stay together
        down = 4 if n > 12 else 1
    i, j = [np.unique(np.r_[np.arange(0, k, by), k - 1]) for k, by in ((n, down), (m, across))]
    for what in ("p", "n", "uv", "line"):
        setattr(g, what, getattr(g, what)[np.ix_(i, j)])
    return g


def for_the_game(folder, name, grids, more):
    """Three pieces with two pictures: the head, what is tied into the hair, the clothes. The left half of the atlas belongs to the head, the right half to the rest."""
    parts = {"Head": [], "Ties": [], "Wear": [], "Mid": [], "Long": [], "Short": [], "Apron": [], "Band": []}
    skirts = [(g, "Mid") for g in grids if g.bones == "skirt" and g.role != "sash"]
    known = {id(g) for g, _ in skirts}
    for g, own in [(g, "") for g in grids if id(g) not in known] + skirts + [(g, part) for part, made in more.items() for g in made]:
        thin(g)
        right = g.uv[..., 0].min() >= 2048
        head = g.bones in ("head", "neck", "fall", "ribbon")
        g.uv = g.uv - (2048 * right, 0)
        if not head and not right:
            g.uv = np.ones_like(g.uv)  # the corner, where nothing is painted
        parts[own if own else "Wear" if not head else "Ties" if right else "Head"].append(g)
    for part, made in parts.items():
        save(f"{folder}/game_{name}_{part}.npz", made, (2048, 2048))


def save(path, grids, atlas=ATLAS):
    """One file that Blender reads: see art/blender/build_fine.py."""
    base, out = 0, {k: [] for k in ("p", "n", "uv", "role", "line", "soft", "bones", "faces")}
    names = ["head", "neck", "body", "waist", "skirt", "fall", "ribbon"]
    for g in grids:
        count = g.p.shape[0] * g.p.shape[1]
        out["p"].append(g.p.reshape(-1, 3)); out["n"].append(g.n.reshape(-1, 3)); out["uv"].append((g.uv / atlas).reshape(-1, 2))
        out["role"].append(np.full(count, ROLES.index(g.role))); out["line"].append(g.line.reshape(-1)); out["bones"].append(np.full(count, names.index(g.bones)))
        out["soft"].append(np.full(count, float(g.place in ("face", "ear", "neck"))))  # skin: softer shade, brown lines
        out["faces"].append(g.faces() + base)
        base += count
    np.savez(path, **{k: np.concatenate(v) for k, v in out.items()}, names=names)
    return base, sum(len(f) for f in out["faces"])


if __name__ == "__main__":
    import sys
    for name in ("man", "woman"):
        _, clothes, made = whole(name == "woman")
        print(name, save(f"{sys.argv[1]}/{name}.npz", made))
        low = 0.29 if name == "woman" else 0.31
        for_the_game(sys.argv[1], name, made, {"Long": clothes.skirt(low, 0.15), "Short": clothes.skirt(low, 0.56), "Apron": clothes.skirt(low, 0.66, "second", 0.005)[:2], "Band": clothes.shoulder_band()})
