"""Key poses for every clip the free library lacks. Times are milliseconds and match data/styles.

Directions and places are (right, forward, up), from the character's own point of view.
"""
import math

from mathutils import Matrix

from rig import Pose, at, pose_at, write_action

FOOT = 0.104  # height of the ankle when the foot is flat
STAND = dict(fr=(0.14, -0.26), fl=(-0.12, 0.26), toes=(-45, 0))
LUNGE = dict(fr=(0.10, 0.56), fl=(-0.14, -0.58, 0.16), toes=(0, 28), heels=(0, 32))
LEFT_LUNGE = dict(fr=(0.16, -0.56, 0.16), fl=(-0.10, 0.52), toes=(-28, 0), heels=(32, 0))


def key(rig, base, hips=(0, 0, 0.84), yaw=0, lean=0, twist=0, right=None, left=None, blade=None,
        fr=(0.14, -0.26), fl=(-0.12, 0.26), toes=(-45, 0), heels=(0, 0), spin=0, nod=0, grip=None, other=None):
    """right and left are (upper arm, forearm) directions. `spin` turns the whole body at the end.
    `grip` is where the right hand goes instead. `other` puts the left hand that far along the weapon."""
    pose = Pose(rig, base)
    pose.hips(at(*hips), yaw=yaw, lean=lean)
    pose.turn("DEF-spine.001", yaw=twist * 0.5, lean=lean * 0.35)
    pose.turn("DEF-spine.003", yaw=twist * 0.5, lean=lean * 0.25)
    pose.turn("DEF-head", yaw=-(yaw + twist) * 0.85, lean=-lean * 1.1 + nod)
    for side, foot, toe, heel in ((".R", fr, toes[0], heels[0]), (".L", fl, toes[1], heels[1])):
        out = 0.35 if side == ".R" else -0.35
        pose.leg(side, at(foot[0], foot[1], foot[2] if len(foot) > 2 else FOOT), toe_yaw=toe, heel=heel, knee=at(out, 1, 0.1))
    for side, arm in ((".R", right), (".L", left)):
        if arm:
            pose.aim("DEF-upper_arm" + side, at(*arm[0]))
            pose.aim("DEF-forearm" + side, at(*arm[1]))
            pose.aim("DEF-hand" + side, at(*arm[1]))
    if grip:
        pose.reach(".R", at(*grip))
    if blade:
        pose.aim_weapon(at(*blade))
    if other is not None:
        pose.reach(".L", pose.head("weapon.R") + at(*blade).normalized() * other)
    if spin:
        bone = rig.pose.bones["DEF-hips"]
        bone.matrix = Matrix.Rotation(math.radians(spin), 4, "Z") @ bone.matrix
        pose.update()
    return pose.done()


