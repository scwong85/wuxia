"""Writes the cut of the opening film into data/films.json: what is seen when, and what is said. Not quite a minute."""
import json
import os

DATA = os.path.join(os.path.dirname(__file__), "../../data/films.json")
shots, lines = [], []


def shot(start, end, camera, layers, **more):
    shots.append(dict({"from": start, "to": end, "camera": camera, "layers": layers}, **more))


def layer(art, at, **more):
    at = at if isinstance(at[0], list) else [[0] + at]
    return dict(art=art, at=[(one + [1.0])[:4] for one in at], **more)


def say(start, end, text, **more):
    lines.append(dict({"from": start, "to": end, "text": text}, **more))


# 1. A drop of ink becomes a land
shot(0, 7.6, [[0, 0, 10, 1.0], [7.6, 60, -20, 1.14]], [
    layer("a_far", [800, 330], depth=0.35, reveal=[1.0, 3.6, "spread"]),
    layer("a_sun", [1090, 235, 0.62], depth=0.3, reveal=[3.0, 4.8, "spread"]),
    layer("a_mid", [800, 400], depth=0.7, reveal=[1.7, 4.3, "spread"]),
    layer("c_mist", [[0, 700, 610, 2.0], [7.6, 860, 600, 2.0]], even=True, depth=0.8, alpha=[[2.5, 0], [4, 0.8]]),
    layer("a_water", [800, 735], depth=0.9, reveal=[2.4, 4.8, "right"]),
    layer("a_boat", [[3.6, 1130, 690, 0.42], [7.6, 960, 700, 0.44]], even=True, alpha=[[3.8, 0], [4.8, 1]]),
    layer("a_near", [800, 640], depth=1.35, reveal=[2.9, 5.2, "up"]),
    layer("a_drop", [[0.15, 800, -60, 0.05], [0.7, 800, 360, 0.09]], show=[0.15, 0.7]),
    layer("a_drop", [[0.7, 800, 360, 0.25], [1.1, 800, 360, 0.8], [3.4, 800, 360, 0.95]], show=[0.7, 3.5], alpha=[[1.5, 1], [3.3, 0]], reveal=[0.62, 1.1, "spread"]),
])
say(2.4, 6.8, "There were six schools in the river country, and all six were right.")

# 2. Sixty years
shot(7.1, 9.75, [[7.1, 0, 0, 1.0], [7.9, 0, 0, 1.04], [8.02, 14, -10, 1.10], [8.2, 0, 0, 1.07], [9.75, 20, 0, 1.12]], [
    layer("b_wash", [800, 450, 2.1], depth=0.4),
    layer("b1_r", [[7.1, 1300, 520, 1.15], [7.95, 1090, 520, 1.15], [9.75, 1130, 524, 1.15]], alpha=[[7.2, 0], [7.5, 1]]),
    layer("b1_l", [[7.1, 330, 520, 1.1], [7.95, 610, 510, 1.1], [9.75, 640, 510, 1.1]], alpha=[[7.2, 0], [7.45, 1]]),
    layer("b1_cut", [800, 450], reveal=[7.86, 8.1, "right"], alpha=[[9.0, 1], [9.7, 0.4]]),
], paper=0.4)
shot(9.45, 12.15, [[9.45, 0, 0, 1.0], [10.3, 0, 0, 1.04], [10.42, -14, 12, 1.10], [10.6, 0, 0, 1.07], [12.15, -20, 0, 1.12]], [
    layer("b_wash", [800, 450, -2.1], depth=0.4),
    layer("b2_r", [[9.45, 1260, 600, 1.05], [10.35, 1090, 590, 1.05], [12.15, 1070, 590, 1.05]], alpha=[[9.6, 0], [9.9, 1]]),
    layer("b2_l", [[9.45, 330, 200, 0.9], [10.35, 520, 440, 0.9], [12.15, 535, 450, 0.9]], alpha=[[9.6, 0], [9.85, 1]]),
    layer("b2_cut", [800, 450], reveal=[10.26, 10.5, "left"], alpha=[[11.4, 1], [12.1, 0.4]]),
], paper=0.4)
shot(11.85, 15.6, [[11.85, 0, 0, 1.0], [12.7, 0, 0, 1.04], [12.82, 14, 12, 1.10], [13.0, 0, 0, 1.07], [15.6, 0, -10, 1.16]], [
    layer("b_wash", [800, 450, 2.1], depth=0.4),
    layer("b3_r", [[11.85, 1300, 500, 1.05], [12.75, 1130, 500, 1.05], [15.6, 1150, 500, 1.05]], alpha=[[12.0, 0], [12.3, 1]]),
    layer("b3_l", [[11.85, 260, 560, 0.95], [12.75, 500, 410, 0.95], [15.6, 530, 425, 0.95]], alpha=[[12.0, 0], [12.25, 1]]),
    layer("b3_cut", [800, 450], reveal=[12.66, 12.95, "right"], alpha=[[14.2, 1], [15.4, 0.4]]),
], paper=0.4)
say(7.7, 11.1, "They fought about it for sixty years.")
say(11.7, 15.0, "By the end, nobody could have told you why.")


