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
for i in range(6):
    one("c_walk%d" % i, kind="Hero", mask=True, clip="idle", mix=dict(clip="run", t=0.02 + i * 0.105, by=0.42), turn=30, size=(420, 560), tall=2.4, up=0.88, line=0.006)
one("c_sit", kind="Hero", mask=True, clip="idle", t=0.2, turn=0, size=(700, 700), tall=2.1, up=0.95, line=0.005)

# Too even a village
shot("e_house", [900, 620], [0, 3.4, 20], [0, 2.1, 0], fov=24, line=0.003, houses=[dict(at=[0, -2.4], size=[6, 4.4], top=3.0, ridge=4.4)],
     figures=[dict(kind="Hero", look=n, clip="idle", t=0.1, turn=0, at=[-1.6 + 1.6 * i, 0, 1.4]) for i, n in enumerate((3, 17, 15))])
shot("a_boat", [700, 420], [0, 2.2, 12], [0, 0.7, 0], fov=24, line=0.005, props=[dict(kind="Boat", at=[0, 0, 0], turn=8)], figures=[dict(kind="Hero", look=13, clip="staff_guard", t=0.2, weapon="Staff", at=[1.5, 0.3, 0], turn=-60)])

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
for name, turn, mask in (("h_back", 180, False), ("h_turn", 0, True)):
    shot(name, [1800, 900], [0, 3.0, 9.0], [0, 0.9, -6], fov=25, line=0.0022, figures=[
        dict(kind="Hero", look=n, clip="idle", t=t + 0.01, turn=turn, mask=mask, at=[x, 0, z]) for x, z, n, t in field])

# Morning
shot("i_mill", [1800, 900], [-3.5, 2.6, 17], [1.2, 2.3, -4], fov=34, line=0.0026, houses=[dict(at=[2.2, -5.4], size=[8, 5], top=3.1, ridge=4.6, turn=-8)],
     props=[dict(kind="Jar", at=p) for p in ([-3.0, 0, -1.6], [-2.2, 0, -2.1], [-3.5, 0, -0.8], [6.6, 0, -1.8], [7.4, 0, -2.3])] + [dict(kind="Pine", at=[-6.6, 0, -3.4], turn=40)])

json.dump(shots, open(sys.argv[1], "w"))
print(len(shots), "pictures")
