"""More enemies on the shared skeleton: their clothes, faces, weapons and clips. build_characters.py takes them from here.

What each of them does in a fight stands in docs/enemies-design.md. Every one has an outline of its own, so that a player knows
from the shadow alone what is coming: a round shield, a drum, a gourd, a hanging hammer.
"""
import math

from mathutils import Vector

import costume as c
from forms import LUNGE, STAND, key, swing, two_hands
from rig import WEAPON, write_action

IRON, WOOD, RATTAN, REED, BONE = c.rgb("#8b8f92"), c.rgb("#8a6a4c"), c.rgb("#cfa968"), c.rgb("#a9a06a"), c.rgb("#ece2cc")
JADE, TEAL, PLUM, BRICK, TIGER = c.rgb("#8fae97"), c.rgb("#5f8583"), c.rgb("#7f5b74"), c.rgb("#a65a41"), c.rgb("#cf9857")
CHEST, HEAD, HIPS = "DEF-spine.003", "DEF-head", "DEF-hips"


def disc(shape, centre, out, rows, sides, bone, tones, line=1.0):
    """A bowl that looks along `out`. rows: (distance along it, radius)."""
    out = Vector(out).normalized()
    side = out.cross(Vector((0, 1, 0)) if abs(out.y) < 0.9 else Vector((1, 0, 0))).normalized()
    over = out.cross(side)
    rings = []
    for (d, r), tone in zip(rows, tones):
        rings.append([shape.add(Vector(centre) + out * d + (side * math.cos(math.tau * i / sides) + over * math.sin(math.tau * i / sides)) * r, bone, tone, 0.0, line) for i in range(sides)])
    shape.loft(rings)


def tuft(shape, start, end, radius, bone, tone, sides=4, line=0.7):
    a, b = Vector(start), Vector(end)
    way = (b - a).normalized()
    side = way.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 0.05 else Vector((1, 0, 0))
    over = side.cross(way)
    rings = [[shape.add(p + (side * math.cos(math.tau * i / sides) + over * math.sin(math.tau * i / sides)) * k, bone, tone, 0.0, line) for i in range(sides)]
             for p, k in ((a, radius), (a.lerp(b, 0.5), radius * 0.75), (b, 0.003))]
    shape.loft(rings)


def beam(shape, points, radius, bone, tone, sides=6, line=0.8):
    """A round bar through these points; `radius` for all of them or one for each."""
    points = [Vector(p) for p in points]
    radius = radius if isinstance(radius, (list, tuple)) else [radius] * len(points)
    rings = []
    for i, p in enumerate(points):
        way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
        side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.95 else Vector((0, 1, 0))).normalized()
        over = side.cross(way)
        rings.append([shape.add(p + (side * math.cos(math.tau * j / sides) + over * math.sin(math.tau * j / sides)) * radius[i], bone(p) if callable(bone) else bone, tone, 0.0, line) for j in range(sides)])
    shape.loft(rings)


# --- Clothes

def shieldman(s):
    c.neckband(s, c.MOSS)
    c.robe(s, c.MOSS, 0.66, 0.85, 10, hem=(c.UMBER, 0.0))
    c.sleeves(s, c.MOSS, 0.7, 7)
    c.sash(s, c.RUST, 0.0, 10)
    for i in range(3):  # a coat of plaited rattan
        z = 1.42 - i * 0.10
        s.tube([((0, 0.02, z), 0.172, 0.148), ((0, 0.02, z - 0.11), 0.188, 0.162)], 12, CHEST if i < 2 else "DEF-spine.002", RATTAN if i % 2 == 0 else c.OCHRE, cap=False)
    # A basket for a helmet, low and round.
    s.tube([((0, 0.006, 1.728), 0.150, 0.165), ((0, 0.006, 1.755), 0.150, 0.165), ((0, 0.006, 1.80), 0.128, 0.142), ((0, 0.006, 1.85), 0.088, 0.098), ((0, 0.006, 1.885), 0.02, 0.02)], 12, HEAD, RATTAN)
    s.tube([((0, 0.006, 1.762), 0.153, 0.168), ((0, 0.006, 1.785), 0.142, 0.157)], 12, HEAD, c.RUST, 0.0, 0.0, cap=False)
    # The shield on the left arm.
    middle, out = (0.60, 0.150, 1.455), (0, 1, 0.12)
    rings = ((-0.045, 0.40), (0.0, 0.42), (0.045, 0.39), (0.050, 0.33), (0.075, 0.325), (0.105, 0.19), (0.135, 0.18), (0.175, 0.075), (0.185, 0.01))
    disc(s, middle, out, rings, 18, "DEF-forearm.L", (c.UMBER, c.UMBER, RATTAN, RATTAN, c.RUST, c.RUST, RATTAN, c.RUST, c.RUST), 1.2)


def crossbowman(s):
    c.neckband(s, TEAL)
    c.robe(s, TEAL, 0.46, 0.8, 12, hem=(c.INK, 0.0))
    c.sleeves(s, c.SLATE, 0.62, 7)
    c.sash(s, c.UMBER, 0.0, 10)
    s.tube([((0, 0.02, z), a, b) for z, a, b in ((1.47, 0.165, 0.135), (1.30, 0.178, 0.152), (1.13, 0.170, 0.138))], 12, lambda p: CHEST if p.z > 1.3 else "DEF-spine.002", c.INDIGO, cap=False)
    # A soldier's felt hat with a flat brim and a red tassel, and a case of bolts at the hip.
    s.tube([((0, 0.006, 1.750), 0.205, 0.215), ((0, 0.006, 1.764), 0.208, 0.218), ((0, 0.006, 1.782), 0.116, 0.132), ((0, 0.006, 1.835), 0.108, 0.124), ((0, 0.006, 1.880), 0.076, 0.088), ((0, 0.006, 1.900), 0.02, 0.02)], 12, HEAD, c.INK, 0.0, 1.2)
    s.tube([((0, 0.006, 1.783), 0.121, 0.137), ((0, 0.006, 1.805), 0.116, 0.132)], 12, HEAD, BRICK, 0.0, 0.0, cap=False)
    disc(s, (0, 0.006, 1.905), (0, 0, 1), ((-0.01, 0.012), (0.008, 0.024), (0.028, 0.006)), 6, HEAD, (BRICK,) * 3, 0.6)
    tuft(s, (0, 0.02, 1.91), (0.03, 0.19, 1.86), 0.028, HEAD, BRICK)
    beam(s, [(0.21, 0.10, 1.10), (0.25, 0.02, 0.80)], 0.058, HIPS, WOOD, 6)
    for i in range(3):
        tuft(s, (0.20 + i * 0.022, 0.115 - i * 0.012, 1.09), (0.19 + i * 0.022, 0.150 - i * 0.012, 1.20), 0.020, HIPS, c.PAPER, 4)


