"""The 绝 of the seventeen later styles, and a first blow of their own for those that had only borrowed ones.

Every blow lands on a "hitWindowsMs" of the greatest form in data/styles; the smaller forms end earlier and use the first part.
"""
import bpy

from forms import LUNGE, STAND, key, swing, two_hands, way
from rig import pose_at, write_action

CLOSE = dict(fr=(0.12, 0.02), fl=(-0.12, 0.0), toes=(-12, 14))
WIDE = dict(fr=(0.24, -0.04), fl=(-0.24, 0.06), toes=(-35, 35))
STRIDE = dict(fr=(0.13, 0.42), fl=(-0.14, -0.40, 0.14), toes=(0, 24), heels=(0, 24))
BEHIND = ((-0.45, -0.80, -0.35), (0.75, -0.55, 0.10))  # the free hand rests on the back
AT_SIDE = ((-0.35, -0.10, -0.92), (-0.25, 0.25, -0.92))


def write(rig, name, keys):
    write_action(rig, name, sorted(keys, key=lambda one: one[0]))


def idle_of(rig, clip):
    return pose_at(rig, bpy.data.actions[clip], 0)


def script(rig, ready):
    """行草剑法: writes 永 with a loose wrist and the whole arm; the sword is the brush."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "Sword_Idle")

    def brush(side, high, press, **a):  # where the point is: -1 left to 1 right, height, and how deep the body goes with it
        reach = (side * 0.75, 0.85, high * 0.8 - 0.15)
        return k(**{**dict(hips=(side * 0.08, 0.06 + press * 0.08, 0.86 - press * 0.26), yaw=-side * 20, twist=-side * 22, lean=8 + press * 16,
                           right=(reach, (side * 0.9, 0.8, high * 0.9)), blade=(side * 0.9, 0.75, high - 0.35 - press * 0.3), left=BEHIND, **STRIDE), **a})
    lifted = k(hips=(0, -0.05, 0.90), yaw=-16, lean=-8, right=((0.35, 0.35, 0.85), (0.10, 0.55, 0.85)), blade=(0.1, 0.8, 0.45), left=BEHIND, **CLOSE)
    write(rig, "script_character", [
        (0, idle, "EASE"), (190, lifted, "EASE"), (285, brush(0.05, 0.5, 0.35), "EASE"), (340, brush(-0.75, 0.45, 0.1), "SNAP"), (470, brush(0.6, 0.5, 0.2), "EASE"),
        (505, brush(0.1, 1.0, 0.0), "SNAP"), (620, brush(0.1, -0.5, 1.0), "EASE"), (680, brush(-0.45, -0.1, 0.6), "EASE"), (740, brush(-0.95, 0.15, 0.3), "SNAP"),
        (815, brush(-0.3, 0.35, 0.2), "SNAP"), (930, brush(-1.1, -0.55, 0.85), "EASE"), (965, brush(0.75, 0.75, 0.1), "SNAP"), (1015, brush(0.15, 0.3, 0.3), "SNAP"),
        (1075, brush(1.15, -0.5, 1.0, **LUNGE), "EASE"), (1330, brush(1.2, -0.45, 0.95, **LUNGE), "EASE"),
        (1600, k(hips=(0, 0, 0.87), yaw=12, right=((0.35, -0.6, -0.7), (0.1, -0.5, -0.85)), blade=(0.05, -0.35, 0.93), left=AT_SIDE, nod=8, **CLOSE), "EASE"), (1870, idle, "EASE")])


def unhanded(rig, ready):
    """离手剑: one hand on the back. One throw, stillness, and the sword is caught without looking."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "Sword_Idle")
    level = k(hips=(0, -0.04, 0.87), yaw=-34, lean=-2, right=((0.55, -0.45, -0.45), (0.15, 0.90, 0.25)), blade=(0, 1, 0.02), left=BEHIND, **CLOSE)
    breath = k(hips=(0, -0.09, 0.84), yaw=-46, lean=-6, right=((0.60, -0.75, -0.20), (0.20, 0.85, 0.30)), blade=(0, 1, 0.02), left=BEHIND, **STAND)
    ahead = (0.02, 1, 0.06)
    thrown = k(hips=(0, 0.18, 0.72), yaw=34, twist=20, lean=12, right=(ahead, ahead), blade=ahead, left=BEHIND, **LUNGE)

    def beckon(turn, high):  # two fingers lead the sword from afar
        return k(hips=(0, 0.02, 0.86), yaw=turn * 0.4, twist=turn * 0.5, lean=0, right=((0.45, -0.35, -0.70), (0.25, 0.05, -0.95)), blade=(0.15, -0.35, -0.9),
                 left=((-turn * 0.012, 0.95, high), (-turn * 0.018, 0.9, high + 0.25)), **CLOSE)
    caught = k(hips=(0, -0.02, 0.88), yaw=-150, lean=-4, right=((0.75, 0.10, 0.65), (0.45, 0.10, 0.90)), blade=(0.1, 0.25, 0.95), left=BEHIND, **CLOSE)
    keys = [(0, idle, "EASE"), (280, level, "EASE"), (840, breath, "SNAP"), (925, thrown, "EASE"), (1010, thrown, "EASE")]
    for i, ms in enumerate((1085, 1210, 1335, 1460, 1585)):
        keys.append((ms, beckon((40, -46, 52, -40, 20)[i], (0.1, 0.35, 0.0, 0.45, 0.8)[i]), "EASE"))
    write(rig, "unhand_return", [*keys, (1710, caught, "EASE"), (2100, caught, "EASE"), (2500, idle, "EASE")])
    toss = k(hips=(0, 0.10, 0.80), yaw=26, twist=16, lean=6, right=(ahead, ahead), blade=ahead, left=BEHIND, **STRIDE)
    write(rig, "unhand_throw", [(0, idle, "EASE"), (45, breath, "SNAP"), (72, toss, "EASE"), (240, toss, "EASE"), (520, idle, "EASE")])


