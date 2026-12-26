"""Nora as a puppet: the body of the picture "give", without its arms, its apron and the ends of its headscarf. Those are put on again for every
picture. She is built looking to the left. What looks to the right is turned over at the end and gets its wind from the other side before that,
for on this wall it always blows to the left."""
import os
import numpy as np
from puppet import *

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "../../../godot/opening/art")
CELL, FOOT = (120, 150), 140
DARK, INK = "311d21", "29191f"
RED = [(-9, "813a33"), (-0.46, "9f4c41"), (-0.02, "b85e4f"), (0.88, "c8705b")]
RED_FAR = [(-9, "813a33"), (0.10, "9f4c41"), (0.60, "b85e4f")]
CUFF = [(-9, "813a33"), (-0.35, "9f4c41"), (0.05, "b85e4f"), (0.55, "c8705b")]
SKIN = [(-9, "c48166"), (-0.62, "e1ab89"), (-0.18, "f5c69e")]
UPPER, FORE = 15.0, 14.0
FAR, NEAR = np.array([54.6, 74.4]), np.array([69.6, 75.4])        # shoulders

g = np.array(Image.open(os.path.join(ART, "nora.png")).convert("RGBA"))[20:170, 252:360]
g = np.pad(g, ((0, 0), (0, 12), (0, 0)))
X, Y = places(g)


def runs(table):
    """Rows and columns of the source picture, from where to where in each row."""
    return np.any([(Y == y - 20) & (X >= a - 12) & (X <= b - 12) for y, (a, b) in table.items()], 0)


APRON = {108: (67, 78), 109: (66, 78), 110: (65, 79), 111: (65, 79), 112: (66, 80), 113: (66, 80), 114: (66, 80), 115: (66, 80), 116: (66, 81), 117: (66, 81), 118: (66, 83),
         119: (65, 83), 120: (65, 83), 121: (66, 83), 122: (66, 83), 123: (64, 83), 124: (64, 84), 125: (64, 84), 126: (64, 84), 127: (64, 84), 128: (64, 84), 129: (65, 84),
         130: (66, 84), 131: (66, 83), 132: (68, 80)}
CHEST = {89: (69, 77), 90: (64, 77), 91: (64, 78), **{y: (64, 79) for y in range(92, 104)}, 104: (66, 78), 105: (66, 78), 106: (67, 78), 107: (67, 78)}
skirt = keep(g, runs(APRON))
chest = dab(keep(g, runs(CHEST)), [(x, 68, "c48166") for x in (63, 64, 65, 66, 67)] + [(62, 68, "ab6148")])
head = dab(keep(g, (Y <= 68) & (X >= 48) & ~((X >= 68) & (Y >= 64))), [(67, 66, INK), (67, 65, INK)])
pouch = keep(g, (Y >= 88) & (Y <= 110) & (X >= 45) & (X <= 55) & ~grown(runs(APRON)))
legs = keep(g, (Y >= 111) & (X <= 77) & ~runs(APRON) & ~((Y < 116) & (X > 70)))
SHUT = [(52, 58, "e1ab89"), (53, 58, "e1ab89"), (54, 58, "e1ab89"), (54, 59, "f5c69e"), (53, 60, "351f1f"), (54, 60, "351f1f"), (60, 58, "e1ab89"), (61, 58, "e1ab89"), (62, 58, "e1ab89"),
        (63, 58, "e1ab89"), (60, 59, "f5c69e"), (61, 59, "f5c69e"), (62, 59, "f5c69e"), (63, 59, "f5c69e"), (64, 59, "f5c69e"), (60, 60, "351f1f"), (61, 60, "351f1f"), (62, 60, "351f1f"), (63, 60, "351f1f")]


def _thighs():
    """What the apron hides: trousers up to the waist."""
    o = blank(CELL)
    for y in range(86, 114):
        t = (y - 88) / 25
        l0, l1, r0, r1 = np.interp(t, [0, 1], [55, 52]), np.interp(t, [0, 1], [62, 58.5]), np.interp(t, [0, 1], [62, 63]), np.interp(t, [0, 1], [67, 68.5])
        for x in range(45, 75):
            c = None
            if l0 <= x < l1:
                c = "585b5f" if x < l1 - 3 else "4c4d56" if x < l1 - 2 else "34323d"
            elif r0 <= x < r1:
                c = "34323d" if x < r0 + 2 else "585b5f" if x < r1 - 2 else "3e3f4a"
            elif l1 <= x < r0 and y < 104:
                c = "34323d"
            if c:
                o[y, x] = (*rgb(c), 255)
    return rim(o, INK)


