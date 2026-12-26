"""Colours for what air.cpp and storm.cpp work out: the evening sky and its clouds, the salt in front of the wall, the salt storm.
No generated pictures. Usage: python3 paint_air.py [sky salt night moonlit quay shore dust bank roller strokes] [--out=FOLDER] [--still]
57 pixels = 1 metre of the picture. In the sky picture the last row lies on the horizon, in the salt picture the first."""
import os
import subprocess
import sys
import tempfile
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, distance_transform_edt, gaussian_filter, label, median_filter, percentile_filter, uniform_filter1d, zoom, binary_fill_holes

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../../scene-kit"))
from paint import B4, P, fbm, hexa

OUT = os.path.join(HERE, "../../../godot/opening/art")
TMP = os.environ.get("AIR_TMP") or os.path.join(tempfile.gettempdir(), "oldshore-air-%d" % os.getuid())
STILL = "--still" in sys.argv              # to try a look: the salt with fewer samples, in a few seconds
SUN = (-8.7, 0.95)                          # from the middle of the picture and over the horizon, in metres
lin = lambda c: (np.asarray(c, float) / 255.0) ** 2.2
hue = lambda s: lin(hexa(s))


def air(what, shape, *args):
    """Runs the renderer and hands back its numbers."""
    os.makedirs(TMP, exist_ok=True)
    exe, src = os.path.join(TMP, "air"), os.path.join(HERE, "air.cpp")
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
        subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-fopenmp", src, "-o", exe], check=True)
    f = os.path.join(TMP, what + ".f32")
    subprocess.run([exe, {"night": "sky", "salt_night": "salt"}.get(what, what), f] + [str(a) for a in args], check=True)
    return np.fromfile(f, np.float32).reshape(shape)


def along(t, stops):
    """A smooth run of colours, in light, not in numbers."""
    t = np.clip(t, 0, 1) * (len(stops) - 1)
    i = np.minimum(t.astype(int), len(stops) - 2)
    c = np.array([hue(s) for s in stops])
    return c[i] + (c[i + 1] - c[i]) * (t - i)[..., None]


def show(c):
    """Light to picture, with a soft shoulder so that the sun does not burn a hole."""
    c = np.maximum(c, 0)
    return np.clip(c * (1 + 0.10 * c) / (1 + 0.16 * c), 0, 1) ** (1 / 2.2) * 255


def step(rgb, n):
    """Fewer tones, with the grain the other surfaces have where two of them meet."""
    h, w = rgb.shape[:2]
    d = B4[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4][..., None]
    return np.clip(np.round((rgb / 255 * n) + d * 0.8) / n, 0, 1) * 255


def blocks(c, n, seam, speck=5, pit=0, stray=0.0, crumb=0):
    """Flat patches of tone, the way one lays them on by hand, with a seam of dots between them: 0 none, 1 dots all over. The colours stay as they are."""
    h, w = c.shape[:2]
    y = np.maximum(c @ np.array([0.2126, 0.7152, 0.0722]), 1e-5) ** (1 / 2.2)
    wide = median_filter(y, 15)
    ids, _ = label(np.abs(y - wide) > 0.035)
    y0 = np.where((np.bincount(ids.ravel()) < 110)[ids] & (ids > 0), wide, y)      # a small spot on its own in a quiet place looks like a mistake
    if pit:                                 # and so does a dark dot in the light, or a light one in the dark
        y1 = 1 - filled(1 - filled(y0, 1.0, pit, 40), 1.0, pit, 40)
        sound = (~binary_dilation(np.abs(y1 - y0) > 0.008, iterations=3)).astype(float)
        hues = c / y[..., None] ** 2.2      # and it takes the colour from round about as well
        near = np.stack([gaussian_filter(hues[..., i] * sound, 7.0) for i in range(3)], -1) / (gaussian_filter(sound, 7.0)[..., None] + 1e-4)
        hues = np.where((sound < 0.5)[..., None] & (gaussian_filter(sound, 7.0) > 0.02)[..., None], near, hues)
        c, y, y0 = hues * y1[..., None] ** 2.2, y1, y1
    v = median_filter(y0, speck) * n
    low = np.floor(v)
    half = 0.5
    if stray:                               # each border wanders on its own, or they would run side by side like the lines on a map
        gx, gy = np.arange(w) / 26.0, np.arange(h)[:, None] / 17.0
        half = 0.5 + stray * (np.choose(low.astype(int) % 6, [fbm(gx + 0 * gy + 31.0 * i, gy + 0 * gx + 7.0 * i, 90 + i, 3) for i in range(6)]) - 0.5)
    flat = (low + (np.clip((v - low - half) / max(seam, 1e-3) + 0.5, 0, 1) > B4[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4] + 0.5)) / n
    if crumb:                               # a patch of a few pixels takes the tone of what lies next to it
        small = np.zeros((h, w), bool)
        for tone in np.unique(flat):
            ids, _ = label(flat == tone)
            small |= (np.bincount(ids.ravel()) < crumb)[ids] & (ids > 0)
        j, i = distance_transform_edt(small, return_distances=False, return_indices=True)
        flat = flat[j, i]
    return c * (np.maximum(flat, 0.5 / n) / y)[..., None] ** 2.2