def ice(rig, ready):
    """薄冰刀法: the point goes into the ground. One moment of silence, then all is torn upwards."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "sabre_idle")
    raised = k(hips=(0, -0.03, 0.92), lean=-4, grip=(0.10, 0.26, 1.72), blade=(0, 0.08, -1), left=((-0.10, 0.60, 0.75), (0.25, 0.35, 0.90)), fr=(0.11, 0.0), fl=(-0.10, 0.22, 0.34), toes=(-12, 0), heels=(16, 20))
    knee = dict(fr=(0.15, -0.34, 0.18), fl=(-0.13, 0.30), toes=(-10, 5), heels=(48, 0))
    planted = k(hips=(0, 0.02, 0.44), lean=30, grip=(0.06, 0.46, 0.80), blade=(0, 0.1, -1), left=((-0.05, 0.75, -0.55), (0.35, 0.75, -0.35)), nod=14, **knee)
    listen = k(hips=(0, 0.02, 0.425), lean=33, grip=(0.06, 0.46, 0.78), blade=(0, 0.1, -1), left=((-0.05, 0.75, -0.55), (0.35, 0.75, -0.35)), nod=20, **knee)
    torn = k(hips=(0, 0.10, 0.94), yaw=16, lean=-14, right=((0.40, 0.35, 0.85), (0.20, 0.10, 0.97)), blade=(0.1, 0.1, 1), left=((-0.75, -0.30, 0.10), (-0.65, -0.35, -0.3)),
             fr=(0.12, 0.26), fl=(-0.13, -0.22), toes=(0, 25), heels=(0, 30))
    write(rig, "ice_silence", [(0, idle, "EASE"), (330, raised, "EASE"), (690, raised, "SNAP"), (768, planted, "EASE"), (1150, listen, "EASE"), (1500, listen, "SNAP"), (1580, torn, "EASE"),
                               (1850, torn, "EASE"), (2300, idle, "EASE")])


def tide(rig, ready):
    """退潮刀法: draws everything back with it, leans away, and comes in as one wide wave after another."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "sabre_idle")
    back = dict(fr=(0.16, -0.52), fl=(-0.13, 0.30), toes=(-60, 0), heels=(0, 10))
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **a)
    out = s(20, -0.35, low=0.70, ahead=0.08)
    drawn = k(hips=(0, -0.26, 0.62), yaw=-46, twist=-26, lean=-20, right=((0.75, -0.65, -0.20), (0.45, -0.70, -0.40)), blade=(0.55, -0.80, -0.35), left=((-0.10, 0.95, 0.15), (0.05, 0.95, 0.35)), **back)
    held = k(hips=(0, -0.30, 0.58), yaw=-54, twist=-30, lean=-24, right=((0.75, -0.70, -0.15), (0.45, -0.80, -0.30)), blade=(0.45, -0.88, -0.25), left=((-0.10, 0.90, 0.30), (0.05, 0.90, 0.50)), **back)
    left, right = s(-112, 0.10, low=0.62, ahead=0.20, feet=LUNGE), s(112, 0.15, low=0.66, ahead=0.12, feet=STRIDE)
    keys = [(0, idle, "EASE"), (110, out, "EASE"), (420, drawn, "EASE"), (690, held, "SNAP"), (770, s(0, -0.1, low=0.62, ahead=0.16, feet=LUNGE), "SNAP"), (850, left, "EASE")]
    for i, ms in enumerate((955, 1080, 1205, 1330, 1455)):
        keys.append((ms + 25, right if i % 2 == 0 else left, "EASE"))
    write(rig, "tide_flood", [*keys, (1580, s(0, 0.7, low=0.86, ahead=0.05), "EASE"), (1680, s(-40, -0.7, low=0.52, ahead=0.24, feet=LUNGE), "EASE"), (1950, s(-44, -0.7, low=0.52, ahead=0.24, feet=LUNGE), "EASE"), (2350, idle, "EASE")])