thighs = _thighs()


def apron(gust, beat, wind, spread=0.0):
    """It hangs from the waist. The wind takes it by the hem, most on the side it blows to, and a ripple runs down it."""
    def back(x, y):
        v = np.clip((y - 87.0) / 25.0, 0, 1.3)
        u = np.clip((x - 52) / 20 if wind > 0 else (72 - x) / 20, 0, 1)
        out = gust * v ** 1.35 * (0.30 + 0.70 * u) + (0.55 + 0.10 * gust) * v * np.sin(beat - 3.1 * v - 2.0 * u)
        up = 0.34 * gust * v * u ** 1.5 + 0.7 * v * u * np.sin(beat - 1.2 - 2.4 * u)
        return 62 + (x - wind * out - 62) / (1 + spread * v), y + up
    return rim(bent(skirt, back), INK)


def scarf(beat, wind, gust):
    """The ends of the headscarf at the nape. Blown towards her they lie against her neck."""
    o = blank(CELL)
    if wind < 0:
        return rim(tube(CELL, [(68, 65), (69.0 + 0.4 * np.sin(beat), 67.6)], [1.7, 1.2], [(-9, "813a33"), (0.0, "9f4c41")], (0, -1)), DARK)
    for start, length, droop, late, tones in (((69, 67), 8 + 0.35 * gust, 0.62 - 0.05 * gust, 1.0, [(-9, "813a33"), (0.0, "9f4c41")]), ((69, 65), 10.5 + 0.5 * gust, 0.20 - 0.05 * gust, 0.0, [(-9, "9f4c41"), (-0.2, "b85e4f")])):
        p = [np.array(start, float)]
        for i in range(5):
            a = droop + (0.16 + 0.10 * i) * np.sin(beat - 0.95 * i - late)
            p.append(p[-1] + length / 5 * np.array([np.cos(a), np.sin(a)]))
        o = over(o, rim(tube(CELL, p, [1.5, 1.45, 1.4, 1.35, 1.2, 0.8], tones, (0, -1)), DARK))
    return o


def hand(kind, w, d):
    """From the wrist on, along d."""
    n = np.array([-d[1], d[0]])
    p = lambda a, b: w + d * a + n * b
    if kind == "fist":
        o = tube(CELL, [p(0, 0), p(2.4, 0)], [2.0, 2.5], SKIN)
        return over(o, keep(tube(CELL, [p(3.3, -1.6), p(3.3, 1.6)], [0.75, 0.75], [(-9, "c48166")]), solid(o)))
    if kind == "open":                      # palm up, fingers together, the thumb apart
        return over(tube(CELL, [p(1.0, 0.4), p(3.4, -2.6)], [1.1, 0.8], SKIN), tube(CELL, [p(0, 0), p(3.0, 0.2), p(6.2, 0.5)], [1.8, 2.0, 1.1], SKIN))
    if kind == "edge":                      # held level over the eyes
        o = tube(CELL, [p(0, 0), p(3.4, 0), p(7.4, 0.3)], [1.9, 1.9, 1.2], SKIN)
        return over(o, keep(tube(CELL, [p(3.4, 1.2), p(7.6, 1.2)], [0.6, 0.6], [(-9, "c48166")]), solid(o)))
    o = tube(CELL, [p(0, 0), p(2.4, 0), p(5.4, 0.3)], [1.8, 1.9, 1.3], SKIN)      # hangs
    return over(o, keep(tube(CELL, [p(3.6, 0.5), p(6.4, 0.6)], [0.6, 0.6], [(-9, "c48166")]), solid(o)))


