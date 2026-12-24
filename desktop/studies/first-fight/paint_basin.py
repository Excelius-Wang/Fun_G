"""Paints the far side of the salt flat outside Greystone early in the morning: sky, cloud, ridge, beacons, tug, pan.
Usage: python3 paint_basin.py [folder]. Writes into godot/battle/art, or into the folder given.
Picture units: 57 pixels = 1 metre of the set. Column 0 is x = X0, row 0 is u = TOP. The sun stands low outside the picture, to the right."""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../scene-kit"))
from paint import B4, P, bands, fbm, hexa, hsh0, keep, noise

X0, X1, TOP, HOR, LOW = -16.0, 16.0, 9.6, 4.65, 3.0
W = int((X1 - X0) * P)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../godot/battle/art")


def field(top, low):
    h = int((top - low) * P)
    yy, xx = np.mgrid[0:h, 0:W]
    return X0 + (xx + 0.5) / P, top - (yy + 0.5) / P, yy, xx


# ---------------------------------------------------------------- sky and cloud
x, u, yy, xx = field(TOP, HOR - 0.3)
t = np.clip((TOP - u) / (TOP - HOR), 0, 1)
east = np.exp(-np.hypot((x - 17.0) * 0.50, (u - HOR - 0.7) * 1.05) * 0.22)
v = np.clip(t ** 1.25 * 0.70 + east * 0.46 * (0.35 + 0.65 * t), 0, 1)
keep(os.path.join(OUT, "sky.png"), bands(v, ["3f6d90", "5f8fa9", "8fb2bb", "c3cdc0", "f0d8b2", "ffdf9f", "ffeebc"], 30))

SPAN = X1 - X0
join = np.clip((x - (X1 - 9.0)) / 8.0, 0, 1)
join = join * join * (3 - 2 * join)
cloud = np.zeros(x.shape + (3,))
cover = np.zeros(x.shape)
for lay, (scale, cut, mid) in enumerate([(0.20, 0.53, 7.6), (0.30, 0.56, 5.9)]):
    def deep(du, dx=0.0):
        def one(q):
            warp = fbm(q * 0.45, u * 1.2, 51 + lay) * 1.7
            return fbm(q * scale + warp * 0.35 + lay * 11, (u + du) * (1.15 + lay * 0.7) + warp, 23 + lay * 5, 5)
        return one(x + dx) * (1 - join) + one(x + dx - SPAN) * join - 0.045 * np.abs(u + du - mid)
    d, sunny, under = deep(0), deep(0.10, 0.12), deep(-0.16)
    m = d > cut + 0.02 * (B4[yy % 4, xx % 4])
    core = np.clip((d - cut) * 7, 0, 1)
    lit = np.clip((d - sunny) * 9 + 0.35, 0, 1)
    k = np.clip(0.50 + 0.42 * lit - 0.40 * core + 0.35 * east * 1.6 - 0.10 * (under > cut), 0, 1)
    tone = bands(k, ["7f8fa6", "a3a9b2", "d2bfb4", "f3d6b6", "ffecc8"], 12)
    cloud[m] = tone[m]
    cover[m] = 255
keep(os.path.join(OUT, "cloud.png"), cloud, cover)

# ---------------------------------------------------------------- ridge, bridge, beacons, tug
TOPF = 9.4
x, u, yy, xx = field(TOPF, 2.9)
far = np.zeros(x.shape + (3,))
al = np.zeros(x.shape)
dither = B4[yy % 4, xx % 4]


def lay(mask, rgb):
    far[mask] = (rgb if getattr(rgb, "shape", None) == far.shape else np.broadcast_to(rgb, far.shape))[mask]
    al[mask] = 255


for k, (h0, rough, a, b) in enumerate([(0.95, 0.55, "8fa6b4", "c9c6b8"), (0.55, 1.05, "7d8ba0", "c0aca2")]):
    west = np.clip((5.0 - x) / 18, 0, 1) ** 1.3 * 1.25 + 0.16
    n = fbm(x * 0.42 * rough + 3, x * 0 + k * 3.3, 60 + k, 5)
    mesa = np.floor(n * 7) / 7 * 0.8 + n * 0.2
    crest = HOR + h0 * west * (0.30 + 1.25 * mesa) - 0.05
    m = (u < crest) & (u > HOR - 0.10)
    warm = np.clip((x + 16) / 40 + (HOR + 0.5 - u) * 0.45, 0, 1)[..., None]
    lay(m, hexa(a) * (1 - warm) + hexa(b) * warm)
    far[m & (crest - u < 0.035)] = hexa("f2dcb8")
    face = m & (noise(x * 5.5, u * 0.5 + k * 5, 5) > 0.70) & (crest - u > 0.07)
    far[face] *= 0.92


