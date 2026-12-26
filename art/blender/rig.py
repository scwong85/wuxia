"""The one humanoid skeleton every character uses, and helpers for posing it.

Armature space: the character faces -Y, up is +Z and the right hand is on -X. `at()` turns
(right, forward, up) into that space so poses can be written from the character's own point of view.
"""
import math

import bpy
from mathutils import Matrix, Quaternion, Vector

WEAPON = "weapon.R"
HAND = "DEF-hand.R"


def at(right, forward, up):
    return Vector((-right, -forward, up))


def curves(action):
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                yield bag


def load(path, fps=60):
    """Import the source library into an empty scene. Returns (armature object, body mesh object)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = fps
    bpy.ops.import_scene.gltf(filepath=str(path))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = bpy.data.objects["Mannequin"]
    for extra in [o for o in bpy.data.objects if o.type == "MESH" and o is not body]:
        bpy.data.objects.remove(extra)  # the importer's bone shape
    return rig, body


def is_finger(name):
    return name.startswith(("DEF-f_", "DEF-thumb"))


def close_hands(rig, body, action):
    """Bake the closed fingers of `action` into the mesh and give their weights to the hands."""
    reset(rig)
    rig.animation_data_create().action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    closed = {b.name: b.matrix_basis.copy() for b in rig.pose.bones if is_finger(b.name)}
    rig.animation_data.action = None
    reset(rig)
    for name, basis in closed.items():
        rig.pose.bones[name].matrix_basis = basis
    bpy.context.view_layer.update()
    # The left hand grips nothing, but a loose fist reads well from a distant camera too.
    baked = bpy.data.meshes.new_from_object(body.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    body.modifiers.clear()
    body.data = baked
    for group in [g for g in body.vertex_groups if is_finger(g.name)]:
        hand = body.vertex_groups["DEF-hand" + group.name[-2:]]
        for vertex in body.data.vertices:
            for entry in vertex.groups:
                if entry.group == group.index and entry.weight > 0:
                    hand.add([vertex.index], entry.weight, "ADD")
        body.vertex_groups.remove(group)
    reset(rig)


def finish_skeleton(rig):
    """Drop the finger bones and add the bone that holds a weapon: its +Y is the blade."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for bone in [b for b in bones if is_finger(b.name)]:
        bones.remove(bone)
    hand = bones[HAND]
    grip = bones.new(WEAPON)
    grip.head = hand.head + at(0.085, 0.0, -0.032)
    grip.tail = grip.head + at(0, 0.2, 0)
    grip.align_roll(Vector((0, 0, 1)))
    grip.parent = hand
    grip.use_deform = True
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"


def keep_actions(names):
    for action in list(bpy.data.actions):
        if action.name not in names:
            bpy.data.actions.remove(action)
            continue
        for bag in curves(action):
            for curve in list(bag.fcurves):
                bone = curve.data_path.split('"')[1] if '"' in curve.data_path else ""
                moves = curve.data_path.endswith("location") and bone in ("root", "DEF-hips")
                if is_finger(bone) or not (moves or curve.data_path.endswith("rotation_quaternion")):
                    bag.fcurves.remove(curve)


def reset(rig):
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