def drummer(s):
    c.robe(s, BRICK, 0.58, 0.95, 12, hem=(c.GOLD, 0.0))
    c.sash(s, c.INK, 0.0, 12)
    s.tube([((0, 0.02, z), a, b) for z, a, b in ((1.50, 0.150, 0.118), (1.38, 0.180, 0.150), (1.13, 0.170, 0.140))], 12, lambda p: CHEST if p.z > 1.3 else "DEF-spine.002", BRICK, cap=False)
    c.head_scarf(s, BRICK)
    # The drum hangs in front of the belly, its skin upwards and towards him.
    bone = "DEF-spine.001"
    centre, up = Vector((0, -0.41, 1.06)), Vector((0, 0.42, 1)).normalized()
    rows = ((-0.17, 0.200), (-0.145, 0.215), (-0.10, 0.238), (0, 0.262), (0.10, 0.238), (0.145, 0.215), (0.17, 0.206), (0.171, 0.19), (0.174, 0.01))
    tones = (c.GOLD, c.GOLD, BRICK, BRICK, BRICK, c.GOLD, c.GOLD, BONE, BONE)
    disc(s, centre, up, rows, 14, bone, tones)
    side = Vector((1, 0, 0))
    over = up.cross(side)
    for d in (-0.128, 0.128):  # nails
        for i in range(14):
            a = math.tau * (i + 0.5) / 14
            p = centre + up * d + (side * math.cos(a) + over * math.sin(a)) * 0.226
            disc(s, p, p - centre - up * d, ((0, 0.013), (0.012, 0.002)), 4, bone, (c.INK, c.INK), 0.0)
    for sign in (-1, 1):  # the strap
        rows = []
        for x, y, z in ((0.20, -0.36, 1.10), (0.16, -0.150, 1.36), (0.12, -0.03, 1.535), (0.10, 0.12, 1.46), (-0.02, 0.185, 1.20)):
            rows.append([s.add((sign * (x + d), y + e, z), CHEST if z > 1.25 else bone, c.UMBER, 0.0, 0.6) for d, e in ((-0.022, 0), (0.022, 0), (0.022, 0.014), (-0.022, 0.014))])
        s.loft(rows)
    # A small flag at his back, so that everybody sees where the drum is.
    beam(s, [(-0.07, 0.17, 1.10), (-0.09, 0.22, 2.36)], 0.014, CHEST, WOOD, 5)
    rows = []
    for i in range(5):
        x = -0.09 - 0.095 * i
        y = 0.22 + 0.03 * math.sin(i * 1.5)
        low = 1.86 + 0.075 * i
        rows.append([s.add((x, y + d, z), CHEST, tone, 0.0, 0.7) for z, d, tone in ((2.32, 0.004, BRICK), (2.24, 0.004, c.GOLD), (2.20, 0.004, BRICK), (low, 0.004, BRICK), (low, -0.004, BRICK), (2.32, -0.004, BRICK))])
    s.loft(rows)


def raider(s):
    # Bare arms and legs, a skirt of reeds, a net over one shoulder.
    c.robe(s, TEAL, 0.80, 0.7, 10)
    c.sash(s, c.STRAW, 0.0, 10)
    s.tube([((0, 0.02, z), a, b) for z, a, b in ((1.47, 0.158, 0.125), (1.32, 0.174, 0.148), (1.13, 0.166, 0.136))], 10, lambda p: CHEST if p.z > 1.3 else "DEF-spine.002", TEAL, cap=False)
    for i in range(13):
        a = math.tau * i / 13
        x, y = math.cos(a), math.sin(a)
        p = Vector((x * 0.185, 0.02 + y * 0.15, 1.05))
        q = Vector((x * 0.27, 0.02 + y * 0.235, 0.66 + 0.05 * math.sin(i * 2.4)))
        side = Vector((-y, x, 0)) * 0.035
        w = [c.skirt_weights(v) for v in (p, q)]
        rows = [[s.add(v + side * k + Vector((x, y, 0)) * e, w[j], REED if i % 2 else c.STRAW, 0.0, 0.7) for k, e in ((1, 0), (0, 0.012), (-1, 0), (0, -0.004))] for j, v in enumerate((p, q))]
        s.loft(rows)
    rows = []  # the net
    for x, y, z in ((-0.17, 0.13, 1.40), (-0.17, 0.03, 1.55), (-0.13, -0.12, 1.46), (0.0, -0.172, 1.30), (0.12, -0.155, 1.16)):
        rows.append([s.add((x + dx, y + dy, z + dz), CHEST if z > 1.3 else "DEF-spine.001", c.LIGHT, 0.0, 0.8) for dx, dy, dz in ((-0.055, 0, -0.03), (0.055, 0, 0.03), (0.05, 0.035, 0.03), (-0.05, 0.035, -0.03))])
    s.loft(rows)
    for i in range(3):
        disc(s, (-0.10 + i * 0.075, -0.170 - 0.008 * i, 1.40 - i * 0.09), (0, -1, 0.2), ((0, 0.024), (0.03, 0.022), (0.04, 0.004)), 6, CHEST, (c.UMBER,) * 3, 0.6)
    c.head_scarf(s, c.STRAW)
    tuft(s, (0.02, 0.13, 1.72), (0.16, 0.24, 1.58), 0.035, HEAD, c.STRAW)