def rect(x0, x1, u0, u1, c):
    lay((x >= x0) & (x < x1) & (u >= u0) & (u < u1), hexa(c))


for i in range(7):                                        # the rail bridge, a long way off now
    px = -15.4 + i * 0.78
    rect(px - 0.05, px + 0.05, HOR - 0.08, HOR + 0.42, "7a7f92")
    rect(px + 0.02, px + 0.05, HOR - 0.08, HOR + 0.42, "b9ab9f")
    if i < 5:
        rect(px, px + 0.78, HOR + 0.40, HOR + 0.47, "7a7f92")
        rect(px, px + 0.78, HOR + 0.455, HOR + 0.475, "e3cda8")

for bx, h, lamp in [(4.35, 1.62, True), (6.55, 1.30, False)]:   # the twin beacons
    b0 = HOR - 0.26
    half = 0.185 - 0.075 * np.clip((u - b0) / h, 0, 1)
    m = (np.abs(x - bx) < half) & (u > b0) & (u < b0 + h)
    band = np.floor((u - b0) / (h / 5)).astype(int) % 2 == 0
    lay(m & band, hexa("a8503f")); lay(m & ~band, hexa("dfc6a4"))
    turn = (x - bx) / half
    far[m & (turn > 0.45)] = far[m & (turn > 0.45)] * 0.55 + hexa("ffeabf") * 0.45
    far[m & (turn < -0.25)] *= np.array([0.74, 0.76, 0.88])
    far[m & (turn < -0.70)] *= np.array([0.84, 0.86, 0.94])
    far[m & (np.abs(((u - b0) / (h / 5)) % 1.0) < 0.05)] *= 0.82
    rect(bx - 0.20, bx + 0.20, b0 + h, b0 + h + 0.05, "5d5668")
    rect(bx - 0.095, bx + 0.095, b0 + h + 0.05, b0 + h + 0.24, "fff1c4" if lamp else "67788a")
    for dx in (-0.095, 0.0, 0.08):
        rect(bx + dx, bx + dx + 0.018, b0 + h + 0.05, b0 + h + 0.24, "5d5668")
    m = (u >= b0 + h + 0.24) & (u < b0 + h + 0.38) & (np.abs(x - bx) < 0.15 * (1 - (u - b0 - h - 0.24) / 0.16))
    lay(m, hexa("8a4440")); far[m & (x > bx + 0.02)] = hexa("d98a62")
    rect(bx - 0.36, bx + 0.38, b0 - 0.05, b0 + 0.05, "8d8b98"); rect(bx - 0.36, bx + 0.38, b0 + 0.03, b0 + 0.055, "f3e3c4")

# The stranded tug. Its door is gone: something on the pan walked off with it.
TX, TU, S = -10.9, 3.62, 1.86
hull = lambda q: np.interp(q, [0, 0.12, 0.8, 2.4, 3.2, 3.62], [0.62, 0.60, 0.50, 0.52, 0.72, 0.98])
keel = lambda q: np.interp(q, [0, 0.20, 3.05, 3.62], [0.22, 0.0, 0.03, 0.80])
q = (x - TX) / S
v = (u - TU) / S - 0.075 * q
m = (q > 0) & (q < 3.62) & (v < hull(q)) & (v > keel(q))
grime = np.floor(fbm(x * 2.2, u * 0.8, 90) * 6) / 6
run = noise(x * 6.0, u * 0.35, 77)
tone = np.where((v < 0.20)[..., None], hexa("7d3b38"), np.where((v < 0.235)[..., None], hexa("d8bd98"), hexa("4d5268")))
tone = tone * (0.80 + 0.40 * grime)[..., None]
tone = np.where(((run > 0.66) & (v > 0.05) & (v < 0.46))[..., None], tone * 0.55 + hexa("9a5238") * 0.45, tone)
seam = (np.abs((v * 9.0) % 1.0) < 0.06) | (np.abs((q * 3.1 + np.floor(v * 9.0) * 0.37) % 1.0) < 0.018)
tone = np.where(seam[..., None], tone * 0.84, tone)
bow = np.clip((q - 2.4) / 1.2, 0, 1)[..., None]           # the bow turns into the sun
lay(m, tone * (1 - 0.42 * bow) + hexa("eeb98c") * 0.42 * bow)
far[m & (hull(q) - v < 0.035)] = hexa("ffe2b4")
far[m & (hull(q) - v < 0.10) & (hull(q) - v > 0.035)] = hexa("6d6478")
far[m & (np.abs(v - 0.34) < 0.014)] = hexa("8d7c84")
for i in range(9):
    d = np.hypot(q - 0.52 - i * 0.25, v - 0.415)
    far[m & (d < 0.040)] = hexa("b98f6a"); far[m & (d < 0.028)] = hexa("262433")


