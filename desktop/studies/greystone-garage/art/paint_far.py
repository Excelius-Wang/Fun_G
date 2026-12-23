"""Paints the far side of the scene pixel by pixel: sky, ridge, rail bridge, beacons, tug, dry salt pan.
No generated pictures. Usage: python3 art/paint_far.py [folder]
Writes sky.png, cloud.png, far.png and pan.png into godot/world/places/garage/art, or into the folder given.
Picture units: 57 pixels = 1 metre of the set. Column 0 is x = X0, row 0 is u = TOP."""
import os
import sys
import numpy as np
from PIL import Image

P = 57
X0, X1, TOP, HOR, LOW = -20.0, 19.0, 14.0, 8.45, 3.4
W = int((X1 - X0) * P)
rng = np.random.default_rng(12)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../godot/world/places/garage/art")
hexa = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16 - 0.5


def hsh0(k):
    return float((np.sin(k * 91.7) * 43758.5453) % 1.0)


def noise(x, y, seed):
    def h(a, b):
        v = np.sin(a * 127.1 + b * 311.7 + seed * 74.7) * 43758.5453
        return v - np.floor(v)
    i, j = np.floor(x), np.floor(y)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    return (h(i, j) * (1 - f) + h(i + 1, j) * f) * (1 - g) + (h(i, j + 1) * (1 - f) + h(i + 1, j + 1) * f) * g


def fbm(x, y, seed, n=4):
    s, a, t = 0, 0.5, 0
    for k in range(n):
        s = s + a * noise(x * 2 ** k, y * 2 ** k, seed + k * 13)
        t += a
        a *= 0.5
    return s / t


def bands(v, stops, steps):
    """v in 0..1 to a stepped, dithered ramp through the given colours."""
    h, w = v.shape
    d = B4[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4]
    v = np.clip(np.floor(v * steps + 0.5 + d * 0.85) / steps, 0, 1) * (len(stops) - 1)
    i = np.minimum(v.astype(int), len(stops) - 2)
    c = np.array([hexa(s) for s in stops])
    return c[i] + (c[i + 1] - c[i]) * (v - i)[..., None]


def save(name, rgb, a=None):
    h, w = rgb.shape[:2]
    a = np.full((h, w), 255.0) if a is None else a
    Image.fromarray(np.dstack([rgb.clip(0, 255), a]).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True)


# ---------------------------------------------------------------- sky
SUN = (-9.35, 9.02)
H = int((TOP - HOR + 0.6) * P)
yy, xx = np.mgrid[0:H, 0:W]
x, u = X0 + xx / P, TOP - yy / P
t = np.clip((TOP - u) / (TOP - HOR), 0, 1)
r = np.hypot((x - SUN[0]) * 0.62, (u - SUN[1]) * 1.25)
glow = np.exp(-r * 0.42)
v = np.clip(t ** 1.35 * 0.86 + glow * 0.34, 0, 1)
sky = bands(v, ["466a86", "6f879a", "a99a9f", "dfa287", "f8b071", "ffc777", "ffe09a"], 26)
# Long flat cloud. It drifts, so only its shape is painted here: red says lit edge, body or core, green the
# height it was taken at. backdrop.gdshader gives it the light of the place it has drifted to.
SPAN = X1 - X0
join = np.clip((x - (X1 - 11.0)) / 10.0, 0, 1)
join = join * join * (3 - 2 * join)
def round_the_sky(f):                                     # the right end runs into the left one
    return f(x) * (1 - join) + f(x - SPAN) * join
cloud = np.zeros((H, W, 3))
cover = np.zeros((H, W))
for lay, (scale, cut) in enumerate([(0.16, 0.56), (0.24, 0.60)]):
    def deep(du):
        def one(q):
            warp = fbm(q * 0.5, u * 1.4, 31 + lay) * 1.6
            return fbm(q * scale + warp * 0.3 + lay * 9, (u + du) * (1.35 + lay * 0.5) + warp, 3 + lay * 5, 5)
        return round_the_sky(one) - 0.05 * np.abs(u + du - (11.2 - lay * 1.5))
    d, under, over = deep(0), deep(-0.14), deep(0.12)
    core = np.clip((d - cut) * 9, 0, 1)
    tone = np.where(under <= cut, 255.0, np.where(over <= cut, 120.0, 90.0 - 60.0 * core))
    edge = (d > cut + 0.035) | ((d > cut) & (B4[yy % 4, xx % 4] > -0.1))
    m = (d > cut) & edge
    cloud[m, 0], cover[m] = tone[m], 255.0