def gourd_healer(s):
    c.neckband(s, PLUM)
    c.robe(s, PLUM, 0.38, 1.0, 12, hem=(c.UMBER, 0.0))
    c.sleeves(s, PLUM, 1.1, 8, trim=(c.STRAW, 0.0))
    c.mantle(s, c.UMBER, 0.13, 0.9)
    c.sash(s, JADE, 0.0, 12)
    # A gourd as big as its owner's back, corked, with a red cord round its waist.
    gourd = c.rgb("#cd9a55")
    for tone, rows in ((gourd, ((0.86, 0.03), (0.88, 0.12), (0.97, 0.215), (1.10, 0.245), (1.24, 0.200), (1.33, 0.115), (1.37, 0.098), (1.42, 0.120), (1.50, 0.155), (1.58, 0.145), (1.66, 0.085), (1.71, 0.040), (1.77, 0.030))),
                       (BRICK, ((1.345, 0.112), (1.365, 0.118), (1.385, 0.112))), (c.UMBER, ((1.765, 0.036), (1.81, 0.040), (1.82, 0.02)))):
        s.tube([((0.03 + (z - 1.3) * 0.14, 0.345 + (z - 1.3) * 0.03, z), r, r) for z, r in rows], 12, CHEST, tone, 0.0, 1.1)
    for x in (-0.035, 0.05):  # tassels of its cord
        tuft(s, (x + 0.02, 0.46, 1.36), (x, 0.52, 1.12), 0.022, CHEST, BRICK)
    # A cloth over her hair.
    s.tube([((0, 0.040, 1.655), 0.098, 0.090), ((0, 0.032, 1.715), 0.102, 0.106), ((0, 0.008, 1.752), 0.101, 0.126), ((0, 0.008, 1.80), 0.092, 0.112), ((0, 0.012, 1.845), 0.060, 0.070), ((0, 0.016, 1.866), 0.01, 0.01)], 10, HEAD, c.LIGHT)


def hammerer(s):
    c.robe(s, c.INK, 0.64, 0.95, 12, hem=(BRICK, 0.0))
    c.sash(s, c.GOLD, 0.0, 12)
    s.tube([((0, 0.02, z), a, b) for z, a, b in ((1.48, 0.160, 0.126), (1.36, 0.188, 0.158), (1.22, 0.192, 0.166), (1.12, 0.178, 0.150))], 12, lambda p: CHEST if p.z > 1.3 else "DEF-spine.002", c.INK, cap=False)
    # A bear's fur over the left shoulder, and iron rings round the right arm.
    fur = c.rgb("#8d7a68")
    for i in range(9):
        a = math.pi * (i / 8) - 0.4
        x, y = 0.13 + 0.10 * math.sin(a), 0.03 - 0.15 * math.cos(a)
        tuft(s, (x, y * 0.8 + 0.01, 1.555), (x * 1.55, y * 1.35, 1.40 - 0.05 * (i % 2)), 0.062, CHEST, fur if i % 2 else c.UMBER, 5, 0.9)
    s.tube([((0.10, 0.03, 1.59), 0.05, 0.08), ((0.14, 0.03, 1.555), 0.13, 0.14), ((0.17, 0.03, 1.49), 0.15, 0.155)], 9, CHEST, fur, cap=True)
    for x in (0.50, 0.555, 0.61):
        s.tube([((-x - d, 0.066, 1.441), r, r) for d, r in ((0, 0.050), (0.012, 0.062), (0.024, 0.050))], 9, "DEF-forearm.R", IRON, 0.0, 0.7, axis="x")
    # Its chain goes round the waist as well.
    for i in range(16):
        a = math.tau * i / 16
        s.tube([((math.cos(a) * 0.192, 0.02 + math.sin(a) * 0.158, 1.03 + 0.03 * math.sin(a) + d), r, r) for d, r in ((-0.022, 0.010), (0, 0.024), (0.022, 0.010))], 5, HIPS, IRON if i % 2 else c.DARK, 0.0, 0.6)
    s.tube([((0, 0.075 + d, 1.83 + h), r, r) for d, h, r in ((0, 0.0, 0.032), (0.005, 0.03, 0.036), (0.02, 0.07, 0.05), (0.06, 0.13, 0.045), (0.11, 0.14, 0.006))], 7, HEAD, c.INK)
    s.tube([((0, 0.077, z), 0.037, 0.037) for z in (1.848, 1.868)], 7, HEAD, BRICK, 0.0, 0.5)


def fan_lady(s):
    c.neckband(s, c.PAPER)
    c.robe(s, JADE, 0.22, 1.35, 18, hem=(TEAL, 0.0))
    c.robe(s, TEAL, 0.62, 0.95, 18, hem=(c.GOLD, 0.0))
    c.sleeves(s, JADE, 1.7, 12, trim=(TEAL, 0.0))
    c.collar(s, c.PAPER)
    c.sash(s, BRICK, 0.0, 16)
    # A long silk scarf stands behind her like a hoop and falls over both arms.
    def hold(p):
        k = c.smooth(1.5, 1.0, p.z)
        return {CHEST: 1 - k, HIPS: k}
    half = [((0.0, 0.34, 1.90), 0.066), ((0.17, 0.32, 1.85), 0.064), ((0.33, 0.26, 1.68), 0.056), ((0.41, 0.16, 1.43), 0.042), ((0.35, 0.03, 1.17), 0.030), ((0.47, -0.02, 0.97), 0.050), ((0.45, 0.02, 0.76), 0.060), ((0.62, 0.08, 0.56), 0.044), ((0.72, 0.12, 0.52), 0.005)]
    line = [((-p[0] * 0.97, p[1], p[2] + (0.05 if p[2] < 1.0 else 0.0)), wide) for p, wide in reversed(half[1:])] + half  # not quite the same on both sides
    rows = []
    for i, (p, wide) in enumerate(line):
        a, b = Vector(line[max(i - 1, 0)][0]), Vector(line[min(i + 1, len(line) - 1)][0])
        way = (b - a).normalized()
        side = way.cross(Vector((0, 1, 0))).normalized() * wide  # broad when seen from the front, thinner from the side
        thin = way.cross(side).normalized() * 0.006
        rows.append([s.add(Vector(p) + side * x + thin * y, hold(Vector(p)), c.GOLD if x == 1 else BRICK if y else c.rgb("#cf8d76"), 0.0, 0.7) for x, y in ((1, 0), (0, 1), (-1, 0), (0, -1))])
    s.loft(rows)
    for sign in (-1, 1):  # hair like two wings, with pins
        s.tube([((sign * (0.03 + d), 0.045, 1.80 + h), r, r * 0.7) for d, h, r in ((0, 0.0, 0.030), (0.05, 0.055, 0.045), (0.11, 0.095, 0.042), (0.165, 0.105, 0.012))], 8, HEAD, c.INK)
        beam(s, [(sign * 0.05, 0.01, 1.85), (sign * 0.18, -0.02, 1.965)], [0.005, 0.007], HEAD, c.GOLD, 4, 0.5)
        disc(s, (sign * 0.185, -0.022, 1.972), (sign, -0.4, 0.6), ((-0.012, 0.008), (0, 0.022), (0.014, 0.004)), 6, HEAD, (c.GOLD, BRICK, c.GOLD), 0.5)