def tr(a, b, c, d, col):
    lay((q >= a) & (q < b) & (v >= c) & (v < d), hexa(col))


tr(0.60, 2.02, 0.50, 0.92, "cdb894"); tr(0.60, 2.02, 0.50, 0.565, "8f3f37"); tr(0.60, 2.02, 0.80, 0.832, "3f7a78"); tr(0.58, 2.05, 0.892, 0.930, "ffe9c0")
tr(1.97, 2.02, 0.50, 0.90, "fff0ca"); tr(0.60, 0.66, 0.50, 0.90, "94897f")
for i, a in enumerate([0.76, 1.02, 1.74]):
    tr(a, a + 0.15, 0.635, 0.765, "93734f"); tr(a + 0.012, a + 0.138, 0.647, 0.753, "2c2f42"); tr(a + 0.09, a + 0.125, 0.70, 0.745, "7f95a0" if i else "2c2f42")
tr(1.28, 1.56, 0.515, 0.80, "3f7a78"); tr(1.30, 1.54, 0.515, 0.785, "191824"); tr(1.30, 1.37, 0.515, 0.60, "33303e")   # the empty doorway
tr(1.545, 1.60, 0.56, 0.59, "8f3f37"); tr(1.545, 1.60, 0.70, 0.73, "8f3f37")
tr(0.84, 1.18, 0.92, 1.52, "9a4338"); tr(1.11, 1.18, 0.92, 1.52, "e79a6c"); tr(0.84, 0.91, 0.92, 1.52, "6b333a"); tr(0.82, 1.20, 1.33, 1.39, "e2caa0"); tr(0.82, 1.20, 1.49, 1.55, "3a3446")
tr(1.36, 1.96, 0.93, 0.955, "fff0cc")
for k in range(16):                                        # what is left of the wheelhouse wall
    tr(1.34 + k * 0.018, 1.358 + k * 0.018, 0.93, 0.93 + [.46, .47, .46, .43, .44, .36, .34, .31, .33, .24, .22, .17, .19, .10, .06, .04][k], "cdb894")
tr(1.40, 1.48, 1.12, 1.27, "2c2f42"); tr(1.34, 1.56, 0.985, 1.01, "3f7a78")
for a, h in [(1.70, 0.06), (1.84, 0.07), (1.92, 0.34)]:
    tr(a, a + 0.045, 0.93, 0.93 + h, "8f3f37"); tr(a + 0.028, a + 0.045, 0.93, 0.93 + h, "ffd9a4")
mast = (q > 2.44) & (q < 2.485) & (v > 0.52) & (v < 1.95)
lay(mast, hexa("5a5264")); lay(mast & (q > 2.47), hexa("f0c896"))
tr(2.18, 2.78, 1.54, 1.575, "5a5264"); tr(2.18, 2.78, 1.568, 1.580, "f0c896")


def wire(a, b, col="5a5264"):
    f = np.clip((q - a[0]) / (b[0] - a[0]), 0, 1)
    lay((q > min(a[0], b[0])) & (q < max(a[0], b[0])) & (np.abs(v - (a[1] + (b[1] - a[1]) * f) + 0.05 * f * (1 - f)) < 0.0055), hexa(col))