class Pose:
    """Builds one key pose on top of a base pose."""

    def __init__(self, rig, base):
        self.rig = rig
        for bone in rig.pose.bones:
            bone.matrix_basis = base[bone.name]
        self.update()

    @staticmethod
    def update():
        bpy.context.view_layer.update()

    def head(self, name):
        return self.rig.pose.bones[name].matrix.translation.copy()

    def rotate(self, name, rotation):
        """Turn a bone about its own head, in armature space. Its children follow."""
        bone = self.rig.pose.bones[name]
        head = Matrix.Translation(bone.matrix.translation)
        bone.matrix = head @ rotation.to_matrix().to_4x4() @ head.inverted() @ bone.matrix
        self.update()

    def turn(self, name, yaw=0.0, lean=0.0, tilt=0.0):
        """Degrees. Yaw turns to the character's left, lean bends forward, tilt drops the right side."""
        q = Quaternion((0, 0, 1), math.radians(yaw))
        q = q @ Quaternion((1, 0, 0), math.radians(lean)) @ Quaternion((0, 1, 0), math.radians(-tilt))
        self.rotate(name, q)

    def aim(self, name, direction):
        bone = self.rig.pose.bones[name]
        self.rotate(name, bone.matrix.to_3x3().col[1].normalized().rotation_difference(direction.normalized()))

    def aim_weapon(self, direction):
        """Turn the hand until the blade points along `direction`."""
        blade = self.rig.pose.bones[WEAPON].matrix.to_3x3().col[1].normalized()
        self.rotate(HAND, blade.rotation_difference(direction.normalized()))

    def hips(self, place, yaw=0.0, lean=0.0):
        bone = self.rig.pose.bones["DEF-hips"]
        matrix = bone.matrix.copy()
        matrix.translation = place
        bone.matrix = matrix
        self.update()
        self.turn("DEF-hips", yaw, lean)

    def leg(self, side, ankle, toe_yaw=0.0, knee=None, heel=0.0):
        """Two-bone IK: put the ankle at a point, with the foot flat, raised by `heel` degrees."""
        knee = knee or at(0, 1, 0)
        hip = self.head("DEF-thigh" + side)
        bones = self.rig.data.bones
        upper = (bones["DEF-shin" + side].head_local - bones["DEF-thigh" + side].head_local).length
        lower = (bones["DEF-foot" + side].head_local - bones["DEF-shin" + side].head_local).length
        reach = ankle - hip
        length = min(reach.length, (upper + lower) * 0.998)
        reach.normalize()
        along = (upper**2 - lower**2 + length**2) / (2 * length)
        side_way = (knee - reach * knee.dot(reach)).normalized()
        joint = hip + reach * along + side_way * math.sqrt(max(upper**2 - along**2, 0))
        self.aim("DEF-thigh" + side, joint - hip)
        self.aim("DEF-shin" + side, hip + reach * length - self.head("DEF-shin" + side))
        foot = self.rig.pose.bones["DEF-foot" + side]
        rest = bones["DEF-foot" + side].matrix_local.to_quaternion()
        turned = Quaternion((0, 0, 1), math.radians(toe_yaw)) @ Quaternion((1, 0, 0), math.radians(heel)) @ rest
        foot.matrix = Matrix.LocRotScale(foot.matrix.translation, turned, None)
        self.update()

    def reach(self, side, hand, elbow=None):
        """Two-bone IK for an arm: put the wrist at a point, with the elbow towards `elbow`."""
        bones = self.rig.data.bones
        upper = (bones["DEF-forearm" + side].head_local - bones["DEF-upper_arm" + side].head_local).length
        lower = (bones["DEF-hand" + side].head_local - bones["DEF-forearm" + side].head_local).length
        shoulder = self.head("DEF-upper_arm" + side)
        way = hand - shoulder
        length = max(min(way.length, (upper + lower) * 0.995), abs(upper - lower) * 1.05)
        way.normalize()
        elbow = elbow or at(0.3 if side == ".R" else -0.3, -0.2, -1)
        along = (upper**2 - lower**2 + length**2) / (2 * length)
        side_way = (elbow - way * elbow.dot(way)).normalized()
        joint = shoulder + way * along + side_way * math.sqrt(max(upper**2 - along**2, 0))
        self.aim("DEF-upper_arm" + side, joint - shoulder)
        self.aim("DEF-forearm" + side, shoulder + way * length - self.head("DEF-forearm" + side))

    def done(self):
        return {b.name: b.matrix_basis.copy() for b in self.rig.pose.bones}


def pose_at(rig, action, frame):
    reset(rig)
    rig.animation_data_create().action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(int(frame))
    bpy.context.view_layer.update()
    pose = {b.name: b.matrix_basis.copy() for b in rig.pose.bones}
    rig.animation_data.action = None
    return pose


def write_action(rig, name, keys):
    """keys: [(milliseconds, pose, "EASE" | "SNAP")]; SNAP leaves the key at full speed."""
    action = bpy.data.actions.new(name)
    rig.animation_data_create().action = action
    fps = bpy.context.scene.render.fps
    last = {}
    for ms, pose, _ in keys:
        frame = ms * fps / 1000.0
        for bone in rig.pose.bones:
            place, turn, _scale = pose[bone.name].decompose()
            if bone.name in last and last[bone.name].dot(turn) < 0:
                turn.negate()
            last[bone.name] = turn.copy()
            bone.rotation_quaternion = turn
            bone.keyframe_insert("rotation_quaternion", frame=frame)
            if bone.name == "DEF-hips":
                bone.location = place
                bone.keyframe_insert("location", frame=frame)
    for bag in curves(action):
        for curve in bag.fcurves:
            for point, (_, _, ease) in zip(curve.keyframe_points, keys):
                point.interpolation = "LINEAR" if ease == "SNAP" else "SINE"
                point.easing = "EASE_IN_OUT"
    rig.animation_data.action = None
    reset(rig)
    return action
