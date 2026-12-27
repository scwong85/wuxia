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


def two_hands(k, grip, blade, other=0.55, low=0.76, ahead=0.0, lean=8, turn=0, spin=0, feet=None, **more):
    """Both hands on the weapon: the right one at `grip`, the left one `other` metres along it. `turn` twists hips and chest."""
    feet = feet or dict(fr=(0.14, -0.34), fl=(-0.13, 0.36), toes=(-45, 0), heels=(10, 0))
    return k(**{**dict(hips=(0, ahead, low), yaw=turn * 0.45, twist=turn * 0.55, lean=lean, spin=spin, grip=grip, blade=blade, other=other), **feet, **more})


def sabre_clips(rig, ready):
    """断江刀法: gather, one cut, a long follow-through."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **{**dict(other=-0.15), **a})
    front = dict(fr=(0.13, 0.46), fl=(-0.15, -0.44, 0.13), toes=(0, 28), heels=(0, 20))
    idle = h((0.24, 0.10, 1.16), (0.35, -0.55, 0.75), turn=-24, low=0.78)
    calm = h((0.24, 0.10, 1.14), (0.36, -0.58, 0.72), turn=-26, low=0.765)
    write_action(rig, "sabre_idle", [(0, idle, "EASE"), (1000, calm, "EASE"), (2000, idle, "EASE")])
    high = h((0.16, 0.05, 1.72), (0.15, -0.8, 0.55), turn=-22, lean=-8, low=0.86, feet=dict(fr=(0.12, -0.22), fl=(-0.12, 0.30), toes=(-40, 0), heels=(18, 0)))
    mid = h((0.05, 0.52, 1.36), (0, 0.75, 0.65), turn=6, lean=12, ahead=0.12, low=0.74, feet=front)
    down = h((-0.02, 0.46, 0.86), (-0.10, 0.92, -0.38), turn=14, lean=26, ahead=0.16, low=0.66, feet=front)
    write_action(rig, "sabre_chop", [(0, idle, "EASE"), (105, high, "SNAP"), (150, mid, "SNAP"), (185, down, "EASE"), (320, down, "EASE"), (720, idle, "EASE")])
    right = h((0.46, 0.06, 1.12), (0.75, -0.65, 0.12), turn=-52, low=0.72)
    centre = h((0.12, 0.52, 1.12), (0.25, 1, 0), turn=0, lean=12, ahead=0.10, low=0.70, feet=front)
    left = h((-0.34, 0.30, 1.16), (-0.90, -0.30, 0.18), turn=46, lean=10, ahead=0.12, low=0.70, feet=front)
    write_action(rig, "sabre_side", [(0, idle, "EASE"), (90, right, "SNAP"), (130, centre, "SNAP"), (175, left, "EASE"), (310, left, "EASE"), (700, idle, "EASE")])
    write_action(rig, "sabre_back", [(0, idle, "EASE"), (95, left, "SNAP"), (135, centre, "SNAP"), (180, right, "EASE"), (320, right, "EASE"), (680, idle, "EASE")])
    wide = [(0, idle, "EASE"), (300, h((0.44, -0.02, 1.06), (0.45, -0.88, -0.05), turn=-66, low=0.62, lean=14), "EASE"),
            (380, h((0.44, -0.02, 1.04), (0.45, -0.88, -0.05), turn=-68, low=0.60, lean=15), "SNAP"),
            (425, h((0.14, 0.52, 1.02), (0.25, 1, 0), turn=0, lean=16, ahead=0.18, low=0.60, feet=LUNGE), "SNAP"),
            (475, h((-0.36, 0.26, 1.06), (-0.92, -0.35, 0.05), turn=56, lean=12, ahead=0.20, low=0.60, feet=LUNGE), "EASE")]
    write_action(rig, "sabre_boat", [*wide, (640, wide[-1][1], "EASE"), (1050, idle, "EASE")])
    low = h((0.30, 0.10, 0.70), (0.45, -0.55, -0.62), turn=-40, low=0.56, lean=24)
    risen = h((0.02, 0.36, 1.74), (-0.15, 0.25, 0.95), turn=20, lean=-10, ahead=0.12, low=0.92, feet=dict(fr=(0.12, 0.30), fl=(-0.13, -0.16), toes=(0, 15), heels=(10, 32)))
    write_action(rig, "sabre_rise", [(0, idle, "EASE"), (190, low, "SNAP"), (235, h((0.10, 0.55, 1.05), (0.1, 0.9, -0.1), turn=-4, ahead=0.1, low=0.70, feet=front), "SNAP"),
                                     (280, risen, "EASE"), (430, risen, "EASE"), (820, idle, "EASE")])
    air = h((0.10, 0.02, 2.30), (0.05, -0.75, 0.65), turn=-10, lean=-14, low=1.42, ahead=0.05, feet=dict(fr=(0.14, -0.05, 0.86), fl=(-0.14, 0.26, 1.02), toes=(-10, 0), heels=(60, 20)))
    split = h((0.0, 0.50, 0.70), (0, 0.90, -0.42), lean=38, low=0.52, ahead=0.16, feet=dict(fr=(0.17, 0.44), fl=(-0.17, -0.38, 0.16), toes=(0, 15), heels=(0, 32)))
    write_action(rig, "sabre_leap", [(0, idle, "EASE"), (90, low, "EASE"), (240, air, "EASE"), (330, air, "SNAP"), (395, split, "EASE"), (580, split, "EASE"), (980, idle, "EASE")])
    held_up = h((0.10, 0.02, 1.80), (0.0, -0.45, 0.9), turn=-14, lean=-10, low=0.90, feet=dict(fr=(0.15, -0.24), fl=(-0.13, 0.26), toes=(-40, 0)))
    write_action(rig, "sabre_river", [(0, idle, "EASE"), (280, low, "EASE"), (560, held_up, "EASE"), (760, held_up, "SNAP"), (800, mid, "SNAP"), (840, split, "EASE"),
                                      (1250, split, "EASE"), (1650, idle, "EASE")])
    guard = h((0.30, 0.34, 1.12), (-0.55, 0.20, 0.80), turn=-10, lean=2)
    write_action(rig, "sabre_parry", [(0, idle, "SNAP"), (35, guard, "EASE"), (210, guard, "EASE"), (420, idle, "EASE")])


def pole_clips(rig, ready):
    """破阵枪法: the point goes far ahead and comes straight back."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **a)
    front = dict(fr=(0.13, -0.56, 0.15), fl=(-0.12, 0.52), toes=(-25, 0), heels=(32, 0))
    idle = h((0.26, -0.16, 1.02), (-0.16, 1, 0.12), turn=-40)
    calm = h((0.26, -0.16, 1.00), (-0.16, 1, 0.15), turn=-42, low=0.745)
    write_action(rig, "spear_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])

    def stab(height=0.0, deep=0.0, side=0.0):
        return h((0.12 + side * 0.2, 0.42 + deep, 1.16 + height * 0.3), (side - 0.04, 1, height), turn=-6, lean=14, ahead=0.12 + deep, low=0.70 - deep * 0.3, other=0.36, feet=front)

    def pull(height=0.0, side=0.0):
        return h((0.30, -0.34, 1.05), (side - 0.10, 1, height), turn=-52, lean=2, ahead=-0.08, low=0.75, other=0.62)
    home = h((0.22, 0.10, 1.08), (-0.10, 1, 0.08), turn=-26, ahead=0.04)  # keeps the point ahead on the way back
    write_action(rig, "spear_thrust", [(0, idle, "EASE"), (62, pull(), "SNAP"), (105, stab(), "EASE"), (190, stab(0, 0.03), "EASE"), (310, home, "EASE"), (460, idle, "EASE")])
    write_action(rig, "spear_double", [(0, idle, "EASE"), (60, pull(0.1), "SNAP"), (98, stab(0.16), "EASE"), (165, pull(-0.1), "SNAP"), (205, stab(-0.12, 0.04), "EASE"),
                                       (290, stab(-0.12, 0.05), "EASE"), (420, home, "EASE"), (560, idle, "EASE")])
    r = h((0.42, 0.02, 1.05), (0.95, 0.05, -0.06), turn=-56, low=0.70)
    c = h((0.16, 0.36, 1.06), (0.1, 1, -0.05), turn=-6, lean=12, low=0.68, ahead=0.06, feet=front)
    l = h((-0.12, 0.30, 1.08), (-0.95, 0.10, 0.05), turn=44, low=0.70, other=0.40, ahead=0.08, feet=front)
    write_action(rig, "spear_sweep", [(0, idle, "EASE"), (85, r, "SNAP"), (130, c, "SNAP"), (180, l, "EASE"), (300, l, "EASE"), (640, idle, "EASE")])
    dip = h((0.22, 0.05, 0.92), (0, 0.85, -0.52), turn=-26, lean=24, low=0.60)
    lift = h((0.10, 0.22, 1.22), (0, 0.45, 0.9), turn=4, lean=-10, low=0.88, ahead=0.12, other=0.50, feet=dict(fr=(0.12, -0.22), fl=(-0.12, 0.34), toes=(-20, 0), heels=(26, 0)))
    write_action(rig, "spear_lift", [(0, idle, "EASE"), (125, dip, "SNAP"), (185, lift, "EASE"), (320, lift, "EASE"), (650, idle, "EASE")])
    ring = [(0, idle, "EASE"), (110, r, "SNAP")]
    close = dict(fr=(0.16, -0.08), fl=(-0.16, 0.10), toes=(-15, 10), heels=(12, 12))
    for i in range(1, 6):
        ring.append((110 + i * 46, h((0.34, 0.16, 1.02), (0.85, 0.5, -0.12), turn=-30, low=0.68, spin=i * 72, feet=close), "SNAP"))
    planted = h((0.20, 0.10, 0.96), (-0.1, 1, 0.24), turn=-34, low=0.62, spin=360)
    write_action(rig, "spear_wall", [*ring, (400, planted, "EASE"), (560, planted, "EASE"), (860, h((0.26, -0.16, 1.02), (-0.16, 1, 0.12), turn=-40, spin=360), "EASE")])
    many = [(0, idle, "EASE")]
    for i in range(6):
        height, side = (0.14, -0.08, 0.05)[i % 3], (-0.10, 0.10, 0.0)[i % 3]
        many += [(60 + i * 82, pull(height, side), "SNAP"), (94 + i * 82, stab(height, 0.02 * i, side), "SNAP")]
    many += [(600, pull(), "SNAP"), (645, stab(0.02, 0.14), "EASE"), (760, stab(0.02, 0.15), "EASE"), (900, home, "EASE"), (1050, idle, "EASE")]
    write_action(rig, "spear_flurry", many)
    couch = h((0.24, -0.30, 1.00), (-0.06, 1, 0.02), turn=-40, lean=22, low=0.60, other=0.60)
    charge = h((0.12, 0.30, 1.04), (-0.02, 1, 0.0), turn=-10, lean=34, low=0.60, ahead=0.22, other=0.42,
               feet=dict(fr=(0.10, -0.72, 0.30), fl=(-0.10, 0.46), toes=(0, 0), heels=(60, 0)))
    write_action(rig, "spear_charge", [(0, idle, "EASE"), (300, couch, "EASE"), (420, couch, "SNAP"), (470, charge, "EASE"), (760, charge, "EASE"), (950, stab(0, 0.1), "EASE"), (1150, home, "EASE"),
                                       (1350, idle, "EASE")])
    guard = h((0.30, 0.22, 0.86), (-0.30, 0.25, 0.92), turn=-20, lean=0, other=0.62)
    write_action(rig, "spear_parry", [(0, idle, "SNAP"), (35, guard, "EASE"), (200, guard, "EASE"), (420, idle, "EASE")])


def dagger_clips(rig, ready):
    """藏锋匕法: low, sideways, and always closer than expected."""
    k = lambda **a: key(rig, ready, **a)
    hide = ((-0.35, 0.80, -0.25), (0.35, 0.85, 0.10))
    base = dict(hips=(0, -0.04, 0.68), yaw=-34, lean=16, right=((0.45, 0.05, -0.85), (0.10, 0.85, 0.10)), blade=(-0.45, 0.65, 0.35), left=hide,
                fr=(0.18, -0.30), fl=(-0.12, 0.34), toes=(-50, 0))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.04, 0.665), "yaw": -37, "blade": (-0.40, 0.65, 0.42)})
    write_action(rig, "dagger_idle", [(0, idle, "EASE"), (700, calm, "EASE"), (1400, idle, "EASE")])
    step = dict(fr=(0.12, 0.42), fl=(-0.14, -0.38, 0.13), toes=(0, 25), heels=(0, 22))

    def stab(height=0.0, side=0.0, deep=0.0):
        reach = (side, 1, height)
        return k(hips=(0, 0.10 + deep, 0.66), yaw=30, twist=22, lean=16, right=(reach, reach), blade=reach, left=((-0.5, -0.7, -0.2), (-0.1, -0.2, 0.9)), **step)

    def cut(azimuth, height=0.0, **a):
        return swing(k, azimuth, height, **{**dict(low=0.66, ahead=0.08, lean=14), **a})
    pulled = k(hips=(0, -0.02, 0.68), yaw=-34, twist=-18, lean=12, right=((0.5, -0.75, -0.4), (0.1, 0.9, 0.1)), blade=(0, 1, 0.1), left=hide, **step)
    write_action(rig, "dagger_stab", [(0, idle, "EASE"), (45, pulled, "SNAP"), (80, stab(0.05), "EASE"), (150, stab(0.05), "EASE"), (360, idle, "EASE")])
    write_action(rig, "dagger_slash", [(0, idle, "EASE"), (50, cut(-110, 0.2), "SNAP"), (80, cut(0, 0.1), "SNAP"), (110, cut(105, 0.05), "EASE"), (190, cut(120, 0), "EASE"),
                                       (400, idle, "EASE")])
    write_action(rig, "dagger_cross", [(0, idle, "EASE"), (50, cut(110, 0.3), "SNAP"), (85, cut(0, 0), "SNAP"), (118, cut(-105, -0.2), "EASE"), (165, cut(-110, 0.1), "SNAP"),
                                       (200, cut(0, 0.1), "SNAP"), (235, cut(110, 0.25), "EASE"), (330, cut(118, 0.3), "EASE"), (560, idle, "EASE")])
    close = dict(fr=(0.15, 0.08), fl=(-0.15, -0.08), toes=(-10, 15), heels=(20, 20))
    whirl = [(0, idle, "EASE"), (50, cut(110, 0), "SNAP")]
    whirl += [(50 + i * 36, cut(95, 0.05 * (i % 2), spin=i * 72, feet=close, low=0.62), "SNAP") for i in range(1, 6)]
    back = {**base, "spin": 360}
    write_action(rig, "dagger_spin", [*whirl, (330, cut(110, 0.1, spin=360), "EASE"), (520, k(**back), "EASE")])
    many = [(0, idle, "EASE")]
    for i in range(7):
        many += [(45 + i * 66, pulled, "SNAP"), (74 + i * 66, stab((0.22, -0.18, 0.05)[i % 3], (-0.15, 0.12, 0)[i % 3]), "SNAP")]
    many += [(560, pulled, "SNAP"), (600, stab(0.02, 0, 0.12), "EASE"), (720, stab(0.02, 0, 0.12), "EASE"), (960, idle, "EASE")]
    write_action(rig, "dagger_flurry", many)
    coil = k(hips=(0, -0.12, 0.52), yaw=-44, lean=34, twist=-10, right=((0.6, -0.7, -0.4), (0.4, -0.8, -0.1)), blade=(0.3, -0.9, 0.1), left=hide,
             fr=(0.16, -0.38), fl=(-0.12, 0.30), toes=(-50, 0), heels=(20, 0))
    rush = k(hips=(0, 0.16, 0.56), yaw=20, lean=42, twist=20, right=((0.35, 0.9, -0.1), (-0.2, 1, 0)), blade=(-0.6, 0.8, 0), left=((-0.5, -0.8, 0.2), (-0.3, -0.9, 0.3)), **LUNGE)
    past = cut(118, 0.12, feet=LUNGE, ahead=0.18, low=0.60)
    write_action(rig, "dagger_rush", [(0, idle, "EASE"), (65, coil, "SNAP"), (105, rush, "SNAP"), (165, past, "EASE"), (280, past, "EASE"), (540, idle, "EASE")])
    vanish = k(hips=(0, -0.05, 0.44), yaw=0, lean=44, right=((0.3, 0.6, -0.7), (-0.6, 0.5, -0.3)), blade=(-0.9, 0.2, 0.1), left=((-0.3, 0.6, -0.7), (0.6, 0.5, -0.2)),
               fr=(0.17, 0.02), fl=(-0.17, -0.02), toes=(-20, 20), heels=(25, 25))
    strikes = [(0, idle, "EASE"), (160, vanish, "EASE"), (330, vanish, "SNAP")]
    for i in range(5):
        side = 1 if i % 2 else -1
        strikes += [(355 + i * 90, cut(-110 * side, 0.2, feet=LUNGE), "SNAP"), (400 + i * 90, cut(112 * side, 0.05, feet=LUNGE), "SNAP")]
    sheath = k(hips=(0, 0, 0.84), yaw=-10, right=((0.4, 0.2, -0.85), (-0.35, 0.6, -0.4)), blade=(-0.85, -0.2, -0.2), left=((-0.35, 0.3, -0.85), (0.4, 0.6, -0.2)), nod=10)
    write_action(rig, "dagger_hidden", [*strikes, (860, cut(120, 0.1, feet=LUNGE), "EASE"), (1050, sheath, "EASE"), (1250, sheath, "EASE"), (1500, idle, "EASE")])
    guard = k(hips=(0, -0.06, 0.70), yaw=-10, lean=6, right=((0.1, 0.85, -0.05), (-0.4, 0.55, 0.55)), blade=(-0.85, 0.1, 0.4), left=hide, **STAND)
    write_action(rig, "dagger_parry", [(0, idle, "SNAP"), (30, guard, "EASE"), (180, guard, "EASE"), (360, idle, "EASE")])