def sword_clips(rig, ready):
    k = lambda **a: key(rig, ready, **a)
    behind = ((-0.45, -0.85, 0.12), (-0.25, -0.95, 0.25))
    ahead = ((-0.30, 0.92, 0.05), (0.25, 0.95, 0.15))

    def stab(side=0.0, height=0.0, deep=0.0, twist=16):
        reach = (side, 1.0, height)
        return k(hips=(0, 0.02 + deep, 0.72 - deep * 0.3), yaw=22, lean=12, twist=twist, right=(reach, reach), blade=reach,
                 left=behind, **(LUNGE if deep else dict(fr=(0.10, 0.36), fl=(-0.14, -0.36), toes=(0, 25))))

    def pull(side=0.0):
        return k(hips=(0, -0.06, 0.78), yaw=-24, lean=6, twist=-14, right=((0.45, -0.75, -0.5), (0.05, 0.95, 0.05)),
                 blade=(side, 1, 0.05), left=ahead, fr=(0.10, 0.22), fl=(-0.14, -0.34), toes=(0, 25))

    coil = k(hips=(0.02, -0.16, 0.76), yaw=-38, lean=10, twist=-26, right=((0.45, -0.85, -0.45), (0.10, 0.95, 0.10)),
             blade=(-0.06, 1.0, 0.03), left=ahead, fr=(0.14, -0.34), fl=(-0.10, 0.34), toes=(-55, 0))
    thrust = k(hips=(0, 0.10, 0.66), yaw=26, lean=16, twist=18, right=((0.10, 1, 0.02), (0.02, 1, 0.05)), blade=(0, 1, 0.03),
               left=behind, **LUNGE)
    write_action(rig, "sword_dash_thrust", [(0, ready, "EASE"), (70, coil, "SNAP"), (130, thrust, "EASE"), (250, thrust, "EASE"),
                                            (520, ready, "EASE")])
    write_action(rig, "sword_thrust", [(0, ready, "EASE"), (60, pull(), "SNAP"), (110, stab(deep=0.05), "EASE"),
                                       (200, stab(deep=0.07), "EASE"), (460, ready, "EASE")])

    left_side = k(hips=(0, 0.0, 0.78), yaw=24, lean=8, twist=34, right=((-0.45, 0.75, -0.05), (-0.95, 0.15, 0.10)),
                  blade=(-0.80, -0.5, 0.35), left=((-0.6, 0.1, -0.7), (0.1, 0.8, 0.2)), fr=(0.12, 0.34), fl=(-0.14, -0.32), toes=(0, 25))
    middle = k(hips=(0, 0.06, 0.74), yaw=4, lean=12, twist=6, right=((0.15, 0.95, -0.05), (0.05, 1, 0)), blade=(-0.1, 1, 0),
               left=((-0.8, -0.1, -0.3), (-0.7, 0.3, 0.1)), fr=(0.12, 0.40), fl=(-0.14, -0.36), toes=(0, 25))
    right_side = k(hips=(0, 0.08, 0.74), yaw=-22, lean=10, twist=-30, right=((0.85, 0.40, 0.10), (0.95, 0.15, 0.15)),
                   blade=(0.9, -0.35, 0.30), left=((-0.9, -0.2, 0.0), (-0.8, 0.0, 0.4)), fr=(0.12, 0.40), fl=(-0.14, -0.36), toes=(0, 25))
    write_action(rig, "sword_backcut", [(0, ready, "EASE"), (70, left_side, "SNAP"), (108, middle, "SNAP"), (150, right_side, "EASE"),
                                        (240, right_side, "EASE"), (480, ready, "EASE")])

    raised = k(hips=(-0.03, 0, 0.93), yaw=10, lean=-6, twist=10, right=((0.25, 0.45, 0.85), (0.0, 0.25, 0.95)), blade=(0, -0.35, 1),
               left=((-0.7, 0.4, 0.3), (-0.3, 0.6, 0.6)), fr=(0.08, 0.22, 0.52), fl=(-0.04, 0.0), toes=(0, 15), heels=(35, 0))
    dropped = k(hips=(0, 0.22, 0.66), yaw=14, lean=24, twist=10, right=((0.08, 0.95, -0.10), (0, 0.95, -0.28)), blade=(0, 0.88, -0.48),
                left=((-0.5, -0.8, 0.3), (-0.3, -0.7, 0.6)), **LUNGE)
    write_action(rig, "sword_drop", [(0, ready, "EASE"), (110, raised, "SNAP"), (165, dropped, "EASE"), (260, dropped, "EASE"),
                                     (520, ready, "EASE")])

    write_action(rig, "sword_triple_stab", [
        (0, ready, "EASE"), (60, pull(-0.1), "SNAP"), (100, stab(-0.16, 0.12), "EASE"), (145, pull(0.1), "SNAP"),
        (185, stab(0.16, -0.05), "EASE"), (235, pull(), "SNAP"), (280, stab(0, 0.04, 0.08), "EASE"),
        (370, stab(0, 0.04, 0.10), "EASE"), (620, ready, "EASE")])

    keys = [(0, ready, "EASE")]
    for i in range(7):
        high = 0.30 if i % 2 else -0.28
        keys.append((90 + i * 66, k(hips=(0, 0, 0.74 + 0.10 * (i % 2)), lean=8, right=((0.9, 0.35, high), (1, 0.15, high)),
                                    blade=(0.95, 0.35, high), left=((-0.9, -0.2, 0.2), (-0.95, 0.1, 0.4)), spin=i * 100,
                                    fr=(0.17, 0.05), fl=(-0.17, -0.05), toes=(-10, 10)), "SNAP"))
    last = k(hips=(0, 0.12, 0.68), yaw=10, lean=20, right=((0.1, 0.95, -0.2), (0, 0.9, -0.35)), blade=(0, 0.9, -0.4), left=behind,
             spin=720, **LUNGE)
    turned = k(hips=(0, 0, 0.84), spin=720, right=((0.5, -0.1, -0.8), (0.1, 0.9, 0.1)), blade=(-0.2, 1, 0.2), left=ahead)
    write_action(rig, "sword_flurry", [*keys, (580, last, "EASE"), (700, last, "EASE"), (940, turned, "EASE")])

    def sheathed(low):
        return k(hips=(0, -0.10, low), yaw=30, lean=20, twist=34, right=((-0.35, 0.70, -0.60), (-0.95, 0.0, -0.25)),
                 blade=(-0.25, -0.95, -0.12), left=((-0.5, -0.1, -0.8), (0.1, 0.75, -0.3)), fr=(0.10, 0.36), fl=(-0.16, -0.44),
                 toes=(0, 35), nod=10)
    open_cut = k(hips=(0, 0.16, 0.62), yaw=0, lean=14, right=((0.1, 1, 0), (0, 1, 0)), blade=(-0.15, 1, 0),
                 left=((-0.9, -0.3, 0.0), (-0.9, -0.2, 0.2)), **LUNGE)
    after = k(hips=(0, 0.22, 0.62), yaw=-26, lean=12, twist=-34, right=((0.9, 0.3, 0.12), (0.95, 0.0, 0.2)), blade=(0.85, -0.5, 0.2),
              left=((-0.9, -0.3, 0.1), (-0.8, -0.3, 0.4)), **LUNGE)
    write_action(rig, "sword_ultimate", [(0, ready, "EASE"), (170, sheathed(0.68), "EASE"), (520, sheathed(0.63), "SNAP"),
                                         (565, open_cut, "SNAP"), (615, after, "EASE"), (1000, after, "EASE"), (1350, ready, "EASE")])

    guard = k(hips=(0, -0.05, 0.78), yaw=8, lean=2, right=((0.15, 0.80, 0.05), (-0.45, 0.55, 0.60)), blade=(-0.70, 0.10, 0.70),
              left=((-0.3, 0.75, -0.3), (0.45, 0.6, 0.5)), **STAND)
    write_action(rig, "sword_parry", [(0, ready, "SNAP"), (35, guard, "EASE"), (200, guard, "EASE"), (400, ready, "EASE")])