wire((2.46, 1.93), (3.55, 0.98)); wire((0.20, 0.64), (2.46, 1.93)); wire((2.46, 1.93), (1.18, 1.50))
tr(2.74, 3.12, 0.60, 0.77, "77687a"); tr(2.74, 3.12, 0.755, 0.775, "f0cda0")
q2 = x - TX                                                # salt drifted against the hull, plates shoved up along it
bank = 0.30 + 0.16 * np.sin(q2 * 0.9 + 0.4) + 0.10 * fbm(x * 3, u * 0, 8)
m = (q2 > -1.5) & (q2 < 8.2) & (u - TU < bank * np.clip((q2 + 1.5) * 0.9, 0, 1) * np.clip((8.2 - q2) * 0.9, 0, 1)) & (u - TU > -0.10 - 0.26 * np.clip(fbm(x * 1.2, u * 0, 17) * 1.9 - 0.45, 0, 1))
lay(m, hexa("cfcac8"))
far[m & (bank - (u - TU) < 0.07)] = hexa("fff4d8")
far[m & (u - TU < 0.02) & (dither > -0.1)] = hexa("a9adbd")
for k in range(52):
    a, h, w = -1.2 + k * 0.178 + 0.12 * hsh0(k + 9), 0.08 + 0.42 * hsh0(k) ** 2.4, 0.08 + 0.17 * hsh0(k + 21)
    lean, e = (hsh0(k + 40) - 0.5) * 1.4, u - TU + 0.10
    f = q2 - a - e * lean
    m = (e > 0) & (e < h) & (np.abs(f) < w * (1 - 0.7 * e / h))
    lay(m, hexa(["e9e2d6", "a9adbd", "f7edd6", "c9c6c8"][k % 4]))
    far[m & (f > w * (1 - 0.7 * e / h) - 0.04)] = hexa("fffbe6")
    far[m & (f < -w * (1 - 0.7 * e / h) + 0.05)] = hexa("8f97ad")
keep(os.path.join(OUT, "far.png"), far, al)

# ---------------------------------------------------------------- the pan running out to the horizon
x, u, yy, xx = field(HOR, LOW)
drop = HOR - u
z = 3.1 / (drop + 0.10)
gx, gz = (x + 2.0) * z * 0.20, z * 3.4
i, j = np.floor(gx), np.floor(gz)
best, second, ident = np.full(gx.shape, 9.0), np.full(gx.shape, 9.0), np.zeros(gx.shape)
hsh = lambda a, b, s: (np.sin(a * 127.1 + b * 311.7 + s) * 43758.5453) % 1.0
for dj in (-1, 0, 1):
    for di in (-1, 0, 1):
        a, b = i + di, j + dj
        d = (a + 0.1 + 0.8 * hsh(a, b, 1) - gx) ** 2 + (b + 0.1 + 0.8 * hsh(a, b, 2) - gz) ** 2
        near = d < best
        second = np.where(near, best, np.minimum(second, d))
        ident = np.where(near, hsh(a, b, 3), ident)
        best = np.where(near, d, best)
edge = np.sqrt(second) - np.sqrt(best)
depth = np.clip(drop / 1.45, 0, 1)
streak = fbm(x * 0.12, drop * 9 / (0.4 + drop), 44, 3)
v = np.clip(0.80 - depth * 0.22 + (x / 32) * 0.34 + (streak - 0.5) * 0.75 + (ident - 0.5) * 0.24 * np.clip(depth * 3 - 0.3, 0, 1), 0, 1)
pan = bands(v, ["8b97ae", "a5aebd", "c4c5c8", "e0d9cd", "f4e8cf", "fff6dc"], 20)
fade = np.clip(depth * 4.0 - 0.35, 0, 1)
crack = (edge < 0.05 + 0.04 * (1 - depth)) & (fade > 0.12)
pan = np.where(crack[..., None], pan * (1 - np.array([0.26, 0.22, 0.14]) * fade[..., None]), pan)
rim = (edge >= 0.05) & (edge < 0.13) & (fade > 0.3)
pan[rim] = pan[rim] * 0.55 + hexa("fff8e2") * 0.45
keep(os.path.join(OUT, "pan.png"), pan)
print("painted", W)