def thrown_clips(rig, ready):
    """流萤飞刀 and 牵丝针: the hand flicks, the body hardly moves."""
    k = lambda **a: key(rig, ready, **a)
    ward = ((-0.35, 0.80, -0.20), (0.15, 0.85, 0.40))
    base = dict(hips=(0, -0.02, 0.80), yaw=-32, lean=4, right=((0.45, -0.05, -0.85), (0.15, 0.70, 0.55)), blade=(0.1, 0.4, 0.9), left=ward,
                fr=(0.16, -0.26), fl=(-0.10, 0.26), toes=(-50, 0))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.02, 0.785), "yaw": -35})
    write_action(rig, "knife_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])
    step = dict(fr=(0.13, 0.34), fl=(-0.14, -0.32), toes=(0, 25), heels=(0, 20))

    def cocked(low=False):
        up = -0.5 if low else 0.55
        return k(hips=(0, -0.06, 0.78), yaw=-46, twist=-22, lean=0, right=((0.6, -0.55, up * 0.6), (0.2, -0.3, up + 0.35)), blade=(0, -0.8, 0.5), left=ward, **STAND)

    def flicked(side=0.0, up=0.0, low=0.76):
        reach = (side, 1, up)
        return k(hips=(0, 0.08, low), yaw=26, twist=22, lean=12, right=(reach, reach), blade=reach, left=((-0.5, -0.7, -0.3), (-0.3, -0.6, 0.4)), **step)
    write_action(rig, "knife_throw", [(0, idle, "EASE"), (48, cocked(), "SNAP"), (88, flicked(), "EASE"), (180, flicked(), "EASE"), (400, idle, "EASE")])
    write_action(rig, "knife_low", [(0, idle, "EASE"), (50, cocked(True), "SNAP"), (90, flicked(0.25, 0.1, 0.72), "EASE"), (180, flicked(0.3, 0.12, 0.72), "EASE"), (400, idle, "EASE")])
    crossed = k(hips=(0, -0.05, 0.72), lean=16, right=((-0.15, 0.75, -0.3), (-0.75, 0.4, 0.3)), blade=(-0.8, 0.2, 0.5), left=((0.15, 0.75, -0.3), (0.75, 0.4, 0.3)), **STAND)
    opened = k(hips=(0, 0.06, 0.76), lean=2, right=((0.8, 0.6, 0.1), (0.75, 0.65, 0.15)), blade=(0.75, 0.65, 0.1), left=((-0.8, 0.6, 0.1), (-0.75, 0.65, 0.15)), **step)
    write_action(rig, "knife_fan", [(0, idle, "EASE"), (95, crossed, "SNAP"), (145, opened, "EASE"), (270, opened, "EASE"), (560, idle, "EASE")])
    hop = k(hips=(0, -0.10, 0.98), yaw=-10, lean=-12, right=((0.4, 0.75, 0.3), (0.05, 1, 0.1)), blade=(0, 1, 0), left=((-0.6, 0.2, 0.5), (-0.3, 0.6, 0.6)),
            fr=(0.12, -0.10, 0.34), fl=(-0.12, 0.22, 0.42), toes=(0, 0), heels=(30, 10))
    write_action(rig, "knife_hop", [(0, idle, "EASE"), (70, cocked(), "SNAP"), (150, hop, "EASE"), (280, hop, "EASE"), (380, k(**{**base, "hips": (0, -0.02, 0.70)}), "EASE"), (600, idle, "EASE")])
    close = dict(fr=(0.14, 0.06), fl=(-0.14, -0.06), toes=(-10, 15), heels=(18, 18))
    around = [(0, idle, "EASE"), (80, crossed, "SNAP")]
    around += [(80 + i * 45, k(hips=(0, 0, 0.78), lean=4, right=((0.9, 0.4, 0.1), (0.95, 0.3, 0.1)), blade=(1, 0.2, 0.1), left=((-0.9, 0.3, 0.1), (-0.95, 0.2, 0.1)), spin=i * 72, **close),
                "SNAP") for i in range(1, 6)]
    write_action(rig, "knife_ring", [*around, (420, k(**{**base, "spin": 360, "hips": (0, 0, 0.72)}), "EASE"), (700, k(**{**base, "spin": 360}), "EASE")])
    sky = k(hips=(0, 0.02, 0.94), lean=-10, right=((0.5, 0.2, 0.85), (0.3, 0.1, 0.95)), blade=(0.2, 0, 1), left=((-0.5, 0.2, 0.85), (-0.3, 0.1, 0.95)),
            fr=(0.12, 0.02), fl=(-0.12, -0.02), toes=(-15, 15), heels=(25, 25))
    write_action(rig, "knife_sky", [(0, idle, "EASE"), (200, crossed, "EASE"), (430, crossed, "SNAP"), (500, sky, "EASE"), (720, sky, "SNAP"), (780, opened, "EASE"),
                                    (1100, opened, "EASE"), (1450, idle, "EASE")])
    guard = k(hips=(0, -0.06, 0.78), yaw=-10, lean=0, right=((0.1, 0.85, 0.05), (-0.35, 0.45, 0.75)), blade=(-0.6, 0.2, 0.7), left=((-0.1, 0.85, -0.1), (0.35, 0.5, 0.65)), **STAND)
    write_action(rig, "knife_parry", [(0, idle, "SNAP"), (30, guard, "EASE"), (190, guard, "EASE"), (380, idle, "EASE")])


def lamp_clips(rig, ready):
    """孤灯剑法: still as a flame without wind, then one answer."""
    k = lambda **a: key(rig, ready, **a)
    lamp = ((-0.20, 0.80, -0.45), (0.10, 0.80, 0.55))  # the free hand holds an unseen lamp
    base = dict(hips=(0, -0.03, 0.86), yaw=-30, lean=2, right=((0.30, -0.45, -0.85), (0.15, -0.35, -0.90)), blade=(0.18, -0.65, -0.72), left=lamp,
                fr=(0.12, -0.20), fl=(-0.09, 0.20), toes=(-50, 0))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.03, 0.85), "left": ((-0.20, 0.80, -0.42), (0.10, 0.80, 0.60))})
    write_action(rig, "lamp_idle", [(0, idle, "EASE"), (1100, calm, "EASE"), (2200, idle, "EASE")])
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **{**dict(left=lamp), **a})
    write_action(rig, "lamp_rise", [(0, idle, "EASE"), (55, s(110, -0.75, low=0.74), "SNAP"), (95, s(20, 0.0, low=0.76, ahead=0.08), "SNAP"), (135, s(-60, 0.75, ahead=0.10, low=0.84), "EASE"),
                                    (230, s(-65, 0.8, ahead=0.10, low=0.84), "EASE"), (520, idle, "EASE")])
    write_action(rig, "lamp_fall", [(0, idle, "EASE"), (70, s(-70, 0.9, low=0.84), "SNAP"), (110, s(0, 0.1, ahead=0.1), "SNAP"), (150, s(95, -0.35, ahead=0.12, low=0.70), "EASE"),
                                    (250, s(100, -0.4, ahead=0.12, low=0.70), "EASE"), (540, idle, "EASE")])
    reach = (0.02, 1, 0.02)
    stab = k(hips=(0, 0.14, 0.70), yaw=24, twist=20, lean=14, right=(reach, reach), blade=reach, left=((-0.5, -0.8, 0.1), (-0.3, -0.9, 0.3)), **LUNGE)
    pull = k(hips=(0, -0.08, 0.80), yaw=-36, twist=-20, right=((0.5, -0.8, -0.3), (0.1, 0.9, 0.05)), blade=(0, 1, 0), left=lamp, **STAND)
    write_action(rig, "lamp_point", [(0, idle, "EASE"), (75, pull, "SNAP"), (120, stab, "EASE"), (240, stab, "EASE"), (560, idle, "EASE")])
    # 挑灯: the blade upright before the face, waiting for the blow it will answer.
    guard = k(hips=(0, -0.04, 0.84), yaw=-14, lean=0, right=((0.20, 0.75, -0.20), (-0.35, 0.65, 0.60)), blade=(-0.08, 0.12, 1.0), left=((-0.35, 0.65, -0.45), (0.45, 0.65, 0.55)), **STAND)
    still = k(hips=(0, -0.04, 0.83), yaw=-16, lean=0, right=((0.20, 0.75, -0.20), (-0.35, 0.65, 0.60)), blade=(-0.06, 0.10, 1.0), left=((-0.35, 0.65, -0.45), (0.45, 0.65, 0.55)), **STAND)
    write_action(rig, "lamp_guard", [(0, idle, "SNAP"), (60, guard, "EASE"), (700, still, "EASE"), (1300, guard, "EASE"), (1600, idle, "EASE")])
    # 剪烛: two cuts that close like scissors.
    write_action(rig, "lamp_snip", [(0, idle, "EASE"), (70, s(-115, 0.35), "SNAP"), (105, s(0, 0.05, ahead=0.1), "SNAP"), (140, s(110, -0.1, ahead=0.12, low=0.72), "EASE"),
                                    (190, s(118, 0.35, low=0.72, ahead=0.12), "SNAP"), (225, s(0, 0.05, ahead=0.18, low=0.70), "SNAP"), (262, s(-112, -0.1, ahead=0.22, low=0.70), "EASE"),
                                    (380, s(-116, -0.1, ahead=0.22, low=0.70), "EASE"), (680, idle, "EASE")])
    # 掩火: a sleeve over the flame while stepping back, then a low cut out of the dark.
    cover = k(hips=(0, -0.10, 0.66), yaw=-40, lean=18, right=((0.35, -0.75, -0.55), (0.25, -0.9, -0.2)), blade=(0.2, -0.95, -0.15), left=((0.10, 0.80, 0.10), (0.75, 0.25, 0.30)), **STAND)
    write_action(rig, "lamp_cover", [(0, idle, "SNAP"), (70, cover, "EASE"), (300, cover, "SNAP"), (345, s(60, -0.35, low=0.60, ahead=0.12), "SNAP"),
                                     (385, s(-95, -0.30, low=0.58, ahead=0.18, feet=LUNGE), "EASE"), (520, s(-100, -0.30, low=0.58, ahead=0.18, feet=LUNGE), "EASE"), (860, idle, "EASE")])
    # 灯花落: up without a sound, and straight down.
    up = k(hips=(0, 0.02, 1.55), lean=-6, right=((0.15, 0.35, 0.92), (0.0, 0.15, 1.0)), blade=(0, -0.45, 0.9), left=((-0.55, 0.4, 0.55), (-0.3, 0.4, 0.8)),
           fr=(0.10, -0.02, 1.00), fl=(-0.10, 0.16, 1.16), toes=(0, 0), heels=(50, 25))
    down = k(hips=(0, 0.14, 0.52), lean=34, right=((0.05, 0.95, -0.25), (0, 0.75, -0.65)), blade=(0, 0.62, -0.78), left=((-0.55, -0.75, 0.4), (-0.35, -0.6, 0.7)),
             fr=(0.16, 0.40), fl=(-0.16, -0.38, 0.16), toes=(0, 15), heels=(0, 35))
    write_action(rig, "lamp_drop", [(0, idle, "EASE"), (110, cover, "EASE"), (270, up, "EASE"), (520, up, "SNAP"), (590, down, "EASE"), (780, down, "EASE"), (1150, idle, "EASE")])
    # 长夜独明: head bowed in the dark; one line of light.
    bowed = k(hips=(0, -0.06, 0.74), yaw=-20, lean=16, right=((-0.15, 0.55, -0.80), (-0.80, 0.10, -0.40)), blade=(-0.35, -0.92, -0.05), left=((-0.40, 0.10, -0.90), (0.25, 0.65, -0.35)), nod=26, **STAND)
    drawn = k(hips=(0, 0.24, 0.60), yaw=-30, lean=20, twist=-34, right=((0.85, 0.45, 0.05), (0.95, 0.10, 0.10)), blade=(0.95, -0.25, 0.05), left=((-0.8, -0.5, 0.1), (-0.7, -0.6, 0.3)), **LUNGE)
    rest = k(hips=(0, 0, 0.86), yaw=-10, right=((0.4, 0.1, -0.9), (0.3, 0.4, -0.85)), blade=(0.25, 0.5, -0.8), left=lamp, nod=10)
    write_action(rig, "lamp_night", [(0, idle, "EASE"), (260, bowed, "EASE"), (900, bowed, "SNAP"), (940, s(0, 0.0, ahead=0.2, low=0.62, feet=LUNGE), "SNAP"), (975, drawn, "EASE"), (1380, drawn, "EASE"), (1800, rest, "EASE"),
                                     (2100, idle, "EASE")])
    write_action(rig, "lamp_parry", [(0, idle, "SNAP"), (35, guard, "EASE"), (210, guard, "EASE"), (420, idle, "EASE")])


