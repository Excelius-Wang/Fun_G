"""What one sees beyond the salt from the north side of Greystone. Only what docs/design/exploration.md allows there, each thing in the
direction it lies on the map (LANDMARKS below), and drawn as the repair shop and the first fight already show it:
  north-west     the Broken Ridge, and before it the old elevated railway that breaks off
  north          the Stranded Tug on the dry salt, bow to the right, its wheelhouse gone and one door missing
  north by east  the Twin Beacons, the left one taller and still alight
  north-east     White Salt Port, an outline in the haze: freighters aground and two cranes
Plain is fine, wrong is not: no trains, no people, no lights that nobody has decided on. No generated pictures.
Usage: python3 paint_shore.py [--look=FILE]   57 pixels = 1 metre of the picture, the middle column is the middle of the picture."""
import os
import sys
import numpy as np
from scipy.ndimage import gaussian_filter1d, median_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint_air import P, SUN, fbm, hue, show
from paint import noise

W, H, FOOT = 1536, 200, 40                  # FOOT rows lie below the horizon
LANDMARKS = {"ridge": (-12.4, -2.4), "bridge": (-12.9, -3.8), "tug": (-2.90, -0.20), "beacons": (3.95, 4.95), "port": (8.7, 11.4)}      # from, to: metres from the middle
yy, xx = np.mgrid[0:H, 0:W]
X, U = (xx + 0.5) / P - W / P / 2, (H - FOOT - yy - 0.5) / P


class Sheet:
    """Hard-edged paint on a clear sheet: a pixel is there or not."""
    def __init__(self):
        self.c, self.a = np.zeros((H, W, 3)), np.zeros((H, W), bool)

    def lay(self, m, col, k=1.0):
        col = hue(col) if isinstance(col, str) else col
        full = np.broadcast_to(col, (H, W, 3)) * (k[..., None] if isinstance(k, np.ndarray) else k)
        self.c[m] = full[m]
        self.a |= m

    def touch(self, m, k):
        """Lighter or darker where something is already."""
        self.c[m & self.a] *= k

    def box(self, x0, x1, u0, u1, col, k=1.0):
        self.lay((X >= x0) & (X < x1) & (U >= u0) & (U < u1), col, k)

    def line(self, x0, u0, x1, u1, col, w=0.55, sag=0.0):
        """One stroke, w pixels to either side."""
        n = int(max(abs(x1 - x0), abs(u1 - u0)) * P * 3) + 2
        t = np.linspace(0, 1, n)
        px, py = (x0 + (x1 - x0) * t + W / P / 2) * P, H - FOOT - (u0 + (u1 - u0) * t - 4 * sag * t * (1 - t)) * P
        m = np.zeros((H, W), bool)
        r = max(0, int(np.ceil(w - 0.55)))
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                i, j = np.floor(px).astype(int) + dx, np.floor(py).astype(int) + dy
                ok = (i >= 0) & (i < W) & (j >= 0) & (j < H)
                m[j[ok], i[ok]] = True
        self.lay(m, col)


# ---------------------------------------------------------------- north-west: the Broken Ridge
def crest(x, marks, seed, rough):
    """The top edge of a tableland: heights at given places, broken off in blocks, no two of them alike. Also: how high each block's top bed once lay."""
    base = np.interp(x, [m[0] for m in marks], [m[1] for m in marks])
    r = np.random.default_rng(seed)
    cuts = np.cumsum(r.uniform(0.16, 0.62, 90)) - 13.4
    drop = r.choice([0.0, 0.0, 0.02, 0.04, 0.07, 0.11], 91) * rough
    i = np.searchsorted(cuts, x)
    level = np.interp(np.concatenate([[-13.4], cuts])[i], [m[0] for m in marks], [m[1] for m in marks])      # each block has a flat top
    bed = 0.72 * level + 0.28 * base - drop[i] * np.clip(base * 2.2, 0, 1)
    top = 0.80 * bed + 0.20 * gaussian_filter1d(bed, 2.0) + 0.022 * (noise(x * 13, 0 * x, seed + 1) - 0.5) * np.clip(base * 2, 0, 1)      # weather has rounded the corners
    return np.maximum(top, 0), bed


