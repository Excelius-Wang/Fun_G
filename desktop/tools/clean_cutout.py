#!/usr/bin/env python3
"""Takes the last of the studio backdrop off the actors: grey patches shut in between arm, coat and leg, and the grey line
left round the figure. Cream cloth, tan piping, steel and skin are warmer or darker than the backdrop and stay.
Usage: clean_cutout.py <atlas.png> [<out.png>] [--mark marked.png] [--within x0,x1,y0,y1]
--within is for people who carry something grey or white: only patches there are taken and the line round the figure is left
alone. x is art pixels from the middle of the figure, y is per cent of the height from the soles.
Needs numpy, scipy, pillow. Running it twice changes nothing. Always look at the marked picture: white things look like backdrop"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

TILE_W, TILE_H = 384, 320
ALL = np.ones((3, 3), bool)


def grid(t):
    """Art pixels are two by two texels, but a frame may be shifted by one. Finds the shift."""
    for oy in (0, 1):
        for ox in (0, 1):
            if (t[oy:TILE_H - 2 + oy:2, ox:TILE_W - 2 + ox:2] == t[oy + 1:TILE_H - 1 + oy:2, ox + 1:TILE_W - 1 + ox:2]).all():
                return oy, ox
    raise SystemExit("not two texels to an art pixel")


def clean(a, within=None):
    """a is one frame at art size. Returns the frame, what was taken away and what was inked over."""
    a = a.copy()
    c = a[..., :3].astype(int)
    solid = a[..., 3] > 0
    lum = c @ np.array([0.30, 0.59, 0.11])
    warm = c[..., 0] - c[..., 2]
    grey = solid & (np.abs(warm) <= 16) & (c.max(-1) - c.min(-1) <= 20)
    core = grey & (lum >= 165)
    gone = np.zeros_like(solid)
    # Patches of backdrop, with the half-mixed pixels round them, as long as they reach the outside or are shut in by dark ink
    ys, xs = np.where(solid)
    foot, tall, mid = ys.max(), ys.max() - ys.min(), (xs.min() + xs.max()) / 2
    lab, n = nd.label(grey & (lum >= 118), ALL)
    for i in range(1, n + 1):
        m = lab == i
        k = m & core
        if k.sum() < 3 or lum[k].mean() < 192:
            continue
        y, x = np.where(k)
        x, y = x.mean() - mid, (foot - y.mean()) / tall * 100
        if y < 72 if within is None else within[0] <= x <= within[1] and within[2] <= y <= within[3]:   # the whites of the eyes are above
            gone |= m
    # The line round the figure
    for _ in range(0 if within else 2):
        edge = nd.binary_dilation(~solid | gone) & solid & ~gone
        gone |= edge & grey & (lum >= 118)
    left = solid & ~gone
    # Where that opens the dark outline, the outermost pixel that is still pale and grey gets inked
    edge = left & nd.binary_dilation(gone)
    inked = edge & (lum > 78) & grey & (within is None)
    dark = left & (lum < 60)
    if inked.any() and dark.any():
        at = nd.distance_transform_edt(~dark, return_distances=False, return_indices=True)
        a[inked, :3] = a[at[0][inked], at[1][inked], :3]
    a[gone] = 0
    # Loose crumbs that hang on nothing any more
    lab, n = nd.label(a[..., 3] > 0, ALL)
    if n > 1:
        size = nd.sum(a[..., 3] > 0, lab, range(1, n + 1))
        for i in np.where(size <= 3)[0]:
            if (nd.binary_dilation(lab == i + 1, ALL, 2) & gone).any():
                gone |= lab == i + 1
                a[lab == i + 1] = 0
    return a, gone, inked


def main():
    args = sys.argv[1:]
    mark, within = "", None
    if "--mark" in args:
        i = args.index("--mark")
        mark = args[i + 1]
        del args[i:i + 2]
    if "--within" in args:
        i = args.index("--within")
        within = [float(v) for v in args[i + 1].split(",")]
        del args[i:i + 2]
    im = np.asarray(Image.open(args[0]).convert("RGBA")).copy()
    show = im.copy()
    count = []
    for y in range(0, im.shape[0], TILE_H):
        for x in range(0, im.shape[1], TILE_W):
            t = im[y:y + TILE_H, x:x + TILE_W]
            if not t[..., 3].any():
                continue
            oy, ox = grid(t)
            small, gone, inked = clean(t[oy:TILE_H - 2 + oy:2, ox:TILE_W - 2 + ox:2], within)
            h, w = gone.shape
            t[oy:oy + 2 * h, ox:ox + 2 * w] = small.repeat(2, 0).repeat(2, 1)
            s = show[y + oy:y + oy + 2 * h, x + ox:x + ox + 2 * w]
            s[gone.repeat(2, 0).repeat(2, 1)] = (255, 0, 255, 255)
            s[inked.repeat(2, 0).repeat(2, 1)] = (255, 230, 0, 255)
            count.append(int(gone.sum()))
    print(args[0].split("/")[-1], "taken away per frame", count)
    if mark:
        Image.fromarray(show).save(mark)
    if len(args) > 1:
        Image.fromarray(im).save(args[1])


if __name__ == "__main__":
    main()
