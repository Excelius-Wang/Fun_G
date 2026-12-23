"""What Cal carries, painted large from shapes and noise. pixels.py makes the small pictures of the pack out of them.
A thing that fills one pocket is 128 wide, one that fills two is 256. Every item needs an icon_<its id> here."""
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw


def grain(h, w, size, seed):
    "Soft noise from 0 to 1 with features about `size` wide."
    r = np.random.default_rng(seed)
    n = r.random((int(h / size) + 4, int(w / size) + 4))
    n = nd.zoom(n, size, order=3)[: h + 2, : w + 2][:h, :w]
    lo, hi = np.percentile(n, 1), np.percentile(n, 99)
    return np.clip((n - lo) / (hi - lo), 0, 1)


def clouds(h, w, size, seed, octaves=4):
    out, amp = np.zeros((h, w)), 1.0
    total = 0
    for k in range(octaves):
        out += grain(h, w, max(size / 2 ** k, 1.01), seed + k) * amp
        total += amp
        amp *= 0.55
    return out / total


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def depth(shape):
    "Distance to the outside for a mask drawn at four times the size."
    return nd.distance_transform_edt(np.asarray(shape) > 127)[2::4, 2::4] / 4.0


def draw(h, w, paint):
    im = Image.new("L", (w * 4, h * 4), 0)
    paint(ImageDraw.Draw(im), 4)
    return im


def lit(d, width):
    "Light from the upper left on a rounded edge `width` wide."
    hgt = np.sqrt(np.clip(1 - (1 - np.clip(d / width, 0, 1)) ** 2, 0, 1)) * width
    gy, gx = np.gradient(nd.gaussian_filter(hgt, 0.8))
    return np.clip((gx + gy * 1.3) * 0.75, -1, 1)


def rgba(col, a):
    return Image.fromarray((np.clip(np.dstack([col, a]), 0, 1) * 255 + 0.5).astype("uint8"), "RGBA")


def solid(w, h, paint, col, bevel=6.0, rough=0.25, seed=1, edge=0.45):
    "One lit piece of a thing, with a darker outline so it reads small."
    d = depth(draw(h, w, paint))
    m = clouds(h, w, 26, seed)
    c = np.ones((h, w, 3)) * np.array(col) * (1 - rough / 2 + rough * m)[..., None]
    c = c * (1 + 1.0 * lit(d, bevel) * (d < bevel * 1.6))[..., None]
    c = c * (1 - edge * smooth(3.4, 0.8, d))[..., None]
    return rgba(c, np.clip(d * 1.2, 0, 1))


def stack(w, h, *layers):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for l in layers:
        im.alpha_composite(l)
    return im


def rect(x0, y0, x1, y1, r=0):
    return lambda d, k: d.rounded_rectangle((x0 * k, y0 * k, x1 * k, y1 * k), r * k, fill=255)


def oval(x0, y0, x1, y1, hole=None):
    def p(d, k):
        d.ellipse((x0 * k, y0 * k, x1 * k, y1 * k), fill=255)
        if hole:
            d.ellipse(tuple(v * k for v in hole), fill=0)
    return p


def poly(*pts):
    return lambda d, k: d.polygon([(x * k, y * k) for x, y in pts], fill=255)


STEEL, BRASS, PAPER = (0.52, 0.53, 0.54), (0.78, 0.55, 0.26), (0.90, 0.82, 0.66)


def icon_pump_motor():
    w, h = 256, 128
    fins = [solid(w, h, rect(78 + i * 17, 24, 87 + i * 17, 98, 3), (0.20, 0.42, 0.37), 4, seed=i) for i in range(7)]
    return stack(w, h, solid(w, h, rect(200, 54, 238, 68, 3), STEEL, 6), solid(w, h, rect(60, 100, 88, 112, 3), (0.16, 0.30, 0.28)),
                 solid(w, h, rect(168, 100, 196, 112, 3), (0.16, 0.30, 0.28)), solid(w, h, rect(48, 28, 208, 96, 20), (0.24, 0.50, 0.43), 26),
                 *fins, solid(w, h, rect(30, 32, 62, 92, 16), (0.19, 0.38, 0.34), 14), solid(w, h, rect(104, 8, 154, 34, 5), (0.74, 0.44, 0.20), 6),
                 solid(w, h, rect(112, 58, 152, 80, 2), PAPER, 2))


def icon_relay_pack():
    w, h = 256, 128
    coils = [solid(w, h, rect(60 + i * 46, 34, 90 + i * 46, 84, 6), (0.72, 0.36, 0.17), 12, seed=i) for i in range(3)]
    caps = [solid(w, h, rect(66 + i * 46, 22, 84 + i * 46, 38, 4), BRASS, 5) for i in range(3)]
    return stack(w, h, solid(w, h, rect(24, 26, 232, 110, 9), (0.32, 0.31, 0.36), 9), solid(w, h, rect(46, 40, 210, 96, 5), (0.14, 0.13, 0.17), 3),
                 *coils, *caps, solid(w, h, rect(212, 48, 226, 90, 3), (0.80, 0.62, 0.22), 3))


