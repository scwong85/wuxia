"""Writes the cut of the opening film into data/films.json: what is seen when, and what is said. One minute."""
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
shot(15.2, 23.7, [[15.2, 0, -10, 1.0], [19.8, 0, 20, 1.08], [23.7, 0, 105, 1.55]], field + [
    layer("c_walk", [[15.2, 800, 455, 0.38], [20.2, 800, 580, 0.78]], even=True, frames=6, fps=7, show=[15.2, 20.25], alpha=[[15.6, 0], [16.6, 1]]),
    layer("c_sit", [800, 598, 0.36], show=[20.15, 99], reveal=[20.1, 20.7, "spread"]),
] + armies(0, [0, 99]) + [layer("c_mist", [[15, 640, 850, 2.2], [24, 960, 850, 2.2]], even=True, depth=1.3)], paper=0.9)
say(16.1, 19.8, "Then somebody in a white mask walked out between two armies,")
say(20.2, 23.2, "and sat down on the ground.")

# 4. One sentence
shot(23.3, 27.0, [[23.3, 0, 0, 1.0], [27.0, 0, -14, 1.13]], [
    layer("b_wash", [800, 450, 2.2], depth=0.4),
    layer("d_back", [800, 430, 0.86], depth=0.9, sway=[0.035, "top"], reveal=[23.3, 24.3, "down"]),
    layer("d_mask", [800, 430, 0.86], reveal=[23.5, 24.3, "spread"]),
    layer("d_front", [800, 405, 0.83], depth=1.15, sway=[0.06, "top"], reveal=[23.8, 24.7, "down"]),
    layer("d_ring", [[25.7, 800, 620, 0.12], [27.0, 800, 560, 2.7]], even=True, show=[25.7, 99], alpha=[[25.7, 0.9], [27.0, 0.35]]),
], paper=0.5)
shot(26.75, 30.7, [[26.75, 0, 40, 1.22], [30.7, 0, 0, 1.0]], field + [
    layer("c_sit", [800, 598, 0.36]),
    layer("d_ring", [[27.3, 800, 610, 0.1], [28.5, 800, 600, 2.6]], show=[27.3, 28.5], alpha=[[27.3, 0.8], [28.5, 0]]),
] + armies(0, [0, 27.62]) + armies(1, [27.62, 27.76]) + armies(2, [27.76, 99]) + [layer("c_mist", [800, 850, 2.2], depth=1.3)], paper=0.35)
say(23.9, 26.6, "It only took one sentence.")
say(28.0, 30.3, "And everybody agreed.")

# 5. Nine years
shot(30.3, 37.7, [[30.3, -60, 0, 1.02], [37.7, 60, 0, 1.10]], [
    layer("a_far", [800, 300], depth=0.3, alpha=[[0, 0.8]], reveal=[30.4, 31.6, "right"]),
    layer("a_sun", [800, 235, 1.1], depth=0.25, reveal=[30.6, 31.6, "spread"]),
    layer("e_birds", [[30.3, 300, 190, 0.9], [37.7, 1150, 150, 0.9]], even=True, depth=0.5, frames=4, fps=5),
    layer("e_row", [800, 560, 1.0], reveal=[30.6, 32.0, "right"]),
    layer("a_water", [800, 800], depth=1.1),
] + [layer("a_boat", [[30.3, 60 + i * 370, 725, 0.62], [37.7, 140 + i * 370, 725, 0.62]], even=True, depth=1.2, alpha=[[31.0, 0], [31.8, 1]]) for i in range(5)], paper=0.7)
say(30.9, 33.7, "They had nine years of peace after that.")
say(34.0, 37.0, "Not one fight. Not one new song, either.")

# 6. Nineteen days
shot(37.3, 44.5, [[37.3, 0, 0, 1.0], [42.2, 0, 0, 1.08], [44.5, 0, 0, 1.08]], [
    layer("f_war", [[37.3, 760, 470, 1.15], [42.5, 850, 470, 1.22]], even=True, depth=0.6, alpha=[[37.6, 0], [39.5, 0.5], [41.8, 0.85]]),
    layer("f_tally", [800, 420, 0.98], reveal=[37.9, 41.7, "written"]),
    layer("f_wipe", [800, 450, 2.0], reveal=[42.1, 43.0, "right"], still=1),
], paper=0.5)
say(37.9, 41.7, "As for the nineteen days that came next,")
say(42.7, 44.3, "people don't talk about them.")

# 7. An empty place
shot(44.3, 50.8, [[44.3, 0, 40, 1.0], [50.8, 0, -30, 1.16]], [
    layer("g_dusk", [800, 450, 2.1], depth=0.3),
    layer("g_stage", [800, 400, 0.98], depth=0.8),
    layer("g_shade", [810, 385, 1.42], depth=0.8, frames=5, frame=[[0, 0], [47.6, 1], [47.85, 2], [48.1, 3], [48.35, 4]], alpha=[[46.0, 0], [47.2, 0.7], [48.4, 0.9]]),
    layer("g_seats", [800, 690, 0.82], depth=0.95),
    layer("g_five", [800, 700, 1.0], depth=1.25),
], paper=0.7, colour="#4c4d55")
say(44.9, 47.7, "Last autumn five people sat down and left a sixth place empty.", light=True)
say(48.3, 50.4, "Somebody took it.", light=True)

# 8. The dream
shot(50.4, 56.9, [[50.4, 0, 0, 1.0], [54.2, 0, 0, 1.06], [55.35, 0, -12, 1.10], [55.42, 0, 10, 1.32], [56.9, 0, 20, 1.42]], [
    layer("h_sky", [800, 420, 2.1], depth=0.3, alpha=[[50.4, 0], [51.0, 1]]),
    layer("h_back", [[54.0, 800, 500, 1.02], [55.35, 800, 488, 1.06]], show=[0, 55.4], alpha=[[50.5, 0], [51.2, 1]]),
    layer("h_turn", [800, 488, 1.06], show=[55.4, 99]),
    layer("c_mist", [[50, 700, 330, 2.1], [57, 900, 330, 2.1]], even=True, depth=0.5, alpha=[[0, 0.35]]),
], paper=0.6, colour="#2a2930")
say(51.0, 53.9, "And you've had the same dream every night since.", light=True)

# 9. Morning
shot(56.5, 60, [[56.5, 0, 20, 1.0], [60, 20, 0, 1.08]], [
    layer("a_far", [800, 260, 0.9], depth=0.3, alpha=[[56.8, 0], [57.8, 0.6], [59.1, 0.6], [59.9, 0]]),
    layer("i_mill", [800, 500], reveal=[56.7, 57.9, "spread"], alpha=[[59.1, 1], [59.9, 0]]),
    layer("i_broom", [1360, 590, 0.72], depth=1.3, reveal=[57.1, 57.9, "down"], alpha=[[59.1, 1], [59.9, 0]]),
    layer("i_leaf", [800, 450, 0.5], depth=1.3, drift=12, alpha=[[57.0, 0], [57.6, 1], [59.2, 1], [59.9, 0]]),
], paper=0.45, leaves=59.1)
say(57.4, 59.7, "Prologue: The Spring Trial", title=True)

json.dump({"opening": {"seconds": 60, "track": "opening", "shots": shots, "lines": lines}}, open(DATA, "w"), ensure_ascii=False, indent="\t")