def axe_giant(s):
    # Tiger skin round the hips, tail and all.
    c.robe(s, TIGER, 0.70, 1.15, 14, hem=(BONE, 0.0))
    for i in range(18):
        a = math.tau * (i + 0.3) / 18
        x, y = math.cos(a), math.sin(a)
        side = Vector((-y, x, 0)) * 0.026
        for z, long, k in ((1.02, 0.12, 0.0), (0.84 + 0.03 * (i % 2), 0.10, 0.5)):
            def on(low, k=0.0):
                t = min(max((1.13 - low) / 0.43, 0), 1)
                grow = 0.1955 * t ** 1.1 + 0.010
                return Vector((x * (0.150 + grow), 0.02 + y * (0.118 + grow), low))
            face = [s.add(q, c.skirt_weights(q), c.INK, 0.0, 0.0) for q in (on(z) - side, on(z - long), on(z) + side, on(z + 0.012))]
            s.open.append(tuple(face))
    c.sash(s, c.UMBER, 0.0, 12)
    # A leather harness, a fur collar.
    s.tube([((0, 0.02, z), a, b) for z, a, b in ((1.30, 0.184, 0.162), (1.22, 0.196, 0.172), (1.11, 0.184, 0.156))], 12, "DEF-spine.002", c.UMBER, cap=False)
    for sign in (-1, 1):
        rows = []
        for x, y, z in ((0.03, -0.170, 1.24), (0.10, -0.140, 1.42), (0.13, -0.02, 1.545), (0.10, 0.13, 1.42), (0.0, 0.18, 1.24)):
            rows.append([s.add((sign * (x + d), y + e, z), CHEST, c.UMBER, 0.0, 0.7) for d, e in ((-0.028, 0), (0.028, 0), (0.028, 0.016), (-0.028, 0.016))])
        s.loft(rows)
        s.tube([((sign * x, 0.066, 1.441), r, r) for x, r in ((0.52, 0.062), (0.55, 0.075), (0.67, 0.070), (0.70, 0.055))], 9, "DEF-forearm" + (".L" if sign > 0 else ".R"), c.UMBER, axis="x")
    fur = c.rgb("#a8937c")
    for i in range(16):
        a = math.tau * i / 16
        x, y = math.sin(a), -math.cos(a)
        tuft(s, (x * 0.10, 0.035 + y * 0.09, 1.575), (x * 0.265, 0.03 + y * 0.20, 1.455 - 0.035 * (i % 2)), 0.055, CHEST, fur if i % 2 else BONE, 5, 0.9)
    disc(s, (0, -0.172, 1.27), (0, -1, 0), ((0, 0.05), (0.015, 0.048), (0.03, 0.02)), 10, "DEF-spine.002", (IRON, IRON, c.GOLD), 0.8)
    # A mane that never saw a comb.
    for i in range(11):
        a = math.pi * (i / 10) - math.pi / 2
        x, y = math.sin(a), math.cos(a)
        tuft(s, (x * 0.072, 0.02 + y * 0.075, 1.79), (x * 0.15, 0.05 + y * 0.20, 1.60 - 0.04 * (i % 3)), 0.045, HEAD, c.rgb("#5d3f33"), 5, 0.8)


# --- Weapons, along +Y from the grip

def crossbow(s):
    """弩"""
    s.loft([[s.add((x * w, d, h + z * 0.028), WEAPON, WOOD, 0.0, 0.8) for x, z in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for d, w, h in ((-0.30, 0.022, -0.05), (-0.18, 0.026, 0.0), (0.10, 0.026, 0.02), (0.46, 0.022, 0.02))])
    rows = []
    for i in range(9):
        t = i / 8 * 2 - 1
        rows.append([s.add((t * 0.40, 0.44 - 0.15 * t * t + b * 0.022, 0.03 + a * 0.016), WEAPON, IRON if abs(t) < 0.3 else c.DARK, 0.0, 0.9) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))])
    s.loft(rows)
    for sign in (-1, 1):
        beam(s, [(sign * 0.39, 0.30, 0.03), (0, 0.05, 0.055)], 0.005, WEAPON, c.PAPER, 4, 0.5)
    beam(s, [(0, 0.05, 0.062), (0, 0.55, 0.055)], 0.011, WEAPON, c.UMBER, 5, 0.6)
    c.blade(s, [(0.55, 0.018, 0.010, 0), (0.64, 0.002, 0.002, 0)], c.STEEL)
    beam(s, [(0, -0.02, -0.02), (0, -0.05, -0.13)], 0.014, WEAPON, IRON, 5)


def bolt(s):
    """Short, thick, and fast."""
    c.rod(s, -0.24, 0.22, 0.014, c.UMBER, 5)
    c.blade(s, [(0.20, 0.012, 0.012, 0), (0.25, 0.030, 0.014, 0), (0.38, 0.002, 0.002, 0)], c.STEEL, line=1.0)
    for a, b in ((1, 0), (0, 1)):
        s.loft([[s.add((x * a + 0.003 * y * b, d, x * b + 0.003 * y * a), WEAPON, BRICK, 0.0, 0.5) for x, y in ((-w, 1), (w, 1), (w, -1), (-w, -1))] for d, w in ((-0.25, 0.04), (-0.10, 0.012))])


def drumstick(s):
    c.rod(s, -0.10, 0.30, 0.014, WOOD, 6)
    s.tube([((0, d, 0), r, r) for d, r in ((0.27, 0.016), (0.30, 0.045), (0.35, 0.052), (0.40, 0.040), (0.42, 0.01))], 8, WEAPON, BRICK, 0.4, axis="y")


