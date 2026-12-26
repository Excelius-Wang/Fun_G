"""Four who dig salt, on their way home. Nobody of them has a name. Legs, trunks and a face or two are cut from the drivers' sheet and dyed; hats, cloths, baskets,
arms and everything that walks is painted. Light from the left, as on everybody here.

boot    sits on a crate and shakes the salt out of a boot          cloth   ties a cloth over the full baskets
basket  comes up with a full back-basket and goes home             last    stands at the end of the line of pots, his back to us, a basket on it"""
import os
import numpy as np
from puppet import *

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "../../../godot/opening/art")
CELL, FOOT, MID = (170, 156), 136, 85
INK, EDGE = "1b1419", "21171a"
LINES = (INK, EDGE, "30221d")
SKIN = [(-9, "94613e"), (-0.6, "bb8257"), (-0.15, "d99665"), (0.55, "f8c292")]
SKIN_FAR = [(-9, "94613e"), (0.0, "bb8257")]
src = np.array(Image.open(os.path.join(ART, "drivers.png")).convert("RGBA"))
X, Y = places(blank(CELL))


def cut(cx, cy, table, ox):
    """table: row or (first row, last row) -> (first column, last column), or several of them. In the cell the ground of the picture, row 160, is at FOOT."""
    o = blank(CELL)
    for rows, cols in table.items():
        for y in range(rows[0], rows[1] + 1) if isinstance(rows, tuple) else (rows,):
            for a, b in cols if isinstance(cols, list) else [cols]:
                o[y - 160 + FOOT, a + ox:b + 1 + ox] = src[cy * 180 + y, cx * 108 + a:cx * 108 + b + 1]
    return o


def dye(a, book, where=None):
    o = a.copy()
    for c, d in book.items():
        m = np.all(a[..., :3] == rgb(c), -1) & solid(a)
        if where is not None:
            m &= where
        o[m] = (*rgb(d), 255) if d else 0
    return o


def rest(a, ramp, where=None, but=()):
    """Every colour that is neither a line nor one of ramp becomes the one of ramp that is as light."""
    o = a.copy()
    fine = {rgb(c) for c in (*ramp, *LINES, *but)}
    light = lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
    for c in {tuple(int(v) for v in q) for q in a[solid(a) if where is None else solid(a) & where][:, :3]} - fine:
        m = np.all(a[..., :3] == c, -1) & solid(a)
        o[m if where is None else m & where] = (*min((rgb(r) for r in ramp), key=lambda r: abs(light(r) - light(c))), 255)
    return o


def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-6, np.hypot(*v))


def area(pts, tones, lit=(-0.6, -0.8), mid=None, half=None, rough=0.0):
    """A polygon, lighter towards the light like a tube."""
    p = np.array(pts, float)
    lo, hi = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0), np.minimum(np.ceil(p.max(0)).astype(int) + 1, CELL)
    o = blank(CELL)
    if (hi <= lo).any():
        return o
    w, h = hi - lo
    m = inside((h * S, w * S), [((x - lo[0]) * S, (y - lo[1]) * S) for x, y in p])
    y, x = np.mgrid[0:h * S, 0:w * S]
    x, y = (x + 0.5) / S + lo[0], (y + 0.5) / S + lo[1]
    c0 = (p.min(0) + p.max(0)) / 2 if mid is None else mid
    r = (p.max(0) - p.min(0)) / 2 if half is None else half
    n = np.array(lit) / np.hypot(*lit)
    q = (x - c0[0]) / r[0] * n[0] + (y - c0[1]) / r[1] * n[1]
    if rough:
        q = q + rough * (np.sin(1.31 * x + 0.7 * y) * np.cos(0.83 * x - 1.7 * y) + 0.7 * np.sin(0.47 * x - 0.9 * y + 2.0))
    c = np.zeros(m.shape, np.uint32)
    for start, col in tones:
        a, b, e = rgb(col)
        c[m & (q >= start)] = (1 << 24) | (a << 16) | (b << 8) | e
    o[lo[1]:hi[1], lo[0]:hi[0]] = small(c)
    return o


def oval(cx, cy, rx, ry, tones, deg=0.0, lit=(-0.6, -0.8)):
    t = np.linspace(0, 2 * np.pi, 41)[:-1]
    d = np.deg2rad(deg)
    return area([(cx + rx * np.cos(a) * np.cos(d) - ry * np.sin(a) * np.sin(d), cy + rx * np.cos(a) * np.sin(d) + ry * np.sin(a) * np.cos(d)) for a in t], tones, lit, (cx, cy), (rx, ry))


def line(pts, col, r=0.55):
    return tube(CELL, pts, [r] * len(pts), [(-9, col)])


def tail(start, long, droop, beat, tones, wind=-1, late=0.0, r=1.6):
    """An end of cloth in the wind, which blows to the left."""
    p = [np.array(start, float)]
    for i in range(5):
        a = droop + (0.15 + 0.10 * i) * np.sin(beat - 0.95 * i - late)
        p.append(p[-1] + long / 5 * np.array([wind * np.cos(a), np.sin(a)]))
    return rim(tube(CELL, p, [r, r, r * 0.95, r * 0.9, r * 0.8, r * 0.5], tones, (0, -1)), EDGE)


# ---- what they wear -------------------------------------------------------------------------------------------------------------------------------
BOOT_SRC = cut(0, 0, {(144, 146): (54, 65), (147, 149): (54, 66), (150, 151): (54, 71), (152, 160): (53, 74)}, MID - 55)
ANKLE = np.array([MID + 4.5, 148 - 160 + FOOT], float)            # where the leg goes into it; 11 above the ground
SALTED = {"94613e": "a88a72", "b16b43": "bfa48c", "bb8257": "d8c6b4", "784e35": "85644f", "d99665": "eadccb", "5e3a2a": "5c4438"}
OLD = {"94613e": "7d5a45", "b16b43": "a88468", "bb8257": "c4a88e", "784e35": "5f4536", "d99665": "dcc8b2", "5e3a2a": "46332c"}
FARTHER = {"a88a72": "85644f", "bfa48c": "967a66", "d8c6b4": "a88a72", "85644f": "5c4438", "eadccb": "bfa48c", "7d5a45": "5f4536", "a88468": "7d5a45", "c4a88e": "8a6c58", "5f4536": "46332c", "dcc8b2": "a88468"}


def leg(hip, ankle, deg, wear, near, left, thigh=19.0, shin=20.0, knee=None):
    """hip and ankle in the cell. deg: how far the toes hang down. left: he looks to the left."""
    side = (-1 if left else 1) if knee is None else knee
    k, a = joint(hip, ankle, thigh, shin, side)
    d = unit(a - k)
    t = wear["legs"] if near else wear["legs_far"]
    o = tube(CELL, [hip, k, k + d * shin * 0.66], [6.0, 5.1, 4.3], t, (-0.75, -0.6))
    fold = k + d * 1.5                          # a crease in the hollow of the knee and one over the cuff
    n = np.array([-d[1], d[0]])
    back = n * (1 if left else -1)
    o = over(o, keep(line([fold + back * 4.6, fold + back * 0.6 + d * 2.0], t[0][1]), solid(o)), keep(line([k + d * 9.0 - n * 4.2, k + d * 10.2 + n * 1.4], t[1][1]), solid(o)))
    c0, c1 = k + d * shin * 0.56, k + d * shin * 0.76
    cuff = area([c0 - n * 4.9, c0 + n * 4.9, c1 + n * 4.7, c1 - n * 4.7], wear["cuff"] if near else [(q, c) for q, c in wear["legs_far"]], (-0.75, -0.6), (c0 + c1) / 2, (4.9, 6.0))
    o = over(rim(o, INK), rim(cuff, INK))
    b = dye(BOOT_SRC, wear["boot"])
    if not near:
        b = dye(b, FARTHER)
    pivot = ANKLE
    if left:
        b, pivot = mirror(b), np.array([CELL[0] - ANKLE[0], ANKLE[1]])
    return over(rim(turned(b, -deg if left else deg, pivot, a), INK, has=LINES), o)