save("cloud.png", cloud, cover)
disc = np.hypot(x - SUN[0], u - SUN[1])
sky[disc < 0.66] = hexa("ffd98c")
sky[disc < 0.56] = hexa("ffeeb4")
sky[disc < 0.50] = hexa("fffbe0")
for i, (dy, half) in enumerate([(-0.18, 0.75), (-0.30, 0.52), (0.13, 0.42)]):
    s = (np.abs(u - SUN[1] - dy) < 0.022) & (np.abs(x - SUN[0] - 0.12 * i) < half)
    sky[s] = hexa("f6b272")
save("sky.png", sky)

# ---------------------------------------------------------------- ridge, bridge, beacons, tug
TOPF, BOT = 11.4, 6.2
H = int((TOPF - BOT) * P)
yy, xx = np.mgrid[0:H, 0:W]
x, u = X0 + xx / P, TOPF - yy / P
far = np.zeros((H, W, 3))
al = np.zeros((H, W))
near_sun = np.exp(-np.abs(x - SUN[0]) * 0.23)


def lay(mask, rgb):
    far[mask] = (rgb if rgb.shape == far.shape else np.broadcast_to(rgb, far.shape))[mask]
    al[mask] = 255


for k, (h0, rough, a, b) in enumerate([(0.62, 0.9, "d99a80", "f6b980"), (0.36, 1.7, "b97a76", "e6a47c")]):
    # The Broken Ridge stands to the west, on the left, and falls away towards the open pan
    west = np.clip((2.0 - x) / 16, 0, 1) ** 1.2 * 1.35 + 0.22
    n = fbm(x * 0.42 * rough, x * 0 + k * 3.3, 60 + k, 5)
    mesa = np.floor(n * 7) / 7 * 0.75 + n * 0.25
    crest = HOR + h0 * west * (0.35 + 1.25 * mesa) - 0.06
    m = (u < crest) & (u > HOR - 0.12)
    tone = hexa(a) + (hexa(b) - hexa(a)) * np.clip(near_sun * 1.15 + (HOR + 0.35 - u) * 0.5, 0, 1)[..., None]
    lit = (crest - u < 0.035) & m
    lay(m, tone)
    far[lit] = far[lit] * 0.5 + hexa("ffd59a") * 0.5
    seam = m & (noise(x * 7, u * 0.6 + k * 5, 5) > 0.74) & (crest - u > 0.06)
    far[seam] *= 0.93

def rect(x0, x1, u0, u1, c, k=1.0):
    lay((x >= x0) & (x < x1) & (u >= u0) & (u < u1), hexa(c) * k)


def slope(x0, u0, x1, u1, w, c):
    t = np.clip((x - x0) / (x1 - x0 + 1e-9), 0, 1)
    lay((x >= min(x0, x1)) & (x <= max(x0, x1)) & (np.abs(u - (u0 + (u1 - u0) * t)) < w), hexa(c))


# Rail bridge: piers walk out from the west and stop
IR, IL = "8b5f6c", "c98a7c"
for i in range(9):
    px = -17.7 + i * 1.02
    top = 8.98 - 0.012 * i
    if i == 7:
        rect(px - 0.07, px + 0.09, HOR - 0.1, 8.72, IR)
        continue
    rect(px - 0.09, px + 0.09, HOR - 0.14, top, IR)
    rect(px - 0.09, px - 0.05, HOR - 0.14, top, IL)
    rect(px - 0.16, px + 0.16, HOR - 0.18, HOR - 0.10, IR)
    if i < 6:
        rect(px, px + 1.02, top, top + 0.09, IR)
        rect(px, px + 1.02, top + 0.075, top + 0.11, "e8a884")
        for j in range(4):
            slope(px + j * 0.255, top - 0.01, px + (j + 1) * 0.255, top - 0.16 if j % 2 == 0 else top - 0.01, 0.013, IR)
        rect(px, px + 1.02, top - 0.18, top - 0.155, IR)
slope(-11.6, 9.0, -11.05, 8.62, 0.05, IR)
slope(-10.6, 8.72, -10.2, 8.5, 0.04, IR)