def fist_clips(rig, plain):
    guard_l, guard_r = ((-0.25, 0.70, -0.45), (0.20, 0.75, 0.60)), ((0.35, 0.10, -0.90), (-0.15, 0.85, 0.45))
    fist_ready = key(rig, plain, hips=(0, -0.03, 0.82), yaw=-22, lean=6, right=guard_r, left=guard_l, **STAND)
    k = lambda **a: key(rig, fist_ready, **a)
    breath = k(hips=(0, -0.03, 0.805), yaw=-22, lean=8, right=guard_r, left=((-0.25, 0.68, -0.50), (0.20, 0.78, 0.55)), **STAND)
    write_action(rig, "fist_idle", [(0, fist_ready, "EASE"), (800, breath, "EASE"), (1600, fist_ready, "EASE")])
    waist = ((0.45, -0.75, -0.55), (0.05, 0.95, 0.10))
    waist_l = ((-0.45, -0.75, -0.55), (-0.05, 0.95, 0.10))

    dip = k(hips=(0, 0, 0.68), yaw=-36, lean=18, twist=-16, right=((0.45, -0.35, -0.80), (0.05, 0.85, -0.35)), left=guard_l, **STAND)
    rise = k(hips=(0, 0.16, 0.93), yaw=34, lean=-10, twist=24, right=((0.08, 0.80, 0.45), (0, 0.25, 0.97)), left=waist_l,
             fr=(0.10, 0.10), fl=(-0.12, 0.16), toes=(0, 10), heels=(25, 20))
    write_action(rig, "fist_uppercut", [(0, fist_ready, "EASE"), (80, dip, "SNAP"), (135, rise, "EASE"), (230, rise, "EASE"),
                                        (500, fist_ready, "EASE")])

    gather = k(hips=(0, -0.12, 0.74), yaw=-10, lean=-4, right=((0.45, -0.1, -0.85), (-0.45, 0.55, 0.65)),
               left=((-0.45, -0.1, -0.85), (0.45, 0.55, 0.65)), fr=(0.14, 0.10), fl=(-0.14, -0.40), toes=(0, 25))
    push = k(hips=(0, 0.16, 0.64), lean=14, right=((0.22, 1, 0.0), (0.06, 1, 0.12)), left=((-0.22, 1, 0.0), (-0.06, 1, 0.12)), **LUNGE)
    write_action(rig, "fist_open_gate", [(0, fist_ready, "EASE"), (105, gather, "SNAP"), (160, push, "EASE"), (270, push, "EASE"),
                                         (560, fist_ready, "EASE")])

    fold_l = ((-0.05, 0.75, -0.55), (0.55, -0.35, 0.65))
    load = k(hips=(0, -0.18, 0.72), yaw=-55, lean=8, right=waist, left=fold_l, **STAND)
    ram = k(hips=(0, 0.22, 0.66), yaw=-72, lean=0, twist=-12, right=((0.6, -0.7, -0.3), (0.3, -0.8, -0.3)),
            left=((-0.02, 0.98, 0.05), (0.60, -0.45, 0.50)), **LEFT_LUNGE)
    write_action(rig, "fist_ram", [(0, fist_ready, "EASE"), (90, load, "SNAP"), (150, ram, "EASE"), (260, ram, "EASE"),
                                   (560, fist_ready, "EASE")])

    over = k(hips=(0, -0.04, 0.94), lean=-16, right=((0.35, 0.05, 0.95), (-0.25, -0.35, 0.9)), left=((-0.35, 0.05, 0.95), (0.25, -0.35, 0.9)),
             fr=(0.14, 0.16), fl=(-0.14, -0.14), toes=(0, 10), heels=(20, 20))
    slam = k(hips=(0, 0.10, 0.50), lean=46, right=((0.15, 0.80, -0.60), (-0.05, 0.60, -0.80)), left=((-0.15, 0.80, -0.60), (0.05, 0.60, -0.80)),
             fr=(0.18, 0.42), fl=(-0.18, -0.36, 0.16), toes=(0, 15), heels=(0, 30))
    write_action(rig, "fist_slam", [(0, fist_ready, "EASE"), (170, over, "SNAP"), (235, slam, "EASE"), (370, slam, "EASE"),
                                    (720, fist_ready, "EASE")])

    def punch(is_right, deep=0.0, high=0.05):
        sign = 1 if is_right else -1
        hit = ((0.10 * sign, 1, high), (-0.04 * sign, 1, high))
        feet = LUNGE if deep else dict(fr=(0.15, -0.30), fl=(-0.12, 0.34), toes=(-30, 0))
        return k(hips=(0, 0.06 + deep, 0.74 - deep * 0.6), yaw=30 * sign, lean=12, twist=20 * sign, right=hit if is_right else waist,
                 left=waist_l if is_right else hit, **feet)
    wind = k(hips=(0, -0.14, 0.72), yaw=-48, lean=4, twist=-26, right=((0.5, -0.85, -0.2), (0.2, 0.7, 0.3)), left=guard_l, **STAND)
    write_action(rig, "fist_barrage", [
        (0, fist_ready, "SNAP"), (65, punch(True), "SNAP"), (135, punch(False, high=0.12), "SNAP"), (205, punch(True, high=-0.08), "SNAP"),
        (275, punch(False), "EASE"), (400, wind, "SNAP"), (450, punch(True, 0.10), "EASE"), (570, punch(True, 0.12), "EASE"),
        (860, fist_ready, "EASE")])

    crouch = k(hips=(0, -0.05, 0.52), lean=26, right=((0.7, -0.5, -0.5), (0.5, 0.0, -0.8)), left=((-0.7, -0.5, -0.5), (-0.5, 0.0, -0.8)),
               fr=(0.18, 0.05), fl=(-0.18, -0.05), toes=(-20, 20))
    air = lambda up: k(hips=(0, 0.05, up), lean=-14, right=((0.35, -0.1, 0.95), (-0.1, -0.3, 0.9)), left=((-0.8, 0.5, 0.2), (-0.3, 0.9, 0.3)),
                       fr=(0.12, 0.10, up - 0.42), fl=(-0.12, -0.30, up - 0.62), toes=(0, 0), heels=(30, 60))
    crash = k(hips=(0, 0.10, 0.44), lean=50, yaw=14, right=((0.10, 0.70, -0.70), (0, 0.35, -0.95)), left=((-0.6, -0.7, 0.4), (-0.4, -0.8, 0.5)),
              fr=(0.20, 0.44), fl=(-0.18, -0.38, 0.17), toes=(0, 20), heels=(0, 34))
    write_action(rig, "fist_ultimate", [(0, fist_ready, "EASE"), (190, crouch, "EASE"), (380, air(1.72), "EASE"), (500, air(1.80), "SNAP"),
                                        (580, crash, "EASE"), (950, crash, "EASE"), (1350, fist_ready, "EASE")])

    ward = k(hips=(0, -0.06, 0.76), yaw=14, lean=2, twist=16, right=waist, left=((-0.15, 0.85, -0.10), (0.30, 0.30, 0.90)), **STAND)
    write_action(rig, "fist_parry", [(0, fist_ready, "SNAP"), (35, ward, "EASE"), (200, ward, "EASE"), (400, fist_ready, "EASE")])


