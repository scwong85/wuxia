"""Ink on paper, painted by numbers: washes, ridges, mist, brush strokes, and figures turned into paintings.

A picture is an array of height x width x 4: colour (0..1) and how much of it lies there. Needs numpy, scipy and pillow.
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

INK = np.array([0.105, 0.098, 0.125])
PAPER = np.array([0.945, 0.918, 0.855])
RED = np.array([0.66, 0.17, 0.11])
INDIGO = np.array([0.20, 0.31, 0.42])
OCHRE = np.array([0.66, 0.47, 0.27])
MOSS = np.array([0.33, 0.42, 0.33])


def noise(h, w, size, seed, octaves=4, stretch=(1.0, 1.0)):
    """Cloudy values around 0.5. `size` is the largest blot in pixels, `stretch` pulls it along y and x."""
    rng = np.random.default_rng(seed)
    total, weight, amount = np.zeros((h, w)), 0.0, 1.0
    for i in range(octaves):
        sy, sx = max(size * stretch[0] / 2 ** i, 1.5), max(size * stretch[1] / 2 ** i, 1.5)
        grid = rng.random((int(h / sy) + 4, int(w / sx) + 4))
        y, x = np.mgrid[0:h, 0:w]
        total += amount * nd.map_coordinates(grid, [y / sy + 1, x / sx + 1], order=3 if sy > 4 else 1, mode="nearest")
        weight += amount
        amount *= 0.55
    total /= weight
    return np.clip((total - total.mean()) / (total.std() * 5.0 + 1e-6) + 0.5, 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blank(h, w):
    out = np.zeros((h, w, 4))
    out[..., :3] = INK
    return out


def over(below, above):
    """Lays one picture on another of the same size."""
    a, b = above[..., 3:], below[..., 3:]
    there = a + b * (1 - a)
    colour = (above[..., :3] * a + below[..., :3] * b * (1 - a)) / np.maximum(there, 1e-6)
    return np.dstack([colour, there])


def paint(alpha, colour=INK):
    out = np.zeros(alpha.shape + (4,))
    out[..., :3] = colour
    out[..., 3] = np.clip(alpha, 0, 1)
    return out


def wobble(picture, amount, size, seed):
    """Shifts everything a little, so that no line stays straight."""
    h, w = picture.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    y += (noise(h, w, size, seed, 3) - 0.5) * 2 * amount
    x += (noise(h, w, size, seed + 1, 3) - 0.5) * 2 * amount
    if picture.ndim == 2:
        return nd.map_coordinates(picture, [y, x], order=1, mode="nearest")
    return np.dstack([nd.map_coordinates(picture[..., i], [y, x], order=1, mode="nearest") for i in range(picture.shape[2])])


def dabs(colour, r):
    """Kuwahara: every spot takes the calmest patch beside it, which leaves flat dabs with firm edges."""
    n = r + 1
    grey = colour.mean(axis=2)
    mean, square = nd.uniform_filter(grey, n), nd.uniform_filter(grey * grey, n)
    calm = square - mean * mean
    patches = [nd.uniform_filter(colour[..., i], n) for i in range(colour.shape[2])]
    best, out = np.full(grey.shape, np.inf), np.zeros_like(colour)
    for dy in (-r // 2, r // 2):
        for dx in (-r // 2, r // 2):
            rough = nd.shift(calm, (dy, dx), order=0, mode="nearest")
            better = rough < best
            best = np.where(better, rough, best)
            for i, patch in enumerate(patches):
                out[..., i] = np.where(better, nd.shift(patch, (dy, dx), order=0, mode="nearest"), out[..., i])
    return out


def inkify(picture, seed=1, colour=0.55, fade=0.0, dab=5, ragged=0.35, wash=0.35, shake=2.2):
    """Turns a render of the game into a painting. `colour` is how much pigment stays, `fade` how much of the foot dissolves."""
    h, w = picture.shape[:2]
    picture = wobble(wobble(picture, shake, 26, seed), shake * 2.2, 140, seed + 5)
    alpha = picture[..., 3]
    # Colour runs out over the edge a little, so that the rim is not dirty.
    solid = np.maximum(nd.gaussian_filter(alpha, 3), 1e-4)
    bled = np.dstack([nd.gaussian_filter(picture[..., i] * alpha, 3) / solid for i in range(3)])
    colours = picture[..., :3] * alpha[..., None] + bled * (1 - alpha[..., None])
    colours = dabs(colours, dab)
    grey = colours @ np.array([0.3, 0.59, 0.11])
    # The tones of ink: deep, middle, pale, and bare paper.
    tone = np.clip(grey * 1.15, 0, 1)[..., None]
    plain = INK * (1 - tone) + PAPER * tone
    mixed = plain * (1 - colour) + colours * colour
    # Wet pigment lies unevenly and gathers where it dries last: along the rim.
    cloud = noise(h, w, 90, seed + 9, 4)[..., None]
    mixed = mixed + (PAPER - mixed) * np.clip((cloud - 0.45) * wash * 2.2, 0, 0.6)
    inside = nd.distance_transform_edt(alpha > 0.5)
    rim = np.exp(-inside / 5.0)[..., None]
    mixed = mixed * (1 - rim * 0.45) + INK * rim * 0.45
    bristle = noise(h, w, 9, seed + 13, 3)
    edge = smooth(0.0, 1.0, alpha * (1 + ragged) - bristle * ragged * np.exp(-inside / 7.0) * 1.6)
    if fade > 0:
        rows = np.where(alpha.max(axis=1) > 0.3)[0]
        if len(rows):
            low = rows[-1]
            y = np.arange(h)[:, None] + (noise(h, w, 120, seed + 21, 4) - 0.5) * 160
            edge = edge * (1 - smooth(low - fade, low + 10, y))
    return np.dstack([np.clip(mixed, 0, 1), np.clip(edge, 0, 1)])


def ridge(w, seed, peaks, rough=0.05):
    """The outline of mountains: a height between 0 and 1 for each column. `peaks` is a list of (x, height, width, how blunt)."""
    x = np.linspace(0, 1, w)
    line = np.zeros(w)
    for at, tall, wide, blunt in peaks:
        line = np.maximum(line, tall * np.exp(-np.abs((x - at) / wide) ** blunt))
    jag = noise(3, w, w / 9, seed, 7)[1] - 0.5
    return np.clip(line + jag * rough * 2 * np.clip(line * 3, 0.3, 1.4), 0, 1)


def mountains(h, w, seed, peaks, dark=0.8, colour=INK, foot=0.75, strokes=0.6, rough=0.05, tint=None):
    """A range that is dark along its crest and dissolves into mist below."""
    line = h * (1 - ridge(w, seed, peaks, rough))
    y = np.mgrid[0:h, 0:w][0].astype(float)
    down = y - line
    inside = smooth(-1.5, 1.5, down + (noise(h, w, 8, seed + 2, 2) - 0.5) * 3)
    tall = np.maximum(h - line, 1.0)
    share = down / (tall * foot + 40)
    body = np.exp(-np.clip(share, 0, 9) * 2.3) * 0.75 + 0.12 * (1 - smooth(0.3, 1.0, share))
    slope = np.gradient(nd.gaussian_filter1d(line, 9))
    # Strokes fall along the slope and lie closer on the side away from the light.
    lean = np.cumsum(np.ones((h, w)), axis=0) * 0
    x = np.mgrid[0:h, 0:w][1] - np.clip(down, 0, None) / np.where(np.abs(slope) < 0.25, 3.0, np.clip(slope, -6, 6) + np.sign(slope) * 0.8)
    grain = noise(h, w * 2, 26, seed + 4, 4, (3.6, 0.55))
    fibres = nd.map_coordinates(grain, [y, np.clip(x + w / 2, 0, w * 2 - 1)], order=1) + lean
    shade = 0.55 + 0.45 * smooth(-0.8, 1.2, slope)[None, :]
    lines = smooth(0.52, 0.68, fibres) * np.exp(-np.clip(share, 0, 9) * 1.5) * shade
    cloud = noise(h, w, 260, seed + 7, 5)
    alpha = inside * np.clip(body * (0.55 + 0.75 * cloud) * shade * 1.15 + lines * strokes * 0.75, 0, 1)
    crest = inside * np.exp(-np.clip(down, 0, None) / 4.5) * (0.35 + 0.65 * noise(h, w, 60, seed + 8, 3)) * 0.75
    alpha = np.clip(np.maximum(alpha, crest), 0, 1) * dark * smooth(0.05, 0.14, tall / h)[None, :]
    alpha *= 1 - smooth(0.62, 1.0, share + (cloud - 0.5) * 0.7)
    out = paint(alpha, colour)
    if tint is not None:
        warm = smooth(0.15, 0.75, share)[..., None] * 0.7
        out[..., :3] = out[..., :3] * (1 - warm) + tint * warm
    return out


def curve(points, count=160):
    """A smooth way through some points."""
    p = np.asarray(points, float)
    if len(p) == 2:
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, count)[:, None]
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out, each = [], max(count // (len(p) - 3), 4)
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, each, endpoint=False)[:, None]
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-2][None]])


def stroke(shape, points, width, seed=1, dry=0.4, press=None, order=None):
    """One stroke of a brush. Gives how much ink lies there and, along the stroke, when it was laid (0 to 1)."""
    h, w = shape
    way = curve(points)
    steps = np.r_[0, np.cumsum(np.hypot(*np.diff(way, axis=0).T))]
    long = max(steps[-1], 1.0)
    t = steps / long
    if press is None:  # sets down heavily, thins, and lifts
        press = [(0, 0.55), (0.06, 1.0), (0.3, 0.8), (0.75, 0.75), (0.93, 0.5), (1, 0.05)]
    thick = np.interp(t, [a for a, _ in press], [b for _, b in press]) * width / 2
    pad = int(width) + 6
    x0, x1 = int(max(way[:, 0].min() - pad, 0)), int(min(way[:, 0].max() + pad, w))
    y0, y1 = int(max(way[:, 1].min() - pad, 0)), int(min(way[:, 1].max() + pad, h))
    ink, when = np.zeros((h, w)), np.ones((h, w))
    if x1 <= x0 or y1 <= y0:
        return ink, when
    mark = np.ones((y1 - y0, x1 - x0), bool)
    fine = np.vstack([way + (np.roll(way, -1, 0) - way) * f for f in (0.0, 0.5)])[:-1] if len(way) < 4000 else way
    cells = np.round(fine - [x0, y0]).astype(int)
    good = (cells[:, 0] >= 0) & (cells[:, 1] >= 0) & (cells[:, 0] < x1 - x0) & (cells[:, 1] < y1 - y0)
    if not good.any():
        return ink, when
    mark[cells[good, 1], cells[good, 0]] = False
    from scipy.spatial import cKDTree
    far = nd.distance_transform_edt(mark)
    ys, xs = np.where(far < width / 2 + 5)
    _, near = cKDTree(way).query(np.c_[xs + x0, ys + y0])
    ahead = np.gradient(way, axis=0)
    ahead /= np.maximum(np.hypot(*ahead.T), 1e-6)[:, None]
    away = np.c_[xs + x0, ys + y0] - way[near]
    side = ahead[near, 0] * away[:, 1] - ahead[near, 1] * away[:, 0]
    dist = np.hypot(*away.T)
    half = np.maximum(thick[near], 0.4)
    rng = np.random.default_rng(seed)
    hairs = nd.gaussian_filter1d(rng.random(400), 1.6)
    hairs = (hairs - hairs.min()) / np.ptp(hairs)
    across = np.clip((side / half * 0.5 + 0.5) * 380 + 10, 0, 399)
    hair = np.interp(across, np.arange(400), hairs)
    blots = noise(h, w, 14, seed + 3, 2)[ys + y0, xs + x0]
    gone = smooth(1.15 - dry, 1.35 - dry * 0.6, t[near] * 0.8 + hair * 0.45 + blots * 0.2)
    rough = half * (1 + (blots - 0.5) * 0.35)
    there = (1 - smooth(rough - 1.2, rough + 1.2, dist)) * (1 - gone * 0.95) * (0.8 + 0.2 * (1 - hair))
    ink[ys + y0, xs + x0] = there
    when[ys + y0, xs + x0] = t[near]
    return ink, when


def splash(shape, at, size, seed, drops=60):
    """A blot with drops flung around it."""
    h, w = shape
    y, x = np.mgrid[0:h, 0:w].astype(float)
    turn = np.arctan2(y - at[1], x - at[0])
    rng = np.random.default_rng(seed)
    rays = nd.gaussian_filter1d(rng.random(720), 3, mode="wrap")
    rays = (rays - rays.min()) / np.ptp(rays)
    reach = size * (0.55 + 0.75 * rays[((turn + np.pi) / (2 * np.pi) * 719).astype(int)] ** 2)
    out = 1 - smooth(reach - 5, reach + 4, np.hypot(x - at[0], y - at[1]) + (noise(h, w, 40, seed, 3) - 0.5) * size * 0.6)
    for _ in range(drops):
        a, d, r = rng.random() * 2 * np.pi, size * (0.8 + rng.exponential(0.55)), size * 0.045 * rng.exponential(1.0) + 1
        cx, cy = at[0] + np.cos(a) * d, at[1] + np.sin(a) * d
        out = np.maximum(out, 1 - smooth(r - 1, r + 1, np.hypot(x - cx, (y - cy))))
    return out


def load(path):
    return np.asarray(Image.open(path).convert("RGBA"), float) / 255


def trim(picture, room=6):
    """Cuts empty margins away. Tells where the rest was: x, y of its corner."""
    ys, xs = np.where(picture[..., 3] > 0.02)
    a, b, c, d = max(ys.min() - room, 0), ys.max() + room, max(xs.min() - room, 0), xs.max() + room
    return picture[a:b, c:d], (c, a)


def save(path, picture, quality=82):
    data = np.clip(picture, 0, 1).copy()
    data[..., :3] = np.where(data[..., 3:] > 0.004, data[..., :3], INK)
    Image.fromarray((data * 255 + 0.5).astype(np.uint8), "RGBA").save(path, quality=quality, method=6, alpha_quality=88)


def show(path, *layers):
    """For looking at: layers on paper."""
    h, w = layers[0].shape[:2]
    out = np.dstack([np.broadcast_to(PAPER, (h, w, 3)), np.ones((h, w))])
    for one in layers:
        out = over(out, one)
    Image.fromarray((out[..., :3] * 255).astype(np.uint8)).save(path)