# Twin beacons, one lamp still answers
for bx, h, lamp in [(0.55, 1.05, True), (1.75, 0.86, False)]:
    b0 = HOR - 0.16
    half = lambda uu: 0.115 - 0.045 * np.clip((uu - b0) / h, 0, 1)
    m = (np.abs(x - bx) < half(u)) & (u > b0) & (u < b0 + h)
    band = np.floor((u - b0) / (h / 5)).astype(int) % 2 == 0
    lay(m & band, hexa("b9574a")); lay(m & ~band, hexa("efc9a4"))
    lit = m & (x - bx < -half(u) + 0.05)
    far[lit] = far[lit] * 0.55 + hexa("ffdfa6") * 0.45
    dim = m & (x - bx > half(u) - 0.05)
    far[dim] *= 0.80
    rect(bx - 0.13, bx + 0.13, b0 + h, b0 + h + 0.035, "6f4c5c")
    rect(bx - 0.06, bx + 0.06, b0 + h + 0.035, b0 + h + 0.15, "ffe7a6" if lamp else "6f5a68")
    rect(bx - 0.09, bx + 0.09, b0 + h + 0.15, b0 + h + 0.19, "8a4a4c")
    rect(bx - 0.20, bx + 0.22, b0 - 0.03, b0 + 0.03, "9b7278")

# The stranded tug, bows up on the crust. Its wheelhouse is gone: it stands on the repair shop roof.
tx, tu, s = 7.55, 7.22, 1.12
hull = lambda q: np.interp(q, [0, 0.12, 0.8, 2.4, 3.2, 3.62], [0.62, 0.60, 0.50, 0.52, 0.72, 0.98])
keel = lambda q: np.interp(q, [0, 0.20, 3.05, 3.62], [0.22, 0.0, 0.03, 0.80])
q = (x - tx) / s; v = (u - tu) / s - 0.085 * q
m = (q > 0) & (q < 3.62) & (v < hull(q)) & (v > keel(q))
grime = fbm(x * 3, u * 1.2, 90)
tone = np.where((v < 0.20)[..., None], hexa("8a4640"), np.where((v < 0.25)[..., None], hexa("d8b48e"), hexa("6a5566")))
tone = tone * (0.86 + 0.28 * (np.floor(grime * 5) / 5))[..., None]
lay(m, tone)
far[m & (hull(q) - v < 0.045)] = hexa("f0b48a")
far[m & (hull(q) - v < 0.12) & (hull(q) - v > 0.045)] = hexa("7c5a68")
for i in range(9):
    d = np.hypot((q - 0.55 - i * 0.25), (v - 0.37)); far[m & (d < 0.035)] = hexa("3f3444")
def trect(a, b, c, d, col):
    lay((q >= a) & (q < b) & (v >= c) & (v < d), hexa(col))
# Deckhouse in the same rust, cream and teal as the wheelhouse on the roof
trect(0.62, 1.98, 0.50, 0.86, "d9b795"); trect(0.62, 1.98, 0.50, 0.57, "a2483f"); trect(0.62, 1.98, 0.76, 0.795, "5b8783"); trect(0.62, 1.98, 0.83, 0.875, "ffe0b0"); trect(0.62, 0.67, 0.50, 0.86, "ffe3b4")
for i in range(4):
    trect(0.80 + i * 0.29, 0.93 + i * 0.29, 0.61, 0.725, "4a3a4c")
trect(0.86, 1.18, 0.86, 1.40, "a2483f"); trect(0.86, 0.92, 0.86, 1.40, "e08a64"); trect(0.84, 1.20, 1.22, 1.28, "e8cfa4"); trect(0.84, 1.20, 1.37, 1.43, "4a3a4c")
# Where the wheelhouse stood: its clean footprint, sawn-off corner posts, a dark stair, wires to nothing
trect(1.36, 1.96, 0.875, 0.915, "fff0cc")
trect(1.52, 1.76, 0.875, 0.935, "3f3444")
for k in range(12):                                         # one torn sheet of the after wall, half a window left in it
    trect(1.34 + k * 0.022, 1.362 + k * 0.022, 0.875, 0.875 + [0.44, 0.45, 0.41, 0.42, 0.34, 0.30, 0.31, 0.22, 0.17, 0.19, 0.10, 0.05][k], "d9b795")
trect(1.34, 1.362, 0.875, 1.32, "ffe3b4"); trect(1.40, 1.47, 1.10, 1.24, "4a3a4c"); trect(1.34, 1.56, 0.93, 0.955, "5b8783")
for a, h in [(1.70, 0.06), (1.84, 0.07), (1.92, 0.30)]:
    trect(a, a + 0.045, 0.875, 0.875 + h, "a2483f"); trect(a, a + 0.018, 0.875, 0.875 + h, "ffd9a4")