def bow_clips(rig, ready):
    k = lambda **a: key(rig, ready, **a)
    base = dict(hips=(0, -0.02, 0.84), yaw=50, twist=20, lean=2, right=((0.10, 0.85, -0.35), (-0.10, 0.92, -0.20)), blade=(0, 1, -0.1), left=((-0.55, 0.25, -0.70), (0.55, 0.60, 0.25)),
                fr=(0.12, 0.26), fl=(-0.12, -0.24), toes=(-10, 60))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.02, 0.83)})
    write_action(rig, "bow_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])
    nocked = k(**{**base, "right": ((0.05, 1, 0.02), (0, 1, 0.04)), "blade": (0, 1, 0), "left": ((-0.25, 0.80, 0.0), (0.45, 0.75, 0.05))})
    drawn = k(**{**base, "hips": (0, -0.04, 0.82), "right": ((0.05, 1, 0.04), (0, 1, 0.06)), "blade": (0, 1, 0), "left": ((-0.85, -0.35, 0.10), (0.55, 0.80, 0.08))})
    loose = k(**{**base, "right": ((0.05, 1, 0.04), (0, 1, 0.06)), "blade": (0, 1, 0), "left": ((-0.85, -0.45, 0.05), (-0.85, -0.4, 0.3))})
    write_action(rig, "bow_shoot", [(0, idle, "EASE"), (220, nocked, "EASE"), (560, drawn, "EASE"), (880, drawn, "SNAP"), (910, loose, "EASE"), (1080, loose, "EASE"), (1400, idle, "EASE")])


def air_clips(rig, ready):
    """轻功, for every weapon."""
    k = lambda **a: key(rig, ready, **a)
    crouch = k(hips=(0, 0.04, 0.56), lean=26, right=((0.45, -0.70, -0.55), (0.25, -0.85, -0.3)), blade=(0.2, -1, 0.0), left=((-0.45, -0.70, -0.55), (-0.25, -0.85, -0.2)))
    soar = k(hips=(0, 0.10, 0.98), lean=20, right=((0.75, -0.62, 0.05), (0.60, -0.78, 0.10)), blade=(0.35, -0.95, 0.12), left=((-0.45, 0.62, 0.45), (-0.30, 0.85, 0.40)),
             fr=(0.10, 0.34, 0.62), fl=(-0.10, -0.66, 0.42), toes=(0, 0), heels=(10, 62))
    glide = k(hips=(0, 0.06, 0.96), lean=12, right=((0.90, -0.40, 0.10), (0.85, -0.45, 0.20)), blade=(0.6, -0.8, 0.2), left=((-0.90, 0.10, 0.25), (-0.90, 0.25, 0.30)),
              fr=(0.10, 0.22, 0.44), fl=(-0.10, -0.50, 0.30), toes=(0, 0), heels=(10, 50))
    write_action(rig, "leap", [(0, crouch, "EASE"), (110, soar, "EASE"), (520, glide, "EASE"), (900, glide, "EASE")])
    write_action(rig, "land", [(0, glide, "SNAP"), (60, crouch, "EASE"), (150, crouch, "EASE"), (330, ready, "EASE")])
    high = dict(hips=(0, 0.04, 0.98), fr=(0.12, 0.24, 0.60), fl=(-0.12, -0.48, 0.40), toes=(0, 0), heels=(10, 55))
    wind = k(**{**high, "yaw": -40}, twist=-30, lean=6, right=((-0.55, 0.55, 0.10), (-0.80, 0.30, 0.10)), blade=(-0.95, -0.2, 0.1), left=((-0.6, -0.5, 0.1), (-0.5, -0.8, 0.2)))
    past = k(**{**high, "yaw": 50}, twist=40, lean=14, right=((0.90, 0.15, 0.0), (0.98, -0.10, 0.0)), blade=(0.96, -0.25, 0.0), left=((-0.75, -0.45, 0.3), (-0.8, -0.5, 0.3)))
    write_action(rig, "air_cut", [(0, soar, "EASE"), (70, wind, "SNAP"), (190, past, "EASE"), (300, past, "EASE"), (420, glide, "EASE")])
    raised = k(hips=(0, -0.04, 0.98), lean=-14, right=((0.25, 0.20, 0.95), (0.05, -0.30, 0.95)), blade=(0, -0.6, 0.8), left=((-0.35, 0.15, 0.90), (0.0, -0.25, 0.95)),
               fr=(0.12, 0.10, 0.52), fl=(-0.12, -0.36, 0.42), toes=(0, 0), heels=(0, 55))
    struck = k(hips=(0, 0.10, 0.50), lean=34, right=((0.18, 0.85, -0.50), (0.02, 0.85, -0.55)), blade=(0, 0.95, -0.30), left=((-0.75, -0.50, 0.25), (-0.65, -0.70, 0.35)),
               fr=(0.18, 0.42), fl=(-0.16, -0.46, 0.16), toes=(-10, 20), heels=(0, 40))
    write_action(rig, "plunge", [(0, soar, "EASE"), (90, raised, "EASE"), (150, raised, "SNAP"), (225, struck, "EASE"), (430, struck, "EASE"), (620, ready, "EASE")])
    stoop = k(hips=(0, 0.10, 0.50), lean=48, right=((0.22, 0.65, -0.75), (0.05, 0.45, -0.90)), blade=(0, 0.5, -0.8), left=((-0.4, -0.3, -0.8), (-0.3, 0.1, -0.9)))
    back = k(hips=(0, -0.10, 0.80), yaw=45, twist=30, lean=-16, right=((0.55, -0.70, 0.45), (0.25, -0.45, 0.85)), blade=(0.2, -0.6, 0.7), left=((-0.35, 0.90, 0.25), (-0.15, 0.95, 0.25)))
    out = k(hips=(0, 0.14, 0.76), yaw=-30, twist=-20, lean=24, right=((0.10, 0.95, 0.10), (-0.05, 0.98, -0.15)), blade=(0, 1, -0.2), left=((-0.55, -0.60, -0.4), (-0.4, -0.8, -0.3)))
    write_action(rig, "lob", [(0, ready, "EASE"), (260, stoop, "EASE"), (520, back, "EASE"), (680, back, "SNAP"), (745, out, "EASE"), (900, out, "EASE"), (1250, ready, "EASE")])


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


def wind_clips(rig, ready):
    """朔风刀法: one hand on the sabre, always going forward, always turning."""
    k = lambda **a: key(rig, ready, **a)
    palm = ((-0.55, 0.55, 0.05), (0.05, 0.75, 0.65))
    base = dict(hips=(0, 0.02, 0.76), yaw=-30, lean=12, right=((0.70, -0.35, -0.35), (0.35, -0.30, 0.75)), blade=(-0.10, -0.85, 0.45), left=palm,
                fr=(0.17, -0.32), fl=(-0.11, 0.36), toes=(-50, 0), heels=(12, 0))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, 0.02, 0.745), "yaw": -33})
    write_action(rig, "wind_idle", [(0, idle, "EASE"), (650, calm, "EASE"), (1300, idle, "EASE")])
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **{**dict(low=0.70, lean=14, ahead=0.08), **a})
    back = dict(fr=(0.12, -0.40, 0.14), fl=(-0.13, 0.44), toes=(-25, 0), heels=(24, 0))
    write_action(rig, "wind_cut", [(0, idle, "EASE"), (60, s(125, 0.55, lag=20), "SNAP"), (100, s(15, 0.1, ahead=0.12), "SNAP"), (145, s(-95, -0.35, ahead=0.14, low=0.66), "EASE"),
                                   (230, s(-110, -0.35, ahead=0.12, low=0.67), "EASE"), (500, idle, "EASE")])
    write_action(rig, "wind_back", [(0, idle, "EASE"), (55, s(-110, -0.3, feet=back), "SNAP"), (95, s(0, 0.05, lag=-15, feet=back, ahead=0.12), "SNAP"),
                                    (140, s(108, 0.40, feet=back, ahead=0.14), "EASE"), (230, s(118, 0.45, feet=back, ahead=0.12), "EASE"), (500, idle, "EASE")])
    narrow = dict(fr=(0.15, 0.10), fl=(-0.15, -0.10), toes=(-10, 15), heels=(14, 24))

    def whirl(start, turns, every=38, height=lambda i: 0.0, low=0.74):
        return [(start + i * every, s(92, height(i), lag=28, spin=i * 72, feet=narrow, low=low, lean=10), "SNAP") for i in range(1, turns * 5 + 1)]
    write_action(rig, "wind_turn", [(0, idle, "EASE"), (50, s(110, 0.1, lag=20), "SNAP"), *whirl(50, 1), (290, s(-70, 0.15, spin=360, low=0.68), "EASE"),
                                    (380, s(-90, 0.2, spin=360, low=0.68), "EASE"), (640, k(**{**base, "spin": 360}), "EASE")])
    three = [(0, idle, "EASE")]
    for i in range(3):
        side = 1 if i % 2 == 0 else -1
        feet = None if side > 0 else back
        three += [(55 + i * 130, s(118 * side, 0.4, lag=20 * side, feet=feet), "SNAP"), (98 + i * 130, s(0, 0.05, feet=feet, ahead=0.12), "SNAP"),
                  (135 + i * 130, s(-108 * side, -0.25, feet=feet, ahead=0.12), "SNAP")]
    write_action(rig, "wind_rise", [*three, (500, s(-118, -0.25, low=0.66), "EASE"), (780, idle, "EASE")])
    write_action(rig, "wind_roll", [(0, idle, "EASE"), (60, s(115, 0, lag=20), "SNAP"), *whirl(60, 3, 38, lambda i: 0.25 if i % 5 < 2 else -0.15, 0.68),
                                    (680, s(-60, -0.2, spin=1080, low=0.62), "EASE"), (780, s(-80, -0.2, spin=1080, low=0.62), "EASE"), (1040, k(**{**base, "spin": 1080}), "EASE")])
    crouch = dict(low=0.48, lean=24, feet=dict(fr=(0.20, 0.42), fl=(-0.18, -0.42, 0.14), toes=(0, 35), heels=(0, 28)))
    write_action(rig, "wind_reap", [(0, idle, "EASE"), (95, s(128, -0.45, lag=20, **crouch), "SNAP"), (135, s(30, -0.42, **crouch), "SNAP"), (175, s(-60, -0.40, **crouch), "SNAP"),
                                    (210, s(-120, -0.30, **crouch), "EASE"), (320, s(-125, -0.30, **crouch), "EASE"), (620, idle, "EASE")])
    high = lambda spin: k(hips=(0, 0.06, 1.30), lean=20, right=((0.85, 0.2, 0.25), (0.9, 0.1, 0.2)), blade=(1, -0.1, 0.05), left=((-0.8, 0.2, 0.3), (-0.8, 0.3, 0.3)),
                          fr=(0.14, 0.05, 0.80), fl=(-0.14, -0.35, 0.66), toes=(0, 0), heels=(40, 60), spin=spin)
    land = s(-70, -0.45, spin=720, low=0.52, lean=30, feet=LUNGE)
    write_action(rig, "wind_sand", [(0, idle, "EASE"), (100, s(120, -0.2, low=0.58), "EASE"), *[(150 + i * 38, high(i * 90), "SNAP") for i in range(8)], (460, land, "EASE"),
                                    (600, land, "EASE"), (900, k(**{**base, "spin": 720}), "EASE")])
    gather = s(125, 0.75, lag=30, low=0.60, lean=4)
    snow = [(0, idle, "EASE"), (240, gather, "EASE"), (390, gather, "SNAP")]
    snow += whirl(390, 5, 34, lambda i: 0.10 + 0.30 * math.sin(i * 0.7), 0.70)
    write_action(rig, "wind_snow", [*snow, (1270, s(-75, -0.35, spin=1800, low=0.56, feet=LUNGE), "EASE"), (1480, s(-85, -0.35, spin=1800, low=0.56, feet=LUNGE), "EASE"),
                                    (1750, k(**{**base, "spin": 1800}), "EASE")])