def wager(rig, ready):
    """孤注刀法: the sabre on the shoulder and the chest open. A long wait, and everything goes into one cut."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "sabre_idle")
    carried = k(hips=(0, -0.02, 0.86), yaw=-10, lean=-8, right=((0.45, 0.55, -0.35), (0.15, -0.15, 0.95)), blade=(-0.15, -0.85, 0.45), left=((-0.85, -0.10, -0.45), (-0.70, 0.15, -0.65)), **WIDE)
    deeper = k(hips=(0, -0.10, 0.74), yaw=-44, twist=-30, lean=-12, right=((0.70, -0.25, 0.30), (0.10, -0.75, 0.65)), blade=(-0.10, -0.95, 0.10), left=((-0.55, 0.75, 0.05), (-0.35, 0.90, 0.10)), **WIDE)
    s = lambda azimuth, height=0.0, **a: swing(k, azimuth, height, **{**dict(low=0.56, ahead=0.22, lean=26, feet=LUNGE), **a})
    keys = [(0, idle, "EASE"), (220, carried, "EASE"), (520, carried, "EASE"), (705, deeper, "SNAP"), (748, s(90, 0.1, low=0.66), "SNAP"), (775, s(0, -0.05), "SNAP"), (810, s(-118, -0.2), "EASE"), (890, s(-124, -0.2), "EASE")]
    for i, ms in enumerate((955, 1080, 1205, 1330, 1455, 1580)):  # it does not stop any more: round and round with the weight of the blade
        keys.append((ms, s(-100, (-0.2, 0.1)[i % 2], spin=60 + i * 120, low=0.60, ahead=0.05, feet=WIDE), "SNAP"))
    rest = {**dict(hips=(0, 0.04, 0.60), yaw=10, lean=30, right=((0.10, 0.80, -0.60), (0, 0.60, -0.80)), blade=(-0.2, 0.75, -0.6), left=((-0.3, 0.6, -0.7), (0.1, 0.6, -0.8)), nod=16), **STRIDE}
    write(rig, "wager_all", [*keys, (1700, k(**rest, spin=720), "EASE"), (2000, k(**rest, spin=720), "EASE"), (2360, k(**{**dict(hips=(0, -0.02, 0.86), yaw=-10, spin=720), **WIDE}), "EASE")])


def boulder(rig, plain):
    """抱石手: tears a boulder out of the ground, lifts it over the head and hurls it."""
    idle = idle_of(rig, "fist_idle")
    k = lambda **a: key(rig, idle, **a)
    both = lambda upper, lower: dict(right=(upper, lower), left=((-upper[0], *upper[1:]), (-lower[0], *lower[1:])))
    deep = dict(fr=(0.27, 0.04), fl=(-0.27, 0.0), toes=(-38, 38))
    hug = k(hips=(0, -0.12, 0.42), lean=48, **both((0.55, 0.55, -0.65), (-0.25, 0.60, -0.75)), nod=10, **deep)
    strain = k(hips=(0, -0.10, 0.56), lean=20, **both((0.50, 0.65, -0.45), (-0.35, 0.90, 0.05)), nod=-10, **deep)
    over = k(hips=(0, -0.08, 0.88), lean=-16, **both((0.40, 0.05, 0.90), (-0.05, -0.15, 0.98)), **deep)
    hurl = k(hips=(0, 0.20, 0.62), lean=38, **both((0.20, 0.95, 0.05), (0.0, 0.95, -0.30)), **LUNGE)
    stamp = k(hips=(0, 0.02, 0.46), lean=36, **both((0.30, 0.70, -0.65), (-0.05, 0.45, -0.90)), **deep)
    write(rig, "boulder_hurl", [(0, idle, "EASE"), (150, hug, "EASE"), (250, hug, "EASE"), (380, strain, "EASE"), (490, over, "SNAP"), (560, hurl, "EASE"), (650, hurl, "EASE"), (715, stamp, "EASE"), (820, over, "SNAP"),
                                (850, stamp, "EASE"), (900, hug, "EASE"), (965, strain, "EASE"), (1090, over, "EASE"), (1180, over, "SNAP"), (1218, hurl, "EASE"), (1300, over, "SNAP"), (1340, stamp, "EASE"),
                                (1650, stamp, "EASE"), (2080, idle, "EASE")])


def pulse(rig, plain):
    """问脉手: two fingers find every point. One soft palm, and then nothing moves until all of them break."""
    idle = idle_of(rig, "fist_idle")
    k = lambda **a: key(rig, idle, **a)
    hold = ((0.20, 0.50, -0.80), (-0.35, 0.60, 0.70))
    left_hold = ((-0.20, 0.45, -0.85), (0.40, 0.65, 0.60))
    upright = dict(fr=(0.10, -0.10), fl=(-0.10, 0.12), toes=(-25, 5))
    quiet = k(hips=(0, 0, 0.88), yaw=-14, lean=0, right=hold, left=left_hold, **upright)

    def tap(is_right, side, high):
        reach = (side, 1, high)
        return k(hips=(side * 0.06, 0.05, 0.86), yaw=(24 if is_right else -24) - side * 20, lean=4, right=(reach, reach) if is_right else hold, left=left_hold if is_right else (reach, reach), **upright)
    drawn = k(hips=(0, -0.10, 0.84), yaw=-30, twist=-16, lean=-4, right=((0.45, -0.60, -0.55), (0.05, 0.85, 0.40)), left=((-0.10, 0.85, -0.10), (0.05, 0.60, 0.75)), **STAND)
    ahead = (0.04, 1, 0.08)
    palm = k(hips=(0, 0.14, 0.76), yaw=26, twist=14, lean=8, right=(ahead, (0.02, 1, 0.22)), left=((-0.30, 0.20, -0.90), (0.45, 0.65, 0.10)), **STRIDE)
    still = k(hips=(0, 0.14, 0.755), yaw=27, twist=14, lean=8, right=(ahead, (0.02, 1, 0.24)), left=((-0.30, 0.20, -0.90), (0.45, 0.65, 0.12)), **STRIDE)
    away = k(hips=(0, 0, 0.88), yaw=140, lean=0, right=((0.30, -0.25, -0.90), (-0.30, -0.65, -0.60)), left=((-0.30, -0.25, -0.90), (0.30, -0.65, -0.60)), nod=10, **CLOSE)
    write(rig, "pulse_break", [(0, idle, "EASE"), (40, quiet, "SNAP"), (70, tap(True, 0.35, 0.10), "SNAP"), (145, tap(False, -0.35, 0.25), "SNAP"), (220, tap(True, -0.15, -0.20), "SNAP"), (295, tap(False, 0.10, 0.35), "EASE"),
                               (430, drawn, "EASE"), (510, drawn, "SNAP"), (560, palm, "EASE"), (900, still, "EASE"), (1130, still, "EASE"), (1340, away, "EASE"), (1750, away, "EASE"), (2080, idle, "EASE")])
    write(rig, "pulse_tap", [(0, idle, "EASE"), (30, quiet, "SNAP"), (52, tap(True, 0.02, 0.12), "EASE"), (110, tap(True, 0.02, 0.12), "EASE"), (300, quiet, "EASE"), (430, idle, "EASE")])
    write(rig, "pulse_tap_left", [(0, idle, "EASE"), (26, quiet, "SNAP"), (46, tap(False, -0.02, 0.05), "EASE"), (105, tap(False, -0.02, 0.05), "EASE"), (290, quiet, "EASE"), (430, idle, "EASE")])


def drunk(rig, plain):
    """扶醉拳: sways, stumbles through everybody with elbow, hip and back, and at last falls like a mountain."""
    idle = idle_of(rig, "fist_idle")
    k = lambda **a: key(rig, idle, **a)
    swig = k(hips=(0, -0.10, 0.82), lean=-26, yaw=-12, right=((0.30, 0.45, 0.65), (-0.45, 0.15, 0.80)), left=((-0.85, -0.10, -0.35), (-0.80, 0.30, -0.30)), nod=-14, **WIDE)
    slack = k(hips=(0.10, -0.16, 0.70), lean=-30, yaw=-30, right=((0.80, -0.30, -0.10), (0.75, 0.10, -0.50)), left=((-0.75, 0.30, -0.20), (-0.60, 0.30, -0.65)), nod=-10, fr=(0.22, -0.34), fl=(-0.10, 0.30), toes=(-50, 10), heels=(0, 0))

    def elbow(is_right, lean, side, spin):
        sign = 1 if is_right else -1
        bent = ((0.55 * sign, 0.80, 0.10), (-0.70 * sign, 0.20, 0.55))
        loose = ((-0.70 * sign, -0.55, 0.05), (-0.60 * sign, -0.50, -0.55))
        return k(hips=(side, 0.10, 0.68), yaw=46 * sign, twist=18 * sign, lean=lean, spin=spin, right=bent if is_right else loose, left=loose if is_right else bent,
                 fr=(0.20, 0.10 * sign), fl=(-0.20, -0.10 * sign), toes=(-20, 20), heels=(12, 12))

    def back(spin, lean):
        return k(hips=(0, 0.06, 0.64), yaw=0, lean=lean, spin=spin, right=((0.90, 0.10, 0.25), (0.75, 0.30, 0.55)), left=((-0.90, 0.10, 0.10), (-0.85, 0.10, -0.40)), **WIDE)
    keys = [(0, idle, "EASE"), (190, swig, "EASE"), (355, slack, "SNAP"), (410, elbow(True, 26, 0.12, 0), "EASE"), (532, back(70, -22), "EASE"), (654, elbow(False, 30, -0.14, 120), "EASE"),
            (776, back(210, -26), "EASE"), (898, elbow(True, 14, 0.16, 290), "EASE"), (1020, elbow(False, 34, -0.10, 350), "EASE"), (1142, back(360, -30), "EASE")]
    tall = k(hips=(0, -0.06, 0.92), lean=-34, spin=360, right=((0.60, 0.10, 0.75), (0.30, -0.20, 0.90)), left=((-0.60, 0.10, 0.75), (-0.30, -0.20, 0.90)), nod=-12, **WIDE)
    fallen = k(hips=(0, 0.30, 0.34), lean=74, spin=360, right=((0.45, 0.85, 0.15), (-0.30, 0.90, -0.25)), left=((-0.45, 0.85, 0.15), (0.30, 0.90, -0.25)), nod=20, fr=(0.18, -0.42, 0.16), fl=(-0.18, -0.36, 0.16), toes=(-20, 20), heels=(45, 45))
    propped = k(hips=(0, 0.0, 0.50), lean=24, yaw=-20, spin=360, right=((0.50, 0.30, -0.80), (0.30, 0.10, -0.95)), left=((-0.25, 0.80, 0.10), (0.35, 0.40, 0.80)), nod=-20, **WIDE)
    write(rig, "drunk_mountain", [*keys, (1307, elbow(True, 20, 0.12, 380), "EASE"), (1470, tall, "SNAP"), (1557, fallen, "EASE"), (1790, fallen, "EASE"), (1960, propped, "EASE"), (2070, propped, "EASE")])


def gate(rig, ready):
    """铁闩枪法: four beams slam shut round the hero, one to each side, and the last comes down before him."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **a)
    idle = idle_of(rig, "spear_idle")
    chest = lambda spin, **a: h((0.44, 0.16, 1.10), (-1, 0, 0), spin=spin, other=0.86, low=0.72, lean=2, feet=WIDE, **a)
    push = lambda spin: h((0.44, 0.52, 1.12), (-1, 0, 0), spin=spin, other=0.86, low=0.58, lean=16, ahead=0.12, feet=dict(fr=(0.20, 0.40), fl=(-0.18, -0.34, 0.13), toes=(-10, 25), heels=(0, 22)))
    keys = [(0, idle, "EASE"), (200, chest(0), "EASE"), (400, chest(0), "SNAP"), (455, push(0), "EASE"), (500, push(0), "EASE")]
    for i, ms in enumerate((625, 795, 965)):
        keys += [(ms - 55, chest(-90 * (i + 1)), "SNAP"), (ms, push(-90 * (i + 1)), "EASE"), (ms + 40, push(-90 * (i + 1)), "EASE")]
    over = h((0.42, 0.10, 1.94), (-1, 0, 0), spin=-360, other=0.82, low=0.90, lean=-8, feet=WIDE)
    barred = h((0.44, 0.44, 0.74), (-1, 0, 0), spin=-360, other=0.86, low=0.50, lean=26, feet=dict(fr=(0.28, 0.02), fl=(-0.28, 0.02), toes=(-35, 35)))
    write(rig, "gate_shut", [*keys, (1135, over, "EASE"), (1270, over, "SNAP"), (1340, barred, "EASE"), (1600, barred, "EASE"), (1860, h((0.26, -0.16, 1.02), (-0.16, 1, 0.12), turn=-40, spin=-360), "EASE")])
    write(rig, "gate_push", [(0, idle, "EASE"), (38, chest(0), "SNAP"), (62, push(0), "EASE"), (180, push(0), "EASE"), (330, chest(0), "EASE"), (520, idle, "EASE")])