for a, b in [(1.66, 0.10), (1.86, -0.10)]:
    for k in range(9):
        trect(a + b * (k / 8) ** 2, a + b * (k / 8) ** 2 + 0.018, 0.91 + k * 0.025, 0.94 + k * 0.025, "5f4a5c")
trect(2.44, 2.49, 0.55, 1.78, "5f4a5c")
slope(tx + 2.46 * s, tu + 1.98 * s, tx + 3.55 * s, tu + 1.26 * s, 0.012, "5f4a5c"); slope(tx + 0.25 * s, tu + 0.70 * s, tx + 2.46 * s, tu + 1.98 * s, 0.012, "5f4a5c")
trect(2.20, 2.76, 1.40, 1.44, "5f4a5c")
trect(2.72, 3.10, 0.60, 0.76, "8a6470")
q = x - tx
bank = 0.17 + 0.12 * np.sin(q * 1.3 + 0.4) + 0.05 * fbm(x * 5, u * 0, 8)
m = (q > -0.9) & (q < 4.7) & (u - tu < bank * np.clip((q + 0.9) * 1.4, 0, 1) * np.clip((4.7 - q) * 1.4, 0, 1)) & (u - tu > -0.04 - 0.20 * np.clip(fbm(x * 1.5, u * 0, 17) * 1.9 - 0.45, 0, 1))
lay(m, hexa("e2b79c"))
far[m & (bank - (u - tu) < 0.05)] = hexa("fff0cc")
far[m & (u - tu < 0.0) & (B4[yy % 4, xx % 4] > -0.1)] = hexa("c79a94")
for k in range(34):  # broken plates shoved up along the bilge, no two alike
    a = -0.70 + k * 0.155 + 0.10 * hsh0(k + 9)
    h = 0.05 + 0.24 * hsh0(k) ** 2.2
    w = 0.05 + 0.13 * hsh0(k + 21)
    lean = (hsh0(k + 40) - 0.5) * 1.5
    e = u - tu + 0.05
    m = (e > 0) & (e < h) & (np.abs(q - a - e * lean) < w * (1 - 0.75 * e / h))
    lay(m, hexa(["f6dcb4", "d9ab98", "fff0cc", "e2b79c"][k % 4]))
    far[m & (q - a - e * lean < -w * (1 - 0.75 * e / h) + 0.03)] = hexa("fff3d2")
save("far.png", far, al)

# ---------------------------------------------------------------- dry pan, plates in perspective
H = int((HOR - LOW) * P)
yy, xx = np.mgrid[0:H, 0:W]
x, u = X0 + xx / P, HOR - (yy + 0.5) / P
drop = HOR - u
z = 5.2 / (drop + 0.16)
gx, gz = (x + 1.5) * z * 0.26, z * 3.9
i, j = np.floor(gx), np.floor(gz)
best, second, ident = np.full(gx.shape, 9.0), np.full(gx.shape, 9.0), np.zeros(gx.shape)
hsh = lambda a, b, s: (np.sin(a * 127.1 + b * 311.7 + s) * 43758.5453) % 1.0
for dj in (-1, 0, 1):
    for di in (-1, 0, 1):
        a, b = i + di, j + dj
        d = (a + 0.1 + 0.8 * hsh(a, b, 1) - gx) ** 2 + (b + 0.1 + 0.8 * hsh(a, b, 2) - gz) ** 2
        hit = d < best
        second = np.where(hit, best, np.minimum(second, d))
        ident = np.where(hit, hsh(a, b, 3), ident)
        best = np.where(hit, d, best)
