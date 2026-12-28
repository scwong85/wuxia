"""Simple clothes and weapons, built from rings and weighted to the shared skeleton.

shaders/ink.gdshader reads the vertex colour as the pigment (stored as sRGB), UV.x as how much the cloth
takes the 内功 colour and UV.y as the outline thickness.
"""
import math

import bmesh
import bpy
from mathutils import Vector

from rig import WEAPON



def rgb(text):
    return tuple(int(text[i:i + 2], 16) / 255 for i in (1, 3, 5))


# Plain ink, from black to bare paper.
INK, DARK, MID, LIGHT, PAPER = (rgb(c) for c in ("#38353a", "#7c7771", "#ada79b", "#cdc6b8", "#e8e1d2"))
# Mineral and plant pigments. Muted, so 内功 and danger colours stay the strongest on the screen.
SKIN, TAN = rgb("#e6c6a4"), rgb("#c99a74")
MOON, INDIGO, SLATE = rgb("#dde0d6"), rgb("#56708a"), rgb("#6d7f86")  # 月白, 花青
OCHRE, UMBER, RUST = rgb("#cf9544"), rgb("#7d6550"), rgb("#96523c")  # 赭石
STRAW, MOSS, MAUVE, GOLD = rgb("#d3b173"), rgb("#7d8a5e"), rgb("#b295ab"), rgb("#d9b04a")
STEEL = rgb("#dfe3e0")


