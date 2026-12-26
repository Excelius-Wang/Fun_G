"""Rusty as a puppet: body and head of the picture that stands in the town already, bent, not cut; legs and tail are painted. Looking to the right."""
import os
import numpy as np
from puppet import *

HERE = os.path.dirname(os.path.abspath(__file__))
SHEET = os.path.join(HERE, "../../../godot/world/scenic/folk/rusty.png")
CELL, FOOT = (92, 66), 63
OX, OY = 14, 4                              # from his own picture into the cell
INK, SOFT = "13121f", "25272d"
COAT = [(-9, "474c50"), (-0.55, "606668"), (-0.15, "6e787a"), (0.25, "79807f"), (0.72, "868881")]
FAR = [(-9, "2d2e33"), (-0.35, "3b3c42"), (0.25, "474c50")]
sheet = np.array(Image.open(SHEET).convert("RGBA"))
X, Y = places(blank(CELL))
one = blank(CELL)
one[OY:OY + 60, OX:OX + 70] = sheet[:60, 0:70][:CELL[1] - OY]
x, y = X - OX, Y - OY                       # as in the picture he comes from
TAIL = solid(one) & (((x <= 17) & (y <= 33)) | ((x <= 20) & (y <= 30)) | ((x <= 18) & (y == 32)))
LEGS = ((y >= 43) & (x <= 34)) | ((y == 42) & (x <= 21)) | ((y >= 45) & (x >= 35)) | ((y >= 44) & ((x <= 38) | (x >= 47)))
body = keep(one, solid(one) & ~TAIL & ~LEGS)
for a in range(24 + OX, 36 + OX):           # the belly, where the legs were
    body[43 + OY, a] = (*rgb(SOFT), 255)
HIP, SHOULDER = np.array([23.5 + OX, 37.0 + OY]), np.array([40.0 + OX, 38.5 + OY])


def hind(root, paw, lean, near):
    p = np.array(paw, float)
    a = np.deg2rad(lean)
    hock = p + 6.0 * np.array([-np.sin(a), -np.cos(a)])
    k, hock = joint(root, hock, 8.2, 9.0, 1)
    p = hock + 6.0 * np.array([np.sin(a), np.cos(a)])
    t = COAT if near else FAR
    o = tube(CELL, [hock, p, p + np.array([2.3, 0.4])], [1.25, 1.05, 1.0], t)
    return over(o, tube(CELL, [k, hock], [2.3, 1.25], t), tube(CELL, [root, k], [4.4 if near else 3.6, 2.4], t))


def fore(root, paw, lean, near):
    p = np.array(paw, float)
    a = np.deg2rad(lean)
    wrist = p + 4.6 * np.array([np.sin(a), -np.cos(a)])
    k, wrist = joint(root, wrist, 7.0, 8.6, -1)
    p = wrist + 4.6 * np.array([-np.sin(a), np.cos(a)])
    t = COAT if near else FAR
    o = tube(CELL, [wrist, p, p + np.array([2.2 * np.cos(a) + 0.2, 0.4 - 1.2 * np.sin(a)])], [1.15, 1.05, 1.0], t)
    return over(o, tube(CELL, [k, wrist], [1.6, 1.15], t), tube(CELL, [root, k], [3.0 if near else 2.5, 1.7], t))


def tail(root, angle, bend, beat=0.0):
    """angle: up from straight back. bend: how much it curls up towards the end."""
    p = [np.array(root, float)]
    for i in range(6):
        a = np.deg2rad(angle + bend * i / 5 + 7 * np.sin(beat - i * 0.9))
        p.append(p[-1] + 2.6 * np.array([-np.cos(a), -np.sin(a)]))
    o = tube(CELL, p, [1.5, 1.6, 1.5, 1.4, 1.25, 1.0, 0.7], [(-9, "565a5c"), (-0.3, "6e787a"), (0.4, "868881")], (-0.8, -0.6))
    return rim(over(o, keep(tube(CELL, p[-3:], [1.25, 1.0, 0.7], [(-9, "8c8e88")], (-0.8, -0.6)), solid(o))), "3b3c42")