def edge_of_land(x, seed, least, most):
    """Where the land meets the lake bed. Capes come nearer, so they stand lower in the picture; bays lie back. One level line from end to end would be a waterline."""
    n = 0.62 * noise(x * 0.75, 0 * x, seed) + 0.28 * noise(x * 2.3, 0 * x, seed + 1) + 0.10 * noise(x * 7, 0 * x, seed + 2)
    n = np.clip((n - 0.28) / 0.44, 0, 1)
    return -np.round((least + (most - least) * n) * P) / P


def fallen(sh, x, foot, h, seed, count, dark, lit):
    """Blocks that have rolled out on the salt. They stand in front of the edge and break it."""
    r = np.random.default_rng(seed)
    for _ in range(count):
        i = int(r.integers(4, W - 8))
        if h[i] < 0.10:
            continue
        w, t, down = int(r.integers(1, 5)), int(r.integers(1, 3)), int(r.integers(0, 4))
        j = H - FOOT - int(round(foot[i] * P)) + down
        m = np.zeros((H, W), bool); m[max(j - t, 0):j, i:i + w] = True
        sh.lay(m, dark)
        m[:] = False; m[max(j - t, 0), i:i + max(1, w - 1)] = True
        sh.lay(m, lit)


HARD = ((0.0, 0.17), (0.27, 0.40), (0.50, 0.58), (0.70, 0.78))              # how deep under the top the hard beds lie. They stand as walls, what is soft between them has become a slope


def rock(sh, crest_, seed, dark, lit, cliff):
    """A broken tableland: beds that lie level, slipped a little from block to block, and at its foot cones of what has come down.
    Upright strokes all the way down would make it a row of old tower blocks. The sun stands behind it, so only what looks towards the sun has any light."""
    top, bed = crest_
    h, x = top[None], X[0]
    foot = edge_of_land(x, seed + 60, 0.010, 0.072)
    m = (U < h) & (U > foot[None]) & (h > 0.02)
    toward = -np.tanh((X - SUN[0]) / 0.9)                                    # right under the sun neither side has more of it
    out = sum(a * noise(x * f + 3.7 * i, 0 * x, seed + i) for i, (f, a) in enumerate(((0.9, 0.62), (2.1, 0.30), (4.6, 0.10))))      # headlands and bays
    turn = np.gradient(gaussian_filter1d(out, 3.0)) * P
    d = bed[None] - U + 0.010 * (noise(X * 5, 0 * U, seed + 6) - 0.5)
    k = np.full((H, W), 0.60)
    k += 0.10 * np.tanh(1.4 * turn[None] * toward)
    joint = noise(np.floor(x * P / 2) * 0.61, 0 * x, seed + 12) > 0.72      # cracks from top to bottom, but only through one bed at a time
    for n, (a, b) in enumerate(HARD):
        wall = (d >= a) & (d < b)
        face = 0.36 + 0.24 * np.tanh(1.6 * turn[None] * toward) + 0.10 * (noise(X * 7 + 11 * n, 0 * U, seed + 20 + n) - 0.5)
        k = np.where(wall, face, k)
        k = np.where(wall & np.roll(joint, 7 * n)[None] & (d > a + 0.02), k - 0.16, k)
        k = np.where((d >= a) & (d < a + 1.2 / P) & (a > 0), 0.80, k)         # its upper edge catches the sky
        k = np.where((d >= b) & (d < b + 1.6 / P), 0.24, k)                 # and throws a shade on the slope under it
    # Cones of rubble, a big one below each bay and small ones between
    r = np.random.default_rng(seed + 40)
    at = np.cumsum(r.uniform(0.16, 1.05, 48)) - 13.6
    high = np.interp(at, x, top) * cliff * r.uniform(0.40, 1.15, 48)
    way = x[None] - at[:, None]
    hill = high[:, None] - np.abs(way) * np.where(way < 0, r.uniform(0.42, 0.78, (48, 1)), r.uniform(0.42, 0.78, (48, 1))) - 0.030 * noise(way * 6 + 9, at[:, None] + 0 * way, seed + 46)
    who, fall = hill.argmax(0), np.maximum(hill.max(0), 0.06 + 0.03 * noise(x * 3, 0 * x, seed + 41))
    off, apex = (x - at[who])[None], high[who][None]
    ratio = off / np.maximum(apex - U + 0.05, 0.03)
    rubble = U < fall[None]
    slope = 0.56 + 0.12 * np.sign(off) * toward + 0.10 * (fbm(X * 7, U * 9, seed + 44, 3) - 0.5)
    slope -= 0.15 * (noise(ratio * 2.3 + who[None] * 3.7, who[None] + 0 * ratio, seed + 47) > 0.70) * (U < 0.80 * fall[None])      # rills run down from the tip of the cone, but no two alike
    slope += 0.12 * (noise(X * 23, U * 27, seed + 45) > 0.80) * (U < 0.45 * fall[None])      # blocks that have rolled furthest
    k = np.where(rubble, slope, k)
    k = np.where(~rubble & (U < fall[None] + 1.3 / P), k - 0.10, k)
    k = np.round(np.clip(k, 0, 1) * 7) / 7                                  # few tones, flat ones
    c = hue(dark) + (hue(lit) - hue(dark)) * k[..., None]
    sh.lay(m, c)
    near = np.exp(-np.abs(X - SUN[0]) * 0.30)
    for depth, much in ((1.05, 0.72), (2.05, 0.26)):                        # light spills over the edge
        rim = m & (h - U < depth / P)
        sh.c[rim] = sh.c[rim] * (1 - much * (0.30 + 0.70 * near[rim]))[..., None] + hue("ffc98f") * (much * (0.30 + 0.70 * near[rim]))[..., None]
    fallen(sh, x, foot, top, seed + 70, 110, dark, lit)