def way(azimuth, height=0.0):
    """A direction: 0 is ahead, 90 to the right, -90 to the left."""
    a = math.radians(azimuth)
    return (math.sin(a), math.cos(a), height)


def swing(k, azimuth, height=0.0, lag=0.0, low=0.76, ahead=0.0, lean=8, spin=0, feet=None, arm=0.0, **more):
    """The body behind a one-handed cut whose blade points to `azimuth`. Hips, chest and the free hand go along.
    `lag` lets the blade trail behind the hand, `arm` raises the hand above the blade."""
    reach = max(-125, min(125, azimuth - lag))
    feet = feet or dict(fr=(0.13, 0.36), fl=(-0.15, -0.34), toes=(0, 28), heels=(0, 14))
    pose = dict(hips=(0, ahead, low), yaw=-reach * 0.22, twist=-reach * 0.30, lean=lean, spin=spin,
                right=(way(reach * 0.75 + 8, height * 0.6 + arm - 0.15), way(reach * 0.95, height * 0.8 + arm * 0.5)), blade=way(azimuth, height),
                left=(way(-reach * 0.4 - 100, 0.05), way(-reach * 0.4 - 80, 0.35)))
    return k(**{**pose, **feet, **more})


def cloud_clips(rig, ready):
    """裁云剑法: wide, round cuts that never stop at the end but roll into the next."""
    k = lambda **a: key(rig, ready, **a)
    fingers = ((-0.25, 0.92, 0.10), (0.05, 0.95, 0.30))
    low = dict(right=((0.70, -0.45, -0.55), (0.75, -0.35, -0.25)), blade=(0.45, -0.75, -0.30), left=fingers)
    idle = k(hips=(0, -0.04, 0.77), yaw=-26, lean=4, fr=(0.18, -0.32), fl=(-0.10, 0.34), toes=(-60, 0), **low)
    breath = k(hips=(0, -0.04, 0.755), yaw=-29, lean=5, fr=(0.18, -0.32), fl=(-0.10, 0.34), toes=(-60, 0),
               right=((0.72, -0.45, -0.50), (0.78, -0.35, -0.18)), blade=(0.48, -0.75, -0.20), left=fingers)
    write_action(rig, "cloud_idle", [(0, idle, "EASE"), (950, breath, "EASE"), (1900, idle, "EASE")])
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **a)
    write_action(rig, "cloud_sweep", [(0, s(135, -0.35, lag=30), "SNAP"), (75, s(70, -0.10, lag=25, ahead=0.06), "SNAP"),
                                      (120, s(-10, 0.12, lag=15, ahead=0.12, low=0.72), "SNAP"), (165, s(-100, 0.30, ahead=0.12), "EASE"),
                                      (260, s(-135, 0.42, ahead=0.10, low=0.78), "EASE"), (560, idle, "EASE")])
    write_action(rig, "cloud_back", [(0, s(-135, 0.42), "SNAP"), (75, s(-75, 0.30, lag=-25), "SNAP"), (120, s(10, 0.05, lag=-15, ahead=0.12, low=0.70), "SNAP"),
                                     (170, s(105, -0.12, ahead=0.12, low=0.72), "EASE"), (270, s(135, -0.20, ahead=0.10), "EASE"), (560, idle, "EASE")])
    turn = [(0, s(120, -0.1, lag=20), "SNAP")]
    narrow = dict(fr=(0.15, 0.10), fl=(-0.15, -0.10), toes=(-10, 15), heels=(10, 20))
    for i in range(1, 6):
        turn.append((40 + i * 42, s(80, 0.10 + 0.04 * i, lag=25, spin=i * 72, feet=narrow, low=0.80), "SNAP"))
    turn += [(300, s(-60, 0.25, spin=360, ahead=0.12, low=0.70), "EASE"), (390, s(-95, 0.30, spin=360, ahead=0.12, low=0.71), "EASE"),
             (680, k(hips=(0, -0.04, 0.77), yaw=-26, lean=4, fr=(0.18, -0.32), fl=(-0.10, 0.34), toes=(-60, 0), spin=360, **low), "EASE")]
    write_action(rig, "cloud_turn", turn)
    drawn = k(hips=(0, -0.20, 0.70), yaw=-50, lean=10, twist=-30, right=((0.75, -0.65, -0.1), (0.35, -0.9, 0.1)), blade=(0.2, -1, 0.1), left=fingers,
              fr=(0.16, -0.36), fl=(-0.10, 0.36), toes=(-60, 0))
    write_action(rig, "cloud_line", [(0, idle, "EASE"), (90, drawn, "SNAP"), (130, s(75, 0, lag=20, ahead=0.12, low=0.64, feet=LUNGE), "SNAP"),
                                     (165, s(0, 0, lag=10, ahead=0.20, low=0.62, feet=LUNGE), "SNAP"), (205, s(-95, 0.05, ahead=0.20, low=0.62, feet=LUNGE), "EASE"),
                                     (330, s(-118, 0.10, ahead=0.18, low=0.64, feet=LUNGE), "EASE"), (620, idle, "EASE")])
    crouch = k(hips=(0, -0.02, 0.58), yaw=20, lean=26, twist=20, right=((-0.25, 0.6, -0.75), (-0.5, 0.3, -0.8)), blade=(-0.6, 0.1, -0.8),
               left=((0.2, 0.6, -0.75), (0.5, 0.4, -0.7)), fr=(0.14, 0.30), fl=(-0.16, -0.36), toes=(0, 30), heels=(0, 20))
    parted = k(hips=(0, 0.06, 0.94), yaw=-6, lean=-12, right=((0.45, 0.35, 0.85), (0.35, 0.10, 0.95)), blade=(0.25, -0.1, 1),
               left=((-0.5, 0.4, 0.75), (-0.4, 0.2, 0.9)), fr=(0.12, 0.16), fl=(-0.12, -0.12), toes=(0, 15), heels=(22, 26))
    wide = k(hips=(0, 0.14, 0.66), lean=16, right=((0.95, 0.35, 0.0), (0.97, 0.2, -0.1)), blade=(0.95, 0.25, -0.35),
             left=((-0.95, 0.35, 0.0), (-0.97, 0.2, 0.0)), **LUNGE)
    write_action(rig, "cloud_open", [(0, idle, "EASE"), (100, crouch, "SNAP"), (170, parted, "EASE"), (300, parted, "SNAP"), (365, wide, "EASE"),
                                     (480, wide, "EASE"), (780, idle, "EASE")])
    roll = [(0, idle, "EASE"), (90, s(120, 0.1, lag=20), "SNAP")]
    for i in range(1, 11):
        roll.append((90 + i * 44, s(85 - i * 3, 0.25 - 0.05 * i, lag=30, spin=i * 72, feet=narrow, low=0.80 - 0.012 * i), "SNAP"))
    roll += [(590, s(-40, -0.25, spin=720, ahead=0.05, low=0.64), "EASE"), (700, s(-70, -0.30, spin=720, ahead=0.05, low=0.64), "EASE"),
             (980, k(hips=(0, -0.04, 0.77), yaw=-26, lean=4, fr=(0.18, -0.32), fl=(-0.10, 0.34), toes=(-60, 0), spin=720, **low), "EASE")]
    write_action(rig, "cloud_gather", roll)
    layers = [(0, idle, "EASE")]
    for i in range(5):
        side = 1 if i % 2 == 0 else -1
        high = 0.05 + 0.10 * i
        step = dict(fr=(0.12, 0.34 * side), fl=(-0.14, -0.34 * side), toes=(0, 20), heels=(0 if side > 0 else 20, 20 if side > 0 else 0))
        layers += [(70 + i * 105, s(110 * side, high, lag=20 * side, feet=step), "SNAP"), (105 + i * 105, s(0, high, feet=step, ahead=0.08, low=0.73), "SNAP")]
    layers += [(630, s(-115, 0.55, ahead=0.12), "EASE"), (740, s(-130, 0.6, ahead=0.12), "EASE"), (1050, idle, "EASE")]
    write_action(rig, "cloud_layers", layers)
    still = k(hips=(0, 0, 0.90), yaw=-10, right=((0.35, 0.25, 0.90), (0.05, 0.2, 0.97)), blade=(-0.05, 0.05, 1), left=((-0.3, 0.7, 0.2), (0.35, 0.6, 0.6)),
              fr=(0.10, 0.02), fl=(-0.10, 0.0), toes=(-15, 10))
    moon = [(0, idle, "EASE"), (220, still, "EASE"), (470, still, "SNAP")]
    for i in range(1, 9):
        moon.append((470 + i * 34, s(90, 0.0 + 0.03 * i, lag=15, spin=i * 90, feet=narrow, low=0.74), "SNAP"))
    after = k(hips=(0, 0.05, 0.72), yaw=-20, lean=6, right=((0.9, -0.1, -0.2), (0.85, -0.3, -0.25)), blade=(0.7, -0.6, -0.35), left=fingers, spin=720,
              fr=(0.16, -0.36), fl=(-0.12, 0.38), toes=(-50, 0))
    moon += [(790, after, "EASE"), (1200, after, "EASE"),
             (1500, k(hips=(0, -0.04, 0.77), yaw=-26, lean=4, fr=(0.18, -0.32), fl=(-0.10, 0.34), toes=(-60, 0), spin=720, **low), "EASE")]
    write_action(rig, "cloud_moon", moon)