STAND = dict(hn=(-4.6, 0, 6), hf=(3.6, 2.4, 4), fn=(-0.4, 0, 0), ff=(5.6, 2.0, 0), up=0.0, pitch=0.0, gather=0.0, head=(0, 0), ears=0, tail=(38, 62), beat=0.0, breath=0)


def dog(**p):
    """Every paw: how far before its root, how high over the ground, how far its last piece leans. gather: how much shorter he is, pitch: chest up."""
    p = {**STAND, **p}
    t = np.deg2rad(-p["pitch"])
    c = np.array([32.0 + OX, 37.0 + OY])
    def on(q, own=0.0):
        d = np.array(q, float) - c
        d[0] *= 1 - p["gather"] / 17.0
        return c + np.array([d[0] * np.cos(t) - d[1] * np.sin(t), d[0] * np.sin(t) + d[1] * np.cos(t) - p["up"]])
    hip, sho = on(HIP), on(SHOULDER)
    ground = FOOT - 2.0
    def back(a, b):
        u, v = a - c[0], b - c[1] + p["up"]
        u, v = u * np.cos(t) + v * np.sin(t), -u * np.sin(t) + v * np.cos(t)
        v = v + p["gather"] * 0.9 * np.cos(np.clip(u / 15.0, -1, 1) * np.pi / 2)            # the back goes up when he gathers his legs
        w = np.clip((u - 5) / 5.0, 0, 1) * np.clip((1.0 - v) / 6.0, 0, 1)                    # how far a spot belongs to the head
        u, v = u - p["head"][0] * w, v - p["head"][1] * w
        far = np.clip((-12.0 - v) / 6.0, 0, 1) * (u > 5) * (u < 16)                          # the ear that stands
        u = u + p["ears"] * far * 1.0
        low = (v > 0) * np.clip(v / 6, 0, 1) * p["breath"] * 0.0
        return u / (1 - p["gather"] / 17.0) + c[0], v + c[1] - low
    b = bent(body, back)
    place = lambda r, q: (r[0] + q[0], ground - q[1])
    hf = hind(hip + np.array([2.6, 0.4]), place(hip, p["hf"]), p["hf"][2], False)
    ff = fore(sho + np.array([4.0, 0.0]), place(sho, p["ff"]), p["ff"][2], False)
    hn = hind(hip, place(hip, p["hn"]), p["hn"][2], True)
    fn = fore(sho, place(sho, p["fn"]), p["fn"][2], True)
    tl = tail(on((19.6 + OX, 32.6 + OY)), p["tail"][0] + p["pitch"], p["tail"][1], p["beat"])
    inside_ = solid(b)
    grown_ = inside_ & (np.hypot(X + 0.5 - hip[0], Y + 0.5 - hip[1]) < 7.5)
    grown2 = inside_ & (np.hypot(X + 0.5 - sho[0], Y + 0.5 - sho[1]) < 6.5)
    def near(l, free):                       # over his own coat the line is a fold, no edge
        o = rim(l, SOFT, free)
        edge = solid(o) & ~solid(l) & grown(solid(l)) & inside_
        o[edge] = (*rgb("565a5c"), 255)
        return o
    return over(tl, rim(hf, INK), rim(ff, INK), b, near(hn, grown_), near(fn, grown2))


def source(n):
    o = blank(CELL)
    o[OY:OY + 60, OX:OX + 70] = sheet[:60, 70 * n:70 * n + 70]
    return o


def listening(high, ear=True):
    """The first picture of the town, head up and the ear that hangs up too."""
    o = source(0)
    head = (X >= 38 + OX) & (Y < 34 + OY)
    def back(a, b):
        w = np.clip((a - (37 + OX)) / 5.0, 0, 1) * np.clip((33 + OY - b) / 6.0, 0, 1)
        return a - 0.6 * high * w, b + high * w
    if ear:
        flap = solid(o) & (X >= 51 + OX) & (X <= 56 + OX) & (Y >= 15 + OY) & (Y <= 19 + OY)
        o[flap] = 0
        for j, r in enumerate((".%..", "%R%.", "%RR%", "%RR%", "%RRd", "dRrb", "drdb", "bddb")):
            for i, c in enumerate(r):
                if c != ".":
                    o[12 + OY + j, 50 + OX + i] = (*rgb({"%": "25272d", "R": "8c6152", "r": "73372d", "d": "474c50", "b": "6e787a"}[c]), 255)
    return bent(o, back)


