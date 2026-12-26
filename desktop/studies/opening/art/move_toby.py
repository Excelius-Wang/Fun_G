"""Toby as a puppet, out of the two pictures of him: the head and the vest of the one where he asks, the head of the one where he minds the full cup.
Arms, legs, the cup and his back are painted. He is built looking to the right."""
import os
import numpy as np
from puppet import *

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "../../../godot/opening/art")
CELL, FOOT = (92, 92), 82
OX, OY = -5, -78                            # from the pictures of him into the cell
INK, EDGE = "1b1113", "291715"
P = {"#": INK, "%": EDGE, "T": "444e54", "t": "353d45", "v": "2e353d", "w": "232227", "x": "1d1c23", "P": "8c5c3c", "p": "704f38", "O": "ac4a27", "B": "653d29", "b": "5a3a2a", "n": "573629", "m": "4e2d21",
     "q": "432a22", "C": "c09266", "S": "fbbe86", "s": "f1b67f", "u": "e3a373", "U": "bf794f", "L": "c0a67b", "l": "967956", "V": "90482c", "d": "893921", "D": "692d1e", "E": "3f1c16", "1": "c9c4ae",
     "2": "a8a698", "3": "86847a", "4": "69655d", "5": "514945", "6": "33292a", "k": "3c231b", "a": "1f1517", "g": "ac5934", "e": "4c382c", "G": "9fcac6", "j": "507579", "y": "92c9cf", "c": "372d2a", "f": "26191a"}
SKIN = [(-9, "bf794f"), (-0.62, "e3a373"), (-0.12, "f1b67f"), (0.25, "fbbe86")]
SKIN_FAR = [(-9, "bf794f"), (0.1, "e3a373")]
SLEEVE = [(-9, "704f38"), (-0.62, "967956"), (-0.25, "c09266"), (0.18, "c0a67b")]
SLEEVE_FAR = [(-9, "4c382c"), (-0.2, "704f38"), (0.4, "967956")]
CLOTH = [(-9, "232227"), (-0.62, "2e353d"), (-0.3, "353d45"), (0.12, "444e54")]
CLOTH_FAR = [(-9, "1d1c23"), (-0.3, "232227"), (0.3, "2e353d")]

sheet = np.array(Image.open(os.path.join(ART, "neighbours.png")).convert("RGBA"))
X, Y = places(blank(CELL))
at = lambda x, y: np.array([x + OX, y + OY], float)


def cut(n, table):
    """table: row -> (first column, last column) in picture n."""
    o = blank(CELL)
    for y, (a, b) in table.items():
        o[y + OY, a + OX:b + 1 + OX] = sheet[y, 108 * n + a:108 * n + b + 1]
    return o


def drawn(rows, x, y):
    """A piece written down pixel by pixel."""
    o = blank(CELL)
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c not in " .":
                o[y + OY + j, x + OX + i] = (*rgb(P[c]), 255)
    return o


HEAD = {**{y: (36, 57) for y in range(96, 103)}, **{y: (36, 58) for y in range(103, 108)}, **{y: (36, 57) for y in range(108, 116)}, 116: (47, 53)}
head = cut(0, HEAD)
SHUT = [(50, 108, "f1b67f"), (51, 107, "bf794f"), (50, 109, "f1b67f"), (50, 110, "f1b67f"), (51, 110, "f1b67f")]
low = cut(1, {**{y: (45, 66) for y in range(96, 112)}, 112: (47, 65), 113: (47, 64), 114: (50, 62), 115: (51, 62), 116: (52, 62), 117: (54, 60)})      # looks down
vest = drawn([".aDEUUUUEa", ".DOODUuUDOD", "DDEdOdBlmVEp", "DVOOOVDlCbDO", "DVOOOOElLlkOD", "dVOOOOElLlkOd", "dVOOgOElLlkOd", "DVOOOOElLlkOV", "DdOOOVElLlkVD", "DdVOOVElLlkVd", "DDdVddDlllfEd", "dddDVdElllEEV"], 45, 117)
vest = over(vest, cut(0, {**{y: (44, 57) for y in (129, 130)}, 131: (44, 58), 132: (44, 58), **{y: (43, 58) for y in (133, 134, 135)}}))
stand = cut(0, {y: (40, 65) for y in range(136, 160)})


