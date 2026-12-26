"""Pieces of a drawn person that can be moved. A picture is an array of hard pixels, height by width by RGBA. Whatever is turned, bent or
painted here is done eight times larger and brought down by majority, so that no pixel is ever half one colour and half another."""
import json
import os
import numpy as np
from PIL import Image

S = 8


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def blank(cell):
    return np.zeros((cell[1], cell[0], 4), np.uint8)


def over(*layers):
    o = layers[0].copy()
    for l in layers[1:]:
        m = l[..., 3] > 0
        o[m] = l[m]
    return o


def shift(a, dx, dy=0):
    dx, dy = int(round(dx)), int(round(dy))
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
    return o


def keep(a, m):
    return np.where(m[..., None], a, 0).astype(np.uint8)


def mirror(a):
    return a[:, ::-1].copy()


def places(a):
    return np.mgrid[0:a.shape[0], 0:a.shape[1]][::-1]          # x, y


def inside(shape, pts):
    """Which pixels lie in a polygon, by their middles."""
    x, y = np.mgrid[0:shape[0], 0:shape[1]][::-1] + 0.5
    m = np.zeros(shape[:2], bool)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
        if y0 != y1:
            m ^= ((y0 <= y) != (y1 <= y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0) + x0)
    return m


def coded(a):
    return np.where(a[..., 3] > 0, (a[..., 0].astype(np.uint32) << 16) | (a[..., 1].astype(np.uint32) << 8) | a[..., 2] | (1 << 24), 0).astype(np.uint32)


def small(c):
    """Colours as one number each, eight times too large, brought down: in each pixel the commonest one wins, clear ground counts as a colour."""
    h, w = c.shape[0] // S, c.shape[1] // S
    b = np.sort(c.reshape(h, S, w, S).transpose(0, 2, 1, 3).reshape(h * w, S * S), 1)
    full = np.count_nonzero(b, 1) * 2 >= S * S
    b = np.where(b == 0, 0xffffffff, b)
    b.sort(1)
    same = np.ones((h * w, S * S), np.int32)
    for i in range(1, S * S):
        same[:, i] = np.where((b[:, i] == b[:, i - 1]) & (b[:, i] != 0xffffffff), same[:, i - 1] + 1, 1)
    same[b == 0xffffffff] = 0
    win = b[np.arange(h * w), same.argmax(1)].reshape(h, w)
    full = full.reshape(h, w)
    o = np.zeros((h, w, 4), np.uint8)
    for i, s in enumerate((16, 8, 0)):
        o[..., i] = np.where(full, (win >> s) & 255, 0)
    o[..., 3] = np.where(full, 255, 0)
    return o


def bent(a, back):
    """back takes x and y of the new picture and says where in the old one that spot comes from."""
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h * S, 0:w * S]
    sx, sy = back((x + 0.5) / S, (y + 0.5) / S)
    sx, sy = np.floor(sx).astype(int), np.floor(sy).astype(int)
    ok = (sx >= 0) & (sx < w) & (sy >= 0) & (sy < h)
    return small(np.where(ok, coded(a)[np.clip(sy, 0, h - 1), np.clip(sx, 0, w - 1)], 0))


def turned(a, deg, at, to=None):
    """Turned clockwise round a point, and that point put elsewhere."""
    r = np.deg2rad(deg)
    c, s = np.cos(r), np.sin(r)
    tx, ty = at if to is None else to
    return bent(a, lambda x, y: (at[0] + (x - tx) * c + (y - ty) * s, at[1] - (x - tx) * s + (y - ty) * c))


def solid(a):
    return a[..., 3] > 0


def grown(m, corners=False):
    g = m.copy()
    g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    if corners:
        g[1:, 1:] |= m[:-1, :-1]; g[:-1, :-1] |= m[1:, 1:]; g[1:, :-1] |= m[:-1, 1:]; g[:-1, 1:] |= m[1:, :-1]
    return g


def rim(a, col, free=None, has=()):
    """The dark line round it. free: where none is drawn, because it grows out of what lies under it. has: colours of the line it came with; next to those
    it needs no second one."""
    m = solid(a)
    if has:
        m &= ~np.any([np.all(a[..., :3] == rgb(c), -1) for c in has], 0)
    m = grown(m) & ~solid(a)
    if free is not None:
        m &= ~free
    o = a.copy()
    o[m] = (*rgb(col), 255)
    return o


def dab(a, spots):
    """Single pixels by hand: (x, y, colour), no colour takes it away."""
    for x, y, c in spots:
        a[y, x] = (*rgb(c), 255) if c else 0
    return a


def tube(cell, pts, rad, tones, lit=(-0.6, -0.8)):
    """A round limb through some points. tones: (how far to the light it begins, colour), from the dark side on."""
    p, r = np.array(pts, float), np.array(rad, float)
    lo = np.maximum(np.floor((p - r[:, None]).min(0)).astype(int) - 1, 0)
    hi = np.minimum(np.ceil((p + r[:, None]).max(0)).astype(int) + 1, cell)
    o = blank(cell)
    if (hi <= lo).any():
        return o
    w, h = hi - lo
    y, x = np.mgrid[0:h * S, 0:w * S]
    x, y = (x + 0.5) / S + lo[0], (y + 0.5) / S + lo[1]
    best, q = np.full(x.shape, 1e9), np.zeros(x.shape)
    n = np.array(lit) / np.hypot(*lit)
    for i in range(len(p) - 1):
        d = p[i + 1] - p[i]
        t = np.clip(((x - p[i][0]) * d[0] + (y - p[i][1]) * d[1]) / max(1e-6, d @ d), 0, 1)
        ax, ay, ar = x - p[i][0] - t * d[0], y - p[i][1] - t * d[1], r[i] + (r[i + 1] - r[i]) * t
        far = np.hypot(ax, ay) - ar
        m = far < best
        best = np.where(m, far, best)
        q = np.where(m, (ax * n[0] + ay * n[1]) / ar, q)
    c = np.zeros(x.shape, np.uint32)
    for start, col in tones:
        a, b, e = rgb(col)
        c[q >= start] = (1 << 24) | (a << 16) | (b << 8) | e
    c[best > 0] = 0
    o[lo[1]:hi[1], lo[0]:hi[0]] = small(c)
    return o