def parted(c, much):
    """A cloud before a low sun is dark, and the gaps are bright, with little in between. In even steps from one to the other every cloud would have rings round it, like the lines on a map."""
    h, w = c.shape[:2]
    y = np.maximum(c @ np.array([0.2126, 0.7152, 0.0722]), 1e-5) ** (1 / 2.2)
    lo, hi = (zoom(gaussian_filter(percentile_filter(y[::2, ::2], q, size=(31, 45)), 9), 2, order=1)[:h, :w] for q in (18, 82))
    t = (y - lo) / np.maximum(hi - lo, 0.06)
    e = np.clip((t - 0.40) / 0.22, 0, 1)
    to = np.where(t < 1, lo + (hi - lo) * e * e * (3 - 2 * e), y)
    return c * ((y * (1 - much) + to * much) / y)[..., None] ** 2.2


def rim(al):
    """Cloud or no cloud: seen through, the edge would look like film."""
    h, w = al.shape
    a = gaussian_filter(al, 1.1) > 0.50     # no dots along the edge either: they look like crumbs
    for turned in (False, True):            # crumbs beside it, pinholes in it
        ids, _ = label(a ^ turned)
        a = a ^ ((np.bincount(ids.ravel()) < 40)[ids] & (ids > 0))
    ids, many = label(a, np.ones((3, 3)))   # what is left of a puff that was hardly there
    foot = np.zeros(many + 1, int)
    np.maximum.at(foot, ids.ravel(), np.repeat(np.arange(h), w))
    return (a & ~((np.bincount(ids.ravel()) < 420) & (foot < h - 1.9 * P))[ids]).astype(float)


def dotted(v, n):
    """n steps, with a seam of dots where two of them meet."""
    h, w = v.shape
    return np.clip(np.floor(v * n + B4[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4] + 0.5) / n, 0, 1)


def grid(w, h):
    yy, xx = np.mgrid[0:h, 0:w]
    return (xx + 0.5) / P - w / P / 2, yy