def smooth(low, high, x):
    t = min(max((x - low) / (high - low), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def bump(value, middle, wide):
    return math.exp(-((value - middle) / wide) ** 2)


class Shape:
    """Collects vertices with weights and paint, then becomes one mesh object."""

    def __init__(self):
        self.points, self.faces, self.weights, self.paint = [], [], [], []
        self.open = []  # flat strokes, which already look to the front

    def add(self, point, weights, tone, accent=0.0, line=1.0):
        self.points.append(Vector(point))
        self.weights.append(weights if isinstance(weights, dict) else {weights: 1.0})
        self.paint.append((tone, accent, line))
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
        mesh.from_pydata(self.points, [], self.faces + self.open)
        paint(mesh, self.paint)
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
        bpy.ops.mesh.select_mode(type="FACE")
        bpy.ops.mesh.select_all(action="DESELECT")
        bpy.ops.object.mode_set(mode="OBJECT")
        for i, face in enumerate(mesh.polygons):
            face.select = i < len(self.faces)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        turn_outside(mesh)
        return obj


def turn_outside(mesh):
    """Blender guesses wrong for a few bent bands; a closed piece with a negative volume is inside out."""
    whole = bmesh.new()
    whole.from_mesh(mesh)
    left = set(whole.faces)
    while left:
        piece, edge = set(), [left.pop()]
        while edge:
            face = edge.pop()
            piece.add(face)
            for near in {f for e in face.edges for f in e.link_faces} & left:
                left.discard(near)
                edge.append(near)
        if all(len(e.link_faces) == 2 for f in piece for e in f.edges):
            volume = sum(f.calc_center_median().dot(f.normal) * f.calc_area() for f in piece)
            if volume < 0:
                bmesh.ops.reverse_faces(whole, faces=list(piece))
    whole.to_mesh(mesh)
    whole.free()


def paint(mesh, colours):
    """colours: (pigment, accent, line) for each vertex."""
    layer = mesh.color_attributes.new("Ink", "FLOAT_COLOR", "POINT")
    for i, (pigment, _, _) in enumerate(colours):
        layer.data[i].color = (*pigment, 1.0)
    marks = mesh.uv_layers.new(name="Marks")
    for loop in mesh.loops:
        _, accent, line = colours[loop.vertex_index]
        marks.data[loop.index].uv = (accent, 1.0 - line)  # glTF turns V upside down


def skirt_weights(point):
    """Follow the hips at the top and the nearer thigh lower down."""
    legs = smooth(0.98, 0.66, point.z) * 0.85
    left = smooth(-0.13, 0.13, point.x)
    return {"DEF-hips": 1 - legs, "DEF-thigh.L": legs * left, "DEF-thigh.R": legs * (1 - left)}


def robe(shape, tone, length=0.46, flare=1.0, sides=14, accent=0.0, hem=None):
    top, y = 1.13, 0.02
    path = []
    for t in (0.0, 0.3, 0.65, 1.0):
        z = top + (length - top) * t
        path.append(((0, y, z), 0.150 + 0.17 * flare * t**1.1, 0.118 + 0.17 * flare * t**1.1))
    shape.tube(path, sides, skirt_weights, tone, accent, cap=False)
    if hem:
        colour, glow = hem
        low = path[-1]
        shape.tube([((0, y, length + 0.055), low[1] * 0.985, low[2] * 0.985),
                    ((0, y, length - 0.004), low[1] * 1.025, low[2] * 1.025)], sides, skirt_weights, colour, glow, cap=False)
    inner = [((0, y, length + 0.004), path[-1][1] * 0.98, path[-1][2] * 0.98),
             ((0, y, length + 0.14), path[-1][1] * 0.55, path[-1][2] * 0.55)]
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


def neckband(shape, tone):
    shape.tube([((0, 0.03, 1.485), 0.125, 0.105), ((0, 0.03, 1.525), 0.088, 0.088), ((0, 0.028, 1.575), 0.070, 0.074)], 12, "DEF-spine.003",
               tone, cap=False)


def collar(shape, tone, accent=0.0):
    """A crossed collar, the simplest sign of a robe."""
    for sign, lift in ((1, 0.0), (-1, 0.006)):
        rows = []
        for x, y, z in ((0.075, 0.03, 1.535), (0.075, -0.112, 1.46), (0.02, -0.158, 1.33), (-0.075, -0.150, 1.17)):
            bone = "DEF-spine.003" if z > 1.3 else "DEF-spine.002"
            y -= lift
            rows.append([shape.add((sign * (x + dx), y + dy, z), bone, tone, accent, 0.6)
                         for dx, dy in ((-0.022, 0), (0.022, 0), (0.022, 0.03), (-0.022, 0.03))])
        shape.loft(rows)


def beads(shape, tone):
    for i in range(12):
        turn = math.tau * i / 12
        front = 0.5 - 0.5 * math.cos(turn)
        x, y, z = 0.115 * math.sin(turn), 0.075 - 0.225 * front, 1.52 - 0.17 * front
        shape.tube([((x, y, z + d), r, r) for d, r in ((-0.022, 0.008), (0, 0.024), (0.022, 0.008))], 5, "DEF-spine.003",
                   tone, 0.0, 0.6)


def mantle(shape, tone, drop=0.16, wide=1.0):
    """Cloth or fur over the shoulders."""
    shape.tube([((0, 0.03, 1.565), 0.075, 0.075), ((0, 0.03, 1.525), 0.165 * wide, 0.125),
                ((0, 0.03, 1.525 - drop * 0.6), 0.215 * wide, 0.165), ((0, 0.03, 1.525 - drop), 0.225 * wide, 0.170)],
               12, "DEF-spine.003", tone, cap=False)


def shoulder_cloth(shape, tone):
    """The monk's 袈裟: a band from the left shoulder to the right hip."""
    rows = []
    for x, y, z in ((0.13, 0.13, 1.40), (0.15, 0.04, 1.545), (0.12, -0.10, 1.47), (0.02, -0.158, 1.33), (-0.10, -0.150, 1.18),
                    (-0.165, -0.04, 1.08)):
        bone = "DEF-spine.003" if z > 1.3 else "DEF-spine.001"
        rows.append([shape.add((x + dx, y + dy, z + dz), bone, tone) for dx, dy, dz in
                     ((-0.05, 0, -0.03), (0.05, 0, 0.03), (0.05, 0.03, 0.03), (-0.05, 0.03, -0.03))])
    shape.loft(rows)


def long_hair(shape):
    head, z = "DEF-head", 1.70

    def fall(p):
        up, low = smooth(1.42, 1.64, p.z), smooth(1.30, 1.05, p.z)
        return {"DEF-head": up, "DEF-spine.003": (1 - up) * (1 - low), "DEF-spine.001": (1 - up) * low}
    shape.tube([((0, 0.09, 1.76), 0.07, 0.03), ((0, 0.135, 1.62), 0.088, 0.035), ((0, 0.155, 1.42), 0.085, 0.032),
                ((0, 0.170, 1.20), 0.060, 0.026), ((0, 0.185, 1.00), 0.010, 0.010)], 9, fall, INK)
    for sign in (-1, 1):  # two loops of hair and a pin
        shape.tube([((sign * 0.045, 0.045, z + d), r, r * 0.8) for d, r in ((0.10, 0.02), (0.13, 0.042), (0.17, 0.040), (0.195, 0.015))],
                   7, head, INK)
    shape.tube([((x, 0.045, z + 0.148), r, r) for x, r in ((-0.13, 0.006), (0.12, 0.006), (0.13, 0.018), (0.15, 0.004))],
               6, head, GOLD, 0.0, 0.6, axis="x")


def straw_hat(shape):
    head, z = "DEF-head", 1.735
    shape.tube([((0, 0.01, z - 0.012), 0.300, 0.300), ((0, 0.01, z), 0.305, 0.305), ((0, 0.01, z + 0.09), 0.135, 0.135),
                ((0, 0.01, z + 0.155), 0.018, 0.018)], 14, head, STRAW, 0.0, 1.3)
    shape.tube([((0, 0.01, z + 0.052), 0.206, 0.206), ((0, 0.01, z + 0.078), 0.166, 0.166)], 14, head, UMBER, 0.0, 0.0,
               cap=False)


def head_scarf(shape, tone):
    head, z = "DEF-head", 1.70
    shape.tube([((0, 0.006, z + 0.055), 0.098, 0.124), ((0, 0.004, z + 0.095), 0.096, 0.114), ((0, 0.006, z + 0.138), 0.055, 0.065)],
               10, head, tone)
    shape.tube([((0, 0.135, z + 0.02), 0.03, 0.02), ((0.02, 0.19, z - 0.10), 0.035, 0.012)], 6, head, tone)


# Weapons are modelled along +Y from the grip, which is how the weapon bone points.

def blade(shape, profile, tone, bone=WEAPON, line=0.7):
    """profile: [(distance, half width, half thickness, curve)] with a diamond section."""
    shape.loft([[shape.add((curve + a * w, d, b * t), bone, tone, 0.0, line) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))]
                for d, w, t, curve in profile])


