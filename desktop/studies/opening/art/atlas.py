"""Cut the drawn sheets of the opening into atlases, one pixel of the drawing to one pixel of the file.
    python3 -I desktop/studies/opening/art/atlas.py
The sheets are on a flat grey ground in blocks of n by n pixels. The ground goes, specks go, nothing is repainted."""
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "godot/opening/art"
GROUND = np.array([228, 228, 228])
# These were drawn an eighth smaller than the same people are in town
GROW = {"nora": 1.125, "mack": 1.14}
# name: block, columns, rows, line the feet stand on in a cell, in pixels of the drawing from the top
SHEETS = {"drivers": (5, 4, 2, 160), "hook": (5, 3, 2, 160), "neighbours": (5, 6, 1, 160), "nora": (5, 4, 1, 160), "mack": (5, 5, 1, 160)}


def small(path, n):
    a = np.array(Image.open(path).convert("RGB")).astype(int)
    h, w = a.shape[0] // n, a.shape[1] // n
    blocks = a[:h * n, :w * n].reshape(h, n, w, n, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, n * n, 3)
    return np.median(blocks, axis=2).astype(int)


def lumps(solid):
    "Groups of pixels that touch, corners included."
    left = solid.copy()
    for y, x in zip(*np.nonzero(solid)):
        if not left[y, x]:
            continue
        left[y, x] = False
        lump, edge = [], [(y, x)]
        while edge:
            j, i = edge.pop()
            lump.append((j, i))
            for b in range(max(j - 1, 0), min(j + 2, solid.shape[0])):
                for a in range(max(i - 1, 0), min(i + 2, solid.shape[1])):
                    if left[b, a]:
                        left[b, a] = False
                        edge.append((b, a))
        yield lump


def cut(path, n, columns, rows, foot):
    a = small(path, n)
    solid = np.abs(a - GROUND).max(axis=2) > 14
    for lump in lumps(solid):
        if len(lump) < 24:
            for y, x in lump:
                solid[y, x] = False
    h, w = a.shape[0] // rows, a.shape[1] // columns
    out = np.zeros((a.shape[0], a.shape[1], 4), np.uint8)
    for r in range(rows):
        for c in range(columns):
            box = (slice(r * h, r * h + h), slice(c * w, c * w + w))
            part, there = a[box], solid[box]
            feet = np.nonzero(there.any(axis=1))[0].max() + 1
            move = foot - feet
            print(path.name, r, c, "feet at", feet, "moved", move, "high", feet - np.nonzero(there.any(axis=1))[0].min())
            cell = np.dstack([part, there * 255]).astype(np.uint8)
            cell[~there] = 0
            out[box] = np.roll(cell, move, axis=0)
    return Image.fromarray(out)


def grow(im, columns, by, foot):
    "Every pixel takes the colour that covers most of it, so no new colours come in."
    a = np.array(im)
    w = a.shape[1] // columns
    out = np.zeros_like(a)
    for c in range(columns):
        cell = a[:, c * w:c * w + w]
        for y in range(a.shape[0]):
            for x in range(w):
                ys = ((y + np.array([.1, .3, .5, .7, .9]) - foot) / by + foot).astype(int)
                xs = ((x + np.array([.1, .3, .5, .7, .9]) - w / 2) / by + w / 2).astype(int)
                if ys[0] < 0 or ys[-1] >= a.shape[0] or xs[0] < 0 or xs[-1] >= w:
                    continue
                seen, n = np.unique(cell[np.ix_(ys, xs)].reshape(-1, 4), axis=0, return_counts=True)
                out[y, c * w + x] = seen[n.argmax()]
    return Image.fromarray(out)


for name, spec in SHEETS.items():
    source = HERE / "source" / (name + ".png")
    if source.exists():
        im = cut(source, *spec)
        if name in GROW:
            im = grow(im, spec[1], GROW[name], spec[3])
        im.save(OUT / (name + ".png"), optimize=True)