def joint(a, b, long1, long2, side):
    """Where the elbow or the knee is when hand or foot has to be at b. side 1: it points to the right of the way from a to b, as seen in the picture."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    far = np.hypot(*d)
    reach = min(max(far, abs(long1 - long2) + 0.01), long1 + long2 - 0.01)
    d = d / max(far, 1e-6)
    k = (reach * reach + long1 * long1 - long2 * long2) / (2 * reach)
    n = np.array([-d[1], d[0]]) * -side
    return a + d * k + n * np.sqrt(max(0.0, long1 * long1 - k * k)), a + d * reach


def pack(name, cell, foot, moves, folder, columns=16):
    """All pictures once each on one sheet, cut to what they need, he in the middle of each. moves: name -> {"frames": [picture], "times": [seconds], ...}.
    A grip is where a hand holds something: pixels to the right of his middle, pixels above the ground, in front of him or behind his hands."""
    box = np.any([solid(f) for m in moves.values() for f in m["frames"]], 0)
    ys, xs = np.where(box)
    mid = cell[0] // 2
    half, top, end = max(mid - xs.min(), xs.max() + 1 - mid) + 2, max(0, ys.min() - 2), min(cell[1], max(foot, ys.max() + 1) + 1)
    end -= (end - top) % 2                   # the card of an odd picture would stand half a pixel off
    seen, cells, book = {}, [], {}
    for move, m in moves.items():
        row = []
        for f in m["frames"]:
            f = f[top:end, mid - half:mid + half]
            k = f.tobytes()
            if k not in seen:
                seen[k] = len(cells)
                cells.append(f)
            row.append(seen[k])
        book[move] = {"cells": row, **{k: v for k, v in m.items() if k not in ("frames", "grip")}}
        if "grip" in m:
            book[move]["grip"] = [g and [round(g[0] - mid, 2), round(foot - g[1], 2), g[2]] for g in m["grip"]]
    w, h = int(2 * half), int(end - top)
    soles = []                               # where each picture touches the ground: middle and width in pixels, and how far it is above it
    for f in cells:
        ys, xs = np.where(solid(f))
        low = xs[ys >= ys.max() - 2]
        soles.append([float(low.min() + low.max() + 1) / 2 - half, int(low.max() + 1 - low.min()), max(0, int(foot - top - ys.max() - 1))])
    rows = -(-len(cells) // columns)
    sheet = np.zeros((rows * h, columns * w, 4), np.uint8)
    for i, f in enumerate(cells):
        y, x = i // columns * h, i % columns * w
        sheet[y:y + h, x:x + w] = f
    Image.fromarray(sheet).save(os.path.join(folder, name + "_moves.png"), optimize=True)
    print(f"{name}: {len(cells)} pictures of {w} x {h}, {len(moves)} moves, sheet {sheet.shape[1]} x {sheet.shape[0]}")
    return {"cell": [w, h], "foot": int(foot - top), "columns": columns, "rows": rows, "soles": soles, "moves": book}


def breeze(n, laps, calm=0.22):
    """Wind for a stay of n pictures: it holds its breath, then one gust goes through. Gives for each picture how strong it is and how far the cloth has
    flapped; in the calm hardly anything changes. laps: whole flaps in one round."""
    t = np.arange(n) / n
    e = np.clip(np.sin(np.pi * np.clip((t - 0.30) / 0.52, 0, 1)), 0, 1) ** 1.5
    v = calm + e
    beat = np.concatenate([[0], np.cumsum(v)])[:-1] / v.sum() * 2 * np.pi * laps
    return e, beat


def contact(name, moves, folder, size=4, ground=None, bare=(118, 108, 118)):
    """Every picture of every move side by side, larger, to look for faults."""
    from PIL import ImageDraw
    for move, m in moves.items():
        fs = m["frames"]
        b = np.any([solid(f) for f in fs], 0)
        ys, xs = np.where(b)
        x0, x1, y0, y1 = max(0, xs.min() - 2), xs.max() + 3, max(0, ys.min() - 2), ys.max() + 3
        n = min(len(fs), max(1, 1900 // ((x1 - x0) * size + 6)))
        rows = -(-len(fs) // n)
        w, h = (x1 - x0) * size + 6, (y1 - y0) * size + 16
        o = Image.new("RGB", (w * n, h * rows), bare)
        d = ImageDraw.Draw(o)
        for i, f in enumerate(fs):
            im = Image.fromarray(f[y0:y1, x0:x1])
            im = im.resize((im.width * size, im.height * size), 0)
            x, y = i % n * w, i // n * h
            o.paste(im, (x, y + 12), im)
            if ground is not None:
                d.line([(x, y + 12 + (ground - y0) * size), (x + w - 8, y + 12 + (ground - y0) * size)], fill=(90, 200, 220))
            t = m["times"][i] if "times" in m else 0
            d.text((x + 2, y), f"{i}  {t:.2f}" if t else str(i), fill=(255, 255, 0))
        o.save(os.path.join(folder, f"{name}_{move}.png"))