# 3. Somebody sits down
def armies(which, show, near=1.0):
    return [layer("c_l%d" % which, [-65, 560, near], show=show), layer("c_r%d" % which, [1665, 560, near], show=show)]


field = [layer("a_far", [800, 280, 0.95], depth=0.3, alpha=[[0, 0.6]]), layer("c_mist", [800, 470, 2.0], depth=0.5)]
shot(15.2, 25.4, [[15.2, 0, -10, 1.0], [20.9, 0, 60, 1.26], [21.43, 0, 60, 1.27], [25.4, 0, 5, 1.03]], field + [
    layer("c_sit", [800, 598, 0.36], alpha=[[16.29, 0], [18.3, 1]]),
    layer("d_ring", [[21.0, 800, 610, 0.1], [22.4, 800, 600, 2.6]], show=[21.0, 22.4], alpha=[[21.0, 0.8], [22.4, 0]]),
] + armies(0, [0, 21.43]) + armies(1, [21.43, 21.57]) + armies(2, [21.57, 99]) + [layer("c_mist", [[15, 640, 850, 2.2], [26, 960, 850, 2.2]], even=True, depth=1.3)], paper=0.9)
say(16.0, 19.7, "Then one day somebody in a white mask walked out between two armies and sat down.")
say(20.0, 22.1, "It only took one sentence.")
say(22.7, 24.9, "And everybody agreed.")

# 4. Nine years
shot(25.0, 31.7, [[25.0, -50, 0, 1.02], [31.7, 50, 4, 1.10]], [
    layer("a_far", [800, 270], depth=0.3, alpha=[[0, 0.8]], reveal=[25.1, 26.3, "right"]),
    layer("a_sun", [600, 205, 0.6], depth=0.25, reveal=[25.3, 26.3, "spread"]),
    layer("e_far", [[25.0, 1290, 150, 0.6], [31.7, 1440, 110, 0.55]], even=True, depth=0.4, frames=8, fps=9, alpha=[[25.6, 0], [26.4, 1]]),
    layer("e_birds", [[25.0, 60, 190, 0.8], [28.4, 330, 130, 0.78], [31.7, 640, 92, 0.72]], even=True, depth=0.5, frames=8, fps=10, alpha=[[25.5, 0], [26.3, 1]]),
    layer("e_smoke", [190, 150, 0.62], depth=0.9, sway=[0.05, "bottom"], alpha=[[26.0, 0], [27.2, 0.75]]),
    layer("e_village", [800, 510, 0.86], reveal=[25.2, 26.5, "right"]),
    layer("a_water", [800, 800], depth=1.1, alpha=[[25.4, 0], [26.1, 1]]),
    layer("e_boat", [[25.0, 1390, 694, 0.4], [31.7, 1345, 694, 0.4]], even=True, depth=1.05, alpha=[[25.9, 0], [26.7, 0.9]]),
    layer("a_boat", [[25.0, 215, 700, 0.6], [31.7, 400, 704, 0.61]], even=True, depth=1.25, alpha=[[25.6, 0], [26.4, 1]]),
], paper=0.7)
say(25.6, 28.0, "They had nine years of peace after that.")
say(28.3, 31.1, "Not one fight. Not one new song, either.")