def star(rig, ready):
    """坠星枪法: three times up on the shaft and down with the point first, each time from higher."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **a)
    idle = idle_of(rig, "spear_idle")
    dip = h((0.24, 0.20, 0.72), (0, 0.75, -0.62), lean=30, low=0.48, turn=-20)

    def up(high):
        return h((0.16, 0.24, high + 0.52), (0, 0.42, -0.90), other=-0.42, low=high, lean=10, feet=dict(fr=(0.10, -0.24, high - 0.50), fl=(-0.10, -0.04, high - 0.36), toes=(0, 0), heels=(60, 40)))

    def down(deep):
        return h((0.10, 0.44, 0.86 - deep * 0.1), (0, 0.42, -0.90), other=-0.40, low=0.54 - deep * 0.08, lean=34, ahead=0.10, feet=dict(fr=(0.20, 0.34), fl=(-0.18, -0.36, 0.16), toes=(-5, 20), heels=(0, 34)))
    rising = h((0.14, 0.24, 1.42), (0, 0.55, 0.85), lean=-14, low=0.92, other=0.42, feet=dict(fr=(0.12, 0.10), fl=(-0.12, -0.12), toes=(0, 12), heels=(34, 34)))
    write(rig, "star_three", [(0, idle, "EASE"), (150, dip, "EASE"), (300, up(1.30), "EASE"), (390, up(1.36), "SNAP"), (455, down(0), "EASE"), (530, down(0), "SNAP"), (625, rising, "SNAP"), (705, up(1.62), "EASE"),
                              (735, up(1.64), "SNAP"), (795, down(0.5), "EASE"), (875, down(0.5), "SNAP"), (965, rising, "SNAP"), (1080, up(2.15), "EASE"), (1262, up(2.30), "SNAP"), (1340, down(1), "EASE"),
                              (1600, down(1), "EASE"), (1860, idle, "EASE")])


def banner(rig, ready):
    """立旗枪法: marches with wide, slow swings; the cloth trails behind. Then the pole goes into the ground."""
    k = lambda **a: key(rig, ready, **a)
    h = lambda grip, blade, **a: two_hands(k, grip, blade, **a)
    idle = idle_of(rig, "spear_idle")
    march = lambda left: dict(fr=(0.13, 0.30 if not left else -0.24), fl=(-0.13, 0.30 if left else -0.24), toes=(-12, 12), heels=(0 if not left else 24, 24 if not left else 0))
    r = lambda up=0.25, left=False: h((0.40, 0.14, 1.12), (0.92, 0.15, up), turn=-46, low=0.80, other=0.50, feet=march(left))
    c = lambda up=0.15, left=False: h((0.14, 0.42, 1.16), (0.05, 1, up), turn=0, low=0.76, other=0.46, lean=10, feet=march(left))
    l = lambda up=0.25, left=True: h((-0.10, 0.34, 1.16), (-0.92, 0.15, up), turn=44, low=0.80, other=0.38, feet=march(left))
    tall = h((0.12, 0.34, 1.34), (0.0, 0.05, 1), low=0.90, lean=-6, other=-0.44, feet=dict(fr=(0.12, 0.05), fl=(-0.12, 0.26, 0.42), toes=(-15, 0), heels=(0, 10)))
    planted = h((0.12, 0.40, 0.92), (0.0, 0.02, 1), low=0.74, lean=8, other=0.34, feet=WIDE)
    stands = k(hips=(0, 0, 0.84), yaw=-8, lean=0, right=((0.20, 0.80, -0.25), (0.05, 0.90, 0.25)), blade=(0, 0.02, 1), left=((-0.80, 0.55, 0.10), (-0.70, 0.70, 0.20)), **WIDE)
    write(rig, "banner_march", [(0, idle, "EASE"), (200, r(0.5), "EASE"), (365, r(0.2), "SNAP"), (455, c(0.05, True), "SNAP"), (545, l(0.1), "EASE"), (625, l(0.45), "EASE"), (700, l(0.1), "SNAP"), (795, c(0.05), "SNAP"), (885, r(0.1), "EASE"),
                                (965, r(0.6), "EASE"), (1135, tall, "EASE"), (1270, tall, "SNAP"), (1340, planted, "EASE"), (1480, planted, "EASE"), (1620, stands, "EASE"), (1860, idle, "EASE")])
    write(rig, "banner_swing", [(0, idle, "EASE"), (60, r(0.15), "SNAP"), (98, c(0.05, True), "SNAP"), (150, l(0.1), "EASE"), (280, l(0.4), "EASE"), (540, idle, "EASE")])


def doubles(rig, ready):
    """留影匕法: crosses the middle five times on the lines of a star, vanishes, and stands with the back to it all."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "dagger_idle")
    keys = [(0, idle, "EASE"), (150, k(hips=(0, -0.10, 0.60), yaw=70, lean=10, right=((0.30, -0.55, -0.75), (0.35, -0.80, 0.10)), blade=(0.1, -0.95, 0.25), left=((-0.20, 0.85, 0.05), (0.40, 0.65, 0.55)), **STAND), "EASE")]

    def through(spin, high):  # sideways past the target, the blade flat behind the arm
        return k(hips=(0, 0.20, 0.58), yaw=66, twist=20, lean=10, spin=spin, right=((0.80, 0.55, high), (0.95, 0.10, high)), blade=(0.55, -0.80, high), left=((-0.65, 0.40, 0.20), (-0.30, 0.75, 0.55)),
                 fr=(0.12, 0.62), fl=(-0.12, -0.46, 0.18), toes=(0, 30), heels=(0, 40))
    for i, ms in enumerate((345, 435, 525, 615, 705)):
        keys += [(ms - 40, swing(k, 70, 0.1, low=0.62, spin=i * 144), "SNAP"), (ms, through(i * 144, (0.1, 0.35, -0.1, 0.3, 0.0)[i]), "EASE")]
    gone = k(hips=(0, 0, 0.46), lean=40, spin=720, right=((0.45, 0.60, -0.65), (-0.65, 0.55, 0.10)), blade=(-0.85, 0.2, 0.3), left=((-0.45, 0.60, -0.65), (0.65, 0.55, 0.10)), **CLOSE)
    keys += [(790, gone, "SNAP"), (850, through(720, 0.2), "EASE"), (920, gone, "SNAP"), (975, through(840, -0.1), "EASE"), (1045, gone, "SNAP"), (1100, through(900, 0.1), "EASE"), (1180, through(900, 0.1), "EASE")]
    turned = k(hips=(0, 0, 0.87), yaw=0, spin=900, lean=0, right=((0.35, -0.15, -0.92), (0.10, 0.10, -0.98)), blade=(0.05, -0.90, 0.30), left=AT_SIDE, nod=14, **CLOSE)
    write(rig, "doubles_star", [*keys, (1420, turned, "EASE"), (1700, turned, "EASE"), (1870, turned, "EASE")])


