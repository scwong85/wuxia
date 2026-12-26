"""Builds assets/scenery/scenery.glb: bamboo, rock and grass for the first arena.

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


bpy.ops.wm.read_factory_settings(use_empty=True)
ink = bpy.data.materials.new("Ink")
for name, build in (("Bamboo", bamboo), ("Rock", rock), ("Grass", grass)):
    shape = c.Shape()
    build(shape, random.Random(7))
    obj = shape.build(name)
    obj.data.materials.append(ink)
    obj.data.calc_loop_triangles()
    print(f"{name}: {len(obj.data.loop_triangles)} triangles")
OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_vertex_color="ACTIVE",
                          export_all_vertex_colors=False, export_texcoords=True)