def sky():
    """Gradient, veil and sun in one picture, the clouds in another so that they can drift."""
    W, H = 1536, 470
    x, yy = grid(W, H)
    u = (H - yy - 0.5) / P
    r = np.hypot((x - SUN[0]) * 0.42, u - SUN[1])
    t = np.clip(1 - u / 8.2, 0, 1)
    c = along(t ** 1.30 * 0.80 + np.exp(-r * 0.46) * 0.36, ["304c69", "3f5f7b", "61778c", "8f8b98", "bd968c", "de9f7b", "f3b06f", "fcc97f", "ffe1a2"])
    warm = np.exp(-r * 0.20)[..., None]
    # Ice, very high up: thin combed streaks that fan out from where the sun goes down
    q = 1.0 / (u + 1.5)
    a, b = (x + 3.0) * q * 1.9, q * 13.0
    comb = fbm(a * 1.1 + b * 0.55 + 2.2 * fbm(a * 0.45, b * 0.5, 5), b * 3.3 + a * 0.8 + 2.6 * fbm(a * 0.5 + 7, b * 0.6, 8), 61, 6)
    body = fbm(a * 0.42 + 3, b * 0.75 + 1, 67, 4)
    veil = np.clip((comb - 0.44) * 3.4, 0, 1) * np.clip((body - 0.44) * 5.0, 0, 1) * np.clip((u - 1.5) / 1.6, 0, 1)
    veil = veil[..., None] * 0.62
    c = c * (1 - veil) + veil * (hue("ffc98c") * warm + hue("c98f93") * (1 - warm)) * 1.05
    c = c + (hue("ffb765") * np.exp(-(r / 1.55) ** 1.15)[..., None] * 0.55) + hue("ffdf9c") * np.exp(-(r / 0.62) ** 1.6)[..., None] * 0.8
    d = np.hypot(x - SUN[0], u - SUN[1])
    disc = np.clip((0.55 - d) * P * 0.6, 0, 1)[..., None]
    c = c * (1 - disc) + disc * hue("fff8dc") * 1.35
    a = air("sky", (H, W, 4), 1, 0.71)
    ids, many = label(a[..., 3] > 0.12)     # a puff on its own up there looks like dust on the glass
    size, foot = np.bincount(ids.ravel()), np.zeros(many + 1, int)
    np.maximum.at(foot, ids.ravel(), np.repeat(np.arange(H), W))
    a[..., 3] *= ~((size < 900) & (foot < H - 1.9 * P))[ids]
    ids, many = label(a[..., 3] < 0.55)     # and a pinhole looks like a mistake
    full = np.where((np.bincount(ids.ravel()) < 500)[ids] & (ids > 0) & (u > 1.2), 1, a[..., 3])
    L, A, B, al = [a[..., i][..., None] for i in range(4)]
    n = np.maximum(al, 1e-3)
    weight = al[..., 0] ** 2 + 1e-7         # a thin edge is lit like the thicker cloud beside it
    k = np.clip((al - 0.2) / 0.6, 0, 1)
    L, A, B = [n * (t / n * k + (gaussian_filter((t / n)[..., 0] * weight, 4.0) / gaussian_filter(weight, 4.0))[..., None] * (1 - k)) for t in (L, A, B)]
    lit = hue("ffc67c") * warm + hue("d8977c") * (1 - warm)
    body = L / n * lit * 0.86 + A / n * hue("566489") * 0.50 + B / n * hue("b97b74") * 0.26
    # Thin cloud before the blue lets the blue through: cream would turn green there, so it is pink
    al = full[..., None]
    thin = 1 - np.clip((al - 0.25) / 0.6, 0, 1)
    body = body * (1 - 0.28 * thin * (1 - warm * 0.8)) + hue("d98f92") * 0.28 * thin * (1 - warm * 0.8)
    # Where a pinhole was, the tone of the cloud round it
    hole = binary_dilation((full > 0.99) & (a[..., 3] < 0.55), iterations=4)
    sound = ((a[..., 3] > 0.9) & ~hole).astype(float) + 1e-7
    round_it = np.stack([gaussian_filter(body[..., i] * sound, 6.0) for i in range(3)], -1) / gaussian_filter(sound, 6.0)[..., None]
    body = np.where(hole[..., None], round_it, body)
    body = parted(body, 0.45 + 0.45 * np.exp(-np.hypot((x - SUN[0]) * 0.5, u - SUN[1]) * 0.16))
    low = u < 2.3 + 0.9 * (fbm(x * 0.55, u * 0.4, 44, 3) - 0.5)      # low over the horizon the clouds are small themselves. The two meet along no line
    body = np.where(low[..., None], blocks(body, 7, 0, 9, pit=170, stray=1.2, crumb=90), blocks(body, 11, 0, pit=320, stray=1.7, crumb=60))      # few tones there, or round the sun one bright edge crowds the next
    haze = np.clip(1 - u / 2.0, 0, 1)[..., None] ** 1.4 * 0.72
    body = body * (1 - haze) + c * haze
    return c, body, np.clip(al[..., 0] * 1.04 - 0.02, 0, 1)


def salt():
    W, H = 2048, 240
    a = air("salt", (H, W, 6), 2 if STILL else 5)
    L, A, T, S, shade, line = [a[..., i][..., None] for i in range(6)]
    x, yy = grid(W, H)
    drop = (yy + 0.5) / P
    r = np.hypot((x - SUN[0]) * 0.17, drop * 0.42)
    warm = np.exp(-r * 1.15)[..., None]
    road = np.exp(-((x - SUN[0]) / (1.5 + 0.75 * drop)) ** 2)[..., None] * np.exp(-drop * 0.30)[..., None]
    alb = along(np.clip((T[..., 0] - 0.12) / 0.80, 0, 1), ["6a564c", "b7a496", "e0d3c5", "f6eee3", "fffdf7"])
    sun = (hue("ffddb3") * warm + hue("f0cbb2") * (1 - warm))
    near = np.clip((drop - 0.7) / 0.9, 0, 1)[..., None]
    c = alb * (A * (hue("b2a7a6") * (1 - 0.5 * warm) + hue("e6c0a8") * 0.5 * warm) * 0.98 + L / (1 + 0.42 * L) * sun * (0.88 + 0.22 * warm))      # dry salt is matt: no road of light under the sun
    c = c + near * (S * road * hue("fff0c4") * 0.7 + S * (1 - road) * hue("f0c9ae") * 0.40)
    c = blocks(c, 14, 0.22, 3)
    c = c * np.where(line > 0.34, 1 - (1 - hue("a28773")) * np.clip((drop - 0.30) / 0.40, 0, 1)[..., None], 1.0)      # last, or the smoothing would take the thin ones away again
    haze = np.exp(-drop * 3.4)[..., None] * 0.66
    c = c * (1 - haze) + (hue("dab7a4") * (1 - warm) + hue("f1cba2") * warm) * 0.92 * haze      # the dust in the air, not the sky: what takes the colour of the sky is water
    c = c * (1 - (1 - hue("ede4dc")) * np.clip(1 - drop / 1.1, 0, 1)[..., None])      # and darker than the sky over it: the ground has the sun behind it
    return c, 1 - np.clip(shade[..., 0] * np.clip(drop / 0.12, 0, 1), 0, 1)


