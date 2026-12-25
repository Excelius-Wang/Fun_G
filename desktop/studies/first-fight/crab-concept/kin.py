#!/usr/bin/env python3
"""python3 -I kin.py <out.png> <picture:x,y,w,h> <picture:x,y,w,h> ...: do these belong to the same game?
Puts pieces of drawings or of screenshots side by side, all enlarged by the same whole number, and prints for each piece
how much of it is lit, half lit and dark, its commonest colours, and how often the colour changes from pixel to pixel.
The numbers only point at what to look at. Whether it fits is seen in the picture.
"""
import colorsys, sys
import numpy as np
from PIL import Image

GROUND = (176, 170, 196)


def piece(what):
    path, box = what.rsplit(":", 1)
    x, y, w, h = map(int, box.split(","))
    return path.rsplit("/", 1)[-1], Image.open(path).convert("RGBA").crop((x, y, x + w, y + h))


def tell(name, im):
    a = np.asarray(im).astype(int)
    on = a[..., 3] > 0
    p = a[on][:, :3]
    v = p.max(1) / 255
    print("%-22s lit %.0f%%  half %.0f%%  dark %.0f%%  changes %.2f" % (name, 100 * (v > 0.88).mean(), 100 * ((v > 0.5) & (v <= 0.88)).mean(), 100 * (v <= 0.5).mean(),
        ((np.abs(np.diff(a[..., :3], axis=1)).sum(2) > 30) & on[:, 1:] & on[:, :-1]).sum() / len(p)))
    u, c = np.unique(p // 6, axis=0, return_counts=True)
    for i in np.argsort(-c)[:6]:
        r, g, b = (int(q) * 6 + 3 for q in u[i])
        print("    %3.0f%%  %3d %3d %3d  hue %3.0f" % (100 * c[i] / len(p), r, g, b, colorsys.rgb_to_hsv(r, g, b)[0] * 360))


def main():
    parts = [piece(w) for w in sys.argv[2:]]
    h = max(i.height for _, i in parts)
    k = max(1, min(6, 1900 // sum(i.width for _, i in parts)))
    out = Image.new("RGB", (sum(i.width * k + 8 for _, i in parts) - 8, h * k), GROUND)
    x = 0
    for name, im in parts:
        tell(name, im)
        big = im.resize((im.width * k, im.height * k), Image.NEAREST)
        out.paste(big, (x, (h - im.height) * k), big)
        x += big.width + 8
    out.save(sys.argv[1])
    print(out.size, "%dx" % k)


if __name__ == "__main__":
    main()