def hills(sh):
    """The land along the north shore, low and a long way off. It sinks towards the port."""
    x = X[0]
    low = 1 - 0.72 * np.clip((x - 4.5) / 4.0, 0, 1) ** 2
    top = (0.26 + 0.30 * (fbm(x * 0.42, 0 * x, 41, 5) - 0.28) + 0.12 * np.exp(-((x - 0.8) / 2.2) ** 2)) * low
    foot = edge_of_land(x, 63, 0.0, 0.035)[None]
    sh.lay((U < np.round(top * P)[None] / P) & (U > foot), "77728c")
    second = (0.13 + 0.26 * (fbm(x * 0.62 + 9, 0 * x, 47, 5) - 0.28)) * low
    sh.lay((U < np.round(second * P)[None] / P) & (U > foot), "655f7b")


def ridge(sh):
    x = X[0]
    behind = crest(x, [(-13.4, 0.92), (-11.4, 1.02), (-9.6, 0.86), (-7.8, 0.74), (-5.6, 0.72), (-4.0, 0.52), (-2.6, 0.33), (-1.9, 0.20), (-1.2, 0.06), (-0.75, 0.0), (20, 0)], 23, 0.7)      # it has come to an end behind the tug
    rock(sh, behind, 5, "4f4160", "ad8080", 0.40)
    front = crest(x, [(-13.4, 0.96), (-12.3, 1.16), (-11.2, 1.27), (-10.3, 1.18), (-9.7, 0.95), (-9.1, 0.72), (-8.5, 0.66), (-7.9, 0.80), (-7.35, 1.05), (-6.35, 1.04), (-6.20, 0.80), (-5.3, 0.64), (-4.4, 0.42), (-3.5, 0.23), (-2.7, 0.09), (-2.2, 0.0), (20, 0)], 11, 1.0)
    rock(sh, front, 12, "38273c", "bd7a69", 0.44)


