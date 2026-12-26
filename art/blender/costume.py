"""Simple clothes and weapons, built from rings and weighted to the shared skeleton.

Vertex colour is read by shaders/ink.gdshader: red is the ink tone (0 black, 1 bare paper), green marks
cloth that takes the 内功 colour, blue is the outline thickness.
"""
import math

import bpy
from mathutils import Vector

from rig import WEAPON

INK, DARK, MID, LIGHT, PAPER = 0.08, 0.25, 0.5, 0.72, 0.95


def smooth(low, high, x):
    t = min(max((x - low) / (high - low), 0.0), 1.0)
    return t * t * (3 - 2 * t)


class Shape:
    """Collects vertices with weights and paint, then becomes one mesh object."""

    def __init__(self):
        self.points, self.faces, self.weights, self.paint = [], [], [], []

    def add(self, point, weights, tone, accent=0.0, line=1.0):
        self.points.append(Vector(point))
        self.weights.append(weights if isinstance(weights, dict) else {weights: 1.0})
        self.paint.append((tone, accent, line, 1.0))
        return len(self.points) - 1

    def loft(self, rings, closed=True, cap=True):
        """rings: lists of vertex indices with equal length."""
        count = len(rings[0])
        for a, b in zip(rings, rings[1:]):
            for i in range(count if closed else count - 1):
                j = (i + 1) % count
                self.faces.append((a[i], a[j], b[j], b[i]))
        if cap:
            self.faces.append(tuple(reversed(rings[0])))
            self.faces.append(tuple(rings[-1]))

    def tube(self, path, sides, weights, tone, accent=0.0, line=1.0, cap=True, axis="z"):
        """path: [(centre, radius a, radius b)] along one axis."""
        rings = []
        for centre, ra, rb in path:
            ring = []
            for i in range(sides):
                c, s = math.cos(math.tau * i / sides), math.sin(math.tau * i / sides)
                offset = {"z": (ra * c, rb * s, 0), "x": (0, ra * c, rb * s), "y": (ra * c, 0, rb * s)}[axis]
                point = Vector(centre) + Vector(offset)
                ring.append(self.add(point, weights(point) if callable(weights) else weights, tone, accent, line))
            rings.append(ring)
        self.loft(rings, cap=cap)

    def build(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        layer = mesh.color_attributes.new("Ink", "FLOAT_COLOR", "POINT")
        for i, colour in enumerate(self.paint):
            layer.data[i].color = colour
        mesh.shade_smooth()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        for i, weights in enumerate(self.weights):
            for bone, amount in weights.items():
                group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                group.add([i], amount, "REPLACE")
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        return obj


def skirt_weights(point):
    """Follow the hips at the top and the nearer thigh lower down."""
    legs = smooth(0.98, 0.66, point.z) * 0.85
    left = smooth(-0.13, 0.13, point.x)
    return {"DEF-hips": 1 - legs, "DEF-thigh.L": legs * left, "DEF-thigh.R": legs * (1 - left)}


def robe(shape, tone, length=0.46, flare=1.0, sides=14, accent=0.0):
    top, y = 1.13, 0.02
    path = []
    for t in (0.0, 0.3, 0.65, 1.0):
        z = top + (length - top) * t
        path.append(((0, y, z), 0.150 + 0.17 * flare * t**1.1, 0.118 + 0.17 * flare * t**1.1))
    shape.tube(path, sides, skirt_weights, tone, accent, cap=False)
    inner = [((0, y, length), path[-1][1], path[-1][2]), ((0, y, length + 0.3), 0.14, 0.12)]
    shape.tube(inner, sides, skirt_weights, INK, 0.0, 0.0, cap=False)  # the dark inside


def sash(shape, tone, accent=0.0, sides=14):
    waist = lambda p: {"DEF-hips": 0.5, "DEF-spine.001": 0.5}
    shape.tube([((0, 0.02, z), a, b) for z, a, b in
                ((1.04, 0.165, 0.130), (1.06, 0.176, 0.140), (1.12, 0.172, 0.136), (1.14, 0.155, 0.122))],
               sides, waist, tone, accent)
    for x, drop in ((0.055, 0.46), (0.095, 0.38)):  # hanging ends
        rows = []
        for z in (1.08, 0.9, 1.08 - drop):
            y = -0.125 - (1.08 - z) * 0.17
            weights = skirt_weights(Vector((x, y, z)))
            rows.append([shape.add((x + dx, y + dy, z), weights, tone, accent)
                         for dx, dy in ((-0.022, 0), (0.022, 0), (0.022, 0.012), (-0.022, 0.012))])
        shape.loft(rows)


def sleeves(shape, tone, flare=1.0, sides=10, trim=None):
    for side, sign in ((".R", -1), (".L", 1)):
        def weights(p, side=side):
            t = smooth(0.40, 0.52, abs(p.x))
            return {"DEF-upper_arm" + side: 1 - t, "DEF-forearm" + side: t}
        path = [(0.20, 0.070, 0.0), (0.33, 0.078, 0.0), (0.46, 0.082, -0.01),
                (0.58, 0.092 * flare, -0.025 * flare), (0.70, 0.112 * flare, -0.05 * flare)]
        shape.tube([((sign * x, 0.066, 1.441 + dz), r, r * 1.15) for x, r, dz in path], sides, weights, tone, axis="x")
        if trim is not None:
            x, r, dz = path[-1]
            shape.tube([((sign * (x - 0.03), 0.066, 1.441 + dz), r * 1.03, r * 1.18),
                        ((sign * (x + 0.012), 0.066, 1.441 + dz), r * 1.07, r * 1.22)],
                       sides, weights, trim[0], trim[1], cap=False, axis="x")


def collar(shape, tone, accent=0.0):
    """A crossed collar, the simplest sign of a robe."""
    for sign, lift in ((1, 0.0), (-1, 0.006)):
        rows = []
        for x, y, z in ((0.075, 0.03, 1.535), (0.075, -0.085, 1.46), (0.02, -0.130, 1.33), (-0.075, -0.135, 1.17)):
            bone = "DEF-spine.003" if z > 1.3 else "DEF-spine.002"
            y -= lift
            rows.append([shape.add((sign * (x + dx), y + dy, z), bone, tone, accent, 0.6)
                         for dx, dy in ((-0.022, 0), (0.022, 0), (0.022, 0.03), (-0.022, 0.03))])
        shape.loft(rows)


def hair(shape):
    head, z, y = "DEF-head", 1.70, 0.012
    shape.tube([((0, y + 0.02, z - 0.06), 0.095, 0.105), ((0, y + 0.012, z + 0.02), 0.106, 0.122),
                ((0, y + 0.008, z + 0.08), 0.088, 0.105), ((0, y + 0.01, z + 0.125), 0.045, 0.055)], 12, head, INK)
    shape.tube([((0, 0.05, z + d), r, r) for d, r in ((0.11, 0.020), (0.135, 0.042), (0.17, 0.046), (0.20, 0.022))],
               8, head, INK)
    shape.tube([((0, 0.05, z + d), 0.036, 0.036) for d in (0.112, 0.130)], 8, head, MID, 1.0)
    tail = lambda p: {"DEF-head": smooth(1.40, 1.62, p.z), "DEF-spine.003": 1 - smooth(1.40, 1.62, p.z)}
    shape.tube([((0, 0.150 + d, h), a, b) for d, h, a, b in
                ((-0.03, 1.76, 0.03, 0.02), (0.0, 1.62, 0.055, 0.03), (0.02, 1.45, 0.05, 0.026), (0.03, 1.24, 0.012, 0.01))],
               8, tail, INK)


def straw_hat(shape):
    head, z = "DEF-head", 1.735
    shape.tube([((0, 0.01, z - 0.012), 0.300, 0.300), ((0, 0.01, z), 0.305, 0.305), ((0, 0.01, z + 0.09), 0.135, 0.135),
                ((0, 0.01, z + 0.155), 0.018, 0.018)], 14, head, LIGHT, 0.0, 1.3)
    shape.tube([((0, 0.01, z + 0.052), 0.206, 0.206), ((0, 0.01, z + 0.078), 0.166, 0.166)], 14, head, DARK, 0.0, 0.0,
               cap=False)


def head_scarf(shape):
    head, z = "DEF-head", 1.70
    shape.tube([((0, 0.02, z - 0.03), 0.100, 0.118), ((0, 0.018, z + 0.05), 0.104, 0.122), ((0, 0.02, z + 0.11), 0.06, 0.08)],
               10, head, MID)
    shape.tube([((0, 0.135, z + 0.02), 0.03, 0.02), ((0.02, 0.19, z - 0.10), 0.035, 0.012)], 6, head, MID)


# Weapons are modelled along +Y from the grip, which is how the weapon bone points.

def blade(shape, profile, tone, bone=WEAPON, line=0.7):
    """profile: [(distance, half width, half thickness, curve)] with a diamond section."""
    shape.loft([[shape.add((curve + a * w, d, b * t), bone, tone, 0.0, line) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))]
                for d, w, t, curve in profile])


