"""Builds assets/spirits/spirits.glb: creatures of ink that a form can let loose.

A creature lies stretched along x with its nose at 0 and its tail behind it. The game bends it along the way it flies
(shaders/spirit.gdshaderinc), so it needs no skeleton.

Vertex colour: anything as dark as INK takes the main colour of the creature, the rest keeps its pigment.
UV: how much it belongs to the mane, and the outline width.

Usage: python art/blender/build_spirits.py
"""
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import costume as c  # noqa: E402

OUT = HERE.parents[1] / "assets/spirits/spirits.glb"
LONG = 11.0  # nose to the end of the tail tuft
BONE, HOLLOW = c.rgb("#e6d6b0"), c.rgb("#b5483a")


def curve(points, count):
    """Evenly placed points on a smooth line through `points`."""
    points = [Vector(p) for p in points]
    ends = [points[0] * 2 - points[1], *points, points[-1] * 2 - points[-2]]
    out = []
    for i in range(count):
        t = i / (count - 1) * (len(points) - 1)
        k = min(int(t), len(points) - 2)
        t -= k
        a, b, d, e = ends[k:k + 4]
        out.append(0.5 * ((2 * b) + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    return out


def limb(shape, points, radius, tone, sides=6, steps=8, flat=1.0, accent=0.0, line=1.0, up=(0, 0, 1)):
    """A tapering round shape along a curve. `radius` maps 0..1 to a thickness; `flat` squeezes it along `up`."""
    path = curve(points, steps)
    rings = []
    for i, at in enumerate(path):
        way = (path[min(i + 1, steps - 1)] - path[max(i - 1, 0)]).normalized()
        side = way.cross(Vector(up))
        side = side.normalized() if side.length > 0.01 else Vector((0, 1, 0))
        over = side.cross(way)
        r = max(radius(i / (steps - 1)), 0.004)
        rings.append([shape.add(at + side * math.cos(math.tau * j / sides) * r + over * math.sin(math.tau * j / sides) * r * flat,
                                {}, tone, accent, line) for j in range(sides)])
    shape.loft(rings)


def ball(shape, at, size, tone, line=1.0, sides=8):
    rings = []
    for i in range(1, 6):
        turn = math.pi * i / 6
        rings.append([shape.add((at[0] + math.cos(turn) * size[0], at[1] + math.sin(turn) * math.cos(math.tau * j / sides) * size[1],
                                 at[2] + math.sin(turn) * math.sin(math.tau * j / sides) * size[2]), {}, tone, 0.0, line) for j in range(sides)])
    shape.loft(rings)


def thickness(s):
    """Half the width of the body, `s` metres behind the nose."""
    if s < 2.2:
        return 0.25 + 0.09 * c.smooth(1.0, 2.2, s)
    return 0.34 * (1 - c.smooth(4.5, 10.4, s)) + 0.045


def trunk(shape):
    rings, sides, count = [], 12, 64
    for i in range(count):
        s = 1.05 + (9.9 - 1.05) * i / (count - 1)
        r = thickness(s)
        ring = []
        for j in range(sides):
            turn = math.tau * j / sides
            low = -math.sin(turn)
            ring.append(shape.add((-s, math.cos(turn) * r, math.sin(turn) * r * 1.08), {}, c.PAPER if low > 0.75 else (c.STRAW if low > 0.4 else c.INK), 0.0, 1.5))
        rings.append(ring)
    shape.loft(rings)
    # The comb on its back.
    s = 1.9
    while s < 9.9:
        r, high = thickness(s), 0.16 + 0.75 * thickness(s)
        base = [shape.add((-s + 0.13, 0, r * 0.95), {}, c.MID, 1.0, 1.1), shape.add((-s - 0.17, 0.045, r * 0.9), {}, c.MID, 1.0, 1.1),
                shape.add((-s - 0.17, -0.045, r * 0.9), {}, c.MID, 1.0, 1.1), shape.add((-s - 0.30, 0, r + high), {}, c.MID, 1.0, 1.1)]
        shape.faces += [(base[0], base[1], base[3]), (base[1], base[2], base[3]), (base[2], base[0], base[3]), (base[0], base[2], base[1])]
        s += 0.27


def head(shape, rng):
    # Skull and snout: (behind the nose, half width, bottom, top)
    rings = []
    for s, w, low, high in ((0.02, 0.13, 0.06, 0.20), (0.10, 0.21, 0.02, 0.29), (0.26, 0.20, 0.01, 0.27), (0.48, 0.185, 0.0, 0.25),
                            (0.68, 0.23, -0.02, 0.34), (0.86, 0.30, -0.08, 0.45), (1.06, 0.29, -0.18, 0.43), (1.35, 0.25, -0.22, 0.32)):
        rings.append([shape.add((-s, math.copysign(abs(math.cos(t)) ** 0.75, math.cos(t)) * w, (low + high) / 2 + math.copysign(abs(math.sin(t)) ** 0.75, math.sin(t)) * (high - low) / 2),
                                {}, c.INK, 0.0, 1.5) for t in (math.tau * j / 12 for j in range(12))])
    shape.loft(rings)
    # Lower jaw, wide open.
    rings = []
    for s, w, z, thick in ((0.20, 0.07, -0.36, 0.05), (0.32, 0.14, -0.35, 0.07), (0.60, 0.16, -0.26, 0.08), (0.90, 0.19, -0.16, 0.10), (1.12, 0.2, -0.10, 0.12)):
        rings.append([shape.add((-s, math.cos(math.tau * j / 8) * w, z + math.sin(math.tau * j / 8) * thick), {}, c.STRAW, 0.0, 1.4) for j in range(8)])
    shape.loft(rings)
    limb(shape, [(-0.95, 0, -0.06), (-0.60, 0, -0.17), (-0.30, 0, -0.17), (-0.08, 0, -0.10)], lambda t: 0.09 * (1 - t * 0.7), HOLLOW, 6, 6, 0.4, 0.0, 0.8)
    for side in (-1, 1):
        for s in (0.10, 0.24, 0.38, 0.52):
            long = 0.16 if s == 0.10 else 0.09
            limb(shape, [(-s, side * 0.15, 0.03), (-s - 0.01, side * 0.15, 0.03 - long / 2), (-s - 0.03, side * 0.14, 0.03 - long)], lambda t: 0.028 * (1 - t), c.PAPER, 4, 3, 1.0, 0.0, 0.6)
        for s in (0.30, 0.46):
            limb(shape, [(-s, side * 0.11, -0.29), (-s, side * 0.11, -0.22), (-s, side * 0.11, -0.15)], lambda t: 0.026 * (1 - t), c.PAPER, 4, 3, 1.0, 0.0, 0.6)
        ball(shape, (-0.13, side * 0.13, 0.25), (0.11, 0.08, 0.08), c.INK, 1.3)  # nostril
        ball(shape, (-0.76, side * 0.21, 0.39), (0.12, 0.085, 0.11), c.rgb("#f6d25a"), 1.4)
        ball(shape, (-0.69, side * 0.255, 0.41), (0.055, 0.055, 0.065), c.rgb("#3b3338"), 0.3, 6)
        # Brow, swept up like a flame.
        limb(shape, [(-0.62, side * 0.18, 0.47), (-0.82, side * 0.26, 0.55), (-1.05, side * 0.38, 0.66), (-1.25, side * 0.46, 0.86)], lambda t: 0.085 * math.sin(math.pi * (0.25 + 0.75 * t)), c.MID, 6, 7, 0.6, 1.0, 1.1)
        # Antlers.
        limb(shape, [(-0.95, side * 0.13, 0.38), (-1.20, side * 0.22, 0.72), (-1.60, side * 0.34, 0.92), (-2.10, side * 0.38, 1.18)], lambda t: 0.068 * (1 - t * 0.85), BONE, 7, 9, 1.0, 0.0, 1.3)
        limb(shape, [(-1.28, side * 0.24, 0.77), (-1.34, side * 0.36, 1.00), (-1.52, side * 0.46, 1.20)], lambda t: 0.045 * (1 - t * 0.85), BONE, 6, 5, 1.0, 0.0, 1.2)
        limb(shape, [(-1.60, side * 0.34, 0.92), (-1.80, side * 0.50, 0.98), (-2.05, side * 0.62, 1.00)], lambda t: 0.04 * (1 - t * 0.85), BONE, 6, 5, 1.0, 0.0, 1.2)
        # Whiskers, long enough to be read from far away.
        limb(shape, [(-0.14, side * 0.20, 0.16), (-0.30, side * 0.55, 0.30), (-0.95, side * 0.95, 0.42), (-1.75, side * 0.85, 0.20), (-2.6, side * 1.15, 0.35), (-3.3, side * 0.95, 0.25)],
             lambda t: 0.034 * (1 - t) + 0.006, c.MID, 5, 22, 1.0, 1.0, 1.0)
        # Ear
        limb(shape, [(-1.08, side * 0.26, 0.24), (-1.28, side * 0.46, 0.30), (-1.55, side * 0.56, 0.36)], lambda t: 0.10 * math.sin(math.pi * (0.2 + 0.8 * t)), c.INK, 6, 5, 0.45, 0.0, 1.2)
    # Beard and mane: flames that stream back.
    for i in range(5):
        y = (i - 2) * 0.07
        limb(shape, [(-0.42 - abs(y), y, -0.36), (-0.62, y * 1.6, -0.60), (-0.98, y * 2.2, -0.66), (-1.3 - rng.uniform(0, 0.3), y * 2.6, -0.52)], lambda t: 0.06 * math.sin(math.pi * (0.2 + 0.8 * t)), c.MID, 5, 7, 0.6, 1.0, 1.0)
    for row, (start, long, count) in enumerate(((1.12, 1.15, 11), (1.42, 1.35, 11), (1.75, 1.1, 9))):
        for i in range(count):
            turn = math.pi * (-0.22 + 1.44 * i / (count - 1))
            y, z = math.cos(turn), math.sin(turn)
            far = long * rng.uniform(0.75, 1.15)
            out = 0.30 + 0.10 * row
            wave = rng.uniform(-0.14, 0.14)
            limb(shape, [(-start, y * 0.24, z * 0.24 + 0.03), (-start - far * 0.3, y * (out + 0.18), z * (out + 0.18) + 0.05), (-start - far * 0.68, y * (out + 0.12) + wave, z * (out + 0.14) + 0.05),
                         (-start - far, y * (out + 0.34) + wave, z * (out + 0.34) + 0.1)],
                 lambda t: 0.115 * math.sin(math.pi * (0.16 + 0.84 * t)), c.MID, 5, 7, 0.45, 1.0, 1.1, (0, y, z))


def legs(shape):
    for s, back in ((3.0, 0), (6.4, 1)):
        r = thickness(s)
        for side in (-1, 1):
            shift = 0.35 * side  # one paw reaches further than the other
            hip, knee = (-s, side * r * 0.7, -r * 0.35), (-s - 0.42 + shift * 0.4, side * (r + 0.42), -r - 0.12)
            paw = (-s + 0.12 + shift, side * (r + 0.62), -r - 0.46)
            limb(shape, [hip, knee, paw], lambda t: 0.15 * (1 - t) + 0.065, c.INK, 8, 8, 1.0, 0.0, 1.4)
            for i in range(3):  # a tuft at the elbow
                limb(shape, [knee, (knee[0] - 0.3, knee[1] + side * 0.05 * i, knee[2] + 0.05 * i), (knee[0] - 0.62, knee[1] + side * 0.14 * i, knee[2] + 0.12 * i)],
                     lambda t: 0.06 * math.sin(math.pi * (0.2 + 0.8 * t)), c.MID, 5, 5, 0.5, 1.0, 1.0)
            for i in range(5):  # five claws, as only an emperor's dragon has
                turn = math.pi * (0.12 + 0.19 * i) if i < 4 else math.pi * 1.2
                x, y = math.sin(turn), math.cos(turn) * side
                limb(shape, [paw, (paw[0] + x * 0.17, paw[1] + y * 0.17, paw[2] + 0.05), (paw[0] + x * 0.32, paw[1] + y * 0.32, paw[2] - 0.12)], lambda t: 0.05 * (1 - t) + 0.004, BONE, 5, 5, 1.0, 0.0, 1.1)


def tail(shape, rng):
    for i in range(13):
        turn = math.tau * i / 13
        y, z = math.cos(turn), math.sin(turn)
        far = rng.uniform(0.75, 1.35)
        limb(shape, [(-9.55, y * 0.05, z * 0.05), (-9.55 - far * 0.35, y * 0.24, z * 0.28), (-9.55 - far * 0.72, y * 0.20, z * 0.26), (-9.55 - far, y * 0.36, z * 0.42)],
             lambda t: 0.095 * math.sin(math.pi * (0.14 + 0.86 * t)), c.MID, 5, 7, 0.5, 1.0, 1.1, (0, y, z))


def dragon(shape, rng):
    trunk(shape)
    head(shape, rng)
    legs(shape)
    tail(shape, rng)


def goose(shape, rng):
    """A wild goose, 1.5 m from beak to tail. The shader beats whatever is far from its middle."""
    limb(shape, [(-0.02, 0, 0.0), (-0.16, 0, 0.025), (-0.40, 0, -0.01), (-0.62, 0, -0.03), (-0.95, 0, -0.02), (-1.25, 0, 0.0), (-1.42, 0, 0.02)],
         lambda t: 0.012 + 0.055 * c.smooth(0.0, 0.10, t) - 0.020 * c.smooth(0.12, 0.28, t) + 0.115 * c.smooth(0.30, 0.58, t) - 0.15 * c.smooth(0.70, 1.0, t), c.INK, 9, 20, 0.92, 0.0, 1.2)
    limb(shape, [(0.02, 0, -0.01), (-0.06, 0, 0.0), (-0.11, 0, 0.01)], lambda t: 0.010 + 0.024 * t, BONE, 6, 4, 0.8, 0.0, 0.8)
    for side in (-1, 1):
        # Arm and hand of the wing, then the feathers that hang behind it.
        limb(shape, [(-0.62, side * 0.08, 0.05), (-0.52, side * 0.45, 0.08), (-0.66, side * 0.85, 0.06), (-0.98, side * 1.22, 0.02)], lambda t: 0.055 * (1 - 0.8 * t) + 0.008, c.INK, 6, 10, 0.55, 0.0, 1.1)
        for i in range(11):
            t = i / 10
            root = curve([(-0.62, side * 0.10, 0.05), (-0.54, side * 0.45, 0.08), (-0.66, side * 0.85, 0.06), (-0.95, side * 1.20, 0.02)], 11)[i]
            far = 0.46 + 0.10 * math.sin(math.pi * t)
            way = Vector((-1.0, side * (0.10 + 0.85 * t * t), -0.03)).normalized()
            limb(shape, [root, root + way * far * 0.5, root + way * far], lambda u: 0.075 * math.sin(math.pi * (0.25 + 0.72 * u)), c.MID, 5, 4, 0.16, 1.0, 0.9)
    for i in range(5):
        y = (i - 2) * 0.055
        limb(shape, [(-1.30, y * 0.6, 0.01), (-1.48, y * 1.6, 0.0), (-1.64, y * 2.4, -0.01)], lambda t: 0.036 * (1 - 0.7 * t), c.MID, 5, 4, 0.3, 1.0, 0.9)


def great_fish(shape, rng):
    """鲲: seven metres of dark back and pale belly, with fins that are nearly wings."""
    def wide(s):
        return 0.16 + 0.72 * c.smooth(0.0, 1.7, s) - 0.80 * c.smooth(2.4, 6.1, s)
    rings, sides, count = [], 14, 44
    for i in range(count):
        s = 0.02 + 6.2 * i / (count - 1)
        r = wide(s)
        ring = []
        for j in range(sides):
            turn = math.tau * j / sides
            low = -math.sin(turn)
            tone = c.PAPER if low > 0.60 and s < 5 else (c.STRAW if low > 0.35 and s < 5 else c.INK)
            ring.append(shape.add((-s, math.cos(turn) * r * 1.08, math.sin(turn) * r * (0.80 if low < 0 else 0.66)), {}, tone, 0.0, 1.5))
        rings.append(ring)
    shape.loft(rings)
    for i in range(7):  # the folds of its throat
        y = (i - 3) * 0.16
        limb(shape, [(-0.35, y * 0.55, -0.24 + 0.05 * abs(i - 3)), (-1.2, y, -0.52 + 0.06 * abs(i - 3)), (-2.4, y * 0.9, -0.52 + 0.05 * abs(i - 3))], lambda t: 0.022 * math.sin(math.pi * (0.1 + 0.85 * t)) + 0.004, c.INK, 4, 8, 1.0, 0.0, 0.5)
    for side in (-1, 1):
        ball(shape, (-1.02, side * 0.66, 0.08), (0.11, 0.05, 0.085), c.rgb("#f6d25a"), 1.2)
        ball(shape, (-0.98, side * 0.70, 0.08), (0.05, 0.03, 0.05), c.rgb("#3b3338"), 0.3, 6)
        limb(shape, [(-0.10, side * 0.18, -0.02), (-0.55, side * 0.55, -0.10), (-1.0, side * 0.76, -0.14)], lambda t: 0.028 * math.sin(math.pi * (0.1 + 0.85 * t)) + 0.004, c.INK, 4, 7, 1.0, 0.0, 0.6)  # mouth
        # Fins, long as wings, with rays of the lighter colour.
        limb(shape, [(-1.65, side * 0.70, -0.15), (-2.10, side * 1.30, -0.10), (-2.80, side * 1.95, 0.0), (-3.75, side * 2.45, 0.08)], lambda t: 0.36 * math.sin(math.pi * (0.22 + 0.76 * t)), c.INK, 8, 12, 0.18, 0.0, 1.4, (0, 0, 1))
        for i in range(6):
            t = i / 5
            root = curve([(-2.0, side * 0.85, -0.12), (-2.45, side * 1.35, -0.06), (-3.05, side * 1.90, 0.02), (-3.70, side * 2.35, 0.08)], 6)[i]
            limb(shape, [root, root + Vector((-0.42, side * 0.06, 0)), root + Vector((-0.86 + 0.2 * t, side * 0.02, 0.02))], lambda u: 0.10 * math.sin(math.pi * (0.2 + 0.78 * u)), c.MID, 5, 5, 0.2, 1.0, 1.0)
        # The fluke lies flat, as a whale's does.
        limb(shape, [(-6.0, side * 0.05, 0), (-6.35, side * 0.55, 0.02), (-6.85, side * 1.10, 0.03), (-7.35, side * 1.35, 0.02)], lambda t: 0.27 * math.sin(math.pi * (0.25 + 0.73 * t)), c.INK, 7, 9, 0.2, 0.0, 1.3, (0, 0, 1))
        for i in range(4):
            limb(shape, [(-6.3 - 0.14 * i, side * (0.25 + 0.25 * i), 0), (-6.75 - 0.16 * i, side * (0.27 + 0.27 * i), 0.0), (-7.25 - 0.14 * i, side * (0.22 + 0.30 * i), 0)], lambda t: 0.085 * math.sin(math.pi * (0.2 + 0.78 * t)), c.MID, 5, 6, 0.25, 1.0, 1.0)
    limb(shape, [(-3.5, 0, 0.42), (-3.95, 0, 0.72), (-4.45, 0, 0.78)], lambda t: 0.16 * (1 - 0.8 * t), c.INK, 6, 6, 0.4, 0.0, 1.2, (0, 1, 0))


bpy.ops.wm.read_factory_settings(use_empty=True)
ink = bpy.data.materials.new("Ink")
for name, build in (("Dragon", dragon), ("Goose", goose), ("Fish", great_fish)):
    shape = c.Shape()
    build(shape, random.Random(7))
    obj = shape.build(name)
    obj.data.materials.append(ink)
    obj.data.calc_loop_triangles()
    print(f"{name}: {len(obj.data.loop_triangles)} triangles, {-min(p.x for p in shape.points):.2f} m long")
OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_vertex_color="ACTIVE",
                          export_all_vertex_colors=False, export_texcoords=True)
