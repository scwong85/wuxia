"""Builds assets/characters/poses.glb: what people do when nobody fights, for the skeleton of people.glb. No meshes, so it is quick.

Usage: python art/blender/build_poses.py   (needs `pip install bpy`, or run it with Blender's own Python)
A stool is SEAT high, see Person.sit().
"""
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import rig as r  # noqa: E402
from forms import FOOT, key  # noqa: E402

SOURCE = HERE.parent / "source/ual1/AnimationLibrary_Godot_Standard.gltf"
OUT = HERE.parents[1] / "assets/characters/poses.glb"
SEAT = 0.44
EASY = dict(fr=(0.11, 0.02), fl=(-0.11, 0.05), toes=(-14, 14))
HANGS = ((0.22, 0.02, -1), (0.12, 0.16, -1))


def mirror(arm):
    return tuple((-x, y, z) for x, y, z in arm)


def build(rig, idle):
    ready = r.pose_at(rig, idle, 0)

    def k(hands=None, elbows=None, **a):
        """`hands`: where the wrists go, right and left."""
        key(rig, ready, **a)
        pose = Now(rig)
        for side, place in zip((".R", ".L"), hands or ()):
            if place:
                out = 1 if side == ".R" else -1
                pose.reach(side, r.at(*place), r.at(*((elbows[0] * out, *elbows[1:]) if elbows else (0.7 * out, -0.3, -1))))
        pose.update()
        return pose.done()

    def seated(lean=4, nod=6, up=0.0, yaw=0, twist=0, **a):
        return k(**{**dict(hips=(0, 0, SEAT + 0.13 + up), lean=lean, nod=nod, yaw=yaw, twist=twist, fr=(0.13, 0.40), fl=(-0.13, 0.42), toes=(-12, 12)), **a})

    lap = ((0.13, 0.33, 0.66), (-0.13, 0.33, 0.66))
    r.write_action(rig, "sit", [(0, seated(hands=lap), "EASE"), (1600, seated(lean=6, nod=9, up=-0.004, hands=lap), "EASE"), (3200, seated(hands=lap), "EASE")])

    bowl = (-0.10, 0.34, 0.93)
    dips = seated(lean=10, nod=16, hands=((0.06, 0.38, 0.99), bowl), elbows=(1, -0.2, -0.7))
    eats = seated(lean=12, nod=10, hands=((0.05, 0.24, 1.17), bowl), elbows=(1, 0.0, -0.6))
    looks = seated(lean=4, nod=-2, twist=14, hands=((0.20, 0.40, 0.92), bowl), elbows=(1, -0.2, -0.7))
    r.write_action(rig, "eat", [(0, dips, "EASE"), (420, eats, "EASE"), (760, eats, "EASE"), (1200, dips, "EASE"), (1640, eats, "EASE"), (2000, eats, "EASE"),
                                (2500, looks, "EASE"), (4300, looks, "EASE"), (4900, dips, "EASE")])

    table = (-0.20, 0.42, 0.90)
    puts = seated(lean=8, nod=8, hands=((0.20, 0.42, 0.92), table), elbows=(1, -0.2, -0.7))
    drinks = seated(lean=-2, nod=-10, hands=((0.05, 0.22, 1.20), table), elbows=(1, 0.1, -0.4))
    turns = seated(lean=2, nod=0, twist=-22, hands=((0.24, 0.42, 0.93), table), elbows=(1, -0.2, -0.7))
    r.write_action(rig, "drink", [(0, puts, "EASE"), (900, puts, "EASE"), (1500, drinks, "EASE"), (2200, drinks, "EASE"), (2900, puts, "EASE"), (3600, turns, "EASE"),
                                  (5600, turns, "EASE"), (6300, puts, "EASE")])

    line = lambda x, y: seated(lean=14, nod=20, hands=((x, y, 0.94), (-0.20, 0.40, 0.90)), elbows=(1, -0.2, -0.5))
    r.write_action(rig, "write", [(0, line(0.16, 0.46), "EASE"), (500, line(0.13, 0.42), "EASE"), (800, line(0.17, 0.41), "EASE"), (1300, line(0.12, 0.37), "EASE"),
                                  (1700, line(0.05, 0.46), "EASE"), (2200, line(0.02, 0.41), "EASE"), (2600, line(0.05, 0.38), "EASE"), (3300, line(0.16, 0.46), "EASE")])

    def ground(lean, nod):  # cross-legged
        return k(hips=(0, 0, 0.17), lean=lean, nod=nod, fr=(-0.16, 0.24, 0.09), fl=(0.16, 0.34, 0.09), toes=(70, -70), hands=((0.24, 0.24, 0.33), (-0.24, 0.24, 0.33)))
    r.write_action(rig, "sit_floor", [(0, ground(8, 10), "EASE"), (1700, ground(11, 14), "EASE"), (3400, ground(8, 10), "EASE")])

    def standing(low=0.0, **a):
        return k(**{**dict(hips=(0, 0, 0.90 - low), lean=1, **EASY), **a})

    def breathe(name, slow=3400, **a):
        r.write_action(rig, name, [(0, standing(**a), "EASE"), (slow // 2, standing(low=0.006, **{**a, "lean": a.get("lean", 1) + 1.5, "nod": a.get("nod", 0) + 2}), "EASE"), (slow, standing(**a), "EASE")])

    breathe("hands_back", lean=-2, nod=2, hands=((0.05, -0.19, 0.93), (-0.05, -0.17, 0.90)), elbows=(1, -0.8, 0.2))
    breathe("hands_sleeves", nod=3, hands=((0.055, 0.25, 1.04), (-0.055, 0.25, 1.04)), elbows=(1, -0.2, -0.8))
    breathe("arms_folded", lean=-1, nod=2, hands=((-0.13, 0.23, 1.16), (0.13, 0.27, 1.12)), elbows=(1, 0.3, -0.7), fr=(0.13, 0.08), fl=(-0.12, 0.0), toes=(-24, 10))
    breathe("hand_on_hip", nod=0, twist=6, right=HANGS, hands=(None, (-0.19, 0.06, 0.98)), elbows=(1, -0.6, 0.1), fr=(0.12, 0.10), fl=(-0.12, 0.0), toes=(-26, 12))
    # With a weapon in the hand: a short one hangs beside the leg, a long one stands on the ground.
    breathe("hold_low", nod=1, right=HANGS, left=mirror(HANGS), blade=(0.22, 0.55, -0.80))
    breathe("hold_tall", nod=1, right=((0.35, 0.25, -0.9), (0.35, 0.85, 0.25)), left=mirror(HANGS), blade=(0.03, 0.02, 1))

    def tells(right, left, **a):
        return standing(right=right, left=left, **a)
    low, open_, raised = ((0.25, 0.10, -1), (0.0, 0.95, 0.10)), ((0.40, 0.25, -0.9), (0.55, 0.80, 0.25)), ((0.35, 0.30, -0.8), (0.10, 0.70, 0.75))
    r.write_action(rig, "talk", [(0, tells(low, mirror(low)), "EASE"), (500, tells(open_, mirror(low), twist=-8, nod=-3), "EASE"), (1000, tells(open_, mirror(open_), nod=4), "EASE"),
                                 (1600, tells(raised, mirror(low), twist=6, nod=-2), "EASE"), (2100, tells(low, mirror(open_), twist=8), "EASE"), (2700, tells(low, mirror(low)), "EASE"), (3600, tells(low, mirror(low), nod=3), "EASE"), (4000, tells(low, mirror(low)), "EASE")])

    # Gestures of scenes, made with the left hand, because the right one may hold a weapon: low beside the leg, or tall on the ground. See Acting.
    grips = {"": dict(right=HANGS, blade=(0.22, 0.55, -0.80)), "_tall": dict(right=((0.35, 0.25, -0.9), (0.35, 0.85, 0.25)), blade=(0.03, 0.02, 1))}
    rest = mirror(HANGS)
    for tall, grip in grips.items():
        def g(left=rest, **a):
            return standing(**{**grip, "left": left, **a})
        out = ((-0.22, 0.90, 0.02), (-0.05, 1.0, 0.08))
        r.write_action(rig, "point" + tall, [(0, g(), "EASE"), (380, g(out, twist=10, nod=-3), "EASE"), (1500, g(out, twist=12, nod=-2), "EASE"), (2100, g(), "EASE")])
        hold = ((-0.15, 0.45, -0.85), (0.05, 1.0, 0.10))
        r.write_action(rig, "give" + tall, [(0, g(), "EASE"), (450, g(hold, lean=9, nod=8), "EASE"), (1500, g(hold, lean=9, nod=3), "EASE"), (2100, g(), "EASE")])
        up, side = ((-0.75, 0.20, 0.45), (-0.45, 0.10, 1)), ((-0.75, 0.20, 0.45), (0.25, 0.10, 1))
        r.write_action(rig, "wave" + tall, [(0, g(), "EASE"), (320, g(up, nod=-5), "EASE"), (560, g(side, nod=-5), "EASE"), (800, g(up, nod=-5), "EASE"), (1040, g(side, nod=-5), "EASE"),
                                            (1280, g(up, nod=-5), "EASE"), (1750, g(), "EASE")])
        r.write_action(rig, "nod" + tall, [(0, g(), "EASE"), (300, g(nod=16, lean=4), "EASE"), (600, g(nod=-2), "EASE"), (900, g(nod=14, lean=4), "EASE"), (1300, g(), "EASE")])
        r.write_action(rig, "bow" + tall, [(0, g(), "EASE"), (550, g(lean=30, nod=16), "EASE"), (1250, g(lean=30, nod=16), "EASE"), (1900, g(), "EASE")])
        half, wide = ((-0.25, 0.20, -0.95), (-0.05, 0.95, 0.15)), ((-0.40, 0.30, -0.85), (-0.60, 0.75, 0.35))
        r.write_action(rig, "tell" + tall, [(0, g(), "EASE"), (500, g(half, twist=6, nod=-3), "EASE"), (1100, g(wide, nod=4), "EASE"), (1700, g(half, twist=-4, nod=-2), "EASE"), (2500, g(), "EASE"), (3400, g(nod=3), "EASE"), (4000, g(), "EASE")])


class Now(r.Pose):
    """Goes on from the pose that the skeleton has."""

    def __init__(self, rig):
        self.rig = rig


def main():
    rig, body = r.load(SOURCE)
    clip = bpy.data.actions
    r.close_hands(rig, body, clip["Sword_Idle"])
    r.finish_skeleton(rig)
    r.keep_actions({"Idle_Loop": "idle", "Walk_Loop": "walk"})  # walking is as the library has it
    clip["Walk_Loop"].name = "walk"
    build(rig, clip["Idle_Loop"])
    clip.remove(clip["Idle_Loop"])
    bpy.data.objects.remove(body)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format="GLB", export_animation_mode="ACTIONS", export_yup=True,
        export_optimize_animation_size=True, export_optimize_animation_keep_anim_armature=False, export_force_sampling=True)
    print(f"{OUT.name}: {OUT.stat().st_size // 1024} KB, clips {sorted(a.name for a in clip)}")


main()