def arm(shoulder, elbow, wrist, kind, along, tones, thick, blouse):
    s, e, w = (np.array(v, float) for v in (shoulder, elbow, wrist))
    d = (w - e) / max(1e-6, np.hypot(*(w - e)))
    h = d if along is None else np.array([np.cos(np.deg2rad(along)), np.sin(np.deg2rad(along))])
    up = (e - s) / max(1e-6, np.hypot(*(e - s)))
    skin = over(hand(kind, w, h), tube(CELL, [e, w], [2.35, 1.85], SKIN))
    sleeve = tube(CELL, [s, e], thick, tones)
    n = np.array([-up[1], up[0]])           # creases before the elbow
    for k, long in ((5.2, 1.3), (8.0, 0.5)):
        sleeve = over(sleeve, keep(tube(CELL, [e - up * k - n * thick[1] * long, e - up * (k - 1.2) + n * thick[1] * 0.2], [0.55, 0.55], [(-9, "813a33" if k < 6 else "9f4c41")]), solid(sleeve)))
    cuff = tube(CELL, [e - up * 1.6, e + d * 1.6], [thick[1] + 0.45, thick[1] + 0.15], CUFF)
    line = keep(tube(CELL, [e + d * 1.4, e + d * 3.0], [3.4, 3.1], [(-9, "5c3530")]), solid(skin))
    o = over(skin, keep(line, ~solid(over(sleeve, cuff))), sleeve, cuff)
    free = solid(blouse) & (np.hypot(X + 0.5 - s[0], Y + 0.5 - s[1]) < 5.2) if blouse is not None else None
    return rim(o, DARK, free)               # on the shoulder it grows out of the blouse, there is no line


def _from_the_side():
    """The picture "hang", she on her toes and seen from the side: head and body without arms, looking to the left."""
    a = np.array(Image.open(os.path.join(ART, "nora.png")).convert("RGBA"))[:, :120]
    x, y = places(a)
    end = {**{r: 58 for r in range(61, 67)}, 67: 59, **{r: 60 for r in range(68, 73)}, 73: 59, 74: 59, 75: 59, 76: 58, 77: 59, 78: 61, 79: 61, 80: 61, 81: 61, 82: 61, 83: 61, 84: 60, 85: 59, 86: 56}
    face = np.any([(y == r) & (x <= e) & (x >= (41 if r > 84 else 30)) for r, e in end.items()], 0)
    front = {**{r: 56 for r in (87, 88)}, **{r: 60 for r in range(89, 96)}, 96: 61, 97: 61, **{r: 62 for r in range(98, 106)}, 106: 61}
    trunk = np.any([(y == r) & (x <= e) & (x >= (51 if r < 89 else 49)) for r, e in front.items()], 0) | ((y >= 106) & (x <= 66))
    def put(m):
        o = blank(CELL)
        ys, xs = np.where(m & solid(a))
        o[ys - 20, 108 - xs] = a[ys, xs]
        return o
    b = put(trunk)
    b = dab(b, [(xx, yy, "c48166") for xx in range(52, 57) for yy in (66,)])
    lines = (DARK, INK, "24151b", "351f1f", "140e17", "1b1113", "291715")
    return rim(put(face), INK, has=lines), rim(b, DARK, has=lines)


side_head, side_body = _from_the_side()


def taller(a, up):
    """The boots stay, the trousers get longer or shorter where nothing is on them."""
    at_ = 113
    if up >= 0:
        return over(shift(keep(a, Y < at_), 0, -up), *[shift(keep(a, Y == at_), 0, -k) for k in range(up + 1)], keep(a, Y >= at_))
    return over(keep(a, Y >= at_ - up), shift(keep(a, Y < at_), 0, -up))


def nora_side(**p):
    """near, far: wrists again. up: how much higher she is than in the picture."""
    p = {**REST, "up": 0, **p}
    long = 32.5
    s1, s2 = np.array([48.0, 67.5 - p["up"]]), np.array([50.8, 71.6 - p["up"]])
    e1, w1 = joint(s1, p["far"], long * 0.52, long * 0.48, p["far_out"])
    e2, w2 = joint(s2, p["near"], long * 0.52, long * 0.48, p["near_out"])
    body = taller(side_body, p["up"])
    hx, hy = p["look"][0], p["look"][1] - p["up"]
    a1 = arm(s1, e1, w1, p["far_do"], p["far_dir"], RED_FAR, (3.0, 2.9), None)
    a2 = arm(s2, e2, w2, p["near_do"], p["near_dir"], RED, (3.4, 3.1), body)
    return over(a1, shift(scarf(p["beat"], p["wind"], p["gust"]), hx - 5, hy), shift(side_head, hx, hy), body, a2)