# ---------------------------------------------------------------- before it: the elevated railway that breaks off
def bridge(sh):
    """Piers and a deck, coming from the west. One span has fallen, and where it ends the last one leans down to the salt. Nothing stands on it."""
    DARK, SIDE, LIT = "3c2b40", "553d50", "dc9870"
    at = [-12.95, -11.93, -10.93, -9.96, -8.05, -7.17, -6.33, -5.53]
    size = lambda x: np.interp(x, [-13, -5.5, -3.5], [1.0, 0.80, 0.72])
    deck = lambda x: 0.10 + 0.52 * size(x) - 0.10 * (1 - size(x))
    foot = lambda x: -0.115 * size(x) ** 2
    side = lambda x: 1 if x > SUN[0] else -1                                # the lit edge looks towards the sun

    def pier(x, top, broken=False):
        s = size(x)
        w = round(0.078 * s * P) / P
        sh.box(x - w, x + w, foot(x), top, SIDE)
        sh.box(x + w * 0.28 if side(x) > 0 else x - w, x + w if side(x) > 0 else x - w * 0.28, foot(x), top, DARK)
        e = -w if side(x) > 0 else w - 1.01 / P
        sh.box(x + e, x + e + 1.01 / P, foot(x), top, LIT)
        sh.box(x - w - 0.055 * s, x + w + 0.055 * s, foot(x) - 0.035 * s, foot(x) + 0.03 * s, SIDE)      # its block in the ground
        sh.box(x - w - 0.055 * s, x + w + 0.055 * s, foot(x) + 0.012 * s, foot(x) + 0.03 * s, LIT, 0.8)
        if not broken:
            sh.box(x - w - 0.045 * s, x + w + 0.045 * s, top - 0.045 * s, top, DARK)
        else:                                # a ragged head
            for q, t in ((-1.0, 0.03), (-0.5, 0.06), (0.1, 0.02), (0.55, -0.02)):
                sh.box(x + q * w, x + (q + 0.5) * w, top - 0.01, top + t, SIDE)
    for x in at:
        pier(x, deck(x))
    pier(-4.72, 0.24, True)
    pier(-3.98, 0.13, True)

    def beam(x0, x1, d0=0.0, d1=0.0):
        t = np.clip((X - x0) / (x1 - x0), 0, 1)
        low = deck(X) + d0 + (d1 - d0) * t
        s = size(X)
        m = (X >= x0) & (X < x1)
        sh.lay(m & (U >= low) & (U < low + 0.085 * s), SIDE)
        sh.lay(m & (U >= low) & (U < low + 0.030 * s), DARK)
        sh.lay(m & (U >= low + 0.085 * s - 1.2 / P) & (U < low + 0.085 * s), LIT)
        up = np.floor((X - x0) / 0.128).astype(int)
        post = np.abs((X - x0) % 0.128 - 0.02) < 0.55 / P                   # what is left of the parapet
        sh.lay(m & post & (np.sin(up * 7.3 + x0 * 3) > -0.55) & (U >= low + 0.085 * s) & (U < low + 0.125 * s), DARK)
    beam(-13.4, -9.70)
    beam(-8.24, -5.48)
    for x0, u0, x1, u1 in ((-9.70, 0.02, -9.52, -0.05), (-9.70, 0.06, -9.60, 0.02), (-8.24, 0.02, -8.40, -0.07)):      # irons in the break
        sh.line(x0, deck(x0) + u0, x1, deck(x0) + u1, DARK)
    # The last span: its far end lies on the ground
    x0, x1 = -5.50, -4.86
    t = np.clip((X - x0) / (x1 - x0), 0, 1)
    low = deck(x0) * (1 - t) - 0.07 * t
    m = (X >= x0) & (X < x1)
    sh.lay(m & (U >= low) & (U < low + 0.075), SIDE)
    sh.lay(m & (U >= low) & (U < low + 0.028), DARK)
    sh.lay(m & (U >= low + 0.075 - 1.2 / P) & (U < low + 0.075), LIT)


# ---------------------------------------------------------------- north: the Stranded Tug
LEAN = 0.150


