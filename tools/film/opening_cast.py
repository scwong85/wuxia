"""Writes the list of what cast.gd renders for the opening film. Usage: python3 tools/film/opening_cast.py <list.json>"""
import json
import random
import sys

random.seed(4)
shots = []


def shot(name, size, eye, to, **more):
    shots.append(dict(name=name, size=size, eye=eye, to=to, **more))


def one(name, tall=2.9, up=1.0, size=(1100, 1000), line=0.004, **figure):
    shot(name, list(size), [0, up, 12], [0, up, 0], tall=tall, line=line, figures=[figure])


# Three duels
one("b1_l", kind="Scholar", weapon="Sword", clip="sword_dash_thrust", t=0.24, turn=80)
one("b1_r", kind="Assassin", weapon="Dagger", clip="dagger_spin", t=0.24, turn=-70)
one("b2_l", kind="Lady", weapon="Dao", clip="sabre_leap", t=0.3, turn=70, tall=3.4, up=1.4)
one("b2_r", kind="Soldier", weapon="Spear", clip="spear_charge", t=0.4, turn=-75, tall=3.2)
one("b3_l", kind="Monk", clip="fist_ultimate", t=0.42, turn=70, tall=3.4, up=1.9)
one("b3_r", kind="Hero", look=12, weapon="Needle", clip="needle_thousand", t=0.45, turn=-70)


# Two armies, on their feet, halfway down, and on their knees
def army(side, down):
    made = []
    rng = random.Random(7 if side < 0 else 8)
    for row in range(5):
        for i in range(11):
            kind = rng.choice(["Soldier", "Soldier", "Shieldman", "Raider"] if side < 0 else ["Bandit", "Raider", "Soldier", "Crossbowman"])
            x = side * (3.6 + i * 1.25 + rng.uniform(-0.2, 0.2) + row * 0.35)
            who = dict(kind=kind, at=[x, 0, 1.5 - row * 2.1 + rng.uniform(-0.3, 0.3)], turn=-side * (80 + rng.uniform(-14, 14)), clip="idle", t=rng.uniform(0.01, 0.8))
            if down:
                who["mix"] = dict(clip="broken", t=0.5, by=down)
                who["lift"] = -0.02
            made.append(who)
    return made


for side, name in ((-1, "l"), (1, "r")):
    for down in (0, 0.5, 1):
        shot("c_%s%d" % (name, int(down * 2)), [1500, 640], [side * 9.6, 3.6, 17], [side * 9.6, 0.9, 0], fov=24, line=0.0022, figures=army(side, down))
one("c_sit", kind="Hero", mask=True, clip="idle", t=0.2, turn=0, size=(700, 700), tall=2.1, up=0.95, line=0.005)

# A village by the water: every house, every tree and everybody in it their own
def folk(look, clip, t, x, z, turn, weapon="", **more):
    return dict(kind="Hero", look=look, clip=clip, t=t, at=[x, 0, z], turn=turn, weapon=weapon, **more)


shot("e_village", [2200, 900], [1.0, 5.6, 25], [0.5, 2.0, 0], fov=24, line=0.0026, houses=[
    dict(at=[-9.6, -3.6], size=[6.4, 4.6], top=3.0, ridge=4.5, turn=14),
    dict(at=[-3.0, -9.0], size=[5.0, 4.0], top=2.7, ridge=4.0, turn=-22),
    dict(at=[3.6, -5.2], size=[7.6, 5.0], top=5.2, ridge=7.0, turn=-7, storeys=2),
    dict(at=[11.6, -8.2], size=[5.2, 4.2], top=2.8, ridge=4.1, turn=26),
    dict(at=[10.6, -1.6], size=[4.2, 3.2], top=2.4, ridge=3.4, turn=-16),
], props=[dict(kind=k, at=[x, 0, z], turn=t, scale=s) for k, x, z, t, s in [
    ("Pine", -5.2, -6.2, 30, 1.0), ("Pine", 7.6, -10.5, 140, 1.25), ("Pine", 14.2, -3.4, 250, 0.8), ("Bamboo", -13.4, -6.0, 0, 1.0), ("Bamboo", -12.6, -7.0, 80, 1.15), ("Bamboo", 0.2, -11.5, 30, 1.1),
    ("Jar", -6.2, -0.7, 0, 1.0), ("Jar", -5.6, -1.0, 60, 0.8), ("Jar", 8.0, -0.6, 0, 1.1), ("Rock", 14.0, 1.2, 40, 0.9), ("Rock", -13.2, 1.0, 110, 0.7), ("Grass", 6.4, 1.4, 0, 1.2), ("Grass", -9.4, 1.6, 0, 1.0)]],
    figures=[
    folk(15, "staff_part", 0.35, -8.4, 0.4, 35, "Staff"),  # sweeps before the door
    folk(3, "idle", 0.2, -3.5, 0.9, 65), folk(9, "fan_idle", 0.5, -2.5, 0.6, -70, "Fan"),  # talk
    folk(21, "gourd_idle", 0.4, 4.9, -1.6, 15, "Flask"),
    folk(6, "run", 0.22, 0.9, 1.4, 100, scale=0.68), folk(18, "run", 0.5, -0.4, 1.0, 95, scale=0.62),  # children
    folk(11, "cloud_open", 0.5, 7.0, 0.5, -30),  # morning practice
    folk(13, "idle", 0.6, 11.3, 1.0, -50),
])
shot("a_boat", [700, 420], [0, 2.2, 12], [0, 0.7, 0], fov=24, line=0.005, props=[dict(kind="Boat", at=[0, 0, 0], turn=8)], figures=[dict(kind="Hero", look=13, clip="staff_guard", t=0.2, weapon="Staff", at=[1.5, 0.3, 0], turn=-60)])
shot("e_boat", [700, 420], [0, 2.2, 12], [0, 0.7, 0], fov=24, line=0.005, props=[dict(kind="Boat", at=[0, 0, 0], turn=197), dict(kind="Jar", at=[0.5, 0.25, 0], scale=0.7)], figures=[dict(kind="Hero", look=8, clip="gourd_idle", t=0.4, at=[-1.1, 0.3, 0], turn=50)])