def rows(a, dx):
    """Every row moved sideways by whole pixels."""
    o = np.zeros_like(a)
    for y in range(a.shape[0]):
        d = int(round(dx(y)))
        o[y] = np.roll(a[y], d, 0)
    return o


REST = dict(far=(49.6, 102.6), far_out=1, far_do="hang", far_dir=None, near=(75.4, 103.4), near_out=1, near_do="hang", near_dir=None, wind=-1, gust=2.0, beat=0.0, breath=0, late=0, look=(0, 0),
            shut=0, lean=0.0, crouch=0.0, tiptoe=0.0, round=None, order="fbhn")


def nora(**p):
    """far, near: where the wrists are, in the picture with her standing upright; out: which way the elbow points. order: far arm, body, head, near arm
    from the back to the front. look: where the head goes. late: the head still where the last breath left it. round: the head is already turned the
    other way and the body has yet to follow; how many pixels it sits further back for that."""
    p = {**REST, **p}
    down = int(round(p["crouch"] - p["tiptoe"]))
    lean, breath = p["lean"], p["breath"]
    move = np.array([lean * 0.75, breath + down])
    s1, s2 = FAR + move, NEAR + move
    e1, w1 = joint(s1, p["far"], UPPER, FORE, p["far_out"])
    e2, w2 = joint(s2, p["near"], UPPER, FORE, p["near_out"])
    b = legs
    if p["tiptoe"] >= 0.5:
        t = p["tiptoe"]
        b = keep(bent(legs, lambda x, y: (x, y + t * np.where(y < 131 - t, 1.0, np.where(x < 59.5, np.clip((x - 46) / 8, 0, 1), np.clip((73 - x) / 8, 0, 1))))), Y < FOOT)
    hips = keep(shift(thighs, 0, min(0, down)), Y >= 87 + down)
    lap = shift(apron(p["gust"], p["beat"], p["wind"], 0.012 * p["crouch"]), lean * 0.15, down)
    top = over(keep(chest, Y >= 86), shift(keep(chest, Y < 86), 0, breath)) if breath else chest
    top = rows(top, lambda y: lean * 0.75 * np.clip((88 - y) / 14, 0, 1)) if lean else top
    body = shift(rim(top, DARK), 0, down)
    hx, hy = lean + p["look"][0], down + breath + p["late"] + p["look"][1]
    hd = dab(head.copy(), SHUT) if p["shut"] else head
    wind = p["wind"] if p["round"] is None else -p["wind"]
    hd = over(shift(scarf(p["beat"], wind, p["gust"]), hx, hy), shift(hd, hx, hy))
    if p["round"] is not None:
        hd = shift(mirror(hd), p["round"])
    a1 = arm(s1, e1, w1, p["far_do"], p["far_dir"], RED_FAR if p["order"][0] == "f" else RED, (3.2, 3.0) if p["order"][0] == "f" else (3.5, 3.3), None if p["order"][0] == "f" else body)
    a2 = arm(s2, e2, w2, p["near_do"], p["near_dir"], RED, (2.9, 3.0), body)
    o = over(hips, b, shift(pouch, lean * 0.1, down))
    for part in p["order"]:
        o = over(o, *{"f": (a1,), "n": (a2,), "b": (lap, body), "h": (hd,)}[part])
    return o


# What she does. A stay goes round and round, everything else is done once and falls back into the stay named last.
CLOTH, STEP = 0.91, 0.14                    # one flap of the apron while she does something; one picture of a stay
BIG, LITTLE = 31.6, 19.8                    # from the wire of a lamp down to its foot: the harbour lamp, the one for Cal
HOOK = (36.0, 10.5)                         # where the wire of the harbour lamp hangs, seen from where she stands
FRONT, BACK = 1, 0                          # a lamp before her, or behind her hands
NUMBERS = ("far", "near", "look", "lean", "crouch", "tiptoe", "gust")
BROW = dict(far=(48.5, 54), far_do="edge", far_dir=2, order="bhfn")
HOLD = dict(far=(44.5, 99.5), far_do="fist", far_dir=90, order="bhfn")
OFFER = dict(far=(29.8, 88), far_do="fist", far_dir=150, order="bhfn")