def body_clips(rig, ready):
    k = lambda **a: key(rig, ready, **a)
    trail = dict(right=((0.35, -0.85, -0.25), (0.15, -0.95, 0.0)), left=((-0.35, -0.85, -0.25), (-0.15, -0.95, 0.1)))
    slip = k(hips=(0, 0.12, 0.62), lean=34, blade=(0.2, -1, 0.1), fr=(0.08, 0.50), fl=(-0.10, -0.62, 0.22), toes=(0, 0), heels=(0, 50), **trail)
    write_action(rig, "dodge", [(0, ready, "SNAP"), (45, slip, "EASE"), (230, slip, "EASE"), (380, ready, "EASE")])
    bent = k(hips=(0, -0.22, 0.78), lean=-26, right=((0.5, 0.75, 0.1), (0.3, 0.9, -0.1)), left=((-0.5, 0.75, 0.1), (-0.3, 0.9, -0.1)),
             fr=(0.14, -0.42), fl=(-0.14, 0.22), toes=(-30, 0), nod=30)
    write_action(rig, "stagger", [(0, ready, "SNAP"), (50, bent, "EASE"), (300, bent, "EASE"), (620, ready, "EASE")])

    def kneel(lean, nod):
        return k(hips=(0, -0.02, 0.50), lean=lean, right=((0.35, 0.25, -0.9), (0.15, 0.5, -0.85)), blade=(0.1, 0.8, -0.6),
                 left=((-0.3, 0.45, -0.8), (0.05, 0.5, -0.85)), fr=(0.16, -0.42, 0.16), fl=(-0.14, 0.30), toes=(-10, 0), heels=(55, 0), nod=nod)
    write_action(rig, "broken", [(0, ready, "SNAP"), (90, bent, "EASE"), (300, kneel(30, 44), "EASE"), (1100, kneel(24, 36), "EASE"),
                                 (1900, kneel(31, 44), "EASE"), (2700, kneel(26, 38), "EASE")])


def build(rig, sword_idle, idle):
    ready = pose_at(rig, sword_idle, 0)
    sword_clips(rig, ready)
    fist_clips(rig, pose_at(rig, idle, 0))
    cloud_clips(rig, ready)
    body_clips(rig, ready)