# War, as far as it is told
rng = random.Random(3)
shot("f_war", [1700, 700], [0, 2.2, 17], [0, 1.0, 0], fov=30, line=0.002, figures=[
    dict(kind=rng.choice(["Soldier", "Raider", "Bandit", "Shieldman"]), weapon="Spear" if rng.random() < 0.6 else "Dao", clip=rng.choice(["spear_charge", "spear_lift", "sabre_chop", "run", "broken", "stagger"]), t=rng.uniform(0.1, 0.5),
         turn=rng.choice([80, -80]) + rng.uniform(-25, 25), at=[-9.5 + i * 0.42 + rng.uniform(-0.3, 0.3), 0, rng.uniform(-6, 2.5)]) for i in range(46)])

# Five backs before a cloth, and who comes
five = [("Scholar", "", "idle"), ("Assassin", "", "idle"), ("Monk", "", "idle"), ("Soldier", "", "idle"), ("Lady", "", "idle")]
shot("g_five", [1700, 760], [0, 1.5, 11], [0, 0.95, 0], fov=18, line=0.003, figures=[dict(kind=k, weapon=w, clip=c, t=0.2, at=[(-2.75, -1.95, -1.1, 1.25, 2.4)[i], 0, (0.4, 1.0, 1.5, 1.0, 0.4)[i]], turn=180 + (12, 6, 0, -6, -12)[i]) for i, (k, w, c) in enumerate(five)])
for i, by in enumerate((1.0, 0.8, 0.55, 0.25, 0.0)):
    one("g_shade%d" % i, kind="Hero", clip="idle", t=0.2, mix=dict(clip="broken", t=0.5, by=by), turn=0, size=(520, 620), tall=2.4, up=0.88)
shot("g_stage", [1700, 420], [0, 2.4, 15], [0, 0.6, 0], fov=30, line=0.003, houses=[], decks=[dict(at=[0, -2], size=[13, 5], top=0.7)])

# The dream
rng = random.Random(12)
field = [(x + rng.uniform(-0.28, 0.28) + (row % 2) * 0.6, -row * 1.7 + rng.uniform(-0.3, 0.3), rng.randrange(24), rng.uniform(0, 0.8)) for row in range(17) for x in [(-row * 0.62 - 4.2) + i * 1.3 for i in range(int((row * 1.24 + 8.4) / 1.3) + 1)]]
for i, turn in enumerate((180, 146, 98, 46, 0)):  # they turn round, all in one movement; the heads go first
    shot("h_turn%d" % i, [1800, 900], [0, 3.0, 9.0], [0, 0.9, -6], fov=25, line=0.0022, figures=[
        dict(kind="Hero", look=n, clip="idle", t=t + 0.01, turn=turn, mask=i > 0, stare=1.55, at=[x, 0, z], bones={"head": [0, (0, -26, -30, -14, 0)[i], 0]}) for x, z, n, t in field])

json.dump(shots, open(sys.argv[1], "w"))
print(len(shots), "pictures")