MOON = (-6.75, 6.35)                       # in the title one looks south at the town, and it stands on the left


def disc(big=8):
    """The moon, as large as a coin at arm's length: grey seas, a few bright craters, a rim that turns away."""
    n = round(2 * 0.60 * P)
    yy, xx = (np.mgrid[0:n * big, 0:n * big] + 0.5) / (n * big) * 2 - 1
    r = np.hypot(xx, yy)
    t = 0.86 - 0.16 * r ** 4 + 0.10 * (fbm(xx * 3 + 5, yy * 3 + 5, 41, 4) - 0.5)
    wob = 0.34 * (fbm(xx * 2.6 + 9, yy * 2.6 + 9, 43, 4) - 0.5)
    sea = 0 * r
    for x, y, a, b, k in ((-0.40, -0.26, 0.38, 0.30, 0.30), (0.00, -0.38, 0.26, 0.19, 0.26), (0.27, -0.18, 0.26, 0.21, 0.31), (0.50, 0.02, 0.19, 0.24, 0.24), (-0.54, 0.10, 0.27, 0.34, 0.25), (-0.24, 0.40, 0.22, 0.13, 0.17), (0.70, -0.32, 0.09, 0.13, 0.26)):
        sea = np.maximum(sea, k * np.clip((1.0 - np.hypot((xx - x) / a, (yy - y) / b) + wob * 2.4) * 3.0, 0, 1))      # they run into one another
    t -= sea
    for x, y, a in ((0.02, 0.66, 0.075), (-0.18, -0.02, 0.055), (-0.46, -0.52, 0.045), (0.44, 0.42, 0.05)):
        t += 0.20 * np.clip((a - np.hypot(xx - x, yy - y)) * 30, 0, 1)
    small = lambda v: v.reshape(n, big, n, big).mean((1, 3))
    return np.clip(np.round(small(t) * 7) / 7, 0, 1), small((r < 1).astype(float)) > 0.5


def night():
    """The sky over the town once the dust has settled: the moon and what is left of the clouds. The stars are in title.gdshader, they twinkle."""
    W, H = 1536, 590
    x, yy = grid(W, H)
    u = (H - yy - 0.5) / P
    r = np.hypot(x - MOON[0], u - MOON[1])
    t = np.clip(1 - u / 10.3, 0, 1)
    c = along(t ** 1.25, ["0a1128", "0d1732", "121f40", "182a4f", "20375f", "2d4870", "40597d", "586a83", "6f7686"])
    c = c + hue("6f6a78") * (np.exp(-np.hypot((x - 13.5) * 0.16, u * 0.75)) * 0.40)[..., None]      # the last of the evening, out in the west
    c = c + hue("7d98cf") * (np.exp(-r * 0.62) * 0.26 + np.exp(-(r / 1.05) ** 2) * 0.20)[..., None]
    tone, on = disc()
    n = len(tone)
    j, i = H - round(MOON[1] * P) - n // 2, W // 2 + round(MOON[0] * P) - n // 2
    face = along(tone, ["7f8ca8", "9aa6ba", "b9c2cd", "d8dbd8", "f0ecdb", "fffaea"])
    c[j:j + n, i:i + n] = np.where(on[..., None], face * 0.78, c[j:j + n, i:i + n])
    a = air("night", (H, W, 4), 1, 0.05, "moon")
    a[..., 3] = np.where(u < 0.02, 0, a[..., 3])
    ids, _ = label(a[..., 3] > 0.40)
    foot = np.zeros(ids.max() + 1, int)
    np.maximum.at(foot, ids.ravel(), np.repeat(np.arange(H), W))
    a[..., 3] *= ~((np.bincount(ids.ravel()) < 5200) & (foot < H - 2.2 * P) | (np.bincount(ids.ravel()) < 500))[ids]      # a puff on its own looks like a ball of wool
    L, A, B, al = [a[..., i][..., None] for i in range(4)]
    k = np.clip((al - 0.2) / 0.6, 0, 1)
    weight = al[..., 0] ** 2 + 1e-7
    L, A, B = [v / np.maximum(al, 1e-3) * k + (gaussian_filter((v / np.maximum(al, 1e-3))[..., 0] * weight, 4.0) / gaussian_filter(weight, 4.0))[..., None] * (1 - k) for v in (L, A, B)]
    near = np.exp(-r * 0.24)[..., None]
    body = L / (1 + 0.95 * L) * (hue("e4ebf8") * near + hue("7f93bd") * (1 - near)) * 1.05 + A * hue("33466f") * 0.72 + B * hue("2a3350") * 0.30
    high = H - int(1.9 * P)
    body = np.concatenate([blocks(body, 12, 0, pit=320, stray=1.7)[:high], blocks(body, 12, 0, stray=1.0)[high:]])
    # Low down there is only haze. A bank of cloud along the roofs, pale on top and level below, would be a sea with waves, and south of the town there is none
    low = np.clip((3.0 - u) / 1.7, 0, 1)[..., None]
    haze = low * low * (3 - 2 * low) * 0.94
    return c, body * (1 - haze) + c * haze, np.clip(al[..., 0] * 1.04 - 0.02, 0, 1)