def sword(shape):
    shape.tube([((0, d, 0), r, r) for d, r in ((-0.17, 0.016), (-0.15, 0.024), (-0.13, 0.014), (0.06, 0.015))],
               6, WEAPON, INK, axis="y")
    blade(shape, [(0.05, 0.05, 0.02, 0), (0.075, 0.062, 0.022, 0), (0.095, 0.02, 0.012, 0)], GOLD)
    blade(shape, [(0.09, 0.022, 0.008, 0), (0.80, 0.018, 0.007, 0), (0.98, 0.002, 0.002, 0)], STEEL)
    shape.tube([((0, -0.17, z), r, r) for z, r in ((-0.02, 0.008), (-0.14, 0.02), (-0.26, 0.012))], 5, WEAPON, MID, 1.0)


def sabre(shape):
    shape.tube([((0, d, 0), 0.017, 0.017) for d in (-0.13, 0.05)], 5, WEAPON, INK, axis="y")
    blade(shape, [(0.045, 0.05, 0.03, 0), (0.07, 0.05, 0.03, 0)], DARK)
    blade(shape, [(0.07, 0.022, 0.008, 0), (0.45, 0.034, 0.008, 0.02), (0.70, 0.045, 0.007, 0.055), (0.84, 0.003, 0.002, 0.11)],
          STEEL)


def rod(shape, start, end, radius, tone, sides=7, accent=0.0, line=0.8):
    shape.tube([((0, d, 0), r, r) for d, r in ((start, radius * 0.8), (start + 0.02, radius), (end - 0.02, radius), (end, radius * 0.8))],
               sides, WEAPON, tone, accent, line, axis="y")


def great_sabre(shape):
    """刀: a long, broad single edge with a ring at the end of the grip."""
    rod(shape, -0.24, 0.07, 0.017, INK)
    shape.tube([((0, d, 0), r, r * 0.4) for d, r in ((-0.31, 0.02), (-0.28, 0.042), (-0.245, 0.02))], 8, WEAPON, GOLD, axis="y")
    blade(shape, [(0.06, 0.06, 0.03, 0), (0.09, 0.06, 0.03, 0)], GOLD)
    blade(shape, [(0.09, 0.030, 0.010, 0), (0.45, 0.044, 0.010, 0.012), (0.80, 0.066, 0.009, 0.035), (0.95, 0.050, 0.007, 0.060), (1.06, 0.003, 0.002, 0.10)], STEEL)
    shape.tube([((0, -0.28, z), r, r) for z, r in ((-0.02, 0.010), (-0.14, 0.026), (-0.30, 0.012))], 5, WEAPON, RUST, 1.0)