def sword(shape):
    shape.tube([((0, d, 0), r, r) for d, r in ((-0.17, 0.016), (-0.15, 0.024), (-0.13, 0.014), (0.06, 0.015))],
               6, WEAPON, INK, axis="y")
    blade(shape, [(0.05, 0.05, 0.02, 0), (0.075, 0.062, 0.022, 0), (0.095, 0.02, 0.012, 0)], DARK)
    blade(shape, [(0.09, 0.022, 0.008, 0), (0.80, 0.018, 0.007, 0), (0.98, 0.002, 0.002, 0)], PAPER)
    shape.tube([((0, -0.17, z), r, r) for z, r in ((-0.02, 0.008), (-0.14, 0.02), (-0.26, 0.012))], 5, WEAPON, MID, 1.0)


def sabre(shape):
    shape.tube([((0, d, 0), 0.017, 0.017) for d in (-0.13, 0.05)], 5, WEAPON, INK, axis="y")
    blade(shape, [(0.045, 0.05, 0.03, 0), (0.07, 0.05, 0.03, 0)], DARK)
    blade(shape, [(0.07, 0.022, 0.008, 0), (0.45, 0.034, 0.008, 0.02), (0.70, 0.045, 0.007, 0.055), (0.84, 0.003, 0.002, 0.11)],
          PAPER)