def moonlit():
    """The salt before the town under the moon. Alpha as in salt(): where its light does not get to."""
    W, H = 1536, 224
    a = air("salt_night", (240, 2048, 6), 2 if STILL else 5, 0, "moon")[:H, (2048 - W) // 2:(2048 + W) // 2]
    L, A, T, S, _, line = [a[..., i][..., None] for i in range(6)]
    x, yy = grid(W, H)
    drop = (yy + 0.5) / P
    road = np.exp(-((x - MOON[0]) / (2.6 + 1.5 * drop)) ** 2)[..., None]
    alb = along(np.clip((T[..., 0] - 0.12) / 0.80, 0, 1), ["6d6c80", "9a99a8", "c3c1c6", "e2dfdc", "f6f3ea"])
    c = alb * (A * hue("555a80") * 0.50 + L / (1 + 0.30 * L) * hue("cbc6c8") * (0.42 + 0.42 * road)) + S * hue("efebe6") * (0.10 + 0.25 * road)      # only the shade is blue: cracked white in blue light is ice
    y = np.maximum(c @ np.array([0.2126, 0.7152, 0.0722]), 1e-5)[..., None]
    c = c * np.clip(y / gaussian_filter(y[..., 0], (9, 26))[..., None], 0.2, 3.0) ** 0.75      # the moon is small and draws everything sharply
    return blocks(c, 17, 0.22, 3) * np.where(line > 0.34, 1 - (1 - hue("b6b2ba")) * np.clip(0.25 + drop / 0.45, 0, 1)[..., None], 1.0)


def drawn(w, h, dx, dz, strokes, big=6):
    """Lines and blots by hand on a sheet of w by h pixels, in metres from its corner. Returns how much of each pixel they cover."""
    from PIL import ImageDraw
    im = Image.new("L", (w * big, h * big), 0)
    d = ImageDraw.Draw(im)
    for kind, pts, size, ink in strokes:
        q = [((x + dx) * P * big, (z - dz) * P * 0.6157 * big) for x, z in pts]
        if kind == "line":
            d.line(q, fill=ink, width=max(1, round(size * P * big)), joint="curve")
        else:
            d.polygon(q, fill=ink)
    return np.array(im, float).reshape(h, big, w, big).mean((1, 3)) / 255


def walk(path, first, fade, gap=0.60):
    """Prints of boots that have been in the salt, one foot and the other, fainter the further they went."""
    p = np.array(path, float)
    seg = np.hypot(*np.diff(p, axis=0).T)
    run, out, s, k = np.r_[0, np.cumsum(seg)], [], 0.1, 0
    while s < run[-1]:
        i = min(np.searchsorted(run, s, "right") - 1, len(seg) - 1)
        t = (p[i + 1] - p[i]) / seg[i]
        c = p[i] + t * (s - run[i]) + np.array([-t[1], t[0]]) * (0.12 if k % 2 else -0.12)
        ink = int(255 * first * max(0.0, 1 - s / fade))
        for a, b, w in ((-0.02, 0.17, 0.060), (-0.15, -0.06, 0.048)):       # sole and heel
            n = np.array([-t[1], t[0]]) * w
            q = [c + t * a - n * 0.8, c + t * a + n * 0.8, c + t * (a + b) / 2 + n, c + t * b + n * 0.7, c + t * b - n * 0.7, c + t * (a + b) / 2 - n]
            out.append(("fill", q, 0, ink))
        s += gap
        k += 1
    return out


def quay():
    """The paving on the sea wall from above: its colour, and which way each spot leans."""
    W, H = 1596, 245
    a = air("quay", (H, W, 9), 4)
    nx, nz, ao, T, ID, cement, rust, rail, white = [a[..., i] for i in range(9)]
    pick = lambda k: np.modf(np.abs(ID) * 7.13 + k)[0][..., None]
    c = along(np.clip((T - 0.02) / 0.96, 0, 1), ["2e2c36", "52525e", "787981", "9d9ca0", "c7c3bd"])
    tint = np.where(pick(0) < 0.42, 1, np.where(pick(0) < 0.62, 2, 0))
    c = c * np.where(tint == 1, lin((248, 244, 240)), np.where(tint == 2, lin((252, 238, 222)), lin((233, 240, 250))))
    m = cement[..., None]
    c = c * (1 - m) + along(np.clip(T, 0, 1), ["4a4448", "857c7a", "b3a89f", "d3c8ba"]) * m
    r = np.clip(rust, 0, 1)[..., None] * (1 - rail[..., None])
    c = c * (1 - 0.62 * r) + c * lin((236, 150, 104)) * 1.5 * 0.62 * r
    m = np.clip(rail, 0, 1)[..., None]
    c = c * (1 - m) + along(np.clip(T, 0, 1), ["3c262c", "6d3f38", "a0614a", "d29a72"]) * m
    line = lambda *p, w=0.034, ink=200: ("line", p, w, ink)
    ox, oz = -0.15, 0.02                    # what Toby has scratched on the stones with a lump of salt: the sea, as he has been told
    luck = np.random.default_rng(12)

    def line(*pts, ink=210, w=0.042):
        """One stroke of a boy of seven: it wavers, starts a little too early, stops a little too late, and he goes over it twice."""
        p, out = np.array(pts, float), []
        ends = p[-1] - p[-2]
        p[-1] += ends / (np.hypot(*ends) + 1e-6) * luck.uniform(0.0, 0.05)
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        for k in range(2):
            t = np.linspace(0, far[-1], max(3, int(far[-1] / 0.06)))
            wob = gaussian_filter(luck.normal(0, 1, (len(t), 2)), (1.6, 0)) * (0.022 if k else 0.034)
            bent = np.stack([np.interp(t, far, p[:, a]) for a in (0, 1)], 1) + wob
            out.append(("line", [(x + ox, z * 1.15 + oz) for x, z in bent], w * (1.0 if k else 0.9), int(min(255, ink * (0.85 if k else 1.2)))))
        return out
    ring = lambda x, z, a, b, t0, t1: [(x + a * np.cos(t), z + b * np.sin(t)) for t in np.linspace(t0, t1, 14)]
    boat = line((0.06, -0.12), (0.34, 0.12)) + line((0.30, 0.13), (1.08, 0.11)) + line((1.05, 0.13), (1.40, -0.16)) + line((0.04, -0.09), (1.38, -0.14)) + line((0.70, -0.10), (0.73, -0.90))
    boat += line((0.74, -0.84), (1.24, -0.25), ink=225) + line((1.22, -0.23), (0.74, -0.21), ink=215) + line((0.68, -0.74), (0.28, -0.27), ink=215) + line((0.30, -0.25), (0.68, -0.24), ink=205) + line((0.73, -0.90), (0.50, -0.84), (0.72, -0.78), ink=215)
    boat += line(*ring(0.22, -0.30, 0.050, 0.050, 0, 6.3), w=0.026) + line((0.21, -0.24), (0.20, -0.12), w=0.026) + line((0.10, -0.22), (0.32, -0.18), w=0.026)      # with him in it
    sea = sum([line(*[(x, 0.25 + 0.05 * np.sin(x * 11 + k) + 0.13 * k) for x in np.arange(-0.45 + 0.2 * k, 2.35 - 0.3 * k, 0.06)], ink=190 - 35 * k) for k in range(2)], [])
    fish = line(*ring(2.02, -0.12, 0.27, 0.10, 0.35, 6.0)) + line((2.26, -0.08), (2.46, -0.21), (2.43, 0.03), (2.27, -0.15), ink=205) + line((1.86, -0.15), (1.90, -0.14), w=0.05, ink=230)
    sun = line(*ring(-0.22, -0.62, 0.17, 0.155, 0.1, 6.5)) + sum([line((-0.22 + 0.23 * np.cos(t), -0.62 + 0.21 * np.sin(t)), (-0.22 + 0.35 * np.cos(t), -0.62 + 0.32 * np.sin(t)), ink=195) for t in np.arange(0.2, 6.2, 0.78)], [])
    sun += line(*ring(-0.22, -0.62, 0.085, 0.075, 0.5, 2.7), w=0.024) + [("line", [(-0.22 + ox + e, (-0.68) * 1.15 + oz), (-0.20 + ox + e, (-0.68) * 1.15 + oz)], 0.03, 220) for e in (-0.06, 0.05)]
    chalk = drawn(W, H, 14.0, -2.45, boat + sea + fish + sun)
    yy, xx = np.mgrid[0:H, 0:W]
    chalk = chalk * (0.62 + 0.75 * fbm(xx * 0.22, yy * 0.30, 77, 3)) * np.clip(T * 2.6 - 0.1, 0, 1)
    steps = walk([(6.0, -2.3), (6.2, -1.35), (7.3, -0.72), (8.3, -0.62)], 0.75, 5.5) + walk([(5.7, -2.3), (5.3, -1.1), (3.7, 0.55), (0.4, 1.55), (-3.4, 2.75), (-7.0, 3.1)], 0.72, 13) + walk([(6.35, -2.3), (6.5, -0.4), (5.6, 1.4), (5.0, 3.2), (4.8, 4.5)], 0.66, 9.5)
    wheel = [("line", [(8.1 - i * 0.5, 0.05 + 0.115 * i - 0.0006 * i * i + 0.10 * np.sin(i * 0.4)) for i in range(33)], 0.07, 120)]
    trod = drawn(W, H, 14.0, -2.45, steps + wheel) * (0.40 + 0.85 * fbm(xx * 0.35, yy * 0.5, 78, 3)) * np.clip(T * 2.2 - 0.1, 0, 1)
    # The dog went over the new cement before it was dry
    paw = ["-----##---", "-----##-##", "-###----##", "#####-----", "#####-----", "-###----##", "-----##-##", "-----##---"]
    for i in range(6):
        px, row = round((-3.40 + 0.34 * i + 14.0) * P), round(((1.00, 0.76)[i % 2] + 0.02 * i + 2.45) * P * 0.6157)
        for j, bits in enumerate(paw):
            for k, bit in enumerate(bits):
                if bit == "#":
                    c[row + j, px + k] *= 0.30
                elif j and paw[j - 1][k] == "#":
                    c[row + j, px + k] *= 1.18        # the lower lip catches the light
    s = np.clip(np.maximum(np.maximum(white * 0.86, trod * 0.80), chalk * 0.95), 0, 1)[..., None]
    grain = fbm(xx * 0.9, yy * 1.2, 79, 2)[..., None]
    c = c * (1 - s) + along(np.clip(0.25 + 0.75 * grain[..., 0], 0, 1), ["b9a9a4", "dccfc2", "f6ecdd"]) * s
    face = np.stack([nx * 0.9 + 0.5, nz * 0.9 + 0.5, ao], -1)
    return c, face


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def filled(v, al, least, steps=24):
    """Dust has no holes. A shadow in it lies beside a head and runs on into other shadows; a dark patch closed in by light would look like a pit in a stone."""
    v = np.where(np.asarray(al) > 0.3, v, 1.0)
    for lv in np.linspace(0.08, 0.92, steps):
        low = v < lv
        parts, n = label(low)
        small = np.bincount(parts.ravel(), minlength=n + 1) < least
        small[0] = False
        v = np.where(small[parts], lv - 0.15 * (lv - v), v)      # not quite level, or the whole patch would change its tone at one stroke
    return v


# which wall, how many rows, over how many dots the light is evened out, how much the folds stand out, how much light on the crest, and which of all the shapes chance has given
STORM = {"dust": (0, 832, 30, 1.90, 0.02, 7), "bank": (1, 640, 46, 1.85, 0.02, 1), "roller": (2, 640, 62, 1.75, 0.02, 5)}


def storm(name):
    """One of the three walls of dust. L: how bright, A: how thick. storm.cpp gives the folds; the large light and shade are set by hand, as nobody could read
    the picture if every hollow were as dark as it is: light on the crest and at the tip, dark at the foot. The steps between the tones are made in air.gdshaderinc."""
    kind, rows, wide, much, rim_, chance = STORM[name]
    os.makedirs(TMP, exist_ok=True)
    exe, src = os.path.join(TMP, "storm"), os.path.join(HERE, "storm.cpp")
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
        subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-fopenmp", src, "-o", exe + str(os.getpid())], check=True)
        os.replace(exe + str(os.getpid()), exe)                                               # several may be painting at once
    f = os.path.join(TMP, name + ".f32")
    subprocess.run([exe, f, "1792", str(rows), "1", str(kind), str(chance)], check=True)
    a = np.fromfile(f, np.float32).reshape(rows, 1792, 4)
    v, al = 0.74 * a[..., 0] + 0.28 * a[..., 1], a[..., 3]
    y, x = np.mgrid[0:rows, 0:1792]
    x, y = (x + 0.5) / P - 2.3, (rows - y - 0.5) / P
    mean = gaussian_filter(v * al, wide) / (gaussian_filter(al, wide) + 1e-3)
    form = 0.40 + 0.16 * ramp(0.3, 6, y) + 0.06 * (1 - ramp(0, 9, x))
    in_ = distance_transform_edt(al > 0.5)
    gy, gx = np.gradient(gaussian_filter(in_, 5))
    form = form + (0.02 if name == "dust" else 0.12) * np.exp(-((in_ - 45) / 95) ** 2) - (0.02 if name == "dust" else 0.05)                                            # each wall is light along its crest and darker below, so that one stands off from the next; not the farthest: with a light crest against the sky it is a wave
    form = form + rim_ * np.clip(1 - in_ / 70, 0, 1) ** 1.5 * ramp(0.2, 2.0, y) * (0.12 + 1.1 * np.clip(0.88 * gx + 0.47 * gy, 0, 1))      # the crest stands in the sun, but only where it looks that way: the same light all along would be an outline
    v = form + (mean - 0.75) * 0.45 + (v - mean) * much
    v = median_filter(np.where(v < 0.30, 0.30 - (0.30 - v) * 0.55, v), 5)                       # no black in it
    core = np.pad(al > 0.5, 60, mode="edge")                                                  # heads are round: a point on the crest looks like a mountain, a thin pillar like somebody standing there
    core = distance_transform_edt(~(distance_transform_edt(core) > 34)) < 50
    al = al * gaussian_filter(core[60:-60, 60:-60].astype(np.float32), 1.5)
    al = np.clip((al - 0.10) / 0.80, 0, 1)                                                    # an edge, not a veil of single strokes
    deep = distance_transform_edt(np.pad(binary_fill_holes(al > 0.5), 60, mode="edge"))[60:-60, 60:-60] > 30
    al = np.maximum(al, gaussian_filter(deep.astype(np.float32), 4))                          # torn at its edge only, no holes in the midst of it
    n = gaussian_filter(al, 3) + 1e-3                                                         # a thin edge takes its tone from the thicker dust beside it, or it would sparkle
    v = np.where(al > 0.6, v, gaussian_filter(v * al, 3) / n)
    return np.stack([np.round(np.clip(v, 0, 1) * 255), np.round(np.clip(al, 0, 1) * 255)], -1).astype(np.uint8)


def strokes(n=256):
    """Every number from 0 to 255 equally often, in short strokes along the wind. It repeats without a seam."""
    r = np.random.default_rng(5).random((n, n)).astype(np.float32)
    a = 0.65 * uniform_filter1d(r, 6, axis=1, mode="wrap") + 0.35 * uniform_filter1d(np.roll(r, 1, 0), 10, axis=1, mode="wrap")
    a = np.stack([np.roll(row, -int(round(i * 1.0))) for i, row in enumerate(a)])              # they fall a little to the left
    o = np.empty(n * n)
    o[np.argsort(a.ravel())] = np.arange(n * n) // n
    return o.reshape(n, n).astype(np.uint8)


def store(name, img, cover=None, levels=0):
    """img in light. levels: how many steps each colour may have"""
    rgb = show(img)
    if levels:
        rgb = step(rgb, levels)
    a = rgb.astype(np.uint8)
    if cover is not None:
        a = np.dstack([a * (cover[..., None] > 0), np.round(cover * 255).astype(np.uint8)])
    path = os.path.join(OUT, name + ".png")
    Image.fromarray(a).save(path, optimize=True)
    print(name, a.shape[1], a.shape[0], os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    from paint_shore import shore
    args = [a for a in sys.argv[1:] if not a.startswith("--")] or ["sky", "salt", "night", "moonlit", "quay", "shore", "dust", "bank", "roller", "strokes"]
    for a in sys.argv[1:]:
        if a.startswith("--out="):
            OUT = a[6:]
    os.makedirs(OUT, exist_ok=True)
    if "sky" in args:
        c, clouds, al = sky()
        store("sky_dusk", c, levels=40)
        store("cloud_dusk", clouds, rim(al))
    if "salt" in args:
        c, sun = salt()
        store("salt_dusk", c, 0.02 + 0.98 * np.round(sun * 24) / 24, levels=56)
    if "night" in args:
        c, clouds, al = night()
        store("sky_night", c, levels=48)
        store("cloud_night", clouds, rim(al))
    if "moonlit" in args:
        store("salt_night", moonlit(), levels=56)
    if "quay" in args:
        c, face = quay()
        Image.fromarray(step(np.clip(c, 0, 1) ** (1 / 2.2) * 255, 56).astype(np.uint8)).save(os.path.join(OUT, "quay.png"), optimize=True)
        Image.fromarray((np.round(np.clip(face, 0, 1) * 63) / 63 * 255).astype(np.uint8)).save(os.path.join(OUT, "quay_face.png"), optimize=True)
        print("quay", [os.path.getsize(os.path.join(OUT, f)) // 1024 for f in ("quay.png", "quay_face.png")], "KB")
    if "shore" in args:
        c, a = shore()
        store("far_shore", c, np.round(a * 16) / 16, levels=56)
    for name in STORM:
        if name in args:
            path = os.path.join(OUT, name + ".png")
            Image.fromarray(storm(name), "LA").save(path, optimize=True)
            print(name, os.path.getsize(path) // 1024, "KB")
    if "strokes" in args:
        Image.fromarray(strokes()).save(os.path.join(OUT, "strokes.png"), optimize=True)
