"""The parts a hero is put together from. The game joins them into one mesh and paints them (scripts/view/outfit.gd), so
here every vertex only says what it is: one of the ROLES, written as a colour that nothing else uses.

All parts fit the same skeleton. What touches the body exists twice, for a man ("_m") and for a woman ("_w").
"""
import math

import costume as c
import heads

# The game knows these by the same order, see Outfit.ROLES.
NAMES = ["skin", "hair", "cloth", "second", "trim", "sash", "legs", "boot", "sole", "lip", "white", "iris", "ink", "brow", "gold", "thing", "cord"]
ROLES = {name: ((i % 3) / 2, (i // 3 % 3) / 2, (i // 9) / 2) for i, name in enumerate(NAMES)}
R = type("Roles", (), ROLES)


def woman(p):
    """Moves a point of the man's body or clothes to where it is on a woman. The joints stay where they are."""
    x, y, z = p
    side = abs(x)
    if side > 0.215 and z > 1.2:  # arms: thinner around the same bones
        k = c.smooth(0.215, 0.30, side) * 0.16
        return (x, y + (0.066 - y) * k, z + (1.441 - z) * k)
    waist = c.bump(z, 1.13, 0.10) * 0.13
    chest = c.bump(z, 1.40, 0.10) * 0.07
    neck = c.smooth(1.47, 1.53, z) * 0.14 * c.smooth(1.60, 1.57, z)
    hips = c.bump(z, 0.93, 0.10) * 0.04
    x *= 1 - waist - chest - neck + hips
    y = 0.02 + (y - 0.02) * (1 - waist * 0.8 - neck)
    if y < 0:
        y -= 0.016 * c.bump(z, 1.325, 0.050) * c.bump(side, 0.060, 0.050)
    if z < 0.75:  # legs
        k = 0.10
        x += ((0.089 if x > 0 else -0.089) - x) * k if side < 0.2 and z < 0.4 else 0.0
    return (x, y, z)


def body(source, part, gender):
    """Neck, hands and legs. A robe always hides the rest."""
    def tone(p):
        if abs(p.x) > 0.70:
            return R.skin
        if p.z > 0.95:
            return R.cloth
        return R.sole if p.z < 0.030 else R.boot if p.z < 0.26 else R.legs
    obj = part(source, 2500, tone, 0.42, lambda v: v.z > 1.575 and abs(v.x) < 0.2)
    if gender == "w":
        for v in obj.data.vertices:
            v.co = woman(v.co)
    shape = c.Shape()
    heads.neck(shape, R.skin, 0.84 if gender == "w" else 1.0)
    return [obj, shape.build("part")]


def head(kind):
    def build(s):
        one = heads.Head(heads.FACES[kind])
        one.build(s, R.skin)
        one.marks(s, {"ink": R.ink, "brow": R.brow, "lip": R.lip})
    return build


def eyes(face, kind):
    return lambda s: heads.Head(heads.FACES[face]).eyes(s, {"white": R.white, "iris": R.iris, "ink": R.ink}, kind)


# --- Hair. It fits every head, because the skull is the same.

def bun(s, high=0.0, big=1.0, tone=None, band=None):
    s.tube([((0, 0.045, 1.845 + d * big + high), r * big, r * big) for d, r in ((-0.030, 0.020), (0.0, 0.040), (0.035, 0.044), (0.062, 0.022), (0.066, 0.004))], 10, "DEF-head", tone or R.hair)
    s.tube([((0, 0.045, 1.845 + d + high), 0.031 * big, 0.031 * big) for d in (-0.022, -0.004)], 10, "DEF-head", band or R.sash)


def fall(s, path, sides=9, tone=None):
    """Hair that hangs down the back and follows the shoulders."""
    def weights(p):
        up, low = c.smooth(1.42, 1.64, p.z), c.smooth(1.30, 1.05, p.z)
        return {"DEF-head": up, "DEF-spine.003": (1 - up) * (1 - low), "DEF-spine.001": (1 - up) * low}
    s.tube(path, sides, weights, tone or R.hair)


def locks(s, reach=1.52):
    """A strand before each ear."""
    for sign in (-1, 1):
        s.tube([((sign * x, y, z), a, b) for x, y, z, a, b in ((0.080, -0.030, 1.745, 0.006, 0.012), (0.088, -0.034, 1.68, 0.008, 0.012), (0.086, -0.040, 1.60, 0.008, 0.010), (0.078, -0.052, reach, 0.002, 0.003))],
               6, "DEF-head", R.hair, 0.0, 0.6)


def topknot(s):
    heads.Head({}).cap(s, R.hair)
    bun(s)
    fall(s, [((0, 0.095, 1.74), 0.03, 0.02), ((0, 0.140, 1.62), 0.055, 0.028), ((0, 0.165, 1.45), 0.050, 0.026), ((0, 0.178, 1.24), 0.012, 0.010)], 8)


def pinned(s):
    heads.Head({}).cap(s, R.hair, 0.013)
    fall(s, [((0, 0.09, 1.76), 0.07, 0.03), ((0, 0.135, 1.62), 0.088, 0.035), ((0, 0.160, 1.42), 0.085, 0.032), ((0, 0.172, 1.20), 0.060, 0.026), ((0, 0.185, 1.00), 0.010, 0.010)])
    for sign in (-1, 1):
        s.tube([((sign * 0.040, 0.040, 1.70 + d), r, r * 0.8) for d, r in ((0.115, 0.02), (0.145, 0.040), (0.180, 0.038), (0.203, 0.015))], 8, "DEF-head", R.hair)
    s.tube([((x, 0.040, 1.856), r, r) for x, r in ((-0.125, 0.005), (0.110, 0.005), (0.120, 0.015), (0.140, 0.004))], 6, "DEF-head", R.gold, 0.0, 0.6, axis="x")
    locks(s)


def ponytail(s):
    heads.Head({}).cap(s, R.hair)
    s.tube([((0, y, z), r, r) for y, z, r in ((0.085, 1.815, 0.026), (0.105, 1.832, 0.028))], 9, "DEF-head", R.sash)
    fall(s, [((0, 0.10, 1.835), 0.020, 0.020), ((0, 0.150, 1.845), 0.034, 0.024), ((0, 0.185, 1.78), 0.044, 0.030), ((0, 0.195, 1.60), 0.046, 0.030), ((0, 0.200, 1.38), 0.036, 0.024), ((0, 0.205, 1.16), 0.006, 0.006)])
    locks(s, 1.57)


def loose(s):
    """Half of it tied up, the rest open over the shoulders."""
    heads.Head({}).cap(s, R.hair, 0.014)
    bun(s, -0.004, 0.72)
    fall(s, [((0, 0.08, 1.77), 0.082, 0.040), ((0, 0.115, 1.62), 0.110, 0.045), ((0, 0.150, 1.44), 0.128, 0.040), ((0, 0.168, 1.22), 0.105, 0.030), ((0, 0.180, 1.05), 0.040, 0.012)], 11)
    locks(s, 1.46)


def pointed(s):
    one = heads.Head({})
    one.moustache(s, R.hair)
    one.goatee(s, R.hair, True)


def short(s):
    one = heads.Head({})
    one.moustache(s, R.hair)
    one.goatee(s, R.hair)


# --- What people of the story wear on the head. It takes the place of the hair and brings the hair below it.

def _cloth_cap(s, tone, rows, edge):
    """A cloth that lies on the hair. rows: (share of the way to the crown, distance from the skull); edge: (turn, height)."""
    one, count, rings = heads.Head({}), 32, []
    for share, away in rows:
        ring = []
        for i in range(count):
            turn = math.tau * i / count
            turn = turn if turn <= math.pi else turn - math.tau
            k = next(k for k in range(len(edge) - 1) if abs(turn) <= edge[k + 1][0])
            low = edge[k][1] + (edge[k + 1][1] - edge[k][1]) * c.smooth(edge[k][0], edge[k + 1][0], abs(turn))
            x, y, z = one.round(turn, low + (heads.TOP - low) * share, away)
            ring.append(s.add((x, y, z + away * c.smooth(0.05, 0.45, share)), heads.HEAD, tone))
        rings.append(ring)
    s.loft(rings)


def hooded(s):
    """九姨: a hood of the cloth of her coat, open around the face, and a scarf wound twice around the neck."""
    heads.Head({}).cap(s, R.hair)
    hang = lambda z: {"DEF-head": c.smooth(1.50, 1.62, z), "DEF-spine.003": 1 - c.smooth(1.50, 1.62, z)}
    rings = []
    # From the lining around the brow edge to the back: how far back, half width, height, and how far down it closes.
    for y, wide, top in ((0.030, 0.098, 1.858), (-0.040, 0.099, 1.852), (-0.066, 0.104, 1.856), (-0.062, 0.113, 1.868), (-0.020, 0.120, 1.884),
                         (0.040, 0.122, 1.886), (0.090, 0.112, 1.862), (0.128, 0.088, 1.815), (0.146, 0.050, 1.755), (0.154, 0.0, 1.700)):
        side = [(wide * k, 1.70 - d) for k, d in ((0.84, 0.17), (0.92, 0.11), (0.98, 0.05))]
        arch = [(wide * math.cos(math.pi * i / 12), 1.70 + (top - 1.70) * math.sin(math.pi * i / 12)) for i in range(13)]
        line = [*side, *arch, *((-x, z) for x, z in reversed(side))]
        rings.append([s.add((x, y + 0.016 * c.smooth(1.70, 1.53, z) * (1 if y < 0 else -1), z), hang(z), R.cloth) for x, z in line])
    s.loft(rings, closed=False, cap=False)
    wound = lambda p: {"DEF-head": c.smooth(1.53, 1.62, p.z), "DEF-spine.003": 1 - c.smooth(1.53, 1.62, p.z)}
    s.tube([((0, y, z), a, b) for y, z, a, b in ((0.020, 1.450, 0.095, 0.095), (0.016, 1.468, 0.136, 0.126), (0.014, 1.500, 0.140, 0.132), (0.012, 1.520, 0.122, 0.118),
            (0.010, 1.530, 0.128, 0.126), (0.010, 1.556, 0.120, 0.122), (0.012, 1.576, 0.100, 0.106), (0.014, 1.566, 0.070, 0.074))], 16, wound, R.trim, cap=False)


def kerchief(s):
    """Your aunt: a cloth tied behind, which leaves the hair at the brow free, and a low knot of hair."""
    heads.Head({}).cap(s, R.hair, 0.012)
    _cloth_cap(s, R.trim, ((0.0, 0.010), (0.02, 0.019), (0.25, 0.022), (0.5, 0.023), (0.75, 0.024), (1.0, 0.026)),
               ((0.0, 1.812), (0.7, 1.806), (1.4, 1.770), (2.1, 1.690), (2.7, 1.655), (3.2, 1.648)))
    s.tube([((0, y, z), a, b) for y, z, a, b in ((0.110, 1.650, 0.018, 0.014), (0.128, 1.632, 0.036, 0.030), (0.132, 1.606, 0.040, 0.032), (0.122, 1.578, 0.022, 0.018), (0.116, 1.570, 0.004, 0.004))], 9, "DEF-head", R.hair)
    s.tube([((0, 0.126 + d, 1.668), r, r) for d, r in ((-0.016, 0.014), (0.0, 0.019), (0.016, 0.012))], 7, "DEF-head", R.trim, axis="y")
    for sign in (-1, 1):
        s.tube([((sign * x, y, z), a, 0.007) for x, y, z, a in ((0.008, 0.136, 1.668, 0.010), (0.036, 0.150, 1.648, 0.022), (0.060, 0.156, 1.612, 0.020), (0.070, 0.158, 1.590, 0.003))], 6, "DEF-head", R.trim)


def cloth_hat(s):
    """The mender: a soft cap with a turned-up band, whose top falls to the back."""
    heads.Head({}).cap(s, R.hair)
    edge = ((0.0, 1.772), (0.9, 1.770), (1.6, 1.752), (2.4, 1.728), (3.2, 1.722))
    _cloth_cap(s, R.trim, ((0.0, 0.010), (0.02, 0.019), (0.42, 0.025), (0.50, 0.018), (1.0, 0.014)), edge)
    s.tube([((0, y, z), a, b) for y, z, a, b in ((0.004, 1.800, 0.090, 0.108), (0.008, 1.822, 0.103, 0.124), (0.014, 1.856, 0.100, 0.120), (0.022, 1.886, 0.080, 0.098), (0.030, 1.902, 0.046, 0.058), (0.034, 1.906, 0.004, 0.004))], 16, "DEF-head", R.trim)
    s.tube([((0, y, z), a, b) for y, z, a, b in ((0.085, 1.892, 0.030, 0.020), (0.125, 1.872, 0.060, 0.034), (0.150, 1.832, 0.062, 0.032), (0.152, 1.796, 0.042, 0.024), (0.146, 1.780, 0.006, 0.006))], 10, "DEF-head", R.trim)


# --- Clothes: what a hero chooses, and the three robes that are found on the road.

def robe(s):
    c.neckband(s, R.second)
    c.robe(s, R.cloth, 0.42, 1.0, 18, hem=(R.trim, 0.0))
    c.sleeves(s, R.cloth, 1.15, 12, trim=(R.trim, 0.0))
    c.collar(s, R.trim)
    c.sash(s, R.sash, 0.0, 18)


def gown(s):
    c.neckband(s, R.second)
    c.robe(s, R.cloth, 0.24, 1.15, 18, hem=(R.trim, 0.0))
    c.robe(s, R.second, 0.70, 0.95, 18)
    c.sleeves(s, R.cloth, 1.5, 12, trim=(R.trim, 0.0))
    c.collar(s, R.trim)
    c.sash(s, R.sash, 0.0, 16)


def monk(s):
    c.neckband(s, R.cloth)
    c.robe(s, R.cloth, 0.40, 0.85, 14, hem=(R.trim, 0.0))
    c.sleeves(s, R.cloth, 1.0, 10, trim=(R.trim, 0.0))
    c.shoulder_cloth(s, R.second)
    c.sash(s, R.sash, 0.0, 12)


def hemp(s):
    c.neckband(s, R.second)
    c.robe(s, R.cloth, 0.52, 0.85, 14, hem=(R.trim, 0.0))
    c.sleeves(s, R.cloth, 0.80, 10, trim=(R.trim, 0.0))
    c.collar(s, R.second)
    c.sash(s, R.sash, 0.0, 14)


def quilted(s):
    c.neckband(s, R.second)
    c.robe(s, R.cloth, 0.24, 1.15, 18, hem=(R.trim, 0.0))
    c.robe(s, R.second, 0.72, 0.95, 16)
    c.sleeves(s, R.cloth, 1.35, 12, trim=(R.trim, 0.0))
    c.mantle(s, R.second, 0.14, 1.06)
    c.collar(s, R.trim)
    c.sash(s, R.sash, 0.0, 16)


def scholar(s):
    c.neckband(s, R.second)
    c.robe(s, R.cloth, 0.22, 1.1, 18, hem=(R.trim, 0.0))
    c.sleeves(s, R.cloth, 1.55, 12, trim=(R.trim, 0.0))
    c.mantle(s, R.second, 0.11, 0.98)
    c.collar(s, R.trim)
    c.sash(s, R.sash, 0.0, 16)


# --- What hangs at the belt or around the neck

def beads(s):
    c.beads(s, R.thing)


def _cord(s, low):
    x = -0.085
    follow = lambda p: c.skirt_weights(p)
    s.tube([((x, -0.128 - (1.10 - z) * 0.18, z), 0.006, 0.006) for z in (1.10, low)], 5, follow, R.cord)
    return x, follow


def ring(s):
    """清玉: a ring of jade with a tassel."""
    import math
    x, follow = _cord(s, 0.985)
    rows = []
    for i in range(14):
        a = math.tau * i / 14
        rows.append([s.add((x + math.cos(a) * (0.034 + 0.015 * u), -0.158 + 0.011 * v, 0.945 + math.sin(a) * (0.034 + 0.015 * u)), {"DEF-hips": 1.0}, R.thing) for u, v in ((-1, 0), (0, -1), (1, 0), (0, 1))])
    s.loft(rows + [rows[0]], cap=False)
    s.tube([((x, -0.158 - d * 0.1, 0.895 - d), r, r) for d, r in ((0, 0.008), (0.03, 0.017), (0.13, 0.024))], 7, follow, R.cord)


def tooth(s):
    """虎牙, in a golden cap."""
    x, follow = _cord(s, 0.99)
    s.tube([((x, -0.154, z), r, r) for z, r in ((0.995, 0.014), (0.965, 0.024))], 8, {"DEF-hips": 1.0}, R.gold)
    s.tube([((x + dx, -0.156, z), r, r) for dx, z, r in ((0, 0.966, 0.022), (0.004, 0.92, 0.019), (0.016, 0.87, 0.011), (0.034, 0.835, 0.002))], 8, {"DEF-hips": 1.0}, R.thing)


HAIR = {"Topknot": topknot, "Pinned": pinned, "Ponytail": ponytail, "Loose": loose}
BEARDS = {"Short": short, "Pointed": pointed}
CLOTHES = {"Robe": robe, "Gown": gown, "Monk": monk, "Hemp": hemp, "Quilted": quilted, "Scholar": scholar}
HATS = {"Hood": hooded, "Kerchief": kerchief, "Cap": cloth_hat}
PENDANTS = {"Beads": beads, "Ring": ring, "Tooth": tooth}


def parts(source, part, together, build):
    """together(name, objects) joins and binds; build(function) makes an object from a Shape."""
    def for_woman(make):
        def made(s):
            make(s)
            s.points = [type(p)(woman(p)) for p in s.points]
        return made
    kept, c.INK = c.INK, R.ink  # the dark inside of robes
    for gender in "mw":
        together("Body_" + gender, body(source, part, gender))
        for name, make in CLOTHES.items():
            together(f"Wear_{name}_{gender}", [build(for_woman(make) if gender == "w" else make)])
    for kind in heads.FACES:
        together("Head_" + kind, [build(head(kind))])
        for name in heads.EYES:
            together(f"Eyes_{name}_{kind}", [build(eyes(kind, name))])
    for prefix, group in (("Hair_", HAIR), ("Hat_", HATS), ("Beard_", BEARDS), ("Hang_", PENDANTS)):
        for name, make in group.items():
            together(prefix + name, [build(make)])
    c.INK = kept
