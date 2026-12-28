"""Paints every picture of the opening film into assets/film. Usage: python3 tools/film/opening_paint.py <renders of cast.gd> <folder> [name ...]"""
import os
import sys
from multiprocessing import Pool

from ink_paint import *

RAW, OUT = sys.argv[1], sys.argv[2]
SOFT = ("b_wash", "c_mist", "f_wipe", "g_dusk", "h_sky")
raw = lambda name: load(os.path.join(RAW, name + ".png"))


def keep(name, picture, quality=80):
    if name in SOFT:  # clouds lose nothing at half the size; data/films.json shows them twice as large
        picture = fit(picture, picture.shape[1] // 2)
    save(os.path.join(OUT, name + ".webp"), picture, quality)


def fit(picture, wide):
    h, w = picture.shape[:2]
    data = Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8), "RGBA").resize((wide, round(h * wide / w)), Image.LANCZOS)
    return np.asarray(data, float) / 255


def dots(h, w, spots, size, seed):
    """Small wet dabs, such as moss and far trees."""
    out = np.zeros((h, w))
    rng = np.random.default_rng(seed)
    for x, y in spots:
        a, b = size * rng.uniform(0.6, 1.5), size * rng.uniform(0.4, 0.9)
        x0, x1, y0, y1 = int(max(x - a - 2, 0)), int(min(x + a + 3, w)), int(max(y - b - 2, 0)), int(min(y + b + 3, h))
        if x1 > x0 and y1 > y0:
            yy, xx = np.mgrid[y0:y1, x0:x1]
            out[y0:y1, x0:x1] = np.maximum(out[y0:y1, x0:x1], (1 - smooth(0.7, 1.1, np.hypot((xx - x) / a, (yy - y) / b))) * rng.uniform(0.5, 1))
    return out


def crags(h, w, seed, peaks, trees=0, **how):
    """Mountains whose outline breaks and steps, with moss and trees on the ledges."""
    made = mountains(h, w, seed, peaks, rough=how.pop("rough", 0.13), **how)
    y = np.mgrid[0:h, 0:w][0]
    if trees:
        rng = np.random.default_rng(seed)
        top = np.where(made[..., 3].max(axis=0) > 0.1, np.argmax(made[..., 3] > 0.1, axis=0), h)
        spots = []
        while len(spots) < trees:
            x = rng.integers(10, w - 10)
            if top[x] < h * 0.8:
                fall = rng.exponential(0.12) * (h - top[x])
                if rng.random() < 0.45:
                    spots += [(x + rng.normal(0, 13), top[x] + fall + rng.normal(0, 6)) for _ in range(7)]
                spots.append((x, top[x] + fall))
        made = over(made, paint(dots(h, w, spots, 5.5, seed) * how.get("dark", 0.8) * (1 - y / h * 0.6)))
    return made