def kick_clips(rig, plain):
    """踏浪腿: the hands keep the balance, the feet do the work. Hips stay over the standing leg."""
    guard_l, guard_r = ((-0.40, 0.65, -0.35), (0.15, 0.60, 0.75)), ((0.45, 0.20, -0.75), (0.05, 0.70, 0.60))
    k = lambda **a: key(rig, plain, **{**dict(right=guard_r, left=guard_l), **a})
    base = dict(hips=(0, -0.05, 0.86), yaw=-28, lean=0, fr=(0.13, -0.22), fl=(-0.06, 0.22, 0.13), toes=(-50, 0), heels=(0, 24))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.05, 0.84), "fl": (-0.06, 0.24, 0.11)})
    write_action(rig, "kick_idle", [(0, idle, "EASE"), (550, calm, "EASE"), (1100, idle, "EASE")])
    wide_l, wide_r = ((-0.85, 0.10, 0.15), (-0.75, 0.30, 0.45)), ((0.85, -0.20, 0.0), (0.75, 0.10, 0.45))

    def kick(right=True, high=1.10, far=0.95, out=0.0, lean=-16, up=0.90, spin=0, yaw=None, ahead=0.02):
        """One leg stretched towards (out, far) at that height; the other one stands."""
        sign = 1 if right else -1
        foot, stand = (0.04 * sign + out, far, high), (-0.06 * sign, 0.0)
        return k(hips=(-0.04 * sign, ahead, up), yaw=(20 * sign if yaw is None else yaw), lean=lean, spin=spin, right=wide_r, left=wide_l,
                 **(dict(fr=foot, fl=stand, toes=(0, 35), heels=(-50, 10)) if right else dict(fr=stand, fl=foot, toes=(-35, 0), heels=(10, -50))))

    def chamber(right=True, spin=0, up=0.88):
        sign = 1 if right else -1
        foot, stand = (0.10 * sign, 0.26, 0.62), (-0.08 * sign, 0.0)
        return k(hips=(-0.03 * sign, -0.02, up), yaw=8 * sign, lean=2, spin=spin, right=guard_r, left=guard_l,
                 **(dict(fr=foot, fl=stand, toes=(0, 25), heels=(40, 0)) if right else dict(fr=stand, fl=foot, toes=(-25, 0), heels=(0, 40))))
    write_action(rig, "kick_front", [(0, idle, "EASE"), (45, chamber(), "SNAP"), (85, kick(), "EASE"), (150, kick(), "EASE"), (240, chamber(), "EASE"), (420, idle, "EASE")])
    write_action(rig, "kick_side", [(0, idle, "EASE"), (50, chamber(False), "SNAP"), (90, kick(False, 1.0, 1.0, lean=-24), "EASE"), (165, kick(False, 1.0, 1.0, lean=-24), "EASE"),
                                    (260, chamber(False), "EASE"), (450, idle, "EASE")])

    def round_kick(spin, high=1.15, up=0.90, right=True):
        return kick(right, high, 0.90, lean=-10, up=up, spin=spin, yaw=0)
    write_action(rig, "kick_round", [(0, idle, "EASE"), (55, chamber(True, -90), "SNAP"), (90, round_kick(-50), "SNAP"), (130, round_kick(20), "SNAP"), (170, round_kick(80), "EASE"),
                                     (250, chamber(True, 110), "EASE"), (520, idle, "EASE")])
    dip = k(hips=(0, -0.06, 0.64), lean=16, yaw=-10, fr=(0.13, -0.10), fl=(-0.12, 0.16), toes=(-20, 0), heels=(20, 0))
    hop = k(hips=(0, 0.02, 1.24), yaw=16, lean=-26, right=wide_r, left=wide_l, fr=(0.05, 0.62, 1.82), fl=(-0.08, -0.05, 0.62), toes=(0, 0), heels=(-70, 50))
    write_action(rig, "kick_touch", [(0, idle, "EASE"), (80, dip, "SNAP"), (125, kick(True, 1.0, 0.8, up=1.0), "SNAP"), (165, hop, "EASE"), (270, hop, "EASE"), (400, dip, "EASE"), (620, idle, "EASE")])
    chase = [(0, idle, "EASE"), (55, chamber(), "SNAP")]
    for i in range(3):
        right = i % 2 == 0
        chase += [(95 + i * 130, kick(right, 1.05 + 0.08 * i, 0.98, up=0.94, ahead=0.08), "EASE"), (135 + i * 130, kick(right, 1.05 + 0.08 * i, 0.98, up=0.94, ahead=0.08), "SNAP"),
                  (178 + i * 130, chamber(not right), "SNAP")]
    write_action(rig, "kick_chase", [*chase[:-1], (520, chamber(), "EASE"), (740, idle, "EASE")])

    def sweep(spin):
        return k(hips=(-0.10, -0.08, 0.40), lean=22, spin=spin, right=((0.55, 0.45, -0.70), (0.10, 0.40, -0.90)), left=((-0.6, 0.2, -0.6), (-0.3, 0.6, -0.7)),
                 fr=(0.20, 0.86, 0.14), fl=(-0.12, 0.02), toes=(0, 30), heels=(-10, 34))
    write_action(rig, "kick_sweep", [(0, idle, "EASE"), (80, sweep(-60), "SNAP"), *[(80 + i * 44, sweep(-60 + i * 72), "SNAP") for i in range(1, 7)], (400, sweep(400), "EASE"),
                                     (520, k(**{**base, "spin": 360, "hips": (0, 0, 0.66)}), "EASE"), (700, k(**{**base, "spin": 360}), "EASE")])
    many = [(0, idle, "EASE"), (50, chamber(), "SNAP")]
    for i in range(6):
        high = (0.90, 1.25, 1.05, 1.40, 0.80, 1.15)[i]
        many += [(85 + i * 72, kick(True, high, 0.98, lean=-20), "SNAP"), (118 + i * 72, k(hips=(-0.03, 0, 0.90), yaw=14, lean=-12, right=wide_r, left=wide_l, fr=(0.08, 0.45, high * 0.8),
                 fl=(-0.08, 0), toes=(0, 30), heels=(10, 0)), "SNAP")]
    many += [(560, chamber(True, -100), "SNAP"), (610, round_kick(-40, 1.3), "SNAP"), (650, round_kick(40, 1.3), "EASE"), (740, round_kick(60, 1.3), "EASE"), (1000, idle, "EASE")]
    write_action(rig, "kick_waves", many)
    air = lambda up, right, spin=0: k(hips=(0, 0.05, up), yaw=12, lean=-20, spin=spin, right=wide_r, left=wide_l,
                                      **(dict(fr=(0.05, 0.85, up + 0.25), fl=(-0.10, -0.10, up - 0.50)) if right else dict(fr=(0.10, -0.10, up - 0.50), fl=(-0.05, 0.85, up + 0.25))),
                                      toes=(0, 0), heels=(-50 if right else 50, 50 if right else -50))
    over = k(hips=(0, 0.05, 1.95), lean=-10, right=wide_r, left=wide_l, fr=(0.05, 0.25, 2.80), fl=(-0.10, 0.0, 1.30), toes=(0, 0), heels=(-80, 40))
    stamp = k(hips=(0, -0.05, 0.52), lean=22, right=((0.8, -0.4, 0.3), (0.6, -0.5, 0.5)), left=((-0.8, -0.3, 0.3), (-0.6, -0.4, 0.5)), fr=(0.10, 0.52), fl=(-0.14, -0.30, 0.16),
              toes=(0, 25), heels=(0, 34))
    write_action(rig, "kick_sky", [(0, idle, "EASE"), (180, dip, "EASE"), (330, dip, "SNAP"), (380, air(1.10, True), "SNAP"), (470, air(1.35, False), "SNAP"), (560, air(1.55, True), "SNAP"),
                                   (650, air(1.75, False), "SNAP"), (780, over, "EASE"), (870, over, "SNAP"), (940, stamp, "EASE"), (1200, stamp, "EASE"), (1500, idle, "EASE")])