def flower(rig, ready):
    """并蒂刺: both hands mirrored, open and shut on the beat, an eighth of a turn each time."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "dagger_idle")

    def pair(upper, lower, blade, spin, low, feet=CLOSE, lean=6):
        return k(hips=(0, 0.02, low), lean=lean, spin=spin, right=(upper, lower), left=((-upper[0], *upper[1:]), (-lower[0], *lower[1:])), blade=blade, **feet)
    shut = lambda spin, low=0.84: pair((0.15, 0.80, -0.20), (-0.45, 0.60, 0.65), (-0.25, 0.45, 0.85), spin, low)
    lift = lambda spin: pair((0.55, 0.35, 0.75), (0.35, 0.10, 0.92), (0.45, 0.0, 0.9), spin, 0.90, dict(fr=(0.10, 0.02), fl=(-0.10, 0.22, 0.30), toes=(-10, 0), heels=(24, 20)), -6)
    spread = lambda spin: pair((0.92, 0.35, 0.05), (0.95, 0.20, 0.05), (0.95, 0.15, 0.1), spin, 0.72, dict(fr=(0.22, 0.10), fl=(-0.22, 0.10), toes=(-25, 25), heels=(18, 18)), 8)
    stab = lambda spin: pair((0.16, 1, 0.05), (0.02, 1, 0.08), (0.0, 1, 0.05), spin, 0.70, STRIDE, 14)
    keys = [(0, idle, "EASE"), (170, shut(0), "EASE"), (300, shut(0), "SNAP")]
    for i, ms in enumerate((345, 435, 525, 615, 705, 850, 975)):
        keys += [(ms, (stab, spread)[i % 2](i * 45), "EASE"), (ms + (45 if i < 4 else 65), (lift, shut)[i % 2](i * 45 + 22), "SNAP")]
    bloom = spread(360)
    last = pair((0.60, 0.45, 0.65), (0.35, 0.35, 0.87), (0.5, 0.3, 0.8), 360, 0.86, CLOSE, -8)
    write(rig, "flower_open", [*keys, (1100, bloom, "EASE"), (1220, bloom, "EASE"), (1440, last, "EASE"), (1640, last, "EASE"), (1870, shut(360), "EASE")])


def haul(rig, ready):
    """系舟钩: the rope circles overhead, flies to all of them, goes tight, and the whole body pulls it in."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "dagger_idle")
    keys = [(0, idle, "EASE")]
    for i in range(5):  # round and round over the head
        keys.append((90 + i * 62, k(hips=(0, -0.02, 0.84), yaw=(16, -10, -20, 10, 16)[i], lean=-4, right=((0.45, 0.15, 0.85), (0.15, 0.10, 0.97)), blade=way(i * 100, 0.12), left=((-0.30, 0.70, -0.45), (0.05, 0.85, 0.35)), **WIDE), "SNAP"))
    reach = (0.02, 1, 0.16)
    cast = lambda turn, high: k(hips=(0, 0.18, 0.72), yaw=30 + turn, twist=14, lean=16, right=((0.05, 1, high), reach), blade=reach, left=((-0.60, -0.55, 0.0), (-0.20, 0.30, 0.55)), **LUNGE)
    tight = k(hips=(0, 0.12, 0.62), lean=26, right=((0.12, 1, 0.0), (0.0, 1, 0.02)), blade=(0, 1, 0.05), left=((-0.12, 1, -0.05), (0.05, 1, 0.0)), **WIDE)

    def pull(deep, side):
        return k(hips=(side * 0.08, -0.22 - deep * 0.10, 0.62 - deep * 0.10), lean=-28 - deep * 8, yaw=side * 26, right=((0.60, -0.70, 0.05), (0.05, 0.90, 0.35)), blade=(0, 0.95, 0.3), left=((-0.55, -0.60, -0.10), (0.10, 0.90, 0.30)),
                 fr=(0.22, 0.42), fl=(-0.20, 0.30), toes=(-10, 15), heels=(-8, -8))
    write(rig, "haul_all", [*keys, (375, k(hips=(0, -0.14, 0.80), yaw=-40, twist=-20, lean=-10, right=((0.50, -0.55, 0.65), (0.25, -0.50, 0.80)), blade=(0.2, -0.8, 0.5), left=((-0.20, 0.95, 0.20), (0, 0.95, 0.3)), **STAND), "SNAP"),
                            (415, cast(0, 0.12), "EASE"), (540, cast(-10, 0.4), "EASE"), (640, cast(-24, 0.0), "EASE"), (780, tight, "EASE"), (925, tight, "SNAP"), (990, pull(0.2, 0), "EASE"), (1070, tight, "SNAP"), (1135, pull(0.4, -1), "EASE"),
                            (1200, tight, "SNAP"), (1260, pull(0.7, 1), "EASE"), (1320, tight, "SNAP"), (1385, pull(1.0, 0), "EASE"), (1640, pull(1.0, 0), "EASE"), (1930, idle, "EASE")])
    swung = k(hips=(0, -0.06, 0.78), yaw=-34, twist=-16, lean=-4, right=((0.60, -0.20, 0.75), (0.45, -0.35, 0.82)), blade=way(130, 0.1), left=((-0.30, 0.80, -0.30), (0.05, 0.90, 0.25)), **STAND)
    write(rig, "rope_swing", [(0, idle, "EASE"), (36, swung, "SNAP"), (70, cast(0, 0.05), "EASE"), (150, cast(0, 0.05), "EASE"), (290, pull(0, 0), "EASE"), (500, idle, "EASE")])


