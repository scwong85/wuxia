"""Builds assets/scenery/scenery.glb: plants and small things. Houses, walls and cliffs are built by the game itself
(scripts/view/brushwork.gd), in whatever size a place needs.

Usage: python art/blender/build_scenery.py
"""
import math
import random
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import costume as c  # noqa: E402

BAMBOO, LEAF, STONE = c.rgb("#a3ad7c"), c.rgb("#6f8562"), c.rgb("#9aa39f")
OUT = HERE.parents[1] / "assets/scenery/scenery.glb"


def bamboo(shape, rng):
    z, r, lean = 0.0, 0.055, rng.uniform(-0.03, 0.03)
    while z < 6.2:
        step = 0.62 + z * 0.05
        x = lean * z * z * 0.25
        nx = lean * (z + step) ** 2 * 0.25
        shape.tube([((x, 0, z), r * 1.18, r * 1.18), ((x, 0, z + 0.05), r, r), ((nx, 0, z + step), r * 0.95, r * 0.95)],
                   6, {}, BAMBOO, cap=False)
        if z > 2.4:
            for _ in range(3):
                turn, long = rng.uniform(0, math.tau), rng.uniform(0.45, 0.8)
                ox, oy = math.cos(turn), math.sin(turn)
                root, w = (nx + ox * r, oy * r, z + step), 0.055
                mid = (nx + ox * long * 0.5, oy * long * 0.5, z + step + 0.05)
                points = [root, (mid[0] - oy * w, mid[1] + ox * w, mid[2]), (nx + ox * long, oy * long, z + step - 0.28),
                          (mid[0] + oy * w, mid[1] - ox * w, mid[2])]
                under = (mid[0], mid[1], mid[2] - 0.03)
                v = [shape.add(p, {}, LEAF, 0.0, 0.0) for p in [*points, under]]
                shape.faces += [(v[0], v[1], v[2], v[3]), (v[0], v[3], v[4]), (v[3], v[2], v[4]), (v[2], v[1], v[4]), (v[1], v[0], v[4])]
        z += step
        r *= 0.93


def rock(shape, rng):
    rings = []
    for z, r in ((-0.1, 0.62), (0.18, 0.66), (0.46, 0.48), (0.66, 0.2)):
        rings.append([shape.add((r * math.cos(math.tau * i / 8) * rng.uniform(0.8, 1.2) * 1.25,
                                 r * math.sin(math.tau * i / 8) * rng.uniform(0.8, 1.2), z * rng.uniform(0.85, 1.15)), {},
                                c.LIGHT if z > 0.3 else STONE, 0.0, 1.6) for i in range(8)])
    shape.loft(rings)


def grass(shape, rng):
    for i in range(7):
        turn = math.tau * i / 7 + rng.uniform(-0.3, 0.3)
        ox, oy, h = math.cos(turn), math.sin(turn), rng.uniform(0.22, 0.42)
        w, out = 0.013, rng.uniform(0.08, 0.2)
        v = [shape.add(p, {}, c.MOSS, 0.0, 0.0) for p in
             ((ox * 0.03 - oy * w, oy * 0.03 + ox * w, 0), (ox * 0.03 + oy * w, oy * 0.03 - ox * w, 0),
              (ox * (0.03 + w), oy * (0.03 + w), 0), (ox * out, oy * out, h))]
        shape.faces += [(v[0], v[1], v[3]), (v[1], v[2], v[3]), (v[2], v[0], v[3])]


def cloud(shape, at, wide, high, rng, tone=c.MOSS):
    """A flat pad of needles, as pines are painted. Its top lies at at.z."""
    x, y, z = at
    rings = []
    for h, r in ((-high, 0.35), (-high * 0.75, 0.80), (-high * 0.35, 1.0), (-high * 0.08, 0.86), (0.0, 0.45)):
        rings.append([shape.add((x + math.cos(math.tau * i / 12) * r * wide * rng.uniform(0.88, 1.10), y + math.sin(math.tau * i / 12) * r * wide * rng.uniform(0.88, 1.10),
                                 z + h + rng.uniform(-0.03, 0.03)), {}, tone if h > -high * 0.5 else LEAF, 0.0, 1.4) for i in range(12)])
    shape.loft(rings)