def staff_clips(rig, ready):
    """扫叶棍法: both hands wide on the staff, and every swing takes the whole ground in front."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **{**dict(other=0.62), **a})
    front = dict(fr=(0.14, 0.44), fl=(-0.15, -0.42, 0.13), toes=(0, 28), heels=(0, 22))
    close = dict(fr=(0.16, 0.08), fl=(-0.16, -0.08), toes=(-10, 15), heels=(12, 14))
    idle = h((0.30, 0.02, 0.92), (-0.55, 0.45, 0.70), turn=-22)
    calm = h((0.30, 0.02, 0.90), (-0.55, 0.47, 0.68), turn=-24, low=0.745)
    write_action(rig, "staff_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])

    def side(azimuth, height=0.0, z=1.08, **a):
        """The staff points to `azimuth`; the hands go around with it."""
        x, y, _ = way(azimuth)
        return h((0.10 + x * 0.22, 0.10 + y * 0.24, z), way(azimuth, height), turn=-max(-60, min(60, azimuth * 0.55)), **{**dict(low=0.72, lean=10), **a})
    write_action(rig, "staff_swing", [(0, idle, "EASE"), (75, side(105, 0.35), "SNAP"), (115, side(20, 0.05, feet=front, ahead=0.08), "SNAP"), (160, side(-80, -0.1, feet=front, ahead=0.10), "EASE"),
                                      (260, side(-92, -0.1, feet=front, ahead=0.10), "EASE"), (560, idle, "EASE")])
    write_action(rig, "staff_back", [(0, idle, "EASE"), (75, side(-100, 0.2), "SNAP"), (115, side(-10, 0.05, feet=front, ahead=0.08), "SNAP"), (160, side(88, 0.15, feet=front, ahead=0.10), "EASE"),
                                     (260, side(98, 0.2, feet=front, ahead=0.10), "EASE"), (580, idle, "EASE")])
    high = h((0.14, 0.05, 1.70), (0.08, -0.55, 0.85), turn=-14, lean=-10, low=0.88)
    down = h((0.02, 0.40, 0.86), (0, 0.95, -0.22), lean=30, low=0.62, ahead=0.14, feet=front)
    write_action(rig, "staff_smash", [(0, idle, "EASE"), (95, high, "SNAP"), (165, down, "EASE"), (300, down, "EASE"), (640, idle, "EASE")])
    low = dict(z=0.52, low=0.50, lean=26)
    write_action(rig, "staff_step", [(0, idle, "EASE"), (110, side(115, -0.25, **low), "SNAP"), (155, side(40, -0.28, feet=front, **low), "SNAP"), (200, side(-40, -0.28, feet=front, **low), "SNAP"),
                                     (245, side(-108, -0.22, feet=front, **low), "EASE"), (370, side(-112, -0.2, feet=front, **low), "EASE"), (700, idle, "EASE")])
    write_action(rig, "staff_part", [(0, idle, "EASE"), (80, side(110, 0.1), "SNAP"), (125, side(10, 0, ahead=0.08, feet=front), "SNAP"), (175, side(-95, 0.05, ahead=0.08, feet=front), "EASE"),
                                     (255, side(-105, 0.2, ahead=0.06, feet=front), "SNAP"), (300, side(-10, 0, ahead=0.10, feet=front), "SNAP"), (350, side(95, 0.1, ahead=0.10, feet=front), "EASE"),
                                     (460, side(100, 0.1, feet=front), "EASE"), (760, idle, "EASE")])

    def whirl(start, turns, every=42, low=0.72, z=1.15, height=0.0):
        return [(start + i * every, side(80, height, z=z, spin=i * 72, feet=close, low=low), "SNAP") for i in range(1, turns * 5 + 1)]
    write_action(rig, "staff_whirl", [(0, idle, "EASE"), (100, side(110, 0.1), "SNAP"), *whirl(100, 4, 44), (1040, side(-60, -0.1, spin=1440, low=0.66), "EASE"),
                                      (1300, h((0.30, 0.02, 0.92), (-0.55, 0.45, 0.70), turn=-22, spin=1440), "EASE")])
    air = h((0.12, 0.0, 2.25), (0.05, -0.65, 0.75), turn=-8, lean=-14, low=1.40, ahead=0.05, feet=dict(fr=(0.14, -0.05, 0.84), fl=(-0.14, 0.26, 1.00), toes=(-10, 0), heels=(60, 20)))
    fell = h((0.0, 0.46, 0.60), (0, 0.98, -0.12), lean=40, low=0.50, ahead=0.16, feet=dict(fr=(0.17, 0.44), fl=(-0.17, -0.38, 0.16), toes=(0, 15), heels=(0, 32)))
    write_action(rig, "staff_fall", [(0, idle, "EASE"), (100, side(40, -0.4, z=0.7, low=0.56), "EASE"), (250, air, "EASE"), (340, air, "SNAP"), (405, fell, "EASE"), (600, fell, "EASE"), (980, idle, "EASE")])
    still = h((0.16, 0.16, 1.02), (0, 0.10, 1.0), turn=0, lean=0, low=0.86, feet=dict(fr=(0.12, 0.0), fl=(-0.12, 0.0), toes=(-15, 15)))
    write_action(rig, "staff_autumn", [(0, idle, "EASE"), (240, still, "EASE"), (440, still, "SNAP"), *whirl(440, 5, 34, 0.68), (1330, fell, "EASE"), (1560, fell, "EASE"), (1850, idle, "EASE")])
    guard = h((0.34, 0.34, 0.92), (-0.55, 0.05, 0.75), turn=-8, lean=0, other=0.70)
    write_action(rig, "staff_guard", [(0, idle, "SNAP"), (35, guard, "EASE"), (210, guard, "EASE"), (420, idle, "EASE")])


def fan_clips(rig, ready):
    """听松扇法: small, exact and polite, until the fan shuts."""
    k = lambda **a: key(rig, ready, **a)
    behind = ((-0.45, -0.45, -0.65), (0.20, -0.75, 0.0))
    base = dict(hips=(0, -0.02, 0.88), yaw=-16, lean=-2, right=((0.35, 0.30, -0.80), (-0.10, 0.65, 0.65)), blade=(-0.45, 0.25, 0.85), left=behind,
                fr=(0.11, -0.14), fl=(-0.08, 0.16), toes=(-35, 5))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.02, 0.87), "blade": (-0.60, 0.35, 0.75)})
    write_action(rig, "fan_idle", [(0, idle, "EASE"), (800, calm, "EASE"), (1600, idle, "EASE")])
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **{**dict(left=behind, low=0.80, lean=6), **a})
    write_action(rig, "fan_brush", [(0, idle, "EASE"), (48, s(100, 0.2), "SNAP"), (82, s(0, 0.1, ahead=0.08), "SNAP"), (115, s(-90, 0.05, ahead=0.08), "EASE"), (190, s(-98, 0.05), "EASE"), (400, idle, "EASE")])
    write_action(rig, "fan_flick", [(0, idle, "EASE"), (48, s(-95, 0.0), "SNAP"), (82, s(0, 0.2, ahead=0.08), "SNAP"), (115, s(92, 0.45, ahead=0.08), "EASE"), (190, s(98, 0.5), "EASE"), (400, idle, "EASE")])
    reach = (0.02, 1, 0.08)
    shut = k(hips=(0, -0.06, 0.84), yaw=-34, twist=-18, right=((0.5, -0.75, -0.3), (0.1, 0.8, 0.3)), blade=(0, 1, 0.05), left=((-0.30, 0.85, 0.0), (0.10, 0.80, 0.55)), **STAND)
    point = k(hips=(0, 0.14, 0.74), yaw=26, twist=20, lean=10, right=(reach, reach), blade=reach, left=behind, **LUNGE)
    write_action(rig, "fan_point", [(0, idle, "EASE"), (60, shut, "SNAP"), (100, point, "EASE"), (220, point, "EASE"), (460, idle, "EASE")])
    # 开扇: hidden behind the open fan, which answers whatever strikes it.
    veil = k(hips=(0, -0.05, 0.82), yaw=-8, lean=2, right=((0.10, 0.85, 0.0), (-0.40, 0.55, 0.60)), blade=(-0.45, 0.10, 0.90), left=behind, **STAND)
    write_action(rig, "fan_open", [(0, idle, "SNAP"), (45, veil, "EASE"), (440, veil, "SNAP"), (485, s(20, 0.1, ahead=0.10, low=0.74, feet=LUNGE), "SNAP"),
                                   (530, s(105, 0.25, ahead=0.12, low=0.74, feet=LUNGE), "EASE"), (640, s(108, 0.3, ahead=0.12, low=0.74, feet=LUNGE), "EASE"), (860, idle, "EASE")])
    write_action(rig, "fan_gale", [(0, veil, "SNAP"), (50, s(-110, -0.1, low=0.70), "SNAP"), (95, s(0, 0.05, ahead=0.14, low=0.68, feet=LUNGE), "SNAP"), (145, s(110, 0.35, ahead=0.16, low=0.70, feet=LUNGE), "EASE"),
                                   (280, s(112, 0.4, ahead=0.16, low=0.70, feet=LUNGE), "EASE"), (600, idle, "EASE")])
    narrow = dict(fr=(0.13, 0.08), fl=(-0.13, -0.08), toes=(-10, 15), heels=(16, 20))
    turn = [(80 + i * 40, s(90, 0.15, lag=20, spin=i * 72, feet=narrow, low=0.84), "SNAP") for i in range(1, 6)]
    write_action(rig, "fan_dust", [(0, idle, "EASE"), (80, s(100, 0, lag=20), "SNAP"), *turn, (340, s(-70, 0.2, spin=360, ahead=0.08), "EASE"), (440, s(-80, 0.2, spin=360), "EASE"),
                                   (680, k(**{**base, "spin": 360}), "EASE")])
    write_action(rig, "fan_shut", [(0, idle, "EASE"), (120, shut, "SNAP"), (175, point, "EASE"), (240, point, "EASE"), (330, s(60, 0.6, low=0.86), "SNAP"),
                                   (375, k(hips=(0, 0.16, 0.66), yaw=12, lean=24, twist=10, right=((0.1, 0.9, -0.3), (0, 0.9, -0.45)), blade=(0, 0.9, -0.45), left=behind, **LUNGE), "EASE"),
                                   (520, k(hips=(0, 0.16, 0.66), yaw=12, lean=24, twist=10, right=((0.1, 0.9, -0.3), (0, 0.9, -0.45)), blade=(0, 0.9, -0.45), left=behind, **LUNGE), "EASE"), (820, idle, "EASE")])
    still = k(hips=(0, 0, 0.92), yaw=0, lean=-6, right=((0.45, 0.35, 0.75), (0.10, 0.20, 0.95)), blade=(-0.2, 0.05, 1), left=((-0.55, 0.45, 0.40), (-0.35, 0.65, 0.50)), fr=(0.09, 0.02), fl=(-0.09, 0), toes=(-12, 12))
    pines = [(0, idle, "EASE"), (240, still, "EASE"), (400, still, "SNAP")]
    for i in range(3):
        side = 1 if i % 2 == 0 else -1
        pines += [(440 + i * 210, s(105 * side, 0.5, lag=20 * side, low=0.80, feet=narrow), "SNAP"), (490 + i * 210, s(0, 0.1, ahead=0.12, low=0.70, feet=LUNGE), "SNAP"),
                  (540 + i * 210, s(-108 * side, 0.0, ahead=0.12, low=0.70, feet=LUNGE), "EASE")]
    write_action(rig, "fan_pines", [*pines, (1130, s(-112, 0.1, low=0.72), "EASE"), (1500, idle, "EASE")])


def needle_clips(rig, ready):
    """牵丝针: one hand throws, the other holds the threads."""
    k = lambda **a: key(rig, ready, **a)
    base = dict(hips=(0, -0.02, 0.86), yaw=-22, lean=0, right=((0.45, 0.35, -0.70), (0.05, 0.60, 0.70)), blade=(-0.2, 0.5, 0.8), left=((-0.45, 0.45, -0.60), (0.05, 0.70, 0.60)),
                fr=(0.11, -0.16), fl=(-0.09, 0.18), toes=(-45, 0))
    idle = k(**base)
    calm = k(**{**base, "hips": (0, -0.02, 0.85), "left": ((-0.45, 0.45, -0.55), (0.10, 0.70, 0.65))})
    write_action(rig, "needle_idle", [(0, idle, "EASE"), (900, calm, "EASE"), (1800, idle, "EASE")])
    step = dict(fr=(0.13, 0.34), fl=(-0.14, -0.32), toes=(0, 25), heels=(0, 20))
    out = k(hips=(0, 0.08, 0.76), yaw=8, lean=12, right=((0.15, 1, 0.10), (0.05, 1, 0.10)), blade=(0, 1, 0), left=((-0.15, 1, 0.0), (-0.05, 1, 0.10)), **step)
    home = k(hips=(0, -0.16, 0.76), yaw=-14, lean=-10, right=((0.75, -0.60, -0.05), (0.15, 0.60, 0.75)), blade=(0, 0.6, 0.8), left=((-0.75, -0.60, -0.05), (-0.15, 0.60, 0.75)),
             fr=(0.15, -0.40), fl=(-0.11, 0.30), toes=(-45, 0))
    write_action(rig, "needle_draw", [(0, idle, "EASE"), (70, home, "SNAP"), (115, out, "EASE"), (260, out, "SNAP"), (340, home, "EASE"), (470, home, "EASE"), (700, idle, "EASE")])
    crossed = k(hips=(0, -0.02, 0.74), lean=12, right=((-0.10, 0.85, -0.10), (-0.70, 0.50, 0.40)), blade=(-0.7, 0.3, 0.6), left=((0.10, 0.85, -0.10), (0.70, 0.50, 0.40)), **STAND)
    low = k(hips=(0, 0.06, 0.60), lean=26, right=((0.30, 0.80, -0.45), (0.15, 0.80, -0.55)), blade=(0, 0.8, -0.6), left=((-0.30, 0.80, -0.45), (-0.15, 0.80, -0.55)), **step)
    write_action(rig, "needle_bind", [(0, idle, "EASE"), (110, crossed, "SNAP"), (165, low, "EASE"), (330, low, "EASE"), (480, crossed, "EASE"), (760, idle, "EASE")])
    write_action(rig, "needle_pull", [(0, idle, "EASE"), (150, out, "EASE"), (240, out, "SNAP"), (300, home, "EASE"), (470, home, "EASE"), (760, idle, "EASE")])
    wide = k(hips=(0, 0, 0.92), lean=-8, right=((0.75, 0.35, 0.50), (0.60, 0.30, 0.75)), blade=(0.4, 0.2, 0.9), left=((-0.75, 0.35, 0.50), (-0.60, 0.30, 0.75)), fr=(0.12, 0.02), fl=(-0.12, 0), toes=(-15, 15), heels=(16, 16))
    write_action(rig, "needle_thousand", [(0, idle, "EASE"), (220, crossed, "EASE"), (400, crossed, "SNAP"), (470, wide, "EASE"), (820, wide, "EASE"), (960, wide, "SNAP"), (1040, home, "EASE"),
                                          (1300, home, "EASE"), (1600, idle, "EASE")])


def build(rig, sword_idle, idle):
    ready = pose_at(rig, sword_idle, 0)
    sword_clips(rig, ready)
    fist_clips(rig, pose_at(rig, idle, 0))
    cloud_clips(rig, ready)
    sabre_clips(rig, ready)
    pole_clips(rig, ready)
    dagger_clips(rig, ready)
    thrown_clips(rig, ready)
    lamp_clips(rig, ready)
    bow_clips(rig, ready)
    air_clips(rig, ready)
    wind_clips(rig, ready)
    kick_clips(rig, pose_at(rig, idle, 0))
    staff_clips(rig, ready)
    fan_clips(rig, ready)
    needle_clips(rig, ready)
    body_clips(rig, ready)