# 5. Nineteen days
shot(31.2, 38.4, [[31.2, 0, 0, 1.0], [36.1, 0, 0, 1.08], [38.4, 0, 0, 1.08]], [
    layer("f_war", [[31.2, 760, 470, 1.15], [36.4, 850, 470, 1.22]], even=True, depth=0.6, alpha=[[31.5, 0], [33.4, 0.5], [35.7, 0.85]]),
    layer("f_tally", [800, 420, 0.98], reveal=[31.8, 35.6, "written"]),
    layer("f_wipe", [800, 450, 2.0], reveal=[36.0, 36.9, "right"], still=1),
], paper=0.5)
say(31.8, 35.6, "As for the nineteen days that came next,")
say(36.6, 38.2, "people don't talk about them.")

# 6. An empty place
shot(38.2, 44.7, [[38.2, 0, 40, 1.0], [44.7, 0, -30, 1.16]], [
    layer("g_dusk", [800, 450, 2.1], depth=0.3),
    layer("g_stage", [800, 400, 0.98], depth=0.8),
    layer("g_shade", [810, 385, 1.42], depth=0.8, frames=5, frame=[[0, 0], [41.5, 1], [41.75, 2], [42.0, 3], [42.25, 4]], alpha=[[39.9, 0], [41.1, 0.7], [42.3, 0.9]]),
    layer("g_seats", [800, 690, 0.82], depth=0.95),
    layer("g_five", [800, 700, 1.0], depth=1.25),
], paper=0.7, colour="#4c4d55")
say(38.8, 41.6, "Last autumn five people sat down and left a sixth place empty.", light=True)
say(42.2, 44.3, "Somebody took it.", light=True)

# 7. The dream. The turn, each step nearer and the black fall on beats of the music, see art/make_battle_music.py: 28 bars and 30 bars at 140 beats a minute
TURN, BLACK, END = 48.0, 51.43, 53.0
turns = [0, TURN, TURN + 0.09, TURN + 0.18, TURN + 0.27, 99]
nearer = [[TURN + 0.27, 1.14], [TURN + 0.45, 1.24]]
for at, zoom in ((48.86, 1.34), (49.71, 1.48), (50.14, 1.66), (50.57, 1.84)):
    nearer += [[at, nearer[-1][1] + 0.02], [at + 0.07, zoom]]
nearer.append([BLACK, 2.0])
shot(44.3, BLACK + 0.02, [[44.3, 0, 0, 1.0], [TURN, 0, -8, 1.09]] + [[t, 0, round(-10 - 40 * (z - 1.14), 1), z] for t, z in nearer], [
    layer("h_sky", [800, 420, 2.1], depth=0.3, alpha=[[44.3, 0], [44.9, 1]]),
] + [layer("h_turn%d" % i, [800, 490, 1.04], show=[round(turns[i], 2), round(turns[i + 1], 2)], **({"alpha": [[44.4, 0], [45.1, 1]]} if i == 0 else {})) for i in range(5)] + [
    layer("c_mist", [[44, 700, 330, 2.1], [52, 900, 330, 2.1]], even=True, depth=0.5, alpha=[[0, 0.35], [TURN, 0.35], [TURN + 0.5, 0.12]]),
], paper=0.6, colour="#2a2930")
say(44.8, 47.7, "And you've had the same dream every night since.", light=True)
shot(BLACK, END, [[BLACK, 0, 0, 1.0]], [], colour="#0c0b0e")

json.dump({"opening": {"seconds": END, "track": "opening", "shots": shots, "lines": lines}}, open(DATA, "w"), ensure_ascii=False, indent="\t")