def pine(shape, rng):
    """Its pads at 3.2 m (radius 1.6) and 5.4 m (radius 1.2) carry a person."""
    path = [((0, 0, -0.1), 0.26, 0.26), ((0.06, 0.02, 0.8), 0.20, 0.20), ((0.30, 0.0, 2.0), 0.16, 0.16), ((0.20, 0.05, 3.2), 0.13, 0.13), ((-0.10, 0.0, 4.2), 0.10, 0.10), ((0, 0, 5.4), 0.07, 0.07)]
    shape.tube(path, 8, {}, c.UMBER)
    for wide, z, far, count in ((1.15, 3.2, 0.75, 7), (0.9, 5.4, 0.55, 6)):
        cloud(shape, (0, 0, z), wide, 0.40, rng)
        for i in range(count):
            turn = math.tau * (i + rng.uniform(-0.2, 0.2)) / count
            cloud(shape, (math.cos(turn) * far, math.sin(turn) * far, z - rng.uniform(0.02, 0.16)), wide * rng.uniform(0.5, 0.68), 0.34, rng, c.MOSS if i % 2 else LEAF)
    cloud(shape, (0.9, 0.7, 2.3), 0.7, 0.28, rng)


def lantern(shape, rng):
    shape.tube([((0, 0, z), 0.05, 0.05) for z in (0, 2.6)], 6, {}, c.UMBER)
    shape.tube([((x, 0, 2.5), 0.035, 0.035) for x in (-0.05, 0.6)], 5, {}, c.UMBER, axis="x")
    shape.tube([((0.5, 0, 2.2 + d), r, r) for d, r in ((-0.46, 0.08), (-0.40, 0.17), (-0.22, 0.22), (-0.04, 0.17), (0.02, 0.08))], 10, {}, c.rgb("#d9774a"))
    shape.tube([((0.5, 0, z), 0.012, 0.012) for z in (1.4, 1.74)], 4, {}, c.RUST)


def banner(shape, rng):
    shape.tube([((0, 0, z), 0.045, 0.045) for z in (0, 4.2)], 6, {}, c.UMBER)
    rows = []
    for i in range(7):
        z = 4.0 - i * 0.42
        sway = 0.10 * math.sin(i * 0.9)
        rows.append([shape.add((x, sway + d, z), {}, c.RUST if i not in (0, 6) else c.PAPER, 0.0, 0.8) for x, d in ((0.06, 0), (0.72, 0.03), (0.72, 0.05), (0.06, 0.02))])
    shape.loft(rows)


def jar(shape, rng):
    shape.tube([((0, 0, z), r, r) for z, r in ((0, 0.18), (0.12, 0.27), (0.35, 0.30), (0.52, 0.20), (0.56, 0.15), (0.62, 0.18))], 12, {}, c.UMBER)
    shape.tube([((0, 0, z), r, r) for z, r in ((0.60, 0.19), (0.66, 0.17), (0.72, 0.06))], 10, {}, c.RUST)