def tug(sh, x0=LANDMARKS["tug"][0], foot=-0.335, s=0.745):
    """The same ship as behind the repair shop and in the first fight, further off. q runs from the stern (0) to the bow (3.62), v up from the keel."""
    q, v = (X - x0) / s, (U - foot) / s
    v = v + 0.06 - LEAN * q                 # bow up on the crust, stern sunk in
    hull = np.interp(q, [0, 0.12, 0.8, 2.4, 3.2, 3.62], [0.62, 0.60, 0.50, 0.52, 0.72, 0.98])
    keel = np.interp(q, [0, 0.20, 3.05, 3.62], [0.22, 0.0, 0.03, 0.80])
    px = 1.0 / P / s                        # one pixel, in the ship's own measure
    m = (q > 0) & (q < 3.62) & (v < hull) & (v > keel)
    plate = 0.90 + 0.20 * np.floor(4 * fbm(X * 4.5, U * 2.0, 90, 3)) / 4
    sh.lay(m, "54455a", plate)
    sh.lay(m & (v < 0.20), "7f403c", plate)
    sh.lay(m & (v >= 0.20) & (v < 0.20 + 1.1 * px), "c99a80")
    rust = m & (noise(X * 11, U * 0.6, 77) > 0.70) & (v > 0.22) & (v < 0.47)
    sh.lay(rust, "79504f")
    sh.lay(m & (hull - v < 0.115), "6e5468")
    sh.lay(m & (hull - v < 1.15 * px), "f3b98b")
    sh.lay(m & (q < 1.1 * px), "e8a47c")                                    # the stern looks into the sun
    for i in range(8):
        a, b = 0.62 + i * 0.27, 0.36
        sh.lay(m & (np.abs(q - a) < 0.9 * px) & (np.abs(v - b) < 0.9 * px), "2b2236")

    def tr(a, b, c, d, col):
        sh.lay((q >= a) & (q < b) & (v >= c) & (v < d), col)
    tr(0.62, 1.98, 0.49, 0.87, "b58d7c"); tr(0.62, 1.98, 0.49, 0.555, "8b4540"); tr(0.62, 1.98, 0.765, 0.80, "577a7a"); tr(0.60, 2.00, 0.845, 0.885, "ffd9a6"); tr(0.62, 0.62 + 1.6 * px, 0.49, 0.86, "ffdcaa"); tr(1.90, 1.98, 0.49, 0.845, "8f6d6c")
    for a in (0.78, 1.03, 1.70):
        tr(a, a + 0.14, 0.62, 0.735, "33293d")
    tr(1.27, 1.29 + 0.26, 0.50, 0.77, "577a7a"); tr(1.29, 1.53, 0.50, 0.755, "1d1726")          # nobody has seen that door since
    tr(0.86, 1.18, 0.885, 1.42, "8f433c"); tr(0.86, 0.86 + 1.7 * px, 0.885, 1.42, "f0a273"); tr(1.10, 1.18, 0.885, 1.42, "6a3238"); tr(0.84, 1.20, 1.23, 1.29, "e3bd94"); tr(0.84, 1.20, 1.39, 1.45, "3d3044")
    for k, t in enumerate((0.44, 0.45, 0.40, 0.33, 0.30, 0.21, 0.17, 0.09)):                    # one torn sheet of the wheelhouse wall
        tr(1.34 + k * 0.033, 1.373 + k * 0.033, 0.885, 0.885 + t, "b58d7c")
    tr(1.34, 1.34 + 1.3 * px, 0.885, 1.32, "ffdcaa"); tr(1.41, 1.48, 1.09, 1.21, "3d3044")
    tr(1.90, 1.90 + 1.3 * px, 0.885, 1.17, "8f433c")
    tr(2.44, 2.44 + 1.7 * px, 0.54, 1.82, "4a3b50"); tr(2.44, 2.44 + 0.9 * px, 0.54, 1.82, "d99a76")
    tr(2.20, 2.74, 1.42, 1.42 + 1.1 * px, "4a3b50")
    tr(2.74, 3.10, 0.58, 0.74, "76596a"); tr(2.74, 3.10, 0.74 - 1.1 * px, 0.74, "e8b18a")
    at = lambda a, b: (x0 + a * s, foot + (b - 0.06 + LEAN * a) * s)
    for a, b in (((2.46, 1.80), (3.56, 0.97)), ((0.16, 0.62), (2.46, 1.80))):
        sh.line(*at(*a), *at(*b), "4a3b50", sag=0.012)
    # It does not float: the salt has grown over its stern, and under the bow one can see through
    d = X - x0
    # With the sun behind it, its shade lies towards us, longest under the bow
    hull = sh.a.copy()
    reach = np.interp(d, [-0.1, 0.3, 1.2, 2.2, 2.9, 3.35], [0.03, 0.10, 0.155, 0.150, 0.100, 0.0]) + 0.022 * (noise(X * 6, 0 * U, 14) - 0.5)
    reach = reach * np.clip((3.35 - d) / 0.8, 0, 1) ** 0.5
    shade = (U < foot + 0.030 * np.clip((3.4 - d) / 1.2, 0, 1)) & (U > foot - reach) & (d > -0.1) & (d < 3.35) & ~sh.a
    sh.lay(shade, "9b7f6c"); sh.lay(shade & (U > foot - reach * 0.60) & (d < 2.9), "7d6456")
    under = (d > 0.95) & (d < 2.75) & (np.abs(U - foot + 0.012) < 0.030 * np.clip((2.75 - d) * 1.6, 0, 1)) & ~sh.a
    sh.lay(under, "7a6153")
    ends = np.clip(np.minimum((d + 0.46) / 0.3, (3.05 - d) / 0.5), 0, 1)
    # At both ends the crust breaks off in blocks, each a step lower than the next. Running out in a long thin point it would be the wash of a ship under way
    block = np.floor(d * 7.5 + 0.35 * np.sin(d * 23.0))
    in_steps = np.where((d < 0.10) | (d > 2.30), (block + 0.5) / 7.5, d)
    drop = 0.045 * (np.sin(block * 12.9898) * 43758.5453 % 1.0 - 0.5) * ((d < 0.10) | (d > 2.30))
    bank = drop + np.interp(in_steps, [-0.46, -0.40, -0.12, 0.16, 0.46, 0.80, 1.16, 1.50, 1.78, 2.02, 2.34], [0.020, 0.075, 0.150, 0.250, 0.205, 0.200, 0.262, 0.232, 0.128, 0.050, 0.0]) + 0.075 * (fbm(X * 4.4, 0 * U, 8, 3) - 0.5) * ends
    low = foot - 0.030 - 0.060 * noise(X * 3.1, 0 * U, 4) * ends
    # The whole keel lies in it, up to the forefoot. A bow with nothing under it would hang in the air
    q1 = np.clip(d / s, 0.0, 3.62)
    seat = foot + s * (np.interp(q1, [0, 0.20, 3.05, 3.62], [0.22, 0.0, 0.03, 0.80]) - 0.06 + LEAN * q1) + 0.026 + 0.034 * noise(X * 3.6, 0 * U, 9)
    end = foot + s * (-0.03 + LEAN * 2.95) + 0.03
    seat = np.where(d > 2.95 * s, end - (d - 2.95 * s) * 0.36 - 0.05 * (noise(X * 5.0, 0 * U, 10) - 0.5), seat)
    crown = np.where(d > 0.25, np.maximum(low + 0.030 + bank, np.minimum(seat, end + 0.02)), low + 0.030 + bank)
    crown = np.where(d > 2.95 * s, np.minimum(crown, low + (crown - low) * np.clip((3.05 - in_steps) / 0.55, 0, 1) ** 0.8), crown)
    m = (U < crown) & ((U > low) | hull) & (d > -0.46) & (d < 2.93)
    f = np.clip((U - low) / np.maximum(crown - low, 0.02), 0, 1) + 0.34 * (fbm(X * 3.0 + 0.8 * U * P / 20, U * 5.0, 15, 3) - 0.5)
    # No bright edge on it and none at its foot, or it would look like water breaking on the hull
    # The side we see has no sun and runs into the shade of the hull without a gap: a light strip between the two would set it afloat
    sh.lay(m, "7d6456"); sh.lay(m & (f > 0.34), "937a68"); sh.lay(m & (f > 0.66), "ad937e"); sh.lay(m & (crown - U < 1.6 / P) & (d < 2.3), "c3a385")
    # Its left side looks towards the sun. And it is crust, not sand: cracked, and broken up in slabs where the hull has pressed it out. A smooth hump would be a wave under her
    left = m & (d < 0.06 + 0.10 * (f - 0.5))
    sh.lay(left & (f > 0.22), "bd9578"); sh.lay(left & (f > 0.58), "d6ac87")      # the colour of the ground it was pushed up from: paler than that it is foam
    crack = np.abs(noise(X * 4.2 + 1.3 * U, U * 9.0, 31) - 0.5) < 0.030
    sh.lay(m & crack & (f > 0.12), "60493d")
    r = np.random.default_rng(6)
    for at_, up, wide, thick in [(-0.36, 0.08, 6, 1), (0.20, 0.20, 8, 2), (0.66, 0.06, 7, 1), (1.04, 0.34, 7, 2), (1.44, 0.10, 9, 2), (1.92, 0.30, 7, 2), (2.30, 0.08, 7, 1), (2.70, 0.12, 6, 1)]:
        i = int(round((x0 + at_ + W / P / 2) * P))
        j = H - FOOT - int(round((low[0, i] + (crown[0, i] - low[0, i]) * up) * P))
        lean = int(r.choice([-1, 1]))
        for n in range(wide):                                               # a slab on edge: its top has light, its face has none
            y0 = j - thick + (n * lean) // 4
            t = np.zeros((H, W), bool); t[y0:y0 + 1, i + n:i + n + 1] = True; sh.lay(t & ~hull, "cfa684")
            t[:] = False; t[y0 + 1:y0 + 1 + thick, i + n:i + n + 1] = True; sh.lay(t & ~hull, "66493f")
    beside = hull.copy()
    for n in range(1, 4):
        beside[n:] |= hull[:-n]
    sh.lay(m & beside & (crown - U < 2.6 / P), "6b4d58")                    # where it touches the planks it is darkest