def meteor(s):
    """流星锤: whoever holds it keeps the chain taut, so it hangs straight down or flies straight out."""
    c.rod(s, -0.09, 0.05, 0.020, c.UMBER, 6)
    for i in range(12):
        d = 0.05 + i * 0.083
        flat = i % 2 == 0
        s.tube([((0, d + e, 0), 0.007 + (0.020 if flat else 0.004) * k, 0.007 + (0.004 if flat else 0.020) * k) for e, k in ((0, 0), (0.03, 1), (0.065, 1), (0.095, 0))], 6, WEAPON, IRON if flat else c.DARK, 0.0, 0.7, axis="y")
    s.tube([((0, 1.05 + d, 0), r, r) for d, r in ((-0.02, 0.03), (0.0, 0.085), (0.06, 0.140), (0.13, 0.155), (0.20, 0.140), (0.26, 0.085), (0.28, 0.02))], 10, WEAPON, IRON, 0.0, 1.0, axis="y")
    for i in range(10):
        a = math.tau * i / 5
        d = 1.14 if i < 5 else 1.24
        out = Vector((math.cos(a + (i >= 5) * 0.63), 0.35 if i >= 5 else -0.35, math.sin(a + (i >= 5) * 0.63))).normalized()
        disc(s, Vector((0, d, 0)) + out * 0.12, out, ((0, 0.034), (0.085, 0.003)), 4, WEAPON, (c.STEEL, c.STEEL), 0.6)


def axe(s):
    """开山斧: a moon of iron at the end of a beam."""
    c.rod(s, -0.40, 1.02, 0.023, WOOD, 7)
    for d in (-0.38, 0.50):
        s.tube([((0, d + x, 0), 0.030, 0.030) for x in (0, 0.05)], 7, WEAPON, c.DARK, 0.0, 0.6, axis="y")
    s.tube([((0, d, 0), 0.045, 0.040) for d in (0.74, 0.98)], 7, WEAPON, c.DARK, axis="y")
    rows = []
    for x, low, high, thick in ((0.03, 0.79, 0.93, 0.030), (0.13, 0.75, 0.97, 0.024), (0.24, 0.65, 1.07, 0.014), (0.32, 0.55, 1.17, 0.010), (0.355, 0.62, 1.10, 0.002)):
        tone = c.STEEL if x > 0.3 else IRON
        rows.append([s.add((x, y, z), WEAPON, tone, 0.0, 0.9) for y, z in ((low, 0), ((low + high) / 2, thick), (high, 0), ((low + high) / 2, -thick))])
    s.loft(rows)
    c.blade(s, [(1.0, 0.020, 0.018, 0), (1.10, 0.024, 0.014, 0), (1.24, 0.002, 0.002, 0)], c.STEEL)
    rows = [[s.add((x, 0.86 + a * w, b * w), WEAPON, IRON, 0.0, 0.8) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))] for x, w in ((-0.02, 0.05), (-0.10, 0.042), (-0.20, 0.004))]
    s.loft(rows)
    s.tube([((0, 0.52, z), r, r) for z, r in ((-0.02, 0.010), (-0.13, 0.030), (-0.30, 0.010))], 5, WEAPON, BRICK, 0.0, 0.7)


def flask(s):
    """A small gourd for throwing."""
    s.tube([((0, d, 0), r, r) for d, r in ((-0.06, 0.02), (-0.03, 0.062), (0.02, 0.078), (0.07, 0.050), (0.095, 0.036), (0.13, 0.050), (0.165, 0.030), (0.20, 0.014), (0.22, 0.016))], 8, WEAPON, c.rgb("#cd9a55"), axis="y")
    s.tube([((0, d, 0), 0.041, 0.041) for d in (0.082, 0.102)], 8, WEAPON, BRICK, 0.0, 0.5, axis="y")


def venom(s):
    """A drop as it flies."""
    s.tube([((0, d, 0), r, r) for d, r in ((-0.34, 0.004), (-0.18, 0.030), (-0.03, 0.068), (0.05, 0.072), (0.11, 0.042), (0.13, 0.008))], 7, WEAPON, c.rgb("#8f9a3e"), axis="y")


# --- Clips