class Wanted(dict):
    """While trying things out only a few moves are drawn. The others are not even begun."""
    def __init__(self, only=None):
        super().__init__()
        self.only = only


def finished(p, right):
    f = (nora_side if p.get("side") else nora)(**{**{k: v for k, v in p.items() if k != "side"}, "wind": 1 if right else -1})
    return mirror(f) if right else f


def stay(right, pose, hands=(), grip=None, gust=(2.0, 1.8), n=26, blinks=(21,), laps=3):
    """She stands still. One breath in a round, the head a little after the chest, and one gust through her cloth. hands: which of them go with the head.
    gust: in the calm, and how much stronger it gets."""
    frames, grips = [], []
    down = [1 if 4 <= i < 13 else 0 for i in range(n)]
    e, beat = breeze(n, laps)
    for i in range(n):
        p = {**REST, **pose, "breath": down[i], "late": down[i - 1] - down[i], "beat": beat[i], "gust": gust[0] + gust[1] * e[i], "shut": i in blinks}
        for h in hands:
            p[h] = (p[h][0], p[h][1] + down[i - 1])
        frames.append(finished(p, right))
        if grip:
            grips.append(placed(grip, right))
    return {"frames": frames, "times": [STEP] * n, "loop": True, **({"grip": grips} if grip else {})}


def placed(grip, right):
    return None if grip is None else [round(120 - grip[0] if right else grip[0], 2), round(grip[1], 2), grip[2]]


def once(right, steps, then, gust=2.4, marks=None):
    """steps: (seconds, what is different from standing at ease, where the lamp is held). When she turns, the first or last picture has her head round already
    and her body still as it was."""
    long = sum(s[0] for s in steps)
    turns = max(1, round(long / CLOTH))
    frames, grips, t = [], [], 0.0
    for s in steps:
        p = {**REST, "gust": gust, **s[1], "beat": 2 * np.pi * turns * t / long}
        way = p.pop("right", right)
        frames.append(finished(p, way))
        grips.append(placed(s[2] if len(s) > 2 else None, way))
        t += s[0]
    o = {"frames": frames, "times": [s[0] for s in steps], "then": then}
    if any(grips):
        o["grip"] = grips
    if marks:
        o["marks"] = marks
    return o