# ---------------------------------------------------------------- north by east: the Twin Beacons
def beacon(sh, x, h, glint, foot=-0.120):
    """Red and white, a gallery, a lamp room. Old, but upright: people still steer by them.
    Nobody has said yet whether they still burn, so all one sees up there is the evening sun in the glass."""
    t = np.clip((U - foot) / h, 0, 1)
    half = 0.122 - 0.048 * t
    m = (np.abs(X - x) < half) & (U > foot) & (U < foot + h)
    band = np.floor((U - foot) / (h / 5)).astype(int) % 2 == 0
    turn = (X - x) / half
    sh.lay(m & band, "a34a40"); sh.lay(m & ~band, "d9b295")
    sh.touch(m & (turn > 0.10), np.array([0.80, 0.76, 0.86])); sh.touch(m & (turn > 0.58), np.array([0.76, 0.76, 0.88]))
    lit = m & (turn < -0.60)
    sh.c[lit] = sh.c[lit] * 0.35 + hue("ffd29b") * 0.65
    worn = m & (noise(X * 17, U * 13, 5) > 0.80) & (turn > -0.6)
    sh.touch(worn, 0.84)
    u = round((foot + h) * P) / P
    sh.box(x - 0.150, x + 0.150, u, u + 2.1 / P, "46344a"); sh.box(x - 0.150, x - 0.02, u + 1.1 / P, u + 2.1 / P, "e2a77e")
    sh.box(x - 0.070, x + 0.070, u + 2.1 / P, u + 9.1 / P, "6a5566"); sh.box(x - 0.070, x - 0.070 + glint, u + 2.1 / P, u + 9.1 / P, "ffd9a2")
    for d in (-0.070, 0.070 - 1.05 / P):
        sh.box(x + d, x + d + 1.05 / P, u + 2.1 / P, u + 9.1 / P, "46344a")
    for k in range(3):
        sh.box(x - 0.106 + 0.032 * k, x + 0.106 - 0.032 * k, u + (9.1 + k) / P, u + (10.1 + k) / P, "8a4440" if k else "d98a66")
    hill = 0.075 * np.clip(1 - np.abs(X - x + 0.02) / 0.40, 0, 1) ** 0.7 + 0.028 * (noise(X * 14, 0 * U, 3) - 0.5)      # stones heaped round its foot, once against the waves
    m = (U < foot + hill) & (U > foot - 0.040) & (np.abs(X - x + 0.02) < 0.40)
    sh.lay(m, "77606c"); sh.lay(m & (foot + hill - U < 1.3 / P), "d8a785"); sh.lay(m & (noise(X * 21, U * 30, 6) > 0.62) & (foot + hill - U > 1.3 / P), "604c5e")