# Six pictures of 18 pixels each. A paw that is down goes back by just that
GALLOP = [
    dict(hn=(10, 3.0, 8), hf=(13, 5, 14), fn=(-9, 6, 62), ff=(-5, 9, 80), up=2.4, pitch=3, gather=2.6, head=(0, 1), ears=1, tail=(12, 22)),
    dict(hn=(5.0, 0, 16), hf=(10, 0, 24), fn=(3, 9, 80), ff=(8, 9, 62), up=0.0, pitch=7, gather=1.2, head=(0, 1), ears=2, tail=(0, 22)),
    dict(hn=(-13.0, 0.8, -38), hf=(-8, 0, -24), fn=(13, 6, 18), ff=(17, 6, 4), up=1.0, pitch=4, gather=-0.8, head=(1, 0), ears=0, tail=(2, 34)),
    dict(hn=(-17, 6, -64), hf=(-15, 4.5, -54), fn=(14, 2.5, -12), ff=(18, 4, -4), up=2.2, pitch=-1, gather=-2.0, head=(1, -1), ears=0, tail=(16, 38)),
    dict(hn=(-9, 10, -74), hf=(-12, 8.5, -74), fn=(4.5, 0, -6), ff=(10, 1.3, -14), up=0.0, pitch=-7, gather=-0.2, head=(0, 1), ears=2, tail=(30, 26)),
    dict(hn=(2, 8, -48), hf=(1, 9, -58), fn=(-13.0, 1.0, 36), ff=(-8, 0, 16), up=0.8, pitch=-4, gather=1.6, head=(0, 1), ears=1, tail=(24, 22)),
]


def lined(a):
    """The same dark line round it as the people have, wherever its pale coat ends against the background. Without it the dog looks cut from another picture."""
    pale = solid(a) & (a[..., :3] @ np.array([0.30, 0.59, 0.11]) > 74)
    o = a.copy()
    o[grown(pale) & ~solid(a) & (Y < FOOT)] = (*rgb("2d2834"), 255)      # not under the paws
    return o


def moves(only=None):
    m = _moves()
    for k in m:
        m[k]["frames"] = [lined(f) for f in m[k]["frames"]]
    return m


def _moves():
    m = {}
    src = [source(i) for i in range(8)]
    m["stand"] = {"frames": [src[i] for i in (0, 0, 6, 6)], "times": [0.62] * 4, "loop": True, "asides": ["wag", "beg"]}
    m["wag"] = {"frames": [src[i] for i in (0, 1, 2, 3, 4, 5) * 4], "times": [0.09] * 24, "then": "stand"}
    m["beg"] = {"frames": [src[i] for i in (6, 1, 7, 3, 6, 5) * 2], "times": [0.13] * 12, "then": "stand"}
    m["prick"] = {"frames": [src[5], listening(1), listening(3)], "times": [0.05, 0.06, 0.10], "then": "listen"}
    m["listen"] = {"frames": [listening(2), listening(2), listening(2, False), listening(2), listening(2), listening(2)], "times": [0.9, 0.4, 0.09, 0.5, 0.7, 0.3], "loop": True}
    m["wait"] = {"frames": [src[i] for i in (0, 1, 2, 3, 4, 5)], "times": [0.08] * 6, "loop": True}
    m["run"] = {"frames": [dog(**g, beat=i * np.pi / 3) for i, g in enumerate(GALLOP)], "times": [0.1] * 6, "loop": True, "stride": 108}
    return m


if __name__ == "__main__":
    import sys
    os.makedirs(sys.argv[1], exist_ok=True)
    contact("rusty", moves(), sys.argv[1], 5, ground=FOOT)