def spear(shape):
    """枪: held at a third, with a red tassel below the head."""
    rod(shape, -0.62, 1.38, 0.017, UMBER)
    shape.tube([((0, d, 0), r, r) for d, r in ((1.36, 0.022), (1.28, 0.062), (1.17, 0.050), (1.12, 0.018))], 8, WEAPON, RUST, 1.0, 0.7, axis="y")
    blade(shape, [(1.36, 0.016, 0.012, 0), (1.45, 0.042, 0.012, 0), (1.56, 0.026, 0.009, 0), (1.70, 0.002, 0.002, 0)], STEEL)


def staff(shape):
    """棍"""
    rod(shape, -0.72, 1.18, 0.022, OCHRE, 8)
    for d in (-0.70, 1.10):
        shape.tube([((0, d + x, 0), 0.027, 0.027) for x in (0, 0.07)], 8, WEAPON, DARK, 0.0, 0.7, axis="y")


def dagger(shape):
    """匕首"""
    rod(shape, -0.11, 0.04, 0.013, INK, 6)
    blade(shape, [(0.03, 0.036, 0.018, 0), (0.05, 0.036, 0.018, 0)], GOLD)
    blade(shape, [(0.05, 0.020, 0.008, 0), (0.24, 0.022, 0.007, 0), (0.40, 0.002, 0.002, 0)], STEEL)


def knife(shape):
    """飞刀: small enough for a sleeve."""
    rod(shape, -0.09, 0.02, 0.009, RUST, 5)
    blade(shape, [(0.02, 0.012, 0.007, 0), (0.10, 0.022, 0.006, 0), (0.24, 0.002, 0.002, 0)], STEEL, line=1.0)


def thorn(shape):
    """峨眉刺: a rod with a point at either end and a ring for the finger."""
    blade(shape, [(-0.24, 0.002, 0.002, 0), (-0.14, 0.013, 0.011, 0), (0.12, 0.013, 0.011, 0), (0.24, 0.016, 0.012, 0), (0.42, 0.002, 0.002, 0)], STEEL)
    shape.tube([((0, d, 0), r, r) for d, r in ((-0.03, 0.016), (0.0, 0.026), (0.03, 0.016))], 6, WEAPON, RUST, 1.0, 0.7, axis="y")


def hook(shape):
    """钩: a short iron shaft that bends back on itself, and a rope at its end."""
    rod(shape, -0.12, 0.10, 0.015, INK, 6)
    blade(shape, [(0.08, 0.045, 0.018, 0), (0.105, 0.045, 0.018, 0)], GOLD)
    rows = []
    for x, y, w in ((0, 0.10, 0.013), (0, 0.36, 0.013), (0.02, 0.45, 0.016), (0.075, 0.50, 0.019), (0.135, 0.46, 0.018), (0.155, 0.38, 0.012), (0.15, 0.31, 0.002)):
        out = 0.0 if y <= 0.36 and x == 0 else math.atan2(0.42 - y, x - 0.075)
        a, b = (1, 0) if x == 0 else (-math.cos(out), math.sin(out))
        rows.append([shape.add((x + a * w * u, y + b * w * u, 0.008 * v), WEAPON, STEEL, 0.0, 0.8) for u, v in ((1, 0), (0, 1), (-1, 0), (0, -1))])
    shape.loft(rows)
    shape.tube([((0.02 * i % 0.03, -0.12 - 0.05 * i, -0.03 * i), 0.007, 0.007) for i in range(5)], 5, WEAPON, OCHRE, 0.0, 0.5, axis="y")


def banner(shape):
    """旗: a pole with a long cloth on one side."""
    rod(shape, -0.62, 1.42, 0.018, UMBER)
    blade(shape, [(1.40, 0.016, 0.012, 0), (1.46, 0.034, 0.012, 0), (1.62, 0.002, 0.002, 0)], STEEL)
    rows = []
    for i in range(6):
        x = 0.012 + 0.088 * i
        z = 0.035 * math.sin(i * 1.25)
        low = 0.50 + (0.07 * i if i % 2 else 0.045 * i)
        rows.append([shape.add((x, y, z + d), WEAPON, tone, acc, 0.7) for y, d, tone, acc in
                     ((1.36, 0.004, RUST, 1.0), (1.29, 0.004, GOLD, 0.0), (1.25, 0.004, RUST, 1.0), (low, 0.004, RUST, 1.0), (low, -0.004, RUST, 1.0), (1.36, -0.004, RUST, 1.0))])
    shape.loft(rows)