def beacons(sh):
    beacon(sh, LANDMARKS["beacons"][0], 1.06, 0.075)
    beacon(sh, LANDMARKS["beacons"][1], 0.86, 0.055)


# ---------------------------------------------------------------- north-east: White Salt Port
def port(sh):
    """Its people live in freighters that ran aground. From here only an outline, and two cranes over it."""
    A, B = "6a5a72", "806b7c"
    for x, w, h, house in ((8.95, 0.78, 0.085, 1), (9.85, 1.02, 0.115, -1), (10.95, 0.86, 0.095, 1)):
        m = (np.abs(X - x) < w / 2 - 0.10 * np.clip(1 - (U + 0.02) / h, 0, 1)) & (U > -0.03) & (U < h + 0.03 * np.abs(X - x) / w)
        sh.lay(m, A)
        c = x + 0.30 * w * house
        for q, t in ((0.12, 0.09), (0.085, 0.15)):
            sh.box(c - q, c + q, h, h + t, B)
        sh.box(c - 0.03, c + 0.02, h + 0.15, h + 0.22, A)
        sh.box(x - 0.18 * w * house, x - 0.18 * w * house + 1.05 / P, h, h + 0.19, A)
    for x, s in ((9.42, -1), (10.42, -1)):
        for q in (-0.085, 0.085):
            sh.line(x + q, -0.02, x + q * 0.45, 0.36, A)
        sh.box(x - 0.075, x + 0.075, 0.33, 0.42, A)
        sh.line(x, 0.40, x + 0.34 * s, 0.70, A, 1.2); sh.line(x + 0.34 * s, 0.70, x + 0.46 * s, 0.50, A); sh.line(x - 0.06 * s, 0.58, x + 0.30 * s, 0.67, A); sh.line(x - 0.06 * s, 0.58, x, 0.40, A)