def icon_spare_belt():
    w = h = 128
    return stack(w, h, solid(w, h, oval(12, 22, 116, 106, (27, 37, 101, 91)), (0.23, 0.20, 0.22), 7), solid(w, h, oval(30, 40, 68, 78, (43, 53, 55, 65)), STEEL, 6),
                 solid(w, h, poly((70, 88), (100, 78), (108, 92), (78, 104)), (0.86, 0.66, 0.30), 3))


def icon_salvage_core():
    w = h = 128
    return stack(w, h, solid(w, h, poly((40, 12), (88, 12), (114, 42), (114, 86), (88, 116), (40, 116), (14, 86), (14, 42)), (0.34, 0.33, 0.38), 10),
                 solid(w, h, oval(30, 30, 98, 98), (0.12, 0.18, 0.21), 5), solid(w, h, oval(42, 42, 86, 86), (0.36, 0.78, 0.74), 18, rough=0.1),
                 solid(w, h, oval(54, 50, 68, 62), (0.88, 1.0, 0.95), 3, edge=0), solid(w, h, rect(56, 8, 72, 28, 3), BRASS, 4), solid(w, h, rect(56, 100, 72, 120, 3), BRASS, 4))


def icon_med_kit():
    w = h = 128
    return stack(w, h, solid(w, h, oval(44, 16, 84, 52, (52, 24, 76, 60)), (0.30, 0.22, 0.20), 4), solid(w, h, rect(14, 36, 114, 110, 10), (0.72, 0.60, 0.42), 9),
                 solid(w, h, rect(14, 62, 114, 72), (0.52, 0.40, 0.28), 2), solid(w, h, rect(40, 74, 88, 102, 13), (0.92, 0.88, 0.80), 13, rough=0.1),
                 solid(w, h, rect(56, 76, 60, 100), (0.70, 0.63, 0.55), 1), solid(w, h, rect(68, 76, 72, 100), (0.70, 0.63, 0.55), 1))


def icon_beacon_lens():
    w = h = 128
    rings = [solid(w, h, oval(24 + i * 10, 24 + i * 10, 104 - i * 10, 104 - i * 10), (0.58 + i * 0.10, 0.72 + i * 0.07, 0.62 + i * 0.05), 7, rough=0.08, edge=0.35) for i in range(4)]
    return stack(w, h, solid(w, h, oval(10, 10, 118, 118), BRASS, 8), solid(w, h, oval(19, 19, 109, 109), (0.24, 0.17, 0.14), 3), *rings,
                 solid(w, h, poly((40, 44), (56, 32), (60, 38), (44, 52)), (1.0, 1.0, 0.95), 2, edge=0))


def icon_motor_rubbing():
    w = h = 128
    marks = [solid(w, h, rect(38, 48 + i * 13, 38 + n, 54 + i * 13), (0.72, 0.66, 0.56), 1, edge=0) for i, n in enumerate((44, 52, 30))]
    return stack(w, h, solid(w, h, poly((20, 18), (94, 12), (110, 30), (108, 114), (24, 116)), PAPER, 3), solid(w, h, rect(32, 38, 98, 92, 7), (0.32, 0.29, 0.32), 2, rough=0.9), *marks)


def icon_sea_postcard():
    w = h = 128
    return stack(w, h, solid(w, h, rect(10, 26, 118, 104, 2), PAPER, 2), solid(w, h, rect(18, 34, 110, 96), (0.88, 0.66, 0.44), 1, edge=0),
                 solid(w, h, rect(18, 64, 110, 96), (0.20, 0.46, 0.55), 1, rough=0.6, edge=0), solid(w, h, oval(54, 48, 76, 70), (0.99, 0.88, 0.62), 2, edge=0),
                 solid(w, h, rect(18, 66, 110, 70), (0.55, 0.75, 0.72), 1, edge=0))


def icon_beacon_log():
    w = h = 128
    return stack(w, h, solid(w, h, rect(24, 16, 108, 114, 5), PAPER, 3), solid(w, h, rect(18, 12, 102, 110, 6), (0.44, 0.22, 0.16), 6), solid(w, h, rect(18, 12, 32, 110, 4), (0.30, 0.15, 0.12), 4),
                 solid(w, h, poly((58, 34), (70, 34), (76, 82), (52, 82)), (0.88, 0.76, 0.55), 2), solid(w, h, rect(54, 48, 74, 58), (0.70, 0.26, 0.17), 1, edge=0), solid(w, h, oval(57, 24, 71, 38), (1.0, 0.84, 0.44), 3))
