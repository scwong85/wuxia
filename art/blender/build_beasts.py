"""Builds assets/characters/beasts.glb: every animal with a skeleton, a mesh and clips of its own.

The bones carry the names of the human ones where they do the same work ("DEF-hand.R" is the right front paw, "weapon.R" lies in
the muzzle), so that whatever follows a hand or a weapon in the game follows a paw or the teeth. A clip is called
<animal>_<clip>; the game takes the animal's name off again, see scripts/view/beast.gd.

Places are (right, forward, up) in metres, from the animal's own point of view.

Usage: python art/blender/build_beasts.py
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import costume as c  # noqa: E402
import rig as r  # noqa: E402
from rig import at  # noqa: E402

OUT = HERE.parents[1] / "assets/characters/beasts.glb"
X = Vector((1, 0, 0))
SPAN = ("DEF-hips", "DEF-spine.001", "DEF-spine.003", "DEF-neck", "DEF-head")


def turn(axis, degrees):
    return Quaternion(axis, math.radians(degrees))


def spline(rows, t):
    """A smooth way through rows of numbers; t runs from 0 to len(rows) - 1."""
    t = min(max(t, 0.0), len(rows) - 1.0)
    i = min(int(t), len(rows) - 2)
    t -= i
    p1, p2 = rows[i], rows[i + 1]
    p0 = rows[i - 1] if i > 0 else [2 * a - b for a, b in zip(p1, p2)]
    p3 = rows[i + 2] if i + 2 < len(rows) else [2 * b - a for a, b in zip(p1, p2)]
    return [0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3) for a, b, d, e in zip(p0, p1, p2, p3)]


class Tube:
    """A body part along a line. Rows are (right, forward, up, half width, height above, height below).

    `at` gives any point of its skin, so that stripes, spots and eyes lie on it. Angle 0 is the back, 90 the right side, 180 the belly."""

    def __init__(self, rows, bones, soft=0.5, upward=(0, 0, 1), upright=False):
        self.rows, self.bones, self.soft, self.upward = rows, bones, soft, at(*upward)
        self.upright = upright  # a line in the middle plane that may also rise straight up or turn back

    def frame(self, t):
        row = spline(self.rows, t)
        a, b = spline(self.rows, t - 0.25), spline(self.rows, t + 0.25)
        way = (at(*b[:3]) - at(*a[:3])).normalized()
        side = at(1, 0, 0) if self.upright else way.cross(self.upward).normalized()
        return row, way, side, side.cross(way)

    def at(self, t, angle, out=0.0):
        row, way, side, over = self.frame(t)
        s, k = math.sin(math.radians(angle)), math.cos(math.radians(angle))
        return at(*row[:3]) + side * s * (row[3] + out) + over * k * ((row[4] if k > 0 else row[5]) + out)

    def weights(self, t):
        """bones: [(row where it begins, name)]. Neighbours share the skin around each joint."""
        found = {}
        for i, (start, name) in enumerate(self.bones):
            come = 1.0 if i == 0 else c.smooth(start - self.soft, start + self.soft, t)
            go = 0.0 if i == len(self.bones) - 1 else c.smooth(self.bones[i + 1][0] - self.soft, self.bones[i + 1][0] + self.soft, t)
            if come - go > 0.01:
                found[name] = come - go
        return found

    def build(self, shape, sides, steps, paint, line=1.0, cap=True):
        """`paint(t, angle)` gives the pigment, or (pigment, line)."""
        rings = []
        for i in range(steps):
            t = i / (steps - 1) * (len(self.rows) - 1)
            ring = []
            for j in range(sides):
                angle = 360.0 * j / sides
                tone = paint(t, angle if angle <= 180 else angle - 360) if callable(paint) else paint
                ring.append(shape.add(self.at(t, angle), self.weights(t), tone, 0.0, line))
            rings.append(ring)
        shape.loft(rings, cap=cap)

    def mark(self, shape, path, tone, out=0.010):
        """A brush stroke on the skin. path: [(t, angle, half its width in degrees or, if `along`, in t)]."""
        fine = []
        for a, b in zip(path, path[1:]):  # short steps, or the flat stroke would dive under the round skin
            count = max(1, math.ceil(max(abs(b[1] - a[1]) / 32, abs(b[0] - a[0]) / 0.9)))
            fine += [tuple(x + (y - x) * i / count for x, y in zip(a, b)) for i in range(count)]
        path = [*fine, path[-1]]
        rows = []
        for i, (t, angle, wide) in enumerate(path):
            a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
            here, there = self.at(b[0], b[1]) - self.at(a[0], a[1]), None
            out_way = (self.at(t, angle, 0.1) - self.at(t, angle)).normalized()
            there = here.cross(out_way).normalized() * wide
            middle = self.at(t, angle, out)
            rows.append([shape.add(middle + there * k, self.weights(t), tone, 0.0, 0.0) for k in (1, -1)])
        for (a, b), (d, e) in zip(rows, rows[1:]):
            face = (a, b, e, d)
            p = [shape.points[k] for k in face]
            t, angle, _ = path[0]
            normal = (p[2] - p[0]).cross(p[3] - p[1])
            outward = self.at(t, angle, 0.1) - self.at(t, angle)
            shape.open.append(face if normal.dot(outward) > 0 else tuple(reversed(face)))

    def spot(self, shape, t, angle, size, tone, out=0.006, sides=6, wide=1.0):
        """A round patch on the skin."""
        middle = self.at(t, angle)
        out_way = (self.at(t, angle, 0.1) - middle).normalized()
        along = (self.at(t + 0.1, angle) - middle).normalized()
        over = out_way.cross(along).normalized()
        along = over.cross(out_way)
        ring = [shape.add(middle + out_way * out + (along * math.cos(math.tau * i / sides) * wide + over * math.sin(math.tau * i / sides)) * size, self.weights(t), tone, 0.0, 0.0) for i in range(sides)]
        shape.open.append(tuple(ring))  # turns from `along` to `over`, whose cross product looks outwards


def cone(shape, start, end, radius, bone, tone, line=0.7, sides=5, flat=1.0, bend=None):
    """A claw, a tooth, an ear or a tuft."""
    start, end = at(*start), at(*end)
    way = (end - start).normalized()
    side = way.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 0.05 else Vector((1, 0, 0))
    over = side.cross(way)
    middle = (start + end) * 0.5 + (at(*bend) if bend else Vector())
    if sides < 4:
        rings = [[shape.add(p + (side * math.cos(math.tau * i / 3) + over * math.sin(math.tau * i / 3)) * k, bone, tone, 0.0, line) for i in range(3)] for p, k in ((start, radius), (end, 0.002))]
        shape.loft(rings)
        return
    rings = [[shape.add(p + (side * math.cos(math.tau * i / sides) + over * math.sin(math.tau * i / sides) * flat) * k, bone, tone, 0.0, line) for i in range(sides)]
             for p, k in ((start, radius), (middle, radius * 0.72), (end, 0.002))]
    shape.loft(rings)


def ball(shape, middle, size, bone, tone, line=0.8, sides=6, rings=4):
    made = []
    for i in range(1, rings):
        a = math.pi * i / rings
        made.append([shape.add(at(middle[0] + size[0] * math.sin(a) * math.cos(math.tau * j / sides), middle[1] + size[1] * math.sin(a) * math.sin(math.tau * j / sides), middle[2] + size[2] * math.cos(a)),
                               bone, tone, 0.0, line) for j in range(sides)])
    shape.loft(made)


# --- Skeletons

def skeleton(name, bones):
    """bones: [(name, head, tail, parent)]."""
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, head, tail, parent in bones:
        new = data.edit_bones.new(bone)
        new.head, new.tail = at(*head), at(*tail)
        new.align_roll(Vector((0, 0, 1)) if abs((new.tail - new.head).normalized().z) < 0.8 else Vector((0, -1, 0)))
        if parent:
            new.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    return rig


class Pose(r.Pose):
    """Poses for four legs."""

    def __init__(self, rig):
        r.reset(rig)
        super().__init__(rig, {b.name: b.matrix_basis.copy() for b in rig.pose.bones})
        self.facing = Quaternion()

    def swing(self, name, yaw=0.0, up=0.0, roll=0.0):
        """Degrees: yaw to the animal's left, up lifts what lies ahead, roll drops the right side."""
        way = turn((0, 0, 1), yaw) @ turn((1, 0, 0), -up) @ turn((0, 1, 0), -roll)
        self.rotate(name, self.facing @ way @ self.facing.inverted())

    def limb(self, names, foot, bend, pitch=0.0, yaw=0.0):
        """Puts the sole of a leg at a point. names: (upper, lower, foot). `pitch` lifts its heel."""
        bones = self.rig.data.bones
        upper, lower, last = (bones[n] for n in names)
        turned = turn((0, 0, 1), yaw) @ turn((1, 0, 0), pitch)
        ankle = foot - turned @ (last.tail_local - last.head_local)
        a, b = (lower.head_local - upper.head_local).length, (last.head_local - lower.head_local).length
        top = self.head(names[0])
        way = ankle - top
        length = max(min(way.length, (a + b) * 0.997), abs(a - b) * 1.05)
        way.normalize()
        along = (a * a - b * b + length * length) / (2 * length)
        aside = (bend - way * bend.dot(way)).normalized()
        joint = top + way * along + aside * math.sqrt(max(a * a - along * along, 0))
        self.aim(names[0], joint - top)
        self.aim(names[1], top + way * length - self.head(names[1]))
        self.point(names[2], turned)

    def point(self, name, turned):
        from mathutils import Matrix
        bone = self.rig.pose.bones[name]
        rest = self.rig.data.bones[name].matrix_local.to_quaternion()
        bone.matrix = Matrix.LocRotScale(bone.matrix.translation, turned @ rest, None)
        self.update()


FRONT = {s: ("DEF-upper_arm" + s, "DEF-forearm" + s, "DEF-hand" + s) for s in (".R", ".L")}
HIND = {s: ("DEF-thigh" + s, "DEF-shin" + s, "DEF-foot" + s) for s in (".R", ".L")}