def purse(shape):
    """A pouch of powder in the palm."""
    shape.tube([((0, d, 0), r, r * 0.9) for d, r in ((-0.03, 0.02), (0.0, 0.055), (0.06, 0.068), (0.12, 0.040), (0.145, 0.022), (0.17, 0.040))], 8, WEAPON, MAUVE, axis="y")
    shape.tube([((0, d, 0), r, r) for d, r in ((0.135, 0.028), (0.155, 0.028))], 8, WEAPON, GOLD, axis="y")


def stone(shape):
    """Whatever lay on the ground."""
    shape.tube([((0, 0, z), r, r * 0.8) for z, r in ((-0.09, 0.03), (-0.05, 0.08), (0.02, 0.10), (0.08, 0.06), (0.10, 0.02))], 7, {}, rgb("#8c8f8a"))


def needle(shape):
    """针, with a thread behind it."""
    blade(shape, [(-0.04, 0.004, 0.004, 0), (0.05, 0.007, 0.007, 0), (0.30, 0.001, 0.001, 0)], STEEL, line=1.0)
    shape.tube([((0, d, 0), 0.004, 0.004) for d in (-0.5, -0.04)], 4, WEAPON, RUST, 1.0, 0.5, axis="y")


def fan(shape):
    """铁扇, open: ribs, paper and an iron edge."""
    rod(shape, -0.02, 0.05, 0.016, INK, 6)
    rows = []
    for i in range(9):
        a = math.radians(-62 + i * 15.5)
        fold = 0.012 if i % 2 else -0.012
        x, y = math.sin(a), math.cos(a)
        rows.append([shape.add((x * r, 0.02 + y * r, z + fold * r * 2), WEAPON, tone, acc, 0.6) for r, tone, acc, z in
                     ((0.06, UMBER, 0.0, 0.004), (0.17, PAPER, 0.0, 0.004), (0.36, PAPER, 0.7, 0.004), (0.42, DARK, 0.0, 0.004),
                      (0.42, DARK, 0.0, -0.004), (0.06, UMBER, 0.0, -0.004))])
    shape.loft(rows)


def bow(shape):
    """弓, held upright: +Y points at the enemy like every weapon."""
    rows = []
    for i in range(11):
        t = i / 10 * 2 - 1
        z, y = t * 0.62, 0.10 - 0.26 * abs(t) ** 1.8
        r = 0.018 - 0.008 * abs(t)
        rows.append([shape.add((r * a, y + r * b, z), WEAPON, RUST if abs(t) < 0.2 else UMBER, 0.0, 0.8) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))])
    shape.loft(rows)
    shape.tube([((0, -0.16, z), 0.004, 0.004) for z in (-0.62, 0.62)], 4, WEAPON, PAPER, 0.0, 0.5)


def arrow(shape):
    rod(shape, -0.35, 0.36, 0.010, UMBER, 5)
    blade(shape, [(0.34, 0.010, 0.008, 0), (0.38, 0.026, 0.008, 0), (0.48, 0.002, 0.002, 0)], STEEL, line=1.0)
    for a, b in ((1, 0), (0, 1)):
        shape.loft([[shape.add((x * a, d, x * b), WEAPON, RUST, 0.0, 0.5) for x in (-w, w)] + [shape.add((x * a + 0.003 * b, d, x * b + 0.003 * a), WEAPON, RUST, 0.0, 0.5) for x in (w, -w)]
                    for d, w in ((-0.36, 0.035), (-0.20, 0.010))])


def helmet(shape, tone, plume):
    """An iron cap with a red tuft."""
    head, z = "DEF-head", 1.70
    shape.tube([((0, 0.03, z - 0.06), 0.118, 0.128), ((0, 0.02, z + 0.02), 0.112, 0.132)], 12, head, UMBER, cap=False)
    shape.tube([((0, 0.006, z + 0.03), 0.112, 0.138), ((0, 0.006, z + 0.055), 0.115, 0.140), ((0, 0.006, z + 0.11), 0.092, 0.110), ((0, 0.006, z + 0.165), 0.02, 0.02)], 12, head, tone)
    shape.tube([((0, 0.006 + d, z + h), r, r) for d, h, r in ((0, 0.16, 0.008), (0, 0.22, 0.035), (0.03, 0.29, 0.026), (0.07, 0.31, 0.006))], 7, head, plume)