def arm(shoulder, wrist, tones, near=True, out=1, upper=15.0, fore=14.0, bare=0.42, thick=(4.6, 3.9), along=None, fist=True, blend=None):
    """The sleeve goes on to bare of the way from elbow to wrist."""
    s = np.array(shoulder, float)
    e, w = joint(s, wrist, upper, fore, out)
    d = unit(w - e)
    skin = SKIN if near else SKIN_FAR
    o = tube(CELL, [e, w], [2.9, 2.3], skin)
    h = d if along is None else np.array([np.cos(np.deg2rad(along)), np.sin(np.deg2rad(along))])
    o = over(o, tube(CELL, [w, w + h * (2.4 if fist else 5.0)], [2.5, 2.8 if fist else 1.6], skin))
    if fist:
        o = over(o, keep(line([w + h * 3.6 + np.array([-h[1], h[0]]) * 1.8, w + h * 3.4 - np.array([-h[1], h[0]]) * 1.6], "94613e"), solid(o)))
    sleeve = tube(CELL, [s, e], thick, tones)
    up = unit(e - s)
    n = np.array([-up[1], up[0]])
    for k0, long in ((5.0, 1.2), (8.2, 0.4)):
        sleeve = over(sleeve, keep(line([e - up * k0 - n * thick[1] * long, e - up * (k0 - 1.4) + n * thick[1] * 0.2], tones[0][1]), solid(sleeve)))
    end = tube(CELL, [e, e + d * fore * bare], [thick[1], thick[1] - 0.5], tones) if bare > 0 else None
    o = over(rim(o, EDGE), *( [rim(end, EDGE)] if end is not None else []))
    free = (np.hypot(X + 0.5 - s[0], Y + 0.5 - s[1]) < thick[0] + 0.6) if blend is None else blend
    return over(o, rim(sleeve, EDGE, free))


STRAW = ["6f4d2e", "9c7440", "c69a58", "e6c386", "f6dfae"]
FELT = ["2c211f", "4b3a34", "6c5648", "8b715c", "ab9074"]
WHITE = ["b9a3a6", "dccabf", "f3e6d6", "fff6e6"]
WICKER = ["4b3224", "6d4a2f", "8f6a40", "b38c58", "d2ae74"]


def hat(cx, cy, wide, high, deg=0.0, stuff=STRAW, sag=0.0, crown=0.50, band="6a3f38"):
    """A hat with a round crown and a wide brim, seen from as high as the camera is. cx, cy: middle of the brim. sag: how far the brim hangs down at both sides."""
    t = [(-9, stuff[1]), (-0.45, stuff[2]), (0.05, stuff[3]), (0.80, stuff[4])]
    d = np.deg2rad(deg)
    put = lambda x, y: (cx + x * np.cos(d) - y * np.sin(d), cy + x * np.sin(d) + y * np.cos(d))
    ring = lambda rx, ry, y0=0.0, a0=0.0, a1=2 * np.pi: [put(rx * np.cos(a), y0 + ry * np.sin(a) + sag * abs(np.cos(a)) ** 3 * (rx / wide) ** 2) for a in np.linspace(a0, a1, 41)]
    under = area(ring(wide, wide * 0.37, 1.2), [(-9, stuff[0]), (0.4, stuff[1])])
    brim = area(ring(wide, wide * 0.34), t, (-0.8, -0.5))
    brim = over(brim, keep(line(ring(wide * 0.80, wide * 0.27, 0.0, np.pi * 1.1, -np.pi * 0.1), stuff[1], 0.42), solid(brim)))
    w = wide * crown
    top = area([put(w * np.cos(a), 0.4 + wide * 0.20 * np.sin(a)) for a in np.linspace(0, np.pi, 17)] + [put(-w * 0.95, -high * 0.55), put(-w * 0.68, -high * 0.95), put(0, -high * 1.05), put(w * 0.68, -high * 0.93), put(w * 0.95, -high * 0.5)], t, (-0.8, -0.5))
    ribbon = keep(area([put(-wide * 0.6, -2.6), put(0, 0.4), put(wide * 0.6, -2.6), put(wide * 0.6, 0.8), put(0, 4.2), put(-wide * 0.6, 0.8)], [(-9, band)]), solid(top) & (Y > cy - high * 0.42))
    top = over(top, ribbon)
    if sag:                                     # felt has a dent
        top = over(top, keep(line([put(-w * 0.35, -high * 0.98), put(-w * 0.05, -high * 0.72), put(w * 0.30, -high * 0.96)], stuff[1], 0.6), solid(top)))
    return over(rim(over(under, brim, top), INK), keep(rim(top, stuff[1]), solid(brim)))