def clips(rig, ready):
    k = lambda **a: key(rig, ready, **a)
    front = dict(fr=(0.13, 0.46), fl=(-0.15, -0.44, 0.13), toes=(0, 28), heels=(0, 20))
    left_front = dict(fr=(0.15, -0.42, 0.13), fl=(-0.12, 0.44), toes=(-28, 0), heels=(22, 0))

    # Behind the shield: small, the left arm across the chest, the blade back.
    cover = ((-0.25, 0.80, -0.25), (0.85, 0.45, 0.28))
    base = dict(hips=(0, -0.02, 0.70), yaw=-30, lean=12, left=cover, right=((0.55, -0.55, -0.45), (0.35, 0.45, 0.55)), blade=(0.25, 0.30, 0.95), fr=(0.16, -0.32), fl=(-0.12, 0.32), toes=(-45, 0), heels=(8, 0))
    idle, calm = k(**base), k(**{**base, "hips": (0, -0.02, 0.685)})
    write_action(rig, "shield_idle", [(0, idle, "EASE"), (800, calm, "EASE"), (1600, idle, "EASE")])
    back = k(**{**base, "hips": (0, -0.14, 0.64), "yaw": -46, "lean": 20})
    ram = k(**{**base, "hips": (0, 0.24, 0.68), "yaw": 8, "lean": 20, "left": ((-0.05, 0.95, 0.02), (0.75, 0.62, 0.15)), **left_front})
    write_action(rig, "shield_ram", [(0, idle, "EASE"), (240, back, "EASE"), (560, back, "SNAP"), (620, ram, "EASE"), (780, ram, "EASE"), (1150, idle, "EASE")])
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **{**dict(left=((-0.65, 0.40, -0.25), (0.05, 0.85, 0.30)), low=0.74, lean=10), **a})
    write_action(rig, "shield_cut", [(0, idle, "EASE"), (240, s(118, 0.7, lag=20), "EASE"), (470, s(124, 0.8, lag=25), "SNAP"), (525, s(20, 0.1, ahead=0.10, feet=front), "SNAP"), (580, s(-85, -0.40, ahead=0.12, feet=front), "EASE"),
                                     (720, s(-90, -0.40, ahead=0.12, feet=front), "EASE"), (1050, idle, "EASE")])

    # A crossbow at the hip, then at the eye.
    base = dict(hips=(0, -0.02, 0.82), yaw=-24, lean=2, right=((0.35, -0.30, -0.85), (-0.05, 0.90, 0.10)), blade=(-0.10, 1, -0.25), other=0.30, fr=(0.13, -0.24), fl=(-0.11, 0.24), toes=(-45, 0))
    idle, calm = k(**base), k(**{**base, "hips": (0, -0.02, 0.81)})
    write_action(rig, "crossbow_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])
    aim = dict(hips=(0, 0.02, 0.74), yaw=-30, twist=-6, lean=6, grip=(0.10, 0.20, 1.50), blade=(0, 1, 0), other=0.32, fr=(0.15, -0.34), fl=(-0.12, 0.38), toes=(-50, 0), heels=(10, 0), nod=6)
    aimed, kick = k(**aim), k(**{**aim, "hips": (0, -0.08, 0.76), "lean": -4, "grip": (0.10, 0.08, 1.54), "blade": (0, 1, 0.22)})
    write_action(rig, "crossbow_shoot", [(0, idle, "EASE"), (320, aimed, "EASE"), (1000, aimed, "SNAP"), (1035, kick, "EASE"), (1160, aimed, "EASE"), (1600, idle, "EASE")])
    knee = k(**{**aim, "hips": (0, 0.0, 0.50), "grip": (0.10, 0.22, 1.16), "fr": (0.16, -0.40, 0.18), "fl": (-0.13, 0.36), "heels": (62, 0)})
    kicked = k(**{**aim, "hips": (0, -0.05, 0.52), "lean": -2, "grip": (0.10, 0.12, 1.20), "blade": (0, 1, 0.22), "fr": (0.16, -0.40, 0.18), "fl": (-0.13, 0.36), "heels": (62, 0)})
    shots = []
    for i in range(3):
        shots += [(1000 + i * 260, knee, "SNAP"), (1035 + i * 260, kicked, "EASE"), (1130 + i * 260, knee, "EASE")]
    write_action(rig, "crossbow_kneel", [(0, idle, "EASE"), (380, knee, "EASE"), *shots, (1800, idle, "EASE")])

    # The drum.
    base = dict(hips=(0, 0.0, 0.85), lean=-4, right=((0.45, 0.35, -0.75), (-0.20, 0.80, 0.30)), blade=(-0.45, 0.75, -0.25), left=((-0.45, 0.35, -0.75), (0.20, 0.80, 0.25)), fr=(0.17, 0.0), fl=(-0.17, 0.04), toes=(-28, 28))
    beat = lambda r, l, **a: k(**{**base, "right": ((0.65, 0.35, 0.55 * r - 0.35), (-0.15, 0.55, 0.9 * r)), "blade": (-0.25, 0.45, r) if r > 0 else (-0.35, 0.70, -0.50),
                                  "left": ((-0.65, 0.35, 0.55 * l - 0.35), (0.15, 0.55, 0.9 * l)), **a})
    idle, calm = k(**base), k(**{**base, "hips": (0, 0.0, 0.84)})
    write_action(rig, "drum_idle", [(0, idle, "EASE"), (450, calm, "EASE"), (900, idle, "EASE")])
    low = dict(right=((0.40, 0.55, -0.60), (-0.35, 0.80, -0.10)), left=((-0.40, 0.55, -0.60), (0.35, 0.80, -0.10)))
    hit_r = k(**{**base, **low, "hips": (0, 0, 0.80), "blade": (-0.35, 0.65, -0.55), "left": ((-0.80, 0.25, 0.45), (-0.05, 0.25, 0.95))})
    hit_l = k(**{**base, **low, "hips": (0, 0, 0.80), "right": ((0.80, 0.25, 0.45), (0.05, 0.25, 0.95)), "blade": (0, 0.1, 1)})
    both = k(**{**base, "hips": (0, -0.03, 0.88), "lean": -14, "right": ((0.65, 0.20, 0.75), (0.05, 0.15, 1)), "blade": (0, -0.2, 1), "left": ((-0.65, 0.20, 0.75), (-0.05, 0.15, 1)), "nod": -10})
    down = k(**{**base, **low, "hips": (0, 0.03, 0.72), "lean": 12, "blade": (-0.35, 0.65, -0.55)})
    write_action(rig, "drum_beat", [(0, idle, "EASE"), (140, hit_l, "SNAP"), (240, hit_r, "SNAP"), (340, hit_l, "SNAP"), (440, hit_r, "SNAP"), (560, both, "EASE"), (960, both, "SNAP"), (1015, down, "EASE"), (1200, down, "EASE"), (1600, idle, "EASE")])
    turn_ = lambda y, **a: k(**{**base, "yaw": y, "left": ((-0.55, 0.65, -0.20), (0.35, 0.85, 0.05)), "right": ((0.55, 0.65, -0.20), (-0.35, 0.85, 0.05)), "blade": (0.3, 0.8, 0.5), **a})
    write_action(rig, "drum_ram", [(0, idle, "EASE"), (300, turn_(0, hips=(0, -0.16, 0.76), lean=-10), "EASE"), (560, turn_(0, hips=(0, -0.18, 0.76), lean=-12), "SNAP"), (620, turn_(0, hips=(0, 0.26, 0.72), lean=16, **left_front), "EASE"),
                                   (800, turn_(0, hips=(0, 0.26, 0.72), lean=16, **left_front), "EASE"), (1200, idle, "EASE")])

    # Two hooks: both arms do the same, mirrored.
    pair = lambda up, fore, blade, **a: k(**{**dict(right=(up, fore), blade=blade, left=((-up[0], *up[1:]), (-fore[0], *fore[1:]))), **a})
    crouch = dict(hips=(0, -0.02, 0.66), lean=22, fr=(0.18, -0.26), fl=(-0.17, 0.30), toes=(-40, 10), heels=(10, 0))
    idle = pair((0.60, 0.25, -0.55), (0.10, 0.80, 0.35), (-0.25, 0.60, 0.70), **crouch)
    calm = pair((0.60, 0.25, -0.50), (0.10, 0.80, 0.40), (-0.25, 0.55, 0.75), **{**crouch, "hips": (0.02, -0.02, 0.645)})
    write_action(rig, "hooks_idle", [(0, idle, "EASE"), (600, calm, "EASE"), (1200, idle, "EASE")])
    wide = pair((0.85, -0.45, 0.25), (0.45, 0.20, 0.85), (0.4, 0.1, 0.9), hips=(0, -0.12, 0.76), lean=-4, **STAND)
    shut = pair((0.15, 0.95, -0.10), (-0.45, 0.80, -0.15), (-0.55, 0.80, -0.1), hips=(0, 0.16, 0.62), lean=24, **LUNGE)
    drag = pair((0.45, 0.10, -0.75), (-0.10, 0.55, 0.10), (-0.35, 0.80, 0.1), hips=(0, -0.16, 0.66), lean=-6, **STAND)
    write_action(rig, "hooks_drag", [(0, idle, "EASE"), (240, wide, "EASE"), (560, wide, "SNAP"), (620, shut, "EASE"), (700, shut, "SNAP"), (790, drag, "EASE"), (940, drag, "EASE"), (1250, idle, "EASE")])
    one = lambda r, l, **a: k(**{**dict(right=r[:2], blade=r[2], left=l), **a})
    high_r, down_r = ((0.55, -0.10, 0.80), (0.15, 0.10, 0.95), (0.1, -0.35, 0.9)), ((0.0, 0.85, -0.30), (-0.45, 0.70, -0.45), (-0.55, 0.70, -0.5))
    high_l, down_l = ((-0.55, -0.10, 0.80), (-0.15, 0.10, 0.95)), ((0.0, 0.85, -0.30), (0.45, 0.70, -0.45))
    write_action(rig, "hooks_rake", [(0, idle, "EASE"), (220, one(high_r, high_l, hips=(0, -0.08, 0.80), lean=-4, yaw=-20, **STAND), "EASE"), (480, one(high_r, high_l, hips=(0, -0.08, 0.80), lean=-6, yaw=-24, **STAND), "SNAP"),
                                     (545, one(down_r, high_l, hips=(0, 0.08, 0.70), lean=18, yaw=18, **front), "EASE"), (640, one(down_r, high_l, hips=(0, 0.08, 0.70), lean=18, yaw=20, **front), "SNAP"),
                                     (720, one(high_r, down_l, hips=(0, 0.16, 0.68), lean=22, yaw=-22, **left_front), "EASE"), (860, one(high_r, down_l, hips=(0, 0.16, 0.68), lean=22, yaw=-24, **left_front), "EASE"), (1200, idle, "EASE")])

    # The gourd: a sip for a friend, a flask for a foe.
    base = dict(hips=(0, 0.02, 0.76), lean=20, right=((0.35, 0.35, -0.80), (-0.10, 0.80, 0.40)), blade=(-0.2, 0.4, 0.9), left=((-0.30, 0.30, -0.85), (0.35, 0.80, 0.15)), fr=(0.12, -0.12), fl=(-0.11, 0.16), toes=(-30, 10), nod=-8)
    idle, calm = k(**base), k(**{**base, "hips": (0.02, 0.02, 0.75), "lean": 23})
    write_action(rig, "gourd_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])
    lifted = k(**{**base, "hips": (0, -0.02, 0.86), "lean": -8, "right": ((0.45, 0.30, 0.80), (-0.15, 0.25, 0.95)), "blade": (-0.2, 0.2, 1), "left": ((-0.45, 0.30, 0.80), (0.15, 0.25, 0.95)), "nod": -14})
    poured = k(**{**base, "hips": (0, 0.06, 0.76), "lean": 12, "right": ((0.35, 0.80, 0.30), (0.15, 0.90, 0.10)), "blade": (0, 0.7, -0.7), "left": ((-0.45, 0.75, 0.25), (-0.30, 0.85, 0.20))})
    write_action(rig, "gourd_pour", [(0, idle, "EASE"), (380, lifted, "EASE"), (800, lifted, "EASE"), (980, poured, "EASE"), (1300, poured, "EASE"), (1700, idle, "EASE")])
    behind = k(**{**base, "hips": (0, -0.10, 0.82), "yaw": -40, "lean": -8, "right": ((0.60, -0.55, 0.60), (0.20, -0.30, 0.95)), "blade": (0, -0.6, 0.8), "left": ((-0.30, 0.85, 0.25), (0.05, 0.95, 0.25)), **STAND})
    tossed = k(**{**base, "hips": (0, 0.12, 0.74), "yaw": 24, "lean": 22, "right": ((0.05, 0.95, 0.10), (-0.10, 0.95, -0.15)), "blade": (0, 0.9, -0.3), "left": ((-0.65, -0.30, -0.45), (-0.2, 0.3, -0.6)), **front})
    write_action(rig, "gourd_toss", [(0, idle, "EASE"), (320, behind, "EASE"), (700, behind, "SNAP"), (770, tossed, "EASE"), (940, tossed, "EASE"), (1350, idle, "EASE")])

    # A hammer on a chain: it hangs, it circles, it comes down.
    hang = dict(hips=(0, -0.02, 0.84), yaw=-14, right=((0.80, 0.40, 0.10), (0.35, 0.80, 0.25)), blade=(0.0, 0.0, -1), left=((-0.45, 0.10, -0.80), (0.40, 0.75, -0.10)), fr=(0.16, -0.20), fl=(-0.14, 0.22), toes=(-40, 5))
    idle = k(**{**hang, "blade": (0.05, 0.05, -1)})
    calm = k(**{**hang, "hips": (0, -0.02, 0.83), "blade": (-0.05, -0.05, -1)})
    write_action(rig, "hammer_idle", [(0, idle, "EASE"), (700, calm, "EASE"), (1400, idle, "EASE")])

    def overhead(a, height=0.12, **more):
        """The ball flies round above the head; a is its direction, 0 ahead and 90 to the right."""
        x, f = math.sin(math.radians(a)), math.cos(math.radians(a))
        return k(**{**dict(hips=(0, 0, 0.80), lean=2, right=((0.40 + 0.12 * x, 0.12 * f, 0.90), (0.18 * x - 0.15, 0.18 * f, 1.0)), blade=(x, f, height), left=((-0.70, 0.35, -0.10), (-0.30, 0.85, 0.10)), fr=(0.18, -0.14), fl=(-0.18, 0.20), toes=(-35, 15)), **more})
    wind = [(0, idle, "EASE"), (180, overhead(170, -0.4), "SNAP")] + [(180 + i * 55, overhead(170 - i * 60), "SNAP") for i in range(1, 9)]
    ring = [(620 + i * 40, overhead(-310 - i * 60, -0.32, hips=(0, 0.04, 0.68), lean=12, right=((0.55, 0.45, 0.25), (0.1, 0.8, 0.1))), "SNAP") for i in range(1, 11)]
    write_action(rig, "hammer_ring", [*wind, *ring, (1160, k(**{**hang, "blade": (0.6, 0.3, -0.8)}), "EASE"), (1600, idle, "EASE")])
    raised = overhead(180, 0.35, hips=(0, -0.06, 0.88), lean=-12, **{"right": ((0.35, 0.05, 0.95), (0.0, -0.05, 1.0))})
    top = k(hips=(0, 0.02, 0.84), lean=2, right=((0.25, 0.45, 0.85), (0.0, 0.60, 0.80)), blade=(0, 0.45, 0.9), left=((-0.60, 0.40, -0.20), (-0.2, 0.8, 0.1)), **STAND)
    fallen = k(hips=(0, 0.16, 0.62), lean=34, right=((0.12, 0.90, -0.30), (0.0, 0.92, -0.38)), blade=(0, 0.90, -0.45), left=((-0.60, -0.40, -0.10), (-0.4, -0.6, 0.2)), **LUNGE)
    write_action(rig, "hammer_drop", [(0, idle, "EASE"), (180, overhead(170, -0.4), "SNAP"), *[(180 + i * 60, overhead(170 - i * 60), "SNAP") for i in range(1, 7)], (640, raised, "EASE"), (860, raised, "SNAP"), (925, top, "SNAP"), (985, fallen, "EASE"),
                                       (1260, fallen, "EASE"), (1700, idle, "EASE")])
    cast = k(hips=(0, 0.18, 0.70), yaw=20, twist=16, lean=14, right=((0.08, 0.98, 0.05), (0.02, 1.0, 0.05)), blade=(0, 1, 0.0), left=((-0.65, -0.45, -0.10), (-0.3, -0.7, 0.2)), **LUNGE)
    write_action(rig, "hammer_cast", [(0, idle, "EASE"), (180, overhead(170, -0.4), "SNAP"), *[(180 + i * 65, overhead(170 - i * 60), "SNAP") for i in range(1, 9)], (760, overhead(-250, 0.0), "SNAP"), (830, cast, "EASE"), (1040, cast, "EASE"),
                                       (1180, k(**{**hang, "hips": (0, -0.12, 0.78), "blade": (0.4, 0.8, -0.5)}), "EASE"), (1550, idle, "EASE")])

    # The axe is so heavy that it swings its owner.
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **{**dict(other=0.42), **a})
    idle, calm = h((0.24, 0.12, 0.92), (-0.50, -0.10, 0.85), turn=-14, low=0.80), h((0.24, 0.12, 0.90), (-0.52, -0.12, 0.84), turn=-16, low=0.785)
    write_action(rig, "axe_idle", [(0, idle, "EASE"), (1100, calm, "EASE"), (2200, idle, "EASE")])
    turn_ = [(560 + i * 62, h((0.12, 0.46, 0.98), (0.30, 1, -0.05), turn=0, lean=14, low=0.66, spin=i * 72, feet=dict(fr=(0.20, 0.12), fl=(-0.20, -0.12), toes=(-10, 15), heels=(10, 14))), "SNAP") for i in range(0, 11)]
    write_action(rig, "axe_whirl", [(0, idle, "EASE"), (240, h((0.42, -0.02, 1.0), (0.55, -0.80, 0.0), turn=-62, low=0.68, lean=12), "EASE"), (500, h((0.44, -0.04, 1.0), (0.50, -0.85, 0.0), turn=-68, low=0.66, lean=13), "SNAP"), *turn_,
                                    (1290, h((-0.30, 0.24, 0.86), (-0.80, -0.20, -0.45), turn=40, lean=20, low=0.62, spin=720), "EASE"), (1600, h((-0.20, 0.24, 0.86), (-0.80, 0.10, -0.45), turn=24, lean=30, low=0.62, spin=720), "EASE"),
                                    (2100, h((0.24, 0.12, 0.92), (-0.50, -0.10, 0.85), turn=-14, low=0.80, spin=720), "EASE")])


# --- What build_characters.py needs to know
# name: (face, eyes, skin, hair, how it is worn, beard, simple)

HEADS = {
    "Shieldman": ("m0", "Deep", c.TAN, c.INK, "", "", True),
    "Crossbowman": ("w2", "Round", c.SKIN, c.INK, "", "", True),
    "Drummer": ("m3", "Large", c.TAN, c.INK, "", "short", True),
    "Raider": ("w3", "Hooded", c.TAN, c.INK, "", "", True),
    "Healer": ("old", "Drooping", c.TAN, c.PAPER, "", "", True),
    "Hammerer": ("m1", "Almond", c.TAN, c.INK, "cap", "long", False),
    "FanLady": ("w0", "Large", c.SKIN, c.INK, "cap", "", False),
    "Giant": ("brute", "Deep", c.SKIN, c.rgb("#5d3f33"), "cap", "long", False),
}


def people(dressed):
    """name: (body triangles, body paint, robe hem, clothes, weapon worn as part of the body)"""
    return {
        "Shieldman": (1000, dressed(c.MOSS, c.UMBER, c.TAN), 0.66, shieldman, None),
        "Crossbowman": (1000, dressed(c.SLATE, c.INK), 0.46, crossbowman, None),
        "Drummer": (1100, dressed(BRICK, c.INK, c.TAN, arms=c.TAN), 0.58, drummer, None),
        "Raider": (1200, dressed(TEAL, c.TAN, c.TAN, boots=c.TAN, arms=c.TAN), 0.80, raider, None),
        "Healer": (900, dressed(PLUM, c.UMBER, c.TAN, boots=c.UMBER), 0.40, gourd_healer, None),
        "Hammerer": (1700, dressed(c.INK, c.UMBER, c.TAN, arms=c.TAN), 0.64, hammerer, None),
        "FanLady": (1300, dressed(JADE, TEAL, boots=TEAL), 0.42, fan_lady, None),
        "Giant": (1800, dressed(c.SKIN, c.UMBER, c.SKIN, arms=c.SKIN), 0.70, axe_giant, None),
    }


WEAPONS = {"Crossbow": crossbow, "Bolt": bolt, "Drumstick": drumstick, "Meteor": meteor, "Axe": axe, "Flask": flask, "Venom": venom}
