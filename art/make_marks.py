"""Paints the three sheets of small ink pictures that the styles leave behind.

assets/textures/marks.png  what stays on the ground, 6 x 5 pictures; the top of each points where the blow went
assets/textures/falls.png  what falls through the air, 6 x 4 pictures
assets/textures/stands.png  what stands up for a moment, 6 x 5 pictures; the bottom is the ground

Red: how much ink. Green: when it appears, 0 first and 1 last. Blue: 0 ink, half the colour of the style, 1 bare paper.
The order must be that of InkMarks.Mark, InkRain.KINDS and InkStands.PICTURES.
Usage: python art/make_marks.py   (needs numpy and pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "assets/textures"
rng = np.random.default_rng(5)
FULL = 2  # painted this much larger, then made smaller


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def field(size, power, low, high):
    f = np.fft.fftfreq(size) * size
    far = np.hypot(*np.meshgrid(f, f)) + 1e-6
    made = np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * far**-power * (far > low) * (far < high)).real
    return made.ravel().argsort().argsort().reshape(size, size) / (size * size - 1)


class Picture:
    def __init__(self, cell):
        self.n = n = cell * FULL
        step = (np.arange(n) + 0.5) / n * 2.24 - 1.12  # a margin, so neighbours never bleed into each other
        self.x, self.y = np.meshgrid(step, -step)
        self.ink = np.zeros((n, n))
        self.when = np.zeros((n, n))
        self.tone = np.zeros((n, n))
        self.blot, self.fine = field(n, 1.5, 1, 40), field(n, 0.6, 12, 120)
        self.r, self.turn = np.hypot(self.x, self.y), np.arctan2(self.x, self.y)

    def add(self, ink, when=0.0, tone=0.0):
        ink = np.clip(ink, 0, 1)
        over = ink > 0.004
        share = np.where(over, ink / np.maximum(ink + self.ink * (1 - ink), 1e-6), 0)
        self.when = np.where(over, self.when * (1 - share) + when * share, self.when)
        self.tone = np.where(over, self.tone * (1 - share) + tone * share, self.tone)
        self.ink = ink + self.ink * (1 - ink)
        return self

    def cut(self, amount):
        self.ink = self.ink * (1 - np.clip(amount, 0, 1))
        return self

    def line(self, points, wide, when=(0, 1), tone=0.0, dry=0.35, ink=1.0, ends="point"):
        """A brush line through these points. `wide` is one number, or one for each point."""
        points = np.asarray(points, float)
        wide = np.broadcast_to(np.asarray(wide, float), len(points))
        lengths = np.hypot(*np.diff(points, axis=0).T)
        whole, run = max(lengths.sum(), 1e-6), 0.0
        best = np.full((self.n, self.n), -9.0)
        at = np.zeros((self.n, self.n))
        for i, length in enumerate(lengths):
            a, b = points[i], points[i + 1]
            way = (b - a) / max(length, 1e-6)
            t = np.clip(((self.x - a[0]) * way[0] + (self.y - a[1]) * way[1]) / max(length, 1e-6), 0, 1)
            gap = np.hypot(self.x - a[0] - way[0] * length * t, self.y - a[1] - way[1] * length * t)
            if ends == "square":
                along = (self.x - a[0]) * way[0] + (self.y - a[1]) * way[1]
                gap = np.where((along < 0) | (along > length), 9, gap)
            half = wide[i] + (wide[i + 1] - wide[i]) * t
            inside = (half + (self.blot - 0.5) * half * 0.5 - gap)
            better = inside > best
            best = np.where(better, inside, best)
            at = np.where(better, (run + length * t) / whole, at)
            run += length
        body = smooth(-0.012, 0.012, best) * (1 - dry * smooth(0.45, 0.85, self.fine * 0.6 + at * 0.5))
        return self.add(body * ink, when[0] + (when[1] - when[0]) * at, tone)

    def pixels(self, cell):
        # Nothing may touch the edge of the cell.
        edge = smooth(1.10, 1.02, np.maximum(abs(self.x), abs(self.y)))
        made = np.stack([self.ink * edge, self.when, self.tone], -1)
        made = made.reshape(cell, FULL, cell, FULL, 3).mean((1, 3))
        return (np.clip(made, 0, 1) * 255).astype(np.uint8)


def ring(p, at, radius, wide, tone, ink=1.0, when=0.0, gaps=0.35, lobes=0.0, count=9):
    far = np.hypot(p.x - at[0], p.y - at[1])
    turn = np.arctan2(p.x - at[0], p.y - at[1])
    edge = radius * (1 + (p.blot - 0.5) * 0.10) + lobes * abs(np.sin(turn * count / 2))
    broken = 1 - gaps * smooth(0.55, 0.75, p.blot)
    return p.add(smooth(wide, wide * 0.4, abs(far - edge)) * broken * ink, when, tone)


def jagged(start, turn, length, steps, wild):
    points = [np.array(start, float)]
    for _ in range(steps):
        turn += rng.uniform(-wild, wild)
        points.append(points[-1] + np.array([np.sin(turn), np.cos(turn)]) * length / steps)
    return np.array(points), turn


def cracks(p, count, length, wide, tone=0.0, wild=0.55, branches=2):
    for i in range(count):
        turn = 6.283 * (i + rng.uniform(-0.25, 0.25)) / count
        long = length * rng.uniform(0.7, 1.0)
        path, last = jagged((np.sin(turn) * 0.05, np.cos(turn) * 0.05), turn, long, 7, wild)
        p.line(path, np.linspace(wide, wide * 0.15, len(path)), (0, 0.9), tone, 0.1)
        for k in range(branches):
            j = rng.integers(2, 6)
            twig, _ = jagged(path[j], turn + rng.choice([-1, 1]) * rng.uniform(0.6, 1.1), long * 0.35, 4, wild)
            p.line(twig, np.linspace(wide * 0.6, wide * 0.1, len(twig)), (j / 7, 1), tone, 0.1)


def ripple(p):
    for i, radius in enumerate([0.28, 0.58, 0.9]):
        ring(p, (0, 0), radius, 0.035 - i * 0.006, 0.45, 1.0 - i * 0.2, i * 0.4)


def crack(p):
    cracks(p, 6, 1.45, 0.060, 0.0, 0.42, 3)
    cracks(p, 5, 0.8, 0.026, 0.0, 0.5, 1)
    p.add(smooth(0.17, 0.05, p.r + (p.blot - 0.5) * 0.12) * 0.95)


def ice(p):
    edge = 0.92 + 0.08 * np.cos(p.turn * 7) + (p.blot - 0.5) * 0.25
    p.add(smooth(edge, edge - 0.08, p.r) * (0.30 + 0.25 * smooth(0.35, 0.65, p.blot)), p.r * 0.9, 1.0)
    turns = [6.283 * (i + rng.uniform(-0.25, 0.25)) / 9 for i in range(9)]
    for radius in [0.36, 0.7]:
        spots = [(np.sin(t) * radius * rng.uniform(0.85, 1.15), np.cos(t) * radius * rng.uniform(0.85, 1.15)) for t in turns]
        for i in range(9):
            if rng.random() < 0.75:
                p.line([spots[i], spots[(i + 1) % 9]], 0.012, (radius, radius), 0.3, 0.1)
    for t in turns:
        path, _ = jagged((0, 0), t, 0.95, 4, 0.14)
        p.line(path, [0.026, 0.02, 0.016, 0.01, 0.004], (0, 0.95), 0.25, 0.05)


def tide(p):
    for i, y in enumerate([0.86, 0.50, 0.18, -0.12, -0.38]):
        x = np.linspace(-0.95 + 0.07 * i, 0.95 - 0.07 * i, 26)
        wave = y - 0.22 * x**2 + 0.045 * np.sin(x * 7 + i * 1.9) + 0.02 * np.sin(x * 17 + i)
        p.line(np.stack([x, wave], 1), 0.034 - 0.005 * i, (0.2 * i, 0.2 * i), 0.4, 0.45)
        for _ in range(16):
            s = rng.uniform(-0.85, 0.85)
            spot = (s, y - 0.22 * s * s - rng.uniform(0.05, 0.12))
            p.add(smooth(0.02, 0.008, np.hypot(p.x - spot[0], p.y - spot[1])), 0.2 * i, 0.95)


def slit(p):
    half = 0.055 * np.clip(1 - (p.y / 1.0) ** 2, 0, 1)
    p.add(smooth(half + 0.05, half, abs(p.x)) * (abs(p.y) < 1) * 0.55, abs(p.y) * 0.5, 1.0)
    p.add(smooth(half * 0.62 + 0.004, half * 0.62 - 0.004, abs(p.x + (p.blot - 0.5) * 0.02)) * (abs(p.y) < 0.98), abs(p.y) * 0.5, 0.0)


def deep(p):
    along = (p.y + 1) / 2
    half = (0.035 + 0.075 * np.sin(np.clip(along, 0, 1) * 3.1416)) * (0.8 + 0.5 * p.blot)
    p.add(smooth(half + 0.07, half, abs(p.x)) * (abs(p.y) < 1), along * 0.4, 0.5)
    p.add(smooth(half + 0.005, half - 0.012, abs(p.x)) * (abs(p.y) < 1), along * 0.4, 0.0)
    for _ in range(12):
        y, side = rng.uniform(-0.8, 0.8), rng.choice([-1, 1])
        p.line([(0, y), (side * rng.uniform(0.16, 0.42), y + rng.uniform(0.05, 0.3))], [0.022, 0.002], (0.4, 0.9), 0.0, 0.2)


def gap(p):
    bank = 0.20 + 0.07 * np.sin(p.y * 4) + (p.blot - 0.5) * 0.12
    side = abs(p.x)
    fall = smooth(1.0, 0.7, abs(p.y) + (p.blot - 0.5) * 0.3)
    p.add(smooth(bank + 0.42, bank + 0.02, side) * (side > bank) * fall * (0.55 + 0.45 * p.fine), side, 0.2)
    p.add(smooth(bank + 0.05, bank, abs(side - bank)) * 0.0)
    p.add((side < bank) * fall * 0.85, 0.0, 1.0)
    for s in (-1, 1):
        y = np.linspace(-0.88, 0.88, 20)
        p.line(np.stack([s * (0.21 + 0.07 * np.sin(y * 4)), y], 1), 0.03, (0, 0.2), 0.1, 0.3)


def wind(p):
    for i in range(9):
        x, y0 = -0.8 + 0.2 * i + rng.uniform(-0.05, 0.05), [-0.95, -0.2, -0.6][i % 3] + rng.uniform(-0.1, 0.1)
        y = np.linspace(y0, y0 + rng.uniform(0.9, 1.3), 12)
        s = np.linspace(0, 1, 12)
        path = np.stack([x + 0.10 * np.sin(s * 3 + i), np.minimum(y, 0.98)], 1)
        p.line(path + [0.022, 0], 0.03 * np.sin(s * 3.0 + 0.1), (0, 0.8), 0.15, 0.2, 0.6)
        p.line(path, 0.030 * np.sin(s * 3.0 + 0.1), (0, 0.8), 0.95, 0.25)


def dust(p):
    lane = smooth(0.62, 0.05, abs(p.x) + (p.blot - 0.5) * 0.45) * smooth(1.0, 0.6, abs(p.y))
    p.add(lane * (0.25 + 0.55 * smooth(0.4, 0.75, p.fine)), (p.y + 1) * 0.4, 0.5)
    for _ in range(40):
        x, y = rng.normal(0, 0.33), rng.uniform(-0.9, 0.95)
        p.add(smooth(0.03, 0.01, np.hypot(p.x - x, p.y - y) * rng.uniform(0.8, 1.8)), (y + 1) * 0.4, 0.2)


def broom(p):
    for i in range(13):
        radius = 0.52 + 0.035 * i
        turn = np.linspace(-1.25 + rng.uniform(0, 0.35), 1.25 - rng.uniform(0, 0.45), 22)
        path = np.stack([np.sin(turn) * radius, np.cos(turn) * radius], 1)
        p.line(path, 0.011 + 0.006 * rng.random(), (0, 0.8), 0.1, 0.75)


def hollow(p):
    far = np.hypot(p.x / 0.62, (p.y - 0.28) / 0.55)
    p.add(smooth(1.0, 0.8, far) * 0.42 * (0.6 + 0.4 * p.fine), 0.0, 0.1)
    p.add(smooth(0.13, 0.03, abs(far - 1 + (p.blot - 0.5) * 0.25)) * 0.95, 0.1, 0.0)
    for x in (-0.34, -0.12, 0.13, 0.33):
        p.line([(x, -0.35), (x * 1.05, -0.62), (x * 1.0, -1.0)], [0.05, 0.035, 0.01], (0.2, 0.8), 0.1, 0.7)
    for i in range(7):
        path, _ = jagged((np.sin(i * 0.9 - 2.7) * 0.6, 0.28 + np.cos(i * 0.9 - 2.7) * 0.55), i * 0.9 - 2.7, 0.24, 3, 0.4)
        p.line(path, [0.03, 0.02, 0.012, 0.004], (0.3, 0.7), 0.0, 0.1)


def wine(p):
    ring(p, (-0.22, 0.12), 0.56, 0.045, 0.5, 0.95, 0.0, 0.25)
    ring(p, (0.38, -0.36), 0.36, 0.035, 0.5, 0.8, 0.45, 0.4)
    ring(p, (-0.20, 0.10), 0.47, 0.012, 0.45, 0.7, 0.1, 0.6)
    for x, y, r in [(0.55, 0.48, 0.09), (0.72, 0.3, 0.05), (-0.62, -0.62, 0.07), (0.1, 0.84, 0.05), (-0.42, -0.72, 0.035)]:
        p.add(smooth(r, r * 0.7, np.hypot(p.x - x, p.y - y) + (p.blot - 0.5) * 0.04), 0.6, 0.5)


def bars(p):
    for i, y in enumerate([0.55, 0.05, -0.45]):
        p.line([(-0.92 + 0.05 * i, y + 0.02), (0.92 - 0.07 * i, y - 0.02)], 0.115 - 0.02 * i, (0.25 * i, 0.25 * i + 0.2), 0.0, 0.5, 0.95, "square")
    for x in (-0.6, 0.6):
        p.line([(x, 0.78), (x, -0.68)], 0.05, (0.7, 0.9), 0.0, 0.4, 0.9, "square")


def crater(p):
    cracks(p, 9, 0.62, 0.030, 0.0, 0.4, 1)
    ring(p, (0, 0), 0.40, 0.08, 0.05, 0.9, 0.0, 0.2)
    p.add(smooth(0.36, 0.10, p.r + (p.blot - 0.5) * 0.2) * 0.8, 0.0, 0.45)
    for i in range(16):
        t = 6.283 * i / 16 + rng.uniform(-0.1, 0.1)
        a, b = rng.uniform(0.55, 0.7), rng.uniform(0.8, 1.0)
        p.line([(np.sin(t) * a, np.cos(t) * a), (np.sin(t) * b, np.cos(t) * b)], [0.03, 0.004], (0.4, 0.9), 0.45, 0.2)


def flags(p):
    ring(p, (0, 0), 0.72, 0.018, 0.4, 0.8, 0.2, 0.5)
    for i in range(10):
        t = 6.283 * i / 10
        c, s = np.cos(t), np.sin(t)
        at = np.array([s, c]) * 0.72
        out, side = np.array([s, c]), np.array([c, -s])
        p.line([at - out * 0.06, at + out * 0.26], 0.014, (i / 11, i / 11), 0.0, 0.1)
        p.line([at + out * 0.18, at + out * 0.17 + side * 0.08, at + out * 0.20 + side * 0.17], [0.075, 0.055, 0.008], (i / 11, i / 11), 0.5, 0.25)


def shade(p):
    # Somebody lying flat as a shadow: head, shoulders, long robe.
    y = p.y
    half = np.interp(y, [-0.95, -0.7, -0.2, 0.18, 0.42, 0.52, 0.60], [0.30, 0.34, 0.20, 0.17, 0.27, 0.16, 0.05])
    body = smooth(half + 0.03, half - 0.03, abs(p.x - 0.06 * np.sin(y * 3)) + (p.blot - 0.5) * 0.08) * (y > -0.95 + p.blot * 0.25) * (y < 0.62)
    head = smooth(0.15, 0.11, np.hypot(p.x - 0.04, (y - 0.72) * 0.9))
    knot = smooth(0.07, 0.04, np.hypot(p.x - 0.04, y - 0.92))
    p.add(np.maximum(np.maximum(body, head), knot) * (0.85 - 0.45 * smooth(0.1, -0.95, y)), 0.0, 0.12)


def flower(p):
    wave = abs(np.cos(p.turn * 2.5))
    edge = 0.30 + 0.62 * wave**0.7
    p.add(smooth(edge, edge - 0.05, p.r + (p.blot - 0.5) * 0.06) * (0.40 + 0.25 * p.fine), p.r, 0.5)
    p.add(smooth(0.05, 0.015, abs(p.r - edge + 0.03)) * 0.9, p.r, 0.4)
    for i in range(10):
        t = 6.283 * i / 10
        p.line([(np.sin(t) * 0.1, np.cos(t) * 0.1), (np.sin(t) * 0.34, np.cos(t) * 0.34)], [0.014, 0.004], (0, 0.3), 0.0, 0.1)
    p.add(smooth(0.13, 0.08, p.r), 0.0, 0.05)


def board(p):
    for i in range(9):
        at = -0.92 + 0.23 * i
        for path in ([(-0.92, at), (0.92, at)], [(at, -0.92), (at, 0.92)]):
            p.line(path, 0.013 if 0 < i < 8 else 0.022, (0, 0), 0.0, 0.35, 0.95)
    for x in (-0.46, 0, 0.46):
        for y in (-0.46, 0, 0.46):
            p.add(smooth(0.035, 0.025, np.hypot(p.x - x, p.y - y)))
    p.when = np.clip(np.maximum(abs(p.x), abs(p.y)), 0, 1)


def settle(p):
    thick = smooth(1.0, 0.15, p.r + (p.blot - 0.5) * 0.5)
    p.add(thick * smooth(0.62 - 0.35 * thick, 0.80 - 0.25 * thick, p.fine) * 0.9, 0.7 * (1 - thick), 0.35)
    p.add(thick * 0.25, 0.6, 0.45)


def glow(p):
    for _ in range(13):
        t, far, size = rng.uniform(0, 6.283), rng.uniform(0.1, 0.8), rng.uniform(0.05, 0.13)
        d = np.hypot(p.x - np.sin(t) * far, p.y - np.cos(t) * far)
        p.add(smooth(size * 1.7, 0, d) * 0.55, far, 0.5)
        p.add(smooth(size * 0.45, size * 0.25, d), far, 0.9)


def dark(p):
    edge = smooth(0.18, 0.72, p.r + (p.blot - 0.5) * 0.3) * smooth(1.05, 0.80, p.r + (p.blot - 0.5) * 0.2)
    p.add(edge * 0.8, np.clip(1 - p.r, 0, 1), 0.05)


def brush(p):
    p.line([(-0.86, 0.16), (-0.78, 0.27), (-0.6, 0.17), (0.0, 0.20), (0.62, 0.32), (0.84, 0.20)], [0.07, 0.13, 0.095, 0.075, 0.10, 0.06], (0, 0.7), 0.0, 0.75)
    p.line([(-0.2, -0.38), (-0.05, -0.55), (0.06, -0.6)], [0.03, 0.11, 0.05], (0.8, 1), 0.0, 0.3)
    p.line([(0.32, -0.42), (0.30, -0.8), (0.16, -0.74)], [0.05, 0.05, 0.01], (0.9, 1), 0.0, 0.4)


def cloud(p):
    lobes = [(-0.55, 0.05, 0.30), (-0.2, 0.28, 0.36), (0.25, 0.22, 0.34), (0.6, -0.02, 0.27), (0.1, -0.12, 0.34), (-0.3, -0.16, 0.30)]
    far = np.min([np.hypot(p.x - x, (p.y - y) * 1.15) - r for x, y, r in lobes], 0) + (p.blot - 0.5) * 0.08
    p.add(smooth(0.02, -0.05, far) * 0.55, 0.2, 0.85)
    p.add(smooth(0.055, 0.015, abs(far)) * 0.9 * (1 - 0.5 * smooth(0.5, 0.75, p.blot)), 0.1, 0.25)
    for x, y, r in lobes[1:4]:
        t = np.linspace(0, 4.2, 18)
        spin = np.linspace(r * 0.62, r * 0.12, 18)
        p.line(np.stack([x + np.sin(t) * spin, y - np.cos(t) * spin], 1), np.linspace(0.02, 0.012, 18), (0.3, 0.8), 0.3, 0.2)


def pine(p):
    for i in range(46):
        t = np.linspace(-1.15, 1.15, 46)[i] + rng.uniform(-0.05, 0.05)
        a, b = rng.uniform(0.1, 0.35), rng.uniform(0.7, 1.0)
        p.line([(np.sin(t) * a, np.cos(t) * a - 0.12), (np.sin(t + 0.03) * b, np.cos(t + 0.03) * b - 0.12)], [0.006, 0.016, ][::-1], (0.1, 0.8), 0.4 if i % 3 else 0.0, 0.2)
    p.add(smooth(0.12, 0.08, np.hypot(p.x, p.y + 0.1)), 0.0, 0.0)


def web(p):
    turns = [6.283 * (i + rng.uniform(-0.2, 0.2)) / 11 for i in range(11)]
    for t in turns:
        p.line([(0, 0), (np.sin(t) * 0.99, np.cos(t) * 0.99)], 0.011, (0, 1), 0.4, 0.15)
    for radius in (0.2, 0.38, 0.57, 0.76, 0.93):
        for i in range(11):
            a, b = turns[i], turns[(i + 1) % 11] + (6.283 if i == 10 else 0)
            m = (a + b) / 2
            p.line([(np.sin(a) * radius, np.cos(a) * radius), (np.sin(m) * radius * 0.86, np.cos(m) * radius * 0.86), (np.sin(b) * radius, np.cos(b) * radius)],
                   0.009, (radius, radius), 0.4, 0.15)


def surf(p):
    for i, radius in enumerate([0.88, 0.70, 0.54]):
        turn = np.linspace(-1.2 + 0.15 * i, 1.2 - 0.15 * i, 30)
        far = radius + 0.045 * abs(np.sin(turn * (7 - i)))
        wide = (0.06 - 0.014 * i) * np.sin(np.linspace(0.15, 3.0, 30))
        path = np.stack([np.sin(turn) * far, np.cos(turn) * far], 1)
        p.line(path * 0.95, wide * 1.2, (0.35 - 0.15 * i, 0.5 - 0.15 * i), 0.95, 0.3)
        p.line(path, wide * 0.7, (0.35 - 0.15 * i, 0.5 - 0.15 * i), 0.35, 0.3)


MARKS = [ripple, crack, ice, tide, slit, deep, gap, wind, dust, broom, hollow, wine, bars, crater, flags, shade, flower, board, settle, glow, dark,
         brush, cloud, pine, web, surf]


# --- What falls

def shape(p, inside, soft, tone, rim=None, ink=1.0):
    p.add(smooth(soft, -soft, inside) * ink, 0, tone)
    if rim is not None:
        p.add(smooth(soft * 1.6, soft * 0.4, abs(inside + soft)) * 0.85, 0, rim)


def oval(p, x, y, a, b, turn=0.0):
    c, s = np.cos(turn), np.sin(turn)
    u, v = (p.x - x) * c + (p.y - y) * s, (p.y - y) * c - (p.x - x) * s
    return (np.hypot(u / a, v / b) - 1) * min(a, b)


def stone_shape(p, corners, size, seed):
    turn = np.arctan2(p.x, p.y) + seed
    step = 6.283 / corners
    return p.r * np.cos((turn % step) - step / 2) - size * (0.92 + 0.10 * np.sin(turn * 2 + seed))


def f_leaf(p):
    shape(p, abs(p.y) * 1.25 + p.x**2 - 0.85 - (p.fine - 0.5) * 0.3, 0.06, 0.45)


def f_scrap(p):
    far = np.min([oval(p, x, y, r, r * 0.8) for x, y, r in [(-0.4, 0, 0.36), (0.05, 0.18, 0.42), (0.45, -0.05, 0.3)]], 0) + (p.blot - 0.5) * 0.15
    shape(p, far, 0.05, 0.85, 0.25, 0.8)


def f_spray(p):
    shape(p, oval(p, 0, -0.25, 0.32, 0.5), 0.05, 0.8, 0.4)
    shape(p, oval(p, 0.5, 0.5, 0.15, 0.2), 0.05, 0.5)
    shape(p, oval(p, -0.5, 0.35, 0.1, 0.14), 0.05, 0.5)


def f_snow(p):
    shape(p, p.r - 0.62 - (p.blot - 0.5) * 0.45, 0.09, 1.0, 0.3)


def f_rubble(p):
    inside = stone_shape(p, 5, 0.62, 0.4)
    shape(p, inside, 0.03, 0.12)
    p.add(smooth(0.03, -0.03, inside) * smooth(-0.1, 0.25, p.x + p.y) * 0.7, 0, 0.5)


def f_dust(p):
    p.add(smooth(0.98, 0.1, p.r + (p.blot - 0.5) * 0.5) * (0.35 + 0.35 * p.fine), 0, 0.5)


def f_pine(p):
    for t in (-0.32, -0.1, 0.12, 0.34):
        p.line([(0, -0.85), (np.sin(t) * 1.7, -0.85 + np.cos(t) * 1.72)], [0.06, 0.02], (0, 0), 0.4, 0.1)
    p.add(smooth(0.13, 0.08, np.hypot(p.x, p.y + 0.85)), 0, 0)


def f_glow(p):
    p.add(smooth(0.95, 0, p.r) * 0.6, 0, 0.5)
    p.add(smooth(0.34, 0.2, p.r), 0, 0.95)


def f_dot(p):
    shape(p, oval(p, 0.05, -0.1, 0.5, 0.62, 0.5) + (p.blot - 0.5) * 0.3, 0.04, 0.0)


def f_ice(p):
    inside = np.maximum(abs(p.x) * 2.6 + abs(p.y + 0.1) * 0.95 - 0.9, -p.y - 0.8)
    shape(p, inside, 0.04, 0.95, 0.3)
    p.line([(0, 0.7), (0.05, -0.6)], 0.03, (0, 0), 0.4, 0)


def f_fleck(p):
    shape(p, oval(p, 0, 0, 0.7, 0.3, 0.4) + (p.blot - 0.5) * 0.55, 0.04, 0.5)


def f_boulder(p):
    inside = stone_shape(p, 7, 0.8, 1.1) + (p.blot - 0.5) * 0.12
    shape(p, inside, 0.03, 0.05)
    p.add(smooth(0.0, -0.06, inside + 0.08) * smooth(-0.25, 0.5, p.x * 0.6 + p.y) * 0.75, 0, 0.7)


def f_wine(p):
    shape(p, np.where(p.y < -0.1, oval(p, 0, -0.25, 0.45, 0.5), abs(p.x) * 1.6 + (p.y + 0.1) * 0.85 - 0.72), 0.04, 0.5)
    shape(p, oval(p, -0.15, -0.3, 0.09, 0.16), 0.04, 0.95)


def f_splinter(p):
    p.line([(-0.2, -0.95), (0.05, 0), (0.15, 0.95)], [0.03, 0.15, 0.01], (0, 0), 0.25, 0.4)
    p.line([(0.05, -0.1), (0.4, 0.4)], [0.08, 0.01], (0, 0), 0.1, 0.3)


def f_spark(p):
    p.add(smooth(0.30, 0, abs(p.x) * (1.2 + p.y * 0.4)) * smooth(1.0, 0.2, abs(p.y)) * 0.7, 0, 0.5)
    p.line([(0, -0.9), (0, 0.9)], [0.13, 0.01], (0, 0), 0.9, 0.0)


def f_cloth(p):
    x = np.linspace(-0.95, 0.95, 14)
    p.line(np.stack([x, 0.18 * np.sin(x * 4)], 1), 0.24, (0, 0), 0.5, 0.45, 1, "square")
    p.cut(smooth(0.72, 0.9, abs(p.x) + (p.fine - 0.5) * 0.7))


def f_petal(p):
    half = 0.52 * np.sin(np.clip((p.y + 0.9) / 1.8, 0, 1) * 3.1415) ** 0.75
    notch = smooth(0.2, 0.0, np.hypot(p.x, p.y - 0.9))
    p.add(smooth(0.04, -0.04, abs(p.x) - half) * (abs(p.y) < 0.9) * (1 - notch) * 0.9, 0, 0.5 + 0.25 * smooth(0.0, 0.8, p.y))
    p.line([(0, -0.8), (0, 0.2)], [0.05, 0.01], (0, 0), 0.1, 0.1)


def f_feather(p):
    half = 0.34 * np.sin(np.clip((p.y + 0.6) / 1.55, 0, 1) * 3.1415) ** 0.8
    barbs = 0.7 + 0.3 * np.sin((p.y * 1.0 + abs(p.x) * 1.1) * 38)
    p.add(smooth(0.04, -0.04, abs(p.x - 0.12 * p.y**2) - half) * barbs * 0.9, 0, 0.75)
    p.line([(0.1, -0.98), (0, 0), (0.1, 0.9)], [0.045, 0.03, 0.01], (0, 0), 0.05, 0)


def f_grain(p):
    for _ in range(12):
        shape(p, oval(p, *rng.uniform(-0.75, 0.75, 2), *rng.uniform(0.06, 0.15, 2)), 0.03, 0.4)


def f_black(p):
    shape(p, oval(p, 0, 0, 0.85, 0.7), 0.04, 0.0)
    p.add(smooth(0.3, 0.05, np.hypot(p.x + 0.25, p.y - 0.25)) * 0.6, 0, 0.8)


def f_white(p):
    shape(p, oval(p, 0, 0, 0.85, 0.7), 0.04, 1.0, 0.0)


FALLS = [f_leaf, f_scrap, f_spray, f_snow, f_rubble, f_dust, f_pine, f_glow, f_dot, f_ice, f_fleck, f_boulder, f_wine, f_splinter, f_spark, f_cloth,
         f_petal, f_feather, f_grain, f_black, f_white]


# --- What stands up for a moment: y = -1 is the ground. The order is that of InkStands.PICTURES.

def block(p, points, tone, when=(0, 0), soft=0.02):
    """A filled shape with these corners, darker at its rim."""
    inside = np.full((p.n, p.n), 9.0)
    crossed = np.zeros((p.n, p.n), bool)
    for (ax, ay), (bx, by) in zip(points, [*points[1:], points[0]]):
        long = max((bx - ax) ** 2 + (by - ay) ** 2, 1e-9)
        t = np.clip(((p.x - ax) * (bx - ax) + (p.y - ay) * (by - ay)) / long, 0, 1)
        inside = np.minimum(inside, np.hypot(p.x - ax - (bx - ax) * t, p.y - ay - (by - ay) * t))
        if ay != by:
            crossed ^= ((ay > p.y) != (by > p.y)) & (p.x < (bx - ax) * (p.y - ay) / (by - ay) + ax)
    gap = np.where(crossed, inside, -inside) + (p.blot - 0.5) * 0.06
    p.add(smooth(-soft, soft, gap) * (0.75 + 0.25 * p.blot), when[0], tone)
    return p.add(smooth(-soft, soft, gap) * smooth(0.09, 0.02, gap) * 0.85, when[0], max(tone - 0.35, 0.0))


def s_column(p):
    half = 0.27 + 0.045 * np.sin(p.y * 6) + 0.22 * smooth(-0.6, -1.0, p.y) + 0.10 * smooth(0.5, 0.95, p.y)
    gap = half - abs(p.x) + (p.blot - 0.5) * 0.10
    inside = smooth(-0.03, 0.03, gap) * smooth(0.98, 0.80, p.y + 0.12 * p.blot)
    streak = smooth(0.35, 0.65, 0.5 + 0.5 * np.sin(p.x * 34 + 4 * p.blot))
    p.add(inside * (0.45 + 0.45 * streak), 0, 0.45 + 0.35 * streak)
    p.add(inside * smooth(0.09, 0.02, gap) * 0.85, 0, 0.1)
    for side in (-1, 1):
        for i in range(6):
            x, y = 0.30 + 0.10 * i, -0.95 + 0.11 * i - 0.004 * i * i
            p.add(smooth(0.075 - 0.007 * i, 0.03, np.hypot(p.x - side * x, p.y - y)) * 0.85, 0, 0.6)
            p.add(smooth(0.07 - 0.007 * i, 0.02, np.hypot(p.x - side * (0.16 + 0.09 * i), p.y - 0.86 + 0.015 * i * i)) * 0.85, 0, 0.75)


def s_peak(p):
    top = 0.95 - 1.15 * abs(p.x + 0.05) ** 0.8 - 0.35 * abs(p.x) + 0.16 * np.sin(p.x * 13) * abs(p.x) + 0.08 * np.sin(p.x * 31)
    depth = top - p.y
    folds = 0.35 + 0.65 * smooth(0.35, 0.75, 0.5 + 0.5 * np.sin((p.x * 1.5 + p.y * 0.35) * 16 + p.blot * 5))
    p.add(smooth(-0.02, 0.02, depth) * folds * (0.9 - 0.45 * smooth(0.2, 1.7, depth)), 0, 0.35)
    p.add(smooth(-0.02, 0.02, depth) * smooth(0.14, 0.03, depth), 0, 0.0)


def s_ice(p):
    block(p, [(-0.55, -0.98), (-0.72, -0.2), (-0.38, 0.75), (0.05, 0.98), (0.5, 0.6), (0.70, -0.3), (0.5, -0.98)], 0.85)
    p.cut(0.35 * smooth(0.6, 0.0, p.r))
    for line in ([(-0.38, 0.75), (-0.15, 0.2), (-0.25, -0.98)], [(-0.15, 0.2), (0.5, 0.6)], [(-0.15, 0.2), (0.70, -0.3)], [(0.2, -0.05), (0.15, -0.98)]):
        p.line(line, 0.022, (0, 0), 0.35, 0.2)


def s_moon(p):
    p.add(smooth(0.03, -0.03, p.r - 0.74), 0, 1.0)
    p.add(smooth(0.35, 0.7, p.blot) * smooth(0.7, 0.4, p.r) * 0.22, 0, 0.5)
    p.add(smooth(0.05, 0.0, abs(p.r - 0.78) - 0.05 * (0.5 + p.blot)) * 0.9, 0, 0.35)
    p.add(smooth(1.05, 0.8, p.r) * smooth(0.74, 0.8, p.r) * 0.25, 0, 0.6)


def s_pine(p):
    p.line([(0.02, -1.0), (0.08, -0.4), (-0.06, 0.2), (0.04, 0.8)], [0.10, 0.08, 0.06, 0.03], (0, 0), 0.0, 0.25)
    for y, half in ((-0.35, 0.82), (0.0, 0.70), (0.33, 0.55), (0.62, 0.38), (0.85, 0.2)):
        for side in (-1, 1):
            p.line([(0, y + 0.05), (side * half * 0.6, y + 0.1), (side * half, y - 0.02)], [0.03, 0.03, 0.015], (0, 0), 0.0, 0.2)
            for i in range(9):
                x = side * half * (0.15 + 0.85 * i / 8)
                for lean in (-0.12, 0.0, 0.12):
                    p.line([(x, y + 0.06), (x + lean, y + 0.24)], [0.022, 0.008], (0, 0), 0.4, 0.1)


def s_gate(p):
    for x in (-0.72, 0.72):
        p.line([(x, -1.0), (x, 0.92)], 0.11, (0, 0), 0.1, 0.25, ends="square")
    for y in (-0.55, 0.0, 0.55):
        p.line([(-0.98, y), (0.98, y + 0.02)], 0.10, (0, 0), 0.35, 0.3, ends="square")
    p.line([(-0.95, 0.9), (0.95, 0.9)], 0.09, (0, 0), 0.0, 0.2, ends="square")


def s_flag(p):
    p.line([(-0.62, -1.0), (-0.62, 0.98)], 0.045, (0, 0), 0.0, 0.1)
    top = 0.84 + 0.10 * np.sin((p.x + 0.6) * 4.2)
    low = 0.02 + 0.12 * np.sin((p.x + 0.6) * 4.2 + 0.6) + 0.16 * (p.x + 0.6)
    end = 0.75 - 0.22 * abs(np.sin(p.y * 9)) - 0.25 * p.blot
    p.add(smooth(0.03, -0.03, np.maximum(p.y - top, low - p.y)) * (p.x > -0.60) * smooth(0.03, -0.03, p.x - end) * (0.8 + 0.2 * p.fine), 0, 0.55 + 0.25 * np.sin(p.x * 8))


def s_boulder(p):
    block(p, [(-0.85, -0.75), (-0.95, -0.1), (-0.6, 0.6), (0.0, 0.85), (0.6, 0.65), (0.92, 0.05), (0.8, -0.7), (0.2, -0.97), (-0.4, -0.95)], 0.42)
    for line in ([(-0.6, 0.6), (-0.2, 0.15), (-0.35, -0.5)], [(-0.2, 0.15), (0.45, 0.2), (0.6, 0.65)], [(0.45, 0.2), (0.4, -0.5)]):
        p.line(line, [0.05, 0.03, 0.015][:len(line)], (0, 0), 0.0, 0.3)


def s_flower(p):
    for turn in (-1.25, 1.25, -0.85, 0.85, -0.42, 0.42, 0.0):
        x, y = p.x, p.y + 0.85
        along, across = x * np.sin(turn) + y * np.cos(turn), x * np.cos(turn) - y * np.sin(turn)
        far = 1.55 - 0.3 * abs(turn)
        half = 0.30 * np.sin(np.clip(along / far, 0, 1) * 3.1415) ** 0.8
        inside = half - abs(across)
        p.add(smooth(-0.02, 0.02, inside) * (along > 0.02) * (along < far) * 0.85, 0, 0.5 + 0.35 * np.clip(along / far, 0, 1))
        p.add(smooth(-0.02, 0.02, inside) * smooth(0.06, 0.01, inside) * (along > 0.02) * (along < far) * 0.8, 0, 0.1)


def s_wave(p):
    curl = np.hypot(p.x - 0.30, p.y - 0.28)
    body = np.minimum(p.y + 1.0, -0.9 + 1.75 * smooth(-1.1, 0.35, p.x) - p.y)
    hollow = 0.46 - np.hypot(p.x - 0.62, p.y - 0.10)
    p.add(smooth(-0.03, 0.03, np.minimum(body, -hollow)) * (p.x < 0.72) * (0.55 + 0.45 * smooth(0.3, 0.7, 0.5 + 0.5 * np.sin(curl * 34 + p.blot * 4))), 0, 0.5)
    for i in range(7):
        turn = -0.9 + i * 0.42
        x, y = 0.34 + 0.52 * np.sin(turn), 0.34 + 0.50 * np.cos(turn)
        p.line([(x, y), (x + 0.20, y + 0.05), (x + 0.24, y - 0.14)], [0.07, 0.05, 0.02], (0, 0), 0.95, 0.0)
    p.line([(-0.62, -0.72), (-0.30, -0.10), (-0.14, 0.42), (0.10, 0.76), (0.42, 0.84), (0.70, 0.70)], [0.01, 0.03, 0.04, 0.045, 0.035, 0.01], (0, 0), 0.05, 0.2)
    p.cut(smooth(-0.62, -1.0, p.y) * 0.4)


def s_star(p):
    p.line([(0.42, 1.0), (0.05, -0.5)], [0.02, 0.20], (0, 0), 0.6, 0.55, 0.8)
    p.line([(0.30, 1.0), (0.0, -0.4)], [0.01, 0.07], (0, 0), 0.0, 0.3)
    for i in range(8):
        turn = i * 0.7854
        far = 0.42 if i % 2 == 0 else 0.24
        p.line([(0, -0.6), (np.sin(turn) * far, -0.6 + np.cos(turn) * far)], [0.13, 0.01], (0, 0), 0.7, 0.0)
    p.add(smooth(0.16, 0.08, np.hypot(p.x, p.y + 0.6)), 0, 1.0)


def s_cloud(p):
    lumps = ((-0.55, -0.35, 0.36), (0.0, -0.10, 0.50), (0.52, -0.38, 0.38), (-0.30, 0.18, 0.34), (0.32, 0.20, 0.30), (0.0, -0.50, 0.42))
    gap = np.max([r - np.hypot(p.x - x, (p.y - y) * 1.1) for x, y, r in lumps], 0) + (p.blot - 0.5) * 0.14
    p.add(smooth(-0.05, 0.10, gap) * (0.75 - 0.35 * smooth(0.1, 0.4, gap)) * smooth(-0.95, -0.55, p.y), 0, 0.75)
    p.add(smooth(0.05, 0.0, abs(gap - 0.02)) * smooth(-0.35, 0.1, p.y) * (0.4 + 0.6 * p.fine), 0, 0.2)
    for x, y, r, side in ((-0.42, -0.02, 0.17, 1), (0.36, -0.10, 0.19, -1)):
        turn = np.linspace(0.3, 5.2, 14)
        p.line([(x + side * np.cos(t) * r * (1 - t * 0.13), y + np.sin(t) * r * (1 - t * 0.13)) for t in turn], [0.008 + 0.02 * np.sin(t / 5.2 * 3.14) for t in turn], (0, 0), 0.2, 0.2)


def s_cup(p):
    block(p, [(-0.62, 0.45), (-0.40, -0.45), (-0.18, -0.62), (0.18, -0.62), (0.40, -0.45), (0.62, 0.45)], 0.45)
    p.line([(-0.30, -0.80), (0.30, -0.80)], 0.07, (0, 0), 0.1, 0.1)
    p.add(smooth(0.03, -0.03, np.hypot(p.x / 0.62, (p.y - 0.45) / 0.16) - 1) * 0.95, 0, 0.9)


def s_goose(p):
    p.line([(0.95, 0.12), (0.62, 0.10), (0.30, -0.02), (-0.30, -0.08), (-0.72, 0.0)], [0.025, 0.05, 0.13, 0.12, 0.02], (0, 0), 0.2, 0.0)
    p.line([(0.10, 0.02), (-0.10, 0.50), (-0.45, 0.88), (-0.85, 0.95)], [0.13, 0.15, 0.10, 0.02], (0, 0), 0.35, 0.3)
    p.line([(0.12, -0.02), (0.18, -0.42), (0.0, -0.78), (-0.35, -0.95)], [0.11, 0.12, 0.08, 0.02], (0, 0), 0.5, 0.35)


def s_swallow(p):
    p.line([(0.75, 0.25), (0.35, 0.18), (-0.15, -0.05)], [0.03, 0.11, 0.04], (0, 0), 0.1, 0.0)
    for end in ((-0.85, 0.05), (-0.62, -0.42)):
        p.line([(-0.1, -0.03), (-0.45, (end[1] - 0.03) / 2 - 0.02), end], [0.05, 0.03, 0.008], (0, 0), 0.0, 0.1)
    p.line([(0.30, 0.2), (0.05, 0.62), (-0.55, 0.90)], [0.10, 0.09, 0.01], (0, 0), 0.4, 0.1)
    p.line([(0.32, 0.12), (0.40, -0.35), (0.15, -0.85)], [0.09, 0.08, 0.01], (0, 0), 0.4, 0.1)


def s_drum(p):
    p.add(smooth(0.03, -0.03, np.maximum(abs(p.x) - 0.72 - 0.10 * np.cos(p.y * 2.2), abs(p.y + 0.15) - 0.45)) * (0.75 + 0.25 * p.fine), 0, 0.5)
    p.add(smooth(0.03, -0.03, np.hypot(p.x / 0.80, (p.y - 0.32) / 0.28) - 1), 0, 0.95)
    p.add(smooth(0.05, 0.0, abs(np.hypot(p.x / 0.80, (p.y - 0.32) / 0.28) - 1)), 0, 0.0)
    for i in range(-3, 4):
        p.line([(i * 0.22, 0.0 - 0.04 * (9 - i * i) / 9), (i * 0.22, -0.52)], 0.02, (0, 0), 0.0, 0.1)


def s_cross(p):
    p.line([(-0.72, 0.74), (0.75, -0.72)], [0.12, 0.05], (0, 0), 0.5, 0.35)
    p.line([(0.74, 0.70), (-0.76, -0.74)], [0.13, 0.04], (0, 0), 0.3, 0.35)


def s_flame(p):
    y = (p.y + 1) / 2
    half = 0.50 * np.sin(np.clip(y, 0, 1) ** 0.6 * 3.1415) ** 0.9 * (1.05 - 0.5 * y)
    gap = half - abs(p.x - 0.14 * np.sin(y * 7)) + (p.blot - 0.5) * 0.16
    p.add(smooth(-0.03, 0.05, gap) * 0.9, 0, 0.5)
    p.add(smooth(0.14, 0.26, gap) * 0.8, 0, 0.85)


def s_sword(p):
    p.line([(0.0, 0.50), (0.0, -0.75), (0.0, -1.0)], [0.075, 0.065, 0.01], (0, 0), 0.75, 0.05)
    p.line([(0.02, 0.50), (0.02, -0.9)], [0.015, 0.008], (0, 0), 0.0, 0.0)
    p.line([(-0.24, 0.52), (0.24, 0.52)], 0.055, (0, 0), 0.0, 0.0)
    p.line([(0.0, 0.52), (0.0, 0.92)], 0.045, (0, 0), 0.45, 0.1)


def s_arrow(p):
    p.line([(0.0, 0.95), (0.0, -0.8)], 0.025, (0, 0), 0.0, 0.0)
    p.line([(0.0, -0.72), (0.0, -1.0)], [0.10, 0.005], (0, 0), 0.0, 0.0)
    for side in (-1, 1):
        for y in (0.45, 0.57, 0.69, 0.81):
            p.line([(0, y), (side * 0.19, y + 0.17)], [0.04, 0.015], (0, 0), 0.65, 0.2)


def s_double(p):
    shape(p, oval(p, 0.02, 0.76, 0.13, 0.15), 0.04, 0.3)
    p.line([(0.0, 0.70), (0.0, 0.40)], [0.07, 0.17], (0, 0), 0.35, 0.1)
    half = 0.16 + 0.10 * smooth(0.55, 0.35, p.y) + 0.20 * smooth(0.1, -0.95, p.y)
    p.add(smooth(0.05, -0.05, abs(p.x) - half + (p.blot - 0.5) * 0.14) * smooth(0.62, 0.45, p.y) * (p.y > -1.0) * (0.55 + 0.45 * p.blot), 0, 0.35)
    p.line([(0.18, 0.42), (0.52, 0.20), (0.92, 0.34)], [0.10, 0.07, 0.015], (0, 0), 0.3, 0.1)
    p.line([(-0.18, 0.42), (-0.46, 0.08), (-0.55, -0.35)], [0.10, 0.10, 0.05], (0, 0), 0.3, 0.3)


def s_fan(p):
    y = p.y + 0.85
    r, turn = np.hypot(p.x, y), np.arctan2(p.x, y)
    inside = (abs(turn) < 1.12)
    folds = 0.55 + 0.45 * smooth(0.3, 0.7, 0.5 + 0.5 * np.sin(turn * 26))
    p.add(smooth(0.02, -0.02, abs(r - 1.12) - 0.52) * inside * folds * 0.9, 0, 0.6)
    p.add(smooth(0.05, 0.02, abs(r - 1.62)) * inside, 0, 0.0)
    for i in range(-4, 5):
        p.line([(0, -0.85), (np.sin(i * 0.27) * 0.65, -0.85 + np.cos(i * 0.27) * 0.65)], 0.018, (0, 0), 0.0, 0.0)


def s_slit(p):
    p.add(smooth(1.0, 0.35, np.hypot(p.x / 0.62, p.y)) * (0.6 + 0.4 * p.blot) * 0.85, 0, 0.0)
    p.line([(0.03, 0.95), (0.0, 0.0), (-0.02, -0.97)], [0.008, 0.055, 0.008], (0, 0), 1.0, 0.0)


def s_hook(p):
    p.line([(0.05, 1.0), (0.05, -0.35), (-0.05, -0.75), (-0.42, -0.85), (-0.68, -0.55), (-0.66, -0.2)], [0.045, 0.07, 0.09, 0.09, 0.07, 0.01], (0, 0), 0.15, 0.05)
    p.line([(-0.66, -0.2), (-0.42, -0.42)], [0.012, 0.045], (0, 0), 0.0, 0.0)
    ring(p, (0.05, 0.78), 0.15, 0.03, 0.5)


def s_butterfly(p):
    for side in (-1, 1):
        for x, y, a, b, turn in ((0.46, 0.34, 0.46, 0.30, 0.75), (0.34, -0.36, 0.33, 0.24, -0.75)):
            shape(p, oval(p, side * x, y, a, b, side * turn), 0.04, 0.72, 0.1)
    p.line([(0, 0.5), (0, -0.55)], [0.05, 0.03], (0, 0), 0.0, 0.0)
    for side in (-1, 1):
        p.line([(0, 0.5), (side * 0.2, 0.9)], [0.02, 0.012], (0, 0), 0.0, 0.0)


def s_whirl(p):
    for i in range(9):
        y = -0.92 + i * 0.23
        half = 0.14 + 0.085 * i
        far = np.hypot((p.x - 0.09 * np.sin(i * 1.9)) / half, (p.y - y) / (0.07 + 0.012 * i))
        p.add(smooth(0.34, 0.0, abs(far - 1)) * (0.45 + 0.55 * smooth(0.3, 0.6, p.fine * 0.5 + p.blot * 0.5)), 0, 0.5)


def s_knife(p):
    p.line([(0.0, 0.35), (0.06, -0.45), (0.0, -1.0)], [0.10, 0.11, 0.005], (0, 0), 0.8, 0.05)
    p.line([(0.09, 0.32), (0.13, -0.4), (0.0, -1.0)], [0.02, 0.03, 0.005], (0, 0), 0.0, 0.0)
    p.line([(0.0, 0.38), (0.0, 0.75)], 0.06, (0, 0), 0.1, 0.1)
    ring(p, (0.0, 0.86), 0.09, 0.03, 0.2)


def s_heart(p):
    """A thread tied round something, pulled tight."""
    for i in range(4):
        turn = i * 0.785 + 0.2
        p.add(smooth(0.05, 0.0, abs(np.hypot((p.x * np.cos(turn) + p.y * np.sin(turn)) / 0.80, (p.y * np.cos(turn) - p.x * np.sin(turn)) / 0.26) - 1)) * 0.9, 0, 0.6)
    p.line([(-1.0, -0.1), (1.0, 0.1)], 0.018, (0, 0), 0.4, 0.0)


STANDS = [s_column, s_peak, s_ice, s_moon, s_pine, s_gate, s_flag, s_boulder, s_flower, s_wave, s_star, s_cloud, s_cup, s_goose, s_swallow, s_drum, s_cross, s_flame,
          s_sword, s_arrow, s_double, s_fan, s_slit, s_hook, s_butterfly, s_whirl, s_knife, s_heart]


def sheet(name, all, cell, across, down):
    whole = np.zeros((cell * down, cell * across, 3), np.uint8)
    whole[..., 2] = 60
    for i, paint in enumerate(all):
        p = Picture(cell)
        paint(p)
        row, column = divmod(i, across)
        whole[row * cell:(row + 1) * cell, column * cell:(column + 1) * cell] = p.pixels(cell)
    Image.fromarray(whole).save(OUT / name, optimize=True)
    print(name, len(all), (OUT / name).stat().st_size // 1024, "KB")
    return whole


if __name__ == "__main__":
    sheet("marks.png", MARKS, 192, 6, 5)
    sheet("falls.png", FALLS, 64, 6, 4)
    sheet("stands.png", STANDS, 160, 6, 5)