def basket(cx, top, wide, high, dy=0.0, narrow=0.78, heap=9.0, seed=0):
    """A back-basket, woven, and salt in it. cx, top: middle of its mouth."""
    top += dy
    o = blank(CELL)
    ry = wide * 0.24
    for y in range(int(top), int(top + high + ry) + 1):
        v = (y - top) / high
        half = wide * (1 - (1 - narrow) * min(1, v)) * (1.0 if v <= 1 else np.sqrt(max(0, 1 - ((y - top - high) / ry) ** 2)))
        for x in range(int(np.ceil(cx - half)), int(np.floor(cx + half)) + 1):
            u = (x - cx) / max(1.0, half)
            row = (y + int(round(ry * (1 - u * u) * 0.9))) // 3
            t = 3.25 - 2.4 * max(0.0, u + 0.35) ** 1.15 - (0.8 if u < -0.86 else 0)
            t += 0.55 if ((x + (row % 2) * 3) // 3) % 2 == 0 else -0.45
            t -= 0.7 if (y + int(round(ry * (1 - u * u) * 0.9))) % 3 == 2 else 0
            if row in ((int(top) + 9) // 3, (int(top + high) - 3) // 3):
                t -= 1.3
            o[y, x] = (*rgb(WICKER[int(np.clip(round(t), 0, 4))]), 255)
    edge = lambda k: [(cx + wide * k * np.cos(a), top + ry * k * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 33)]
    o = over(o, line(edge(1.0), WICKER[3], 1.25), keep(line(edge(1.0)[2:15], WICKER[1], 0.5), np.ones(o.shape[:2], bool)))
    hill = [(cx - wide * 0.93, top + 0.8), (cx - wide * 0.70, top - heap * 0.52), (cx - wide * 0.36, top - heap * 0.92), (cx - wide * 0.05, top - heap), (cx + wide * 0.30, top - heap * 0.80),
            (cx + wide * 0.66, top - heap * 0.42), (cx + wide * 0.93, top + 0.8)] + [(cx + wide * 0.93 * np.cos(a), top + 0.8 + ry * 0.8 * np.sin(a)) for a in np.linspace(0.1, np.pi - 0.1, 12)]
    salt = area(hill, [(-9, WHITE[0]), (-0.42, WHITE[1]), (-0.02, WHITE[2]), (0.62, WHITE[3])], (-0.75, -0.65), rough=0.22)
    return rim(over(o, salt), INK)


JACKET = {"292825": "2c1c1f", "34382d": "452a2b", "3e4634": "5c3833", "49553e": "7a4a3d", "686e4a": "93604a", "bdb47a": "b97f5e", "c18b4c": "a98a66"}
SMOCK = {"292825": "232833", "34382d": "323a47", "3e4634": "424d5b", "49553e": "566573", "686e4a": "6d7f8b", "bdb47a": "9fb0b2", "c18b4c": "8a7a66"}
RUST = dict(coat=JACKET, arm=[(-9, "452a2b"), (-0.55, "5c3833"), (-0.2, "7a4a3d"), (0.62, "93604a")], arm_far=[(-9, "2c1c1f"), (0.0, "452a2b"), (0.55, "5c3833")], legs=[(-9, "3b3438"), (-0.5, "50474a"), (-0.1, "675c5c"), (0.72, "8a7b74")],
            legs_far=[(-9, "2b262b"), (-0.1, "3b3438"), (0.6, "50474a")], cuff=[(-9, "675c5c"), (-0.3, "8a7b74"), (0.4, "a89a8e")], boot=SALTED, cloth=["6f6a5e", "9a937e", "c4bba0", "e2dabf"], strap="3a2a24")
BLUE = dict(coat=SMOCK, arm=[(-9, "323a47"), (-0.55, "424d5b"), (-0.2, "566573"), (0.62, "6d7f8b")], arm_far=[(-9, "232833"), (0.0, "323a47"), (0.55, "424d5b")], legs=[(-9, "4a3a2f"), (-0.5, "65513f"), (-0.1, "806a52"), (0.72, "a48c6c")],
            legs_far=[(-9, "33281f"), (-0.1, "4a3a2f"), (0.6, "65513f")], cuff=[(-9, "806a52"), (-0.3, "a48c6c"), (0.4, "c4ae8c")], boot=SALTED, cloth=["6b3f36", "8f5a48", "b57a5c", "d29a74"], strap="2c211e")

# ---- the two with a basket ------------------------------------------------------------------------------------------------------------------------
# The mate's coat and the lower half of his face, turned round: they come towards us and to the left
_coat = cut(0, 1, {(69, 71): (45, 57), (72, 74): (44, 72), (75, 78): (45, 72), (79, 106): (46, 73), (107, 112): (44, 74), (113, 122): (42, 72)}, 0)
_face = cut(0, 1, {(58, 61): (58, 70), (62, 66): (54, 70), (67, 69): (54, 70), (70, 72): (57, 69), (73, 77): (57, 63)}, 0)
FRONT = 2 * 58.5                                 # his middle in the picture, once it is mirrored
place = lambda a: np.roll(mirror(a), int(MID - (CELL[0] - 1 - 59)), 1)      # his middle, column 59, comes to MID


def bearer_top(wear, lid, beat, gust, dy=0, late=0, lean=0, seed=0, lookback=False):
    """Head, trunk and basket of one who comes towards us. dy: how much lower he is, late: how much the basket still has to follow."""
    coat = dye(place(_coat), wear["coat"])
    coat = keep(coat, ~np.any([np.all(coat[..., :3] == rgb(c), -1) for c in ("94613e", "784e35", "5e3a2a", "482d25", "985d3d", "784332")], 0) | (Y < 60))
    g = lambda x, y: np.array([x, y - 160 + FOOT], float)
    b = basket(MID + 9, g(0, 74)[1], 16.5, 35, dy + late, seed=seed, heap=11.0)
    c = wear["cloth"]
    a = [q for _, q in wear["arm"]]
    coat = dye(coat, {wear["coat"]["c18b4c"]: a[1]})
    coat = rest(rim(coat, INK, has=LINES), [wear["coat"]["292825"], *a])
    straps = blank(CELL)
    for a, z in (((MID - 9, 74), (MID - 11, 96)), ((MID + 7.5, 73), (MID + 10, 97))):
        straps = over(straps, tube(CELL, [g(*a), g((a[0] + z[0]) / 2 - 1.0, (a[1] + z[1]) / 2), g(*z)], [1.5, 1.5, 1.5], [(-9, wear["strap"]), (0.2, "6d4a34")]))
    coat = over(coat, keep(straps, solid(coat)))
    near = arm(g(MID + 11.0, 80), g(MID + 6.5, 88.5), wear["arm"], True, 1, 14.5, 11.0, 0.5, (4.4, 3.9), along=-105)
    far = arm(g(MID - 9.5, 80), g(MID - 8.5, 88), wear["arm_far"], True, -1, 13.0, 10.0, 0.5, (4.0, 3.6), along=-80)
    f = place(_face)
    f = dye(f, {"49553e": None, "3e4634": None, "34382d": None, "292825": None, "686e4a": None, "bdb47a": None})
    mask = area([g(MID - 12.5, 69.0), g(MID - 5, 67.6), g(MID + 6, 68.4), g(MID + 8, 73), g(MID + 6, 78), g(MID - 3, 80), g(MID - 9, 77), g(MID - 12, 72)], [(-9, c[0]), (-0.45, c[1]), (0.0, c[2]), (0.75, c[3])], (-0.8, -0.5))
    for p in ([g(MID - 9, 69), g(MID - 1, 71)], [g(MID - 8, 73), g(MID + 3, 73.5)], [g(MID - 3, 77), g(MID + 5, 75)]):
        mask = over(mask, keep(line(p, c[0], 0.45), solid(mask)))
    shade = keep(f, Y <= g(0, 61)[1])
    f = over(f, dye(shade, {"f8c292": "bb8257", "ebab7c": "a8703f", "d99665": "94613e"}))
    f = over(rim(f, INK, has=LINES), rim(mask, EDGE))
    if lookback:                                 # over his shoulder, to where the dust comes from
        turned_ = dye(np.roll(_face, MID - 65, 1), {"49553e": None, "3e4634": None, "34382d": None, "292825": None, "686e4a": None, "bdb47a": None})
        turned_ = over(turned_, dye(keep(turned_, Y <= g(0, 61)[1]), {"f8c292": "bb8257", "ebab7c": "a8703f", "d99665": "94613e"}))
        f = over(rim(turned_, INK, has=LINES), np.roll(mirror(rim(mask, EDGE)), 2 * MID - 3 - CELL[0] + 1, 1))
    h = lid(g)
    return b, over(shift(over(coat, far), 0, dy), shift(near, 0, dy), shift(over(f, h), -lean, dy)), blank(CELL)


ROUND = lambda g: hat(MID - 2.0, g(0, 54.0)[1], 17.0, 11.0, -4)
LIMP = lambda g: hat(MID - 2.0, g(0, 54.6)[1], 18.0, 9.5, -3, FELT, 3.2, 0.56, "2c2230")
WAY = np.array([-0.55, 0.835])                   # over the ground: to the left and towards us
STEP_PX = np.array([WAY[0] * 57.0, WAY[1] * 57.0 * 0.6157])      # one metre of it in the picture


def bearer_legs(wear, i, stride, high, hip_y):
    """Picture i of 8. A foot that is down goes back by exactly what he covers."""
    def one(k, near):
        t = (k % 8) / 8.0
        if t <= 0.56:
            s, up, deg = 0.27 - t, 0.0, -9 if t < 0.05 else 0 if t < 0.45 else 24
            up = 2.0 if t > 0.45 else 0.0
        else:
            u = (t - 0.56) / 0.44
            s, up, deg = -0.29 + 0.56 * u ** 0.9, high * np.sin(np.pi * min(1, u * 0.92 + 0.10)), 34 * (1 - u) - 10 * u
        p = np.array([MID, FOOT - 2.0]) + STEP_PX * stride * s
        hip = np.array([MID + (3.6 if near else -3.4), hip_y + (0.8 if near else 0.0)])
        return leg(hip, p + np.array([3.6 if near else -3.4, -11.0 - up + (0.9 if near else -0.4)]), deg * 0.7, wear, near, True, knee=-1)
    return one(i + 4, False), one(i, True)


def bearer(wear, lid, i, beat=0.0, gust=0.6, stride=1.2, high=6.0, bounce=1, lean=0, seed=0, lookback=False):
    down = [1, 1, 0, 0][i % 4] * bounce
    late = ([1, 1, 0, 0][(i - 1) % 4] - [1, 1, 0, 0][i % 4]) * bounce
    f, n = bearer_legs(wear, i, stride, high, FOOT - 49 + down)
    b, top, ends = bearer_top(wear, lid, beat, gust, down - 6, late, lean, seed, lookback)
    return over(b, ends, f, n, top)


def bearer_still(wear, lid, beat, gust, down=0, late=0, lookback=False, seed=0):
    """He has stopped, one foot before the other."""
    f = leg(np.array([MID - 3.4, FOOT - 49.6 + down]), np.array([MID - 7.0, FOOT - 11.0]), 0, wear, False, True, knee=-1)
    n = leg(np.array([MID + 3.6, FOOT - 49 + down]), np.array([MID + 6.0, FOOT - 14.5]), 0, wear, True, True, knee=-1)
    b, top, ends = bearer_top(wear, lid, beat, gust, down - 6, late, 0, seed, lookback)
    return over(b, ends, f, n, top)


# ---- from behind ----------------------------------------------------------------------------------------------------------------------------------
_legs = cut(0, 0, {(112, 118): (38, 66), (119, 131): (37, 68), (132, 143): (35, 68), (144, 150): (36, 67), (151, 160): (34, 74)}, MID - 54)
_legs = dye(_legs, {"edd8b6": "6c5341", "f7e4cb": "6c5341", "c2a681": "594334", "c18b4c": "594334", "745232": "403027", "9c6739": "403027"}, Y < 134 - 160 + FOOT)


def last(wear, lid, beat=0.0, gust=0.6, down=0, hitch=0, up=0, turn=0, seed=1):
    """He looks out over the wall. hitch: how far the basket has been jerked up; up: the head goes up; turn: it goes to the right."""
    g = lambda x, y: np.array([x, y - 160 + FOOT + down], float)
    t = wear["legs"]
    legs = dye(_legs, {"403027": t[0][1], "594334": t[1][1], "6c5341": t[2][1], "cda376": t[3][1], "ae8969": t[3][1]}, Y < 144 - 160 + FOOT)
    legs = dye(legs, wear["boot"], Y >= 144 - 160 + FOOT)
    if down:
        legs = over(keep(legs, Y >= 136 - 160 + FOOT), keep(shift(keep(legs, Y < 136 - 160 + FOOT), 0, down), Y < 137 - 160 + FOOT + down))
    legs = rim(legs, INK, has=LINES)
    c, a = wear["cloth"], wear["arm"]
    hem = area([g(MID - 14, 100), g(MID + 14, 100), g(MID + 16, 121), g(MID + 6, 123), g(MID - 6, 122.4), g(MID - 16, 121)], [(-9, a[0][1]), (-0.35, a[1][1]), (0.1, a[2][1]), (0.8, a[3][1])], (-1, -0.1))
    for x in (-8, 1, 9):
        hem = over(hem, keep(line([g(MID + x, 112), g(MID + x * 1.15, 123)], a[0][1], 0.5), solid(hem)))
    hem = rim(hem, INK)
    trunk = rim(area([g(MID - 14, 78), g(MID - 8, 73), g(MID + 8, 73), g(MID + 14, 78), g(MID + 14, 112), g(MID - 14, 112)], [(-9, a[1][1]), (0.1, a[2][1])], (-1, -0.1)), INK)
    hands = []
    for s, tn in ((-1, a), (1, a)):                # hands at the straps in front of him: from here only the elbows are seen
        sh, el = g(MID + s * 13.5, 80), g(MID + s * 19.0, 94)
        o = over(rim(tube(CELL, [el, g(MID + s * 13.0, 87)], [3.6, 3.0], [(-9, tn[0][1]), (0.1, tn[1][1])]), EDGE), rim(tube(CELL, [sh, el], [4.6, 3.9], tn), EDGE))
        hands.append(o)
    head = rim(oval(MID + turn, g(0, 67 - up)[1], 9.0, 9.0, [(-9, c[0]), (-0.35, c[1]), (0.15, c[2]), (0.8, c[3])]), INK)
    flap = [g(MID - 9 + turn, 66 - up), g(MID + 9 + turn, 66 - up), g(MID + 7.5, 78), g(MID - 10 - 3.5 * gust + 1.2 * np.sin(beat), 80 - 1.5 * gust + 0.8 * np.sin(beat - 1))]
    flap = area(flap, [(-9, c[0]), (-0.35, c[1]), (0.1, c[2]), (0.75, c[3])], (-0.9, -0.3))
    for q in (0.3, 0.62):
        flap = over(flap, keep(line([g(MID - 9 + 18 * q + turn, 66 - up), g(MID - 10 - 3 * gust + 17 * q, 81)], c[0], 0.5), solid(flap)))
    h = shift(lid(g), 2 + turn, 4 - up)
    return over(legs, hem, trunk, *hands, over(head, rim(flap, EDGE)), basket(MID, g(0, 82 - hitch)[1], 16.0, 31, 0, seed=seed), h)


# ---- the one with the salt in the boot ------------------------------------------------------------------------------------------------------------
G = lambda x, y, ox: np.array([x + ox, y - 160 + FOOT], float)
SX = MID - 55
MOSS = dict(arm=[(-9, "6d5a45"), (-0.55, "957f60"), (-0.2, "bda67f"), (0.62, "dcc79c")], arm_far=[(-9, "4c3e33"), (0.0, "6d5a45"), (0.55, "957f60")], legs=[(-9, "332c38"), (-0.5, "473e4c"), (-0.1, "5f5461"), (0.72, "857783")],
            legs_far=[(-9, "28222d"), (-0.1, "332c38"), (0.6, "473e4c")], cuff=[(-9, "5f5461"), (-0.3, "857783"), (0.4, "a89aa0")], boot=SALTED, cloth=["4a5c66", "67808a", "8da6a9", "b9cbc4"], vest=["3a4030", "535b40", "707a53", "8f9868"])
_seat = cut(3, 0, {(118, 124): (38, 83), (125, 136): (26, 83), (137, 142): [(41, 56), (65, 82)], (143, 143): [(41, 54), (65, 82)], (144, 152): (42, 53), (153, 159): (42, 56)}, SX)
_shin = cut(3, 0, {(144, 159): (64, 86)}, SX)     # the boot on the other leg
_seat = dye(_seat, {"edd8b6": "6c5341", "f7e4cb": "6c5341", "998779": "594334", "78695b": "594334", "b8a690": "6c5341", "9c8166": "594334", "c18b4c": "403027", "9c6739": "403027", "d99665": "403027", "ebab7c": "594334", "bb8257": "594334"}, Y < 140 - 160 + FOOT)
_seat = dye(_seat, {"403027": MOSS["legs"][0][1], "594334": MOSS["legs"][1][1], "6c5341": MOSS["legs"][2][1], "cda376": MOSS["legs"][3][1], "ae8969": MOSS["legs"][3][1], "c2a681": MOSS["legs"][3][1], "946e50": MOSS["legs"][2][1], "78694a": MOSS["legs"][1][1]}, Y < 144 - 160 + FOOT)
_seat = dye(_seat, MOSS["boot"], Y >= 144 - 160 + FOOT)
_seat = dye(_seat, {MOSS["legs"][3][1]: MOSS["legs"][1][1], MOSS["legs"][2][1]: MOSS["legs"][1][1], "d2ae74": MOSS["legs"][1][1]}, (X < 41 + SX) & (Y < 137 - 160 + FOOT))
_shin = dye(_shin, MOSS["boot"])
_back = cut(3, 0, {(84, 89): (34, 46), (90, 93): (28, 48), (94, 117): (23, 50), (118, 124): (23, 39)}, SX)
_back = dye(_back, {"c18b4c": MOSS["vest"][2], "9c6739": MOSS["vest"][1], "745232": MOSS["vest"][0], "cda376": MOSS["vest"][3], "e5b570": MOSS["vest"][3], "ebab7c": MOSS["vest"][3], "d99665": MOSS["vest"][2], "bb8257": MOSS["vest"][1], "f8c292": MOSS["vest"][3],
                    "38393d": MOSS["arm"][0][1], "49505a": MOSS["arm"][1][1], "636e7b": MOSS["arm"][2][1], "84909b": MOSS["arm"][3][1], "edd8b6": MOSS["arm"][3][1], "f7e4cb": MOSS["arm"][3][1], "c2a681": MOSS["arm"][3][1], "b16b43": MOSS["vest"][1], "94613e": MOSS["vest"][1], "784e35": MOSS["vest"][0], "854b32": MOSS["vest"][0], "946e50": MOSS["vest"][1], "9b855d": MOSS["vest"][2], "78694a": MOSS["vest"][1],
                    "524532": MOSS["vest"][0], "998779": MOSS["arm"][2][1], "78695b": MOSS["arm"][1][1], "b8a690": MOSS["arm"][3][1], "c7ab77": MOSS["vest"][3], "9c8166": MOSS["vest"][2], "ae8969": MOSS["vest"][2], "5e3a2a": MOSS["vest"][0]})
_back = dye(_back, {MOSS["arm"][3][1]: MOSS["vest"][2], MOSS["arm"][2][1]: MOSS["vest"][1]}, Y >= 117 - 160 + FOOT)
HAIR = {"94613e": "3d3338", "784e35": "2f272d", "5e3a2a": "251e25", "482d25": "1f191f", "985d3d": "3d3338", "784332": "2f272d", "b3734a": "4d4247"}


def _young():
    """The mate's face under another cloth: a scarf tied round the head and goggles pushed up on it."""
    h = cut(0, 1, {(47, 58): (46, 76), (59, 65): (47, 73), (66, 68): (52, 71), (69, 72): (55, 71), (73, 77): (57, 64)}, SX)
    h = dye(h, {"49553e": None, "3e4634": None, "34382d": None, "292825": None, "686e4a": None, "bdb47a": None})
    h = dye(h, HAIR)
    h = dye(h, {"d99665": "4d4247", "f8c292": "4d4247", "bb8257": "3d3338", "ebab7c": "4d4247"}, (Y < 58 - 160 + FOOT) & (X < 58 + SX))
    g = lambda x, y: G(x, y, SX)
    c = MOSS["cloth"]
    cap = [g(48.5, 61.5), g(48.2, 55), g(52, 50), g(58, 47.2), g(65, 47.2), g(70.5, 50.5), g(72.6, 56), g(66, 57.6), g(57, 59.2)]
    m = solid(area(cap, [(-9, "ffffff")]))
    h = keep(h, (Y >= 58 - 160 + FOOT) | m)
    h = keep(h, ~((X > 71 + SX) & (Y < 62 - 160 + FOOT)) | m)
    cloth = area(cap, [(-9, c[0]), (-0.40, c[1]), (0.05, c[2]), (0.72, c[3])], (-0.7, -0.7))
    for p in ([g(49, 58), g(56, 54), g(64, 53.4)], [g(53, 51.5), g(60, 50.6), g(67, 52)]):
        cloth = over(cloth, keep(line(p, c[1], 0.5), solid(cloth)))
    h = over(rim(h, INK, has=LINES), rim(cloth, INK))
    h = over(h, line([g(50, 59.4), g(58, 58.6)], "3a2a24", 0.8))
    for x, r in ((62.6, 3.5), (69.6, 2.7)):
        h = over(h, rim(oval(*g(x, 56.2), r, 2.9, [(-9, "3f6a70"), (0.1, "6fa3a0"), (0.75, "d8efe0")]), "2b2128"))
    return h


_seat = rest(_seat, [c for _, c in MOSS["legs"]], Y < 144 - 160 + FOOT, MOSS["boot"].values())
_back = rest(_back, MOSS["vest"], None, [c for _, c in MOSS["arm"]])
young = _young()
NECK = G(59.5, 74, SX)


def _young_back():
    """Turned round to look out: hair and cloth, the ear on this side."""
    g = lambda x, y: G(x, y, SX)
    c = MOSS["cloth"]
    o = rim(area([g(56, 70), g(63, 70), g(63, 78), g(56, 78)], [(-9, "94613e"), (0.0, "bb8257")]), INK)
    hair = rim(oval(*g(60, 61.5), 11.6, 10.6, [(-9, "1f191f"), (-0.3, "251e25"), (0.2, "2f272d"), (0.7, "3d3338")]), INK)
    for x in (53, 57, 61, 65):
        hair = over(hair, keep(line([g(x, 60), g(x - 0.8, 72)], "1b1419" if x % 4 else "3d3338", 0.5), solid(hair)))
    cloth = area([g(48, 63.5), g(48.4, 55), g(52.6, 50), g(59, 47.4), g(66, 48), g(70.6, 52.6), g(72, 60), g(66, 63), g(57, 64.6)], [(-9, c[0]), (-0.40, c[1]), (0.05, c[2]), (0.72, c[3])], (-0.7, -0.7))
    for p in ([g(49, 60), g(58, 56), g(70, 58)], [g(53, 52.5), g(60, 51), g(68, 54)]):
        cloth = over(cloth, keep(line(p, c[1], 0.5), solid(cloth)))
    return over(o, hair, rim(cloth, INK), line([g(50, 62.4), g(58, 63.4), g(71, 59.4)], "3a2a24", 0.7))


young_back = _young_back()


def knot(at, beat, gust, c, wind=-1):
    return over(tail(at + np.array([0, 1.5]), 7 + 2 * gust, 0.75 - 0.35 * gust, beat, [(-9, c[0]), (0.0, c[1])], wind, 0.9, 1.7), tail(at, 9 + 2.4 * gust, 0.35 - 0.25 * gust, beat, [(-9, c[1]), (-0.1, c[2])], wind, 0.0, 1.7))


def _long():
    """The other boot: his trousers hide how far such a one comes up."""
    o = dye(BOOT_SRC, MOSS["boot"])
    x, y = ANKLE[0], ANKLE[1]
    shaft = area([(x - 5.4, y + 2), (x + 5.6, y + 2), (x + 6.2, y - 13), (x - 6.4, y - 13)], [(-9, "5c4438"), (-0.45, "7a5c49"), (0.0, "95765f"), (0.7, "c2a68e")], (-1, -0.1))
    shaft = over(shaft, keep(line([(x - 5, y - 4.4), (x + 1, y - 3.0)], "5c4438", 0.55), solid(shaft)), keep(line([(x + 5, y - 7.6), (x - 1, y - 6.4)], "5c4438", 0.55), solid(shaft)))
    o = over(rim(shaft, INK), keep(o, ~(solid(shaft) & (Y < y + 1))))
    mouth = rim(oval(x - 0.1, y - 13.4, 6.4, 2.5, [(-9, "2b1c1a")]), "c2a68e")
    return over(rim(o, INK, has=LINES), rim(mouth, INK), keep(rim(oval(x - 0.1, y - 13.4, 5.4, 1.7, [(-9, "2b1c1a")]), "d9c2aa"), np.ones(o.shape[:2], bool)))


def in_hand(at, deg):
    """The boot in his hands. at: where the shaft begins."""
    return turned(LONG, deg, ANKLE + np.array([0.0, -2.0]), at)


LONG = _long()
GRAINS = [[(0, 5), (2, 8), (-1, 11)], [(1, 7), (-1, 12), (3, 15), (0, 19)], [(0, 10), (2, 16), (-2, 21), (1, 25)], [(1, 15), (-1, 22), (2, 28)]]


def sitter(boot=(66.5, 105), deg=28, wrist=None, wrist2=None, head=16, face="front", dy=0, beat=0.0, gust=0.6, grains=None, stocking=True, look=(0, 0)):
    """He sits. boot: the middle of it in the drawing's own numbers, None: it is on his foot. dy: the chest sinks."""
    g = lambda x, y: G(x, y, SX)
    foot = _shin
    if stocking:                               # a sock with a darned toe, and thinner than a boot
        t = [(-9, "8a7a78"), (-0.45, "b9a89c"), (0.05, "dccbb8"), (0.8, "f3e6d0")]
        foot = rim(over(tube(CELL, [g(70, 142), g(70.5, 152)], [4.0, 3.9], t, (-0.8, -0.5)), tube(CELL, [g(70.5, 154), g(79.5, 156)], [3.9, 2.9], t)), INK)
        foot = over(foot, keep(line([g(78, 153), g(79, 158.6)], "a8563f", 1.0), solid(foot)), keep(line([g(67, 146), g(74, 146.6)], "a8563f", 0.55), solid(foot)))
    legs = over(foot, _seat)
    v = MOSS["vest"]
    s = shift(_back, 0, dy)
    s = over(keep(s, Y < 114 - 160 + FOOT), keep(_back, Y >= 114 - 160 + FOOT)) if dy else s
    front = area([g(44, 89 + dy), g(58, 90 + dy), g(66, 97 + dy), g(67.5, 119), g(44, 121)], [(-9, v[0]), (-0.2, v[1]), (0.35, v[2])], (-1, -0.2))
    shirt = area([g(53, 90 + dy), g(61, 91 + dy), g(63, 119), g(57, 120)], [(-9, MOSS["arm"][1][1]), (0.1, MOSS["arm"][2][1])], (-1, -0.3))
    front = over(rim(front, INK), rim(shirt, EDGE))
    sleeve = keep(s, (X >= 31 + SX) & (X <= 45 + SX) & (Y >= 90 - 160 + FOOT) & (Y <= 116 - 160 + FOOT))
    w = np.array(wrist if wrist is not None else (boot[0] - 7.5, boot[1] + 1.5), float)
    w2 = np.array(wrist2 if wrist2 is not None else (boot[0] - 0.5, boot[1] - 5.5), float)
    e = g(39.0, 109.5 + dy)
    d = unit(g(*w) - e)
    n = over(tube(CELL, [e, g(*w)], [3.7, 2.6], SKIN), tube(CELL, [g(*w), g(*w) + d * 3.0], [2.9, 3.0], SKIN))
    n = over(n, keep(line([g(*w) + d * 4.6 + np.array([-d[1], d[0]]) * 2.2, g(*w) + d * 4.4 - np.array([-d[1], d[0]]) * 2.0], "94613e"), solid(n)))
    n = rim(n, EDGE)
    n = over(n, rim(tube(CELL, [e - np.array([0.6, 1.5]), e + d * 5.0], [5.2, 4.4], MOSS["arm"]), EDGE, solid(sleeve)))
    f = arm(g(61.0, 99.0 + dy), g(*w2), MOSS["arm_far"], False, -1, 11.0, 11.0, 0.35, (3.8, 3.3))
    c = MOSS["cloth"]
    neck = np.array([53.8, 91.5 + dy]) + np.array(look)
    hd = {"front": young, "back": young_back}[face]
    at = turned(blank(CELL), 0, (0, 0))
    hd = turned(hd, head, NECK, g(*neck)) if head else shift(hd, *(g(*neck) - NECK))
    r = np.deg2rad(head)
    k = G(49.5, 60.5, SX) - NECK
    ends = knot(g(*neck) + np.array([k[0] * np.cos(r) - k[1] * np.sin(r), k[0] * np.sin(r) + k[1] * np.cos(r)]), beat, gust, c)
    scarf = rim(area([g(46, 87 + dy), g(55, 85.5 + dy), g(64, 89.5 + dy), g(62, 96 + dy), g(54, 97 + dy), g(47, 93 + dy)], [(-9, "7a4a3a"), (-0.35, "a0634a"), (0.1, "c4845f"), (0.8, "dfa67c")], (-0.8, -0.5)), EDGE)
    b = in_hand(g(*boot), deg) if boot is not None else blank(CELL)
    salt = blank(CELL)
    if grains is not None:
        for i, (x, y) in enumerate(GRAINS[grains]):
            p = g(boot[0] - 1 - x * 0.8 - y * 0.20, boot[1] + 13 + y).astype(int)      # the wind has it as well
            salt[p[1]:p[1] + (2 if i % 2 else 1), p[0]:p[0] + 1] = (*rgb(WHITE[3 - i % 2]), 255)
    return over(legs, front, s, f, salt, b, ends, scarf, hd, sleeve, n)


# ---- hurrying off ---------------------------------------------------------------------------------------------------------------------------------
RUN, STRIDE = 6, 132


def runner(i, wear, head, neck, knots=None, skirt=0.0, vest=None, still=False, collar=None, coat=None, low=0.0):
    """Picture i of 6, to the left. head: the piece, neck: the point of it that sits on the shoulders. still: standing, low: this much of it still in the knees."""
    ground = FOOT - 1.0
    STEP_ = [(14.0, 11.0, -12), (-8.0, 13.0, 20), (-19.0, 24.5, 66), (-13.0, 31.0, 92), (4.0, 24.0, 44), (15.5, 17.0, -8)]
    h = [46.0, 47.0, 50.0][i % 3]
    if still:
        STEP_, h = [(8.0, 11.0, 0)] * 3 + [(-7.0, 11.6, 6)] * 3, 47.5 - low
    hip = np.array([MID + 1.0, ground - h])
    def one(k, near):
        x, up, deg = STEP_[k % 6]
        return leg(hip + np.array([-0.6 if near else 1.0, 0]), hip + np.array([-x, h - up]), deg, wear, near, True)
    lean = np.deg2rad(-([14, 11, 16][i % 3] if not still else 4 + low * 1.7))
    on = lambda x, y: hip + np.array([x * np.cos(lean) - y * np.sin(lean), x * np.sin(lean) + y * np.cos(lean)])
    v = vest or [t[1] for t in wear["arm"]]
    trunk = [on(8.5, 3), on(10.5, -16), on(9.5, -30), on(4, -35.5), on(-5, -35), on(-9.5, -29), on(-10.5, -14), on(-8.5, 3)]
    body = area(trunk, [(-9, v[0]), (-0.42, v[1]), (0.02, v[2]), (0.86, v[3])], (-0.95, -0.35))
    for p in ([on(-3.5, -34), on(-4.5, 2)], [on(9.5, -14), on(3, -12.5)], [on(8, -22), on(2.5, -18)]):
        body = over(body, keep(line(p, v[0], 0.6), solid(body)))
    body = over(body, keep(line([on(-9.5, -1.0), on(9.5, -1.0)], "2b2128", 1.3), solid(body)))
    body = rim(body, INK)
    tailcoat = blank(CELL)
    if skirt:                                    # the coat flies out behind him
        fly = [3.0, 6.5, 9.0, 4.0, 7.0, 9.5][i] if not still else 2.0
        sk = [on(-9.5, -3), on(10, -3), on(13 + fly, skirt * 0.55), on(10 + fly * 1.3, skirt), on(1 + fly * 0.4, skirt * 0.98), on(-8.0, skirt * 0.86)]
        v = coat or v
        tailcoat = area(sk, [(-9, v[0]), (-0.25, v[1]), (0.25, v[2]), (0.9, v[3])], (-1, -0.1))
        for a, b in ((-2, 1.0), (4, 7.0)):
            tailcoat = over(tailcoat, keep(line([on(a, -2), on(b + fly * 0.6, skirt)], v[0], 0.6), solid(tailcoat)))
        tailcoat = rim(tailcoat, INK)
    swing = np.deg2rad([-52, -16, 30, 50, 16, -30][i] if not still else 4)       # the near arm goes against the near leg
    def reach(sh, a, bend, near):
        e = sh + 14.0 * np.array([-np.sin(a), np.cos(a)])
        f = a + bend
        return arm(sh, e + 12.5 * np.array([-np.sin(f), np.cos(f)]), wear["arm"] if near else wear["arm_far"], near, 1, 14.0, 12.5, 0.35, (4.6, 3.9))
    n = reach(on(1.0, -29.0), swing, np.deg2rad([78, 80, 86, 88, 86, 80][i] if not still else 24), True)
    f = reach(on(-5.0, -29.0), -swing * 0.9, np.deg2rad(80 if not still else 20), False)
    to = on(-1.5, -35.0) + np.array([0, [1, 0, 0][i % 3]])
    hd = turned(head, -4 - low * 0.6 if still else -7, neck, to)
    ends = knots(to, i) if knots else blank(CELL)
    if collar:
        body = over(body, rim(area([on(-8.5, -33), on(-4, -38), on(5, -38.5), on(8, -33), on(2, -29.5), on(-5, -29)], [(-9, collar[0]), (-0.35, collar[1]), (0.1, collar[2]), (0.8, collar[3])], (-0.8, -0.5)), EDGE))
    return over(f, one(i + 3, False), ends, tailcoat, body, one(i, True), hd, n)


# ---- the one with the cloth -----------------------------------------------------------------------------------------------------------------------
TX = MID - 64
SEA = dict(arm=[(-9, "2b3a45"), (-0.55, "3b4f5c"), (-0.2, "526b78"), (0.62, "7790 96".replace(" ", ""))], arm_far=[(-9, "202c36"), (0.0, "2b3a45"), (0.55, "3b4f5c")], legs=[(-9, "3f332b"), (-0.5, "57473b"), (-0.1, "705d4c"), (0.72, "978168")],
           legs_far=[(-9, "2c231e"), (-0.1, "3f332b"), (0.6, "57473b")], cuff=[(-9, "705d4c"), (-0.3, "978168"), (0.4, "b8a588")], boot=OLD, cloth=["6d6670", "9c938f", "cbc1b0", "ede3cd"], apron=["54402f", "7a5f43", "a18359", "c8a878"])
_stand = cut(2, 0, {(111, 160): (32, 92)}, TX)
_stand = dye(_stand, {"edd8b6": "6c5341", "f7e4cb": "6c5341", "998779": "594334", "c2a681": "6c5341", "b8a690": "6c5341", "9c8166": "594334"}, (X < 61 + TX) & (X > 48 + TX) & (Y < 129 - 160 + FOOT))
_stand = dye(_stand, {"403027": SEA["legs"][0][1], "594334": SEA["legs"][1][1], "6c5341": SEA["legs"][2][1], "cda376": SEA["legs"][3][1], "ae8969": SEA["legs"][3][1], "c2a681": SEA["legs"][3][1]}, Y < 145 - 160 + FOOT)
_stand = dye(_stand, SEA["boot"], Y >= 145 - 160 + FOOT)
_trunk = cut(2, 0, {(71, 73): (62, 76), (74, 76): (60, 80), (77, 110): (50, 84)}, TX)
_COAT = {"c18b4c": SEA["arm"][2][1], "9c6739": SEA["arm"][1][1], "745232": SEA["arm"][0][1], "94613e": SEA["arm"][1][1], "cda376": SEA["arm"][3][1], "e5b570": SEA["arm"][3][1], "ebab7c": SEA["arm"][3][1], "f8c292": SEA["arm"][3][1], "d99665": SEA["arm"][2][1],
         "bb8257": SEA["arm"][1][1], "b16b43": SEA["arm"][1][1], "854b32": SEA["arm"][0][1], "636e7b": SEA["arm"][2][1], "49505a": SEA["arm"][1][1], "38393d": SEA["arm"][0][1], "84909b": SEA["arm"][3][1], "edd8b6": SEA["arm"][3][1], "f7e4cb": SEA["arm"][3][1],
         "c2a681": SEA["arm"][3][1], "998779": SEA["arm"][1][1], "78695b": SEA["arm"][0][1], "78694a": SEA["arm"][1][1], "524532": SEA["arm"][0][1]}
_trunk = dye(_trunk, _COAT)
_trunk = over(_trunk, area([G(51, 78, TX), G(61, 74, TX), G(61, 94, TX), G(51, 97, TX)], [(-9, SEA["arm"][2][1])]))
_trunk = over(_trunk, keep(line([G(50, 86.5, TX), G(61, 85.5, TX)], SEA["arm"][1][1], 0.6), solid(_trunk)), keep(line([G(50, 96, TX), G(61, 94.6, TX)], SEA["arm"][1][1], 0.6), solid(_trunk)))
_trunk = rest(rim(_trunk, INK, has=LINES), [c for _, c in SEA["arm"]])


def _wrapped():
    """Seen from behind and a little from the left: wound into linen up to the eyes, for the salt gets everywhere."""
    c = SEA["cloth"]
    g = lambda x, y: G(x, y, TX)
    tones = [(-9, c[0]), (-0.42, c[1]), (0.02, c[2]), (0.62, c[3])]
    skull = area([g(48, 66), g(47.6, 60), g(49.6, 55), g(54, 51.6), g(60, 50.6), g(66, 52), g(70, 56), g(71.4, 61.5), g(70, 67.5), g(66, 72), g(56, 73), g(50, 71)], tones)
    for p, k in (([g(48.5, 58.6), g(55, 55.4), g(63, 55.2), g(70.6, 59.4)], c[1]), ([g(51, 54.6), g(58, 52.2), g(66, 53)], c[2]), ([g(53, 62.6), g(60, 60.4), g(66, 61.6), g(71, 64.6)], c[0]), ([g(53, 67), g(61, 65), g(69.6, 68.4)], c[1])):
        skull = over(skull, keep(line(p, k, 0.6), solid(skull)))
    face = area([g(47.4, 60.6), g(52, 59.4), g(53, 63), g(52.4, 66.6), g(48, 67.4)], [(-9, "94613e"), (-0.7, "bb8257"), (-0.1, "d99665"), (0.6, "f8c292")])
    face = dab(face, [(int(TX + 49), 63 - 160 + FOOT, INK), (int(TX + 49), 64 - 160 + FOOT, "4a2f28"), (int(TX + 50), 62 - 160 + FOOT, "6d4a3a"), (int(TX + 49), 62 - 160 + FOOT, "6d4a3a")])
    cowl = area([g(46.6, 68.6), g(52, 66.6), g(60, 68.8), g(68, 68.4), g(72, 71.6), g(71, 77.4), g(64, 80.6), g(55, 80.4), g(48.6, 76.6)], tones, (-0.7, -0.7))
    for p, k in (([g(47.6, 72), g(56, 73), g(65, 73.4), g(71.4, 72)], c[1]), ([g(50, 76.4), g(58, 77.6), g(68, 77)], c[0])):
        cowl = over(cowl, keep(line(p, k, 0.6), solid(cowl)))
    return over(rim(skull, INK), keep(rim(face, EDGE), grown(solid(skull))), rim(cowl, INK))


wrapped = _wrapped()
WRAP = G(58, 75, TX)


def binder(bow=-30, hands=((36, 121), (43, 123)), cord=None, head=-16, face=(0, 0), beat=0.0, gust=0.6, dy=0, far_first=True):
    """He stands with his back half to us and bends over what stands on his left. bow: how far. cord: where it is knotted; it runs from there into both hands."""
    g = lambda x, y: G(x, y, TX)
    hip = g(66, 109)
    r = np.deg2rad(bow)
    on = lambda x, y: hip + np.array([(x - 66) * np.cos(r) - (y - 109) * np.sin(r), (x - 66) * np.sin(r) + (y - 109) * np.cos(r)]) + np.array([0, dy])
    t = turned(_trunk, bow, hip, hip + np.array([0, dy])) if bow else shift(_trunk, 0, dy)
    v = [a[1] for a in SEA["arm"]]
    out = 2.0 + 4.0 * gust
    wave = lambda k: 1.3 * np.sin(beat - k)
    sk = [g(50, 105), g(83, 105), g(86.5, 118), g(86 - out * 0.4 + wave(0.4), 129), g(75 - out * 0.7 + wave(1.0), 131.5), g(62 - out + wave(1.8), 131 - gust), g(48.5 - out * 1.35 + wave(2.6), 127 - gust * 1.6), g(48, 116)]
    v = SEA["apron"]
    skirt = area(sk, [(-9, v[0]), (-0.3, v[1]), (0.12, v[2]), (0.86, v[3])], (-1, -0.15))
    for a, b in ((55, 51), (64, 61), (74, 73)):
        skirt = over(skirt, keep(line([g(a, 108), g(b - out + wave(1.5), 132)], v[0], 0.65), solid(skirt)))
    skirt = rim(skirt, INK)
    n, f = np.array(hands[0], float), np.array(hands[1], float)
    a1 = arm(on(57.5, 83), g(*n) , SEA["arm"], True, 1, 16.0, 15.0, 0.55, (5.2, 4.2))
    a2 = arm(on(62, 80), g(*f), SEA["arm_far"], False, 1, 16.0, 15.0, 0.55, (4.6, 3.8))
    rope = blank(CELL)
    if cord is not None:
        for q in (n, f):
            rope = over(rope, line([g(*cord), g(*((np.array(cord) + q) / 2 + np.array([0, 0.8]))), g(*q)], "5a3f2c", 0.62))
    to = on(57.5, 76) + np.array(face)
    hd = turned(wrapped, head, WRAP, to)
    c, r2 = SEA["cloth"], np.deg2rad(head)      # an end of the linen hangs down his back
    at = to + np.array([9 * np.cos(r2) - 2 * np.sin(r2), 9 * np.sin(r2) + 2 * np.cos(r2)])
    end = tail(at, 13.0 + gust, 1.35 - 0.12 * gust, beat, [(-9, c[0]), (-0.2, c[1]), (0.5, c[2])], -1, 0.4, 2.3)
    return over(a2, _stand, skirt, rope, t, a1, end, hd)


# ---- what they do ---------------------------------------------------------------------------------------------------------------------------------
STEP = 0.14


def round_(f, n, laps, gust=(0.4, 1.2), **more):
    """n pictures of standing still: one breath, one gust."""
    e, beat = breeze(n, laps)
    down = [1 if 3 <= i < n // 2 + 1 else 0 for i in range(n)]
    return {"frames": [f(i, beat[i], gust[0] + gust[1] * e[i], down[i], down[i - 1] - down[i]) for i in range(n)], "times": [STEP] * n, "loop": True, **more}


def row(steps, then=None, **more):
    """steps: (seconds, picture)."""
    return {"frames": [s[1] for s in steps], "times": [s[0] for s in steps], **({"then": then} if then else {"loop": True}), **more}


def beats(steps, f, laps, gust=0.7):
    """(seconds, what is different) into pictures; what hangs goes on in the wind meanwhile."""
    long = sum(s[0] for s in steps)
    out, t = [], 0.0
    for sec, p in steps:
        out.append((sec, f(**{"gust": gust, **p, "beat": 2 * np.pi * laps * t / long})))
        t += sec
    return out


def moves_boot():
    up, low = dict(boot=(74.0, 97.0), deg=172, wrist=(61.0, 96.5), wrist2=(72.5, 94.0), head=6), dict(boot=(74.0, 101.5), deg=176, wrist=(61.0, 100.5), wrist2=(72.5, 98.5), head=10)
    lap = dict(boot=(72.0, 107.0), deg=14, wrist=(60.5, 110.0), wrist2=(70.5, 106.0), head=17)
    look = dict(boot=(75.0, 103.0), deg=-46, wrist=(61.5, 106.0), wrist2=(73.5, 104.0), head=20)
    shaking = [(0.08, {**up, "grains": 0}), (0.08, {**low, "grains": 1}), (0.08, {**up, "grains": 2}), (0.08, {**low, "grains": 3})]
    m = {}
    s = [(0.55, lap), (0.14, {**lap, "dy": 1}), (0.50, {**lap, "dy": 1}), (0.10, {**lap, "boot": (74, 102), "deg": 92, "wrist": (61.5, 104), "wrist2": (72, 101), "head": 12}), (0.08, {**up, "deg": 136, "head": 9}), *shaking, *shaking, (0.42, {**up, "grains": 3}),
         (0.09, {**up, "deg": 120, "boot": (75, 98)}), (0.09, {**look, "deg": 34, "head": 14}), (0.95, look), (0.10, {**look, "dy": 1}), (0.40, {**look, "dy": 1}), (0.10, {**lap, "boot": (72, 104), "deg": -20, "wrist": (61, 107)})]
    m["shake"] = row(beats(s, sitter, 5))
    s = [(0.07, {**lap, "head": 6}), (0.07, {**lap, "head": 0, "look": (0, -1)}), (0.09, {**lap, "head": 0, "face": "back", "look": (-1, -1), "gust": 1.0}), (0.12, {**lap, "head": -4, "face": "back", "look": (-1, -1), "gust": 1.2})]
    m["stop"] = row(beats(s, sitter, 1), "look")
    m["look"] = round_(lambda i, b, g, d, l: sitter(**{**lap, "head": -4, "face": "back", "look": (-1, -1), "beat": b, "gust": g, "dy": d}), 12, 2, (0.8, 1.2))
    bend = dict(head=30, look=(4, 5))
    s = [(0.08, {**lap, "head": 4}), (0.09, {**lap, **bend, "boot": (72, 124), "deg": 8, "wrist": (61, 113), "wrist2": (70.5, 112)}), (0.09, {**lap, **bend, "boot": (71.5, 139), "deg": 4, "wrist": (61, 121), "wrist2": (69.5, 123)}),
         (0.12, {"boot": None, "wrist": (61, 125), "wrist2": (69, 128), "stocking": False, **bend, "dy": 1}), (0.08, {"boot": None, "wrist": (60, 118), "wrist2": (68, 120), "stocking": False, "head": 12, "look": (2, 1)})]
    def tie(to, i):
        c, b = MOSS["cloth"], 2 * np.pi * i / RUN
        at = to + np.array([10.0, -13.5])
        return over(tail(at, 10.0, 1.10, b, [(-9, c[0]), (0.0, c[1])], -1, 0.9, 1.7), tail(at + np.array([1.0, 0.5]), 9.0, 1.45, b, [(-9, c[1]), (-0.1, c[2])], -1, 0.0, 1.7))
    CLAY = ["7a4a3a", "a0634a", "c4845f", "dfa67c"]
    run = [runner(i, MOSS, mirror(young), np.array([CELL[0] - NECK[0], NECK[1]]), tie, vest=MOSS["vest"], collar=CLAY) for i in range(RUN)]
    half, up_ = (runner(0, MOSS, mirror(young), np.array([CELL[0] - NECK[0], NECK[1]]), tie, vest=MOSS["vest"], still=True, collar=CLAY, low=l) for l in (12.0, 0.0))
    m["on"] = row(beats(s, sitter, 1) + [(0.09, half), (0.08, up_)], "run")
    m["run"] = {"frames": run, "times": [0.1] * RUN, "loop": True, "stride": STRIDE}
    return m


def moves_cloth():
    K = (34.5, 118.5)
    bent_ = dict(cord=K, bow=-30)
    s = [(0.50, {**bent_, "hands": ((37, 120), (39.5, 117))}), (0.09, {**bent_, "hands": ((42, 117), (36.5, 113)), "bow": -28}), (0.09, {**bent_, "hands": ((49, 113), (31.5, 108.5)), "bow": -25, "head": -13}),
         (0.42, {**bent_, "hands": ((51, 112), (30, 107.5)), "bow": -24, "head": -12}), (0.08, {**bent_, "hands": ((52, 111), (29.5, 106.5)), "bow": -23, "head": -12}), (0.32, {**bent_, "hands": ((51, 112), (30, 107.5)), "bow": -24, "head": -12, "dy": 1}),
         (0.10, {**bent_, "hands": ((45, 116), (35, 112)), "bow": -27}), (0.10, {**bent_, "hands": ((38.5, 120), (39, 116))}), (0.12, {**bent_, "hands": ((36, 121), (37.5, 118)), "bow": -31, "head": -18}), (0.12, {**bent_, "hands": ((38, 119), (36, 120)), "bow": -31, "head": -18}),
         (0.12, {**bent_, "hands": ((36, 121), (38, 117)), "bow": -31, "head": -18}), (0.55, {**bent_, "hands": ((37, 120), (39.5, 117)), "dy": 1})]
    m = {"tie": row(beats(s, binder, 3, 0.8))}
    hold = dict(cord=K, bow=-8, hands=((45, 114), (43, 108)), head=2)
    s = [(0.07, {**bent_, "hands": ((38, 119), (39, 115)), "head": -4, "bow": -26}), (0.08, {**hold, "bow": -16, "hands": ((43, 116), (42, 110))}), (0.10, {**hold, "face": (0, -1)})]
    m["stop"] = row(beats(s, binder, 1, 1.0), "look")
    m["look"] = round_(lambda i, b, g, d, l: binder(**{**hold, "beat": b, "gust": g, "dy": d}), 12, 2, (0.8, 1.2))
    m["knot"] = row(beats([(0.09, {**bent_, "bow": -22, "hands": ((40, 118), (40, 112))}), (0.08, {**bent_, "hands": ((37, 120), (39, 117))}), (0.09, {**bent_, "hands": ((49, 113), (31, 108)), "bow": -25}), (0.12, {**bent_, "hands": ((53, 110), (28.5, 106)), "bow": -21, "head": -10}),
                           (0.10, {"bow": -8, "hands": ((56, 118), (46, 113)), "head": 0})], binder, 1, 1.2) + [(0.08, runner(0, SEA, wrapped, WRAP, lambda to, i: tail(to + np.array([-5.0, 2.0]), 13.0, 0.75, 0.6, [(-9, SEA["cloth"][0]), (-0.2, SEA["cloth"][1]), (0.4, SEA["cloth"][2])], -1, 0.0, 2.2), skirt=19.0, coat=SEA["apron"], still=True))], ["turn", True])
    def tie(to, i):
        c = SEA["cloth"]
        return tail(to + np.array([8.0, 1.0]), 17.0, 0.25, 2 * np.pi * i / RUN, [(-9, c[0]), (-0.2, c[1]), (0.4, c[2])], 1, 0.0, 2.4)
    m["turn"] = row([(0.09, runner(0, SEA, wrapped, WRAP, tie, skirt=19.0, coat=SEA["apron"], still=True))], ["run", True])
    # drawn to the left like the others and turned over when he goes right, so his cloth has to fly the other way here
    m["run"] = {"frames": [runner(i, SEA, wrapped, WRAP, tie, skirt=19.0, coat=SEA["apron"]) for i in range(RUN)], "times": [0.1] * RUN, "loop": True, "stride": STRIDE}
    return m


def moves_bearer(wear, lid, seed):
    m = {"walk": {"frames": [bearer(wear, lid, i, 2 * np.pi * i / 8, 0.7, seed=seed) for i in range(8)], "times": [0.12] * 8, "loop": True, "stride": 1.2 * 57}}
    m["halt"] = row([(0.09, bearer_still(wear, lid, 0.0, 1.0, 1, -1, seed=seed)), (0.08, bearer_still(wear, lid, 0.8, 1.2, 0, 1, seed=seed)), (0.10, bearer_still(wear, lid, 1.6, 1.3, 0, 0, True, seed))], "look")
    m["look"] = round_(lambda i, b, g, d, l: bearer_still(wear, lid, b, g, d, l, True, seed), 12, 2, (0.8, 1.2))
    m["hurry"] = {"frames": [bearer(wear, lid, i, 2 * np.pi * i / 8, 1.3, 1.62, 9.0, 2, 1, seed) for i in range(8)], "times": [0.1] * 8, "loop": True, "stride": 1.62 * 57}
    return m


def moves_last():
    f = lambda **p: last(BLUE, LIMP, **p)
    m = {"stand": {**round_(lambda i, b, g, d, l: f(beat=b, gust=g, down=d, hitch=-l), 20, 3), "asides": ["hitch"]}}
    m["hitch"] = row(beats([(0.12, {"down": 2, "hitch": -1}), (0.07, {"down": 0, "hitch": 1}), (0.07, {"down": 0, "hitch": 4}), (0.08, {"down": 0, "hitch": 2}), (0.09, {"down": 1, "hitch": 0}), (0.12, {"down": 1, "hitch": -1})], f, 1), "stand")
    m["start"] = row(beats([(0.07, {"up": 1}), (0.08, {"up": 2, "turn": 1}), (0.10, {"up": 2, "turn": 2, "hitch": 1})], f, 1, 1.2), "look")
    m["look"] = round_(lambda i, b, g, d, l: f(beat=b, gust=g, down=d, hitch=-l, up=2, turn=2), 12, 2, (0.8, 1.2))
    m["turn"] = row([(0.09, f(up=0, turn=-1, down=1)), (0.09, bearer_still(BLUE, LIMP, 0.5, 1.2, 1, 0, True, 1)), (0.08, bearer_still(BLUE, LIMP, 1.2, 1.3, 0, 0, False, 1))], "hurry")
    m["hurry"] = moves_bearer(BLUE, LIMP, 1)["hurry"]
    return m


WHO = {"boot": moves_boot, "cloth": moves_cloth, "basket": lambda: moves_bearer(RUST, ROUND, 0), "last": moves_last}


def named(who, m):
    """What comes after a move is one of his own."""
    own = lambda n: f"{who}_{n}"
    for v in m.values():
        if "then" in v:
            v["then"] = [own(v["then"][0]), v["then"][1]] if isinstance(v["then"], list) else own(v["then"])
        if "asides" in v:
            v["asides"] = [own(n) for n in v["asides"]]
    return {own(k): v for k, v in m.items()}


def moves(only=None):
    o = {}
    for who, f in WHO.items():
        if only is None or who == only:
            o.update(named(who, f()))
    return o


if __name__ == "__main__":
    # python3 move_diggers.py FOLDER: every picture enlarged. With --pack: only what the game needs, as move_people.py does it, but in a third of the time
    import json
    import sys
    from multiprocessing import Pool
    with Pool(4) as p:
        parts = p.map(moves, list(WHO))
    if sys.argv[1] == "--pack":
        path = os.path.join(ART, "moves.json")
        book = json.load(open(path))
        book["diggers"] = pack("diggers", CELL, FOOT, {k: v for m in parts for k, v in m.items()}, ART)
        from move_people import write
        write(book, path)
    else:
        os.makedirs(sys.argv[1], exist_ok=True)
        for who, m in zip(WHO, parts):
            contact("diggers", m, sys.argv[1], 4, ground=FOOT)