def geese(rig, ready):
    """归雁弓: shoots into the sky, again and again, and then only looks up."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "bow_idle")
    base = dict(yaw=50, twist=20, fr=(0.13, 0.28), fl=(-0.13, -0.26), toes=(-10, 60))
    sky = lambda a: (0.04, 0.80, a)

    def full(a=0.85):
        return k(**{**base, "hips": (0, -0.08, 0.80), "lean": -16, "right": (sky(a), sky(a)), "blade": sky(a), "left": ((-0.80, -0.55, -0.25), (0.50, 0.75, 0.55)), "nod": -18})

    def loose(a=0.85):
        return k(**{**base, "hips": (0, -0.08, 0.81), "lean": -18, "right": (sky(a), sky(a)), "blade": sky(a), "left": ((-0.80, -0.60, -0.15), (-0.75, -0.65, 0.05)), "nod": -18})
    keys = [(0, idle, "EASE"), (190, k(**{**base, "hips": (0, -0.04, 0.82), "lean": -6, "right": ((0.05, 1, 0.3), (0, 1, 0.35)), "blade": (0, 1, 0.35), "left": ((-0.25, 0.80, 0.15), (0.45, 0.75, 0.25))}), "EASE"), (400, full(), "EASE"), (462, full(), "SNAP"), (485, loose(), "EASE")]
    for i, ms in enumerate((620, 750, 875, 1000, 1125)):
        a = 0.85 + (0.12, -0.15, 0.2, -0.05, 0.25)[i]
        keys += [(ms - 32, full(a), "SNAP"), (ms, loose(a), "EASE")]
    watch = k(hips=(0, 0, 0.87), yaw=20, lean=-6, right=((0.40, 0.45, -0.75), (0.25, 0.70, -0.55)), blade=(0.2, 0.75, -0.5), left=((-0.40, 0.55, 0.35), (0.40, 0.25, 0.85)), nod=-26, **CLOSE)
    write(rig, "geese_sky", [*keys, (1220, loose(1.1), "EASE"), (1420, watch, "EASE"), (1640, watch, "EASE"), (1790, idle, "EASE")])


def board(rig, ready):
    """落子手: holds the sleeve back and sets a stone with two fingers, unhurried. The third one is the one that counts."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "needle_idle")
    sleeve = lambda right: dict(right=right, left=((0.05, 0.75, -0.45), (0.65, 0.60, 0.30)))
    calm = dict(fr=(0.11, -0.04), fl=(-0.10, 0.16), toes=(-20, 0))
    lift = lambda side: k(hips=(side * 0.04, -0.03, 0.87), yaw=-side * 16, lean=-4, **sleeve(((0.35 + side * 0.3, 0.45, 0.70), (0.10 + side * 0.3, 0.45, 0.88))), blade=(side * 0.4, 0.8, 0.6), **calm)
    place = lambda side: k(hips=(side * 0.06, 0.06, 0.78), yaw=-side * 24, lean=22, **sleeve(((side * 0.6 + 0.05, 0.85, -0.40), (side * 0.7, 0.75, -0.62))), blade=(side * 0.7, 0.75, -0.6), nod=10, fr=(0.13, 0.20), fl=(-0.12, -0.10), toes=(-5, 15), heels=(0, 10))
    knee = dict(fr=(0.15, -0.32, 0.18), fl=(-0.13, 0.30), toes=(-10, 5), heels=(48, 0))
    down = k(hips=(0, 0.06, 0.44), lean=36, **sleeve(((0.12, 0.70, -0.70), (0.0, 0.45, -0.90))), blade=(0, 0.45, -0.9), nod=16, **knee)
    high = k(hips=(0, -0.05, 0.92), lean=-10, **sleeve(((0.25, 0.20, 0.94), (0.05, 0.15, 0.98))), blade=(0, 0.4, 0.9), **calm)
    done = k(hips=(0, 0, 0.87), yaw=-20, right=((0.15, 0.50, -0.80), (-0.55, 0.65, 0.25)), left=((-0.15, 0.50, -0.80), (0.55, 0.65, 0.25)), blade=(-0.7, 0.5, 0.3), nod=8, **calm)
    write(rig, "board_close", [(0, idle, "EASE"), (180, lift(-0.5), "EASE"), (345, lift(-0.5), "SNAP"), (412, place(-0.6), "EASE"), (470, place(-0.6), "EASE"), (580, lift(0.6), "SNAP"), (642, place(0.6), "EASE"), (710, place(0.6), "EASE"),
                               (850, high, "EASE"), (930, high, "SNAP"), (988, down, "EASE"), (1090, down, "EASE"), (1135, place(-0.8), "EASE"), (1260, place(0.8), "EASE"), (1330, high, "SNAP"), (1387, down, "EASE"), (1580, down, "EASE"), (1760, done, "EASE"), (1930, idle, "EASE")])
    write(rig, "stone_set", [(0, idle, "EASE"), (34, lift(0.0), "SNAP"), (70, place(0.05), "EASE"), (180, place(0.05), "EASE"), (440, idle, "EASE")])
    write(rig, "stone_set_side", [(0, idle, "EASE"), (34, lift(0.7), "SNAP"), (72, place(-0.5), "EASE"), (180, place(-0.5), "EASE"), (440, idle, "EASE")])