def sea(h, w, seed, lines, dark=0.5):
    """Still water: a few long dry strokes, closer together towards the far shore."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w))
    for i in range(lines):
        y = 14 + (h - 40) * (i / lines) ** 1.5
        x, long = rng.uniform(-0.1, 0.8) * w, rng.uniform(0.15, 0.5) * w
        ink, _ = stroke((h, w), [(x, y), (x + long * 0.5, y + rng.uniform(-3, 3)), (x + long, y + rng.uniform(-2, 2))], 4 + 9 * i / lines, seed + i, dry=0.9, press=[(0, 0.1), (0.3, 0.8), (1, 0.1)])
        out = np.maximum(out, ink * rng.uniform(0.3, 1))
    return out * dark


def pine(h, w, foot, tall, seed, lean=0.2):
    """A pine in the old manner: a bent trunk and flat clouds of needles."""
    x, y = foot
    trunk, _ = stroke((h, w), [(x, y), (x + lean * tall * 0.3, y - tall * 0.35), (x + lean * tall * 0.1, y - tall * 0.65), (x + lean * tall * 0.6, y - tall)], tall * 0.07, seed, dry=0.3, press=[(0, 1), (0.6, 0.6), (1, 0.25)])
    out = trunk
    rng = np.random.default_rng(seed)
    needles = np.zeros((h, w))
    for k, (a, b, wide) in enumerate([(0.6, 1.0, 0.33), (0.1, 0.8, 0.4), (0.75, 0.68, 0.36), (-0.35, 0.55, 0.3), (0.65, 0.42, 0.26)]):
        cx, cy = x + (lean * b + (a - 0.35) * 0.55) * tall, y - b * tall
        limb, _ = stroke((h, w), [(x + lean * tall * b * 0.6, y - tall * (b - 0.1)), (cx, cy + 8)], tall * 0.025, seed + k, dry=0.4)
        out = np.maximum(out, limb)
        for _ in range(70):
            u, v = rng.uniform(-1, 1), rng.uniform(-1, 0.3)
            px, py = cx + u * wide * tall * 0.5, cy + v * wide * tall * 0.16 * (1 - u * u * 0.7)
            for turn in rng.uniform(-2.7, -0.4, 5):
                n = tall * 0.045
                t = np.linspace(0, 1, 14)
                xs, ys = (px + np.cos(turn) * n * t).astype(int), (py + np.sin(turn) * n * t).astype(int)
                good = (xs >= 0) & (ys >= 0) & (xs < w - 1) & (ys < h - 1)
                needles[ys[good], xs[good]] = 1
                needles[ys[good] + 1, xs[good]] = 0.8
    soft = nd.gaussian_filter(needles, 7)
    made = paint(np.clip(nd.gaussian_filter(needles, 0.6) * 1.1, 0, 1) * 0.85)
    made = over(paint(np.clip(soft * 2.6, 0, 0.55), MOSS * 0.75), made)
    return over(paint(out * 0.92), made)


# --- The river

def a_far():
    keep("a_far", crags(620, 1900, 3, [(.06, .5, .04, 1.7), (.14, .74, .05, 1.9), (.2, .45, .05, 1.4), (.33, .62, .045, 2.1), (.4, .4, .06, 1.3), (.55, .55, .05, 1.7), (.63, .82, .045, 2.2), (.69, .5, .05, 1.5), (.83, .66, .05, 1.8), (.94, .5, .05, 1.6)],
        dark=0.42, colour=INDIGO, strokes=0.35, trees=0))


def a_mid():
    keep("a_mid", crags(720, 1900, 11, [(.03, .7, .06, 2.0), (.1, .5, .06, 1.5), (.22, .34, .05, 1.8), (.74, .4, .05, 1.8), (.84, .78, .055, 2.1), (.92, .55, .07, 1.5)], trees=60, dark=0.8, strokes=0.8, tint=MOSS))


def a_near():
    h, w = 620, 1900
    ground = crags(h, w, 23, [(-.02, .5, .16, 1.6), (.14, .26, .08, 1.4), (1.02, .42, .13, 1.5), (.9, .2, .08, 1.4)], trees=60, dark=0.95, strokes=0.9)
    keep("a_near", over(over(ground, pine(h, w, (250, 460), 400, 5, 0.25)), pine(h, w, (1690, 470), 300, 9, -0.25)))


def a_water():
    keep("a_water", paint(sea(420, 1900, 5, 34, 0.55), INDIGO * 0.7))


def a_drop():
    keep("a_drop", trim(paint(splash((600, 600), (300, 300), 120, 8, 45)))[0])


def a_sun():
    y, x = np.mgrid[0:340, 0:340]
    disc = 1 - smooth(116, 122, np.hypot(x - 170, y - 170) + (noise(340, 340, 60, 2, 4) - 0.5) * 16)
    keep("a_sun", paint(disc * (0.62 + 0.38 * noise(340, 340, 120, 4, 4)) * 0.9, RED))


def a_boat():
    keep("a_boat", fit(trim(inkify(raw("a_boat"), 5, colour=0.4, dab=4))[0], 420))


# --- The duels

def duel(name):
    keep(name, trim(inkify(raw(name), sum(map(ord, name)), colour=0.6, fade=60, dab=7, ragged=0.6, shake=3))[0])


def b_wash():
    h, w = 900, 1600
    cloud = noise(h, w, 420, 31, 6)
    y, x = np.mgrid[0:h, 0:w]
    middle = np.exp(-(((x - 800) / 760) ** 2 + ((y - 470) / 330) ** 2) * 1.2)
    keep("b_wash", paint(smooth(0.42, 0.75, cloud * 0.8 + middle * 0.35) * 0.38 * middle ** 0.3, INDIGO * 0.8))


def slash(name, points, width, seed, colour, dry=0.55):
    ink, when = stroke((900, 1600), points, width, seed, dry=dry, press=[(0, 0.15), (0.12, 0.9), (0.45, 1), (0.8, 0.55), (1, 0.02)])
    rng = np.random.default_rng(seed)
    way = curve(points)
    spots = [way[rng.integers(len(way) // 3, len(way))] + rng.normal(0, width * 0.75, 2) for _ in range(70)]
    keep(name, paint(np.maximum(ink, dots(900, 1600, spots, 5, seed)) * 0.94, colour))


# --- Two armies

def army(name):
    side = -1 if name[2] == "l" else 1
    down = int(name[3])
    picture = raw(name)
    h, w = picture.shape[:2]
    figures = inkify(picture, 40 + side, colour=0.42, fade=26, dab=3, ragged=0.3, shake=1.3)
    rng = np.random.default_rng(5 + side)
    poles = np.zeros((h, w))
    flags = np.zeros((h, w))
    ys, xs = np.where(picture[..., 3] > 0.5)
    for i in range(34):  # spears, that sink with those who hold them
        k = rng.integers(len(xs))
        x, foot, long = xs[k], 370 + rng.uniform(-40, 50), rng.uniform(190, 260)
        turn = np.radians(rng.normal(0, 3) + side * -1 * (0, 38, 80)[down] * rng.uniform(0.92, 1.05))
        tip = (x + np.sin(turn) * long, foot - np.cos(turn) * long + (0, 20, 45)[down])
        base = (x, foot + (0, 20, 45)[down])
        ink, _ = stroke((h, w), [base, tip], 3.6, i, dry=0.15, press=[(0, 0.7), (0.9, 0.7), (0.93, 1.6), (1, 0.1)])
        poles = np.maximum(poles, ink)
        if i % 9 == 0:
            for j in range(5):
                a = (tip[0] + (base[0] - tip[0]) * 0.02 * j * 4, tip[1] + (base[1] - tip[1]) * 0.02 * j * 4 + 8)
                b, _ = stroke((h, w), [a, (a[0] + side * 34, a[1] + 7), (a[0] + side * 74, a[1] - 3 + rng.uniform(-6, 6))], 15, i + j, dry=0.6)
                flags = np.maximum(flags, b)
    keep(name, over(over(paint(poles * 0.85), paint(flags * 0.85, RED if side < 0 else INDIGO)), figures), 74)


def c_mist():
    h, w = 420, 1900
    y = np.mgrid[0:h, 0:w][0]
    veil = noise(h, w, 330, 17, 5, (0.45, 1.6))
    keep("c_mist", paint(np.clip(veil * 1.5 - 0.15, 0, 1) * np.sin(np.pi * np.clip(y / h, 0, 1)) ** 1.4 * 0.92, PAPER), 60)


def c_walk():
    sheet = np.concatenate([fit(inkify(raw("c_walk%d" % i), 6, colour=0.35, dab=4, fade=0, shake=1.6), 210) for i in range(6)], axis=1)
    keep("c_walk", sheet)


def seated(picture, seed):
    """Whoever sits in a wide robe: the upper body, and the cloth spread over crossed legs."""
    h, w = picture.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    figure = picture.copy()
    figure[..., 3] *= 1 - smooth(398, 408, y)
    lap = np.full((h, w), 9.0)
    lap = np.hypot((x - 350) / (92 + 128 * smooth(385, 500, y)), np.maximum(y - 470, 0) / 44)
    cloth = (1 - smooth(0.97, 1.0, lap)) * smooth(384, 392, y)
    robe = np.zeros((h, w, 4))
    tone = 0.80 - 0.24 * smooth(0.45, 1.0, np.abs(x - 350) / 220) - 0.2 * smooth(470, 515, y)
    robe[..., :3] = tone[..., None] * np.array([1.0, 0.98, 0.93])
    robe[..., 3] = cloth
    rim = cloth * smooth(0.93, 0.97, lap)
    robe = over(robe, paint(rim, INK))
    for i, points in enumerate([[(300, 400), (250, 460), (165, 498)], [(400, 400), (450, 460), (535, 498)], [(330, 410), (330, 470), (290, 508)], [(372, 410), (380, 470), (430, 506)], [(190, 500), (350, 476), (510, 500)]]):
        ink, _ = stroke((h, w), points, 7, seed + i, dry=0.4)
        robe = over(robe, paint(ink * cloth * 0.85))
    return over(robe, figure)


def c_sit():
    out = fit(trim(inkify(seated(raw("c_sit"), 3), 7, colour=0.35, dab=5, shake=2))[0], 460)
    y, x = np.mgrid[0:out.shape[0], 0:out.shape[1]].astype(float)
    for eye in (203, 233):  # the dabs swallow the small holes of the mask: level and round, as on the large one
        hole = np.clip(1.5 - np.hypot((x - eye) / 6.0, (y - 108) / 4.0) * 1.0, 0, 1)[..., None] ** 0.7
        out[..., :3] = out[..., :3] * (1 - hole) + np.array([0.09, 0.09, 0.11]) * hole
    keep("c_sit", out)


# --- The mask

def d_mask():
    h, w = 900, 800
    y, x = np.mgrid[0:h, 0:w].astype(float)
    cx = 400
    # Wide at the brow, narrower at the chin.
    half = 205 - 78 * smooth(430, 800, y) ** 1.5
    top, low = 110.0, 800.0
    edge = np.maximum(np.abs(x - cx) / half, 0) ** 2.4 + np.abs((y - (top + low) / 2) / ((low - top) / 2)) ** 2.6
    inside = 1 - smooth(0.985, 1.01, edge + (noise(h, w, 90, 3, 3) - 0.5) * 0.02)
    shade = 0.985 - 0.13 * smooth(-0.1, 1.0, (x - cx) / half) - 0.10 * smooth(0.55, 1.0, edge) - 0.05 * noise(h, w, 160, 5, 5)
    face = np.dstack([shade[..., None] * np.array([1.0, 0.975, 0.925]), inside])
    for eye in (-1, 1):  # round, level and empty
        ex, ey = cx + eye * 84, 420
        hole = np.hypot((x - ex) / 37, (y - ey) / 21)
        face = over(face, paint(np.exp(-np.clip(hole - 0.8, 0, 9) * 3.2) * 0.26 * inside, INDIGO * 0.8))
        face = over(face, paint(1 - smooth(0.93, 1.03, hole + (noise(h, w, 30, 9, 3) - 0.5) * 0.1), INK * 0.8))
    lines = [([(cx + 6, 400), (cx + 20, 500), (cx + 34, 560), (cx + 4, 578)], 9, 0.4), ([(cx - 50, 664), (cx - 4, 670), (cx + 52, 663)], 9, 0.75), ([(cx - 20, 700), (cx + 2, 704), (cx + 24, 699)], 7, 0.28)]
    for i, (points, width, dark) in enumerate(lines):
        ink, _ = stroke((h, w), points, width, 60 + i, dry=0.35)
        face = over(face, paint(ink * dark))
    # One hairline crack, which nobody has noticed yet.
    crack, _ = stroke((h, w), [(cx + 96, 118), (cx + 82, 190), (cx + 108, 252), (cx + 92, 318)], 4, 77, dry=0.2, press=[(0, 1), (1, 0.15)])
    face = over(face, paint(crack * 0.8))
    rim = inside * smooth(0.9, 1.0, edge) * 0.55
    keep("d_mask", trim(over(face, paint(rim * noise(h, w, 50, 8, 3) * 1.4)))[0], 88)


def hair(name, seed, strands):
    h, w = 900, 1100
    out = np.zeros((h, w))
    rng = np.random.default_rng(seed)
    for i, (x0, y0, x1, y1, bend, width) in enumerate(strands):
        for j in range(3):
            o = rng.normal(0, width * 0.3, 2)
            ink, _ = stroke((h, w), [(x0 + o[0], y0), ((x0 + x1) / 2 + bend + o[0], (y0 + y1) / 2 + o[1]), (x1 + o[0] * 2, y1 + o[1])], width, seed * 9 + i * 3 + j, dry=0.62, press=[(0, 0.9), (0.4, 1), (0.8, 0.5), (1, 0.05)])
            out = np.maximum(out, ink)
    keep(name, trim(paint(out * 0.96))[0])


def d_back():
    hair("d_back", 4, [(500, 90, 330, 890, -135, 130), (600, 90, 770, 890, 135, 130), (470, 110, 265, 800, -110, 110), (630, 110, 835, 800, 110, 110), (540, 60, 400, 880, -190, 120), (560, 60, 700, 880, 190, 120), (550, 20, 550, 330, 0, 330), (520, 80, 210, 640, -60, 60), (580, 80, 900, 600, 60, 60)])


def d_front():
    hair("d_front", 6, [(440, 60, 350, 800, -90, 34), (480, 50, 390, 640, -110, 22), (660, 60, 760, 840, 90, 36), (620, 50, 700, 560, 90, 20), (560, 40, 610, 330, 40, 14)])


def d_ring():
    h = 900
    turn = np.linspace(-1.9, 4.15, 40)
    ink, _ = stroke((h, h), [(450 + np.cos(a) * (385 + 6 * np.sin(3 * a)), 450 + np.sin(a) * (385 + 6 * np.cos(2 * a))) for a in turn], 44, 12, dry=0.75)
    keep("d_ring", paint(ink * 0.85))


# --- Peace

def e_row():
    one = trim(inkify(raw("e_house"), 21, colour=0.7, dab=4, shake=1.6, fade=16))[0]
    one = fit(one, 400)
    row = np.concatenate([one] * 5, axis=1)  # the very same house, five times
    h, w = row.shape[:2]
    y = np.mgrid[0:h, 0:w][0]
    under = nd.gaussian_filter1d(wobble(row[::-1], 5, 30, 3), 5, axis=0)
    under[..., 3] *= 0.42 * (1 - smooth(0.2, 0.85, y / h))
    keep("e_row", np.concatenate([row, under], axis=0), 78)


def e_birds():
    frames = []
    for lift in (-0.5, 0.15, 0.7, 0.15):
        out = np.zeros((360, 620))
        for row in range(3):
            for i in range(5):
                x, y = 70 + i * 116 + row * 14, 70 + row * 96
                for side in (-1, 1):
                    ink, _ = stroke(out.shape, [(x, y), (x + side * 18, y - 17 * lift - 5), (x + side * 40, y - 20 * lift + 6)], 7, 5, dry=0.3)
                    out = np.maximum(out, ink)
        frames.append(paint(out * 0.85))
    keep("e_birds", np.concatenate(frames, axis=1))


# --- Nineteen days

def f_tally():
    """Nineteen days in the old way of counting, five strokes to a sign. The second picture tells when each was laid."""
    h, w = 520, 1500
    ink, when = np.zeros((h, w)), np.ones((h, w))
    signs = [[(-105, -120), (108, -132)], [(2, -118), (-2, 118)], [(8, -8), (94, -16)], [(-74, -28), (-72, 114)], [(-140, 126), (146, 112)]]
    rng = np.random.default_rng(2)
    for n in range(19):
        cx, cy = 210 + (n // 5) * 360, 255 + (n // 5 % 2) * 10
        a, b = np.array(signs[n % 5][0]) + rng.normal(0, 4, 2), np.array(signs[n % 5][1]) + rng.normal(0, 4, 2)
        middle = (a + b) / 2 + rng.normal(0, 5, 2)
        one, t = stroke((h, w), [(cx + p[0], cy + p[1]) for p in (a, middle, b)], 40, 100 + n, dry=0.42, press=[(0, 0.75), (0.08, 1.05), (0.5, 0.72), (0.9, 0.95), (1, 0.35)])
        new = one > ink
        when = np.where(new & (one > 0.03), (n + t) / 19, when)
        ink = np.maximum(ink, one)
    keep("f_tally", paint(ink * 0.94, RED), 86)
    when = nd.grey_erosion(when, 5)
    Image.fromarray((when * 255).astype(np.uint8)).resize((w // 2, h // 2)).save(os.path.join(OUT, "f_tally_when.webp"), quality=90, method=6)


def f_war():
    figures = inkify(raw("f_war"), 33, colour=0.15, fade=40, dab=4, ragged=0.7, shake=2)
    h, w = figures.shape[:2]
    cloud = noise(h, w, 300, 44, 6)
    y = np.mgrid[0:h, 0:w][0] / h
    fire = paint(smooth(0.42, 0.8, cloud) * 0.6 * np.sin(np.pi * np.clip(y, 0, 1)) ** 0.8, RED)
    smoke = paint(smooth(0.45, 0.85, noise(h, w, 360, 45, 6)) * 0.55 * (1 - y) * smooth(0, 0.2, y))
    keep("f_war", over(over(smoke, fire), figures), 74)


def f_wipe():
    h, w = 900, 1900
    out = np.zeros((h, w))
    for i in range(5):
        ink, _ = stroke((h, w), [(-80, 130 + i * 165), (900, 90 + i * 172), (1980, 140 + i * 160)], 270, 70 + i, dry=0.05, press=[(0, 1), (1, 1)])
        out = np.maximum(out, ink)
    made = paint(np.clip(out * 1.05, 0, 1), PAPER)
    stain = smooth(0.5, 0.9, noise(h, w, 260, 71, 6, (0.4, 2.2)))[..., None] * 0.16
    made[..., :3] = made[..., :3] * (1 - stain) + RED * stain
    keep("f_wipe", made, 60)


# --- The cloth

def g_stage():
    h, w = 900, 1700
    y, x = np.mgrid[0:h, 0:w].astype(float)
    cloth = smooth(280, 290, x) * (1 - smooth(1410, 1420, x)) * smooth(90, 98, y) * (1 - smooth(612, 620, y))
    cloth = wobble(cloth, 6, 160, 3)
    folds = noise(h, w, 120, 8, 4, (6, 0.7))
    glow = np.exp(-(((x - 850) / 430) ** 2 + ((y - 370) / 260) ** 2))
    tone = 0.78 + 0.2 * glow - 0.13 * folds
    made = np.dstack([tone[..., None] * np.array([1.0, 0.965, 0.89]), cloth])
    for i, points in enumerate([[(282, 60), (276, 330), (284, 640)], [(1416, 60), (1422, 330), (1414, 640)], [(240, 84), (850, 74), (1460, 86)]]):
        ink, _ = stroke((h, w), points, 22, 90 + i, dry=0.3)
        made = over(made, paint(ink * 0.95))
    boards = inkify(raw("g_stage"), 51, colour=0.5, dab=4)
    a = fit(trim(boards)[0], 1420)
    room = np.zeros((h, w, 4))
    room[596:596 + min(a.shape[0], h - 596), 140:1560] = a[:h - 596]
    keep("g_stage", over(room, made), 80)


def g_shade():
    frames = []
    for i in range(5):
        shape = nd.gaussian_filter(raw("g_shade%d" % i)[..., 3], 5)
        frames.append(fit(paint(smooth(0.25, 0.8, shape + (noise(620, 520, 60, 3, 3) - 0.5) * 0.12) * 0.8, INK), 300))
    keep("g_shade", np.concatenate(frames, axis=1))


def g_five():
    keep("g_five", inkify(raw("g_five"), 61, colour=0.32, fade=50, dab=6, wash=0.2, shake=2.4))


def g_seats():
    """The first row: six cushions, and nobody on them."""
    h, w = 220, 1500
    y, x = np.mgrid[0:h, 0:w].astype(float)
    made = blank(h, w)
    for i in range(6):
        cx, cy = 150 + i * 240, 110
        r = np.hypot((x - cx) / 84, (y - cy) / 27)
        made = over(made, paint((1 - smooth(0.95, 1.03, np.hypot((x - cx) / 90, (y - cy - 14) / 30))) * 0.75))
        made = over(made, paint((1 - smooth(0.95, 1.02, r)) * 0.95, RED * 0.72 + 0.1))
        for k in (0.75, 0.42):
            made = over(made, paint(np.exp(-((r - k) / 0.05) ** 2) * 0.45))
    keep("g_seats", wobble(made, 3, 40, 5))


def g_dusk():
    h, w = 900, 1900
    y = np.mgrid[0:h, 0:w][0] / h
    cloud = noise(h, w, 420, 52, 6, (0.6, 1.6))
    keep("g_dusk", paint(np.clip(0.62 + 0.3 * cloud - 0.1 * y, 0, 0.95), INDIGO * 0.42 + INK * 0.45), 60)


# --- The dream

def crowd(name):
    keep(name, inkify(raw(name), 71, colour=0.16, fade=30, dab=4, wash=0.25, shake=1.6), 78)


def h_sky():
    h, w = 900, 1900
    y, x = np.mgrid[0:h, 0:w]
    cloud = noise(h, w, 520, 81, 6, (0.5, 1.8))
    light = np.exp(-(((x - 950) / 620) ** 2 + ((y - 330) / 90) ** 2))
    keep("h_sky", paint(np.clip(0.55 + 0.5 * cloud - 0.75 * light + 0.12 * (y / h), 0, 0.96)), 60)


# --- Morning

def i_mill():
    made = inkify(raw("i_mill"), 91, colour=0.8, dab=5, shake=2, wash=0.45)
    h, w = made.shape[:2]
    y = np.mgrid[0:h, 0:w][0] / h
    ground = paint(smooth(0.4, 0.8, noise(h, w, 300, 92, 5, (0.3, 2.2))) * 0.3 * smooth(0.55, 0.66, y) * (1 - smooth(0.85, 1, y)), OCHRE)
    keep("i_mill", over(ground, made), 80)


def i_broom():
    h, w = 900, 420
    pole, _ = stroke((h, w), [(300, 40), (232, 420), (190, 640)], 20, 3, dry=0.2, press=[(0, 0.8), (1, 1)])
    twigs = np.zeros((h, w))
    rng = np.random.default_rng(4)
    for i in range(70):
        a = rng.normal(0, 1)
        ink, _ = stroke((h, w), [(192 + a * 9, 620), (178 + a * 34, 730), (160 + a * 62 + rng.normal(0, 6), 850 + rng.normal(0, 14))], 7, 200 + i, dry=0.55, press=[(0, 1), (0.6, 0.8), (1, 0.1)])
        twigs = np.maximum(twigs, ink * rng.uniform(0.6, 1))
    made = over(paint(pole * 0.95, OCHRE * 0.55), paint(twigs * 0.95, OCHRE * 0.42))
    for k in (640, 668):
        ink, _ = stroke((h, w), [(160, k), (190, k + 7), (222, k + 2)], 13, k, dry=0.1)
        made = over(made, paint(ink, RED))
    keep("i_broom", trim(made)[0])


def i_leaf():
    ink, _ = stroke((90, 120), [(10, 60), (50, 38), (108, 30)], 34, 3, dry=0.35, press=[(0, 0.1), (0.35, 1), (0.7, 0.7), (1, 0.02)])
    keep("i_leaf", paint(ink * 0.9, OCHRE))


JOBS = {name: thing for name, thing in list(globals().items()) if len(name) > 2 and name[1] == "_" and callable(thing)}
for name in ("b1_l", "b1_r", "b2_l", "b2_r", "b3_l", "b3_r"):
    JOBS[name] = (duel, name)
for side in "lr":
    for down in range(3):
        JOBS["c_%s%d" % (side, down)] = (army, "c_%s%d" % (side, down))
JOBS["h_back"], JOBS["h_turn"] = (crowd, "h_back"), (crowd, "h_turn")
JOBS["b1_cut"] = (slash, "b1_cut", [(120, 700), (560, 520), (1050, 330), (1500, 250)], 120, 21, INK)
JOBS["b2_cut"] = (slash, "b2_cut", [(1420, 130), (1100, 260), (700, 520), (260, 800)], 130, 22, RED)
JOBS["b3_cut"] = (slash, "b3_cut", [(200, 240), (520, 640), (980, 740), (1440, 420)], 110, 23, INK)


def work(name):
    job = JOBS[name]
    job[0](*job[1:]) if isinstance(job, tuple) else job()
    return name


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool(4) as pool:
        for done in pool.imap_unordered(work, sys.argv[3:] or list(JOBS)):
            print(done, end=" ", flush=True)