def air_between(c, amount, sunward):
    """The further off, the more of the evening lies between it and us; most of all under the sun."""
    near = np.exp(-(np.hypot((X - SUN[0]) * 0.42, U - SUN[1]) / 1.5) ** 1.2)[..., None]
    haze = hue("e3a078") * (1 - near) + hue("ffd288") * 1.10 * near
    lies = np.maximum(U + 0.11 * (noise(X * 0.9, 0 * U, 81) - 0.5) + 0.05 * (noise(X * 3.1, 0 * U, 82) - 0.5), 0)      # in drifts, not in layers with straight edges
    f = np.clip(amount + sunward * near + 0.14 * np.exp(-lies / 0.10)[..., None], 0, 0.95)
    f = np.round(f * 24) / 24
    return c * (1 - f) + haze * f


def shore():
    """Far things first, each behind its own share of air. Returned in light."""
    out, cover = np.zeros((H, W, 3)), np.zeros((H, W))
    for paint, amount, sunward in ((hills, 0.50, 0.10), (port, 0.34, 0.0), (ridge, 0.03, 0.15), (bridge, 0.08, 0.06), (beacons, 0.12, 0.0), (tug, 0.07, 0.0)):
        sh = Sheet()
        paint(sh)
        c = air_between(sh.c, amount, sunward)
        out[sh.a], cover[sh.a] = c[sh.a], 1
    return out, cover


if __name__ == "__main__":
    opts = dict(a[2:].split("=") for a in sys.argv[1:] if a.startswith("--"))
    c, a = shore()
    if "look" in opts:                      # on the sky and the salt as they are in the game
        from PIL import Image
        HERE = os.path.dirname(os.path.abspath(__file__))
        art = lambda n: np.array(Image.open(os.path.join(HERE, "../../../godot/opening/art", n + ".png")).convert("RGBA")).astype(float)
        sky, cloud, salt = art("sky_dusk"), art("cloud_dusk"), art("salt_dusk")
        k = cloud[..., 3:] / 255
        sky = sky[..., :3] * (1 - k) + cloud[..., :3] * k
        mid = (salt.shape[1] - W) // 2
        full = np.concatenate([sky[:, (sky.shape[1] - W) // 2:][:, :W], salt[:150, mid:mid + W, :3]])
        y0 = sky.shape[0] - (H - FOOT)
        full[y0:y0 + H] = np.where(a[..., None] > 0, show(c), full[y0:y0 + H])
        Image.fromarray(full.clip(0, 255).astype(np.uint8)).save(opts["look"])