def boat(shape, rng):
    """4 m long along x, its deck at 0.35."""
    rows = []
    for i in range(9):
        t = i / 8 * 2 - 1
        wide, lift = 0.62 * (1 - abs(t) ** 2.4) + 0.05, 0.42 * abs(t) ** 2.5
        x = t * 2.1
        rows.append([shape.add(p, {}, tone, 0.0, 1.0) for p, tone in
                     (((x, -wide, 0.42 + lift), c.UMBER), ((x, -wide * 0.6, 0.02 + lift * 0.8), c.DARK), ((x, wide * 0.6, 0.02 + lift * 0.8), c.DARK), ((x, wide, 0.42 + lift), c.UMBER),
                      ((x, wide * 0.8, 0.35 + lift * 0.7), c.OCHRE), ((x, -wide * 0.8, 0.35 + lift * 0.7), c.OCHRE))])
    shape.loft(rows)
    hood = []
    for i in range(5):
        x = -0.7 + i * 0.35
        hood.append([shape.add((x, 0.55 * math.cos(math.pi * j / 8), 0.4 + 0.75 * math.sin(math.pi * j / 8)), {}, c.STRAW, 0.0, 0.9) for j in range(9)])
    shape.loft(hood, closed=False, cap=False)


def stone_lamp(shape, rng):
    for z0, z1, r0, r1 in ((0, 0.18, 0.34, 0.30), (0.18, 0.85, 0.13, 0.11), (0.85, 0.98, 0.28, 0.30), (0.98, 1.30, 0.19, 0.19)):
        shape.tube([((0, 0, z0), r0, r0), ((0, 0, z1), r1, r1)], 6, {}, STONE)
    shape.tube([((0, 0, z), r, r) for z, r in ((1.28, 0.44), (1.36, 0.36), (1.52, 0.12), (1.64, 0.10), (1.70, 0.02))], 6, {}, c.DARK)
    shape.tube([((0, 0, z), 0.195, 0.195) for z in (1.06, 1.22)], 6, {}, c.rgb("#e9b65c"), 0.0, 0.3, cap=False)


def chest(shape, rng):
    for z0, z1, w, d, tone in ((0, 0.42, 0.42, 0.27, c.RUST), (0.42, 0.50, 0.44, 0.29, c.GOLD)):
        rings = [[shape.add((x * w, y * d, z), {}, tone, 0.0, 1.2) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z in (z0, z1)]
        shape.loft(rings)
    rings = [[shape.add((x, 0.27 * math.cos(math.pi * j / 6), 0.50 + 0.2 * math.sin(math.pi * j / 6)), {}, c.RUST, 0.0, 1.2) for j in range(7)] for x in (-0.42, 0.42)]
    shape.loft(rings)
    shape.tube([((0, -0.28, z), 0.06, 0.03) for z in (0.36, 0.56)], 6, {}, c.GOLD)


def bell(shape, rng):
    """A bronze bell in a frame of beams."""
    for x in (-0.95, 0.95):
        shape.tube([((x, 0, z), 0.09, 0.09) for z in (0, 2.3)], 6, {}, c.RUST)
    shape.tube([((x, 0, 2.3), 0.10, 0.10) for x in (-1.3, 1.3)], 6, {}, c.RUST, axis="x")
    shape.tube([((0, 0, z), r, r) for z, r in ((0.62, 0.56), (0.70, 0.55), (0.95, 0.47), (1.45, 0.42), (1.78, 0.33), (1.92, 0.14), (2.2, 0.05))], 12, {}, c.GOLD)
    shape.tube([((0, 0, z), 0.50, 0.50) for z in (0.98, 1.06)], 12, {}, c.UMBER, cap=False)


bpy.ops.wm.read_factory_settings(use_empty=True)
ink = bpy.data.materials.new("Ink")
for name, build in (("Bamboo", bamboo), ("Rock", rock), ("Grass", grass), ("Pine", pine), ("Lantern", lantern), ("Banner", banner), ("Jar", jar), ("Boat", boat),
                    ("StoneLamp", stone_lamp), ("Chest", chest), ("Bell", bell)):
    shape = c.Shape()
    build(shape, random.Random(7))
    obj = shape.build(name)
    obj.data.materials.append(ink)
    obj.data.calc_loop_triangles()
    print(f"{name}: {len(obj.data.loop_triangles)} triangles")
OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_vertex_color="ACTIVE",
                          export_all_vertex_colors=False, export_texcoords=True)