def moves(only=None):
    m = Wanted(only)
    lamp = dict(near=(76.6, 98), near_do="fist", near_dir=88)
    m["look"] = stay(True, BROW, ("far",), gust=(2.6, 2.2))
    m["look_lamp"] = stay(True, {**BROW, **lamp}, ("far",), (76.7, 101.4, FRONT), gust=(2.2, 1.6))
    m["look_left"] = stay(False, BROW, ("far",), gust=(3.0, 2.4))
    m["stand"] = stay(False, {}, blinks=(2, 22))
    m["hold"] = stay(False, HOLD, grip=(44.5, 102.9, FRONT), gust=(2.6, 2.0))
    m["offer"] = stay(False, OFFER, grip=(27.5, 89.5, FRONT), gust=(2.6, 2.0))
    m["fear"] = stay(True, dict(far=(58, 85), far_out=-1, far_do="fist", far_dir=-35, order="bhfn"), ("far",), gust=(3.6, 2.2), blinks=(18,))
    both = dict(far_do="fist", near_do="fist", far_dir=-20, near_dir=200, order="bhfn")
    up = dict(side=True, far_do="fist", near_do="fist", far_dir=-75, near_dir=-100, near_out=1, far_out=1)
    m["hang"] = once(True, [
        (0.07, {**BROW, **lamp, "far": (45.5, 61), "far_do": "hang", "far_dir": None, "look": (1, 0)}, (76.7, 101.4, FRONT)),
        (0.07, {**lamp, "far": (38.5, 74), "near": (74.5, 97.5), "order": "bhfn", "look": (1, -1)}, (74.5, 101, FRONT)),
        (0.08, {**lamp, "far": (36, 90), "near": (66, 94), "near_dir": 110, "order": "bhfn", "look": (0, 0)}, (64, 97.4, FRONT)),
        (0.09, {**lamp, "far": (29.5, 91), "far_do": "fist", "far_dir": 0, "near": (47, 68), "near_dir": 180, "near_out": 1, "lean": -2, "order": "bhfn", "look": (0, 1)}, (42.5, 67, FRONT)),
        (0.08, {**both, "far": (26.5, 79), "near": (51.5, 78), "far_dir": 0, "near_dir": 180, "lean": -2, "look": (0, 0)}, (38.5, 53, FRONT)),
        (0.07, {**up, "far": (24.5, 67), "near": (39, 69), "far_dir": -30, "near_dir": -150, "up": -2}, (31.5, 40, BACK)),
        (0.07, {**up, "far": (28.5, 57), "near": (41, 58.5), "up": -1, "look": (0, 0)}, (33.5, 24, BACK)),
        (0.08, {**up, "far": (31, 49), "near": (42.5, 50.5), "up": 0, "look": (1, 0)}, (35.4, 13, BACK)),
        (0.10, {**up, "far": (31.5, 45.5), "near": (42.5, 47), "up": 1, "look": (1, 0)}, (36, 8, BACK)),
        (0.10, {**up, "far": (31.5, 47.5), "near": (42.5, 49), "up": 1, "look": (1, 0)}, (*HOOK, BACK)),
        (0.09, {**up, "far": (30, 53), "near": (44, 55), "far_do": "hang", "near_do": "hang", "far_dir": -110, "near_dir": -75, "up": 0, "look": (1, 0)}),
        (0.07, {**up, "far": (30.5, 64), "near": (41, 67), "far_do": "hang", "near_do": "hang", "far_dir": None, "near_dir": None, "up": -2}),
        (0.07, {"far": (34.5, 81), "near": (80, 90), "near_out": 1, "look": (1, 0), "order": "bhfn"}),
        (0.07, {"far": (42, 97), "near": (77.5, 100), "order": "bhfn"}),
        (0.10, {"round": 3})], "stand", 3.0, {"hook": 9})
    m["watch"] = once(True, [(0.09, {"round": 3, "right": False}), (0.06, {"far": (39.5, 96), "order": "bhfn"}), (0.06, {"far": (33, 80), "order": "bhfn", "look": (0, -1)}),
                             (0.06, {"far": (40, 63), "far_dir": -50, "order": "bhfn"}), (0.09, {**BROW, "far": (49, 52.5), "look": (-1, 0)})], "look", 3.6)
    m["gasp"] = once(True, [(0.07, {**BROW, "far": (46, 62), "far_do": "hang", "far_dir": -30}), (0.07, {"far": (49.5, 79), "far_out": -1, "far_do": "fist", "far_dir": -20, "order": "bhfn", "look": (1, 0)}),
                            (0.09, {"far": (57.5, 84), "far_out": -1, "far_do": "fist", "far_dir": -35, "order": "bhfn", "look": (1, 1)})], "fear", 4.6)
    # When she talks one hand says it too: out, held, one small beat, back. Few pictures, and the one that counts stays longest
    palm = dict(far_do="open", order="bhfn")
    m["talk"] = once(False, [(0.07, {"far": (42, 98.5), "order": "bhfn"}), (0.08, {**palm, "far": (39, 93), "far_dir": 170}), (0.42, {**palm, "far": (38.4, 87.5), "far_dir": 200}), (0.09, {**palm, "far": (38.6, 89.5), "far_dir": 185, "look": (0, 1)}),
                             (0.46, {**palm, "far": (38.2, 87), "far_dir": 205, "look": (0, 1)}), (0.09, {**palm, "far": (39, 94), "far_dir": 160}), (0.08, {"far": (43.5, 100), "order": "bhfn"})], "stand")
    knead = dict(far_do="fist", near_do="fist", far_dir=10, near_dir=170, order="bhfn")
    rub = [{**knead, "far": (52, 91), "near": (64.5, 91.5)}, {**knead, "far": (51, 92.5), "near": (65, 90)}]
    m["worry"] = once(False, [(0.07, {"far": (45, 99), "near": (76, 100), "order": "bhfn"}), (0.08, {**knead, "far": (48, 94), "near": (70, 95), "look": (0, 1)}), (0.50, {**rub[0], "look": (0, 1)}), (0.14, {**rub[1], "look": (0, 1)}), (0.14, {**rub[0], "look": (0, 1)}),
                              (0.14, {**rub[1], "look": (0, 1)}), (0.60, rub[0]), (0.08, {"far": (45.5, 99), "near": (75.5, 100), "order": "bhfn"})], "stand")
    m["send"] = once(False, [(0.10, {"far": (57, 86), "far_out": -1, "far_do": "fist", "far_dir": -35, "order": "bhfn", "round": 3, "right": True}), (0.07, {"far": (41, 98), "order": "bhfn"}), (0.06, {"far": (32.5, 91), "order": "bhfn", "look": (-1, 0)}), (0.07, {**palm, "far": (27.5, 82), "far_dir": 180, "look": (-1, 0)}), (0.34, {**palm, "far": (27, 77), "far_dir": 170, "look": (-1, 0)}),
                             (0.08, {**palm, "far": (30, 72), "far_dir": 215, "look": (-1, -1)}), (0.07, {**palm, "far": (27, 75), "far_dir": 185, "look": (-1, 0)}), (0.40, {**palm, "far": (26.5, 78), "far_dir": 162, "look": (-1, 0)}),
                             (0.07, {"far": (34, 93), "order": "bhfn"}), (0.07, {"far": (43.5, 100.5), "order": "bhfn"})], "stand", 4.4)
    # Down for the lantern: it stands a good step beside her, clear of the lamp in her other hand, so she has to bend for it
    knee = lambda c: {"near": (75.4 - 0.62 * c, 103.4 + 0.36 * c), "near_out": 1, "crouch": c, "lean": -0.85 * c, "order": "bhfn", "look": (-0.05 * c, 0.1 * c)}
    m["pick"] = once(False, [(0.06, {**knee(4), "far": (43, 104)}), (0.06, {**knee(10), "far": (36, 111)}), (0.07, {**knee(17), "far": (29, 117), "far_dir": 95}), (0.13, {**knee(21), "far": (25.6, 119.6), "far_do": "fist", "far_dir": 95}),
                             (0.07, {**knee(16), "far": (28, 114.5), "far_do": "fist", "far_dir": 92}, (27.9, 117.9, FRONT)), (0.07, {**knee(10), "far": (34.5, 108.5), "far_do": "fist", "far_dir": 90}, (34.5, 111.9, FRONT)),
                             (0.07, {**knee(3), "far": (41.5, 102), "far_do": "fist", "far_dir": 90}, (41.5, 105.4, FRONT)), (0.08, {**HOLD, "far": (44.5, 98.5)}, (44.5, 101.9, FRONT))], "hold", 4.4, {"take": 4})
    m["give"] = once(False, [(0.07, {**HOLD, "far": (41, 98), "far_dir": 110}, (39.9, 101.2, FRONT)), (0.07, {**HOLD, "far": (35, 93), "far_dir": 130}, (32.9, 95.4, FRONT)), (0.08, {**OFFER, "far": (30.3, 87), "lean": -1}, (28, 88.5, FRONT))], "offer", 3.4)
    m["let_go"] = once(False, [(0.09, {**OFFER, "far": (31, 88), "far_do": "open", "far_dir": 175}), (0.07, {"far": (37, 90), "order": "bhfn"}), (0.07, {"far": (42, 86), "order": "bhfn"}), (0.06, {"far": (42.5, 73), "order": "bhfn"}),
                               (0.06, {"far": (45, 61), "far_dir": -45, "order": "bhfn"}), (0.09, {**BROW, "far": (49, 52.5)})], "look_left", 3.6)
    for k, v in m.items():                   # which of the two lamps it is
        if "grip" in v:
            v["prop"] = "lamp" if k in ("look_lamp", "hang") else "lantern"
    return m


if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    contact("nora", moves(), out, 4, ground=FOOT)