def _back():
    """Seen from behind, looking out over the wall: hair down to the nape, the vest in one piece. The same outline, so that turning is one step."""
    h = cut(0, {**HEAD, 112: (36, 56), 113: (36, 56), 114: (38, 55), 115: (41, 53), 116: (47, 51)})
    o = h.copy()
    m = solid(h) & (Y < 116 + OY)
    edge = m & grown(~m)
    in_ = m & ~edge
    locks = [2, 1, 0, 0, 1, 3, 2, 0, 1, 1, 0, 2, 3, 1, 0, 1, 2, 0, 1, 3, 2, 1]         # each lock its own depth, a few rows further down it is another
    for y in range(101 + OY, 116 + OY):
        for x in range(CELL[0]):
            if in_[y, x] and (x - OX > 44 or y - OY > 108):
                k = x - OX - 36 + ((y - OY - 102) // 4) * 5
                d = locks[k % 22] + (1 if y - OY > 106 else 0) + (1 if y - OY > 110 else 0) + (1 if y - OY > 113 else 0) - (1 if y - OY < 105 else 0)
                o[y, x] = (*rgb(P["BbnmqkkkkK"[max(0, min(7, d))]]), 255)
    o[edge] = (*rgb(INK), 255)
    for y, x, c in ((108, 56, "u"), (109, 56, "s"), (110, 56, "u"), (111, 56, "U"), (109, 55, "U")):      # the ear on this side
        o[y + OY, x + OX] = (*rgb(P[c]), 255)
    for x in range(47, 53):
        o[116 + OY, x + OX] = (*rgb("ac5934"), 255)
    v = solid(vest)
    b = blank(CELL)
    ys, xs = np.where(v)
    for y, x in zip(ys, xs):
        l, r = xs[ys == y].min(), xs[ys == y].max()
        t = (x - l) / max(1, r - l)
        c = "D" if t < 0.10 else "d" if t < 0.2 else "O" if t < 0.72 else "V" if t < 0.9 else "D"
        if x == (l + r) // 2 and (y - OY) > 121:
            c = "d"
        if (y - OY) >= 134:
            c = {"O": "V", "V": "d"}.get(c, c)
        if (y - OY) <= 118 and 0.32 < t < 0.68:
            c = "U" if y - OY == 117 else "u" if t < 0.5 else "U"
        b[y, x] = (*rgb(P[c]), 255)
    return o, b


head_back, vest_back = _back()
CUP = ["46666666", "5236kk32", "43222224", ".421123.", ".421135.", ".432135.", ".532235."]
CUP_DOWN = [".321124.", ".221234.", ".421135.", ".421135.", "43222235", "42111235", "53222354"]
FULL = ["5555555", "GGGGGGy", "526j5613", ".321146.", ".322350.", ".421145.", ".442245."]


def tipped(m, deg):
    """The cup between upright and upside down, seen from as high as the camera is. m: its middle in the cell."""
    t, tilt = np.deg2rad(deg), np.deg2rad(38)
    ax = np.array([np.sin(t), np.cos(t) * np.cos(tilt)])
    turn = np.linspace(0, 2 * np.pi, 41)[:-1]
    ring = lambda far, r: [(m[0] + far * ax[0] + r * np.cos(t) * np.cos(q), m[1] - far * ax[1] + r * np.sin(t) * np.cos(tilt) * np.cos(q) + r * np.sin(tilt) * np.sin(q)) for q in turn]
    top, low = ring(4.4, 4.6), ring(-4.4, 3.5)
    c = np.zeros((CELL[1] * S, CELL[0] * S), np.uint32)
    big = lambda ps: [(u * S, v * S) for u, v in ps]
    yy, xx = np.mgrid[0:CELL[1] * S, 0:CELL[0] * S]
    side = ((xx + 0.5) / S - m[0]) * np.cos(t) + ((yy + 0.5) / S - m[1]) * np.sin(t)
    num = lambda h: (1 << 24) | int(h, 16)
    hull = np.zeros(c.shape, bool)
    for k in np.linspace(0, 1, 34):
        hull |= inside(c.shape, big([(a0 * (1 - k) + b0 * k, a1 * (1 - k) + b1 * k) for (a0, a1), (b0, b1) in zip(top, low)]))
    for start, col in ((-9, "69655d"), (-2.6, "a8a698"), (-1.0, "c9c4ae"), (1.0, "a8a698"), (2.0, "86847a"), (3.0, "514945")):
        c[hull & (side >= start)] = num(P.get(col, col))
    if deg < 100:
        c[inside(c.shape, big(top))] = num("86847a")
        c[inside(c.shape, big(ring(4.0, 3.7)))] = num("33292a")
    else:
        c[inside(c.shape, big(low))] = num("a8a698")
    return rim(small(c), EDGE)


def cup(middle, deg=0):
    """middle: of the cup, in picture coordinates. Turned over the far side of its rim shows, upright one sees the dark inside."""
    m = at(*middle)
    if deg not in (0, 180):
        return tipped(m, deg)
    p = blank(CELL)
    ax, ay = CELL[0] // 2 - 4, CELL[1] // 2 - 3
    for j, r in enumerate(CUP_DOWN if deg else CUP):
        for i, c in enumerate(r):
            if c != ".":
                p[ay + j, ax + i] = (*rgb(P[c]), 255)
    return rim(shift(p, round(m[0]) - CELL[0] // 2, round(m[1]) - CELL[1] // 2), EDGE)


BOOT = drawn(["bbb", "nnBn", "bneq", "bbbnn", "nbnpnm", "eebnBPbn", "qqmmbbBB"], 55, 152)
SOLE = at(57.0, 154.5)


def leg(hip, ankle, deg, near, thigh=8.8, shin=9.2):
    """hip, ankle in the cell; deg: how far the toes hang down."""
    k, a = joint(hip, ankle, thigh, shin, 1)
    d = (a - k) / max(1e-6, np.hypot(*(a - k)))
    t = CLOTH if near else CLOTH_FAR
    trousers = tube(CELL, [hip, k, k + d * shin * 0.60], [3.3, 2.9, 2.7], t, (-0.5, -0.85))
    sock = tube(CELL, [k + d * shin * 0.62, a], [1.9, 1.9], [(-9, "967956"), (-0.2, "c09266")] if near else [(-9, "4c382c"), (0.0, "967956")])
    boot = turned(BOOT, deg, SOLE, a)
    if not near:
        for x, y in (("653d29", "4e2d21"), ("8c5c3c", "573629"), ("704f38", "4e2d21"), ("5a3a2a", "432a22")):
            m = np.all(boot[..., :3] == rgb(x), -1) & solid(boot)
            boot[m] = (*rgb(y), 255)
    if near:
        front = np.array([d[1], -d[0]])
        trousers = over(trousers, keep(tube(CELL, [k + front * 0.9 - d * 0.6, k + front * 0.9 + d * 1.2], [1.8, 1.7], [(-9, "704f38"), (-0.1, "8c5c3c")]), solid(trousers)))
    return rim(over(sock, boot, trousers), INK)


def arm(shoulder, wrist, near, along=None, upper=8.6, fore=8.8, out=-1, fist=True):
    e, w = joint(shoulder, wrist, upper, fore, out)
    s = np.array(shoulder, float)
    d = (w - e) / max(1e-6, np.hypot(*(w - e)))
    h = d if along is None else np.array([np.cos(np.deg2rad(along)), np.sin(np.deg2rad(along))])
    up = (e - s) / max(1e-6, np.hypot(*(e - s)))
    skin = SKIN if near else SKIN_FAR
    o = tube(CELL, [e, w], [2.1, 1.7], skin)
    o = over(o, tube(CELL, [w, w + h * (2.2 if fist else 3.6)], [1.9, 2.1 if fist else 1.2], skin))
    sleeve = tube(CELL, [s, e], [3.1, 2.8], SLEEVE if near else SLEEVE_FAR)
    cuff = tube(CELL, [e - up * 0.8, e + d * 1.3], [3.0, 2.7], SLEEVE if near else SLEEVE_FAR)
    line = keep(tube(CELL, [e + d * 1.6, e + d * 2.6], [2.9, 2.7], [(-9, "704f38")]), solid(o))
    o = over(o, keep(line, ~solid(over(sleeve, cuff))), sleeve, cuff)
    free = (np.hypot(X + 0.5 - s[0], Y + 0.5 - s[1]) < 3.4) if near else None
    return rim(o, EDGE, free)


NEAR, FAR = at(47.6, 121.6), at(55.6, 121.0)
REST = dict(near=(58.6, 128), far=(65.5, 127), cup=(64.8, 126.5), turn=0, near_dir=-10, face="up", look=(0, 0), breath=0, late=0, beat=0.0, gust=1.0, shut=0, toes=0.0, hold="both", body=None)


def hair(a, beat, gust, wind=-1):
    """The tufts at the back of his head and the hem of his vest go with the wind."""
    if gust <= 0:
        return a
    def far(x, y):
        v = np.clip((45 + OX - x) / 7.0, 0, 1) * np.clip((112 + OY - y) / 6, 0, 1)
        return x - wind * gust * v * (0.75 + 0.55 * np.sin(beat - y * 0.35)), y + 0.7 * gust * v * np.sin(beat - 0.9 - y * 0.2)
    return over(bent(a, far), keep(a, X >= 46 + OX))


def hem(a, beat, gust, wind=-1):
    def far(x, y):
        v = np.clip((y - (126 + OY)) / 9.0, 0, 1.2) * np.clip(((50 + OX) - x) / 7.0, 0, 1)
        return x - wind * gust * v * (0.8 + 0.6 * np.sin(beat - 1.1)), y + 0.35 * gust * v * np.sin(beat)
    return bent(a, far)


def tiptoe(up):
    """The heels come up, the toes stay where they are. Whole columns move, so nothing gets slanted."""
    dark = np.any([np.all(stand[..., :3] == rgb(c), -1) for c in ("140e17", INK, EDGE)], 0)
    boots = keep(stand, ~dark & (Y >= 152 + OY))
    o = shift(keep(stand, Y < 152 + OY), 0, -up)
    n = blank(CELL)
    for x0, x1, toe0, toe1 in ((41, 47, 41, 44), (54, 63, 58, 63)):
        for x in range(x0 + OX, x1 + OX + 1):
            col = np.where(boots[:, x, 3] > 0)[0]
            if not len(col):
                continue
            lift = 0 if toe0 + OX <= x <= toe1 + OX else up if min(abs(x - toe0 - OX), abs(x - toe1 - OX)) > 2 else up // 2
            n[col - lift, x] = boots[col, x]
            if x < 48 + OX and x > 42 + OX or 54 + OX <= x < 60 + OX:
                for y in range(col[0] - up, col[0] - lift):                   # the shaft gets as long as the heel is high
                    n[y, x] = (*rgb(P["n" if (x + y) % 5 else "b"]), 255)
    return over(rim(n, INK), o)


def toby(**p):
    """He stands. near, far: the wrists; cup: its middle; turn: how far it is tipped; toes: how far up he is on them; face: up, down to the cup, or back:
    seen from behind."""
    p = {**REST, **p}
    up = int(round(p["toes"]))
    b = tiptoe(up) if up else stand
    dy = p["breath"] - up
    move = np.array([0, dy])
    seen_back = p["face"] == "back" and p["body"] is None       # the head turns first
    v = vest_back if seen_back else vest
    v = hem(v, p["beat"], p["gust"])
    if p["breath"]:                          # the hem stays where it is, the chest sinks
        v = over(keep(v, Y >= 128 + OY), shift(keep(v, Y < 128 + OY), 0, 1))
    body = shift(rim(v, INK), 0, -up)
    hd = {"up": head, "down": shift(low, -1, 0), "back": head_back}[p["face"]]
    if p["shut"] and p["face"] == "up":
        hd = dab(hd.copy(), [(x + OX, y + OY, c) for x, y, c in SHUT])
    hd = shift(hair(hd, p["beat"], p["gust"]), p["look"][0], dy + p["late"] + p["look"][1])
    s1, s2 = NEAR + move, FAR + move
    c = cup((p["cup"][0], p["cup"][1] - (up if seen_back else 0)), p["turn"]) if p["cup"] else None
    if seen_back:
        a1 = arm(at(46.0, 121.6) + move, at(*p["near"]) - (0, up), True, None, out=-1)
        a2 = arm(at(56.8, 121.6) + move, at(*p["far"]) - (0, up), True, None, out=1)
        return over(b, body, *([c] if c is not None else []), a1, a2, hd)
    n = arm(s1, at(*p["near"]), True, p["near_dir"])
    f = arm(s2, at(*p["far"]), False, p.get("far_dir"), 6.6, 7.6)
    return over(b, f, body, hd, *([c] if c is not None else []), n)


RUN, STRIDE = 6, 102


def runner(i):
    """Picture i of 6: foot down, push, both feet in the air, and the same with the other leg. A foot that is down goes back by exactly what he covers, 17
    pixels a picture. The body goes up and down by three, hair and vest come after it."""
    STEP_ = [(10.6, 4.4, -13), (-6.4, 5.6, 22), (-13.6, 13.4, 70), (-8.6, 16.6, 95), (3.4, 13.0, 44), (12.6, 9.4, -8)]
    h = [19.6, 20.4, 22.8][i % 3]
    ground = FOOT - 1.0
    hip = np.array([46.0, ground - h])
    def one(k, near):
        x, up, deg = STEP_[k % 6]
        return leg(hip + np.array([0.6 if near else -0.2, 0]), hip + np.array([x, h - up]), deg, near)
    lean = [12, 9, 13][i % 3]
    piv, to = at(50.5, 136.5), np.array([hip[0] + 0.4, hip[1] - 0.6])
    flare = [1.5, 0.4, -0.5][i % 3]          # the hem flies up when he comes down
    def far(x, y):
        v = np.clip((y - (125 + OY)) / 10.0, 0, 1.2) * np.clip(((53 + OX) - x) / 9.0, 0, 1)
        return x + 1.6 * max(0.2, flare) * v, y + 1.5 * flare * v
    v = rim(turned(bent(vest, far), lean, piv, to), INK)
    turn = np.deg2rad(lean)
    def on(x, y):
        q = at(x, y) - piv
        return to + np.array([q[0] * np.cos(turn) - q[1] * np.sin(turn), q[0] * np.sin(turn) + q[1] * np.cos(turn)])
    hx, hy = np.round(on(50.5, 117.0) - at(50.5, 117.0)).astype(int)
    lift = [2.0, 0.6, -0.9][i % 3]
    def locks(x, y):
        v = np.clip((46 + OX - x) / 6.0, 0, 1) * np.clip((113 + OY - y) / 5, 0, 1)
        w = np.clip((103 + OY - y) / 5.0, 0, 1)
        return x + 0.9 * v, y + lift * v + 0.5 * lift * w
    hd = shift(over(keep(bent(head, locks), Y < 113 + OY), keep(head, (X >= 47 + OX) & (Y >= 103 + OY))), hx + 1, hy + [1, 0, 0][i % 3])
    swing = [-60, -18, 30, 50, 16, -34][i]                 # the near arm goes against the near leg
    s1, s2 = on(47.6, 121.6), on(55.6, 121.0)
    a = np.deg2rad(swing)
    e = s1 + 8.4 * np.array([np.sin(a), np.cos(a)])
    f = np.deg2rad(swing + [80, 82, 88, 90, 88, 82][i])
    near = arm(s1, e + 8.2 * np.array([np.sin(f), np.cos(f)]), True, out=-1)
    c0 = on(66.0, 122.4) + np.array([0, [1, 0, -1][i % 3]])
    return over(arm(s2, c0 + np.array([-4.6, 1.2]), False, -8), one(i + 3, False), cup((c0[0] - OX, c0[1] - OY)), v, one(i, True), hd, near)


def walker(i, bob=True):
    """Picture i of 8 with the cup full to the rim: short steps, 4.5 pixels a picture, and above the hips nothing moves but one pixel up and down."""
    STEP_ = [(8.6, 4.3, -10), (4.2, 4.5, 0), (-0.3, 4.5, 0), (-4.8, 5.0, 6), (-9.0, 7.0, 34), (-6.6, 8.6, 40), (0.6, 7.2, 14), (7.2, 6.4, -8)]
    h = [21.0, 20.6, 21.6, 21.8][i % 4]
    ground = FOOT - 1.0
    hip = np.array([46.0, ground - h])
    def one(k, near):
        x, up, deg = STEP_[k % 8]
        return leg(hip + np.array([0.6 if near else -0.4, 0]), hip + np.array([x, h - up]), deg, near)
    top = cut(1, {**{y: (43, 66) for y in range(96, 118)}, **{y: (43, 74) for y in range(118, 137)}})
    top = keep(top, ~((Y == 136 + OY)))
    dy = [1, 1, 0, 0][i % 4]
    return over(one(i + 4, False), one(i, True), shift(top, -1, dy))


class Wanted(dict):
    def __init__(self, only=None):
        super().__init__()
        self.only = only


STEP, FLAP = 0.14, 0.91
ASK = dict(near=(61.0, 118.4), far=(66.6, 118.6), cup=(66.2, 116.6), near_dir=-25)
LOW = dict(face="down", near=(57.6, 126), far=(64.5, 125), cup=(63.6, 124.2))
SHOW = dict(near=(61.4, 119.4), far=(54, 131), near_dir=-12)
OUT = dict(face="back", near=(43.8, 137.6), far=(59.8, 137.4), cup=(62.0, 140.6))


def stay(pose, n=26, gust=(0.5, 1.2), blinks=(20,), hands=True, laps=3):
    """He stands still. One breath in a round, one gust through his hair and his vest."""
    down = [1 if 4 <= i < 13 else 0 for i in range(n)]
    e, beat = breeze(n, laps)
    fs = []
    for i in range(n):
        p = {**REST, **pose, "breath": down[i], "late": down[i - 1] - down[i], "beat": beat[i], "gust": gust[0] + gust[1] * e[i], "shut": i in blinks}
        if hands:                            # the cup goes down with the chest, one picture later
            for k in ("near", "far", "cup"):
                if p[k]:
                    p[k] = (p[k][0], p[k][1] + down[i - 1])
        fs.append(toby(**p))
    return {"frames": fs, "times": [STEP] * n, "loop": True}


def once(steps, then, marks=None, gust=1.0):
    long = sum(s[0] for s in steps)
    fs, t = [], 0.0
    for s in steps:
        fs.append(s[1] if isinstance(s[1], np.ndarray) else toby(**{**REST, "gust": gust, **s[1], "beat": 2 * np.pi * max(1, round(long / FLAP)) * t / long}))
        t += s[0]
    return {"frames": fs, "times": [s[0] for s in steps], "then": then, **({"marks": marks} if marks else {})}


def halt(look, lean=-5, wide=True):
    """He has stopped short, one leg before him, and looks over his shoulder."""
    ground = FOOT - 1.0
    hip = np.array([46.0, ground - 20.6])
    a, b = ((9.5, 5.0, -4), (-7.0, 5.6, 10)) if wide else ((5.0, 5.0, 0), (-4.5, 5.0, 0))
    hip[1] += 0 if wide else -1.6
    f = lambda q, near: leg(hip + np.array([0.6 if near else -0.4, 0]), np.array([hip[0] + q[0], ground - q[1]]), q[2], near)
    piv, to = at(50.5, 136.5), (hip[0] + 0.4, hip[1] - 0.6)
    turn = np.deg2rad(lean)
    on = lambda x, y: np.array([to[0] + (at(x, y) - piv)[0] * np.cos(turn) - (at(x, y) - piv)[1] * np.sin(turn), to[1] + (at(x, y) - piv)[0] * np.sin(turn) + (at(x, y) - piv)[1] * np.cos(turn)])
    v = rim(turned(vest, lean, piv, to), INK)
    neck = np.round(on(50.5, 117.0) - at(50.5, 117.0)).astype(int)
    hd = {0: head, 1: np.roll(mirror(head), int(2 * (50 + OX) + 1 - CELL[0]) + 2, 1), 2: np.roll(mirror(dab(head.copy(), [(x + OX, y + OY, c) for x, y, c in SHUT])), int(2 * (50 + OX) + 1 - CELL[0]) + 2, 1)}[look]
    s1, s2 = on(47.6, 121.6), on(55.6, 121.0)
    c0 = on(65.5, 124.0)
    return over(arm(s2, c0 + np.array([-4.6, 1.2]), False, -8), f(b, False), cup((c0[0] - OX, c0[1] - OY)), v, f(a, True), shift(hd, *neck), arm(s1, on(44.0, 135.0) if wide else on(48.0, 136.5), True))


def moves(only=None):
    m = Wanted(only)
    m["wait"] = {**stay({}), "asides": ["peep", "peek"]}
    m["peep"] = once([(0.07, {"look": (1, 0)}), (0.07, {**LOW, "near": (58, 127), "far": (65, 126), "cup": (64.4, 125.4)}), (0.55, LOW), (0.12, {**LOW, "look": (0, 1)}), (0.40, LOW), (0.07, {"near": (58, 127), "far": (65, 126), "cup": (64.4, 125.4), "look": (1, 0)})], "wait")
    turn_out = [(0.07, {"face": "back", "near": (56, 131), "far": (63, 130), "cup": (63.4, 129.6)}), (0.08, OUT)]
    m["peek"] = once([*[(a, toby(**{**REST, **b, **({"body": "front"} if i == 0 else {})})) for i, (a, b) in enumerate(turn_out)], (0.07, {**OUT, "toes": 2}), (0.10, {**OUT, "toes": 5}), (0.75, {**OUT, "toes": 4}), (0.10, {**OUT, "toes": 5}), (0.40, {**OUT, "toes": 4}), (0.08, {**OUT, "toes": 1}), (0.12, OUT),
                      (0.07, toby(**{**REST, **turn_out[0][1], "body": "front"}))], "wait")
    # The cup upside down stays longest: that is what he has to say. A look, two shakes, and a look again
    down = lambda y: {**SHOW, "cup": (66.6, y), "turn": 180, "near": (61.4, y - 0.6)}
    m["dry"] = once([(0.07, {"near": (59.6, 124), "far": (60, 128), "cup": (65.8, 122.6)}), (0.08, {**SHOW, "cup": (66.6, 118.6)}), (0.06, {**SHOW, "cup": (66.8, 118.8), "turn": 45}), (0.05, {**SHOW, "cup": (67.0, 119.2), "turn": 95}), (0.05, {**SHOW, "cup": (66.8, 119.8), "turn": 140}),
                     (0.40, down(120.4)), (0.09, down(118.6)), (0.09, down(121.6)), (0.09, down(118.6)), (0.09, down(121.6)), (0.60, down(120.4)),
                     (0.06, {**SHOW, "cup": (66.8, 119.6), "turn": 120}), (0.06, {**SHOW, "cup": (66.8, 119.4), "turn": 50}), (0.08, {**SHOW, "near": (60.4, 122), "cup": (65.8, 121.6)}), (0.07, {"near": (59, 126.6), "far": (65.4, 126), "cup": (64.8, 125.4)})], "wait")
    m["start"] = once([(0.07, {"look": (0, -1), "near": (58.6, 126), "far": (65.5, 125), "cup": (64.8, 124.4)}), *[(a, toby(**{**REST, **b, **({"body": "front"} if i == 0 else {})})) for i, (a, b) in enumerate(turn_out)], (0.07, {**OUT, "toes": 2}), (0.12, {**OUT, "toes": 5})], "out")
    m["out"] = stay({**OUT, "toes": 4}, gust=(0.8, 1.4), blinks=())
    m["back"] = once([(0.08, {**OUT, "toes": 1}), (0.08, toby(**{**REST, **turn_out[0][1], "body": "front"})), (0.07, {"near": (59.4, 125), "far": (65.8, 124.6), "cup": (65.2, 124)}), (0.09, {**ASK, "cup": (66.2, 115.6), "near": (61, 117.4), "far": (66.6, 117.6)})], "ask", gust=1.6)
    m["turn"] = once([(0.08, {**OUT, "toes": 1}), (0.09, toby(**{**REST, **turn_out[0][1], "body": "front"})), (0.09, {"look": (1, 0), "near": (58.6, 129), "cup": (64.8, 127.5)})], "wait", gust=1.6)
    m["raise"] = once([(0.07, {"near": (59.4, 125), "far": (65.8, 124.6), "cup": (65.2, 124)}), (0.09, {**ASK, "cup": (66.2, 115.6), "near": (61, 117.4), "far": (66.6, 117.6)})], "ask", gust=1.6)
    m["ask"] = stay(ASK, gust=(0.8, 1.2), blinks=(3, 20))
    m["go"] = once([(0.07, {**ASK, "look": (-1, 1), "near": (59, 124), "far": (65, 123), "cup": (64.6, 122.6)}), (0.07, mirror(toby(**{**REST, **OUT, "breath": 1, "gust": 1.6})))], ["run", True])
    m["run"] = {"frames": [runner(i) for i in range(RUN)], "times": [0.1] * RUN, "loop": True, "stride": STRIDE}
    m["halt"] = once([(0.07, halt(0, -9)), (0.07, halt(0, -5)), (0.08, halt(1, -4)), (0.34, halt(1, 0, False)), (0.09, halt(2, 0, False)), (0.16, halt(1, 0, False)), (0.06, halt(0, 5, False))], "run")
    m["walk"] = {"frames": [walker(i) for i in range(8)], "times": [0.12] * 8, "loop": True, "stride": 36}
    return m


if __name__ == "__main__":
    import sys
    os.makedirs(sys.argv[1], exist_ok=True)
    contact("toby", moves(), sys.argv[1], 5, ground=FOOT)
