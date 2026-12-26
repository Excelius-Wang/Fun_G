"""The name of the game, laid stone by stone like the sea wall. In the first sign the box is a window with a lamp in it, in the Latin name the first O is.
Usage: python3 logo.py    writes godot/opening/art/logo_zh_CN.png and logo_en.png, one pixel here is two in the window's 704 x 396 grid... see words.gd"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../../godot/opening/art")
rng = np.random.default_rng(7)
hexa = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
STONE = ["d9dbe4", "c9cddb", "e6e4e6", "bcc2d3", "d2d2dc"]


class Sheet:
    def __init__(self, w, h):
        self.m = np.zeros((h, w), int)         # which stone, 0 for none
        self.lit = np.zeros((h, w), bool)
        self.n = 0

    def poly(self, pts):
        """One stone. Corners in pixels."""
        self.n += 1
        yy, xx = np.mgrid[0:self.m.shape[0], 0:self.m.shape[1]] + 0.5
        inside = np.zeros(self.m.shape, bool)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            if y0 != y1:
                cross = ((y0 > yy) != (y1 > yy)) & (xx < (x1 - x0) * (yy - y0) / (y1 - y0) + x0)
                inside ^= cross
        self.m[inside] = self.n

    def bar(self, x0, y0, x1, y1, tall=None):
        """A stroke of dressed blocks, a joint every so often, corners knocked off here and there."""
        w, h = x1 - x0, y1 - y0
        along = w >= h
        long, t = (w, h) if along else (h, w)
        n = max(1, round(long / (t * 1.9)))
        cuts = [0] + sorted(round(long * (i + rng.uniform(-.18, .18)) / n) for i in range(1, n)) + [long]
        for a, b in zip(cuts, cuts[1:]):
            c = [int(rng.integers(0, 3)) for _ in range(4)]
            if along:
                self.poly([(x0 + a + c[0], y0), (x0 + b - c[1], y0), (x0 + b, y0 + c[1]), (x0 + b, y1 - c[2]), (x0 + b - c[2], y1), (x0 + a + c[3], y1), (x0 + a, y1 - c[3]), (x0 + a, y0 + c[0])])
            else:
                self.poly([(x0 + c[0], y0 + a), (x1 - c[1], y0 + a), (x1, y0 + a + c[1]), (x1, y0 + b - c[2]), (x1 - c[2], y0 + b), (x0 + c[3], y0 + b), (x0, y0 + b - c[3]), (x0, y0 + a + c[0])])

    def window(self, x0, y0, x1, y1):
        self.lit[y0:y1, x0:x1] = True

    def paint(self):
        h, w = self.m.shape
        out = np.zeros((h, w, 4))
        m = self.m
        tone = {i: hexa(STONE[int(rng.integers(0, len(STONE)))]) for i in range(1, self.n + 1)}
        up, dn = np.roll(m, 1, 0), np.roll(m, -1, 0)
        lf, rt = np.roll(m, 1, 1), np.roll(m, -1, 1)
        yy, xx = np.mgrid[0:h, 0:w]
        for i in range(1, self.n + 1):
            k = m == i
            if not k.any():
                continue
            ys = yy[k]
            f = (yy - ys.min()) / max(1, ys.max() - ys.min())
            c = tone[i] * (1.03 - 0.25 * (yy / h))[..., None]
            speck = rng.random((h, w))
            c = np.where((speck < .05)[..., None], c * .88, c)
            c = np.where(((up != i) | (lf != i))[..., None], np.minimum(c * 1.10 + 14, 255), c)
            c = np.where(((dn != i) | (rt != i))[..., None], c * np.array([.60, .60, .74]), c)
            out[k, :3] = c[k]
            out[k, 3] = 255
        # The lamp: pale in the middle, orange towards the frame
        if self.lit.any():
            ys, xs = np.where(self.lit)
            cy, cx = ys.mean() + (ys.max() - ys.min()) * .12, xs.mean()
            r = np.hypot((yy - cy) / (np.ptp(ys) * .62 + 1), (xx - cx) / (np.ptp(xs) * .62 + 1))
            ramp = np.array([hexa(c) for c in ("fff6cf", "ffe39a", "ffc463", "f79a3f", "d66f33")])
            b = ((yy % 2) * 2 + (xx % 2) ^ (yy % 2)) / 4 - .375
            v = np.clip(np.floor(r * 5 + b * .8), 0, 4).astype(int)
            k = self.lit & (m == 0)
            out[k, :3] = ramp[v][k]
            out[k, 3] = 255
            near = np.zeros((h, w), bool)          # stones round it catch the light
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                near |= np.roll(k, (dy, dx), (0, 1))
            near &= m > 0
            out[near, :3] = hexa("ffb05a")
        solid = out[..., 3] > 0
        edge = np.zeros((h, w), bool)              # a dark line all round and a drop below, so that it stands off any sky
        for dy in (-1, 0, 1, 2):
            for dx in (-1, 0, 1):
                edge |= np.roll(solid, (dy, dx), (0, 1))
        edge &= ~solid
        out[edge] = [16, 14, 34, 255]
        return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def zh():
    s = Sheet(226, 118)
    # 旧: a post, and beside it the window
    s.bar(6, 6, 20, 108)
    s.bar(34, 12, 98, 24)
    s.bar(34, 24, 47, 108)
    s.bar(85, 24, 98, 108)
    s.bar(47, 55, 85, 64)
    s.bar(47, 97, 85, 108)
    s.window(47, 24, 85, 97)
    # 岸: the hill, the cliff, and what has run dry under it
    ox = 118
    s.bar(ox + 42, 2, ox + 55, 27)
    s.bar(ox + 11, 11, ox + 23, 27)
    s.bar(ox + 74, 11, ox + 86, 27)
    s.bar(ox + 11, 27, ox + 86, 37)
    s.bar(ox + 8, 44, ox + 95, 55)
    s.poly([(ox + 8, 55), (ox + 21, 55), (ox + 20, 76), (ox + 15, 92), (ox + 4, 110), (ox - 6, 102), (ox + 4, 87), (ox + 7, 74)])
    s.bar(ox + 30, 62, ox + 89, 71)
    s.bar(ox + 25, 80, ox + 97, 90)
    s.bar(ox + 54, 71, ox + 67, 80)
    s.bar(ox + 54, 90, ox + 67, 114)
    return s.paint()


LATIN = {  # strokes on a cell 5 wide and 7 high: x0 y0 x1 y1, or four corners
    "O": [(0, 0, 5, 1), (0, 1, 1, 6), (4, 1, 5, 6), (0, 6, 5, 7)],
    "L": [(0, 0, 1, 7), (1, 6, 4.4, 7)],
    "D": [(0, 0, 1, 7), (1, 0, 4, 1), (1, 6, 4, 7), (4, .8, 5, 6.2)],
    "S": [(0, 0, 4.6, 1), (0, 1, 1, 3), (0, 3, 4.6, 4), (3.6, 4, 4.6, 6), (0, 6, 4.6, 7)],
    "H": [(0, 0, 1, 7), (3.8, 0, 4.8, 7), (1, 3, 3.8, 4)],
    "R": [(0, 0, 1, 7), (1, 0, 4.4, 1), (3.6, 1, 4.6, 3), (1, 3, 4.4, 4), [(2.2, 4), (3.4, 4), (5, 7), (3.7, 7)]],
    "E": [(0, 0, 1, 7), (1, 0, 4.4, 1), (1, 3, 3.8, 4), (1, 6, 4.4, 7)],
}
WIDE = {"O": 5, "L": 4.4, "D": 5, "S": 4.6, "H": 4.8, "R": 5, "E": 4.4}


def latin(u, gap, lamp):
    word = "OLDSHORE"
    w = int(sum(WIDE[c] * u + gap for c in word)) + 16
    s = Sheet(w, int(7 * u) + 12)
    x = 6.0
    for i, c in enumerate(word):
        for b in LATIN[c]:
            if isinstance(b, list):
                s.poly([(round(x + p[0] * u), round(5 + p[1] * u)) for p in b])
            else:
                s.bar(round(x + b[0] * u), round(5 + b[1] * u), round(x + b[2] * u), round(5 + b[3] * u))
        if i == 0 and lamp:
            s.window(round(x + u), round(5 + u), round(x + 4 * u), round(5 + 6 * u))
        x += WIDE[c] * u + gap
    return s.paint()


def small():
    """The Latin name under the signs, in plain thin letters."""
    u = 2
    word = "OLDSHORE"
    gap = 12
    w = int(sum(WIDE[c] * u + gap for c in word)) + 8
    m = np.zeros((7 * u + 6, w), bool)
    x = 3
    for c in word:
        for b in LATIN[c]:
            if isinstance(b, list):
                for k in range(3 * u):
                    m[3 + 4 * u + k, int(x + 2.2 * u + k * .5):int(x + 2.2 * u + k * .5) + u] = True
            else:
                m[round(3 + b[1] * u):round(3 + b[3] * u), round(x + b[0] * u):round(x + b[2] * u)] = True
        x += int(WIDE[c] * u + gap)
    out = np.zeros(m.shape + (4,), np.uint8)
    e = np.zeros(m.shape, bool)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            e |= np.roll(m, (dy, dx), (0, 1))
    out[e] = [16, 14, 34, 255]
    out[m] = [230, 226, 222, 255]
    return Image.fromarray(out, "RGBA")


def stack(a, b, gap):
    w = max(a.width, b.width)
    c = Image.new("RGBA", (w, a.height + gap + b.height))
    c.alpha_composite(a, ((w - a.width) // 2, 0))
    c.alpha_composite(b, ((w - b.width) // 2, a.height + gap))
    return c


if __name__ == "__main__":
    for name, im in (("logo_zh_CN", stack(zh(), small(), 4)), ("logo_en", latin(9, 8, True))):
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        print(name, im.size)