edge = np.sqrt(second) - np.sqrt(best)
depth = np.clip(drop / (HOR - LOW), 0, 1)
path = np.exp(-((x - SUN[0] - 0.55 * drop) / (0.75 + drop * 0.85)) ** 2)
streak = fbm(x * 0.16, drop * 7 / (0.5 + drop), 44, 3)
v = np.clip(0.88 - depth * 0.62 + path * 0.45 + (streak - 0.5) * 0.55 + (ident - 0.5) * 0.26 * np.clip(depth * 4.0 - 0.3, 0, 1), 0, 1)
pan = bands(v, ["ab8f97", "c4a29d", "dcb9a4", "edcaa6", "f8dcae", "fff0c8"], 18)
wide = 0.045 + 0.05 * np.clip(1 - depth * 3, 0, 1)
fade = np.clip(depth * 5.5 - 0.42, 0, 1)
pan = np.where(((edge < wide) & (fade > 0.12))[..., None], pan * (1 - np.array([0.26, 0.33, 0.27]) * fade[..., None]), pan)
rim = (edge >= wide) & (edge < wide + 0.07) & (fade > 0.3)
pan[rim] = pan[rim] * 0.6 + hexa("ffe6bc") * 0.4
glint = (rng.random(pan.shape[:2]) > 0.992) & (path > 0.3) & (depth > 0.16)
pan[glint] = hexa("fff3cc")
damp = (fbm(x * 0.22 + 4, drop * 3.0, 71, 4) > 0.63) & (depth > 0.05) & (path < 0.4)
pan[damp] = pan[damp] * np.array([0.90, 0.92, 1.0])
# Stakes over sounded ground, smaller and smaller towards the tug
for k in range(9):
    f = k / 8
    sx, su, h = 9.3 - 0.55 * f + 0.25 * np.sin(k * 1.7), 6.1 + 1.55 * (1 - (1 - f) ** 1.7), 0.62 * (1 - f) + 0.09
    w = max(1, int(3.5 * (1 - f)))
    c, r0 = int((sx - X0) * P), int((HOR - su) * P)
    pan[max(0, r0 - int(h * P)):r0, c:c + w] = hexa("6b4a54")
    pan[max(0, r0 - int(h * P)):r0, c:c + 1] = hexa("e0a27c")
    pan[r0:r0 + max(1, w // 2), c:c + int(h * P * 1.1)] *= 0.80
# The slip behind the shop. Every year the water stood further off, so every year they laid another length of rail.
R0, R1 = np.array([5.1, 5.35]), np.array([8.05, 7.06])   # near end behind the shop, far end under the tug's stern
def spot_at(t):
    f = 1 - (1 - t) ** 1.9                                # equal lengths of track shrink with distance
    p = R0 + (R1 - R0) * f + np.array([0.35 * f * (1 - f), 0])
    return p, 0.40 * (1 - f) + 0.055
def blot(x0, x1, u0, u1, col, k=1.0):
    a, b = int((x0 - X0) * P), max(int((x1 - X0) * P), int((x0 - X0) * P) + 1)
    c, d = int((HOR - u1) * P), max(int((HOR - u0) * P), int((HOR - u1) * P) + 1)
    pan[c:d, a:b] = pan[c:d, a:b] * (1 - k) + hexa(col) * k
for n in range(30):                                       # sleepers, some lifted or gone
    t = n / 29
    (cx, cu), g = spot_at(t)
    if hsh0(n + 3) > 0.86:
        continue
    th = 0.075 * g / 0.45 + 0.012
    w = g * (1.25 + 0.2 * hsh0(n))
    blot(cx - w, cx + w, cu - th * 1.6, cu - th * 0.4, "b08f8c", 0.7)
    blot(cx - w, cx + w, cu - th * 0.5, cu + th * 0.6, "7d574f" if n % 3 else "694a52")
    blot(cx - w, cx + w, cu + th * 0.35, cu + th * 0.6, "e6b48c")
for k in range(900):                                      # rails
    t = k / 899
    (cx, cu), g = spot_at(t)
    if 0.40 < t < 0.44 or 0.73 < t < 0.75:                # salt has swallowed these lengths
        continue
    w = 0.075 * g / 0.45 + 0.012
    for sx in (-1, 1):
        blot(cx + sx * g * 0.72 - w, cx + sx * g * 0.72 + w * 0.3, cu, cu + 0.018, "a3503e")
        blot(cx + sx * g * 0.72 - w, cx + sx * g * 0.72 - w * 0.45, cu, cu + 0.018, "f0a878")
(cx, cu), g = spot_at(0.30)                               # the cradle, left where it stopped
blot(cx - g * 1.1, cx + g * 1.9, cu - 0.10, cu - 0.02, "a88a8c", 0.8)
blot(cx - g * 1.1, cx + g * 1.1, cu - 0.05, cu + 0.09, "6b4a4a"); blot(cx - g * 1.1, cx + g * 1.1, cu + 0.07, cu + 0.10, "e0a27c")
for sx in (-1, 1):
    for k in range(19):
        blot(cx + sx * (0.55 + 0.045 * k) * g - 0.03, cx + sx * (0.55 + 0.045 * k) * g + 0.03, cu + 0.09 + k * 0.022, cu + 0.12 + k * 0.022, "8a5a48")
        blot(cx + sx * (0.55 + 0.045 * k) * g - 0.03, cx + sx * (0.55 + 0.045 * k) * g - 0.012, cu + 0.09 + k * 0.022, cu + 0.12 + k * 0.022, "ffc48c")
save("pan.png", pan)
print("painted", W)