def fog(rig, ready):
    """夜雾砂: one slow turn with both sleeves wide; whoever looks up again sees only a back."""
    k = lambda **a: key(rig, ready, **a)
    idle = idle_of(rig, "knife_idle")
    tuck = k(hips=(0, -0.05, 0.70), yaw=-60, twist=-20, lean=16, right=((-0.25, 0.55, -0.70), (-0.70, 0.30, -0.35)), blade=(-0.8, 0.3, -0.2), left=((0.20, 0.55, -0.70), (0.70, 0.30, -0.30)), nod=12, **STAND)

    def sail(spin, tilt, low):
        return k(hips=(0, 0.03, low), yaw=-10, lean=6, spin=spin, right=((0.92, 0.25, tilt), (0.88, 0.05, tilt + 0.15)), blade=(0.85, -0.35, tilt), left=((-0.92, 0.0, -tilt), (-0.85, -0.25, 0.1 - tilt)),
                 fr=(0.17, 0.10), fl=(-0.17, -0.10), toes=(-20, 20), heels=(22, 10))
    keys = [(0, idle, "EASE"), (240, tuck, "EASE"), (400, tuck, "EASE")]
    for i, ms in enumerate((480, 620, 750, 875, 1000, 1125)):
        keys.append((ms, sail(-60 + i * 108, (-0.35, -0.1, 0.25, 0.45, 0.2, -0.1)[i], (0.62, 0.70, 0.82, 0.88, 0.84, 0.78)[i]), "EASE"))
    away = k(hips=(0, 0, 0.87), spin=540, lean=2, right=((0.35, 0.15, -0.90), (0.15, 0.30, -0.92)), blade=(0.1, 0.3, -0.9), left=AT_SIDE, nod=12, **CLOSE)
    write(rig, "fog_turn", [*keys, (1320, away, "EASE"), (1650, away, "EASE"), (1790, away, "EASE")])
    fling = k(hips=(0, 0.06, 0.76), yaw=36, twist=24, lean=6, right=((0.75, 0.65, -0.05), (0.85, 0.40, 0.15)), blade=(0.8, 0.3, 0.2), left=((-0.55, -0.50, -0.35), (-0.40, -0.60, -0.40)), nod=6, **STRIDE)
    write(rig, "mist_sleeve", [(0, idle, "EASE"), (40, tuck, "SNAP"), (72, k(hips=(0, 0.03, 0.72), yaw=0, lean=10, right=((0.10, 0.95, -0.35), (0.05, 0.95, -0.15)), blade=(0, 1, 0), left=((-0.40, 0.10, -0.80), (-0.10, 0.40, -0.80)), **STRIDE), "EASE"),
                               (160, fling, "EASE"), (300, fling, "EASE"), (560, idle, "EASE")])


def build(rig, ready, plain):
    for make in (script, unhanded, ice, tide, wager, gate, star, banner, doubles, flower, haul, geese, board, fog):
        make(rig, ready)
    for make in (boulder, pulse, drunk):
        make(rig, plain)