def hood(shape, tone, scarf):
    """A cloth over the hair and another over the mouth: only the eyes are left."""
    head, z = "DEF-head", 1.70
    shape.tube([((0, 0.05, z - 0.13), 0.10, 0.085), ((0, 0.045, z - 0.02), 0.112, 0.095), ((0, 0.035, z + 0.06), 0.112, 0.100)], 12, head, tone)
    shape.tube([((0, 0.002, z + 0.048), 0.110, 0.132), ((0, 0.002, z + 0.095), 0.106, 0.124), ((0, 0.006, z + 0.142), 0.062, 0.074)], 12, head, tone)
    shape.tube([((0, 0.0, z - 0.13), 0.092, 0.105), ((0, -0.004, z - 0.075), 0.096, 0.118), ((0, 0.0, z - 0.015), 0.094, 0.116)], 12, head, scarf, cap=False)
    tail = lambda p: {"DEF-head": smooth(1.38, 1.60, p.z), "DEF-spine.003": 1 - smooth(1.38, 1.60, p.z)}
    shape.tube([((0.03 + d, 0.12 + d, z - h), a, 0.012) for d, h, a in ((0, 0.08, 0.03), (0.05, 0.28, 0.05), (0.08, 0.52, 0.045), (0.09, 0.58, 0.01))], 6, tail, scarf)


def armour(shape, tone, edge):
    """Overlapping plates on the chest and the shoulders."""
    for i in range(4):
        z = 1.44 - i * 0.075
        shape.tube([((0, 0.02, z), 0.176 - i * 0.004, 0.150), ((0, 0.02, z - 0.085), 0.184 - i * 0.004, 0.158)], 14, "DEF-spine.003" if i < 2 else "DEF-spine.002", tone if i % 2 else edge, cap=False)
    for side, sign in ((".R", -1), (".L", 1)):
        shape.tube([((sign * x, 0.066, 1.455), r, r * 1.1) for x, r in ((0.17, 0.075), (0.24, 0.105), (0.34, 0.110), (0.36, 0.10))], 9, "DEF-upper_arm" + side, tone, axis="x")


IRON = rgb("#8d9599")


def guards(shape):
    """铁护手 and 铁护腿: iron over both forearms, fists and shins. Worn like clothes, so it bends with the limbs; the game
    ties the sleeves under it."""
    for side, sign in ((".R", -1), (".L", 1)):
        arm = lambda path: [((sign * x, 0.066, 1.441), r, r * 1.05) for x, r in path]
        shape.tube(arm([(0.490, 0.070), (0.500, 0.092), (0.560, 0.094), (0.650, 0.084), (0.712, 0.080), (0.722, 0.062)]), 10, "DEF-forearm" + side, IRON, axis="x")
        for x, r, tone in ((0.512, 0.100, STEEL), (0.605, 0.096, RUST), (0.702, 0.088, STEEL)):  # rims, and a strap between them
            shape.tube(arm([(x - 0.012, r), (x + 0.012, r)]), 10, "DEF-forearm" + side, tone, 0.0, 0.7, axis="x")
        shape.tube(arm([(0.730, 0.050), (0.745, 0.066), (0.810, 0.076), (0.850, 0.070), (0.866, 0.046)]), 9, "DEF-hand" + side, IRON, axis="x")
        shape.tube(arm([(0.838, 0.079), (0.862, 0.075)]), 9, "DEF-hand" + side, STEEL, 0.0, 0.7, axis="x")  # over the knuckles
        leg = lambda path: [((sign * 0.089, 0.002 + (0.50 - z) * 0.075, z), r, r * 1.08) for z, r in path]
        shape.tube(leg([(0.500, 0.060), (0.490, 0.082), (0.400, 0.086), (0.260, 0.076), (0.140, 0.078), (0.128, 0.062)]), 10, "DEF-shin" + side, IRON)
        for z, r, tone in ((0.482, 0.090, STEEL), (0.310, 0.086, RUST), (0.146, 0.084, STEEL)):
            shape.tube(leg([(z - 0.012, r), (z + 0.012, r)]), 10, "DEF-shin" + side, tone, 0.0, 0.7)
        knee = [((sign * 0.089, y, 0.500), a, b) for y, a, b in ((-0.050, 0.060, 0.066), (-0.085, 0.052, 0.058), (-0.104, 0.018, 0.020))]
        shape.tube(knee, 8, "DEF-shin" + side, STEEL, axis="y")