class Quadruped:
    """An animal on four legs, from its measures."""

    def __init__(self, name, trunk, joints, front, hind, tail):
        """trunk: rows of a Tube from the rump to the nose. joints: the rows at which spine, chest, neck and head begin.
        front, hind: the four points of a leg on the right side. tail: four points."""
        self.name = name
        self.front, self.hind = front, hind
        place = lambda t: tuple(spline(trunk, t)[:3])
        spots = [place(joints[0])] + [place(j) for j in joints[1:]]
        self.nose = place(len(trunk) - 1)
        bones = [("root", (0, 0, 0), (0, 0.2, 0), None)]
        for i, bone in enumerate(SPAN):
            bones.append((bone, spots[i], spots[i + 1] if i + 1 < len(spots) else self.nose, SPAN[i - 1] if i else "root"))
        head = Vector(spots[4])
        jaw = head.lerp(Vector(self.nose), 0.35) - Vector((0, 0, 0.05))
        bones.append(("jaw", tuple(jaw), (0, self.nose[1] - 0.02, self.nose[2] - 0.06), "DEF-head"))
        bones.append((r.WEAPON, (0, self.nose[1] - 0.06, self.nose[2] - 0.03), (0, self.nose[1] + 0.2, self.nose[2] - 0.03), "DEF-head"))
        for i in range(3):
            bones.append((f"tail{i + 1}", tail[i], tail[i + 1], f"tail{i}" if i else "DEF-hips"))
        for s, sign in ((".R", 1), (".L", -1)):
            for names, leg, parent in ((FRONT[s], front, "DEF-spine.003"), (HIND[s], hind, "DEF-hips")):
                points = [(sign * p[0], p[1], p[2]) for p in leg]
                for i, bone in enumerate(names):
                    bones.append((bone, points[i], points[i + 1], names[i - 1] if i else parent))
        self.rig = skeleton(name.capitalize() + "Rig", bones)
        self.trunk = Tube(trunk, [(0 if i == 0 else joints[i], bone) for i, bone in enumerate(SPAN)], 0.7)
        self.tail_points = tail
        self.tall = spots[0][2]
        self.clips = []

    def leg(self, front, side, radii):
        """A Tube down a leg. radii: at the top, half way, the middle joint, half way, the lower joint and the foot, as (across, along)."""
        sign = 1 if side == ".R" else -1
        p = [Vector((sign * q[0], q[1], q[2])) for q in (self.front if front else self.hind)]
        spots = [p[0], p[0].lerp(p[1], 0.5), p[1], p[1].lerp(p[2], 0.5), p[2], p[3] + Vector((0, -0.02, 0.05))]
        names = (FRONT if front else HIND)[side]
        rows = [(*s, a, b, b) for s, (a, b) in zip(spots, radii)]
        return Tube(rows, [(0, names[0]), (2, names[1]), (4, names[2])], 0.45, (0, 1, 0))

    def pose(self, down=0.0, ahead=0.0, aside=0.0, up=0.0, yaw=0.0, roll=0.0, bend=0.0, arch=0.0, neck=(0, 0), head=(0, 0, 0), jaw=0.0, tail=(0, 0),
             fr=(0, 0, 0), fl=(0, 0, 0), hr=(0, 0, 0), hl=(0, 0, 0), air=0.0, loose=None, pivot=0.0):
        """Metres and degrees. up lifts the front of the body, turning about its hind end (pivot 0) or its middle (0.5) or front (1).
        bend curves the spine to the left, arch lifts its front half. neck: (yaw, up), head: (yaw, up, roll), tail: (yaw, up).
        Paws: how far from where they stand (right, forward, up, heel lifted, yaw); as ("s", ...) counted from the shoulder.
        loose: the legs hang from the body instead, bent by these four angles (upper front, lower front, upper hind, lower hind)."""
        pose = Pose(self.rig)
        bone = self.rig.pose.bones["DEF-hips"]
        turned = turn((0, 0, 1), yaw) @ turn((1, 0, 0), -up) @ turn((0, 1, 0), -roll)
        rest = bone.matrix.translation.copy()
        front = self.rig.data.bones["DEF-spine.003"].head_local
        about = rest.lerp(front, pivot)
        pose.facing = turn((0, 0, 1), yaw)
        pose.rotate("DEF-hips", turned)
        shift = about + turned @ (rest - about) + at(aside, ahead, air - down)
        matrix = bone.matrix.copy()
        matrix.translation = shift
        bone.matrix = matrix
        pose.update()
        for name, share in (("DEF-spine.001", 0.5), ("DEF-spine.003", 0.5)):
            pose.swing(name, bend * share, arch * share)
        pose.swing("DEF-neck", neck[0], neck[1])
        pose.swing("DEF-head", head[0], head[1], head[2] if len(head) > 2 else 0)
        pose.swing("jaw", 0, -jaw)
        for i in range(3):
            pose.swing(f"tail{i + 1}", tail[0] * (0.6 + 0.4 * i), -tail[1] * (1.0 if i == 0 else 0.6))
        if loose is not None:
            for names, a, b in ((FRONT, 0, 1), (HIND, 2, 3)):
                for s in (".R", ".L"):
                    axis = turned @ X
                    k = 1.0 if s == ".R" else 0.75
                    pose.rotate(names[s][0], Quaternion(axis, math.radians(-loose[a] * k)))
                    pose.rotate(names[s][1], Quaternion(axis, math.radians(-loose[b] * k)))
            return pose.done()
        for names, sides, bent in ((FRONT, {".R": fr, ".L": fl}, at(0, -1, 0.1)), (HIND, {".R": hr, ".L": hl}, at(0, 1, 0.15))):
            for s, move in sides.items():
                if move[0] == "s":
                    top = pose.head(names[s][0])
                    foot, rest_of = top + at(*move[1:4]), move[4:]
                else:
                    foot, rest_of = self.rig.data.bones[names[s][2]].tail_local + at(*move[:3]) + at(0, 0, air), move[3:]
                pose.limb(names[s], foot, bent, rest_of[0] if rest_of else 0.0, rest_of[1] if len(rest_of) > 1 else 0.0)
        return pose.done()

    def clip(self, name, keys):
        """keys: [(milliseconds, how, measures of the pose)]."""
        made, before = [], {}
        for ms, ease, how in keys:
            made.append((ms, self.pose(**how), ease))
        action = r.write_action(self.rig, f"{self.name}_{name}", made)
        self.clips.append(action)

    def finish(self, shape, ink):
        obj = shape.build(self.name.capitalize())
        obj.data.materials.append(ink)
        obj.parent = self.rig
        obj.modifiers.new("Rig", "ARMATURE").object = self.rig
        bpy.ops.object.vertex_group_limit_total(limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
        obj.data.calc_loop_triangles()
        print(f"{obj.name}: {len(obj.data.loop_triangles)} triangles, {len(self.rig.data.bones)} bones, {len(self.clips)} clips")
        # Every clip on a track of its own, so that the exporter knows whose it is.
        self.rig.animation_data_create().action = None
        for action in self.clips:
            track = self.rig.animation_data.nla_tracks.new()
            track.name = action.name
            strip = track.strips.new(action.name, 0, action)
            strip.action_slot = action.slots[0]
            track.mute = True


def flip(how):
    """The same pose for the other side."""
    out = dict(how)
    for a, b in (("fr", "fl"), ("hr", "hl")):
        out[a], out[b] = how.get(b, (0, 0, 0)), how.get(a, (0, 0, 0))
        for k in (a, b):
            out[k] = ("s", -out[k][1], *out[k][2:]) if out[k][0] == "s" else (-out[k][0], *out[k][1:])
    for key in ("yaw", "roll", "bend", "aside"):
        if key in how:
            out[key] = -how[key]
    for key in ("neck", "tail"):
        if key in how:
            out[key] = (-how[key][0], how[key][1])
    if "head" in how:
        out["head"] = (-how["head"][0], how["head"][1], -(how["head"][2] if len(how["head"]) > 2 else 0))
    return out


def flipped(keys):
    return [(ms, ease, flip(how)) for ms, ease, how in keys]


def gait(offsets, stride, lift, bob=0.02, sway=4, count=10, ms=400, **more):
    """A running loop. offsets: when each paw (fr, fl, hr, hl) comes down, as a share of the round."""
    keys = []
    for i in range(count + 1):
        t = i / count
        how = {**more}
        for paw, start in zip(("fr", "fl", "hr", "hl"), offsets):
            p = (t - start) % 1.0
            if p < 0.5:
                how[paw] = (0, stride * (1 - 4 * p), 0, 30 * max(p - 0.38, 0) / 0.12)
            else:
                k = (p - 0.5) * 2
                how[paw] = (0, stride * (-math.cos(math.pi * k)), lift * math.sin(math.pi * k), 45 * math.sin(math.pi * min(k * 1.3, 1)))
        gallop = abs(offsets[0] - offsets[1]) < 0.3
        wave = math.sin(math.tau * (t + 0.12))
        how["down"] = more.get("down", 0) + bob * math.cos(math.tau * t * (1 if gallop else 2))
        if gallop:
            how["up"] = more.get("up", 0) + 5 * wave
            how["arch"] = 9 * wave
            how["pivot"] = 0.5
        else:
            how["bend"] = sway * wave
            how["roll"] = sway * 0.4 * wave
        how["neck"] = (-how.get("bend", 0) * 0.5, more.get("neck", (0, 0))[1] - how.get("up", 0) * 0.6)
        how["tail"] = (10 * math.sin(math.tau * t), more.get("tail", (0, 0))[1])
        keys.append((ms * t, "SNAP", how))
    return keys


def common(beast, tail=0, breath=0.012, low=0.10, wide=0.10):
    """What every animal on four legs does alike: standing, being hit, leaping, falling."""
    one = lambda **a: {"tail": (0, tail), **a}
    beast.clip("idle", [(0, "EASE", one(tail=(-14, tail))), (550, "EASE", one(down=breath, neck=(3, -3), head=(4, 1), tail=(4, tail + 6))),
                        (1100, "EASE", one(tail=(14, tail))), (1650, "EASE", one(down=breath, neck=(-3, -4), head=(-4, 2), tail=(-4, tail - 4))), (2200, "EASE", one(tail=(-14, tail)))])
    knocked = one(down=0.05, ahead=-0.06, up=5, roll=6, neck=(16, 14), head=(10, 8, 12), jaw=22)
    beast.clip("hit", [(0, "SNAP", one()), (40, "EASE", knocked), (130, "EASE", knocked), (300, "EASE", one())])
    reel = one(down=low, ahead=-0.16, up=9, yaw=14, roll=10, bend=12, neck=(20, 22), head=(14, 16, 18), jaw=34, fr=(0.06, -0.06, 0.10, 20), hl=(-0.08, -0.10, 0))
    beast.clip("stagger", [(0, "SNAP", one()), (55, "EASE", reel), (300, "EASE", reel), (620, "EASE", one())])
    sunk = lambda k: one(down=low * 0.9, up=-15 + k, roll=6 * k * 0.4, neck=(8 * k, -24), head=(6 * k, -14 + 2 * k, 6 * k), jaw=16 + 3 * k, tail=(0, -18),
                         fr=(0.12, 0.20, 0, 0), fl=(-0.12, 0.10, 0, 0), hr=(0.06, 0.02, 0), hl=(-0.06, -0.06, 0))
    beast.clip("broken", [(0, "SNAP", one()), (90, "EASE", reel), (340, "EASE", sunk(1)), (1100, "EASE", sunk(-1)), (1900, "EASE", sunk(1)), (2700, "EASE", sunk(-1))])
    side = beast.tall - wide
    fold = (-8, 30, 12, -34)
    beast.clip("death", [(0, "SNAP", one()), (120, "EASE", reel), (420, "SNAP", one(down=side * 0.55, roll=48, neck=(0, -8), head=(0, -6, 10), jaw=16, loose=(6, 10, 0, -10))),
                         (640, "EASE", one(down=side, roll=88, neck=(0, -10), head=(0, -6, 0), jaw=12, tail=(0, 0), loose=fold)),
                         (1000, "EASE", one(down=side, roll=86, neck=(0, -14), head=(0, -8, 0), jaw=8, tail=(0, 0), loose=fold)), (1400, "EASE", one(down=side, roll=86, neck=(0, -14), head=(0, -8, 0), jaw=8, tail=(0, 0), loose=fold))])
    crouch = one(down=low * 1.3, up=-3, neck=(0, -6), tail=(0, -12))
    rise = one(up=20, pivot=0.4, arch=6, fr=("s", 0.05, 0.42, -0.30, 20), fl=("s", -0.05, 0.36, -0.34, 20), hr=(0, -0.30, 0.02, 50), hl=(0, -0.34, 0.02, 50))
    glide = one(up=-4, pivot=0.4, fr=("s", 0.05, 0.40, -0.44, 10), fl=("s", -0.05, 0.34, -0.48, 10), hr=(0, -0.24, 0.24, 60), hl=(0, -0.30, 0.20, 60))
    beast.clip("leap", [(0, "EASE", crouch), (110, "EASE", rise), (520, "EASE", glide), (900, "EASE", glide)])
    beast.clip("land", [(0, "SNAP", glide), (60, "EASE", crouch), (150, "EASE", crouch), (330, "EASE", one())])


# --- Cats: the tiger and the leopard share their forms, each in its own time

def cat_clips(beast, k=1.0, tail=0, quick=1.0, only=("run", "claw", "claw_left", "bite", "pounce", "roar")):
    """k is the size against the tiger; `quick` below 1 shortens every wind-up."""
    ready = dict(tail=(0, tail))
    keep = lambda name, keys: beast.clip(name, keys) if name in only else None
    ms = lambda t, start=0: t if t <= start else start + (t - start) * quick
    keep("run", gait((0.0, 0.14, 0.52, 0.66), 0.36 * k, 0.16 * k, 0.03, ms=400, tail=(0, tail + 6), down=0.05 * k, neck=(0, -8)))
    cocked = dict(down=0.07 * k, ahead=-0.05, up=6, yaw=-12, roll=-6, neck=(8, 4), head=(6, -2, 0), jaw=14, tail=(18, tail + 10), fr=("s", 0.24 * k, 0.38 * k, 0.04 * k, -50), fl=(-0.05, 0.04, 0))
    tight = {**cocked, "down": 0.09 * k, "yaw": -16, "fr": ("s", 0.34 * k, 0.32 * k, 0.24 * k, -65), "jaw": 22}
    middle = dict(down=0.08 * k, ahead=0.12, up=3, yaw=4, neck=(-4, -4), jaw=30, tail=(0, tail), fr=("s", 0.05 * k, 0.55 * k, -0.18 * k, -30), fl=(-0.05, 0.10, 0), hr=(0, 0.05, 0), hl=(0, -0.1, 0, 20))
    through = dict(down=0.11 * k, ahead=0.16, up=-4, yaw=20, roll=8, neck=(-14, -6), jaw=24, tail=(-20, tail), fr=("s", -0.26 * k, 0.36 * k, -0.52 * k, 10), fl=(-0.05, 0.12, 0), hr=(0, 0.05, 0), hl=(0, -0.1, 0, 20))
    claw = [(0, "EASE", ready), (170, "EASE", cocked), (520, "SNAP", tight), (575, "SNAP", middle), (640, "EASE", through), (780, "EASE", through), (1060, "EASE", ready)]
    claw = [(ms(t, 100), e, h) for t, e, h in claw]
    keep("claw", claw)
    keep("claw_left", flipped(claw))
    drawn = dict(down=0.10 * k, ahead=-0.14, up=-2, neck=(0, 12), head=(0, -14, 0), jaw=8, tail=(16, tail + 12), hr=(0, 0.04, 0), hl=(0, 0.02, 0))
    snap = dict(down=0.06 * k, ahead=0.24, up=2, neck=(0, -14), head=(0, 10, 0), jaw=46, tail=(-10, tail), fr=(0, 0.16, 0), fl=(0, 0.06, 0), hr=(0, 0, 0, 24), hl=(0, 0, 0, 20))
    shut = {**snap, "jaw": 4, "head": (10, -4, 14), "ahead": 0.26}
    keep("bite", [(ms(t, 100), e, h) for t, e, h in ((0, "EASE", ready), (180, "EASE", drawn), (470, "SNAP", {**drawn, "ahead": -0.18, "jaw": 26}), (540, "SNAP", snap), (590, "EASE", shut), (740, "EASE", shut), (980, "EASE", ready))])
    low = dict(down=0.24 * k, ahead=-0.12, up=-4, neck=(0, 6), head=(0, 4, 0), tail=(24, tail + 14), fr=(0.03, 0.14, 0), fl=(-0.03, 0.06, 0), hr=(0, 0.14, 0), hl=(0, 0.08, 0), jaw=6)
    set_ = lambda s: {**low, "ahead": -0.18, "down": 0.26 * k, "tail": (24 * s, tail + 14), "aside": 0.015 * s, "jaw": 14}
    burst = dict(up=24, pivot=0.4, air=0.42 * k, arch=8, neck=(0, -10), jaw=34, tail=(0, tail - 10), fr=("s", 0.16 * k, 0.62 * k, 0.10 * k, -40), fl=("s", -0.16 * k, 0.60 * k, 0.06 * k, -40),
                 hr=(0, -0.42 * k, -0.30 * k, 60), hl=(0, -0.46 * k, -0.32 * k, 60))
    fall_on = dict(up=-10, pivot=0.4, air=0.24 * k, arch=-10, neck=(0, -8), jaw=44, tail=(0, tail + 20), fr=("s", 0.12 * k, 0.52 * k, -0.42 * k, -10), fl=("s", -0.12 * k, 0.50 * k, -0.46 * k, -10),
                   hr=(0, 0.02, 0.10 * k, 50), hl=(0, -0.04, 0.08 * k, 50))
    down_ = dict(down=0.16 * k, ahead=0.08, up=-8, arch=-6, neck=(0, -6), jaw=26, tail=(0, tail + 10), fr=(0.04, 0.20, 0), fl=(-0.04, 0.14, 0), hr=(0, 0.16, 0), hl=(0, 0.10, 0))
    keep("pounce", [(ms(t, 200), e, h) for t, e, h in ((0, "EASE", ready), (300, "EASE", low), (480, "EASE", set_(-1)), (620, "EASE", set_(1)), (760, "EASE", set_(-1)), (900, "SNAP", set_(1)), (980, "SNAP", burst),
                                                             (1110, "SNAP", fall_on), (1190, "EASE", down_), (1400, "EASE", down_), (1700, "EASE", ready))])
    breath = dict(down=0.05 * k, ahead=-0.10, up=4, neck=(0, 20), head=(0, -18, 0), jaw=6, tail=(10, tail + 6))
    voice = lambda s: dict(down=0.08 * k, ahead=0.05, up=-3, neck=(3 * s, 2), head=(4 * s, 12, 3 * s), jaw=48, tail=(12 * s, tail + 24), fr=(0.06, 0.10, 0), fl=(-0.06, 0.06, 0))
    keep("roar", [(ms(t, 100), e, h) for t, e, h in ((0, "EASE", ready), (300, "EASE", breath), (760, "SNAP", {**breath, "neck": (0, 26)}), (860, "EASE", voice(1)), (960, "EASE", voice(-1)), (1060, "EASE", voice(1)), (1160, "EASE", voice(-1)),
                                                           (1300, "EASE", voice(1)), (1600, "EASE", ready))])


def paws(shape, beast, size, tone, claws, claw=0.05):
    """Broad feet with toes and claws."""
    for front, names, leg in ((True, FRONT, beast.front), (False, HIND, beast.hind)):
        for s, sign in ((".R", 1), (".L", -1)):
            x, f, u = sign * leg[3][0], leg[3][1], leg[3][2]
            w = size * (1.0 if front else 0.86)
            Tube([(x, f - w * 0.95, 0.045, w * 0.35, 0.03, 0.03), (x, f - w * 0.45, 0.05, w * 0.72, 0.055, 0.045), (x, f + w * 0.3, 0.045, w * 0.88, 0.05, 0.04), (x, f + w * 0.85, 0.035, w * 0.72, 0.032, 0.03), (x, f + w * 1.1, 0.03, w * 0.35, 0.012, 0.02)],
                 [(0, names[s][2])]).build(shape, 8, 5, tone)
            for i in (-1, 0, 1):
                cone(shape, (x + i * w * 0.5, f + w * 0.92, 0.035), (x + i * w * 0.56, f + w * 1.12 + claw, 0.008), 0.015, names[s][2], claws, 0.5, 3)


def tiger(ink):
    fur, belly, black = c.rgb("#cf9857"), c.rgb("#efe6d2"), c.rgb("#2f2b30")
    trunk = [(0, -0.84, 0.80, 0.04, 0.05, 0.05), (0, -0.78, 0.81, 0.15, 0.13, 0.15), (0, -0.60, 0.83, 0.205, 0.17, 0.21), (0, -0.33, 0.81, 0.19, 0.17, 0.20), (0, -0.05, 0.79, 0.20, 0.18, 0.225),
             (0, 0.22, 0.81, 0.215, 0.20, 0.25), (0, 0.44, 0.86, 0.20, 0.205, 0.25), (0, 0.61, 0.93, 0.185, 0.175, 0.21), (0, 0.76, 0.99, 0.198, 0.165, 0.185), (0, 0.88, 1.02, 0.212, 0.160, 0.175),
             (0, 0.98, 1.025, 0.200, 0.160, 0.155), (0, 1.07, 1.01, 0.165, 0.138, 0.130), (0, 1.135, 0.98, 0.124, 0.088, 0.100), (0, 1.19, 0.962, 0.110, 0.070, 0.088), (0, 1.235, 0.952, 0.086, 0.056, 0.068), (0, 1.255, 0.948, 0.034, 0.026, 0.030)]
    front = [(0.15, 0.40, 0.80), (0.165, 0.30, 0.47), (0.16, 0.38, 0.15), (0.16, 0.42, 0.0)]
    hind = [(0.13, -0.62, 0.82), (0.16, -0.44, 0.47), (0.15, -0.76, 0.25), (0.15, -0.68, 0.0)]
    tail = [(0, -0.80, 0.86), (0, -1.10, 0.72), (0, -1.36, 0.52), (0, -1.64, 0.58)]
    beast = Quadruped("tiger", trunk, (1.6, 3.6, 5.4, 7.4, 9.0), front, hind, tail)
    s = c.Shape()
    cat_shape(s, beast, fur, belly, black, stripes=True)
    cat_clips(beast)
    common(beast, low=0.12, wide=0.19)
    beast.finish(s, ink)


def cat_shape(s, beast, fur, belly, black, stripes, k=1.0):
    t = beast.trunk
    white = c.rgb("#f4eee0")

    def coat(u, angle):
        low = abs(angle)
        if u > 9.6 and low > 105:  # chin and cheeks
            return white
        if u > 11.6:
            return white if low > 62 else fur
        return belly if low > 148 else tuple(a * 0.5 + b * 0.5 for a, b in zip(fur, belly)) if low > 122 else fur
    t.build(s, 12, 25, coat)
    shoulder = [(0.060, 0.11), (0.108, 0.170), (0.086, 0.105), (0.074, 0.082), (0.060, 0.064), (0.066, 0.070)]
    haunch = [(0.065, 0.13), (0.112, 0.200), (0.092, 0.125), (0.062, 0.076), (0.050, 0.056), (0.058, 0.064)]
    legs = {}
    for side in (".R", ".L"):
        for is_front, radii in ((True, shoulder), (False, haunch)):
            leg = beast.leg(is_front, side, [(a * k, b * k) for a, b in radii])
            leg.build(s, 8, 7, lambda u, a: belly if u > 4.4 else fur)
            legs[(is_front, side)] = leg
    paws(s, beast, 0.096 * k, belly, c.rgb("#d8cfbd"))
    p = beast.tail_points
    tail = Tube([(*p[0], 0.050 * k, 0.050 * k, 0.050 * k), (*p[1], 0.044 * k, 0.044 * k, 0.044 * k), (*p[2], 0.042 * k, 0.042 * k, 0.042 * k), (*p[3], 0.032 * k, 0.032 * k, 0.032 * k)], [(0, "tail1"), (1, "tail2"), (2, "tail3")], 0.4)
    tail.build(s, 6, 9, lambda u, a: black if u > 2.55 else fur)
    for u in (0.7, 1.25, 1.8, 2.3):
        for sign in (-1, 1):
            tail.mark(s, [(u, sign * a, w * k) for a, w in ((0, 0.030), (62, 0.026), (120, 0.010))], black, 0.006)
    cat_face(s, beast, fur, white, black, k)
    if stripes:
        for i, u in enumerate((1.3, 2.0, 2.75, 3.5, 4.2, 4.9, 5.6, 6.3, 7.1)):
            for sign in (-1, 1):
                far = (118, 96, 124, 100, 116, 92, 120, 98, 108, 100)[i] + 6 * sign
                lean = 0.16 if i % 2 else -0.10
                t.mark(s, [(u + lean * a / 60, sign * a, w * k) for a, w in ((2, 0.020), (far * 0.35, 0.036), (far * 0.7, 0.026), (far, 0.003))], black)
        for (is_front, side), leg in legs.items():
            sign = 1 if side == ".R" else -1
            for u, w in (((1.0, 0.026), (1.7, 0.024), (2.6, 0.018), (3.3, 0.014)) if is_front else ((0.75, 0.030), (1.25, 0.028), (1.8, 0.024), (2.7, 0.015))):
                leg.mark(s, [(u + 0.12 * b, sign * a, w * j) for b, (a, j) in enumerate(((20, 0.2), (65, 1.0), (110, 0.9), (165, 0.1)))], black)
    return legs


def cat_face(s, beast, fur, white, black, k, brow=((9.55, 26, 0.012), (9.95, 22, 0.011), (10.35, 16, 0.010))):
    t = beast.trunk
    eye = c.rgb("#e8b93a")
    for sign in (-1, 1):
        # A dark rim, the bright iris in it, and a round pupil.
        t.spot(s, 11.05, sign * 43, 0.027 * k, black, 0.006, 8, 1.5)
        t.spot(s, 11.07, sign * 43, 0.017 * k, eye, 0.009, 8, 1.3)
        t.spot(s, 11.10, sign * 41, 0.0085 * k, c.rgb("#1d1a1e"), 0.012, 6)
        t.mark(s, [(11.75, sign * 24, 0.003), (11.38, sign * 33, 0.010 * k), (10.95, sign * 47, 0.012 * k), (10.6, sign * 62, 0.003)], black, 0.014)  # the lid
        t.mark(s, [(10.45, sign * 24, 0.004), (10.75, sign * 30, 0.013 * k), (11.0, sign * 28, 0.004)], white, 0.006)  # light above the eye
        base = t.at(9.7, sign * 48)
        ear = (-base.x, -base.y, base.z)
        tip = (ear[0] + sign * 0.045 * k, ear[1] - 0.01, ear[2] + 0.075 * k)
        cone(s, (ear[0], ear[1], ear[2] - 0.03), tip, 0.066 * k, "DEF-head", fur, 1.0, 7, 0.45, (0, 0, 0.034 * k))
        cone(s, (ear[0], ear[1] + 0.022, ear[2] - 0.01), (tip[0], tip[1] + 0.016, tip[2] - 0.028 * k), 0.042 * k, "DEF-head", c.rgb("#efd9c4"), 0.0, 5, 0.4, (0, 0, 0.022 * k))
        for u, a, w in ((9.4, 66, 0.013), (9.75, 84, 0.012), (10.2, 100, 0.010)):
            t.mark(s, [(u, sign * (a - 18), 0.002), (u - 0.1, sign * a, w * k), (u - 0.25, sign * (a + 22), 0.002)], black)
        for u, a, w in brow:
            t.mark(s, [(u - 0.08, sign * 1, w * k), (u, sign * a * 0.6, w * k), (u - 0.12, sign * a, 0.003)], black)
        for u in (12.7, 13.1):
            t.spot(s, u, sign * 86, 0.006 * k, black, 0.004, 4)
        t.mark(s, [(14.45, sign * 112, 0.003), (13.6, sign * 122, 0.007 * k), (12.7, sign * 118, 0.008 * k), (11.9, sign * 104, 0.003)], black, 0.005)  # the mouth
    nose = beast.nose
    ball(s, (0, nose[1] - 0.008, nose[2] + 0.018), (0.036 * k, 0.026 * k, 0.024 * k), "DEF-head", c.rgb("#a8584c"), 0.7, 7)
    jaw(s, beast, white, 0.088 * k, 0.21 * k)
    for sign in (-1, 1):
        cone(s, (sign * 0.046 * k, nose[1] - 0.052, nose[2] - 0.040), (sign * 0.046 * k, nose[1] - 0.046, nose[2] - 0.112 * k), 0.015 * k, "DEF-head", white, 0.6, 5)


def jaw(s, beast, tone, wide, long, teeth=True):
    """The lower jaw lies against the upper one until it opens; its upper side is the red of the mouth."""
    trunk, n = beast.trunk, beast.nose
    red = c.rgb("#8a3c36")

    def under(f):
        """The lower side of the muzzle there."""
        low, high = 9.0, len(trunk.rows) - 1.0
        for _ in range(20):
            mid = (low + high) / 2
            low, high = (mid, high) if spline(trunk.rows, mid)[1] < f else (low, mid)
        row = spline(trunk.rows, low)
        return row[2] - row[5]
    rows = []
    for back, w, thick in ((long, 1.0, 0.40), (long * 0.6, 1.0, 0.44), (long * 0.25, 0.82, 0.38), (0.028, 0.45, 0.22)):
        f = n[1] - back
        rows.append((0, f, under(f) + 0.010, wide * w, 0.012, wide * thick))
    Tube(rows, [(0, "jaw")]).build(s, 8, 5, lambda u, a: red if abs(a) < 80 else tone, 0.9)
    if teeth:
        for sign in (-1, 1):
            f = n[1] - long * 0.36
            cone(s, (sign * wide * 0.52, f, under(f)), (sign * wide * 0.52, f + 0.004, under(f) + 0.05), 0.011, "jaw", c.rgb("#f4eee0"), 0.5, 4)


def leopard(ink):
    fur, belly, black = c.rgb("#d6b273"), c.rgb("#f0e8d6"), c.rgb("#3a3032")
    trunk = [(0, -0.74, 0.70, 0.03, 0.04, 0.04), (0, -0.69, 0.71, 0.11, 0.10, 0.11), (0, -0.53, 0.73, 0.148, 0.125, 0.155), (0, -0.28, 0.70, 0.132, 0.125, 0.14), (0, -0.02, 0.68, 0.142, 0.13, 0.165),
             (0, 0.21, 0.70, 0.155, 0.145, 0.19), (0, 0.40, 0.74, 0.148, 0.15, 0.19), (0, 0.55, 0.80, 0.128, 0.13, 0.155), (0, 0.67, 0.86, 0.130, 0.118, 0.13), (0, 0.76, 0.89, 0.142, 0.115, 0.125),
             (0, 0.84, 0.90, 0.138, 0.115, 0.112), (0, 0.91, 0.89, 0.116, 0.10, 0.096), (0, 0.965, 0.868, 0.088, 0.066, 0.074), (0, 1.01, 0.855, 0.078, 0.053, 0.066), (0, 1.045, 0.847, 0.060, 0.042, 0.050), (0, 1.06, 0.844, 0.024, 0.02, 0.022)]
    front = [(0.11, 0.36, 0.69), (0.12, 0.27, 0.42), (0.115, 0.34, 0.13), (0.115, 0.375, 0.0)]
    hind = [(0.10, -0.55, 0.72), (0.12, -0.38, 0.42), (0.11, -0.68, 0.23), (0.11, -0.61, 0.0)]
    tail = [(0, -0.70, 0.76), (0, -1.02, 0.64), (0, -1.34, 0.48), (0, -1.70, 0.62)]
    beast = Quadruped("leopard", trunk, (1.6, 3.6, 5.4, 7.4, 9.0), front, hind, tail)
    s = c.Shape()
    legs = cat_shape(s, beast, fur, belly, black, stripes=False, k=0.76)
    row = 0
    u = 1.25
    while u < 8.6:  # patches in rows, each a dark ring that is open on one side
        for a in ((18, 58, 98) if row % 2 else (0, 38, 78, 116)):
            for sign in ((-1, 1) if a else (1,)):
                size = 0.027 if u < 7.2 else 0.018
                beast.trunk.spot(s, u + 0.10 * math.sin(a + row * 3), sign * (a + 5 * math.sin(row * 2.3 + a)), size, black, 0.008, 5, 1.15)
                if u < 7.2 and a > 10 and a < 100:
                    beast.trunk.spot(s, u + 0.10 * math.sin(a + row * 3) + 0.03, sign * (a + 5 * math.sin(row * 2.3 + a) + 2), size * 0.45, c.rgb("#b98a4c"), 0.011, 4)
        row += 1
        u += 0.62
    for (is_front, side), leg in legs.items():
        sign = 1 if side == ".R" else -1
        for u, a in ((0.9, 60), (1.2, 110), (1.7, 75), (2.4, 95), (3.1, 70), (3.8, 100)):
            leg.spot(s, u, sign * a, 0.019 if u < 2 else 0.013, black, 0.007, 5)
    cat_clips(beast, 0.78, quick=0.8)
    common(beast, low=0.10, wide=0.14)
    beast.finish(s, ink)


# --- The bear

def bear(ink):
    fur, dark, muzzle = c.rgb("#75686a"), c.rgb("#5d5358"), c.rgb("#c2a684")
    trunk = [(0, -0.80, 0.84, 0.05, 0.05, 0.06), (0, -0.74, 0.85, 0.20, 0.16, 0.20), (0, -0.56, 0.88, 0.285, 0.22, 0.29), (0, -0.30, 0.90, 0.29, 0.22, 0.31), (0, -0.03, 0.90, 0.295, 0.22, 0.32),
             (0, 0.22, 0.94, 0.305, 0.26, 0.34), (0, 0.44, 0.98, 0.285, 0.26, 0.33), (0, 0.62, 0.98, 0.245, 0.205, 0.27), (0, 0.77, 0.97, 0.215, 0.170, 0.215), (0, 0.89, 0.975, 0.205, 0.165, 0.180),
             (0, 0.99, 0.975, 0.190, 0.160, 0.150), (0, 1.075, 0.955, 0.148, 0.122, 0.112), (0, 1.145, 0.915, 0.096, 0.070, 0.080), (0, 1.215, 0.895, 0.080, 0.056, 0.066), (0, 1.27, 0.885, 0.062, 0.046, 0.050), (0, 1.29, 0.882, 0.024, 0.02, 0.022)]
    front = [(0.21, 0.42, 0.88), (0.225, 0.33, 0.50), (0.215, 0.40, 0.14), (0.215, 0.47, 0.0)]
    hind = [(0.18, -0.56, 0.86), (0.215, -0.38, 0.48), (0.20, -0.64, 0.15), (0.20, -0.52, 0.0)]
    tail = [(0, -0.76, 0.92), (0, -0.82, 0.86), (0, -0.86, 0.80), (0, -0.89, 0.75)]
    beast = Quadruped("bear", trunk, (1.6, 3.6, 5.4, 7.4, 9.0), front, hind, tail)
    s = c.Shape()
    t = beast.trunk
    t.build(s, 12, 25, lambda u, a: muzzle if u > 11.9 else dark if abs(a) > 130 else fur)
    for side in (".R", ".L"):
        beast.leg(True, side, [(0.10, 0.16), (0.150, 0.215), (0.120, 0.140), (0.108, 0.118), (0.095, 0.100), (0.098, 0.100)]).build(s, 8, 7, lambda u, a: dark if u > 3 else fur)
        beast.leg(False, side, [(0.10, 0.17), (0.150, 0.235), (0.128, 0.160), (0.105, 0.118), (0.090, 0.098), (0.092, 0.095)]).build(s, 8, 7, lambda u, a: dark if u > 3 else fur)
    paws(s, beast, 0.125, dark, c.rgb("#cfc6b4"), 0.075)
    ball(s, (0, -0.80, 0.86), (0.07, 0.07, 0.07), "tail1", fur)
    # The white moon on its chest.
    moon = c.rgb("#efe7d4")
    for sign in (-1, 1):
        t.mark(s, [(6.5, sign * 178, 0.05), (7.0, sign * 155, 0.05), (7.6, sign * 128, 0.034), (8.0, sign * 108, 0.004)], moon, 0.016)
        base = t.at(9.7, sign * 47)
        ball(s, (-base.x, -base.y - 0.01, base.z + 0.02), (0.062, 0.026, 0.066), "DEF-head", fur, 1.0, 7)
        ball(s, (-base.x, -base.y + 0.014, base.z + 0.018), (0.038, 0.012, 0.042), "DEF-head", c.rgb("#8d7565"), 0.0, 6)
        t.spot(s, 11.35, sign * 42, 0.019, c.rgb("#a5835f"), 0.006, 7, 1.3)
        t.spot(s, 11.38, sign * 42, 0.0125, c.rgb("#1d1a1e"), 0.009, 6)
        t.spot(s, 11.42, sign * 36, 0.004, moon, 0.012, 4)
        t.mark(s, [(14.4, sign * 115, 0.003), (13.5, sign * 124, 0.007), (12.4, sign * 114, 0.007)], c.rgb("#2f2b30"), 0.005)
        cone(s, (sign * 0.040, 1.21, 0.850), (sign * 0.040, 1.215, 0.785), 0.014, "DEF-head", moon, 0.6, 4)
    ball(s, (0, 1.275, 0.905), (0.038, 0.030, 0.027), "DEF-head", c.rgb("#2f2b30"), 0.7, 7)
    jaw(s, beast, muzzle, 0.074, 0.20)
    bear_clips(beast)
    common(beast, breath=0.018, low=0.14, wide=0.27)
    beast.finish(s, ink)


def bear_clips(beast):
    ready = {}
    beast.clip("run", gait((0.0, 0.5, 0.72, 0.22), 0.30, 0.13, 0.025, 7, ms=600, neck=(0, -6)))
    # One paw, from a low stand.
    cocked = dict(down=0.06, ahead=-0.06, up=10, yaw=-16, roll=-8, neck=(12, 4), head=(6, 0, 0), jaw=16, fr=("s", 0.34, 0.36, 0.06, -60), fl=(-0.08, 0.04, 0))
    tight = {**cocked, "yaw": -24, "up": 13, "fr": ("s", 0.46, 0.30, 0.28, -70), "jaw": 28}
    middle = dict(down=0.07, ahead=0.12, up=6, yaw=4, neck=(-4, -4), jaw=34, fr=("s", 0.10, 0.62, -0.10, -40), fl=(-0.08, 0.10, 0), hl=(0, -0.10, 0, 20))
    through = dict(down=0.12, ahead=0.18, up=-3, yaw=26, roll=10, neck=(-18, -4), jaw=26, fr=("s", -0.34, 0.40, -0.52, 10), fl=(-0.08, 0.12, 0), hl=(0, -0.10, 0, 20))
    swipe = [(0, "EASE", ready), (200, "EASE", cocked), (600, "SNAP", tight), (665, "SNAP", middle), (735, "EASE", through), (900, "EASE", through), (1200, "EASE", ready)]
    beast.clip("swipe", swipe)
    beast.clip("swipe_left", flipped(swipe))
    # On its hind legs, taller than any man.
    stand = lambda way, jaw, r=0.0, right=(0.36, 0.30, 0.10), left=(-0.36, 0.30, 0.10): dict(up=66, down=0.10, ahead=0.22, arch=8, roll=0, yaw=r, bend=way, neck=(0, -26), head=(-way * 0.5, -22, 0), jaw=jaw, fr=("s", *right, -70),
                                                                                            fl=("s", *left, -70), hr=(0.06, 0.10, 0), hl=(-0.06, 0.02, 0))
    half = dict(up=30, down=0.10, ahead=0.04, neck=(0, -10), jaw=8, fr=("s", 0.16, 0.34, -0.34, -40), fl=("s", -0.16, 0.34, -0.34, -40), hr=(0.04, 0.06, 0))
    raised = lambda jaw: stand(0, jaw, 0, (0.30, 0.20, 0.42), (-0.30, 0.20, 0.42))
    fallen = dict(down=0.16, ahead=0.20, up=-6, arch=-6, neck=(0, -10), jaw=36, fr=(0.05, 0.20, 0), fl=(-0.05, 0.20, 0), hr=(0, 0.12, 0), hl=(0, 0.10, 0))
    beast.clip("slam", [(0, "EASE", ready), (180, "EASE", half), (460, "EASE", stand(0, 20)), (760, "EASE", raised(40)), (1080, "SNAP", raised(48)), (1150, "SNAP", {**half, "jaw": 40}), (1210, "EASE", fallen), (1450, "EASE", fallen), (1850, "EASE", ready)])
    reach = lambda k: stand(18 * k, 40, 14 * k, (0.40, 0.20, 0.30) if k < 0 else (-0.10, 0.62, -0.12), (0.10, 0.62, -0.12) if k < 0 else (-0.40, 0.20, 0.30))
    beast.clip("maul", [(0, "EASE", ready), (180, "EASE", half), (420, "EASE", stand(0, 16)), (700, "SNAP", stand(-20, 30, -16, (0.44, 0.02, 0.34), (-0.36, 0.30, 0.10))), (790, "SNAP", reach(1)), (900, "EASE", reach(1)), (1010, "SNAP", stand(22, 34, 18, (-0.12, 0.55, -0.2), (-0.44, 0.02, 0.34))),
                        (1090, "SNAP", reach(-1)), (1240, "EASE", reach(-1)), (1480, "EASE", half), (1800, "EASE", ready)])
    shout = lambda k: stand(5 * k, 50, 0, (0.46, 0.16, 0.12), (-0.46, 0.16, 0.12))
    beast.clip("roar", [(0, "EASE", ready), (200, "EASE", half), (480, "EASE", stand(0, 10)), (820, "SNAP", stand(0, 12, 0, (0.30, 0.34, -0.1), (-0.30, 0.34, -0.1))), (920, "EASE", shout(1)), (1030, "EASE", shout(-1)), (1140, "EASE", shout(1)), (1250, "EASE", shout(-1)),
                        (1500, "EASE", half), (1800, "EASE", ready)])


# --- The wolf

def wolf(ink):
    fur, back, belly, black = c.rgb("#a29c94"), c.rgb("#6c6869"), c.rgb("#e2dccf"), c.rgb("#2f2b30")
    trunk = [(0, -0.63, 0.65, 0.03, 0.03, 0.04), (0, -0.58, 0.66, 0.095, 0.085, 0.11), (0, -0.44, 0.68, 0.130, 0.11, 0.145), (0, -0.23, 0.68, 0.118, 0.11, 0.125), (0, 0.0, 0.67, 0.132, 0.12, 0.165),
             (0, 0.18, 0.69, 0.148, 0.14, 0.195), (0, 0.33, 0.73, 0.152, 0.15, 0.20), (0, 0.45, 0.80, 0.150, 0.14, 0.18), (0, 0.55, 0.87, 0.140, 0.125, 0.15), (0, 0.64, 0.915, 0.132, 0.112, 0.118),
             (0, 0.72, 0.930, 0.115, 0.098, 0.090), (0, 0.79, 0.915, 0.082, 0.072, 0.068), (0, 0.86, 0.888, 0.053, 0.044, 0.048), (0, 0.935, 0.872, 0.045, 0.036, 0.040), (0, 1.0, 0.862, 0.036, 0.030, 0.030), (0, 1.015, 0.860, 0.014, 0.012, 0.012)]
    front = [(0.105, 0.31, 0.68), (0.115, 0.235, 0.41), (0.105, 0.30, 0.13), (0.105, 0.335, 0.0)]
    hind = [(0.095, -0.47, 0.69), (0.115, -0.33, 0.41), (0.105, -0.59, 0.23), (0.105, -0.525, 0.0)]
    tail = [(0, -0.60, 0.71), (0, -0.76, 0.58), (0, -0.88, 0.42), (0, -0.98, 0.27)]
    beast = Quadruped("wolf", trunk, (1.6, 3.6, 5.4, 7.4, 9.0), front, hind, tail)
    s = c.Shape()
    t = beast.trunk
    t.build(s, 12, 25, lambda u, a: (belly if abs(a) > 62 else fur) if u > 11.4 else belly if u > 8.4 and abs(a) > 98 else back if abs(a) < 48 and u < 9.5 else belly if abs(a) > 140 else fur)
    for side in (".R", ".L"):
        beast.leg(True, side, [(0.045, 0.085), (0.070, 0.115), (0.046, 0.060), (0.036, 0.042), (0.032, 0.034), (0.038, 0.040)]).build(s, 7, 7, lambda u, a: belly if u > 2.5 else fur)
        beast.leg(False, side, [(0.050, 0.095), (0.076, 0.135), (0.052, 0.078), (0.034, 0.044), (0.028, 0.032), (0.034, 0.038)]).build(s, 7, 7, lambda u, a: belly if u > 3 else fur)
    paws(s, beast, 0.056, belly, black, 0.03)
    Tube([(*tail[0], 0.035, 0.035, 0.035), (*tail[1], 0.078, 0.078, 0.078), (*tail[2], 0.085, 0.085, 0.085), (*tail[3], 0.012, 0.012, 0.012)], [(0, "tail1"), (1, "tail2"), (2, "tail3")], 0.4).build(s, 7, 8, lambda u, a: black if u > 2.4 else back if abs(a) < 70 else fur)
    for i, u in enumerate((5.0, 5.8, 6.6, 7.4, 8.2)):  # hackles
        root, end = t.at(u, 0, -0.03), t.at(u - 0.9, 0, 0.055)
        cone(s, (0, -root.y, root.z), (0, -end.y, end.z), 0.052, "DEF-spine.003" if u < 7 else "DEF-neck", back, 0.9, 5, 0.7)
    for sign in (-1, 1):
        for u, a in ((8.3, 100), (8.7, 130)):
            root, end = t.at(u, sign * a, -0.03), t.at(u - 0.9, sign * (a + 4), 0.030)
            cone(s, (-root.x, -root.y, root.z), (-end.x, -end.y, end.z), 0.055, "DEF-head", belly, 0.4, 5, 0.5)
        base = t.at(9.7, sign * 36)
        ear = (-base.x, -base.y, base.z)
        cone(s, (ear[0], ear[1], ear[2] - 0.03), (ear[0] + sign * 0.020, ear[1] - 0.012, ear[2] + 0.120), 0.042, "DEF-head", back, 1.0, 6, 0.5, (0, 0, 0.012))
        cone(s, (ear[0], ear[1] + 0.016, ear[2] - 0.01), (ear[0] + sign * 0.017, ear[1] + 0.004, ear[2] + 0.088), 0.026, "DEF-head", c.rgb("#d8bfae"), 0.0, 5, 0.4)
        t.spot(s, 11.1, sign * 45, 0.0185, black, 0.005, 8, 1.6)
        t.spot(s, 11.12, sign * 45, 0.0115, c.rgb("#dcb046"), 0.008, 7, 1.3)
        t.spot(s, 11.15, sign * 43, 0.0058, black, 0.011, 6)
        t.mark(s, [(11.8, sign * 28, 0.002), (11.35, sign * 36, 0.007), (10.95, sign * 48, 0.008), (10.6, sign * 60, 0.002)], black, 0.013)
        t.mark(s, [(10.3, sign * 22, 0.003), (10.65, sign * 28, 0.011), (10.95, sign * 24, 0.003)], belly, 0.008)
        t.mark(s, [(14.4, sign * 108, 0.002), (13.4, sign * 122, 0.005), (12.2, sign * 112, 0.006), (11.5, sign * 100, 0.002)], black, 0.004)
        cone(s, (sign * 0.028, 0.955, 0.838), (sign * 0.028, 0.958, 0.795), 0.009, "DEF-head", c.rgb("#f4eee0"), 0.5, 4)
    ball(s, (0, 1.003, 0.873), (0.020, 0.018, 0.017), "DEF-head", black, 0.6, 6)
    jaw(s, beast, belly, 0.044, 0.20)
    cat_clips(beast, 0.72, quick=0.74, only=("run", "bite", "pounce"))
    up = lambda k: dict(down=0.10, ahead=-0.04, up=16, neck=(2 * k, 34), head=(2 * k, 34, 0), jaw=24, tail=(4 * k, 6), hr=(0, 0.14, 0), hl=(0, 0.12, 0))
    low = dict(down=0.05, up=-4, neck=(0, -18), head=(0, -10, 0), tail=(0, 8))
    beast.clip("howl", [(0, "EASE", {}), (260, "EASE", low), (620, "EASE", up(1)), (900, "EASE", up(-1)), (1200, "EASE", up(1)), (1450, "EASE", up(-1)), (1800, "EASE", {})])
    common(beast, low=0.09, wide=0.14)
    beast.finish(s, ink)


# --- The wild boar

def boar(ink):
    fur, dark, snout = c.rgb("#8f745e"), c.rgb("#5f5050"), c.rgb("#c0917e")
    trunk = [(0, -0.72, 0.64, 0.04, 0.04, 0.05), (0, -0.67, 0.65, 0.14, 0.12, 0.14), (0, -0.50, 0.68, 0.195, 0.15, 0.20), (0, -0.26, 0.70, 0.205, 0.17, 0.22), (0, 0.0, 0.73, 0.215, 0.205, 0.25),
             (0, 0.20, 0.76, 0.22, 0.24, 0.27), (0, 0.38, 0.76, 0.21, 0.24, 0.27), (0, 0.54, 0.73, 0.195, 0.205, 0.24), (0, 0.67, 0.69, 0.178, 0.175, 0.205), (0, 0.79, 0.645, 0.158, 0.145, 0.175),
             (0, 0.89, 0.605, 0.132, 0.120, 0.145), (0, 0.985, 0.560, 0.104, 0.088, 0.110), (0, 1.07, 0.520, 0.080, 0.064, 0.078), (0, 1.15, 0.488, 0.066, 0.054, 0.060), (0, 1.215, 0.465, 0.062, 0.052, 0.052), (0, 1.235, 0.458, 0.060, 0.050, 0.050)]
    front = [(0.145, 0.36, 0.66), (0.155, 0.28, 0.37), (0.145, 0.33, 0.12), (0.145, 0.355, 0.0)]
    hind = [(0.125, -0.49, 0.66), (0.15, -0.35, 0.38), (0.14, -0.59, 0.20), (0.14, -0.545, 0.0)]
    tail = [(0, -0.70, 0.72), (0, -0.78, 0.63), (0, -0.82, 0.54), (0, -0.84, 0.45)]
    beast = Quadruped("boar", trunk, (1.6, 3.6, 5.4, 7.2, 8.4), front, hind, tail)
    s = c.Shape()
    t = beast.trunk
    t.build(s, 12, 25, lambda u, a: snout if u > 14.3 else dark if abs(a) < 34 or u > 11 and abs(a) < 80 else c.rgb("#a98c70") if abs(a) > 118 else fur)
    for side, sign in ((".R", 1), (".L", -1)):
        beast.leg(True, side, [(0.07, 0.12), (0.105, 0.165), (0.072, 0.085), (0.050, 0.056), (0.040, 0.044), (0.042, 0.046)]).build(s, 7, 7, lambda u, a: dark if u > 2.6 else fur)
        beast.leg(False, side, [(0.07, 0.13), (0.110, 0.180), (0.078, 0.100), (0.048, 0.058), (0.038, 0.042), (0.040, 0.044)]).build(s, 7, 7, lambda u, a: dark if u > 2.6 else fur)
        for names, leg in ((FRONT, front), (HIND, hind)):
            for i in (-1, 1):  # split hooves
                x, f = sign * leg[3][0] + i * 0.024, leg[3][1]
                Tube([(x, f - 0.05, 0.03, 0.022, 0.05, 0.03), (x, f + 0.02, 0.03, 0.026, 0.04, 0.03), (x, f + 0.075, 0.012, 0.012, 0.012, 0.012)], [(0, names[side][2])]).build(s, 6, 3, c.rgb("#3a3334"))
        base = t.at(9.3, sign * 48)
        cone(s, (-base.x, -base.y, base.z - 0.03), (-base.x + sign * 0.075, -base.y - 0.055, base.z + 0.13), 0.058, "DEF-head", dark, 1.0, 6, 0.45, (0, 0, 0.012))
        t.spot(s, 11.2, sign * 50, 0.017, c.rgb("#1d1a1e"), 0.006, 7, 1.4)
        t.spot(s, 11.22, sign * 47, 0.0075, c.rgb("#c45a3c"), 0.009, 5)
        ivory = c.rgb("#f1e8d2")
        row = [(sign * 0.055, 1.065, 0.455), (sign * 0.098, 1.105, 0.475), (sign * 0.118, 1.115, 0.545), (sign * 0.108, 1.075, 0.625)]
        Tube([(*p, k, k, k) for p, k in zip(row, (0.022, 0.024, 0.017, 0.003))], [(0, "DEF-head")], 0.4, (0, 1, 0)).build(s, 6, 6, ivory, 0.9)
        ball(s, (sign * 0.024, 1.238, 0.462), (0.012, 0.008, 0.017), "DEF-head", c.rgb("#4a3230"), 0.0, 5, 3)
    for i in range(13):  # the comb of bristles
        u = 2.2 + i * 0.56
        root, end = t.at(u + 0.1, 0, -0.03), t.at(u - 0.55, 0, 0.055 + 0.055 * c.bump(i, 7, 4))
        cone(s, (0, -root.y, root.z), (0, -end.y, end.z), 0.045, "DEF-spine.001" if u < 4.4 else "DEF-spine.003" if u < 7 else "DEF-neck" if u < 8.4 else "DEF-head", dark, 0.8, 4, 1.6)
    Tube([(*tail[i], k, k, k) for i, k in enumerate((0.022, 0.016, 0.016, 0.030))], [(0, "tail1"), (1, "tail2"), (2, "tail3")], 0.4).build(s, 5, 6, dark)
    jaw(s, beast, c.rgb("#a98c70"), 0.058, 0.24, False)
    ready = {}
    beast.clip("run", gait((0.0, 0.5, 0.5, 0.0), 0.20, 0.10, 0.018, 3, count=8, ms=400, neck=(0, -4)))
    low = dict(down=0.05, ahead=-0.08, up=-6, neck=(0, -16), head=(0, -14, 0), hr=(0, 0.06, 0))
    side = dict(down=0.06, ahead=-0.10, up=-7, yaw=-10, neck=(-14, -18), head=(-8, -16, -14), hr=(0, 0.06, 0))
    toss = dict(down=0.0, ahead=0.22, up=10, yaw=8, neck=(12, 22), head=(10, 20, 14), jaw=18, fr=("s", 0.05, 0.22, -0.52, -10), fl=(0, 0.12, 0), hr=(0, 0.02, 0, 20), hl=(0, -0.04, 0, 20))
    beast.clip("gore", [(0, "EASE", ready), (180, "EASE", low), (470, "SNAP", side), (535, "SNAP", {**low, "ahead": 0.16, "neck": (0, -10)}), (600, "EASE", toss), (760, "EASE", toss), (1040, "EASE", ready)])
    beast.clip("gore_back", flipped([(0, "EASE", ready), (180, "EASE", low), (470, "SNAP", side), (535, "SNAP", {**low, "ahead": 0.16, "neck": (0, -10)}), (600, "EASE", toss), (760, "EASE", toss), (1040, "EASE", ready)]))
    scrape = lambda k: {**low, "fr": (0, 0.16 - 0.30 * k, 0.09 * (1 - k), 10), "neck": (4 * k, -14), "head": (0, -10 + 6 * k, 0), "tail": (0, 40), "jaw": 8}
    rush = [(ms + 900, ease, {**how, "up": -5, "neck": (0, -18), "head": (0, -12, 0), "tail": (0, 60)}) for turn_ in range(3) for ms, ease, how in [(k[0] + turn_ * 270, k[1], k[2]) for k in gait((0.0, 0.14, 0.52, 0.66), 0.30, 0.12, 0.02, count=6, ms=270)[:-1]]]
    brake = dict(down=0.07, ahead=-0.04, up=6, neck=(0, 6), head=(0, 6, 0), fr=(0.03, 0.24, 0), fl=(-0.03, 0.22, 0), hr=(0, 0.14, 0), hl=(0, 0.18, 0))
    beast.clip("charge", [(0, "EASE", ready), (180, "EASE", scrape(0)), (300, "EASE", scrape(1)), (420, "EASE", scrape(0)), (540, "EASE", scrape(1)), (660, "EASE", scrape(0)), (780, "EASE", scrape(1)), *rush, (1710, "SNAP", rush[0][2]), (1790, "EASE", brake), (2000, "EASE", brake), (2300, "EASE", ready)])
    round_ = lambda a, k: dict(down=0.06, yaw=a, bend=26 * k, neck=(22 * k, -10), head=(14 * k, -6, -10 * k), jaw=14, pivot=0.4, fr=(0.05, 0.05, 0.03), fl=(-0.05, 0.05, 0.03), hr=(0.04, 0, 0.03), hl=(-0.04, 0, 0.03), tail=(0, 40))
    whirl = []
    for i in range(1, 9):  # the paws go round with the body
        how = round_(-40 + i * 45, 1)
        a = math.radians(-40 + i * 45)
        for paw, p in (("fr", front), ("fl", front), ("hr", hind), ("hl", hind)):
            x, f = (p[3][0] if paw[1] == "r" else -p[3][0]), p[3][1]
            how[paw] = (x * math.cos(a) - f * math.sin(a) - x, x * math.sin(a) + f * math.cos(a) - f, 0.04 * (i % 2), 10, math.degrees(a))
        whirl.append((600 + i * 42, "SNAP", how))
    whirl[-1] = (whirl[-1][0], "EASE", whirl[-1][2])
    beast.clip("whirl", [(0, "EASE", ready), (200, "EASE", side), (560, "SNAP", {**side, "yaw": -22, "neck": (-24, -14)}), *whirl, (1150, "EASE", {**whirl[-1][2], "bend": 0, "neck": (0, 0), "head": (0, 0, 0)}), (1300, "EASE", {**whirl[-1][2], "bend": 0, "neck": (0, 0), "head": (0, 0, 0)})])
    common(beast, low=0.08, wide=0.20)
    beast.finish(s, ink)


# --- The snake: a chain of bones that lies along a drawn line

class Serpent:
    AHEAD = ["DEF-spine.001", "DEF-spine.003", "n1", "n2", "n3", "n4", "DEF-neck", "DEF-head"]
    BEHIND = 9

    def __init__(self, name, ahead, behind, high):
        """ahead, behind: the length of one bone before and after the middle. high: the middle of the body above the ground."""
        self.name, self.ahead, self.behind, self.high = name, ahead, behind, high
        bones = [("root", (0, 0, 0), (0, 0.2, 0), None), ("DEF-hips", (0, 0, high), (0, 0.1, high), "root")]
        for i, bone in enumerate(self.AHEAD):
            bones.append((bone, (0, i * ahead, high), (0, (i + 1) * ahead, high), self.AHEAD[i - 1] if i else "DEF-hips"))
        self.nose = (0, len(self.AHEAD) * ahead, high)
        bones.append(("jaw", (0, self.nose[1] - ahead * 0.85, high - 0.02), (0, self.nose[1], high - 0.03), "DEF-head"))
        bones.append((r.WEAPON, (0, self.nose[1] - 0.05, high), (0, self.nose[1] + 0.15, high), "DEF-head"))
        for i in range(self.BEHIND):
            bones.append((f"tail{i + 1}", (0, -i * behind, high), (0, -(i + 1) * behind, high), f"tail{i}" if i else "DEF-hips"))
        self.rig = skeleton(name.capitalize() + "Rig", bones)
        self.clips = []

    def pose(self, front, back, jaw=0.0, head=(0, 0, 0), roll=0.0, middle=(0, 0, 0)):
        """front, back: the line from the middle of the body to the nose and to the tip of the tail, as (right, forward, up from the ground).
        head: (yaw, up, roll) of the head itself."""
        pose = Pose(self.rig)
        bone = self.rig.pose.bones["DEF-hips"]
        base = at(middle[0], middle[1], middle[2] + self.high)
        matrix = bone.matrix.copy()
        matrix.translation = base
        bone.matrix = matrix
        pose.update()
        pose.turn("DEF-hips", tilt=roll)
        for names, line, step in ((self.AHEAD, front, self.ahead), ([f"tail{i + 1}" for i in range(self.BEHIND)], back, self.behind)):
            rows = [middle] + list(line)
            fine = [at(*spline(rows, t / 12)) + Vector((0, 0, self.high)) for t in range(12 * (len(rows) - 1) + 1)]
            here, i = fine[0], 0
            for name in names:
                while i < len(fine) - 1 and (fine[i] - here).length < step:
                    i += 1
                way = fine[i] - here
                if way.length < step * 0.5:  # the line is over: straight on
                    way = pose.rig.pose.bones[name].parent.matrix.to_3x3().col[1] * (1 if name != "tail1" else -1)
                pose.aim(name, way)
                here = here + way.normalized() * step
        pose.swing("DEF-head", head[0], head[1], head[2])
        pose.swing("jaw", 0, -jaw)
        return pose.done()

    clip = Quadruped.clip
    finish = Quadruped.finish


def snake(ink):
    green, dark, belly, eye = c.rgb("#7f9a62"), c.rgb("#46573f"), c.rgb("#e6dcb4"), c.rgb("#e0b23c")
    beast = Serpent("snake", 0.24, 0.30, 0.125)
    h = 0.125
    end = -9 * 0.30
    rows, bones = [], []
    for i in range(10):  # from the tip of the tail
        k = i / 9
        rows.append((0, end + i * 0.30, h * (0.35 + 0.65 * min(k * 1.6, 1)), *[max(0.006, 0.132 * c.smooth(-0.05, 0.75, k))] * 3))
    bones = [(0 if i == 9 else 9 - i, f"tail{i}") for i in range(9, 0, -1)]
    for i in range(1, 7):
        rows.append((0, i * 0.24, h, 0.132 - 0.008 * i, 0.128 - 0.007 * i, 0.128 - 0.007 * i))
        bones.append((8 + i, beast.AHEAD[i - 1]))
    f = 7 * 0.24  # where the head begins
    rows += [(0, f - 0.06, h, 0.066, 0.066, 0.066), (0, f + 0.02, h + 0.004, 0.092, 0.068, 0.062), (0, f + 0.085, h + 0.006, 0.112, 0.068, 0.058), (0, f + 0.155, h + 0.004, 0.092, 0.058, 0.046), (0, f + 0.215, h, 0.064, 0.042, 0.036),
             (0, f + 0.255, h - 0.004, 0.042, 0.030, 0.028), (0, f + 0.268, h - 0.005, 0.014, 0.012, 0.012)]
    bones += [(15, "DEF-neck"), (16.2, "DEF-head")]
    s = c.Shape()
    t = Tube(rows, bones, 0.5)
    red = c.rgb("#a8553c")
    t.build(s, 10, 44, lambda u, a: belly if abs(a) > 128 else red if u < 1.6 else c.rgb("#a9b878") if abs(a) > 96 else green, 1.2)
    for i in range(24):  # a row of dark diamonds down the back
        u = 1.8 + i * 0.585
        if u < 15.2:
            wide = 34 * c.smooth(0.5, 5, u) + 10
            t.mark(s, [(u, -wide, 0.004), (u, -wide * 0.4, 0.05 * c.smooth(0, 5, u) + 0.01), (u, wide * 0.4, 0.05 * c.smooth(0, 5, u) + 0.01), (u, wide, 0.004)], dark, 0.008)
    for sign in (-1, 1):
        t.mark(s, [(15.6, sign * 50, 0.008), (17.0, sign * 58, 0.022), (18.4, sign * 60, 0.018), (19.6, sign * 62, 0.004)], dark, 0.007)
        t.mark(s, [(15.8, sign * 92, 0.004), (17.2, sign * 98, 0.014), (18.6, sign * 98, 0.012), (20.4, sign * 92, 0.004)], belly, 0.006)
        p = t.at(18.75, sign * 58)
        ball(s, (-p.x, -p.y, p.z - 0.004), (0.016, 0.026, 0.020), "DEF-head", eye, 0.6, 7)
        ball(s, (-p.x + sign * 0.010, -p.y + 0.004, p.z - 0.002), (0.010, 0.006, 0.016), "DEF-head", c.rgb("#1d1a1e"), 0.0, 5, 3)
        t.mark(s, [(18.0, sign * 40, 0.004), (18.7, sign * 42, 0.012), (19.6, sign * 46, 0.004)], dark, 0.020)  # a ridge over the eye
        cone(s, (sign * 0.030, f + 0.205, h - 0.025), (sign * 0.030, f + 0.185, h - 0.095), 0.010, "DEF-head", c.rgb("#f4eee0"), 0.5, 4)
    mouth = c.rgb("#c0705f")
    Tube([(0, f + 0.02, h - 0.042, 0.080, 0.010, 0.026), (0, f + 0.10, h - 0.044, 0.092, 0.010, 0.026), (0, f + 0.18, h - 0.036, 0.068, 0.010, 0.022), (0, f + 0.245, h - 0.028, 0.030, 0.008, 0.012)], [(0, "jaw")]).build(s, 8, 5, lambda u, a: mouth if abs(a) < 80 else belly, 0.9)
    for sign in (-1, 1):
        cone(s, (0, f + 0.17, h - 0.030), (sign * 0.028, f + 0.40, h - 0.036), 0.0075, "jaw", c.rgb("#8a2f2a"), 0.4, 3)
    # The lines that it lies in.
    coil = [(-0.35, -0.10, 0), (-0.62, -0.42, 0), (-0.35, -0.78, 0), (0.18, -0.80, 0), (0.62, -0.52, 0), (0.68, -0.05, 0.0), (0.42, 0.38, 0), (0.02, 0.62, 0), (-0.45, 0.62, 0)]
    neck = lambda x=0.0, f=0.0, u=0.0: [(0.30, 0.05, 0.0), (0.42, 0.28, 0.10), (0.18 + x * 0.4, 0.34 + f * 0.3, 0.36 + u * 0.6), (0.02 + x * 0.8, 0.22 + f * 0.7, 0.66 + u), (x, 0.42 + f, 0.86 + u), (x, 0.80 + f, 0.84 + u)]
    lie = lambda x=0.0, f=0.0, u=0.0, **more: dict(front=neck(x, f, u), back=more.pop("back", coil), **more)
    beast.clip("idle", [(0, "EASE", lie(-0.07)), (600, "EASE", lie(0.0, 0.03, 0.03, head=(4, 0, 0))), (1200, "EASE", lie(0.07)), (1800, "EASE", lie(0.0, -0.03, 0.02, head=(-4, 0, 0))), (2400, "EASE", lie(-0.07))])
    waves = []
    for i in range(9):
        a = math.tau * i / 8
        x = lambda f_: 0.30 * math.sin(f_ * 3.4 + a) * c.smooth(1.7, 0.6, f_)
        waves.append((600 * i / 8, "SNAP", dict(middle=(x(0), 0, 0), front=[(x(k * 0.2), k * 0.2, 0.20 * c.smooth(0.5, 1.3, k * 0.2)) for k in range(1, 9)], back=[(x(-k * 0.2), -k * 0.2, 0) for k in range(1, 12)])))
    beast.clip("run", waves)
    pulled = lie(0.05, -0.34, 0.10, jaw=12, head=(0, -8, 0))
    tense = lie(-0.02, -0.42, 0.16, jaw=26, head=(0, -4, 0))
    out = dict(front=[(0.16, 0.25, 0.05), (0.06, 0.62, 0.30), (0.0, 1.05, 0.52), (0, 1.50, 0.62), (0, 1.9, 0.62)], back=coil, jaw=62, head=(0, 14, 0))
    beast.clip("strike", [(0, "EASE", lie()), (200, "EASE", pulled), (520, "SNAP", tense), (590, "SNAP", out), (640, "EASE", {**out, "jaw": 8, "head": (0, -6, 0)}), (760, "EASE", {**out, "jaw": 6, "head": (0, -8, 0)}), (1100, "EASE", lie())])
    beast.clip("strike_low", [(0, "EASE", lie()), (160, "EASE", lie(0.30, -0.2, -0.30, jaw=16, head=(14, 0, 0))), (380, "SNAP", lie(0.36, -0.26, -0.34, jaw=30, head=(14, 0, 0))),
                              (445, "SNAP", dict(front=[(0.10, 0.3, 0.0), (0.02, 0.7, 0.10), (0, 1.2, 0.26), (0, 1.8, 0.34)], back=coil, jaw=62, head=(0, 12, 0))), (490, "EASE", dict(front=[(0.10, 0.3, 0.0), (0.02, 0.7, 0.10), (0, 1.2, 0.26), (0, 1.8, 0.34)], back=coil, jaw=8)), (620, "EASE", dict(front=[(0.10, 0.3, 0.0), (0.02, 0.7, 0.10), (0, 1.2, 0.26), (0, 1.8, 0.34)], back=coil, jaw=8)), (920, "EASE", lie())])

    def lash(angle, lift=0.10):
        """The tail stretched out in this direction: 0 is behind, 90 to the right."""
        line = []
        for k in range(1, 8):
            a = math.radians(angle - 9 * k)
            line.append((math.sin(a) * 0.37 * k, -math.cos(a) * 0.37 * k, lift * c.smooth(1, 5, k)))
        return line
    up = lambda **m: dict(front=neck(0, -0.15, 0.06), **m)
    beast.clip("sweep", [(0, "EASE", lie()), (260, "EASE", up(back=lash(-60, 0.0), jaw=10)), (700, "SNAP", up(back=lash(-110, 0.05), jaw=20)), *[(700 + 45 * i, "SNAP", up(back=lash(-110 + 60 * i), jaw=30)) for i in range(1, 6)], (970, "EASE", up(back=lash(250, 0.05), jaw=10)),
                         (1150, "EASE", up(back=lash(262, 0.0))), (1500, "EASE", lie())])
    tall = lie(0, -0.30, 0.34, jaw=10, head=(0, 16, 0))
    beast.clip("spit", [(0, "EASE", lie()), (280, "EASE", tall), (640, "SNAP", lie(0, -0.36, 0.40, jaw=20, head=(0, 22, 0))), (720, "EASE", lie(0, 0.18, 0.10, jaw=60, head=(0, 4, 0))), (860, "EASE", lie(0, 0.18, 0.08, jaw=50, head=(0, 2, 0))), (1250, "EASE", lie())])
    knocked = lie(0.24, -0.16, -0.06, jaw=24, head=(-20, 14, 20))
    beast.clip("hit", [(0, "SNAP", lie()), (40, "EASE", knocked), (130, "EASE", knocked), (300, "EASE", lie())])
    reel = lie(-0.42, -0.36, -0.12, jaw=40, head=(26, 24, -30))
    beast.clip("stagger", [(0, "SNAP", lie()), (55, "EASE", reel), (300, "EASE", reel), (620, "EASE", lie())])
    limp = lambda k: dict(front=[(0.32, 0.10, 0), (0.42, 0.42, 0.02), (0.18, 0.74, 0.02 + 0.03 * k), (-0.10 * k, 1.10, 0.02 + 0.05 * k), (-0.12 * k, 1.5, 0.0)], back=coil, jaw=20 + 6 * k, head=(8 * k, 0, 10 * k))
    beast.clip("broken", [(0, "SNAP", lie()), (90, "EASE", reel), (340, "EASE", limp(1)), (1100, "EASE", limp(-0.4)), (1900, "EASE", limp(1)), (2700, "EASE", limp(-0.4))])
    dead = dict(front=[(0.32, 0.10, 0), (0.42, 0.42, 0), (0.12, 0.70, 0), (-0.30, 0.86, 0), (-0.70, 1.10, 0)], back=[(-0.3, -0.2, 0), (-0.4, -0.6, 0), (0, -0.95, 0), (0.45, -1.2, 0), (0.3, -1.7, 0), (-0.2, -2.0, 0), (-0.4, -2.5, 0)], jaw=30)
    beast.clip("death", [(0, "SNAP", lie()), (120, "EASE", reel), (420, "SNAP", {**limp(1), "roll": 60}), (640, "EASE", {**dead, "roll": 140}), (1000, "EASE", {**dead, "roll": 165}), (1400, "EASE", {**dead, "roll": 165})])
    flying = dict(middle=(0, 0, 0.1), front=[(0.10, 0.3, 0.15), (0.0, 0.7, 0.30), (0, 1.2, 0.40), (0, 1.8, 0.42)], back=[(-0.12, -0.3, 0.1), (0.1, -0.8, 0.12), (-0.1, -1.4, 0.05), (0.1, -2.2, 0.0)], jaw=20)
    beast.clip("leap", [(0, "EASE", pulled), (110, "EASE", flying), (520, "EASE", flying), (900, "EASE", flying)])
    beast.clip("land", [(0, "SNAP", flying), (150, "EASE", lie(0, 0, -0.2)), (330, "EASE", lie())])
    beast.finish(s, ink)


# --- The heron that stands in the water and not on the bank

class Bird(Quadruped):
    """Two legs, two wings, and a neck like a bent brush stroke."""

    NECK = ("n1", "n2", "DEF-neck", "DEF-head")

    def __init__(self, name):
        self.name, self.clips = name, []
        neck = [(0, 0.26, 1.06), (0, 0.42, 1.18), (0, 0.38, 1.40), (0, 0.42, 1.60), (0, 0.55, 1.72)]
        self.beak = (0, 0.98, 1.66)
        bones = [("root", (0, 0, 0), (0, 0.2, 0), None), ("DEF-hips", (0, -0.12, 0.98), (0, 0.10, 1.02), "root"), ("DEF-spine.003", (0, 0.10, 1.02), neck[0], "DEF-hips")]
        for i, bone in enumerate(self.NECK):
            bones.append((bone, neck[i], neck[i + 1], self.NECK[i - 1] if i else "DEF-spine.003"))
        bones += [("jaw", (0, 0.50, 1.665), (0, 0.95, 1.65), "DEF-head"), (r.WEAPON, (0, 0.86, 1.67), (0, 1.08, 1.655), "DEF-head"), ("tail1", (0, -0.34, 0.96), (0, -0.62, 0.90), "DEF-hips")]
        self.wing = [(0.12, 0.14, 1.12), (0.48, 0.06, 1.16), (0.92, 0.18, 1.16), (1.70, -0.10, 1.12)]
        self.hind = [(0.075, -0.02, 0.92), (0.085, 0.06, 0.74), (0.085, -0.10, 0.40), (0.085, -0.02, 0.0)]
        for side, sign in ((".R", 1), (".L", -1)):
            w = [(sign * p[0], *p[1:]) for p in self.wing]
            g = [(sign * p[0], *p[1:]) for p in self.hind]
            for i, bone in enumerate(FRONT[side]):
                bones.append((bone, w[i], w[i + 1], FRONT[side][i - 1] if i else "DEF-spine.003"))
            for i, bone in enumerate(HIND[side]):
                bones.append((bone, g[i], g[i + 1], HIND[side][i - 1] if i else "DEF-hips"))
        self.rig = skeleton(name.capitalize() + "Rig", bones)

    def lay(self, pose, bone, along, trail):
        """Turns a part of a wing: where it points and where its feathers hang, seen from the body."""
        from mathutils import Matrix
        body = pose.rig.pose.bones["DEF-spine.003"]
        turned = body.matrix.to_quaternion() @ self.rig.data.bones["DEF-spine.003"].matrix_local.to_quaternion().inverted()
        sign = 1 if bone.endswith(".R") else -1

        def frame(a, b):
            a = a.normalized()
            b = (b - a * b.dot(a)).normalized()
            return Matrix((a, b, a.cross(b))).transposed()
        rest = self.rig.data.bones[bone].matrix_local.to_3x3()
        was = frame(rest.col[1], at(0, -1, 0))
        now = frame(at(sign * along[0], *along[1:]), at(sign * trail[0], *trail[1:]))
        pose.point(bone, turned @ (now @ was.inverted()).to_quaternion())

    FOLD = (((0.10, -0.75, -0.35), (0, 0.1, -1)), ((0.02, 0.98, -0.10), (0.02, -0.1, -1)), ((-0.10, -1, -0.30), (-0.80, 0.1, -0.6)))

    def pose(self, down=0.0, ahead=0.0, aside=0.0, up=0.0, yaw=0.0, roll=0.0, neck=((0, 0), (0, 0), (0, 0)), head=(0, 0, 0), jaw=0.0, tail=0.0, wings=0.0, beat=0.0, sweep=0.0, wing_l=None,
             hr=(0, 0, 0), hl=(0, 0, 0), air=0.0, tuck=None):
        """wings: 0 folded, 1 spread. beat: degrees that they are lifted. sweep: degrees that they are drawn forward. neck: (yaw, up) of its three parts."""
        pose = Pose(self.rig)
        bone = self.rig.pose.bones["DEF-hips"]
        pose.facing = turn((0, 0, 1), yaw)
        pose.rotate("DEF-hips", turn((0, 0, 1), yaw) @ turn((1, 0, 0), -up) @ turn((0, 1, 0), -roll))
        matrix = bone.matrix.copy()
        matrix.translation = matrix.translation + at(aside, ahead, air - down)
        bone.matrix = matrix
        pose.update()
        for name, (y, u) in zip(self.NECK, neck):
            pose.swing(name, y, u)
        pose.swing("DEF-head", *head)
        pose.swing("jaw", 0, -jaw)
        pose.swing("tail1", 0, -tail)
        for side in (".R", ".L"):
            spread, lift = wings if side == ".R" or wing_l is None else wing_l[0], beat if side == ".R" or wing_l is None else wing_l[1]
            for i, name in enumerate(FRONT[side]):
                b, s_ = math.radians(lift * (0.8 + 0.25 * i)), math.radians(sweep * (0.7 + 0.3 * i))
                rest = Vector(self.wing[i + 1]) - Vector(self.wing[i])
                rest.normalize()
                open_ = Vector((rest.x * math.cos(b) * math.cos(s_) - rest.y * math.sin(s_), rest.y * math.cos(s_) + rest.x * math.sin(s_) * math.cos(b), rest.z + math.sin(b)))
                hang = Vector((math.sin(s_), -math.cos(s_), -0.12))
                shut_a, shut_t = Vector(self.FOLD[i][0]), Vector(self.FOLD[i][1])
                self.lay(pose, name, tuple(shut_a.lerp(open_, spread)), tuple(shut_t.lerp(hang, spread)))
        for side, move in ((".R", hr), (".L", hl)):
            if tuck is not None:
                for name, a in zip(HIND[side], tuck):
                    pose.rotate(name, turn((1, 0, 0), a))
                continue
            foot = self.rig.data.bones[HIND[side][2]].tail_local + at(*move[:3]) + at(0, 0, air)
            pose.limb(HIND[side], foot, at(0, 1, 0.1), move[3] if len(move) > 3 else 0.0)
        return pose.done()


def heron(ink):
    white, grey, black, beak = c.rgb("#eeece2"), c.rgb("#a9b1b2"), c.rgb("#38393f"), c.rgb("#cfa65a")
    beast = Bird("heron")
    s = c.Shape()
    trunk = [(0, -0.52, 0.93, 0.03, 0.025, 0.03), (0, -0.40, 0.955, 0.10, 0.075, 0.085), (0, -0.22, 0.98, 0.150, 0.115, 0.140), (0, -0.02, 1.01, 0.162, 0.125, 0.165), (0, 0.14, 1.04, 0.140, 0.115, 0.155), (0, 0.26, 1.08, 0.100, 0.090, 0.115),
             (0, 0.355, 1.15, 0.062, 0.062, 0.070), (0, 0.41, 1.25, 0.046, 0.046, 0.050), (0, 0.395, 1.38, 0.042, 0.042, 0.044), (0, 0.385, 1.50, 0.040, 0.040, 0.042), (0, 0.42, 1.60, 0.044, 0.044, 0.046), (0, 0.49, 1.675, 0.058, 0.052, 0.050), (0, 0.565, 1.695, 0.054, 0.046, 0.044), (0, 0.635, 1.688, 0.030, 0.026, 0.024)]
    body = Tube(trunk, [(0, "DEF-hips"), (3.5, "DEF-spine.003"), (5.5, "n1"), (7.2, "n2"), (9.0, "DEF-neck"), (10.6, "DEF-head")], 0.8, upright=True)
    body.build(s, 10, 27, lambda u, a: white if u > 5.5 or abs(a) > 100 else grey)
    for sign in (-1, 1):
        body.mark(s, [(13.0, sign * 40, 0.006), (12.2, sign * 52, 0.020), (11.2, sign * 40, 0.020), (10.4, sign * 16, 0.010)], black, 0.006)
        body.spot(s, 12.15, sign * 72, 0.014, c.rgb("#e2b844"), 0.009, 7)
        body.spot(s, 12.17, sign * 72, 0.0065, black, 0.012, 5)
        body.mark(s, [(6.4, sign * 160, 0.004), (7.6, sign * 166, 0.010), (9.0, sign * 164, 0.010), (10.2, sign * 160, 0.004)], black, 0.005)
        cone(s, (sign * 0.018, 0.47, 1.735), (sign * 0.030, 0.10, 1.64), 0.012, "DEF-head", black, 0.5, 4, 1.0, (0, 0.02, 0.05))  # the long feathers of its crest
    for name, low in (("DEF-head", 0.0), ("jaw", 1.0)):
        rows = [(0, 0.605, 1.690 - 0.016 * low, 0.024, 0.018, 0.012), (0, 0.76, 1.678 - 0.010 * low, 0.016, 0.013, 0.008), (0, 0.98, 1.660, 0.002, 0.002, 0.002)]
        Tube(rows, [(0, name)]).build(s, 6, 4, beak if not low else c.rgb("#b98c48"), 0.8)
    for i in range(3):  # breast plumes
        cone(s, ((i - 1) * 0.03, 0.27, 1.02), ((i - 1) * 0.05, 0.33, 0.80), 0.026, "DEF-spine.003", white, 0.6, 4)
    for i in range(5):
        x = (i - 2) * 0.035
        cone(s, (x, -0.40, 0.95), (x * 2.2, -0.72 + abs(x) * 0.8, 0.885), 0.034, "tail1", grey if i % 2 else white, 0.8, 4, 0.35)
    legs = c.rgb("#5f5a50")
    for side, sign in ((".R", 1), (".L", -1)):
        p = [(sign * q[0], *q[1:]) for q in beast.hind]
        mid = lambda a, b, k: tuple(x + (y - x) * k for x, y in zip(a, b))
        Tube([(*p[0], 0.05, 0.06, 0.06), (*p[1], 0.050, 0.055, 0.055), (*mid(p[1], p[2], 0.45), 0.026, 0.028, 0.028), (*p[2], 0.018, 0.018, 0.018), (*mid(p[2], p[3], 0.5), 0.012, 0.012, 0.012), (*mid(p[2], p[3], 0.97), 0.012, 0.012, 0.012)],
             [(0, HIND[side][0]), (1, HIND[side][1]), (3, HIND[side][2])], 0.35, (0, 1, 0)).build(s, 6, 9, lambda u, a: white if u < 1.8 else legs, 0.9)
        for dx, df in ((-0.06, 0.15), (0.0, 0.18), (0.06, 0.15), (0, -0.10)):
            cone(s, (p[3][0], p[3][1], 0.014), (p[3][0] + dx, p[3][1] + df, 0.006), 0.011, HIND[side][2], legs, 0.7, 3)
        # The wing: an arm, and feathers that hang from it.
        w = [(sign * q[0], *q[1:]) for q in beast.wing]
        Tube([(*w[0], 0.05, 0.035, 0.035), (*w[1], 0.042, 0.030, 0.030), (*w[2], 0.032, 0.022, 0.022), (*mid(w[2], w[3], 0.5), 0.016, 0.012, 0.012)], [(0, FRONT[side][0]), (1, FRONT[side][1]), (2, FRONT[side][2])], 0.3).build(s, 6, 7, white, 0.9)
        for part, count, long, tone, tip in ((0, 3, 0.36, grey, grey), (1, 5, 0.42, grey, black), (2, 7, 0.52, black, black)):
            for i in range(count):
                k = (i + 0.5) / count
                root = mid(w[part], w[part + 1], k if part < 2 else k * 0.55)
                fan = 0.0 if part < 2 else math.radians(6 + 66 * k)
                far = long * (1.0 if part < 2 else 1.0 + 0.35 * math.sin(math.pi * k))
                end = (root[0] + sign * far * math.sin(fan) * 1.0, root[1] - far * math.cos(fan), root[2] - 0.03)
                feather(s, root, end, 0.075 if part < 2 else 0.055, FRONT[side][part], tone, tip, 0.004 * (i % 2) + 0.004 * part)
            if part < 2:  # white coverts over their roots
                a, b = w[part], w[part + 1]
                feather(s, mid(a, b, 0.5), (mid(a, b, 0.5)[0], mid(a, b, 0.5)[1] - 0.20, mid(a, b, 0.5)[2] + 0.012), abs(b[0] - a[0]) * 0.56, FRONT[side][part], white, white, 0.02)
    heron_clips(beast)
    beast.finish(s, ink)


def feather(s, root, end, wide, bone, tone, tip, lift):
    """A long flat blade."""
    a, b = Vector(root) + Vector((0, 0, lift)), Vector(end) + Vector((0, 0, lift))
    way = (b - a).normalized()
    over = way.cross(Vector((0, 0, 1))).normalized()
    rows = []
    for k, w, colour in ((0.0, 0.9, tone), (0.62, 1.0, tone if tone == tip else tip), (0.90, 0.72, tip), (1.0, 0.18, tip)):
        middle = a.lerp(b, k)
        rows.append([s.add(at(*(middle + over * wide * w * x + Vector((0, 0, z)))), bone, colour, 0.0, 0.55) for x, z in ((1, 0), (0, 0.006), (-1, 0), (0, -0.006))])
    s.loft(rows)


def heron_clips(beast):
    ready = {}
    s_ = lambda k: ((0, 10 * k), (0, 14 * k), (0, -10 * k))
    beast.clip("idle", [(0, "EASE", ready), (700, "EASE", dict(down=0.010, neck=((0, -2), (3, 0), (4, 0)), head=(6, -3, 0))), (1400, "EASE", dict(neck=((0, 0), (0, 0), (-2, 0)), head=(-8, 2, 0))), (2000, "EASE", dict(down=0.010, head=(-8, 0, 0))), (2600, "EASE", ready)])
    steps = []
    for i in range(9):
        t = i / 8
        how = dict(down=0.02 * math.cos(math.tau * 2 * t), up=-4, neck=((0, -6 * math.sin(math.tau * 2 * t)), (0, 8 * math.sin(math.tau * 2 * t)), (0, 0)), wings=0.12, beat=-10)
        for paw, start in (("hr", 0.0), ("hl", 0.5)):
            p = (t - start) % 1
            k = (p - 0.5) * 2
            how[paw] = (0, 0.34 * (1 - 4 * p), 0, 0) if p < 0.5 else (0, -0.34 * math.cos(math.pi * k), 0.26 * math.sin(math.pi * k), 40 * math.sin(math.pi * k))
        steps.append((600 * t, "SNAP", how))
    beast.clip("run", steps)
    drawn = dict(down=0.06, ahead=-0.10, up=6, neck=((0, 40), (0, 34), (0, -40)), head=(0, -34, 0), wings=0.25, beat=-20)
    stab = dict(down=0.16, ahead=0.20, up=-22, neck=((0, -20), (0, -70), (0, 19)), head=(0, 88, 0), jaw=0, wings=0.5, beat=30, hr=(0, 0.22, 0), hl=(0, -0.12, 0))
    beast.clip("peck", [(0, "EASE", ready), (180, "EASE", drawn), (430, "SNAP", {**drawn, "ahead": -0.14}), (490, "SNAP", stab), (600, "EASE", stab), (900, "EASE", ready)])
    beast.clip("pecks", [(0, "EASE", ready), (180, "EASE", drawn), (480, "SNAP", {**drawn, "ahead": -0.14}), (540, "SNAP", stab), (640, "SNAP", {**drawn, "ahead": 0.05}), (700, "SNAP", {**stab, "yaw": 8, "ahead": 0.26}), (800, "SNAP", {**drawn, "ahead": 0.08}), (860, "SNAP", {**stab, "yaw": -8, "ahead": 0.32}),
                         (980, "EASE", {**stab, "yaw": -8, "ahead": 0.32}), (1300, "EASE", ready)])
    high = dict(down=0.02, ahead=-0.10, up=26, neck=((0, 0), (0, 10), (0, -6)), head=(0, -26, 0), jaw=14, wings=1.0, beat=62, sweep=-20)
    gust = dict(down=0.08, ahead=0.12, up=2, neck=((0, 10), (0, 0), (0, 0)), head=(0, -4, 0), jaw=24, wings=1.0, beat=-26, sweep=62)
    beast.clip("buffet", [(0, "EASE", ready), (260, "EASE", {**high, "beat": 30, "wings": 0.8}), (640, "SNAP", high), (735, "SNAP", {**gust, "beat": 20, "sweep": 20}), (800, "EASE", gust), (940, "EASE", gust), (1300, "EASE", ready)])
    circle = []
    for i in range(1, 9):
        a = math.radians(45 * i)
        circle.append((560 + 48 * i, "SNAP", dict(down=0.10, yaw=45 * i, roll=8, neck=((0, -14), (0, -20), (0, -10)), jaw=14, wings=1.0, beat=-4, sweep=-10, hr=(beast.hind[3][0] * math.cos(a) - beast.hind[3][0], beast.hind[3][0] * math.sin(a), 0.02 * (i % 2)),
                                                      hl=(-beast.hind[3][0] * math.cos(a) + beast.hind[3][0], -beast.hind[3][0] * math.sin(a), 0.02 * ((i + 1) % 2)))))
    beast.clip("wheel", [(0, "EASE", ready), (240, "EASE", dict(down=0.12, yaw=-20, wings=0.7, beat=-10, sweep=20)), (560, "SNAP", dict(down=0.14, yaw=-32, wings=1.0, beat=-10, sweep=26)), *circle, (1080, "EASE", dict(down=0.08, yaw=360, wings=0.9, beat=0)), (1400, "EASE", dict(yaw=360))])
    fly = lambda beat, air, up=6: dict(air=air, up=up, neck=((0, -10), (0, -50), (0, -20)), head=(0, 72, 0), wings=1.0, beat=beat, tuck=(-40, 70, -20), tail=10)
    crouch = dict(down=0.22, up=-6, wings=0.8, beat=40)
    beast.clip("dive", [(0, "EASE", ready), (180, "EASE", crouch), (330, "EASE", fly(-40, 0.45, 20)), (480, "EASE", fly(40, 0.8, 10)), (620, "EASE", fly(-34, 1.0)), (780, "EASE", fly(46, 1.1, -8)), (960, "SNAP", {**fly(56, 1.1, -26), "neck": ((0, 30), (0, 20), (0, -30)), "head": (0, -10, 0)}),
                        (1060, "SNAP", dict(air=0.35, up=-48, neck=((0, -34), (0, -65), (0, 24)), head=(0, 81, 0), wings=0.7, beat=60, tuck=(-10, 30, 0), jaw=0)), (1110, "EASE", {**stab, "wings": 0.9, "beat": 40}), (1300, "EASE", {**stab, "wings": 0.6, "beat": 10}), (1650, "EASE", ready)])
    beast.clip("leap", [(0, "EASE", crouch), (110, "EASE", fly(-30, 0.0)), (300, "EASE", fly(40, 0.0)), (520, "EASE", fly(-20, 0.0)), (900, "EASE", fly(20, 0.0))])
    beast.clip("land", [(0, "SNAP", fly(40, 0.0)), (100, "EASE", crouch), (330, "EASE", ready)])
    knocked = dict(down=0.04, ahead=-0.08, up=10, roll=8, neck=((10, 10), (14, 20), (10, 10)), head=(10, 10, 14), jaw=22, wings=0.4, beat=10)
    beast.clip("hit", [(0, "SNAP", ready), (40, "EASE", knocked), (130, "EASE", knocked), (300, "EASE", ready)])
    reel = dict(down=0.10, ahead=-0.18, up=22, roll=14, yaw=10, neck=((16, 10), (20, 30), (10, 20)), head=(20, 20, 20), jaw=34, wings=0.9, beat=26, wing_l=(0.6, -10), hr=(0.04, -0.16, 0), hl=(-0.08, 0.12, 0.10))
    beast.clip("stagger", [(0, "SNAP", ready), (55, "EASE", reel), (300, "EASE", reel), (620, "EASE", ready)])
    sunk = lambda k: dict(down=0.50, up=-8 + k, roll=5 * k, neck=((6 * k, -40), (0, -50), (0, -10)), head=(6 * k, 10, 8 * k), jaw=12, wings=0.75, beat=-24 + 3 * k, wing_l=(0.6, -30), hr=(0.05, 0.20, 0), hl=(-0.05, 0.02, 0))
    beast.clip("broken", [(0, "SNAP", ready), (90, "EASE", reel), (340, "EASE", sunk(1)), (1100, "EASE", sunk(-1)), (1900, "EASE", sunk(1)), (2700, "EASE", sunk(-1))])
    lying = dict(down=0.80, up=0, roll=62, neck=((0, -50), (0, -60), (0, -14)), head=(0, 10, 0), jaw=10, wings=0.8, beat=8, wing_l=(0.6, -14), tuck=(-10, 40, -20))
    beast.clip("death", [(0, "SNAP", ready), (120, "EASE", reel), (420, "SNAP", {**sunk(1), "roll": 24}), (640, "EASE", lying), (1000, "EASE", lying), (1400, "EASE", lying)])


# --- The mastiff: a wolf's build, twice as heavy, with a lion's collar and a tail that lies on its back

def mastiff(ink):
    coat, tan, dark = c.rgb("#6a5a58"), c.rgb("#c99660"), c.rgb("#3c353a")
    trunk = [(0, -0.70, 0.73, 0.04, 0.04, 0.05), (0, -0.64, 0.74, 0.130, 0.105, 0.14), (0, -0.48, 0.76, 0.172, 0.13, 0.185), (0, -0.25, 0.76, 0.165, 0.13, 0.175), (0, 0.0, 0.76, 0.182, 0.14, 0.205),
             (0, 0.20, 0.78, 0.200, 0.165, 0.235), (0, 0.37, 0.82, 0.205, 0.18, 0.24), (0, 0.50, 0.88, 0.200, 0.17, 0.22), (0, 0.61, 0.94, 0.185, 0.155, 0.185), (0, 0.70, 0.985, 0.172, 0.140, 0.150),
             (0, 0.79, 0.995, 0.158, 0.122, 0.125), (0, 0.87, 0.975, 0.128, 0.094, 0.105), (0, 0.935, 0.945, 0.096, 0.066, 0.086), (0, 0.995, 0.928, 0.086, 0.058, 0.078), (0, 1.045, 0.920, 0.074, 0.050, 0.064), (0, 1.06, 0.918, 0.03, 0.022, 0.026)]
    front = [(0.145, 0.34, 0.76), (0.155, 0.26, 0.46), (0.145, 0.33, 0.14), (0.145, 0.365, 0.0)]
    hind = [(0.125, -0.51, 0.77), (0.15, -0.36, 0.46), (0.14, -0.64, 0.25), (0.14, -0.57, 0.0)]
    tail = [(0, -0.66, 0.82), (0, -0.80, 0.98), (0, -0.66, 1.13), (0, -0.44, 1.08)]
    beast = Quadruped("mastiff", trunk, (1.6, 3.6, 5.4, 7.4, 9.0), front, hind, tail)
    s = c.Shape()
    t = beast.trunk
    t.build(s, 12, 25, lambda u, a: (tan if abs(a) > 58 else dark) if u > 11.6 else tan if u > 5 and abs(a) > 150 else dark if abs(a) < 50 else coat)
    for side in (".R", ".L"):
        beast.leg(True, side, [(0.065, 0.11), (0.100, 0.150), (0.072, 0.085), (0.056, 0.062), (0.050, 0.052), (0.056, 0.058)]).build(s, 7, 7, lambda u, a: tan if u > 2.4 else coat)
        beast.leg(False, side, [(0.070, 0.12), (0.105, 0.170), (0.074, 0.100), (0.052, 0.062), (0.044, 0.048), (0.052, 0.056)]).build(s, 7, 7, lambda u, a: tan if u > 2.8 else coat)
    paws(s, beast, 0.078, tan, dark, 0.028)
    Tube([(*tail[0], 0.05, 0.05, 0.05), (*tail[1], 0.095, 0.095, 0.095), (*tail[2], 0.10, 0.10, 0.10), (*tail[3], 0.015, 0.015, 0.015)], [(0, "tail1"), (1, "tail2"), (2, "tail3")], 0.4).build(s, 7, 8, lambda u, a: tan if u > 2.3 else coat)
    for row, u in enumerate((6.4, 7.2, 8.0, 8.7)):  # the collar of long hair
        for i in range(9):
            a = -160 + 40 * i + (20 if row % 2 else 0)
            if u > 8.5 and abs(a) > 140:
                continue
            root, end = t.at(u, a, -0.05), t.at(u - 1.0, a, 0.075)
            cone(s, (-root.x, -root.y, root.z), (-end.x, -end.y, end.z), 0.085, "DEF-spine.003" if u < 7 else "DEF-neck" if u < 8.4 else "DEF-head", dark if row % 2 else coat, 0.6, 5, 0.6)
    for sign in (-1, 1):
        base = t.at(9.9, sign * 50)
        ear = (-base.x, -base.y, base.z)
        cone(s, (ear[0] - sign * 0.02, ear[1], ear[2] + 0.02), (ear[0] + sign * 0.060, ear[1] + 0.01, ear[2] - 0.140), 0.058, "DEF-head", dark, 1.0, 6, 0.45, (sign * 0.03, 0, 0.02))
        t.spot(s, 11.0, sign * 28, 0.017, tan, 0.007, 6)  # the two dots over the eyes
        t.spot(s, 11.35, sign * 46, 0.0175, dark, 0.006, 7, 1.4)
        t.spot(s, 11.38, sign * 46, 0.011, c.rgb("#b5762f"), 0.009, 6, 1.2)
        t.spot(s, 11.41, sign * 44, 0.0055, dark, 0.012, 5)
        t.mark(s, [(14.3, sign * 110, 0.003), (13.4, sign * 128, 0.008), (12.3, sign * 120, 0.007)], dark, 0.006)
        cone(s, (sign * 0.050, 1.005, 0.885), (sign * 0.050, 1.008, 0.835), 0.011, "DEF-head", c.rgb("#f4eee0"), 0.5, 4)
    ball(s, (0, 1.052, 0.945), (0.030, 0.022, 0.022), "DEF-head", dark, 0.6, 6)
    band = c.rgb("#a8453a")
    for i in range(8):  # a red cord around the neck: somebody owns it
        t.mark(s, [(9.05, -180 + 45 * i, 0.10), (9.05, -135 + 45 * i, 0.10)], band, 0.030)
    jaw(s, beast, tan, 0.080, 0.19)
    cat_clips(beast, 0.8, quick=0.85, only=("run", "bite", "pounce"))
    # It has something between its teeth and does not let go.
    tug = lambda k: dict(down=0.10, ahead=-0.10 - 0.03 * k, up=6, yaw=5 * k, bend=8 * k, neck=(12 * k, -4), head=(12 * k, -4, 16 * k), jaw=10, tail=(10 * k, 6), fr=(0.05, 0.22, 0), fl=(-0.05, 0.20, 0), hr=(0.03, 0.10, 0), hl=(-0.03, 0.12, 0))
    beast.clip("tug", [(0, "EASE", tug(-1)), (170, "EASE", tug(1)), (340, "EASE", tug(-1)), (520, "EASE", tug(0.4)), (700, "EASE", tug(-1))])
    call = lambda k: dict(down=0.03, ahead=0.03 * k, up=5 * k, neck=(0, 8 + 8 * k), head=(0, 4 + 10 * k, 0), jaw=6 + 30 * k, tail=(8 * k, 4))
    beast.clip("bark", [(0, "EASE", {}), (180, "SNAP", call(0)), (250, "EASE", call(1)), (420, "SNAP", call(0)), (490, "EASE", call(1)), (660, "SNAP", call(0)), (730, "EASE", call(1)), (1000, "EASE", {})])
    common(beast, low=0.11, wide=0.18)
    beast.finish(s, ink)


# --- The water buffalo

def buffalo(ink):
    hide, dark, pale = c.rgb("#95878a"), c.rgb("#6f6469"), c.rgb("#cdbcae")
    trunk = [(0, -1.12, 1.06, 0.05, 0.05, 0.06), (0, -1.05, 1.07, 0.22, 0.17, 0.24), (0, -0.82, 1.08, 0.33, 0.20, 0.36), (0, -0.45, 1.05, 0.37, 0.21, 0.42), (0, -0.05, 1.04, 0.40, 0.23, 0.45),
             (0, 0.30, 1.06, 0.38, 0.27, 0.44), (0, 0.58, 1.08, 0.33, 0.27, 0.40), (0, 0.80, 1.07, 0.25, 0.21, 0.30), (0, 0.98, 1.08, 0.195, 0.165, 0.23), (0, 1.12, 1.10, 0.180, 0.150, 0.19),
             (0, 1.24, 1.09, 0.172, 0.140, 0.165), (0, 1.36, 1.03, 0.145, 0.115, 0.140), (0, 1.47, 0.95, 0.118, 0.090, 0.112), (0, 1.57, 0.875, 0.106, 0.080, 0.095), (0, 1.65, 0.815, 0.104, 0.074, 0.082), (0, 1.68, 0.80, 0.060, 0.045, 0.050)]
    front = [(0.24, 0.55, 0.98), (0.25, 0.45, 0.56), (0.24, 0.52, 0.17), (0.24, 0.555, 0.0)]
    hind = [(0.22, -0.82, 1.0), (0.25, -0.62, 0.58), (0.24, -0.92, 0.27), (0.24, -0.86, 0.0)]
    tail = [(0, -1.10, 1.16), (0, -1.19, 0.93), (0, -1.21, 0.68), (0, -1.21, 0.46)]
    beast = Quadruped("buffalo", trunk, (1.6, 3.6, 5.4, 7.2, 9.0), front, hind, tail)
    s = c.Shape()
    t = beast.trunk
    t.build(s, 14, 25, lambda u, a: dark if u > 13.9 else dark if abs(a) < 36 else pale if abs(a) > 140 and u < 12 else hide)
    for side, sign in ((".R", 1), (".L", -1)):
        beast.leg(True, side, [(0.11, 0.18), (0.150, 0.230), (0.100, 0.118), (0.068, 0.076), (0.056, 0.062), (0.070, 0.074)]).build(s, 8, 7, lambda u, a: pale if 2.6 < u < 4.4 else dark if u > 4.4 else hide)
        beast.leg(False, side, [(0.12, 0.20), (0.165, 0.270), (0.108, 0.140), (0.066, 0.080), (0.054, 0.060), (0.068, 0.072)]).build(s, 8, 7, lambda u, a: pale if 2.8 < u < 4.4 else dark if u > 4.4 else hide)
        for names, leg in ((FRONT, front), (HIND, hind)):
            for i in (-1, 1):  # broad split hooves
                x, f = sign * leg[3][0] + i * 0.042, leg[3][1]
                Tube([(x, f - 0.08, 0.05, 0.036, 0.075, 0.05), (x, f + 0.03, 0.05, 0.042, 0.060, 0.05), (x, f + 0.12, 0.018, 0.020, 0.018, 0.018)], [(0, names[side][2])]).build(s, 6, 3, c.rgb("#3a3334"))
        # Horns that go out, back and in again.
        horn = [(sign * 0.09, 1.17, 1.20), (sign * 0.33, 1.13, 1.23), (sign * 0.53, 0.96, 1.27), (sign * 0.55, 0.72, 1.35), (sign * 0.42, 0.54, 1.44)]
        Tube([(*p, k * 1.25, k, k) for p, k in zip(horn, (0.060, 0.058, 0.046, 0.030, 0.004))], [(0, "DEF-head")], 0.4, (0, 0, 1)).build(s, 7, 10, lambda u, a: c.rgb("#4c4448") if u < 2.6 else c.rgb("#8d8079"), 0.9)
        base = t.at(9.6, sign * 82)
        cone(s, (-base.x - sign * 0.03, -base.y, base.z), (-base.x + sign * 0.22, -base.y - 0.05, base.z - 0.07), 0.062, "DEF-head", hide, 1.0, 6, 0.45, (0, 0, 0.02))
        t.spot(s, 11.2, sign * 62, 0.028, c.rgb("#1d1a1e"), 0.006, 7, 1.4)
        t.spot(s, 11.24, sign * 56, 0.008, c.rgb("#efe7d4"), 0.010, 5)
        t.mark(s, [(10.8, sign * 40, 0.003), (11.2, sign * 44, 0.010), (11.6, sign * 52, 0.003)], dark, 0.008)
        ball(s, (sign * 0.052, 1.672, 0.835), (0.018, 0.012, 0.018), "DEF-head", c.rgb("#241f22"), 0.0, 5, 3)
        t.mark(s, [(7.2, sign * 172, 0.05), (7.3, sign * 145, 0.045), (7.2, sign * 118, 0.010)], pale, 0.012)  # the bright line at its throat
    Tube([(*tail[i], k, k, k) for i, k in enumerate((0.040, 0.026, 0.024, 0.055))], [(0, "tail1"), (1, "tail2"), (2, "tail3")], 0.4).build(s, 6, 7, dark)
    jaw(s, beast, pale, 0.088, 0.32, False)
    beast.clip("run", gait((0.0, 0.14, 0.52, 0.66), 0.38, 0.17, 0.035, ms=520, down=0.05, neck=(0, -10), tail=(0, 50)))
    beast.clip("walk", gait((0.0, 0.5, 0.75, 0.25), 0.22, 0.09, 0.010, 3, ms=1300, neck=(0, -8)))
    eat = lambda k, m: dict(down=0.03, up=-3, neck=(5 * k, -40), head=(4 * k, -22 + 3 * m, 0), jaw=4 + 7 * m, tail=(14 * k, 0), fr=(0, 0.12, 0), fl=(0, -0.06, 0))
    beast.clip("graze", [(0, "EASE", eat(-1, 0)), (400, "EASE", eat(-0.6, 1)), (800, "EASE", eat(-0.2, 0)), (1200, "EASE", eat(0.2, 1)), (1600, "EASE", eat(0.6, 0)), (2000, "EASE", eat(1, 1)), (2600, "EASE", eat(0, 0)), (3200, "EASE", eat(-1, 0))])
    look = dict(neck=(0, 12), head=(0, 10, 0), tail=(0, 30))
    beast.clip("alarm", [(0, "EASE", eat(0, 0)), (140, "EASE", look), (520, "EASE", {**look, "neck": (3, 14)})])
    common(beast, breath=0.016, low=0.15, wide=0.36)
    beast.finish(s, ink)


BEASTS = [tiger, leopard, bear, wolf, boar, snake, heron, mastiff, buffalo]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30
    ink = bpy.data.materials.new("Ink")
    only = sys.argv[1:]
    for build in BEASTS:
        if not only or build.__name__ in only:
            build(ink)
    out = OUT if not only else Path("/tmp") / "beasts_part.glb"
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB", export_animation_mode="ACTIONS", export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_optimize_animation_size=True,
                              export_optimize_animation_keep_anim_armature=False, export_texcoords=True, export_materials="EXPORT", export_force_sampling=True)
    print(f"{out.name}: {out.stat().st_size // 1024} KB")


main()
